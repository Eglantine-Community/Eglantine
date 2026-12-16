;;;; a64devirtfold.lisp - tests/rec/a64devirt.lisp's devirtualisation: an RTTI reader of the wide space and the A64 fold.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded after src/rec/guest.lisp and src/rec/devirt.lisp, before src/rec/a64x86.lisp, whose DEFINE-REC-GUEST
;;;; then gives the A64 translator the fold (guest.lisp, "the guarded call"): the reader of the aapcs64 object
;;;; model (src/core/rtti.lisp) over the guest's wide space, and the fold made from the A64 description
;;;; (src/rec/devirt.lisp), as a machine whose loader feeds the reader declares them.

(in-package :core)

(defun dvt-read (n a)
  "the guest's N-byte little-endian value at A in the wide space"
  (declare (type u64 n a))
  (case n
    (8 (host-wmem-read64 a))
    (4 (host-wmem-read32 a))
    (2 (host-wmem-read16 a))
    (t (host-wmem-read8 a))))

(define-rtti dvt :abi aapcs64 :read dvt-read :classes 64 :vtables 64 :bases 64 :sites 16)

(in-package :rec)

(define-rec-devirt dvf :isa isa.a64::a64 :decode isa.a64:a64-decode :rtti core::dvt :abi aapcs64)
(define-rec-guest-devirt :a64 dvf core::dvt)
