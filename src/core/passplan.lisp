;;;; passplan.lisp - declarative, cost-driven GPU render-pass and barrier DAG planner.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A GPU host does not hardcode render-pass merging, load/store elision, engine selection or barrier placement.
;;;; It declares facts: its architecture (:tbdr or :imr), its hardware engines (supported operations, per-op
;;;; prices, switch penalties and async-overlap peers), its render-pass prices (begin, end, RAM load/store, fast
;;;; clear, on-chip tile read, pixel interlock), and its barrier/cache-invalidation primitives with the cache
;;;; domains each covers. The planner derives, from those facts and an operation graph over abstract resources:
;;;;
;;;;   1. Exact hazard DAG (RAW, WAR, WAW per resource and byte range);
;;;;   2. Dead-code elimination (eliminating :clear/:fill/:write-back strictly post-dominated by a full-overwrite
;;;;      with no intervening reader) and per-pass attachment load/store derivation (:load-clear, :load-dont-care,
;;;;      :load-ram; :store-ram, :store-dont-care);
;;;;   3. Deterministic cost-guided topological schedule that fuses compatible render passes (including
;;;;      non-adjacent passes sharing render targets and hoisting independent prerequisites), assigns the cheapest
;;;;      legal engine, and identifies async-overlap groups on :async-with engines;
;;;;   4. Exact minimum-cost surgical barrier cover (7-bit domain DP) and programmable-blend sync selection
;;;;      (:tile-read on TBDR, :pixel-interlock on IMR, or a pass split when neither is cheaper).
;;;;
;;;; PASSPLAN-VERIFY independently checks a plan against the original op stream: every live RAW/WAR/WAW hazard
;;;; ordering is preserved, every live cross-step dependency has causally ordered barrier coverage for its dirty
;;;; cache domains, every same-pass programmable-blend feedback edge has an in-pass sync, every :load-dont-care /
;;;; :load-clear / :store-dont-care is safe, every eliminated op is provably dead, and every async-overlap group
;;;; is DAG-independent on mutually :async-with engines.
;;;;
;;;; The core names no vendor concept. Tile-based GMEM costs, IMR interlocks, async DMA/copy rings and cache
;;;; invalidation primitives enter purely as host facts and numbers (src/isa/vk/cost.lisp, src/isa/rdna/cost.lisp,
;;;; src/isa/adreno/cost.lisp).
;;;;
;;;; ---- Declarations --------------------------------------------------------------------------------------------
;;;;
;;;; (define-pass-host HOST
;;;;   :architecture :tbdr|:imr
;;;;   :engines ((ENGINE :ops (OP ...) :base-cost N :op-cost ((OP . N) ...) :switch-cost N :async-with (E ...)) ...)
;;;;   :pass-cost (:begin N :end N :load-ram N :store-ram N :load-clear N
;;;;               :tile-read N-or-nil :pixel-interlock N-or-nil)
;;;;   :barriers ((NAME :cost N :domains (DOMAIN ...)) ...))
;;;;
;;;;   ENGINE  :graphics :compute :copy :2d
;;;;   OP      :draw :draw-indirect :clear :clear-masked :dispatch :dispatch-indirect
;;;;           :copy :fill :resolve :write-back :flip
;;;;   DOMAIN  :color :depth :texture :shader :vertex :copy :host :all

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defparameter *passplan-architectures* '(:tbdr :imr))
  (defparameter *passplan-engine-kinds* '(:graphics :compute :copy :2d))
  (defparameter *passplan-op-kinds*
    '(:draw :draw-indirect :clear :clear-masked :dispatch :dispatch-indirect
      :copy :fill :resolve :write-back :flip))
  (defparameter *passplan-render-pass-ops* '(:draw :draw-indirect :clear :clear-masked))
  (defparameter *passplan-access-modes* '(:read :write :read-write))
  (defparameter *passplan-domains* '(:color :depth :texture :shader :vertex :copy :host))
  (defconstant +passplan-all-domains-mask+ #x7F)

  (defvar *passplan-hosts* nil "((host . plist) ...): registered pass-planner host cost models")

  ;; ---- domain bitmasks -------------------------------------------------------------------------------------

  (defun passplan-domain-bit (domain)
    (let ((p (position domain *passplan-domains*)))
      (unless p
        (error "passplan: unknown cache domain ~S (expected one of ~S)" domain *passplan-domains*))
      (ash 1 p)))

  (defun passplan-domains-mask (domains)
    (let ((m 0))
      (dolist (d domains m)
        (setq m (logior m (if (eq d :all) +passplan-all-domains-mask+ (passplan-domain-bit d)))))))

  (defun passplan-mask-domains (mask)
    (loop for d in *passplan-domains*
          for i from 0
          when (logbitp i mask) collect d))

  ;; ---- host registration -----------------------------------------------------------------------------------

  (defun passplan-host (host)
    (or (cdr (assoc host *passplan-hosts*))
        (error "passplan: no host ~S (define-pass-host)" host)))

  (defun passplan-hosts ()
    (mapcar #'car *passplan-hosts*))

  (defun register-pass-host (host props)
    (let ((arch (getf props :architecture))
          (engines (getf props :engines))
          (pcost (getf props :pass-cost))
          (barriers (getf props :barriers)))
      (unless (member arch *passplan-architectures*)
        (error "define-pass-host ~S: :architecture ~S must be :tbdr or :imr" host arch))
      (unless engines
        (error "define-pass-host ~S: :engines must not be empty" host))
      (dolist (e engines)
        (let ((ename (car e)) (ep (cdr e)))
          (unless (member ename *passplan-engine-kinds*)
            (error "define-pass-host ~S: unknown engine ~S (expected one of ~S)"
                   host ename *passplan-engine-kinds*))
          (unless (getf ep :ops)
            (error "define-pass-host ~S: engine ~S has no :ops" host ename))
          (dolist (op (getf ep :ops))
            (unless (member op *passplan-op-kinds*)
              (error "define-pass-host ~S: engine ~S lists unknown op ~S" host ename op)))
          (dolist (peer (getf ep :async-with))
            (unless (member peer *passplan-engine-kinds*)
              (error "define-pass-host ~S: engine ~S lists unknown :async-with engine ~S"
                     host ename peer)))))
      (dolist (k '(:begin :end :load-ram :store-ram :load-clear))
        (let ((v (getf pcost k)))
          (unless (and (integerp v) (>= v 0))
            (error "define-pass-host ~S: :pass-cost ~S must be a non-negative integer, got ~S"
                   host k v))))
      (dolist (k '(:tile-read :pixel-interlock))
        (let ((v (getf pcost k)))
          (unless (or (null v) (and (integerp v) (>= v 0)))
            (error "define-pass-host ~S: :pass-cost ~S must be nil or a non-negative integer, got ~S"
                   host k v))))
      (unless barriers
        (error "define-pass-host ~S: :barriers must not be empty" host))
      (let ((compiled-barriers nil))
        (dolist (b barriers)
          (let* ((bname (car b)) (bp (cdr b))
                 (cost (getf bp :cost))
                 (doms (getf bp :domains)))
            (unless (and (integerp cost) (>= cost 0))
              (error "define-pass-host ~S: barrier ~S :cost must be a non-negative integer, got ~S"
                     host bname cost))
            (unless doms
              (error "define-pass-host ~S: barrier ~S must declare :domains" host bname))
            (let ((mask (passplan-domains-mask doms)))
              (push (list :name bname :cost cost :domains doms :mask mask) compiled-barriers))))
        (setq *passplan-hosts*
              (cons (cons host (list :architecture arch
                                     :engines engines
                                     :pass-cost pcost
                                     :barriers (nreverse compiled-barriers)))
                    (remove host *passplan-hosts* :key #'car)))
        host)))

  ;; ---- Data-Oriented op & resource structures --------------------------------------------------------------

  (defstruct (pass-access (:conc-name pa-))
    res                 ; resource identifier (integer u32 or keyword/symbol)
    mode                ; :read :write :read-write
    domain              ; :color :depth :texture :shader :vertex :copy :host
    (full-overwrite nil)
    (offset 0)          ; u64 byte offset (0 when whole resource)
    (size 0))           ; u64 byte length (0 = whole resource)

  (defstruct (pass-op (:conc-name po-))
    (id 0)              ; u32 1-based op index (0 = invalid/unassigned)
    kind                ; keyword in *passplan-op-kinds*
    accesses            ; list of pass-access
    target-group        ; render-target compatibility key, or nil
    (programmable-blend nil)
    label)              ; optional human-readable tag

  (defstruct (pass-edge (:conc-name pe-))
    (from 0)            ; u32 producer op-id (1-based)
    (to 0)              ; u32 consumer op-id (1-based)
    kind                ; :raw :war :waw
    res                 ; resource id
    prod-domain         ; producer cache domain
    cons-domain)        ; consumer cache domain

  (defun pa-reads-p (a)
    (or (eq (pa-mode a) :read) (eq (pa-mode a) :read-write)))

  (defun pa-writes-p (a)
    (or (eq (pa-mode a) :write) (eq (pa-mode a) :read-write)))

  (defun pass-access-alias-p (a b)
    "T when accesses A and B refer to overlapping byte ranges of the same resource"
    (and (equal (pa-res a) (pa-res b))
         (or (= (pa-size a) 0)
             (= (pa-size b) 0)
             (< (max (pa-offset a) (pa-offset b))
                (min (+ (pa-offset a) (pa-size a))
                     (+ (pa-offset b) (pa-size b)))))))

  (defun pass-access-covers-p (writer target)
    "T when pure-write WRITER with :full-overwrite strictly overwrites every byte of TARGET"
    (and (equal (pa-res writer) (pa-res target))
         (eq (pa-mode writer) :write)
         (pa-full-overwrite writer)
         (or (= (pa-size writer) 0)
             (and (> (pa-size target) 0)
                  (<= (pa-offset writer) (pa-offset target))
                  (>= (+ (pa-offset writer) (pa-size writer))
                      (+ (pa-offset target) (pa-size target)))))))

  (defun pass-access-any-covers-p (writer target)
    "T when WRITER (write or read-write) with :full-overwrite covers every byte of TARGET"
    (and (equal (pa-res writer) (pa-res target))
         (pa-writes-p writer)
         (pa-full-overwrite writer)
         (or (= (pa-size writer) 0)
             (and (> (pa-size target) 0)
                  (<= (pa-offset writer) (pa-offset target))
                  (>= (+ (pa-offset writer) (pa-size writer))
                      (+ (pa-offset target) (pa-size target)))))))

  ;; ---- bridge from core:gfx ops and bufplan-style range summaries ------------------------------------------

  (defun passplan-norm-op-kind (kind)
    (let ((kw (if (keywordp kind) kind (intern (string-upcase (symbol-name kind)) :keyword))))
      (unless (member kw *passplan-op-kinds*)
        (error "passplan: unknown op kind ~S (expected one of ~S)" kind *passplan-op-kinds*))
      kw))

  (defun passplan-coerce-access (spec default-mode default-domain &key full-overwrite)
    "Coerce SPEC (a pass-access, a bare resource id, or (res :offset O :size S :mode M :domain D :full-overwrite F))
     into a PASS-ACCESS"
    (cond
      ((pass-access-p spec) spec)
      ((consp spec)
       (let ((res (car spec)) (p (cdr spec)))
         (make-pass-access :res res
                           :mode (or (getf p :mode) default-mode)
                           :domain (or (getf p :domain) default-domain)
                           :full-overwrite (if (member :full-overwrite p)
                                               (getf p :full-overwrite)
                                               full-overwrite)
                           :offset (or (getf p :offset) 0)
                           :size (or (getf p :size) 0))))
      (t
       (make-pass-access :res spec :mode default-mode :domain default-domain
                         :full-overwrite full-overwrite))))

  (defun passplan-canonical-key (x)
    (cond ((numberp x) (format nil "0:~16,'0D" x))
          ((symbolp x) (format nil "1:~A" (symbol-name x)))
          (t (format nil "2:~S" x))))

  (defun passplan-infer-target-group (kind accesses)
    "Canonical target-group key for a render-pass op, from its :color/:depth accesses"
    (when (member kind *passplan-render-pass-ops*)
      (let ((rts nil))
        (dolist (a accesses)
          (when (member (pa-domain a) '(:color :depth))
            (pushnew (pa-res a) rts :test #'equal)))
        (when rts
          (sort rts #'string< :key #'passplan-canonical-key)))))

  (defun passplan-range-spec-p (x)
    "T when X is a single bufplan-style range access spec (RES :offset/:size/:mode/:domain/:full-overwrite ...)"
    (and (consp x) (consp (cdr x))
         (member (cadr x) '(:offset :size :mode :domain :full-overwrite))))

  (defun gfx->pass-op (kind &key (id 0) targets depth textures buffers vertex-buffers index-buffer
                              src dst (full-overwrite nil full-overwrite-p)
                              target-group programmable-blend label)
    "Build a PASS-OP from a core:gfx operation kind (draw, draw-indirect, clear, clear-masked, dispatch,
     dispatch-indirect, write-back, flip, or copy/fill/resolve) and resource/range summaries"
    (let* ((kw (passplan-norm-op-kind kind))
           (acc nil))
      (flet ((add-list (items mode dom &optional fo)
               (dolist (it (if (and (consp items) (not (passplan-range-spec-p items)))
                               items
                               (and items (list items))))
                 (push (passplan-coerce-access it mode dom :full-overwrite fo) acc))))
        (ecase kw
          ((:draw :draw-indirect)
           (let ((tmode (if (and full-overwrite (not programmable-blend)) :write :read-write))
                 (tfo (and full-overwrite (not programmable-blend))))
             (add-list targets tmode :color tfo)
             (when depth
               (add-list depth (if full-overwrite :write :read-write) :depth full-overwrite))
             (add-list textures :read :texture nil)
             (add-list buffers :read :shader nil)
             (add-list vertex-buffers :read :vertex nil)
             (when index-buffer (add-list index-buffer :read :vertex nil))))
          (:clear
           (let ((fo (if full-overwrite-p full-overwrite t)))
             (add-list targets (if fo :write :read-write) :color fo)
             (when depth (add-list depth (if fo :write :read-write) :depth fo))))
          (:clear-masked
           (add-list targets :read-write :color nil)
           (when depth (add-list depth :read-write :depth nil)))
          ((:dispatch :dispatch-indirect)
           (add-list textures :read :texture nil)
           (add-list buffers :read-write :shader full-overwrite)
           (when src (add-list src :read :shader nil))
           (when dst (add-list dst (if full-overwrite :write :read-write) :shader full-overwrite)))
          (:copy
           (let ((fo (if full-overwrite-p full-overwrite t)))
             (when src (add-list src :read :copy nil))
             (when dst (add-list dst (if fo :write :read-write) :copy fo))))
          (:fill
           (let ((fo (if full-overwrite-p full-overwrite t)))
             (when dst (add-list dst (if fo :write :read-write) :copy fo))
             (when targets (add-list targets (if fo :write :read-write) :copy fo))))
          (:resolve
           (let ((fo (if full-overwrite-p full-overwrite t)))
             (when src (add-list src :read :color nil))
             (when dst (add-list dst (if fo :write :read-write) :color fo))))
          (:write-back
           (let ((fo (if full-overwrite-p full-overwrite t)))
             (when src (add-list src :read :color nil))
             (when dst (add-list dst (if fo :write :read-write) :host fo))))
          (:flip
           (when src (add-list src :read :host nil))
           (when targets (add-list targets :read :host nil)))))
      (setq acc (nreverse acc))
      (make-pass-op :id id :kind kw :accesses acc
                    :target-group (or target-group (passplan-infer-target-group kw acc))
                    :programmable-blend programmable-blend
                    :label label)))

  (defun gfx-state->pass-op (state op-kind &key (id 0) (full-overwrite nil full-overwrite-p)
                                             target-group label)
    "Derive a PASS-OP directly from a live core:GFX state struct (src/core/gfx.lisp)"
    (let* ((kw (passplan-norm-op-kind op-kind))
           (acc nil)
           (pblend nil))
      (case kw
        (:flip
         (let ((addr (gfx-flip-address state)))
           (unless (zerop addr)
             (push (make-pass-access :res addr :mode :read :domain :host) acc))))
        ((:clear :clear-masked :draw :draw-indirect)
         (let ((nrt (gfx-color-target-count state))
               (fo (cond ((eq kw :clear) (if full-overwrite-p full-overwrite t))
                         ((eq kw :clear-masked) nil)
                         (t full-overwrite))))
           (dotimes (i nrt)
             (let ((addr (aref (gfx-attachment-address state) i)))
               (unless (zerop addr)
                 (when (and (member kw '(:draw :draw-indirect))
                            (or (= (aref (gfx-attachment-read state) i) 1)
                                (= (gfx-combine-enable state) 1)))
                   (setq pblend t))
                 (push (make-pass-access :res addr
                                         :mode (if (and fo (not pblend)) :write :read-write)
                                         :domain :color
                                         :full-overwrite (and fo (not pblend)))
                       acc))))
           (let ((daddr (gfx-depth-attachment-address state)))
             (when (and (not (zerop daddr))
                        (or (member kw '(:clear :clear-masked))
                            (= (gfx-depth-test state) 1)
                            (= (gfx-depth-write state) 1)))
               (let ((dmode (cond ((eq kw :clear) (if fo :write :read-write))
                                  ((= (gfx-depth-write state) 1) (if fo :write :read-write))
                                  (t :read))))
                 (push (make-pass-access :res daddr :mode dmode :domain :depth
                                         :full-overwrite (and fo (eq dmode :write)))
                       acc))))
           (when (member kw '(:draw :draw-indirect))
             (dotimes (i 20)
               (when (= (aref (gfx-texture-enable state) i) 1)
                 (let ((taddr (aref (gfx-texture-address state) i)))
                   (unless (zerop taddr)
                     (push (make-pass-access :res taddr :mode :read :domain :texture) acc)))))
             (dotimes (i 16)
               (let ((vaddr (aref (gfx-vertex-buffer-address state) i)))
                 (unless (zerop vaddr)
                   (push (make-pass-access :res vaddr :mode :read :domain :vertex
                                           :size (aref (gfx-vertex-buffer-size state) i))
                         acc))))
             (let ((iaddr (gfx-index-address state)))
               (unless (zerop iaddr)
                 (push (make-pass-access :res iaddr :mode :read :domain :vertex
                                         :size (gfx-index-size state))
                       acc))))))
        (otherwise
         (error "gfx-state->pass-op: op kind ~S requires explicit resources (use gfx->pass-op)" kw)))
      (setq acc (nreverse acc))
      (make-pass-op :id id :kind kw :accesses acc
                    :target-group (or target-group (passplan-infer-target-group kw acc))
                    :programmable-blend pblend
                    :label label)))

  ;; ---- Stage 1: exact hazard DAG construction --------------------------------------------------------------

  (defun passplan-normalize-ops (ops)
    "Assign 1-based u32 IDs (preserving input order) and infer default target-groups"
    (let ((n (length ops))
          (vec (make-array (length ops))))
      (loop for o in ops for i from 0
            do (let* ((id (if (> (po-id o) 0) (po-id o) (+ i 1)))
                      (tg (or (po-target-group o)
                              (passplan-infer-target-group (po-kind o) (po-accesses o)))))
                 (setf (aref vec i)
                       (make-pass-op :id id :kind (po-kind o) :accesses (po-accesses o)
                                     :target-group tg
                                     :programmable-blend (po-programmable-blend o)
                                     :label (po-label o)))))
      ;; check unique positive IDs
      (dotimes (i n)
        (dotimes (j i)
          (when (= (po-id (aref vec i)) (po-id (aref vec j)))
            (error "passplan: duplicate op id ~D" (po-id (aref vec i))))))
      vec))

  (defun passplan-access-conflict-kind (a b)
    "Hazard kind (:raw, :war, :waw) between earlier access A and later access B, or nil"
    (when (and (pass-access-alias-p a b) (or (pa-writes-p a) (pa-writes-p b)))
      (cond ((and (pa-writes-p a) (pa-reads-p b)) :raw)
            ((and (pa-writes-p a) (pa-writes-p b)) :waw)
            ((and (pa-reads-p a) (pa-writes-p b)) :war))))

  (defun passplan-dag-vec (vec)
    "Exact direct hazard DAG over op vector VEC -> list of PASS-EDGE structs"
    (let ((n (length vec)) (edges nil))
      (dotimes (i n)
        (let ((oi (aref vec i)))
          (loop for j from (+ i 1) below n
                for oj = (aref vec j)
                do (dolist (a (po-accesses oi))
                     (dolist (b (po-accesses oj))
                       (let ((hk (passplan-access-conflict-kind a b)))
                         (when hk
                           ;; prune only when an intervening op k strictly full-overwrites the
                           ;; overlapping resource (breaking direct dataflow from i to j)
                           (let ((killed nil))
                             (loop for k from (+ i 1) below j
                                   for ok = (aref vec k)
                                   do (dolist (c (po-accesses ok))
                                        (when (and (pass-access-any-covers-p c a)
                                                   (pass-access-any-covers-p c b))
                                          (setq killed t))))
                             (unless killed
                               (push (make-pass-edge :from (po-id oi) :to (po-id oj)
                                                     :kind hk :res (pa-res a)
                                                     :prod-domain (pa-domain a)
                                                     :cons-domain (pa-domain b))
                                     edges))))))))))
      (nreverse edges)))

  (defun passplan-dag (ops)
    "Build exact RAW/WAR/WAW dependency DAG for OPS -> list of PASS-EDGE"
    (passplan-dag-vec (passplan-normalize-ops ops)))

  ;; ---- Stage 2: dead-code elimination & liveness -----------------------------------------------------------

  (defun passplan-has-frame-sink-p (vec)
    "T when VEC contains an observable frame sink (:flip or :write-back)"
    (loop for i below (length vec)
          thereis (member (po-kind (aref vec i)) '(:flip :write-back))))

  (defun passplan-res-live-at-end-p (res vec live-outs live-outs-p transient)
    "T when RES is live after the last op in VEC"
    (cond
      ((member res transient :test #'equal) nil)
      (live-outs-p (member res live-outs :test #'equal))
      ((passplan-has-frame-sink-p vec)
       ;; :flip / :write-back already read their inputs as ops in VEC
       (member res live-outs :test #'equal))
      (t t)))

  (defun passplan-access-dead-after-p (vec alive idx acc live-outs live-outs-p transient)
    "T when written access ACC of op IDX is never read by any later live op before a live pure full-overwrite,
     and is not live at frame end. Returns (values dead-p reason-string)"
    (let ((n (length vec)))
      (loop for j from (+ idx 1) below n
            when (aref alive j)
              do (let ((oj (aref vec j)))
                   ;; check reads before overwrites within the same op (e.g. :read-write reads first!)
                   (dolist (b (po-accesses oj))
                     (when (and (pass-access-alias-p acc b) (pa-reads-p b))
                       (return-from passplan-access-dead-after-p (values nil nil))))
                   (dolist (b (po-accesses oj))
                     (when (pass-access-covers-p b acc)
                       (return-from passplan-access-dead-after-p
                         (values t (format nil "post-dominated by full-overwrite op ~D (~(~A~)) on ~S"
                                           (po-id oj) (po-kind oj) (pa-res acc))))))))
      ;; reached end of stream with no reader: a :host-domain write (e.g. final :write-back) is
      ;; externally observable unless explicitly marked transient or excluded by :live-outs
      (if (or (passplan-res-live-at-end-p (pa-res acc) vec live-outs live-outs-p transient)
              (and (eq (pa-domain acc) :host)
                   (not live-outs-p)
                   (not (member (pa-res acc) transient :test #'equal))))
          (values nil nil)
          (values t (format nil "unread before frame end on ~S" (pa-res acc))))))

  (defun passplan-dce (vec live-outs live-outs-p transient)
    "Eliminate dead :clear/:fill/:write-back ops strictly post-dominated by a full-overwrite (or unread non-live-out).
     -> (values live-vec eliminated-list)"
    (let* ((n (length vec))
           (alive (make-array n :initial-element t))
           (reasons (make-array n :initial-element nil))
           (changed t))
      (loop while changed do
        (setq changed nil)
        (loop for i from (- n 1) downto 0
              when (and (aref alive i)
                        (member (po-kind (aref vec i)) '(:clear :fill :write-back)))
                do (let* ((oi (aref vec i))
                          (writes (remove-if-not #'pa-writes-p (po-accesses oi)))
                          (all-dead (not (null writes)))
                          (why nil))
                     (dolist (w writes)
                       (when all-dead
                         (multiple-value-bind (dead-p r)
                             (passplan-access-dead-after-p vec alive i w live-outs live-outs-p transient)
                           (if dead-p
                               (unless why (setq why r))
                               (setq all-dead nil)))))
                     (when all-dead
                       (setf (aref alive i) nil
                             (aref reasons i) why
                             changed t)))))
      (let ((live-list nil) (elim nil))
        (dotimes (i n)
          (let ((o (aref vec i)))
            (if (aref alive i)
                (push o live-list)
                (push (list :id (po-id o) :kind (po-kind o) :label (po-label o) :reason (aref reasons i))
                      elim))))
        (values (coerce (nreverse live-list) 'vector) (nreverse elim)))))

  ;; ---- clear target-group adoption -------------------------------------------------------------------------

  (defun passplan-adopt-clear-groups (vec edges)
    "When a :clear op has a target-group that is a strict subset of its immediate attachment-domain
     render-pass consumer's target-group (e.g. separate clear(C0) and clear(D0) feeding draw(C0,D0)),
     adopt that consumer's target-group so they fuse into one render pass with :load-clear"
    (let* ((n (length vec))
           (id->idx (make-hash-table :test 'eql)))
      (dotimes (i n) (setf (gethash (po-id (aref vec i)) id->idx) i))
      (dotimes (i n)
        (let ((oi (aref vec i)))
          (when (and (eq (po-kind oi) :clear) (po-target-group oi))
            (let ((first-idx nil) (first-tg nil))
              (dolist (e edges)
                (when (and (= (pe-from e) (po-id oi))
                           (member (pe-kind e) '(:raw :waw))
                           (member (pe-cons-domain e) '(:color :depth)))
                  (let* ((j (gethash (pe-to e) id->idx))
                         (oj (and j (aref vec j))))
                    (when (and oj
                               (member (po-kind oj) *passplan-render-pass-ops*)
                               (not (eq (po-kind oj) :clear))
                               (po-target-group oj)
                               (every (lambda (r) (member r (po-target-group oj) :test #'equal))
                                      (po-target-group oi))
                               (or (null first-idx) (< j first-idx)))
                      (setq first-idx j first-tg (po-target-group oj))))))
              (when first-tg
                (setf (po-target-group oi) first-tg)))))))
    vec)

  ;; ---- exact 7-bit DP minimum-cost barrier cover -----------------------------------------------------------

  (defun passplan-barrier-cover (host mask)
    "Provably minimum-cost subset of HOST's declarative :barriers covering domain bitmask MASK ->
     (:cost N :primitives (name ...) :domains (dom ...) :mask M)"
    (let ((h (passplan-host host)))
      (when (= mask 0)
        (return-from passplan-barrier-cover (list :cost 0 :primitives nil :domains nil :mask 0)))
      (let* ((inf 1000000000)
             (dp (make-array 128 :initial-element inf))
             (cnt (make-array 128 :initial-element inf))
             (prev (make-array 128 :initial-element nil))
             (barriers (getf h :barriers))
             (useful (remove-if (lambda (b) (= (logand (getf b :mask) mask) 0)) barriers)))
        (setf (aref dp 0) 0 (aref cnt 0) 0)
        (dotimes (s (+ mask 1))
          (when (and (< (aref dp s) inf) (= (logand s (lognot mask)) 0))
            (dolist (b useful)
              (let* ((bm (logand (getf b :mask) mask))
                     (ns (logior s bm))
                     (nc (+ (aref dp s) (getf b :cost)))
                     (nk (+ (aref cnt s) 1)))
                (when (and (/= ns s)
                           (or (< nc (aref dp ns))
                               (and (= nc (aref dp ns)) (< nk (aref cnt ns)))))
                  (setf (aref dp ns) nc
                        (aref cnt ns) nk
                        (aref prev ns) (cons s b)))))))
        (when (>= (aref dp mask) inf)
          (error "passplan ~S: no barrier combination covers domains ~S"
                 host (passplan-mask-domains mask)))
        (let ((prims nil) (cov 0) (cur mask))
          (loop while (> cur 0) do
            (let ((p (aref prev cur)))
              (push (getf (cdr p) :name) prims)
              (setq cov (logior cov (getf (cdr p) :mask))
                    cur (car p))))
          (list :cost (aref dp mask)
                :primitives prims
                :domains (passplan-mask-domains cov)
                :mask cov)))))

  ;; ---- host engine & sync queries --------------------------------------------------------------------------

  (defun passplan-engine-spec (host engine)
    (or (cdr (assoc engine (getf (passplan-host host) :engines)))
        (error "passplan ~S: no engine ~S" host engine)))

  (defun passplan-engines-for-op (host kind)
    "All engine names of HOST supporting op KIND"
    (loop for e in (getf (passplan-host host) :engines)
          when (member kind (getf (cdr e) :ops))
            collect (car e)))

  (defun passplan-op-engine-cost (host engine kind)
    (let* ((ep (passplan-engine-spec host engine))
           (ov (assoc kind (getf ep :op-cost))))
      (cond (ov (cdr ov))
            ((getf ep :base-cost))
            (t 1))))

  (defun passplan-engines-async-p (host e1 e2)
    "T when engines E1 and E2 can overlap asynchronously on HOST"
    (and e1 e2 (not (eq e1 e2))
         (member e2 (getf (passplan-engine-spec host e1) :async-with))
         (member e1 (getf (passplan-engine-spec host e2) :async-with))
         t))

  (defun passplan-switch-cost (host from-eng to-eng)
    (cond ((or (null from-eng) (eq from-eng to-eng)) 0)
          ((passplan-engines-async-p host from-eng to-eng) 0)
          (t (or (getf (passplan-engine-spec host to-eng) :switch-cost) 0))))

  (defun passplan-best-engine (host op last-eng)
    "-> (values best-engine op-exec-cost switch-cost) for OP given LAST-ENG"
    (let* ((kind (po-kind op))
           (cands (passplan-engines-for-op host kind)))
      (unless cands
        (error "passplan ~S: no engine supports op kind ~S" host kind))
      ;; Render-pass ops with a target-group stay on :graphics when available
      (when (and (member kind *passplan-render-pass-ops*)
                 (po-target-group op)
                 (member :graphics cands))
        (setq cands '(:graphics)))
      (let ((best-e nil) (best-total nil) (best-exec 0) (best-sw 0))
        (dolist (e cands)
          (let* ((ex (passplan-op-engine-cost host e kind))
                 (sw (passplan-switch-cost host last-eng e))
                 (tot (+ ex sw)))
            (when (or (null best-total) (< tot best-total))
              (setq best-e e best-total tot best-exec ex best-sw sw))))
        (values best-e best-exec best-sw))))

  (defun passplan-pblend-choice (host domain-mask)
    "Decide same-target programmable-blend mechanism on HOST for DOMAIN-MASK:
     -> (values mechanism cost) where MECHANISM is :tile-read, :pixel-interlock, or :split"
    (let* ((h (passplan-host host))
           (pc (getf h :pass-cost))
           (tr (getf pc :tile-read))
           (pi-c (getf pc :pixel-interlock))
           (b-cost (getf (passplan-barrier-cover host domain-mask) :cost))
           (split-cost (+ (getf pc :end) (getf pc :store-ram) b-cost
                          (getf pc :begin) (getf pc :load-ram)))
           (in-mech nil)
           (in-cost nil))
      (cond
        ((and tr pi-c)
         (if (<= tr pi-c)
             (setq in-mech :tile-read in-cost tr)
             (setq in-mech :pixel-interlock in-cost pi-c)))
        (tr (setq in-mech :tile-read in-cost tr))
        (pi-c (setq in-mech :pixel-interlock in-cost pi-c)))
      (if (and in-mech (<= in-cost split-cost))
          (values in-mech in-cost)
          (values :split split-cost))))

  (defun passplan-edge-forces-split-p (host edge prod-op cons-op)
    "T when EDGE between PROD-OP and CONS-OP (same target-group) forbids keeping them in one render pass"
    (let ((pd (pe-prod-domain edge)) (cd (pe-cons-domain edge)))
      (cond
        ;; render-target write read as texture/shader/vertex/copy/host MUST split the pass
        ((and (eq (pe-kind edge) :raw)
              (member pd '(:color :depth))
              (not (member cd '(:color :depth))))
         t)
        ;; programmable blend feedback on same target: split only when no cheaper in-pass sync exists
        ((and (po-programmable-blend cons-op)
              (eq (pe-kind edge) :raw)
              (member pd '(:color :depth))
              (member cd '(:color :depth)))
         (eq (passplan-pblend-choice host (passplan-domains-mask (list pd cd))) :split))
        (t nil))))

  ;; ---- reachability & Stage 3: cost-guided topological schedule --------------------------------------------

  (defun passplan-build-reachability (n id->idx edges)
    "Reachability matrix REACH[i][j] = T when op i can reach op j in 1+ steps"
    (let ((adj (make-array n :initial-element nil))
          (reach (make-array n)))
      (dolist (e edges)
        (let ((u (gethash (pe-from e) id->idx))
              (v (gethash (pe-to e) id->idx)))
          (pushnew v (aref adj u))))
      (dotimes (i n)
        (let ((vis (make-array n :initial-element nil))
              (stack (copy-list (aref adj i))))
          (loop while stack do
            (let ((x (pop stack)))
              (unless (aref vis x)
                (setf (aref vis x) t)
                (dolist (nxt (aref adj x))
                  (unless (aref vis nxt) (push nxt stack))))))
          (setf (aref reach i) vis)))
      (values adj reach)))

  (defun passplan-op-load-estimate (host op)
    "Estimated load cost when OP is the first op of a new render pass"
    (let ((pc (getf (passplan-host host) :pass-cost))
          (seen nil) (total 0))
      (dolist (a (po-accesses op) total)
        (when (and (member (pa-domain a) '(:color :depth))
                   (not (member (pa-res a) seen :test #'equal)))
          (push (pa-res a) seen)
          (setq total (+ total
                         (cond ((and (eq (po-kind op) :clear) (pa-full-overwrite a))
                                (getf pc :load-clear))
                               ((and (eq (pa-mode a) :write) (pa-full-overwrite a))
                                0)
                               (t (getf pc :load-ram)))))))))

  (defun passplan-schedule (host vec edges)
    "Deterministic cost-guided topological schedule maximizing compatible pass fusion and minimizing
     pass/RAM/switch penalties -> list of indices into VEC"
    (let* ((n (length vec))
           (h (passplan-host host))
           (pc (getf h :pass-cost))
           (id->idx (make-hash-table :test 'eql))
           (indeg (make-array n :initial-element 0))
           (scheduled (make-array n :initial-element nil))
           (in-edges (make-array n :initial-element nil))
           (order nil))
      (dotimes (i n) (setf (gethash (po-id (aref vec i)) id->idx) i))
      (multiple-value-bind (adj reach) (passplan-build-reachability n id->idx edges)
        (dolist (e edges)
          (let ((v (gethash (pe-to e) id->idx)))
            (push e (aref in-edges v))))
        ;; compute unique-predecessor in-degrees from ADJ
        (dotimes (u n)
          (dolist (v (aref adj u))
            (incf (aref indeg v))))
        (let ((open-tg nil)
              (open-ops nil)
              (last-eng nil))
          (flet ((forces-split-open-p (idx)
                   (let ((oidx (aref vec idx)))
                     (some (lambda (e)
                             (let ((u (gethash (pe-from e) id->idx)))
                               (and (member u open-ops)
                                    (passplan-edge-forces-split-p host e (aref vec u) oidx))))
                           (aref in-edges idx))))
                 (reopen-penalty (tg)
                   (let ((k (max 1 (if (listp tg) (length tg) 1))))
                     (+ (getf pc :end) (getf pc :begin)
                        (* k (+ (getf pc :store-ram) (getf pc :load-ram))))))
                 (has-unscheduled-in-tg-p (tg except-idx)
                   (loop for i below n
                         thereis (and (/= i except-idx)
                                      (not (aref scheduled i))
                                      (equal (po-target-group (aref vec i)) tg))))
                 (tg-has-external-prereq-p (u-idx tg)
                   ;; True if another unscheduled op w in TG has an unscheduled ancestor p outside TG
                   ;; that does NOT depend on u-idx (opening TG now would force closing TG for p!)
                   (loop for w below n
                         thereis (and (/= w u-idx)
                                      (not (aref scheduled w))
                                      (equal (po-target-group (aref vec w)) tg)
                                      (loop for p below n
                                            thereis (and (not (aref scheduled p))
                                                         (not (equal (po-target-group (aref vec p)) tg))
                                                         (aref (aref reach p) w)
                                                         (not (aref (aref reach u-idx) p))))))))
            (dotimes (step n)
              (declare (ignore step))
              (let ((best-i nil) (best-score nil) (best-eng nil))
                (dotimes (i n)
                  (when (and (not (aref scheduled i)) (= (aref indeg i) 0))
                    (let* ((oi (aref vec i))
                           (tg (po-target-group oi)))
                      (multiple-value-bind (eng exec-c sw-c) (passplan-best-engine host oi last-eng)
                        (let ((score (+ exec-c sw-c)))
                          (cond
                            ;; Case 1: stays inside the currently open render pass!
                            ((and open-tg tg (equal open-tg tg) (not (forces-split-open-p i)))
                             ;; add in-pass programmable-blend cost if any
                             (when (po-programmable-blend oi)
                               (let ((pbm 0))
                                 (dolist (e (aref in-edges i))
                                   (when (and (eq (pe-kind e) :raw)
                                              (member (gethash (pe-from e) id->idx) open-ops))
                                     (setq pbm (logior pbm (passplan-domains-mask
                                                            (list (pe-prod-domain e) (pe-cons-domain e)))))))
                                 (when (> pbm 0)
                                   (multiple-value-bind (mech mc) (passplan-pblend-choice host pbm)
                                     (declare (ignore mech))
                                     (incf score mc))))))
                            ;; Case 2: currently outside a pass
                            ((null open-tg)
                             (when tg
                               (incf score (+ (getf pc :begin) (passplan-op-load-estimate host oi)))
                               (when (tg-has-external-prereq-p i tg)
                                 (incf score (reopen-penalty tg)))))
                            ;; Case 3: leaves the currently open render pass
                            (t
                             (let ((k (max 1 (if (listp open-tg) (length open-tg) 1))))
                               (incf score (+ (getf pc :end) (* k (getf pc :store-ram)))))
                             ;; if more ops of open-tg remain (and aren't blocked only by i), penalize premature close
                             (when (has-unscheduled-in-tg-p open-tg i)
                               (incf score (reopen-penalty open-tg)))
                             (when tg
                               (incf score (+ (getf pc :begin) (passplan-op-load-estimate host oi)))
                               (when (tg-has-external-prereq-p i tg)
                                 (incf score (reopen-penalty tg))))))
                          (when (or (null best-score)
                                    (< score best-score)
                                    (and (= score best-score) (< (po-id oi) (po-id (aref vec best-i)))))
                            (setq best-i i best-score score best-eng eng)))))))
                (let* ((oi (aref vec best-i))
                       (tg (po-target-group oi)))
                  (setf (aref scheduled best-i) t)
                  (push best-i order)
                  (dolist (v (aref adj best-i))
                    (decf (aref indeg v)))
                  (cond
                    ((and open-tg tg (equal open-tg tg) (not (forces-split-open-p best-i)))
                     (push best-i open-ops))
                    (tg
                     (setq open-tg tg open-ops (list best-i)))
                    (t
                     (setq open-tg nil open-ops nil)))
                  (setq last-eng best-eng))))))
        (nreverse order))))

  ;; ---- pass formation, load/store derivation & Stage 4 barrier emission ------------------------------------

  (defun passplan-group-steps (host vec order edges live-outs live-outs-p transient)
    "Group scheduled op indices ORDER into :render-pass and standalone :op steps, deriving attachment
     load/store ops, folded clears, and in-pass programmable-blend syncs"
    (let* ((n (length vec))
           (h (passplan-host host))
           (pc (getf h :pass-cost))
           (id->idx (make-hash-table :test 'eql))
           (in-edges (make-array n :initial-element nil))
           (raw-steps nil))
      (dotimes (i n) (setf (gethash (po-id (aref vec i)) id->idx) i))
      (dolist (e edges)
        (push e (aref in-edges (gethash (pe-to e) id->idx))))
      ;; Group consecutive render-pass ops with same target-group and no forced split
      (let ((cur-tg nil) (cur-idxs nil))
        (flet ((flush-pass ()
                 (when cur-idxs
                   (push (list :kind :render-pass :target-group cur-tg :idxs (nreverse cur-idxs))
                         raw-steps)
                   (setq cur-tg nil cur-idxs nil)))
               (forces-split-p (idx)
                 (some (lambda (e)
                         (let ((u (gethash (pe-from e) id->idx)))
                           (and (member u cur-idxs)
                                (passplan-edge-forces-split-p host e (aref vec u) (aref vec idx)))))
                       (aref in-edges idx))))
          (dolist (idx order)
            (let* ((op (aref vec idx))
                   (tg (po-target-group op)))
              (cond
                ((and cur-tg tg (equal cur-tg tg) (not (forces-split-p idx)))
                 (push idx cur-idxs))
                (tg
                 (flush-pass)
                 (setq cur-tg tg cur-idxs (list idx)))
                (t
                 (flush-pass)
                 (push (list :kind :op :idxs (list idx)) raw-steps)))))
          (flush-pass)))
      (setq raw-steps (nreverse raw-steps))

      ;; Build ordered vector of scheduled ops for exact post-pass liveness check
      (let* ((sched-vec (coerce (mapcar (lambda (i) (aref vec i)) order) 'vector))
             (idx->pos (make-hash-table :test 'eql))
             (steps nil)
             (folded-clears nil)
             (step-id 0)
             (last-eng nil))
        (loop for idx in order for p from 0 do (setf (gethash idx idx->pos) p))
        (dolist (rs raw-steps)
          (incf step-id)
          (let ((idxs (getf rs :idxs)))
            (if (eq (getf rs :kind) :op)
                (let* ((op (aref vec (car idxs))))
                  (multiple-value-bind (eng exec-c sw-c) (passplan-best-engine host op last-eng)
                    (setq last-eng eng)
                    (push (list :kind :op :id step-id :engine eng :op op :op-ids (list (po-id op))
                                :exec-cost exec-c :switch-cost sw-c)
                          steps)))
                ;; :render-pass step: derive load/store per attachment, fold clears, emit in-pass syncs
                (let* ((tg (getf rs :target-group))
                       (eng (multiple-value-bind (e ex sw) (passplan-best-engine host (aref vec (car idxs)) last-eng)
                              (declare (ignore ex sw))
                              e))
                       (sw-c (passplan-switch-cost host last-eng eng))
                       (atts nil)
                       (folded-ids nil)
                       (in-pass-syncs nil)
                       (exec-c 0)
                       (ram-c 0)
                       (sync-c 0)
                       (last-pos (gethash (car (last idxs)) idx->pos)))
                  (setq last-eng eng)
                  ;; collect all attachments touched in this pass (preserving deterministic order)
                  (let ((att-list nil))
                    (dolist (idx idxs)
                      (dolist (a (po-accesses (aref vec idx)))
                        (when (member (pa-domain a) '(:color :depth))
                          (unless (assoc (pa-res a) att-list :test #'equal)
                            (push (cons (pa-res a) (pa-domain a)) att-list)))))
                    (setq att-list (nreverse att-list))
                    (dolist (ad att-list)
                      (let* ((res (car ad))
                             (dom (cdr ad))
                             (first-idx nil) (first-acc nil)
                             (any-write nil))
                        (dolist (idx idxs)
                          (dolist (a (po-accesses (aref vec idx)))
                            (when (and (equal (pa-res a) res) (member (pa-domain a) '(:color :depth)))
                              (unless first-idx (setq first-idx idx first-acc a))
                              (when (pa-writes-p a) (setq any-write t)))))
                        (let* ((first-op (aref vec first-idx))
                               (load-op
                                 (cond
                                   ((and (eq (po-kind first-op) :clear)
                                         (pa-full-overwrite first-acc))
                                    (pushnew (po-id first-op) folded-ids)
                                    (push (list :id (po-id first-op) :res res :pass step-id) folded-clears)
                                    :load-clear)
                                   ((and (eq (pa-mode first-acc) :write)
                                         (pa-full-overwrite first-acc))
                                    :load-dont-care)
                                   (t :load-ram)))
                               ;; store-op: live after LAST-POS?
                               (store-op
                                 (if (not any-write)
                                     :store-dont-care
                                     (let ((alive-all (make-array (length sched-vec) :initial-element t))
                                           (dummy (make-pass-access :res res :mode :write :domain dom
                                                                    :full-overwrite t)))
                                       (multiple-value-bind (dead-p why)
                                           (passplan-access-dead-after-p sched-vec alive-all last-pos dummy
                                                                         live-outs live-outs-p transient)
                                         (declare (ignore why))
                                         (if dead-p :store-dont-care :store-ram))))))
                          (incf ram-c (ecase load-op
                                        (:load-clear (getf pc :load-clear))
                                        (:load-dont-care 0)
                                        (:load-ram (getf pc :load-ram))))
                          (incf ram-c (ecase store-op
                                        (:store-dont-care 0)
                                        (:store-ram (getf pc :store-ram))))
                          (push (list :res res :domain dom :load-op load-op :store-op store-op) atts)))))
                  ;; in-pass programmable-blend syncs and execution cost of non-folded ops
                  (let ((seen-in-pass nil))
                    (dolist (idx idxs)
                      (let ((op (aref vec idx)))
                        (unless (member (po-id op) folded-ids)
                          (incf exec-c (passplan-op-engine-cost host eng (po-kind op))))
                        (when (po-programmable-blend op)
                          (let ((pbm 0) (p-res nil))
                            (dolist (e (aref in-edges idx))
                              (when (and (eq (pe-kind e) :raw)
                                         (member (gethash (pe-from e) id->idx) seen-in-pass)
                                         (member (pe-prod-domain e) '(:color :depth))
                                         (member (pe-cons-domain e) '(:color :depth)))
                                (setq pbm (logior pbm (passplan-domains-mask
                                                       (list (pe-prod-domain e) (pe-cons-domain e)))))
                                (pushnew (pe-res e) p-res :test #'equal)))
                            (when (> pbm 0)
                              (multiple-value-bind (mech mc) (passplan-pblend-choice host pbm)
                                (incf sync-c mc)
                                (push (list :before-op (po-id op) :mechanism mech
                                            :resources (nreverse p-res) :cost mc)
                                      in-pass-syncs)))))
                        (push idx seen-in-pass))))
                  (push (list :kind :render-pass :id step-id :engine eng
                              :target-group tg
                              :ops (mapcar (lambda (i) (aref vec i)) idxs)
                              :op-ids (mapcar (lambda (i) (po-id (aref vec i))) idxs)
                              :folded-clear-ids (nreverse folded-ids)
                              :attachments (nreverse atts)
                              :in-pass-syncs (nreverse in-pass-syncs)
                              :pass-cost (+ (getf pc :begin) (getf pc :end))
                              :ram-cost ram-c
                              :exec-cost exec-c
                              :sync-cost sync-c
                              :switch-cost sw-c)
                        steps)))))
        (values (nreverse steps) (nreverse folded-clears)))))

  (defun passplan-emit-barriers (host steps edges)
    "Emit minimal causally-ordered surgical barriers across step boundaries using HOST's exact barrier cover DP.
     -> (values barriers timeline total-barrier-cost)"
    (let* ((m (length steps))
           (op->step (make-hash-table :test 'eql))
           (boundary-masks (make-array (+ m 1) :initial-element 0))
           (barriers nil)
           (total-b 0))
      (loop for s in steps for si from 0
            do (dolist (oid (getf s :op-ids))
                 (setf (gethash oid op->step) si)))
      ;; For each step si (boundary si sits immediately before step si):
      ;; collect domains still unsatisfied for all edges (u -> v) landing in step si from sa < si.
      (dotimes (si m)
        (let ((needed-mask 0) (covered-edges nil))
          (dolist (e edges)
            (let ((sa (gethash (pe-from e) op->step))
                  (sb (gethash (pe-to e) op->step)))
              (when (and sa sb (= sb si) (< sa si))
                (let* ((pb (passplan-domain-bit (pe-prod-domain e)))
                       (cb (passplan-domain-bit (pe-cons-domain e)))
                       ;; find earliest boundary b in (sa, si) that already flushed prod-domain
                       (b-flush nil)
                       (b-inv nil))
                  (loop for b from (+ sa 1) below si
                        when (and (null b-flush) (/= (logand (aref boundary-masks b) pb) 0))
                          do (setq b-flush b))
                  (when b-flush
                    (loop for b from b-flush below si
                          when (/= (logand (aref boundary-masks b) cb) 0)
                            do (setq b-inv b)))
                  (cond
                    ((and b-flush b-inv) nil)           ; already causally synchronized!
                    (b-flush
                     (setq needed-mask (logior needed-mask cb))
                     (push e covered-edges))
                    (t
                     (setq needed-mask (logior needed-mask pb cb))
                     (push e covered-edges)))))))
          (when (> needed-mask 0)
            (let ((cov (passplan-barrier-cover host needed-mask)))
              (setf (aref boundary-masks si) (getf cov :mask))
              (incf total-b (getf cov :cost))
              (push (list :before-step (+ si 1)
                          :primitives (getf cov :primitives)
                          :domains (getf cov :domains)
                          :required-domains (passplan-mask-domains needed-mask)
                          :mask (getf cov :mask)
                          :cost (getf cov :cost)
                          :edges (nreverse covered-edges))
                    barriers)))))
      (setq barriers (nreverse barriers))
      ;; Interleave barriers and steps into a unified timeline
      (let ((timeline nil))
        (dolist (s steps)
          (let ((b (find (getf s :id) barriers :key (lambda (x) (getf x :before-step)))))
            (when b (push (cons :barrier b) timeline)))
          (push s timeline))
        (values barriers (nreverse timeline) total-b))))

  ;; ---- async overlap group detection -----------------------------------------------------------------------

  (defun passplan-async-groups (host steps vec edges)
    "Identify maximal groups (size >= 2) of mutually DAG-independent steps on mutually :async-with engines"
    (let* ((n (length vec))
           (m (length steps))
           (id->idx (make-hash-table :test 'eql)))
      (dotimes (i n) (setf (gethash (po-id (aref vec i)) id->idx) i))
      (multiple-value-bind (adj reach) (passplan-build-reachability n id->idx edges)
        (declare (ignore adj))
        (let ((step-idxs (coerce (mapcar (lambda (s)
                                           (mapcar (lambda (oid) (gethash oid id->idx)) (getf s :op-ids)))
                                         steps)
                                 'vector))
              (step-arr (coerce steps 'vector))
              (used (make-array m :initial-element nil))
              (groups nil))
          (flet ((steps-independent-p (a b)
                   (not (or (some (lambda (u) (some (lambda (v) (aref (aref reach u) v)) (aref step-idxs b)))
                                  (aref step-idxs a))
                            (some (lambda (u) (some (lambda (v) (aref (aref reach u) v)) (aref step-idxs a)))
                                  (aref step-idxs b))))))
            (dotimes (i m)
              (unless (aref used i)
                (let ((grp (list i)))
                  (loop for j from (+ i 1) below m
                        when (and (not (aref used j))
                                  (every (lambda (g)
                                           (and (passplan-engines-async-p host
                                                                          (getf (aref step-arr g) :engine)
                                                                          (getf (aref step-arr j) :engine))
                                                (steps-independent-p g j)))
                                         grp))
                          do (push j grp))
                  (when (>= (length grp) 2)
                    (setq grp (nreverse grp))
                    (dolist (g grp) (setf (aref used g) t))
                    (push (mapcar (lambda (g)
                                    (list :step (getf (aref step-arr g) :id)
                                          :engine (getf (aref step-arr g) :engine)
                                          :op-ids (getf (aref step-arr g) :op-ids)))
                                  grp)
                          groups)))))
            (nreverse groups))))))

  ;; ---- naive baseline cost (no fusion, no DCE, no load/store elision, blanket barriers) ---------------------

  (defun passplan-naive-baseline (host orig-vec orig-edges)
    "Baseline pass count and cost in original order without fusion, DCE, load/store elision, or surgical barriers"
    (let* ((h (passplan-host host))
           (pc (getf h :pass-cost))
           (n (length orig-vec))
           (all-bar-cost (getf (passplan-barrier-cover host +passplan-all-domains-mask+) :cost))
           (pass-count 0)
           (ops-c 0) (passes-c 0) (ram-c 0) (bar-c 0) (sw-c 0)
           (last-eng nil)
           (open-tg nil)
           (open-atts nil)
           (op->step (make-hash-table :test 'eql))
           (step-k 0))
      (flet ((close-pass ()
               (when open-tg
                 (let ((k (max 1 (length open-atts))))
                   (incf passes-c (+ (getf pc :begin) (getf pc :end)))
                   (incf ram-c (* k (+ (getf pc :load-ram) (getf pc :store-ram)))))
                 (setq open-tg nil open-atts nil))))
        (dotimes (i n)
          (let* ((op (aref orig-vec i))
                 (tg (po-target-group op))
                 ;; naive: runs all ops on :graphics if supported, else first supporting engine
                 (cands (passplan-engines-for-op host (po-kind op)))
                 (eng (if (member :graphics cands) :graphics (car cands))))
            (incf ops-c (passplan-op-engine-cost host eng (po-kind op)))
            (incf sw-c (passplan-switch-cost host last-eng eng))
            (setq last-eng eng)
            (cond
              ((and open-tg tg (equal open-tg tg) (not (po-programmable-blend op)))
               (dolist (a (po-accesses op))
                 (when (member (pa-domain a) '(:color :depth))
                   (pushnew (pa-res a) open-atts :test #'equal)))
               (setf (gethash (po-id op) op->step) step-k))
              (tg
               (close-pass)
               (incf step-k)
               (incf pass-count)
               (setq open-tg tg open-atts nil)
               (dolist (a (po-accesses op))
                 (when (member (pa-domain a) '(:color :depth))
                   (pushnew (pa-res a) open-atts :test #'equal)))
               (setf (gethash (po-id op) op->step) step-k))
              (t
               (close-pass)
               (incf step-k)
               (setf (gethash (po-id op) op->step) step-k)))))
        (close-pass))
      ;; Naive blanket barrier at every step boundary that receives any cross-step edge
      (let ((synced-steps nil))
        (dolist (e orig-edges)
          (let ((sa (gethash (pe-from e) op->step))
                (sb (gethash (pe-to e) op->step)))
            (when (and sa sb (< sa sb))
              (pushnew sb synced-steps))))
        (setq bar-c (* (length synced-steps) all-bar-cost)))
      (list :render-pass-count pass-count
            :total (+ ops-c passes-c ram-c bar-c sw-c)
            :ops ops-c :passes passes-c :ram-io ram-c :barriers bar-c :engine-switches sw-c)))

  ;; ---- main solver entry point -----------------------------------------------------------------------------

  (defun passplan-solve (host ops &key (live-outs nil live-outs-p) transient)
    "Plan OPS on declarative HOST -> structured plan plist with :steps, :barriers, :timeline,
     :eliminated-ops, :folded-clears, :async-groups, :cost, :naive-cost, :render-pass-count,
     :naive-render-pass-count, :dag-edges"
    (let* ((h (passplan-host host))
           (orig-vec (passplan-normalize-ops ops))
           (orig-edges (passplan-dag-vec orig-vec))
           (naive (passplan-naive-baseline host orig-vec orig-edges)))
      (multiple-value-bind (live-vec eliminated)
          (passplan-dce orig-vec live-outs live-outs-p transient)
        (let* ((live-edges (passplan-dag-vec live-vec)))
          (passplan-adopt-clear-groups live-vec live-edges)
          (let ((order (passplan-schedule host live-vec live-edges)))
            (multiple-value-bind (steps folded-clears)
                (passplan-group-steps host live-vec order live-edges live-outs live-outs-p transient)
              (multiple-value-bind (barriers timeline bar-cost)
                  (passplan-emit-barriers host steps live-edges)
                (let* ((async-groups (passplan-async-groups host steps live-vec live-edges))
                       (ops-c 0) (passes-c 0) (ram-c 0) (sync-c 0) (sw-c 0) (rp-count 0))
                  (dolist (s steps)
                    (incf ops-c (or (getf s :exec-cost) 0))
                    (incf sw-c (or (getf s :switch-cost) 0))
                    (when (eq (getf s :kind) :render-pass)
                      (incf rp-count)
                      (incf passes-c (or (getf s :pass-cost) 0))
                      (incf ram-c (or (getf s :ram-cost) 0))
                      (incf sync-c (or (getf s :sync-cost) 0))))
                  (list :host host
                        :architecture (getf h :architecture)
                        :original-op-count (length orig-vec)
                        :live-op-count (length live-vec)
                        :eliminated-ops eliminated
                        :folded-clears folded-clears
                        :dag-edges live-edges
                        :steps steps
                        :barriers barriers
                        :timeline timeline
                        :async-groups async-groups
                        :render-pass-count rp-count
                        :naive-render-pass-count (getf naive :render-pass-count)
                        :cost (list :total (+ ops-c passes-c ram-c bar-cost sync-c sw-c)
                                    :ops ops-c :passes passes-c :ram-io ram-c
                                    :barriers bar-cost :in-pass-sync sync-c :engine-switches sw-c)
                        :naive-cost naive)))))))))

  ;; ---- formal bounded verifier -----------------------------------------------------------------------------

  (defun passplan-verify (original-ops plan &key host (live-outs nil live-outs-p) transient)
    "Independently verify PLAN against ORIGINAL-OPS:
       1. Every scheduled op is unique and from ORIGINAL-OPS; every omitted op is provably dead.
       2. Every live RAW, WAR and WAW hazard ordering from ORIGINAL-OPS is preserved.
       3. Every live cross-step dependency edge has causally-ordered barrier coverage for its dirty
          cache domains; every same-pass programmable-blend feedback edge has an in-pass sync; no
          illegal same-pass texture/shader read of an open render target exists.
       4. Every :load-dont-care, :load-clear and :store-dont-care attachment decision is provably safe.
       5. Every :async-groups member set is mutually DAG-independent on mutually :async-with engines.
     -> (:ok :edges-checked E :barriers-checked B :eliminated-checked K :passes-checked P)
     or (:violation :kind KIND :detail MSG :violations (...))"
    (let* ((h-name (or host (getf plan :host)))
           (h (and h-name (passplan-host h-name)))
           (orig-vec (passplan-normalize-ops original-ops))
           (n (length orig-vec))
           (orig-by-id (make-hash-table :test 'eql))
           (orig-idx-by-id (make-hash-table :test 'eql))
           (steps (getf plan :steps))
           (barriers (getf plan :barriers))
           (violations nil)
           (edges-checked 0)
           (barriers-checked 0)
           (elim-checked 0)
           (passes-checked 0))
      (flet ((fail (kind detail &rest extra)
               (push (list* :kind kind :detail detail extra) violations)))
        (dotimes (i n)
          (let ((id (po-id (aref orig-vec i))))
            (setf (gethash id orig-by-id) (aref orig-vec i)
                  (gethash id orig-idx-by-id) i)))
        ;; 1. Collect scheduled op positions (step-idx, intra-pos) and detect duplicates/unknowns
        (let ((op-step (make-hash-table :test 'eql))
              (op-pos (make-hash-table :test 'eql))
              (sched-ops nil)
              (global-pos 0))
          (loop for s in steps for si from 0 do
            (let ((s-ops (if (eq (getf s :kind) :render-pass)
                             (getf s :ops)
                             (list (getf s :op)))))
              (dolist (o s-ops)
                (let ((oid (po-id o)))
                  (cond
                    ((not (gethash oid orig-by-id))
                     (fail :unknown-op (format nil "scheduled op ~D is not in original-ops" oid) :op oid))
                    ((gethash oid op-pos)
                     (fail :duplicate-op (format nil "op ~D scheduled more than once" oid) :op oid))
                    (t
                     (setf (gethash oid op-step) si
                           (gethash oid op-pos) global-pos)
                     (push (gethash oid orig-by-id) sched-ops)
                     (incf global-pos)))))))
          (setq sched-ops (nreverse sched-ops))

          ;; 2. Verify every omitted (eliminated) op is provably dead
          (let ((alive-orig (make-array n :initial-element nil)))
            (dotimes (i n)
              (when (gethash (po-id (aref orig-vec i)) op-pos)
                (setf (aref alive-orig i) t)))
            (dotimes (i n)
              (unless (aref alive-orig i)
                (incf elim-checked)
                (let ((oi (aref orig-vec i)))
                  (when (eq (po-kind oi) :flip)
                    (fail :live-write-eliminated
                          (format nil "observable :flip op ~D was eliminated" (po-id oi))
                          :op (po-id oi)))
                  (let ((writes (remove-if-not #'pa-writes-p (po-accesses oi))))
                    (unless writes
                      (fail :live-write-eliminated
                            (format nil "non-writing op ~D (~(~A~)) was eliminated" (po-id oi) (po-kind oi))
                            :op (po-id oi)))
                    (dolist (w writes)
                      (multiple-value-bind (dead-p why)
                          (passplan-access-dead-after-p orig-vec alive-orig i w live-outs live-outs-p transient)
                        (declare (ignore why))
                        (unless dead-p
                          (fail :live-write-eliminated
                                (format nil "eliminated op ~D (~(~A~)) wrote live resource ~S"
                                        (po-id oi) (po-kind oi) (pa-res w))
                                :op (po-id oi) :res (pa-res w)))))))))

            ;; 3. Build live op vector in original order and check ALL RAW/WAR/WAW hazard orderings
            (let* ((live-orig-list (loop for i below n when (aref alive-orig i) collect (aref orig-vec i)))
                   (live-vec (coerce live-orig-list 'vector))
                   (live-n (length live-vec))
                   (live-edges (passplan-dag-vec live-vec)))
              ;; Exhaustive pairwise conflict order check (independent of edge pruning!)
              (dotimes (i live-n)
                (let* ((oi (aref live-vec i))
                       (pi-pos (gethash (po-id oi) op-pos)))
                  (loop for j from (+ i 1) below live-n
                        for oj = (aref live-vec j)
                        for pj-pos = (gethash (po-id oj) op-pos)
                        do (dolist (a (po-accesses oi))
                             (dolist (b (po-accesses oj))
                               (let ((hk (passplan-access-conflict-kind a b)))
                                 (when hk
                                   (incf edges-checked)
                                   (when (>= pi-pos pj-pos)
                                     (fail :hazard-reordered
                                           (format nil "~A hazard on ~S violated: op ~D scheduled after op ~D"
                                                   hk (pa-res a) (po-id oi) (po-id oj))
                                           :hazard hk :res (pa-res a)
                                           :from (po-id oi) :to (po-id oj))))))))))

              ;; 4. Barrier & cache-domain coverage check over every live DAG edge
              (let* ((m (length steps))
                     (step-arr (coerce steps 'vector))
                     (bmasks (make-array (+ m 1) :initial-element 0)))
                ;; Recompute each barrier's actual mask from host declaration when host is available
                (dolist (b barriers)
                  (let* ((bs (getf b :before-step))
                         (idx (and (integerp bs) (- bs 1)))
                         (bm 0))
                    (when (and idx (>= idx 0) (< idx m))
                      (if h
                          (dolist (pname (getf b :primitives))
                            (let ((bspec (find pname (getf h :barriers) :key (lambda (x) (getf x :name)))))
                              (if bspec
                                  (setq bm (logior bm (getf bspec :mask)))
                                  (fail :unknown-barrier
                                        (format nil "barrier primitive ~S not declared on host ~S" pname h-name)
                                        :primitive pname))))
                          (setq bm (or (getf b :mask) (passplan-domains-mask (getf b :domains)))))
                      (setf (aref bmasks idx) (logior (aref bmasks idx) bm)))))
                (dolist (e live-edges)
                  (let ((sa (gethash (pe-from e) op-step))
                        (sb (gethash (pe-to e) op-step)))
                    (when (and sa sb)
                      (incf barriers-checked)
                      (cond
                        ((> sa sb)
                         (fail :hazard-reordered
                               (format nil "edge ~D -> ~D (~A on ~S) crosses steps backwards (~D > ~D)"
                                       (pe-from e) (pe-to e) (pe-kind e) (pe-res e) sa sb)
                               :from (pe-from e) :to (pe-to e)))
                        ((= sa sb)
                         ;; Same step: must be a render-pass; verify legality of same-pass access
                         (let* ((st (aref step-arr sa))
                                (cons-op (gethash (pe-to e) orig-by-id))
                                (pd (pe-prod-domain e))
                                (cd (pe-cons-domain e)))
                           (cond
                             ((and (eq (pe-kind e) :raw)
                                   (member pd '(:color :depth))
                                   (not (member cd '(:color :depth))))
                              (fail :illegal-same-pass-read
                                    (format nil "op ~D reads render-target ~S in domain ~S inside same pass as writer ~D"
                                            (pe-to e) (pe-res e) cd (pe-from e))
                                    :from (pe-from e) :to (pe-to e) :res (pe-res e)))
                             ((and (po-programmable-blend cons-op)
                                   (eq (pe-kind e) :raw)
                                   (member pd '(:color :depth))
                                   (member cd '(:color :depth)))
                              (unless (find (pe-to e) (getf st :in-pass-syncs)
                                            :key (lambda (x) (getf x :before-op)))
                                (fail :missing-in-pass-sync
                                      (format nil "programmable-blend op ~D reads ~S from op ~D without :tile-read or :pixel-interlock"
                                              (pe-to e) (pe-res e) (pe-from e))
                                      :from (pe-from e) :to (pe-to e) :res (pe-res e)))))))
                        (t
                         ;; Cross-step edge: require causally ordered flush of prod-domain <= inv of cons-domain
                         (let* ((pb (passplan-domain-bit (pe-prod-domain e)))
                                (cb (passplan-domain-bit (pe-cons-domain e)))
                                (b-flush nil)
                                (b-inv nil))
                           (loop for b from (+ sa 1) to sb
                                 when (and (null b-flush) (/= (logand (aref bmasks b) pb) 0))
                                   do (setq b-flush b))
                           (when b-flush
                             (loop for b from b-flush to sb
                                   when (/= (logand (aref bmasks b) cb) 0)
                                     do (setq b-inv b)))
                           (unless (and b-flush b-inv)
                             (fail :missing-barrier
                                   (format nil "missing barrier for ~A edge ~D -> ~D on ~S (~S -> ~S)"
                                           (pe-kind e) (pe-from e) (pe-to e) (pe-res e)
                                           (pe-prod-domain e) (pe-cons-domain e))
                                   :from (pe-from e) :to (pe-to e) :res (pe-res e)
                                   :prod-domain (pe-prod-domain e) :cons-domain (pe-cons-domain e)))))))))

                ;; 5. Load/Store attachment safety verification
                (let* ((sched-vec (coerce sched-ops 'vector))
                       (alive-sched (make-array (length sched-vec) :initial-element t)))
                  (dolist (s steps)
                    (when (eq (getf s :kind) :render-pass)
                      (incf passes-checked)
                      (let* ((s-ops (getf s :ops))
                             (last-op (car (last s-ops)))
                             (last-pos (and last-op (gethash (po-id last-op) op-pos))))
                        (dolist (att (getf s :attachments))
                          (let ((res (getf att :res))
                                (dom (getf att :domain))
                                (lop (getf att :load-op))
                                (sop (getf att :store-op))
                                (first-op nil) (first-acc nil))
                            (dolist (o s-ops)
                              (dolist (a (po-accesses o))
                                (when (and (equal (pa-res a) res) (member (pa-domain a) '(:color :depth)))
                                  (unless first-op (setq first-op o first-acc a)))))
                            (when (and (eq lop :load-dont-care) first-acc
                                       (not (and (eq (pa-mode first-acc) :write)
                                                 (pa-full-overwrite first-acc))))
                              (fail :unsafe-load-dont-care
                                    (format nil "pass ~D uses :load-dont-care on ~S but first access is ~S (full-overwrite ~S)"
                                            (getf s :id) res (pa-mode first-acc) (pa-full-overwrite first-acc))
                                    :pass (getf s :id) :res res))
                            (when (and (eq lop :load-clear)
                                       (not (and first-op (eq (po-kind first-op) :clear)
                                                 first-acc (pa-full-overwrite first-acc))))
                              (fail :unsafe-load-clear
                                    (format nil "pass ~D uses :load-clear on ~S without a leading full-overwrite :clear"
                                            (getf s :id) res)
                                    :pass (getf s :id) :res res))
                            (when (and (eq sop :store-dont-care) last-pos)
                              (let ((any-w (some (lambda (o)
                                                   (some (lambda (a) (and (equal (pa-res a) res) (pa-writes-p a)))
                                                         (po-accesses o)))
                                                 s-ops)))
                                (when any-w
                                  (let ((dummy (make-pass-access :res res :mode :write :domain dom :full-overwrite t)))
                                    (multiple-value-bind (dead-p why)
                                        (passplan-access-dead-after-p sched-vec alive-sched last-pos dummy
                                                                      live-outs live-outs-p transient)
                                      (declare (ignore why))
                                      (unless dead-p
                                        (fail :unsafe-store-dont-care
                                              (format nil "pass ~D elides store (:store-dont-care) on live resource ~S"
                                                      (getf s :id) res)
                                              :pass (getf s :id) :res res)))))))))))))

                ;; 6. Async overlap safety verification
                (when (and h (getf plan :async-groups))
                  (let ((live-id->idx (make-hash-table :test 'eql)))
                    (dotimes (i live-n) (setf (gethash (po-id (aref live-vec i)) live-id->idx) i))
                    (multiple-value-bind (adj reach) (passplan-build-reachability live-n live-id->idx live-edges)
                      (declare (ignore adj))
                      (dolist (grp (getf plan :async-groups))
                        (loop for (a . rest) on grp do
                          (dolist (b rest)
                            (unless (passplan-engines-async-p h-name (getf a :engine) (getf b :engine))
                              (fail :unsafe-async-overlap
                                    (format nil "engines ~S and ~S are not :async-with on ~S"
                                            (getf a :engine) (getf b :engine) h-name)))
                            (dolist (oa (getf a :op-ids))
                              (dolist (ob (getf b :op-ids))
                                (let ((ia (gethash oa live-id->idx))
                                      (ib (gethash ob live-id->idx)))
                                  (when (and ia ib (or (aref (aref reach ia) ib)
                                                       (aref (aref reach ib) ia)))
                                    (fail :unsafe-async-overlap
                                          (format nil "async group contains dependent ops ~D and ~D" oa ob)
                                          :from oa :to ob)))))))))))))))
        (if violations
            (let ((vs (nreverse violations)))
              (list :violation :kind (getf (car vs) :kind) :detail (getf (car vs) :detail) :violations vs))
            (list :ok :edges-checked edges-checked :barriers-checked barriers-checked
                  :eliminated-checked elim-checked :passes-checked passes-checked)))))

  ;; ---- human-readable report -------------------------------------------------------------------------------

  (defun passplan-report (plan &optional original-ops &key (live-outs nil live-outs-p) transient)
    "Print a compact summary of PLAN (steps, load/store ops, barriers, async groups, costs and verification)"
    (let ((c (getf plan :cost)) (nc (getf plan :naive-cost)))
      (format t "passplan ~(~A~) (~(~A~)): ~D -> ~D ops, ~D -> ~D render passes, cost ~D (naive ~D)~%"
              (getf plan :host) (getf plan :architecture)
              (getf plan :original-op-count) (getf plan :live-op-count)
              (getf plan :naive-render-pass-count) (getf plan :render-pass-count)
              (getf c :total) (getf nc :total))
      (format t "  cost breakdown: ops ~D, passes ~D, ram-io ~D, barriers ~D, in-pass-sync ~D, switches ~D~%"
              (getf c :ops) (getf c :passes) (getf c :ram-io)
              (getf c :barriers) (getf c :in-pass-sync) (getf c :engine-switches))
      (dolist (e (getf plan :eliminated-ops))
        (format t "  eliminated op ~D (~(~A~)~A): ~A~%"
                (getf e :id) (getf e :kind)
                (if (getf e :label) (format nil " ~A" (getf e :label)) "")
                (getf e :reason)))
      (dolist (item (getf plan :timeline))
        (cond
          ((eq (car item) :barrier)
           (let ((b (cdr item)))
             (format t "  barrier before step ~D: ~{~(~A~)~^ + ~} (domains~{ ~(~A~)~}, cost ~D)~%"
                     (getf b :before-step) (getf b :primitives) (getf b :domains) (getf b :cost))))
          ((eq (getf item :kind) :render-pass)
           (format t "  step ~D [render-pass ~(~A~), target ~S]: ops ~S~%"
                   (getf item :id) (getf item :engine) (getf item :target-group) (getf item :op-ids))
           (dolist (att (getf item :attachments))
             (format t "    att ~S (~(~A~)): ~(~A~) / ~(~A~)~%"
                     (getf att :res) (getf att :domain) (getf att :load-op) (getf att :store-op)))
           (dolist (sy (getf item :in-pass-syncs))
             (format t "    in-pass sync before op ~D: ~(~A~) on ~S (cost ~D)~%"
                     (getf sy :before-op) (getf sy :mechanism) (getf sy :resources) (getf sy :cost))))
          (t
           (let ((o (getf item :op)))
             (format t "  step ~D [~(~A~) on ~(~A~)]: op ~D~A~%"
                     (getf item :id) (po-kind o) (getf item :engine) (po-id o)
                     (if (po-label o) (format nil " (~A)" (po-label o)) "")))))))
      (dolist (g (getf plan :async-groups))
        (format t "  async overlap:~{ step-~D(~(~A~))~}~%"
                (loop for x in g append (list (getf x :step) (getf x :engine)))))
      (when original-ops
        (let ((v (if live-outs-p
                     (passplan-verify original-ops plan :live-outs live-outs :transient transient)
                     (passplan-verify original-ops plan :transient transient))))
          (if (eq (car v) :ok)
              (format t "  verify: ok (~D hazard checks, ~D barrier edges, ~D eliminated, ~D passes)~%"
                      (getf (cdr v) :edges-checked) (getf (cdr v) :barriers-checked)
                      (getf (cdr v) :eliminated-checked) (getf (cdr v) :passes-checked))
              (format t "  verify: VIOLATION ~(~A~): ~A~%" (getf (cdr v) :kind) (getf (cdr v) :detail)))))))

(defmacro define-pass-host (host &rest props)
  "Declare render-pass & barrier planning host HOST (architecture, engines, pass-cost, barriers)"
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (register-pass-host ',host ',props)))

;;; ---- compile-time presenter query macros (zero run-time cost in lowered C99) -----------------------
;;;
;;; Presenters never hardcode TBDR/IMR heuristics or barrier bitmasks: they query the registered
;;; host model at compile/build time, and every derived strategy is checked by PASSPLAN-VERIFY.

(defmacro passplan-fold-clear-p (host)
  "1 when HOST's passplan model folds a leading full-target clear into :load-clear (cheaper than
   :load-ram + clear op), verified by PASSPLAN-VERIFY, else 0"
  (let* ((ops (list (gfx->pass-op 'clear :id 1 :targets '(:rt))
                    (gfx->pass-op 'draw  :id 2 :targets '(:rt))
                    (gfx->pass-op 'flip  :id 3 :src :rt)))
         (plan (passplan-solve host ops))
         (v (passplan-verify ops plan)))
    (unless (eq (car v) :ok)
      (error "passplan-fold-clear-p ~S: plan failed verify: ~S" host v))
    (let* ((pc (getf (passplan-host host) :pass-cost))
           (folded (find 1 (getf plan :folded-clears) :key (lambda (x) (getf x :id)))))
      (if (and folded (< (getf pc :load-clear) (getf pc :load-ram))) 1 0))))

(defmacro passplan-defer-clear-p (host)
  "1 when HOST's passplan model both eliminates a dead consecutive clear and folds the surviving
   clear into :load-clear, verified by PASSPLAN-VERIFY, else 0"
  (let* ((ops (list (gfx->pass-op 'clear :id 1 :targets '(:rt))
                    (gfx->pass-op 'clear :id 2 :targets '(:rt))
                    (gfx->pass-op 'draw  :id 3 :targets '(:rt))
                    (gfx->pass-op 'flip  :id 4 :src :rt)))
         (plan (passplan-solve host ops))
         (v (passplan-verify ops plan)))
    (unless (eq (car v) :ok)
      (error "passplan-defer-clear-p ~S: plan failed verify: ~S" host v))
    (let ((dead (find 1 (getf plan :eliminated-ops) :key (lambda (x) (getf x :id))))
          (folded (find 2 (getf plan :folded-clears) :key (lambda (x) (getf x :id)))))
      (if (and dead folded) 1 0))))

(defmacro passplan-disjoint-tiles-parallel-p (host)
  "1 when PASSPLAN-DAG proves zero hazard edges between disjoint tile/range writes on HOST
   (so intra-draw tile dispatches need no per-tile flush/acquire barrier)"
  (passplan-host host)
  (let* ((ops (list (gfx->pass-op 'draw :id 1 :targets '((:rt :offset 0 :size 256)))
                    (gfx->pass-op 'draw :id 2 :targets '((:rt :offset 256 :size 256)))))
         (edges (passplan-dag ops)))
    (if (null edges) 1 0)))

(defmacro passplan-barrier-bits (host domains mapping)
  "Resolve the minimum-cost barrier primitives on HOST covering DOMAINS via PASSPLAN-BARRIER-COVER
   and combine their hardware flag expressions from MAPPING ((primitive . expr) ...) at compile time"
  (let* ((doms (if (and (consp domains) (eq (car domains) 'quote)) (cadr domains) domains))
         (map-alist (if (and (consp mapping) (eq (car mapping) 'quote)) (cadr mapping) mapping))
         (mask (passplan-domains-mask doms))
         (cov (passplan-barrier-cover host mask))
         (exprs nil))
    (dolist (p (getf cov :primitives))
      (let ((e (assoc p map-alist)))
        (unless e
          (error "passplan-barrier-bits ~S: chosen primitive ~S missing from mapping ~S" host p map-alist))
        (push (cdr e) exprs)))
    (setq exprs (nreverse exprs))
    (cond ((null exprs) 0)
          ((null (cdr exprs)) (car exprs))
          (t `(logior ,@exprs)))))
