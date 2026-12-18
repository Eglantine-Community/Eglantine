;;;; fxup.lisp - the FidelityFX upscaler's CPU passes (src/lib/fxup.lisp) on hand-built images: each case a
;;;; result that does not depend on the last bit of sin, and the FNV-1a vectors.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Evaluated (lib_fxup) and lowered to C (lower_lib_fxup); both print the same. Each line names a case and says ok
;;;; or WRONG. The cases: a 1x1 image upscaled to 1x1 gives its pixel; a flat 2x2 image upscaled to 4x4 with a jitter
;;;; stays flat (every tap has the same value, so the deringing clamp gives it back exactly); RCAS with a sharpness of
;;;; 0 changes nothing; RCAS of a flat image with a sharpness of 0.5 changes nothing (the lobe is -1/8 and both sides
;;;; of the division are exact); FNV-1a of "a" and of no bytes. No game content: every image is written here.
(in-package :lib)

(defvar *fxu-fails* 0)

(defun fxu-check (what ok)
  (declare (type u32 ok))
  (host-write-string what)
  (if (= ok 1)
      (host-write-string " ok")
      (progn (setq *fxu-fails* (+ *fxu-fails* 1)) (host-write-string " WRONG")))
  (host-newline))

(defun fxu-put-px (ea r g b a)
  "the RGBA pixel (R, G, B, A) at EA"
  (declare (type u64 ea) (type u32 r g b a))
  (mem-write 8 ea r)
  (mem-write 8 (+ ea 1) g)
  (mem-write 8 (+ ea 2) b)
  (mem-write 8 (+ ea 3) a))

(defun fxu-px-is (ea r g b a)
  "1 when the RGBA pixel at EA is (R, G, B, A)"
  (declare (type u64 ea) (type u32 r g b a))
  (if (and (= (mem-read 8 ea) r) (= (mem-read 8 (+ ea 1)) g)
           (= (mem-read 8 (+ ea 2)) b) (= (mem-read 8 (+ ea 3)) a))
      1
      0))

(defun fxu-bytes-is (ea n seed)
  "1 when the N bytes at EA are the RGBA of a flat image whose channels are 100 and 255 (alpha) for every pixel"
  (declare (type u64 ea) (type u32 n seed))
  (let ((r 1))
    (declare (type u32 r))
    (dotimes (i n)
      (let ((want (if (= (logand i 3) 3) 255 seed)))
        (declare (type u32 want))
        (unless (= (mem-read 8 (+ ea i)) want) (setq r 0))))
    r))

(define-entry main "main" ()
  (setq *fxu-fails* 0)
  ;; 1x1 to 1x1, no jitter: the one pixel, as the shim's clamp to the 2x2 neighbourhood gives it back
  (let ((src (stage-alloc 16)) (out (stage-alloc 16)))
    (declare (type u64 src out))
    (fxu-put-px src 10 200 77 255)
    (fxu-spatial src 1 1 1 1 0 0 out)
    (fxu-check "upscale 1x1 to 1x1, no jitter: the pixel" (fxu-px-is out 10 200 77 255)))
  ;; 2x2 flat to 4x4 with the jitter (0.25, -0.25): every output pixel is the flat value, 100 and alpha 255
  (let ((src (stage-alloc 64)) (out (stage-alloc 128)))
    (declare (type u64 src out))
    (dotimes (i 4) (fxu-put-px (+ src (* 4 i)) 100 100 100 255))
    (fxu-spatial src 2 2 4 4 #x3E800000 #xBE800000 out)
    (fxu-check "upscale flat 2x2 to 4x4 with a jitter: flat" (fxu-bytes-is out 64 100)))
  ;; RCAS with a sharpness of 0 does nothing
  (let ((img (stage-alloc 64)))
    (declare (type u64 img))
    (fxu-put-px img 10 20 30 40)
    (fxu-put-px (+ img 4) 200 100 50 0)
    (fxu-put-px (+ img 8) 7 7 7 7)
    (fxu-rcas img 3 1 0)
    (fxu-check "RCAS with sharpness 0: unchanged"
               (* (fxu-px-is img 10 20 30 40)
                  (* (fxu-px-is (+ img 4) 200 100 50 0) (fxu-px-is (+ img 8) 7 7 7 7)))))
  ;; RCAS of a flat 3x3 image with sharpness 0.5: unchanged (lobe -1/8; (100 - 50) / (1 - 1/2) = 100, all exact)
  (let ((img (stage-alloc 64)))
    (declare (type u64 img))
    (dotimes (i 9) (fxu-put-px (+ img (* 4 i)) 100 100 100 255))
    (fxu-rcas img 3 3 #x3F000000)
    (fxu-check "RCAS of a flat 3x3 image, sharpness 0.5: flat" (fxu-bytes-is img 36 100)))
  ;; FNV-1a, 64 bits: the offset basis for no bytes, and the published value for "a" (0xaf63dc4c8601ec8c)
  (let ((buf (stage-alloc 16)))
    (declare (type u64 buf))
    (mem-write 8 buf 97)
    (fxu-check "FNV-1a of no bytes: the offset basis"
               (if (= (fxu-fnv buf 0) #xCBF29CE484222325) 1 0))
    (fxu-check "FNV-1a of a: af63dc4c8601ec8c"
               (if (= (fxu-fnv buf 1) #xAF63DC4C8601EC8C) 1 0)))
  (if (= *fxu-fails* 0)
      (host-write-string "all ok")
      (progn (host-write-udec *fxu-fails*) (host-write-string " WRONG")))
  (host-newline))
