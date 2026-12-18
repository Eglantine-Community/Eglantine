;;;; rsxlow.lisp - the run-time translator lowered to C: GTA SA's programs and precision corner cases (lower_rsxspv).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Prints each module's word count and an FNV-1a hash of its words; the
;;;; counts are those isel_rsxspv_val prints for the same programs under
;;;; ctil --eval.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun low-vp-words ()
    "GTA's vertex programs in one 2176-word program store, and their starts: the
     first moves to slot 300 (it starts at 0, as the second does; it has no branch)"
    (let ((prog (make-list 2176 :initial-element 0)) (starts nil) (k 0))
      (dolist (p isa.rsx::*gta-vps*)
        (destructuring-bind (name start &rest words) p
          (declare (ignore name))
          (when (= (incf k) 1) (setq start 300))
          (push start starts)
          (loop for w in words for i from (* 4 start) do (setf (nth i prog) w))))
      (values prog (reverse starts))))
  (defun low-fp-words ()
    "GTA's fragment programs and a precision program, back to back from #x20000, and their addresses"
    (let ((words nil) (addresses nil) (at #x20000))
      (dolist (ws (append (mapcar #'cddr isa.rsx::*gta-fps*)
                          (list (isa.rsx::fp-memory-words
                                 (list (isa.rsx::fp-assemble 'isa.rsx::mov :dst 1 :half t :sat t :prec 1
                                                             :src0 (isa.rsx::fp-src-bits :input 0) :attr 1)
                                       (isa.rsx::fp-assemble 'isa.rsx::add :dst 0 :prec 2 :scale 1
                                                             :src0 (isa.rsx::fp-src-bits :temp 1 :half t) :p0 1
                                                             :src1 (isa.rsx::fp-src-bits :temp 0) :p1 3 :end t))))))
        (push at addresses)
        (setq words (append words ws))
        (incf at (* 4 (length ws))))
      (values words (reverse addresses)))))

(defmacro low-array (form)
  (let ((w (eval form)))
    `(make-array ,(length w) :element-type '(unsigned-byte 32) :initial-contents ',w)))

(declaim (type (simple-array (unsigned-byte 32) (2176)) *low-vp*))
(defvar *low-vp* (low-array (low-vp-words)))
(defmacro low-fp-count () (length (low-fp-words)))
(defmacro define-low-fp ()
  `(progn (declaim (type (simple-array (unsigned-byte 32) (,(low-fp-count))) *low-fp*))
          (defvar *low-fp* (low-array (low-fp-words)))))
(define-low-fp)
(defmacro low-vp-starts () `(list ,@(nth-value 1 (low-vp-words))))
(defmacro low-fp-addresses () `(list ,@(nth-value 1 (low-fp-words))))

(declaim (type rsx-shade-key *low-key*)
         (type (simple-array u32 (256)) *low-slots*))
(defvar *low-key* (make-rsx-shade-key))
(defvar *low-slots* (make-array 256 :element-type 'u32 :initial-element 0))

(defun low-report (n)
  (declare (type u32 n))
  (let ((h #xCBF29CE484222325))
    (declare (type (unsigned-byte 64) h))
    (dotimes (i n)
      (setq h (rsx-mix h (aref *gs-words* i))))
    (host-write-udec n)
    (host-write-string " words, hash ")
    (host-write-hex h 16)
    (host-newline))
  nil)

(defun low-run-vp (start)
  (declare (type u32 start))
  (setq *gs-use-iface* 1 *gs-harness* 0 *gs-nan-preserve* 0 *gs-denorm-preserve* 0 *gs-allow-fpow* 1)
  (let* ((ok (rsxgrv-vp-stage-graph *low-vp* start 65536 *low-key* *gs-iface* 0))
         (n (if (= ok 1) (grvspv-compile-vs) 0)))
    (declare (type u32 ok n))
    (setq *gs-use-iface* 0)
    (low-report n)))

(defun low-run-fp (addr)
  (declare (type u32 addr))
  (setq *gs-use-iface* 1 *gs-harness* 0 *gs-nan-preserve* 0 *gs-denorm-preserve* 0 *gs-allow-fpow* 1)
  (let* ((nc (rsxgrv-fp-stage-graph addr *low-key* *gs-iface* *low-slots*))
         (n (if (/= nc #xFFFFFFFF) (grvspv-compile-fs) 0)))
    (declare (type u32 nc n))
    (setq *gs-use-iface* 0)
    (low-report n)))

(defmacro low-each-vp ()
  `(progn ,@(mapcar (lambda (s) `(low-run-vp ,s))
                    (eval '(low-vp-starts)))))
(defmacro low-each-fp ()
  `(progn ,@(mapcar (lambda (a) `(low-run-fp ,a))
                    (eval '(low-fp-addresses)))))

(define-entry main "main" ()
  (dotimes (i (length *low-fp*))
    (mem-write 32 (+ #x20000 (* 4 i)) (aref *low-fp* i)))
  (low-each-vp)
  (low-each-fp)
  nil)
#-ctil (main)
