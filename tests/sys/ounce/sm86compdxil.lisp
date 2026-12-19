;;;; sm86compdxil.lisp - Switch 2 SM86 compute emitters onto DXIL (MXDXIL + mxdx12comp.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A compute program with S2R, BAR, shared memory, UIADD3, HFMA2, and HMMA translates through MXDXIL's
;;;; custom compute emitters, and its HMMA uses the shared out-of-line helper function.

(in-package :isel)

(defun s86compdx-run (items)
  (let* ((prog (isa.nvsass::sm86-program
                (mapcar (lambda (it)
                          (if (symbolp it) it
                              (cons (intern (symbol-name (car it)) :isa.nvsass) (cdr it))))
                        items)
                :code 0))
         (x (make-mxdxil-xl))
         (n (length prog)))
    (declare (type (unsigned-byte 32) n))
    (dotimes (i n)
      (setf (aref (mxdxil-code x) i) (aref prog i)))
    (setf (mxdxil-stage x) (gfx-code shade-stage compute)
          (mxdxil-parts x) 1
          (mxdxil-unit-base x) 0
          (mxdxil-unit-count x) 20
          (mxdxil-tex-types x) 0
          (mxdxil-comp-tx x) 32
          (mxdxil-comp-ty x) 1
          (mxdxil-comp-tz x) 1
          (aref (mxdxil-part-entry x) 0) 0
          (aref (mxdxil-part-end x) 0) n)
    (let ((len (mxdxil-translate-parts x 0)))
      (declare (type (unsigned-byte 32) len))
      (when (= len 0)
        (error "compute translation refused: why ~D pc ~D op ~D"
               (mxdxil-why x) (mxdxil-fail-pc x) (mxdxil-fail-op x)))
      x)))

(let* ((x (s86compdx-run
           '((s2r :rd 0 :sr #x21)
             (bar)
             (sts-nou :ra 0 :data 0 :offset 0 :ur 0 :kind 4 :stride 0 :b91 0)
             (lds :rd 1 :ra 0 :ur 63 :offset 0 :kind 4 :stride 0 :b91 0)
             (uiadd3-rr :rd 2 :ra 1 :rb 0 :rc 63 :a-neg 0)
             (hfma2-ir :rd 3 :ra 0 :f60w2 3 :rc 1 :a-neg 0 :a-abs 0 :f74w2 0
                       :b77 0 :b78 0 :b79 1 :f81w2 0 :b83 0 :b84 0 :b85 0 :b86 0
                       :f87w3 7 :b90 0)
             (hmma :rd 4 :ra 0 :rb 2 :rc 6 :f72w19 8)
             (exit))))
       (m (mxdxil-m x)))
  (unless (and (= (mxdxil-comp-hmma-used x) 1)
               (= (isa.dxil::dxm-need-helper m) 1))
    (error "HMMA did not emit the shared helper"))
  (format t "PASS: ounce_sm86compdxil~%"))
