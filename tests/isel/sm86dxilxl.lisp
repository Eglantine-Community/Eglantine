;;;; sm86dxilxl.lisp - SM86's run-time DXIL translator from its shared declaration (isel_sm86dxil_xl).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The Switch 2's Direct3D 12 build defines mxdx12.lisp's MXDXIL from SM86's one declaration
;;;; (sm86spv.lisp, DEFINE-SM86-TRANSLATOR :ir :dxil), the one its SPIR-V translator comes from. Here that
;;;; declaration is instantiated as DXIL and translates SM86 compute programs (sm86spvcore.lisp's), each
;;;; checked as a DXBC container (magic, length, its five parts), or refused with the translator's reason
;;;; (gpuxl.lisp: 2 no plan on DXIL's tiles yet, IMAD.WIDE's here; 18 not listed). Each line: the
;;;; program, then its size or the reason.

(in-package :isel)

(define-sm86-translator sm86dxt :ir :dxil)

(defun s86dx-asm (items)
  (coerce (isa.nvsass::sm86-program
           (mapcar (lambda (it) (if (symbolp it) it (cons (intern (symbol-name (car it)) :isa.nvsass) (cdr it))))
                   items)
           :code 0)
          'list))

(defun s86dx-u32 (buf off)
  (logior (aref buf off) (ash (aref buf (+ off 1)) 8) (ash (aref buf (+ off 2)) 16) (ash (aref buf (+ off 3)) 24)))

(defun s86dx-run (x name items)
  (let ((words (s86dx-asm items)))
    (loop for w in words for i from 0 do (setf (aref (sm86dxt-code x) i) w))
    (let ((len (sm86dxt-translate x (length words) 0 1)) (b (sm86dxt-words x)))
      (cond ((= len 0)
             (format t "~A: refused, why ~D at pc ~D~%" name (sm86dxt-why x) (sm86dxt-fail-pc x)))
            ((not (and (>= len 64) (= (s86dx-u32 b 0) isa.dxil::+dxil-dxbc-magic+) (= (s86dx-u32 b 24) len)
                       (= (s86dx-u32 b 28) 5)))
             (error "~A: not a DXBC container of 5 parts (~D bytes)" name len))
            (t (format t "~A: ~D bytes, 5 parts~%" name len))))))

(let ((x (make-sm86dxt-xl)))
  (s86dx-run x "int and float, combined modifiers"
             '((iadd3-rr :rd 10 :ra 1 :rb 2 :rc 3 :a-neg 1)
               (imad-rr :rd 12 :ra 1 :rb 2 :rc 3)
               (fadd-rr :rd 14 :ra 1 :rb 2 :b-neg 1 :sat 1)
               (ffma-rr :rd 15 :ra 1 :rb 2 :rc 3 :ftz 1 :b-neg 1)
               (exit)))
  (s86dx-run x "wide and high imad, flo, sgxt, prmt"
             '((imad-wide-rr :rd 4 :ra 1 :rb 2 :rc 3 :p 0)
               (imad-hi-rr :rd 6 :ra 1 :rb 2 :rc 3 :p 2 :signed 1 :c-neg 1)
               (flo-rr :rd 7 :rb 1 :signed 1 :sh 1)
               (sgxt-rr :rd 8 :ra 1 :rb 2 :signed 1)
               (prmt-rr :rd 10 :ra 1 :rb 2 :rc 3 :mode 0)
               (exit)))
  ;; FSWZADD is not in *SM86SPV-NAMES*: refused as unlisted, as on SPIR-V (sm86spvcore.lisp)
  (s86dx-run x "an unlisted instruction" '((fswzadd :rd 4 :ra 1 :f64w8 2 :f32w8 #x00) (exit))))
