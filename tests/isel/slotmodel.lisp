;;;; slotmodel.lisp - a host's vector slots as regclass's file model (src/isel/slotmodel.lisp), solved.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; On the pinned selection (every feature, znver4's costs), with a register move and a spill priced by the
;;;; same model (MOVDQA; a MOVDQU store and load):
;;;;   - x86-64 with AVX-512: :vec xmm0-15, :wide xmm16-31, :park the ymmh of ymm0-15 (VEXTRACTF128 and
;;;;     VINSERTF128); 23 128-bit temporaries live at once, each read three times by any form: 16 in :vec, 7
;;;;     in :wide (a move there and back is cheaper than a lane's get or memory), none spilled;
;;;;   - the same with a model without AVX-512: no :wide; the 7 go to the cheaper of :park and memory;
;;;;   - A64 (AAPCS64): :vec V0-7 and V16-31, 24 units, the low halves of V8-V15 kept across a call.
(in-package :isel)
(defparameter *move* (isa.x86::x86-form-cost-units 'isa.x86::movdqa.xmm.xmm/m128))
(defparameter *spill* (+ (isa.x86::x86-form-cost-units 'isa.x86::movdqu.xmm/m128.xmm)
                         (isa.x86::x86-form-cost-units 'isa.x86::movdqu.xmm.xmm/m128)))
(format t "prices: move ~D, spill ~D~%" *move* *spill*)
(defun show-model (what m)
  (format t "~A:~%" what)
  (dolist (f (getf m :files))
    (format t "  ~(~S~) ~D bits, ~D homes: ~(~{~A~^ ~}~)~%" (getf f :name) (getf f :width) (getf f :capacity)
            (getf f :regs)))
  (format t "  moves ~(~S~), spill ~D~%" (getf m :moves) (getf m :spill-cost)))
(defun temps (n uses)
  (loop for i below n collect (make-guest-reg-profile :name (intern (format nil "T~D" i) :keyword) :width 128
                                                      :uses uses)))
(defun show-solution (what m profiles)
  (let* ((r (solve-register-placement m profiles))
         (by (make-hash-table)))
    (dolist (a (getf r :assignments)) (incf (gethash (getf a :file) by 0)))
    (format t "~A: total ~D, spills ~D;~{ ~(~S~) ~D~}~%" what (getf r :total-cost) (getf r :spills)
            (loop for f in '(:vec :wide :park :spill) when (gethash f by) append (list f (gethash f by))))))
(with-isel-host ((isel-host :x86))
  (let ((m (slot-file-model 'isa.x86::x86 'isa.x86::xmm :model 'isa.x86::host :abi 'core::sysv-x86-64
                            :park-view 'isa.x86::ymm :host (isel-host :x86) :move *move* :spill *spill*)))
    (show-model "x86-64, AVX-512" m)
    (show-solution "23 temporaries, 3 uses each" m (temps 23 '((:vec . 3)))))
  (let ((m (slot-file-model 'isa.x86::x86 'isa.x86::xmm :model nil :abi 'core::sysv-x86-64
                            :park-view 'isa.x86::ymm :host (isel-host :x86) :move *move* :spill *spill*)))
    (show-model "x86-64, a model without AVX-512" m)
    (show-solution "23 temporaries, 3 uses each" m (temps 23 '((:vec . 3))))))
(let ((m (slot-file-model 'isa.a64::a64 'isa.a64::vreg :abi 'core::aapcs64 :move 1 :spill 10)))
  (show-model "A64, AAPCS64" m)
  (show-solution "30 temporaries, 1 use each" m (temps 30 '((:vec . 1)))))
