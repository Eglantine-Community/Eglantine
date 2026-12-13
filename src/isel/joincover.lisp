;;;; joincover.lisp - a host's DEFREGS :join views in the cover: a value of a joined register is its parts.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A host's :join view (the UNIVAC 1219's A, AU above AL; x86's YMM, YMMH above XMM) is one register to the
;;;; host's instructions, and its parts are registers of their own. The cover gets a value into the view through
;;;; its parts, two things it read nowhere before (the report on RV32I on the 1219, gap G2):
;;;;
;;;;   - a view tile of no cost: (:rf VIEW w) is its parts at their places, (logior (ash HIGH at) LOW), each part
;;;;     an operand of its file's kind (JOIN-VIEW-TILES);
;;;;   - an alternative: a value wanted as the view is that spelling of it, each part its bits
;;;;     (wrap w (ash x (- at))) (JOIN-VIEW-ALTERNATIVES). The cover takes an alternative as it is, with no SIMP,
;;;;     which would fold the parts back into the value.
;;;;
;;;; The parts and their places come from core's REGS-SLOTS (src/core/regs.lisp): the slots of a view from its low
;;;; bits up, so a view of more than two parts is read the same. JOIN-VIEW-HOST adds both to a host table. A view
;;;; tile is no host instruction: a plan's view node is where the parts already are, and a recompiler emits
;;;; nothing for it.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(join-view-parts join-view-tiles join-view-alternatives join-view-host join-view-op-p))

  (defun join-view-parts (isa view)
    "-> ((file at width) ...): the parts of ISA's :join view VIEW from its low bits up, each its file's name, the
     place of its bits in the view and their number (core's REGS-SLOTS)"
    (let* ((units (core:regs-units isa))
           (f (core::regs-file isa view))
           (at 0))
      (loop for (u nil w) in (core:regs-slots isa view (and (core::rf-count f) 0))
            collect (prog1 (list (getf (aref units u) :file) at w) (incf at w)))))

  (defun join-file-kind (file isa)
    "the operand kind of a register of ISA's FILE, a view or a part: (:rf FILE width), as FILE-KIND gives an
     operand file's (FILE-KIND takes no view)"
    (let ((f (core::regs-file isa file)))
      (list :rf (core::rf-name f) (let ((core::*isa-context* isa)) (core::static-value (core::rf-width f) nil)))))

  (defun join-views-of (isa)
    "the names of ISA's :join views"
    (loop for v in (core::regs-views isa) when (core::rf-join v) collect (core::rf-name v)))

  (defun join-spelling (parts values)
    "the value whose PARTS ((file at width) ...) hold VALUES, the low part first: (logior (ash HIGH at) LOW),
     each higher part around the lower ones"
    (let ((x (first values)))
      (loop for (nil at) in (rest parts) for v in (rest values)
            do (setq x `(logior (ash ,v ,at) ,x)))
      x))

  (defun join-view-op-p (op)
    "is OP a view tile's (JOIN-VIEW-TILES): (:join VIEW)"
    (and (consp op) (eq (car op) :join)))

  (defun join-view-tiles (isa)
    "-> one tile of no host instruction for each :join view of ISA: (:rf VIEW w) from its parts, each an operand of
     its file's kind (JOIN-FILE-KIND)"
    (loop for v in (join-views-of isa)
          for parts = (join-view-parts isa v)
          for params = (loop for i below (length parts) collect (intern (format nil "P~D" i) :isel))
          collect (list :op (list :join v)
                        :params params
                        :okinds (mapcar (lambda (p) (join-file-kind (first p) isa)) parts)
                        :rkind (join-file-kind v isa)
                        :body (join-spelling parts params))))

  (defun join-view-alternatives (isa)
    "-> a function (expr kind) -> EXPR wanted as a :join view of ISA (KIND that view's JOIN-FILE-KIND) spelt as its
     parts, each (wrap w (ash EXPR (- at))); nil for another kind, or for EXPR already so spelt"
    (let ((views (loop for v in (join-views-of isa)
                       collect (cons (join-file-kind v isa) (join-view-parts isa v)))))
      (lambda (expr kind)
        (let ((parts (cdr (assoc kind views :test #'equal))))
          (and parts
               (not (and (consp expr) (eq (car expr) 'logior)))
               (list (join-spelling parts
                                    (loop for (nil at w) in parts
                                          collect `(wrap ,w ,(if (= at 0) expr `(ash ,expr ,(- at))))))))))))

  (defun join-view-host (table isa)
    "host TABLE with ISA's :join views in its cover: their view tiles (cost 0) with its tiles, and their spellings
     before its other alternatives"
    (let ((tiles (host-entry table :tiles))
          (search (host-entry table :search-tiles nil))
          (cost (host-entry table :cost (lambda (op kind) (declare (ignore op kind)) 1)))
          (alts (host-entry table :alternatives *alternatives*))
          (views (join-view-tiles isa))
          (join (join-view-alternatives isa)))
      (list* :tiles (lambda () (append (funcall tiles) views))
             :search-tiles (lambda () (append (if search (funcall search) (funcall tiles)) views))
             :cost (lambda (op kind) (if (join-view-op-p op) 0 (funcall cost op kind)))
             :alternatives (lambda (expr kind) (append (funcall join expr kind) (and alts (funcall alts expr kind))))
             table))))
