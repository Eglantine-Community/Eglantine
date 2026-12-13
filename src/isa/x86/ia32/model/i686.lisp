;;;; i686.lisp - the IA-32 model i686: the P6 family (Pentium Pro; with its options the Pentium II and III).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The i586's features and, from the P6 family on ([SDM], model.lisp):
;;;; :cmov (CMOVcc, and with :fpu FCMOVcc, FCOMI, FUCOMI), :pmc (RDPMC),
;;;; :i686 (UD2 *(unverified)*). Optional (XSPE_I386_FEATURES), the later
;;;; processors of the family:
;;;; :mmx   MMX technology (the Pentium II) (CPUID.MMX)
;;;; :sep   SYSENTER, SYSEXIT: "introduced into the IA-32 architecture in the
;;;;        Pentium II processor" [SDM] SYSENTER (CPUID.SEP)
;;;; :fxsr  FXSAVE, FXRSTOR (CPUID.FXSR)
;;;; :sse   SSE (the Pentium III) (CPUID.SSE); it needs :fxsr (the OS saves
;;;;        the xmm registers with FXSAVE, [SDM] Vol. 1, 13.1 *(unverified)*): :sse implies :fxsr
;;;; -march=pentiumpro, pentium2 with :mmx, pentium3 with :sse.

(in-package :isa.i386)

(define-i386-model i686
  :doc "P6 family (Pentium Pro): the i586 and CMOVcc, FCMOVcc, FCOMI, RDPMC, UD2; :mmx :sep :fxsr :sse later"
  :base (:fpu :i486 :cpuid :cx8 :tsc :msr :cmov :pmc :i686 :pat)
  :optional (:mmx :sep :fxsr :sse)
  :implies ((:sse :fxsr))
  :march (((:sse) . "pentium3") ((:mmx) . "pentium2") (() . "pentiumpro")))
