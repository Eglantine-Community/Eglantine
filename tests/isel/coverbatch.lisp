;;;; coverbatch.lisp - Phase 1.5 PR D multi-subject cover-batch parity, VRAM pool residency, and determinism tests.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)
(setq *print-pretty* nil)

;;; ---- 1. Compile grvcover SPIR-V kernel once ----

(grv-cover-build-batch-graph 6)
(defvar *cb-spv-n* (grvspv-compile))
(assert (> *cb-spv-n* 0))
(assert (= *grvspv-why* 0))
(defvar *cb-spv* (let ((v (make-array *cb-spv-n* :element-type 'u32 :initial-element 0)))
                   (dotimes (i *cb-spv-n* v) (setf (aref v i) (aref *gs-words* i)))))

;;; ---- 2. Multi-subject OPEN-continuation pruning + sliced VRAM pool_tag residency ----

(defun cb-test-sliced-residency ()
  "Verify in-kernel r-bind init, OPEN->rigid-FAIL pruning, output-only readback, and pool_tag VRAM residency."
  (let* ((np 14) (maxv 4)
         ;; Pool:
         ;;   P0 (root 0, len 4): (ADD v0 v0)
         ;;   P1 (root 4, len 4): (ADD OPEN (ATOM 99)) -> OPEN followed by rigid atom 99 (prunes to FAIL if child2 != 99, ASK if child2 == 99!)
         ;;   P2 (root 8, len 6): (ADD (MUL v0 v1) v0)
         (p-tag (make-array np :element-type 'u8 :initial-element 0))
         (p-val (make-array np :element-type 'u32 :initial-element 0))
         (p-next (make-array np :element-type 'u32 :initial-element 0))
         ;; Two subjects in batch 1:
         ;;   S0 (base 0, len 4): (ADD x x)          [ADD=10, x=20(id 20)] -> P0 MATCH(v0=2), P1 FAIL (x != 99)
         ;;   S1 (base 4, len 4): (ADD x z99)        [ADD=10, x=20, z99=99] -> P0 FAIL (20!=99), P1 ASK
         (s-tag (make-array 16 :element-type 'u8 :initial-element 0))
         (s-val (make-array 16 :element-type 'u32 :initial-element 0))
         (s-next (make-array 16 :element-type 'u32 :initial-element 0))
         (s-id (make-array 16 :element-type 'u32 :initial-element 0))
         (c-root (make-array 64 :element-type 'u32 :initial-element 0))
         (c-nvars (make-array 64 :element-type 'u8 :initial-element 0))
         (c-subj (make-array 64 :element-type 'u32 :initial-element 0))
         (params (make-array 16 :element-type 'u32 :initial-element 0)))
    ;; P0: (ADD v0 v0)
    (setf (aref p-tag 0) +grv-cover-tag-form+ (aref p-val 0) 3 (aref p-next 0) 4
          (aref p-tag 1) +grv-cover-tag-atom+ (aref p-val 1) 10 (aref p-next 1) 2
          (aref p-tag 2) +grv-cover-tag-var+  (aref p-val 2) 0  (aref p-next 2) 3
          (aref p-tag 3) +grv-cover-tag-var+  (aref p-val 3) 0  (aref p-next 3) 4)
    ;; P1: (ADD OPEN 99)
    (setf (aref p-tag 4) +grv-cover-tag-form+ (aref p-val 4) 3  (aref p-next 4) 8
          (aref p-tag 5) +grv-cover-tag-atom+ (aref p-val 5) 10 (aref p-next 5) 6
          (aref p-tag 6) +grv-cover-tag-open+ (aref p-val 6) 0  (aref p-next 6) 7
          (aref p-tag 7) +grv-cover-tag-atom+ (aref p-val 7) 99 (aref p-next 7) 8)
    ;; P2: (ADD (MUL v0 v1) v0)
    (setf (aref p-tag 8)  +grv-cover-tag-form+ (aref p-val 8)  3  (aref p-next 8)  14
          (aref p-tag 9)  +grv-cover-tag-atom+ (aref p-val 9)  10 (aref p-next 9)  10
          (aref p-tag 10) +grv-cover-tag-form+ (aref p-val 10) 3  (aref p-next 10) 13
          (aref p-tag 11) +grv-cover-tag-atom+ (aref p-val 11) 11 (aref p-next 11) 12
          (aref p-tag 12) +grv-cover-tag-var+  (aref p-val 12) 0  (aref p-next 12) 13
          (aref p-tag 13) +grv-cover-tag-var+  (aref p-val 13) 0  (aref p-next 13) 14)
    ;; S0: (ADD x x) at 0..3; S1: (ADD x 99) at 4..7
    (setf (aref s-tag 0) +grv-cover-tag-form+ (aref s-val 0) 3  (aref s-next 0) 4 (aref s-id 0) 100
          (aref s-tag 1) +grv-cover-tag-atom+ (aref s-val 1) 10 (aref s-next 1) 2 (aref s-id 1) 10
          (aref s-tag 2) +grv-cover-tag-atom+ (aref s-val 2) 20 (aref s-next 2) 3 (aref s-id 2) 20
          (aref s-tag 3) +grv-cover-tag-atom+ (aref s-val 3) 20 (aref s-next 3) 4 (aref s-id 3) 20
          (aref s-tag 4) +grv-cover-tag-form+ (aref s-val 4) 3  (aref s-next 4) 8 (aref s-id 4) 101
          (aref s-tag 5) +grv-cover-tag-atom+ (aref s-val 5) 10 (aref s-next 5) 6 (aref s-id 5) 10
          (aref s-tag 6) +grv-cover-tag-atom+ (aref s-val 6) 20 (aref s-next 6) 7 (aref s-id 6) 20
          (aref s-tag 7) +grv-cover-tag-atom+ (aref s-val 7) 99 (aref s-next 7) 8 (aref s-id 7) 99)
    ;; 4 candidates across S0 and S1:
    ;; c=0: P0 on S0 -> MATCH (v0=2)
    ;; c=1: P1 on S0 -> FAIL  (OPEN skipped, then rigid 99 != 20 -> pruned to FAIL!)
    ;; c=2: P0 on S1 -> FAIL  (v0=6 id 20 != id 99)
    ;; c=3: P1 on S1 -> ASK   (OPEN skipped, then rigid 99 == 99 -> ASK)
    (setf (aref c-root 0) 0 (aref c-nvars 0) 1 (aref c-subj 0) 0
          (aref c-root 1) 4 (aref c-nvars 1) 0 (aref c-subj 1) 0
          (aref c-root 2) 0 (aref c-nvars 2) 1 (aref c-subj 2) 4
          (aref c-root 3) 4 (aref c-nvars 3) 0 (aref c-subj 3) 4)
    (let* ((nc 4) (ns 8)
           (need (grv-cover-batch-words np nc ns maxv))
           (mem-ref (make-array need :element-type 'u32 :initial-element #x12345678))
           (mem-run (make-array need :element-type 'u32 :initial-element #xCAFEBABE))
           (params-ref (make-array 16 :element-type 'u32 :initial-element 0)))
      ;; Reference on CPU with intentionally dirty pre-fill (verifies in-kernel r-bind init!)
      (grv-cover-pack-batch-sliced mem-ref params-ref p-tag p-val p-next c-root c-nvars c-subj
                                   s-tag s-val s-next s-id np nc ns maxv 0 0)
      (grv-cover-cpu-run mem-ref params-ref)
      (let ((orc (aref params-ref +grv-cover-p-rcode+))
            (orb (aref params-ref +grv-cover-p-rbind+)))
        (assert (= (grv-cover-read-u8 mem-ref orc 0) +grv-cover-res-match+))
        (assert (= (grv-cover-read-u32 mem-ref orb 0) 2))
        (assert (= (grv-cover-read-u8 mem-ref orc 1) +grv-cover-res-fail+))
        (assert (= (grv-cover-read-u8 mem-ref orc 2) +grv-cover-res-fail+))
        (assert (= (grv-cover-read-u8 mem-ref orc 3) +grv-cover-res-ask+)))

      ;; Run through grv-cover-run-multi-batch (live GPU when present, else CPU fallback)
      (let* ((live-disc (and (fboundp '%gpu-slots) (funcall '%gpu-slots)))
             (live-gp (and (fboundp '%gpu-probe) (funcall '%gpu-probe)))
             (live-ok (find-if (lambda (p) (and (getf p :ok) (> (getf p :op-fs) 0))) live-gp)))
        (when live-ok
          (let* ((idx (getf live-ok :index))
                 (dmatch (or (find idx live-disc :key (lambda (x) (getf x :index)) :test #'eql)
                             (list :index idx :host :vk :tier :native :uma t :compute-queues 1 :int64 t)))
                 (low-gp (list (list :index idx :ok t :launch-fs 1 :wg-fs 1 :op-fs 1 :copy-mbps 0 :cost-fs 65)))
                 (hi-cp (list :ok t :op-fs 2000000 :item-fs 500000000))
                 (core::*gpu-slots* nil))
            ;; Batch 1: cold pack (with dirty r-bind prefill to prove in-kernel VRAM r-bind initialization)
            (multiple-value-bind (backend slot end-fs tw owo)
                (grv-cover-run-multi-batch mem-run params *cb-spv* *cb-spv-n*
                                           p-tag p-val p-next c-root c-nvars c-subj
                                           s-tag s-val s-next s-id np nc ns maxv
                                           :skip-pool nil
                                           :cpu-probe hi-cp :gpu-probes low-gp :discovered (list dmatch))
              (declare (ignore slot end-fs))
              (assert (eq backend :gpu))
              (assert (> tw owo))
              (let ((orc (aref params +grv-cover-p-rcode+))
                    (orb (aref params +grv-cover-p-rbind+)))
                (dotimes (c nc)
                  (assert (= (grv-cover-read-u8 mem-run orc c) (grv-cover-read-u8 mem-ref orc c))))
                (assert (= (grv-cover-read-u32 mem-run orb 0) 2)))
              ;; Batch 2: reuse packed pattern pool prefix (:skip-pool t) with swapped subject assignments!
              (setf (aref c-subj 0) 4 (aref c-subj 1) 4 (aref c-subj 2) 0 (aref c-subj 3) 0)
              (grv-cover-pack-batch-sliced mem-ref params-ref p-tag p-val p-next c-root c-nvars c-subj
                                           s-tag s-val s-next s-id np nc ns maxv 2 0)
              (grv-cover-cpu-run mem-ref params-ref)
              (multiple-value-bind (backend2 slot2 end2 tw2 owo2)
                  (grv-cover-run-multi-batch mem-run params *cb-spv* *cb-spv-n*
                                             p-tag p-val p-next c-root c-nvars c-subj
                                             s-tag s-val s-next s-id np nc ns maxv
                                             :skip-pool t
                                             :cpu-probe hi-cp :gpu-probes low-gp :discovered (list dmatch))
                (declare (ignore slot2 end2 tw2 owo2))
                (assert (eq backend2 :gpu))
                (let ((orc (aref params +grv-cover-p-rcode+))
                      (orb (aref params +grv-cover-p-rbind+)))
                  (dotimes (c nc)
                    (assert (= (grv-cover-read-u8 mem-run orc c) (grv-cover-read-u8 mem-ref orc c))))
                  ;; c=2 is now P0 on S0 -> MATCH (v0=2)
                  (assert (= (grv-cover-read-u8 mem-run orc 2) +grv-cover-res-match+))
                  (assert (= (grv-cover-read-u32 mem-run orb (+ (* 2 maxv) 0)) 2)))
                (format t "coverbatch-gpu-kernel: OK (words=~D out_off=~D in_kernel_rbind_init=yes open_prune=yes)~%"
                        tw owo))))))))
  t)

;;; ---- 3. Full 4-way canonical determinism across 300-subject frontier ----

(defvar *cb-seed* 17)
(defun cb-rnd (n)
  (setq *cb-seed* (mod (+ (* *cb-seed* 1103515245) 12345) 2147483648))
  (mod (ash *cb-seed* -8) n))

(defvar *cb-patterns*
  '(((a b) (wrap 32 (+ a b)))
    ((w x) (wrap w (- x 1)))
    ((a b) (logand a (lognot b)))
    ((a b c) (if (= (b2i c) 1) a b))
    ((a) (sext 32 a))
    ((k) (- (wrap 5 k)))
    ((a) (+ a a))
    ((a k) (wrap 64 (ash a (- (wrap 6 k)))))
    ((a b) (b2i (< a b)))
    ((x) x)
    ((a) (bit-at a 3))
    ((a b) (logior (ash a 8) b))
    ((a b) (wrap 32 (+ (wrap 32 a) (wrap 32 b))))))

(defvar *cb-parts* '((:reg 1) (:reg 2) 0 1 5 31 32 (wrap 32 (:reg 1)) (+ (:reg 1) 7) (- 3)))

(defun cb-instance (vars pat)
  (sublis (mapcar (lambda (v) (cons v (nth (cb-rnd (length *cb-parts*)) *cb-parts*))) vars) pat))

(defun cb-mutate (x)
  (cond ((integerp x) (+ x 1 (cb-rnd 3)))
        ((atom x) (nth (cb-rnd (length *cb-parts*)) *cb-parts*))
        ((= (cb-rnd 4) 0) (cons (nth (cb-rnd 4) '(+ - logand wrap)) (cdr x)))
        ((and (> (length x) 2) (= (cb-rnd 5) 0)) (butlast x))
        (t (let ((i (cb-rnd (length x))))
             (loop for y in x for j from 0 collect (if (= i j) (cb-mutate y) y))))))

(defun cb-canonical-answer (hits)
  "Normalize HITS into canonical list of (idx . (tag . sorted-bindings)) for exact cross-backend comparison."
  (loop for (e . ans) in hits
        collect (cons (first e)
                      (if (eq ans :ask)
                          :ask
                          (sort (copy-list ans) #'string< :key (lambda (p) (symbol-name (car p))))))))

(defun cb-test-frontier-parity ()
  "Verify 300-subject x 13-pattern multi-subject frontier produces byte-identical canonical answers across:
   serial single-subject matchcore, multi-subject matchcore (single chunk & chunked), grvcover CPU ref, and grvcover GPU."
  (setq *cb-seed* 17)
  (let* ((*unify-hook* #'dshift-unify-hook)
         (*cost-cpu* :cb)
         (*match-costs* '(("CB" :lisp-item 1 :batch-start 0 :batch-item 0)))
         (opens (unify-hook-opens))
         (entries (loop for (vars pat) in *cb-patterns* for i from 0
                        collect (match-entry i pat vars opens)))
         (subjects (loop repeat 300
                         collect (let* ((p (nth (cb-rnd (length *cb-patterns*)) *cb-patterns*))
                                        (x (cb-instance (first p) (second p))))
                                   (if (= (cb-rnd 2) 0) (cb-mutate x) x))))
         (requests (loop for s in subjects collect (list s :test (list entries))))
         (uniq-n (let ((h (make-hash-table :test 'equal)))
                   (dolist (s subjects (hash-table-count h)) (setf (gethash s h) t))))
         (want-nc (* uniq-n (length entries)))
         (serial-ans (make-hash-table :test 'equal)))
    (match-reset)
    ;; Baseline: serial single-subject batch-match (and check every answer against UNIFY)
    (dolist (s subjects)
      (let ((hits (batch-match (list entries) s)))
        (dolist (e entries)
          (let ((h (assoc e hits :test #'eq))
                (u (unify (second e) s (third e) nil)))
            (cond ((null h) (assert (eq u :fail)))
                  ((eq (cdr h) :ask) t)
                  (t (assert (not (eq u :fail)))))))
        (setf (gethash (cons s :test) serial-ans) (cb-canonical-answer hits))))

    ;; Multi-subject matchcore (single chunk)
    (let ((*cover-batch-mode* :matchcore))
      (multiple-value-bind (cache backend nc) (batch-match-frontier requests)
        (assert (eq backend :matchcore))
        (assert (= nc want-nc))
        (dolist (s subjects)
          (assert (equal (cb-canonical-answer (gethash (cons s :test) cache))
                         (gethash (cons s :test) serial-ans))))))

    ;; Multi-subject matchcore (chunked streaming: max-items = 256 -> multiple chunks)
    (let ((chunk-cache (make-hash-table :test 'equal)))
      (multiple-value-bind (nc chunks)
          (cover-batch-subjects-matchcore requests chunk-cache #'entries-load #'match-put-node
                                          #'batch-match-shape-fallback :max-items 256)
        (assert (= nc want-nc))
        (assert (>= chunks 5))
        (dolist (s subjects)
          (assert (equal (cb-canonical-answer (gethash (cons s :test) chunk-cache))
                         (gethash (cons s :test) serial-ans))))))

    ;; Multi-subject grvcover scalar CPU reference
    (let ((*cover-batch-mode* :cpu-ref))
      (multiple-value-bind (cache backend nc)
          (batch-match-frontier requests :spv-words *cb-spv* :spv-n *cb-spv-n*)
        (assert (eq backend :cpu))
        (assert (= nc want-nc))
        (dolist (s subjects)
          (assert (equal (cb-canonical-answer (gethash (cons s :test) cache))
                         (gethash (cons s :test) serial-ans))))))

    ;; Multi-subject grvcover VRAM GPU (when Vulkan compute device is present, else clean CPU fallback)
    (let* ((live-disc (and (fboundp '%gpu-slots) (funcall '%gpu-slots)))
           (live-gp (and (fboundp '%gpu-probe) (funcall '%gpu-probe)))
           (live-ok (find-if (lambda (p) (and (getf p :ok) (> (getf p :op-fs) 0))) live-gp))
           (*cover-batch-mode* :gpu))
      (if live-ok
          (let* ((idx (getf live-ok :index))
                 (dmatch (or (find idx live-disc :key (lambda (x) (getf x :index)) :test #'eql)
                             (list :index idx :host :vk :tier :native :uma t :compute-queues 1 :int64 t)))
                 (low-gp (list (list :index idx :ok t :launch-fs 1 :wg-fs 1 :op-fs 1 :copy-mbps 0 :cost-fs 65)))
                 (hi-cp (list :ok t :op-fs 2000000 :item-fs 500000000))
                 (core::*gpu-slots* nil))
            (multiple-value-bind (cache backend nc)
                (batch-match-frontier requests :spv-words *cb-spv* :spv-n *cb-spv-n*
                                      :cpu-probe hi-cp :gpu-probes low-gp :discovered (list dmatch))
              (assert (eq backend :gpu))
              (assert (= nc want-nc))
              (dolist (s subjects)
                (assert (equal (cb-canonical-answer (gethash (cons s :test) cache))
                               (gethash (cons s :test) serial-ans))))
              ;; Also verify *match-frontier-cache* lookup hook inside batch-match!
              (let ((*match-frontier-cache* cache))
                (dolist (s subjects)
                  (assert (equal (cb-canonical-answer (batch-match (list entries) s :test))
                                 (gethash (cons s :test) serial-ans)))))
              (format t "coverbatch-frontier-parity: OK (mode=gpu subjects=300 unique=~D items=~D)~%" uniq-n nc)))
          (format t "coverbatch-frontier-parity: OK (mode=nogpu-cpu subjects=300 unique=~D items=~D)~%"
                  uniq-n want-nc))))
  t)

(cb-test-sliced-residency)
(cb-test-frontier-parity)
