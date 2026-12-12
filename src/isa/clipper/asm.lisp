;;;; asm.lisp - a CLIPPER assembler at transpile time, for the tests: rows of sem.lisp to parcels.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; (clipper-assemble ORIGIN ITEMS) -> the 16-bit parcels, a list, and the
;;;; labels, an alist. An item is a label (a keyword), (:parcel V ...),
;;;; (:word V ...) (32 bits each, the low parcel first), or (NAME OPERAND...):
;;;; NAME a row of sem.lisp, the operands in the order of its :asm fields.
;;;; LO and HI, the halves of a 32-bit field, take one operand. An operand is
;;;; an integer, a label (its address) or (:rel LABEL) (the label less the
;;;; instruction's address, for the PC-relative modes). The parcels come from
;;;; the encodings (core's ISA-ENCODE): nothing here repeats a code.

(in-package :isa.clipper)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun clipper-item-bytes (it)
    (cond ((keywordp it) 0)
          ((eq (car it) :parcel) (* 2 (length (cdr it))))
          ((eq (car it) :word) (* 4 (length (cdr it))))
          (t (clipper-op-bytes (or (find (car it) (clipper-ops) :key #'clipper-op-name)
                                   (error "clipper-assemble: no row ~S" (car it)))))))

  (defun clipper-encode (name operands pc labels)
    "the parcels of the row NAME with OPERANDS at PC"
    (let* ((op (find name (clipper-ops) :key #'clipper-op-name))
           (fields (remove-if-not #'symbolp (clipper-op-asm op)))
           (plist nil))
      (flet ((value (v)
               (cond ((integerp v) v)
                     ((keywordp v) (or (cdr (assoc v labels)) (error "clipper-assemble: no label ~S" v)))
                     ((and (consp v) (eq (car v) :rel))
                      (- (or (cdr (assoc (second v) labels)) (error "clipper-assemble: no label ~S" v)) pc))
                     (t (error "clipper-assemble: operand ~S" v)))))
        (loop while fields
              do (let ((f (pop fields)))
                   (when (null operands) (error "clipper-assemble: ~S takes more operands" name))
                   (let ((x (value (pop operands))))
                     (if (string= (symbol-name f) "LO")
                         (progn (pop fields)
                                (setq plist (list* :lo (ldb (byte 16 0) x) :hi (ldb (byte 16 16) x) plist)))
                         (let ((width (if (member (symbol-name f) '("D" "IMM") :test #'string=)
                                          (if (search "r1:4 d:12" (clipper-op-encoding op)) 12 16)
                                          nil)))
                           (setq plist (list* (intern (symbol-name f) :keyword)
                                              (if width (ldb (byte width 0) x) x)
                                              plist)))))))
        (when operands (error "clipper-assemble: ~S has too many operands" name))
        (let ((w (apply #'isa-encode 'clipper name plist)))
          (loop for k below (/ (clipper-op-bytes op) 2)
                collect (ldb (byte 16 (- 48 (* 16 k))) w))))))

  (defun clipper-assemble (origin items)
    "the parcels of ITEMS placed at ORIGIN"
    (let ((labels nil) (pc origin) (out nil))
      (dolist (it items)
        (if (keywordp it) (push (cons it pc) labels) (incf pc (clipper-item-bytes it))))
      (setq pc origin)
      (dolist (it items)
        (cond ((keywordp it) nil)
              ((eq (car it) :parcel) (dolist (v (cdr it)) (push (ldb (byte 16 0) v) out)))
              ((eq (car it) :word) (dolist (v (cdr it))
                                     (push (ldb (byte 16 0) v) out) (push (ldb (byte 16 16) v) out)))
              (t (dolist (p (clipper-encode (car it) (cdr it) pc labels)) (push p out))))
        (incf pc (if (keywordp it) 0 (clipper-item-bytes it))))
      (values (nreverse out) labels))))
