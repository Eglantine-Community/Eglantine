;; SPU -> IA-32 (i686): a 128-bit register as four words of 32 bits, each covered by the i686's tiles
;; through the generic wide splitter and guest-spu (src/isel/guest-spu.lisp); every word's plan proved
;; against the guest's semantics
(in-package :isel)
(print-spu-host :i386)
