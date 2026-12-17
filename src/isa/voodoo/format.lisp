;;;; format.lisp - the Voodoo's texture and frame buffer formats, as core formats.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; textureMode's formats ([SST1] 5.50's table) as DEFTEXFMTs, code #x14000 + the format
;;;; number; the frame buffer's 565 pixel ([SST1] 3.3, 5.20 format 0). YIQ (1, 9) and the
;;;; palette formats (5, 14) look up nccTable: not described yet (VD-REFUSE texture-format).

(in-package :isa.voodoo)

(deftexfmt vd-rgb332 (:code #x14000 :usage (:texture)) (8 (r 3 unorm) (g 3 unorm) (b 2 unorm)))
(deftexfmt vd-a8 (:code #x14002 :usage (:texture) :channels (a a a a)) (8 (a 8 unorm)))
(deftexfmt vd-i8 (:code #x14003 :usage (:texture) :channels (i i i 1)) (8 (i 8 unorm)))
(deftexfmt vd-ai44 (:code #x14004 :usage (:texture) :channels (i i i a)) (8 (a 4 unorm) (i 4 unorm)))
(deftexfmt vd-argb8332 (:code #x14008 :usage (:texture)) (16 (a 8 unorm) (r 3 unorm) (g 3 unorm) (b 2 unorm)))
(deftexfmt vd-rgb565 (:code #x1400A :usage (:texture :raster)) (16 (r 5 unorm) (g 6 unorm) (b 5 unorm)))
(deftexfmt vd-argb1555 (:code #x1400B :usage (:texture)) (16 (a 1 unorm) (r 5 unorm) (g 5 unorm) (b 5 unorm)))
(deftexfmt vd-argb4444 (:code #x1400C :usage (:texture)) (16 (a 4 unorm) (r 4 unorm) (g 4 unorm) (b 4 unorm)))
(deftexfmt vd-ai88 (:code #x1400D :usage (:texture) :channels (i i i a)) (16 (a 8 unorm) (i 8 unorm)))

(defconstant +vd-format-base+ #x14000)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun vd-texel-encode-form (f)
    "Compile-time encoder expression for Voodoo DEFTEXFMT F from #xAABBGGRR bytes r g b a."
    (let* ((word (first (core::tf-words f)))
           (pos (first word))
           (terms nil))
      (dolist (fld (rest word))
        (let* ((fname (symbol-name (first fld)))
               (bits (second fld))
               (src (cond ((string= fname "A") 'a)
                          ((string= fname "G") 'g)
                          ((string= fname "B") 'b)
                          (t 'r)))
               (shifted (if (= bits 8) src `(ash ,src ,(- bits 8)))))
          (decf pos bits)
          (push (if (= pos 0) shifted `(ash ,shifted ,pos)) terms)))
      (let ((ordered (nreverse terms)))
        (if (= (length ordered) 1) (first ordered) `(logior ,@ordered))))))

(defmacro define-vd-texel-encode ()
  "Define (VD-TEXEL-ENCODE format c) from the Voodoo DEFTEXFMTs (#x14000..#x1400F)."
  (let ((clauses nil)
        (seen nil))
    (dolist (f (reverse core::*texfmts*))
      (let ((code (core::tf-code f)))
        (when (and (<= +vd-format-base+ code) (< code (+ +vd-format-base+ 16))
                   (not (member code seen :test #'eql)))
          (push code seen)
          (push `(,(- code +vd-format-base+) ,(vd-texel-encode-form f)) clauses))))
    `(defun vd-texel-encode (format c)
       "Encode #xAABBGGRR texel C in Voodoo textureMode format FORMAT ([SST1] 5.50)."
       (declare (type u8 format) (type u32 c))
       (let ((r (ldb (byte 8 0) c)) (g (ldb (byte 8 8) c))
             (b (ldb (byte 8 16) c)) (a (ldb (byte 8 24) c)))
         (declare (type u32 r g b a))
         (case format
           ,@(nreverse clauses)
           (t (logior (ash a 8) r)))))))
(define-vd-texel-encode)
