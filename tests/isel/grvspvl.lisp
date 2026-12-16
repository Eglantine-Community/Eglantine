;;;; grvspvl.lisp - grvspvk.lisp's graphs compiled by the SPIR-V back end lowered to C: each module's words and hash, as the evaluator's.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; src/isel/grvspv.lisp runs in the kit, so it is static Lisp: this file, lowered (tests/lowcmp.cmake), must
;;;; print what the evaluator prints, and the hashes are tests/isel/grvspv.lisp's (golden isel_grvspv.out).

(in-package :isel)

(defun gsl-hash (n)
  "the FNV-1a hash of the module's first N words"
  (declare (type u32 n))
  (let ((h #x811C9DC5))
    (declare (type u32 h))
    (dotimes (i n h)
      (setq h (wrap 32 (* (logxor h (aref *gs-words* i)) #x01000193))))))

(defun gsl-all ()
  (dotimes (k 6)
    (gsl-one k)))

(defun gsl-one (k)
  (declare (type u32 k))
  (gst-graph k)
  (let ((n (grvspv-compile)))
    (declare (type u32 n))
    (host-write-string "graph ")
    (host-write-udec k)
    (if (= n 0)
        (progn (host-write-string ": refused, why ") (host-write-udec *grvspv-why*)
               (host-write-string ", kind ") (host-write-udec *grvspv-why-kind*))
        (progn (host-write-string ": ") (host-write-udec n) (host-write-string " words, hash ")
               (host-write-hex (gsl-hash n) 8) (host-write-string ", float ") (host-write-udec *gs-float*)))
    (host-newline)))

(define-entry main "main" ()
  (gsl-all))
