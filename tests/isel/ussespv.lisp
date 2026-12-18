;;;; ussespv.lisp - USSE programs -> core:grv: the plans, and every covering against the USSE semantics (isel_ussespv).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each covering's grv plan (src/isel/ussegrv.lisp: USSEGRV-PLAN-VALUE) is evaluated step by step with
;;;; GRV-FOLD and compared with the USSE operation's lane body on special and pseudo-random floats and words.

(in-package :isel)

;; *SEED* is tile.lisp's (isel, loaded first: a DEFVAR here never set it), so these samples continue its sequence
;; RND is tile.lisp's

(defparameter *specials*
  (list #x00000000 #x80000000 #x3F800000 #xBF800000 #x7F800000 #xFF800000 #x7FC00000 #x00000001 #x80400000
        #x3F000000 #x40490FDB #xC2C80000 #x4B000001 #x3EAAAAAB))

(defun sample (k kind)
  (cond ((eq kind :u32) (if (< k 6) (nth k '(0 1 #xFFFFFFFF #x80000000 31 32)) (rnd 32)))
        ((< k (length *specials*)) (nth k *specials*))
        (t (logior (ash (rnd 1) 31) (ash (+ 110 (rnd 4)) 23) (rnd 23)))))

(defun nan-p (a) (and (= (ldb (byte 8 23) a) 255) (/= (ldb (byte 23 0) a) 0)))
(defun close-p (a b) (or (= a b) (and (nan-p a) (nan-p b))))

;; the static leaves (the decoded types) as variables, and a value for each: a type of the operand model
(defparameter *leaf-vars*
  (loop for leaf in *usse-static-leaves* for k from 0 collect (cons leaf (intern (format nil "TYPE~D" k) :isel))))

(print-ussegrv-plans)

(let ((plans 0) (checked 0) (skipped 0) (failed nil))
  (dolist (p (ussegrv-plans))
    (when (third p)
      (incf plans)
      (let* ((insn (find-insn 'isa.usse::usse (first p))) (kind (second p))
             (plan (sixth p)) (static (mentions-p plan '(:static))))
        (multiple-value-bind (params body) (usse-lane-map-static insn)
          (let ((body (sublis *leaf-vars* body :test #'equal)) (plan (sublis *leaf-vars* plan :test #'equal)))
            (dotimes (s (if static 1000 60))
              (let* ((vals (loop for i below (length params)
                                 collect (sample (if (< s 14) (mod (+ s (* 5 i)) 14) (+ 14 s))
                                                 (if (and static (oddp (floor s 2))) (if (eq kind :f32) :u32 :f32) kind))))
                     (fields (and static (mapcar (lambda (f) (list (first f) (rnd (third f)))) (insn-fields insn))))
                     (o (and static (isa.usse::usse-enc-decode
                                     (apply #'isa-encode 'isa.usse::usse (first p)
                                            (loop for (f v) in fields
                                                  append (list (intern (symbol-name f) :keyword) v))))))
                     (refused (and static (/= (isa.usse:usse-exc isa.usse::*usse-enc-cpu*) 0)))
                     (word (if static
                               (append fields
                                       (loop for l in *leaf-vars* for k from 0
                                             collect (list (cdr l) (aref (isa.usse:uo-type o) k)))
                                       (list (list 'isa.usse::cpu nil)))
                               nil))
                     (bindings (append (mapcar #'list params vals) word))
                     (got (if refused :none (ussegrv-plan-value plan bindings))))
                (if (eq got :none)
                    (incf skipped)
                    (let ((want (eval `(let ,bindings (declare (ignorable ,@(mapcar #'first bindings))) ,body))))
                      (incf checked)
                      (unless (close-p (ldb (byte 32 0) want) (ldb (byte 32 0) got))
                        (pushnew (list (first p) bindings want got) failed :key #'first)))))))))))
  (format t "coverings: ~D, ~D samples, each against the USSE semantics (~D outside a plan)~@[; differ: ~S~]~%"
          plans checked skipped failed)
  (when failed (error "FAILED")))
