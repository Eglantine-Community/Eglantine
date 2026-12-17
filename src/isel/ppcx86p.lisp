;;;; ppcx86p.lisp - PowerPC -> x86-64: every plan proved equal to PPU semantics (via front.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(prove-ppu-x86 print-ppu-x86-proofs))

  ;; the PPU a trap guest, as the auto pair searched and proved its plans (GUEST-PLANS): a plan's (:trap)
  ;; write, tw's, twi's, td's and tdi's conditions, is proved against the trap conditions the front gives
  (defun prove-ppu-variant (name variant)
    (let ((*trap-guests* (adjoin 'isa.ppc::ppu *trap-guests*)))
      (prove-guest-variant 'isa.ppc::ppu (isel-host :x86) name variant)))

  (defvar *ppu-pinned* 0 "variants proved only under their own register numbers")

  (defun prove-ppu-x86 ()
    (multiple-value-bind (rows pinned)
        (let ((*trap-guests* (adjoin 'isa.ppc::ppu *trap-guests*)))
          (prove-guest-tilings 'isa.ppc::ppu (isel-host :x86) (ppu-x86-tilings)))
      (setq *ppu-pinned* pinned)
      rows))

  (defun print-ppu-x86-proofs ()
    (prove-report "ppu -> x86-64" (prove-ppu-x86))
    (format t "ppu -> x86-64: ~D proved only under the variant's register numbers~%" *ppu-pinned*)))
