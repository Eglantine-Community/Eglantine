;;;; lanes.lisp - what it costs to read and write a value in a lane of a wider register, from the host's forms.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A value of W bits can live in a lane of a host register view of UW bits: its bits LSB .. LSB + W - 1
;;;; (src/core/regs.lisp's slots: the upper half of x86's ymm n is the unit ymmh n). To use it, the code gets
;;;; it out, (bit-field u LSB W), and puts it back, (dpb v (byte W LSB) u). Nobody writes those moves or their
;;;; prices by hand: LANE-ACCESS asks the host table's :lane-forms for its forms of that shape, proves each with
;;;; its immediate against the expression (PROVE-SAME), and keeps the cheapest proved under the build's cost
;;;; model. A lane no form gets or puts is no place for a value (the caller leaves it out). The lane at LSB 0
;;;; of a view whose low part is a register of W bits (x86's xmm n in ymm n) is that register: no form.
;;;;
;;;; The tree cover has no kind of more than 128 bits yet, so the moves are covers of one form each, found
;;;; and proved here, as a tile's body is matched there; the prices are the cost model's, as the cover's are.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)

  (defun lane-reference (op w lsb)
    "the expression of OP (:get or :put) of a W-bit lane at LSB of U, V the value put"
    (ecase op
      (:get `(bit-field u ,lsb ,w))
      (:put `(dpb v (byte ,w ,lsb) u))))

  (defun lane-access (host op uw w lsb &key (reg 0) (imms '(0 1 2 3)) (model nil model-p))
    "-> (cost form imm) of the cheapest form of HOST (a table) that does OP (:get or :put) on the W-bit lane
     at LSB of a UW-bit register view, register REG of its file, proved for its immediate (one of IMMS), or
     nil when none does. At LSB 0, :put also accepts two-UW-bit blend forms whose low W bits of one operand
     replace lane 0 of the other while preserving upper lanes."
    (let ((forms (funcall (host-entry host :lane-forms (lambda () nil))))
          (runs-p (and model-p (host-entry host :lane-form-runs-p nil)))
          (best nil))
      (dolist (c forms best)
        (destructuring-bind (name cost (dest . dw) ins imm body-fn room) c
          (let* ((widths (sort (mapcar #'cdr ins) #'>))
                 (blend-p (and (eq op :put) (= lsb 0) (= dw uw) (equal widths (list uw uw)))))
            (when (and cost (< reg room)
                       (or (null runs-p) (funcall runs-p name model))
                       (or blend-p
                           (ecase op
                             (:get (and (= dw w) (equal widths (list uw))))
                             (:put (and (= dw uw) (equal widths (list uw w)))))))
              (dolist (i (if imm imms '(0)))
                (let ((e (funcall body-fn i)))
                  (when (and e (not (eq e :unknown)) (or (null best) (< cost (first best))))
                    (let ((pairs (if blend-p
                                     (list (cons (caar ins) (caadr ins)) (cons (caadr ins) (caar ins)))
                                     (list (cons (car (find uw ins :key #'cdr))
                                                 (and (eq op :put) (car (find w ins :key #'cdr))))))))
                      (dolist (uv pairs)
                        (when (or (null best) (< cost (first best)))
                          (let* ((ref (sublis (list (cons 'u (car uv))
                                                    (cons 'v (if blend-p `(wrap ,w ,(cdr uv)) (cdr uv))))
                                              (lane-reference op w lsb)))
                                 (r (prove-same ref `(wrap ,dw ,e) :fields (append ins (list (cons dest dw)))
                                                                   :reg-width dw)))
                            (when (eq (car r) :proved)
                              (setq best (list cost name (and imm i)))))))))))))))))

  (defun lane-preserve-price (host uw w &optional (reg 0) (model nil model-p))
    "-> (cost form imm) of the cheapest proved HOST form that writes lane 0 (W bits) into a UW-bit view
     while preserving its upper bits (e.g. a lane-0 insert or blend), or nil"
    (let ((imms '(0 1 2 3 #x03 #x0C #x0F #xF0)))
      (if model-p
          (lane-access host :put uw w 0 :reg reg :imms imms :model model)
          (lane-access host :put uw w 0 :reg reg :imms imms))))

  (defun lane-price (host uw w lsb &optional (reg 0) (model nil model-p))
    "-> (values get put): LANE-ACCESS's (cost form imm) of each for register REG, or nil; the lane at LSB 0
     is the view's low register, got and put by no form, (0 nil nil)"
    (if (= lsb 0)
        (values (list 0 nil nil) (list 0 nil nil))
        (if model-p
            (values (lane-access host :get uw w lsb :reg reg :model model)
                    (lane-access host :put uw w lsb :reg reg :model model))
            (values (lane-access host :get uw w lsb :reg reg)
                    (lane-access host :put uw w lsb :reg reg)))))

  (defun lane-form-stem (sym)
    "mnemonic stem of host form symbol SYM (before the first dot)"
    (let* ((s (symbol-name sym))
           (dot (position #\. s)))
      (if dot (subseq s 0 dot) s)))

  (defun lane-wide-fusion (host narrow-name uw &key (reg 0) (model nil model-p))
    "-> (:narrow narrow-name :wide wide-name :narrow-cost c-narrow :wide-cost c-wide :lanes k
         :room wide-room :narrow-room narrow-room) for the cheapest proved UW-bit host vector form
     whose K = UW / W consecutive W-bit lanes each compute NARROW-NAME's W-bit semantics independently
     (each lane proved by SAT via PROVE-SAME), or nil when no proved wide fusion exists."
    (let* ((forms (funcall (host-entry host :lane-forms (lambda () nil))))
           (runs-p (and model-p (host-entry host :lane-form-runs-p nil)))
           (nform (find narrow-name forms :key #'first :test #'eq)))
      (when nform
        (destructuring-bind (n-name n-cost (n-dest . w) n-ins n-imm n-body-fn n-room) nform
          (declare (ignore n-dest))
          (when (and n-cost (null n-imm) (> uw w) (zerop (mod uw w))
                     (every (lambda (o) (= (cdr o) w)) n-ins))
            (let* ((k (floor uw w))
                   (arity (length n-ins))
                   (en (funcall n-body-fn 0))
                   (nstem (lane-form-stem n-name))
                   (cands (remove-if-not
                           (lambda (c)
                             (destructuring-bind (wn wc (wd . wdw) wins wimm wfn wroom) c
                               (declare (ignore wn wd wfn))
                               (and wc (null wimm) (< reg wroom) (= wdw uw)
                                    (= (length wins) arity)
                                    (every (lambda (o) (= (cdr o) uw)) wins)
                                    (or (null runs-p) (funcall runs-p (first c) model)))))
                           forms))
                   (sorted (sort (copy-list cands)
                                 (lambda (a b)
                                   (let ((sa (string= (lane-form-stem (first a)) nstem))
                                         (sb (string= (lane-form-stem (first b)) nstem)))
                                     (cond ((and sa (not sb)) t)
                                           ((and sb (not sa)) nil)
                                           (t (< (second a) (second b))))))))
                   (best nil))
              (when (and en (not (eq en :unknown)))
                (dolist (c sorted best)
                  (destructuring-bind (wn wc (wd . wdw) wins wimm wfn wroom) c
                    (declare (ignore wdw wimm))
                    (when (or (null best) (< wc (getf best :wide-cost)))
                      (let ((ew (funcall wfn 0)))
                        (when (and ew (not (eq ew :unknown)))
                          (let ((orders (if (= arity 2)
                                            (list wins (list (second wins) (first wins)))
                                            (list wins))))
                            (dolist (ord orders)
                              (when (or (null best) (< wc (getf best :wide-cost)))
                                (when (loop for lane below k
                                            for lsb = (* lane w)
                                            always (let* ((subs (mapcar (lambda (ni wi)
                                                                          (cons (car ni) `(bit-field ,(car wi) ,lsb ,w)))
                                                                        n-ins ord))
                                                          (ref `(wrap ,w ,(sublis subs en)))
                                                          (got `(bit-field (wrap ,uw ,ew) ,lsb ,w))
                                                          (r (prove-same ref got
                                                                         :fields (append wins (list (cons wd uw)))
                                                                         :reg-width uw)))
                                                     (eq (car r) :proved)))
                                  (setq best (list :narrow n-name :wide wn
                                                   :narrow-cost n-cost :wide-cost wc
                                                   :lanes k :room wroom :narrow-room n-room)))))))))))))))))))
