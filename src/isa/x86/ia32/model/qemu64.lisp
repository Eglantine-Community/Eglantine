;;;; qemu64.lisp - the IA-32 model qemu64: the legacy and compatibility modes of QEMU's x86-64 CPU model "qemu64".
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; QEMU's default x86-64 CPU, as QEMU 11.1.2 (TCG) gives its CPUID leaves
;;;; [QEMU-CPU]: an AMD family 15, model 107, stepping 1 processor with
;;;; SSE2, SSE3, CMPXCHG16B, LAHF/SAHF in 64-bit mode, SYSCALL, NX and long
;;;; mode. This model is its IA-32 part: the forms of the legacy modes
;;;; (real-address, protected, virtual-8086) and of compatibility mode, run
;;;; by the i386 guest. Its 64-bit mode is the x86 guest's (src/isa/x86, the
;;;; x86-sys switch), on the same system level (sys.lisp, long.lisp).
;;;;
;;;; :lm marks the model as one with IA-32e mode ([SDM3] Vol. 3A, 2.2.1):
;;;; sys.lisp's EFER keeps LME, LMA, SCE and NXE, paging has its 4-level
;;;; form, and CPUID gives the leaves of qemu64 (sys.lisp, I386-CPUID).

(in-package :isa.i386)

(define-i386-model qemu64
  :doc "QEMU's qemu64 (AMD family 15 model 107): the P6 base with MMX, SSE, SSE2, SSE3, CLFLUSH, SYSENTER; long mode"
  :base (:fpu :i486 :cpuid :cx8 :tsc :msr :cmov :pmc :i686 :mmx :sep :fxsr :sse :sse2 :sse3 :clfsh :lm :pat)
  :optional (:mmx :sep :fxsr :sse)
  :march ((() . "k8-sse3")))
