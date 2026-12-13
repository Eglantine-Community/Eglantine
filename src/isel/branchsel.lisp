;;;; branchsel.lisp - a choice of two values on a host with no select: a flag, a mask, and an exclusive or.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A guest's conditional branch writes its next pc as (if TEST TARGET NEXT), both addresses known when the
;;;; instruction is translated. A host with a select (x86's CMOV, A64's CSEL) covers that with one tile. A host
;;;; with none (the PPU, the UNIVAC 1219: the report on RV32I on the 1219, gap G13) covered nothing, though
;;;; each of them computes a comparison as a flag (0 or 1), negates it and has logical operations. The same
;;;; value, for TARGET and NEXT of at most W bits:
;;;;
;;;;   (if TEST a b) = (logxor b (logand (wrap W (- (b2i TEST))) (logxor a b)))
;;;;
;;;; the flag's negation all ones or 0, the exclusive or of two known addresses a constant. The recompiler
;;;; then jumps to the address in a register (glue.lisp's :jump-reg). SELECT-AS-MASK gives that spelling to
;;;; the search (*NEXT-PC-SPELLINGS*, COVER-NEXT-PC): the strategies of search.lisp cover it on each write of
;;;; the next pc, beside the write as it is, and keep the cheaper by the build's cost model. A host with a
;;;; select keeps it where the select is cheaper (CMOV on the x86-64 models, CSEL); a model that prices the
;;;; select high gets the flag and the mask where they cost less; a host with none has the mask alone. Only
;;;; the next pc: on every write, A64's CRC32 on x86-64 ran past its search budget. Each plan is proved as
;;;; every plan is.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(select-as-mask))

  (defvar *next-pc-spellings* nil
    "functions (expr kind) -> other spellings of a next pc's whole expression that the search's strategies
     (search.lisp) cover beside the expression itself, the cheaper kept (COVER-NEXT-PC): SELECT-AS-MASK")

  (defun select-as-mask (expr kind)
    "-> (the mask spelling) of EXPR, a choice (if TEST a b) of two values of known widths (or such a choice
     wrapped) wanted as a register (KIND :i64), or nil"
    (let ((e (if (and (consp expr) (eq (car expr) 'wrap) (= (length expr) 3)) (third expr) expr)))
      (and (eq kind :i64) (consp e) (eq (car e) 'if) (= (length e) 4)
           (let* ((test (second e)) (a (third e)) (b (fourth e))
                  (wa (uwidth a)) (wb (uwidth b)))
             (and wa wb
                  (let ((w (max wa wb 1)))
                    (list (simp `(logxor ,b (logand (wrap ,w (- (b2i ,test))) (logxor ,a ,b)))))))))))

  (defun next-pc-target-p (target)
    "is TARGET the guest's next pc, the slot the front writes a branch to ((:slot npc w)), or an upper limb
     of it on a host of narrower registers ((:slot npc-hi w), frontwide.lisp)?"
    (and (consp target) (eq (car target) :slot) (symbolp (second target))
         (let ((n (symbol-name (second target))))
           (or (string= n "NPC") (string= n "NPC-HI") (eql 0 (search "NPC-L" n))))))

  (defun cover-next-pc (c p expr kind memo target &optional leaves)
    "C and P, a write's cover (nil when it has none); for a write of the next pc (NEXT-PC-TARGET-P: a
     branch), the cheapest of them and the covers of EXPR's spellings from *NEXT-PC-SPELLINGS* (KIND,
     LEAVES and MEMO as COVER's), a tie to C and P. Other writes keep what they had: a choice in a data
     value (a CRC's loop, a conditional move) has its own search"
    (if (not (next-pc-target-p target))
        (values c p)
        (let ((best c) (best-plan p))
          (flet ((try (rc rp)
                   (when (and rc (or (null best) (< rc best)))
                     (setq best rc best-plan rp))))
            (dolist (f *next-pc-spellings*)
              (dolist (r (funcall f expr kind))
                (multiple-value-bind (rc rp) (cover r kind leaves memo) (try rc rp)))))
          (values best best-plan))))

  (pushnew 'select-as-mask *next-pc-spellings*))
