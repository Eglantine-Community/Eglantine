;;;; joincover.lisp - a host's DEFREGS :join view in the cover (src/isel/joincover.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The UNIVAC 1219's A is AU above AL (src/isa/u1219/state.lisp, :join (al au)). A host table with a few
;;;; tiles of the shapes the 1219 has: a load of AL with a value's low 18 bits, of AU with the bits above them,
;;;; and an add into A (the report on RV32I on the 1219, gap G2). A guest register as A had no cover: no tile
;;;; gives A from a register, and the view's spelling (logior (ash AU 18) AL) is not how a guest writes a value.
;;;; With JOIN-VIEW-HOST, the view tile (from REGS-SLOTS) and the alternative give A its parts. Each plan is
;;;; proved against the guest's value.

(in-package :isel)

(let* ((*print-pretty* nil)
       (isa 'isa.u1219::u1219)
       (tiles (list (list :op 'ldal :params '(x) :okinds '(:i64) :rkind '(:rf isa.u1219::al 18) :body '(wrap 18 x))
                    (list :op 'ldau :params '(x) :okinds '(:i64) :rkind '(:rf isa.u1219::au 18)
                          :body '(wrap 18 (ash x -18)))
                    (list :op 'adda :params '(a y) :okinds '((:rf isa.u1219::a 36) :i64) :rkind '(:rf isa.u1219::a 36)
                          :body '(wrap 36 (+ a y)))))
       (plain (list :tiles (lambda () tiles) :cost (lambda (op kind) (declare (ignore op kind)) 1)
                    :leaf-p #'insn-leaf-p :operand #'insn-operand-value :alternatives nil))
       (joined (join-view-host plain isa))
       (fields '((r . 5) (s . 5)))
       (*uwidth-leaf* (lambda (x) (and (consp x) (eq (car x) :reg) 36))))
  (format t "A's parts (REGS-SLOTS): ~(~S~)~%" (join-view-parts isa 'isa.u1219::a))
  (format t "view tiles: ~(~S~)~%" (mapcar (lambda (tl) (list (getf tl :op) (getf tl :body))) (join-view-tiles isa)))
  (dolist (e '((:reg r) (wrap 36 (+ (:reg r) (:reg s)))))
    (dolist (h (list (cons "without the view" plain) (cons "with the view" joined)))
      (with-isel-host ((cdr h))
        (multiple-value-bind (c p) (cover e '(:rf isa.u1219::a 36) fields (make-hash-table :test 'equal))
          (format t "~(~S~) as A, ~A: ~:[no cover~;cost ~:*~D ~(~S~)~]~@[, ~(~A~)~]~%" e (car h) c (and c p)
                  (and p (car (prove-same `(wrap 36 ,e) (host-plan-expr p (cdr h))
                                          :fields fields :reg-width 36 :isa 'isa.x86::x86)))))))))
