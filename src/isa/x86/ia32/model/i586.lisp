;;;; i586.lisp - the IA-32 model i586: the Pentium (P5), and with :mmx the Pentium with MMX technology (P55C).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The i486's features and, from the Pentium on ([SDM], model.lisp):
;;;; :cpuid (CPUID), :cx8 (CMPXCHG8B), :tsc (RDTSC), :msr (RDMSR, WRMSR).
;;;; Optional (XSPE_I386_FEATURES):
;;;; :mmx   the MMX technology of the P55C *(unverified)* (CPUID.MMX), with RDPMC:
;;;;        "introduced ... in the Pentium Pro processor and the Pentium
;;;;        processor with MMX technology" [SDM] RDPMC (:mmx implies :pmc)
;;;; -march=pentium, pentium-mmx with :mmx.

(in-package :isa.i386)

(define-i386-model i586
  :doc "Pentium (P5): the i486 and CPUID, CMPXCHG8B, RDTSC, RDMSR/WRMSR; :mmx the P55C"
  :base (:fpu :i486 :cpuid :cx8 :tsc :msr :pat)
  :optional (:mmx)
  :implies ((:mmx :pmc))
  :march (((:mmx) . "pentium-mmx") (() . "pentium")))
