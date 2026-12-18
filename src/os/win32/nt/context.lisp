;;;; context.lisp - a thread's CONTEXT: the CPU's registers written to and read from the guest's structure.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The x64 CONTEXT ([WINESRC] include/winnt.h, struct _CONTEXT for __x86_64__, facts; [MSDOCS-CONTEXT]):
;;;; P1Home-P6Home 00h-28h, ContextFlags 30h, MxCsr 34h, SegCs 38h, SegDs 3Ah, SegEs 3Ch, SegFs 3Eh,
;;;; SegGs 40h, SegSs 42h, EFlags 44h, Dr0-Dr3 48h-60h, Dr6 68h, Dr7 70h, then Rax 78h ... R15 F0h in the
;;;; CPU's own order (Rax Rcx Rdx Rbx Rsp Rbp Rsi Rdi R8-R15, 8 bytes each), Rip F8h, FltSave 100h (the
;;;; 512-byte FXSAVE image, XMM_SAVE_AREA32), 4D0h bytes in all, 16-byte aligned.
;;;;
;;;; ContextFlags: CONTEXT_AMD64 100000h with CONTROL 1 (SegSs, Rsp, SegCs, Rip, EFlags), INTEGER 2 (the
;;;; other general registers), SEGMENTS 4, FLOATING_POINT 8 (FltSave, MxCsr), DEBUG_REGISTERS 10h.
;;;; The segment selectors are Windows x64's user ones, 33h code and 2Bh data ([WINESRC]
;;;; dlls/ntdll/unix/signal_x86_64.c, cs64_sel and ds64_sel as Windows has them *(unverified: Linux's
;;;; values on Wine)*); FS 53h *(unverified)*.

(in-package :os.win32)

(defconstant +context-size+ #x4D0)
(defconstant +context-control+ 1)
(defconstant +context-integer+ 2)
(defconstant +context-segments+ 4)
(defconstant +context-float+ 8)
(defconstant +context-full+ #x10000B)
(defconstant +context-all+ #x10001F)

(defun context-save (ctx flags)
  "the CPU's registers that FLAGS names written in the CONTEXT at CTX (its ContextFlags FLAGS)"
  (declare (type u64 ctx) (type u32 flags))
  (let ((c *cpu*))
    (mem-write 32 (+ ctx #x30) flags :le)
    (when (/= (logand flags +context-control+) 0)
      (mem-write 16 (+ ctx #x38) #x33 :le)
      (mem-write 16 (+ ctx #x42) #x2B :le)
      (mem-write 32 (+ ctx #x44) (wrap 32 (isa.x86:x86-rflags c)) :le)
      (mem-write 64 (+ ctx #x98) (gpr 4) :le)
      (mem-write 64 (+ ctx #xF8) (isa.x86:x86-rip c) :le))
    (when (/= (logand flags +context-integer+) 0)
      (dotimes (i 16)
        (unless (= i 4) (mem-write 64 (+ ctx #x78 (* 8 i)) (gpr i) :le))))
    (when (/= (logand flags +context-segments+) 0)
      (mem-write 16 (+ ctx #x3A) #x2B :le)
      (mem-write 16 (+ ctx #x3C) #x2B :le)
      (mem-write 16 (+ ctx #x3E) #x53 :le)
      (mem-write 16 (+ ctx #x40) #x2B :le))
    (when (/= (logand flags +context-float+) 0)
      (isa.x86::x87-fxsave c (+ ctx #x100))
      (mem-write 32 (+ ctx #x34) (wrap 32 (isa.x86:x86-mxcsr c)) :le)))
  nil)

(defun context-load (ctx)
  "the CPU's registers read from the CONTEXT at CTX, those its ContextFlags name; RIP set by it"
  (declare (type u64 ctx))
  (let ((c *cpu*) (flags (mem-read 32 (+ ctx #x30) :le)))
    (when (/= (logand flags +context-integer+) 0)
      (dotimes (i 16)
        (unless (= i 4) (setf (gpr i) (mem-read 64 (+ ctx #x78 (* 8 i)) :le)))))
    (when (/= (logand flags +context-float+) 0)
      (isa.x86::x87-fxrstor c (+ ctx #x100))
      (setf (isa.x86:x86-mxcsr c) (mem-read 32 (+ ctx #x34) :le)))
    (when (/= (logand flags +context-control+) 0)
      (setf (isa.x86:x86-rflags c) (logior 2 (logand (mem-read 32 (+ ctx #x44) :le) #x00000DD5)))
      (setf (gpr 4) (mem-read 64 (+ ctx #x98) :le))
      (setf (isa.x86:x86-rip c) (mem-read 64 (+ ctx #xF8) :le))
      (setq *cpu-rip-set* 1)))
  nil)
