;;;; kstate.lisp - the PS5's system state and processor as a game asks for them, through the HLE.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; sceKernelIsTrinityMode, sceKernelGetOperationMode and sceKernelUuidCreate (two UUIDs, not the
;;;; same); sceKernelSyncOnAddressWait on an address whose value is no longer the expected one
;;;; (it returns at once) and a wake with nobody waiting; sceKernelDlsym of handle 0 with no
;;;; module loaded; then the CPU's CPUID answer for the leaves
;;;; Unity's start-up reads (src/sys/ps5/cpu.lisp) and XCR0. Each line: the call and RAX.

(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-call (label f a0 a1 a2)
  "run the HLE function named F with the arguments in RDI, RSI and RDX; say LABEL and RAX -> RAX"
  `(let ((c *cpu*))
     (setf (gpr 7) ,a0 (gpr 6) ,a1 (gpr 2) ,a2 (gpr 0) #xDEAD)
     (,f c)
     (say 0 ,label " " (hex (gpr 0) 1))
     (gpr 0)))

(defun t-cpuid (leaf)
  "CPUID's four registers for LEAF, subleaf 0"
  (declare (type u64 leaf))
  (say 0 "  cpuid " (hex leaf 1) ": " (hex (isa.x86:x86-cpuid *cpu* leaf 0 0) 8) " "
       (hex (isa.x86:x86-cpuid *cpu* leaf 0 1) 8) " " (hex (isa.x86:x86-cpuid *cpu* leaf 0 2) 8) " "
       (hex (isa.x86:x86-cpuid *cpu* leaf 0 3) 8)))

(define-entry main "main" ()
  (stage-reset)
  (let ((a (+ +t-mem+ #x100)) (u (+ +t-mem+ #x200)))
    (t-call "sceKernelIsTrinityMode" hle/scekernelistrinitymode 0 0 0)
    (mem-write 64 a #xFFFFFFFFFFFFFFFF :le)
    (t-call "sceKernelGetOperationMode" hle/scekernelgetoperationmode a (+ a 4) 0)
    (say 0 "  mode " (udec (mem-read 32 a :le)) " submode " (udec (mem-read 32 (+ a 4) :le)))
    (t-call "sceKernelUuidCreate" hle/scekerneluuidcreate u 0 0)
    (t-call "sceKernelUuidCreate" hle/scekerneluuidcreate (+ u 16) 0 0)
    (say 0 "  differ " (udec (if (= (mem-read 64 (+ u 8) :le) (mem-read 64 (+ u 24) :le)) 0 1)))
    (t-call "sceKernelUuidCreate null" hle/scekerneluuidcreate 0 0 0)
    (mem-write 32 a 5 :le)
    (t-call "sceKernelSyncOnAddressWait value 5, expected 4" hle/scekernelsynconaddresswait a 4 0)
    (t-call "sceKernelSyncOnAddressWait64 value 5, expected 4" hle/scekernelsynconaddresswait64 a 4 0)
    (t-call "sceKernelSyncOnAddressWake" hle/scekernelsynconaddresswake a 1 0)
    ;; handle 0, the executable's, with no module loaded: not found (it indexed module -1)
    (put-literal u "scriptingGetMem") (mem-write 8 (+ u 15) 0)
    (t-call "sceKernelDlsym handle 0, no module" hle/scekerneldlsym 0 u a)
    ;; the RTC's tick: the guest's microseconds from the Unix epoch's tick
    (t-call "sceRtcGetCurrentTick" hle/scertcgetcurrenttick u 0 0)
    (say 0 "  tick " (hex (- (mem-read 64 u :le) #xDCBFFEFF2BC000) 1))
    (t-call "sceRtcGetCurrentTick null" hle/scertcgetcurrenttick 0 0 0)
    (t-cpuid 0)
    (t-cpuid 1)
    (t-cpuid 7)
    (t-cpuid #x80000001)
    (say 0 "  xcr0 " (hex (isa.x86:x86-xcr *cpu* 0) 1)))
  nil)
#-ctil (main)
