;;;; picaspv.lisp - PICA200 programs -> core:grv: the plans, and every covering against the PICA's semantics (isel_picaspv).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each covering's grv plan (src/isel/picagrv.lisp: PICAGRV-PLAN) is constant-folded through GRV-FOLD on
;;;; special and pseudo-random floats and compared against the PICA operation's lane body (PICA-LANE-MAP).

(in-package :isel)

;; *SEED* is tile.lisp's (isel, loaded first: a DEFVAR here never set it), so these samples continue its sequence
;; RND is tile.lisp's

(defparameter *specials*
  (list #x00000000 #x80000000 #x3F800000 #xBF800000 #x7F800000 #xFF800000 #x7FC00000 #x00000001 #x80400000
        #x3F000000 #x40490FDB #xC2C80000 #x4B000001 #x3EAAAAAB))

(defun sample (k)
  (if (< k (length *specials*))
      (nth k *specials*)
      (logior (ash (rnd 1) 31) (ash (+ 110 (rnd 4)) 23) (rnd 23))))

(defun nan-p (a) (and (= (ldb (byte 8 23) a) 255) (/= (ldb (byte 23 0) a) 0)))
(defun close-p (a b) (or (= a b) (and (nan-p a) (nan-p b))))

(print-picagrv-plans)

(let ((plans 0) (checked 0) (failed nil))
  (dolist (p (picagrv-plans))
    (when (second p)
      (incf plans)
      (let* ((insn (find-insn 'isa.pica::pica (first p)))
             (idx (insn-index insn))
             (sources (fifth p)))
        (multiple-value-bind (params body) (pica-lane-map insn)
          (dotimes (s 60)
            (let* ((vals (loop for i below (length params)
                               collect (sample (if (< s 14) (mod (+ s (* 5 i)) 14) (+ 14 s)))))
                   (want (eval `(let ,(mapcar #'list params vals) (declare (ignorable ,@params)) ,body)))
                   (slots (make-array 3 :initial-element 0)))
              (grv-reset)
              (loop for param in params for v in vals
                    for slot = (- (second (cdr (assoc param sources))) 1)
                    do (setf (aref slots slot) (grv "const" :imm v)))
              (let* ((res (picagrv-plan idx (aref slots 0) (aref slots 1) (aref slots 2)))
                     (got (if (grv-const-p res) (grv-imm-of res) (error "~A: plan did not fold" (first p)))))
                (incf checked)
                (unless (close-p (ldb (byte 32 0) want) (ldb (byte 32 0) got))
                  (pushnew (list (first p) vals want got) failed :key #'first)))))))))
  (format t "coverings: ~D, ~D samples, each against the PICA semantics~@[; differ: ~S~]~%" plans checked failed)
  (when failed (error "FAILED")))
