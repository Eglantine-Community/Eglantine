;;;; coverbatch.lisp - arch-neutral multi-subject cover-frontier batcher (matchcore CPU + grvcover VRAM GPU).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Amortizes dispatch launch latency across multi-subject cover frontiers (many expressions/sub-expressions
;;;; matched against their candidate pattern buckets in a single flat batch):
;;;;   - Deduplicates subjects within each chunk so an expression's prefix-order parts are packed once and
;;;;     shared across multiple candidate buckets (e.g. rewrites + tiles).
;;;;   - Streams arbitrarily large frontiers in capacity-bounded chunks (+MTC-SUBJ+, +MTC-ITEMS+, +MTC-POOL+).
;;;;   - Routes whole multi-subject batches by calibrated prices (matchcore C engine on CPU, or grvcover
;;;;     DEVICE_LOCAL VRAM GPU with persistent pool_tag residency and sliced upload/readback via
;;;;     GPU-DISPATCH-COVER), preserving exact canonical candidate order and byte-identical answers.

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(*match-frontier-cache*
            *cover-batch-mode*
            cover-batch-collect-subexprs
            cover-batch-subjects-matchcore
            cover-batch-subjects-grvcover))

(defvar *match-frontier-cache* nil
  "nil, or an EQUAL hash table populated by a multi-subject cover frontier batch:
   (expr . tag) -> ((entry . answer) ...) in canonical bucket order.")

(defvar *cover-batch-mode* :auto
  "Execution policy for multi-subject frontier batching:
   :auto (calibrated price selection), :matchcore (force matchcore engine),
   :gpu (force grvcover VRAM GPU when available, else CPU ref), :cpu-ref (grvcover scalar CPU ref),
   :lisp (shape-filter fallback).")

(defun cover-batch-collect-subexprs (roots &key (max-depth 6) (max-nodes 512))
  "Collect up to MAX-NODES unique cons sub-expressions reachable from ROOTS up to MAX-DEPTH in
   deterministic BFS order (skipping atoms and QUOTE forms)."
  (let ((seen (make-hash-table :test 'equal))
        (out nil)
        (count 0)
        (queue nil)
        (qtail nil))
    (labels ((enq (x depth)
               (when (and (consp x) (not (eq (car x) 'quote))
                          (<= depth max-depth) (< count max-nodes)
                          (not (gethash x seen)))
                 (setf (gethash x seen) t)
                 (incf count)
                 (let ((cell (cons (cons x depth) nil)))
                   (if qtail
                       (setf (cdr qtail) cell qtail cell)
                       (setf queue cell qtail cell)))
                 (push x out))))
      (dolist (r roots) (enq r 0))
      (loop while queue do
        (let* ((pair (pop queue))
               (x (car pair))
               (d (cdr pair)))
          (when (null queue) (setq qtail nil))
          (when (< d max-depth)
            (dolist (child (cdr x))
              (when (and (consp child) (listp (cdr (last child))))
                (enq child (1+ d))))))))
    (nreverse out)))

(defun cover-batch-subjects-matchcore (requests cache load-entries-fn put-node-fn fallback-fn
                                       &key (max-items (- +mtc-items+ 1)) (max-subj (- +mtc-subj+ 1)))
  "Execute a multi-subject frontier REQUESTS = ((expr tag buckets) ...) in chunked matchcore batches,
   storing canonical ((entry . answer) ...) lists into CACHE under (cons expr tag).
   Each unique subject in a chunk is packed once and shared across all its request tags.
   Returns (values total-items chunks-run)."
  (let ((all-buckets nil)
        (total-items 0)
        (chunks 0))
    (dolist (req requests)
      (dolist (b (third req))
        (when b (push b all-buckets))))
    (unless (and all-buckets (funcall load-entries-fn all-buckets))
      (dolist (req requests)
        (setf (gethash (cons (first req) (second req)) cache)
              (funcall fallback-fn (third req) (first req))))
      (return-from cover-batch-subjects-matchcore (values 0 0)))
    (let ((box (cons 0 nil))
          (ids (make-hash-table :test 'equal))
          (subj-roots (make-hash-table :test 'equal))
          (chunk-items nil)
          (chunk-keys nil)
          (n-in-chunk 0))
      (labels ((flush-chunk ()
                 (when (> n-in-chunk 0)
                   (incf chunks)
                   (let* ((parts (coerce (reverse (cdr box)) 'vector))
                          (items-vec (coerce (nreverse chunk-items) 'vector))
                          (n (length items-vec))
                          (by-key (make-hash-table :test 'equal)))
                     (dolist (k chunk-keys)
                       (setf (gethash k by-key) nil))
                     (unless (= (mtcg-run) 0)
                       (loop for i = (mtcg-hit 0) then (mtcg-hit (1+ i))
                             while (< i n)
                             do (let* ((pair (aref items-vec i))
                                       (k (car pair))
                                       (e (cdr pair))
                                       (ans (if (= (mtcg-code i) +mtc-ask+)
                                                :ask
                                                (let ((bs nil))
                                                  (loop for v in (third e) for vk from 0
                                                        for part = (mtcg-bind i vk)
                                                        unless (= part +mtc-unset+)
                                                          do (push (cons v (aref parts part)) bs))
                                                  bs))))
                                  (push (cons e ans) (gethash k by-key)))))
                     (dolist (k chunk-keys)
                       (setf (gethash k cache) (nreverse (gethash k by-key)))))
                   (setq box (cons 0 nil)
                         ids (make-hash-table :test 'equal)
                         subj-roots (make-hash-table :test 'equal)
                         chunk-items nil
                         chunk-keys nil
                         n-in-chunk 0)
                   (mtcg-batch))))
        (let ((seen-keys (make-hash-table :test 'equal)))
          (mtcg-batch)
          (dolist (req requests)
            (let* ((expr (first req))
                   (tag (second req))
                   (buckets (third req))
                   (key (cons expr tag))
                   (req-n (loop for b in buckets sum (length b))))
              (unless (gethash key seen-keys)
                (setf (gethash key seen-keys) t)
                (cond
                  ((= req-n 0)
                   (setf (gethash key cache) nil))
                  ((> req-n max-items)
                   (setf (gethash key cache) (funcall fallback-fn buckets expr)))
                  (t
                   (when (or (> (+ n-in-chunk req-n) max-items)
                             (> (car box) max-subj))
                     (flush-chunk))
                   (let ((root (or (gethash expr subj-roots)
                                   (let ((r (funcall put-node-fn expr box ids)))
                                     (when (and (null r) (> n-in-chunk 0))
                                       (flush-chunk)
                                       (setq r (funcall put-node-fn expr box ids)))
                                     (when r
                                       (setf (gethash expr subj-roots) r))
                                     r))))
                     (if (null root)
                         (progn
                           (when (= n-in-chunk 0)
                             (setq box (cons 0 nil) ids (make-hash-table :test 'equal)
                                   subj-roots (make-hash-table :test 'equal))
                             (mtcg-batch))
                           (setf (gethash key cache) (funcall fallback-fn buckets expr)))
                         (let ((ok t))
                           (dolist (b buckets)
                             (dolist (e b)
                               (when ok
                                 (mtcg-item (seventh e) root)
                                 (if (/= (mtcg-failed) 0)
                                     (setq ok nil)
                                     (progn
                                       (push (cons key e) chunk-items)
                                       (incf n-in-chunk)
                                       (incf total-items))))))
                           (if ok
                               (push key chunk-keys)
                               (progn
                                 ;; Item/binding overflow mid-request: discard partial chunk cleanly via fallback
                                 (mtcg-batch)
                                 (dolist (k chunk-keys)
                                   (let ((orig (find k requests :key (lambda (r) (cons (first r) (second r))) :test #'equal)))
                                     (when orig
                                       (setf (gethash k cache) (funcall fallback-fn (third orig) (first orig))))))
                                 (setf (gethash key cache) (funcall fallback-fn buckets expr))
                                 (setq box (cons 0 nil) ids (make-hash-table :test 'equal)
                                       subj-roots (make-hash-table :test 'equal)
                                       chunk-items nil chunk-keys nil n-in-chunk 0)))))))))))
          (flush-chunk))))
    (values total-items chunks)))

(defun cover-batch-subjects-grvcover (requests cache spv-words spv-n
                                      atom-id-fn rigid-p-fn fallback-fn
                                      &key (pool-tag 1) (maxv 8)
                                           (cpu-probe nil cpu-probe-p)
                                           (gpu-probes nil gpu-probes-p)
                                           (discovered nil discovered-p))
  "Execute a multi-subject frontier REQUESTS = ((expr tag buckets) ...) via flat-array GRVCOVER
   (sliced DEVICE_LOCAL VRAM GPU with POOL-TAG residency when calibrated GPU wins, else scalar CPU ref),
   storing canonical ((entry . answer) ...) lists into CACHE under (cons expr tag).
   Returns (values backend total-items total-words out-word-off)."
  (declare (ignore fallback-fn))
  (let* ((ptag-list nil) (pval-list nil) (pnext-list nil)
         (np 0) (max-depth 0) (actual-maxv 1)
         (entry-roots (make-hash-table :test 'eq))
         (entry-nvars (make-hash-table :test 'eq)))
    ;; 1. Pack unique patterns across all request buckets into the shared read-only pattern pool
    (labels ((pnode (tag val)
               (let ((i np))
                 (push tag ptag-list)
                 (push val pval-list)
                 (push (1+ i) pnext-list)
                 (incf np)
                 i)))
      ;; Two-pass clean vector fill for pnext skip pointers
      (let ((skips nil))
        (labels ((load-p (p vars opens depth)
                   (cond ((member p vars) (pnode +grv-cover-tag-var+ (position p vars)))
                         ((atom p) (pnode +grv-cover-tag-atom+ (funcall atom-id-fn p)))
                         ((not (funcall rigid-p-fn p vars opens)) (pnode +grv-cover-tag-open+ 0))
                         (t (setq max-depth (max max-depth (1+ depth)))
                            (let ((i (pnode +grv-cover-tag-form+ (length p))))
                              (dolist (x p) (load-p x vars opens (1+ depth)))
                              (push (cons i np) skips)
                              i)))))
          (dolist (req requests)
            (dolist (b (third req))
              (dolist (e b)
                (unless (gethash e entry-roots)
                  (let* ((vars (third e))
                         (nv (length vars))
                         (r (load-p (second e) vars (fifth e) 0)))
                    (setf (gethash e entry-roots) r
                          (gethash e entry-nvars) nv)
                    (when (> nv actual-maxv) (setq actual-maxv nv))))))))
        (when (= np 0)
          (dolist (req requests)
            (setf (gethash (cons (first req) (second req)) cache) nil))
          (return-from cover-batch-subjects-grvcover (values :none 0 0 0)))
        (let* ((use-maxv (max maxv actual-maxv))
               (p-tag (make-array np :element-type 'u8 :initial-element 0))
               (p-val (make-array np :element-type 'u32 :initial-element 0))
               (p-next (make-array np :element-type 'u32 :initial-element 0))
               (stag-list nil) (sval-list nil) (snext-list nil) (sid-list nil) (sparts-list nil)
               (sskip-list nil)
               (ns 0)
               (subj-roots (make-hash-table :test 'equal))
               (ids (make-hash-table :test 'equal))
               (cand-items nil)
               (req-keys nil))
          (loop for tag in (nreverse ptag-list)
                for val in (nreverse pval-list)
                for nxt in (nreverse pnext-list)
                for i from 0
                do (setf (aref p-tag i) tag (aref p-val i) val (aref p-next i) nxt))
          (dolist (sk skips)
            (setf (aref p-next (car sk)) (cdr sk)))
          ;; 2. Pack all unique subjects once and emit all candidate items
          (labels ((sid (x) (or (gethash x ids) (setf (gethash x ids) (hash-table-count ids))))
                   (put-s (x depth)
                     (let ((i ns))
                       (push x sparts-list)
                       (incf ns)
                       (if (and (consp x) (< depth max-depth) (listp (cdr (last x))))
                           (progn
                             (push +grv-cover-tag-form+ stag-list)
                             (push (length x) sval-list)
                             (push (1+ i) snext-list)
                             (push (sid x) sid-list)
                             (dolist (y x) (put-s y (1+ depth)))
                             (push (cons i ns) sskip-list)
                             i)
                           (progn
                             (push +grv-cover-tag-atom+ stag-list)
                             (push (if (consp x) 0 (or (funcall atom-id-fn x t) 0)) sval-list)
                             (push (1+ i) snext-list)
                             (push (sid x) sid-list)
                             i)))))
            (let ((seen-keys (make-hash-table :test 'equal)))
              (dolist (req requests)
                (let* ((expr (first req))
                       (tag (second req))
                       (buckets (third req))
                       (key (cons expr tag)))
                  (unless (gethash key seen-keys)
                    (setf (gethash key seen-keys) t)
                    (let ((sroot (or (gethash expr subj-roots)
                                     (let ((r (put-s expr 0)))
                                       (setf (gethash expr subj-roots) r)
                                       r))))
                      (push key req-keys)
                      (dolist (b buckets)
                        (dolist (e b)
                          (push (list key e (gethash e entry-roots) (gethash e entry-nvars) sroot) cand-items)))))))))
          (let* ((nc (length cand-items)))
            (when (= nc 0)
              (dolist (k req-keys) (setf (gethash k cache) nil))
              (return-from cover-batch-subjects-grvcover (values :none 0 0 0)))
            (let* ((s-tag (make-array ns :element-type 'u8 :initial-element 0))
                   (s-val (make-array ns :element-type 'u32 :initial-element 0))
                   (s-next (make-array ns :element-type 'u32 :initial-element 0))
                   (s-id (make-array ns :element-type 'u32 :initial-element 0))
                   (s-parts (coerce (nreverse sparts-list) 'vector))
                   (c-root (make-array nc :element-type 'u32 :initial-element 0))
                   (c-nvars (make-array nc :element-type 'u8 :initial-element 0))
                   (c-subj (make-array nc :element-type 'u32 :initial-element 0))
                   (items-vec (coerce (nreverse cand-items) 'vector))
                   (need-words (grv-cover-batch-words np nc ns use-maxv))
                   (mem (make-array need-words :element-type 'u32 :initial-element 0))
                   (params (make-array 16 :element-type 'u32 :initial-element 0)))
              (loop for tag in (nreverse stag-list)
                    for val in (nreverse sval-list)
                    for nxt in (nreverse snext-list)
                    for id in (nreverse sid-list)
                    for i from 0
                    do (setf (aref s-tag i) tag (aref s-val i) val
                             (aref s-next i) nxt (aref s-id i) id))
              (dolist (sk sskip-list)
                (setf (aref s-next (car sk)) (cdr sk)))
              (dotimes (c nc)
                (let ((it (aref items-vec c)))
                  (setf (aref c-root c) (third it)
                        (aref c-nvars c) (fourth it)
                        (aref c-subj c) (fifth it))))
              (let ((kw (nconc (list :pool-tag pool-tag :skip-pool nil)
                               (when cpu-probe-p (list :cpu-probe cpu-probe))
                               (when gpu-probes-p (list :gpu-probes gpu-probes))
                               (when discovered-p (list :discovered discovered)))))
                (multiple-value-bind (backend slot end-fs total-words out-word-off)
                    (apply #'grv-cover-run-multi-batch mem params spv-words spv-n
                           p-tag p-val p-next c-root c-nvars c-subj s-tag s-val s-next s-id
                           np nc ns use-maxv kw)
                  (declare (ignore slot end-fs))
                  (let ((off-rc (aref params +grv-cover-p-rcode+))
                        (off-rb (aref params +grv-cover-p-rbind+))
                        (by-key (make-hash-table :test 'equal)))
                    (dolist (k req-keys) (setf (gethash k by-key) nil))
                    (dotimes (c nc)
                      (let ((code (grv-cover-read-u8 mem off-rc c)))
                        (unless (= code +grv-cover-res-fail+)
                          (let* ((it (aref items-vec c))
                                 (k (first it))
                                 (e (second it))
                                 (ans (if (= code +grv-cover-res-ask+)
                                          :ask
                                          (let ((bs nil)
                                                (base (* c use-maxv)))
                                            (loop for v in (third e) for vk from 0
                                                  for part = (grv-cover-read-u32 mem off-rb (+ base vk))
                                                  unless (= part +grv-cover-unset+)
                                                    do (push (cons v (aref s-parts part)) bs))
                                            bs))))
                            (push (cons e ans) (gethash k by-key))))))
                    (dolist (k req-keys)
                      (setf (gethash k cache) (nreverse (gethash k by-key)))))
                  (values backend nc total-words out-word-off))))))))))
) ; end eval-when
