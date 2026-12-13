;;;; abi.lisp - AArch64 EL0 ABI adapters for the shared Darwin/XNU OS/HLE layer (src/os/darwin).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Darwin ARM64 EL0 trap paths:
;;;;   1. SVC #0x80: X16 > 0 -> BSD syscall (X0..X5 args, X0 result, PSTATE.C=1 on errno),
;;;;                 X16 < 0 -> Mach trap (X0..X5 args, X0 result).
;;;;   2. SVC #(#x1000 + id); RET trampolines at +stub-base+ -> libSystem HLE calls
;;;;      (AAPCS64: X0..X2 args, X0 return; x18 preserved as Darwin platform register).

(in-package :sys.ios)

(defun darwin-configure-abi ()
  "Configure OS.DARWIN Mach-O loader parameters for ARM64 ([MACHO-SPEC])."
  (setq *darwin-cpu-type*            +cpu-type-arm64+
        *darwin-thread-state-flavor* +arm-thread-state64+
        *darwin-thread-state-min-cnt* 66
        *darwin-thread-sp-off*       (* 31 8)
        *darwin-thread-pc-off*       (* 32 8))
  nil)

;; Override OS.DARWIN:IOS-INSTALL-STUBS with AArch64 (SVC #(#x1000+id); RET) trampolines
(defun ios-install-stubs ()
  "Populate AArch64 libSystem HLE trampolines at +stub-base+ and exit thunk at +exit-thunk+."
  (dotimes (id +stub-count+)
    (let* ((va (ios-stub-addr id))
           (imm (if (= id +stub-unresolved+) #x1FFF (+ #x1000 id)))
           (svc-insn (logior #xD4000001 (ash imm 5))))
      (declare (type u64 va) (type u32 imm svc-insn))
      (ios-w32 va svc-insn)
      (ios-w32 (wrap 64 (+ va 4)) #xD65F03C0))) ; RET
  ;; Default return thunk for main(): MOVZ X16, #1; SVC #0x80
  (ios-w32 +exit-thunk+ #xD2800030)            ; MOVZ X16, #1 (BSD exit)
  (ios-w32 (wrap 64 (+ +exit-thunk+ 4)) #xD4001001) ; SVC #0x80
  nil)

(defun ios-tls-init (cpu)
  "Initialise Darwin ARM64 TLS page (TPIDRRO_EL0 TSD slots) and preserve x18 platform register."
  (declare (type a64 cpu))
  (darwin-tls-page-init)
  ;; TPIDRRO_EL0 holds the TSD base pointer (low 3 bits = 0 -> CPU 0); TPIDR_EL0 = 0
  (setf (a64-tpidrro cpu) +tls-base+
        (a64-tpidr cpu) 0
        ;; Darwin ARM64 ABI reserves x18 as platform register; never clobbered by syscalls/stubs
        (aref (a64-x cpu) 18) +tls-base+)
  nil)

(defun darwin-syscall (cpu)
  "Dispatch Darwin/XNU ARM64 svc #0x80 via signed 32-bit X16 (positive: BSD, negative: Mach)."
  (declare (type a64 cpu))
  (let ((raw32 (logand (aref (a64-x cpu) 16) #xFFFFFFFF)))
    (declare (type u32 raw32))
    (if (/= (logand raw32 #x80000000) 0)
        (let ((res (darwin-mach-call (wrap 32 (- 0 raw32)) (aref (a64-x cpu) 0))))
          (declare (type u64 res))
          (setf (aref (a64-x cpu) 0) (wrap 64 res)))
        (let ((res (darwin-bsd-call raw32
                                    (aref (a64-x cpu) 0)
                                    (aref (a64-x cpu) 1)
                                    (aref (a64-x cpu) 2)
                                    (aref (a64-x cpu) 3)
                                    (aref (a64-x cpu) 4)
                                    (aref (a64-x cpu) 5))))
          (declare (type u64 res))
          (setf (aref (a64-x cpu) 0) (wrap 64 res)
                ;; Darwin ARM64 BSD carry-flag convention: PSTATE.C (bit 1 of NZCV) = 1 on error
                (a64-nzcv cpu) (if (/= *bsd-last-err* 0)
                                   (logior (a64-nzcv cpu) #x2)
                                   (logand (a64-nzcv cpu) #xD))))))
  nil)

(defun libsystem-call (cpu id)
  "Handle a bound libSystem HLE stub call ID (from SVC #(#x1000 + ID)). Never clobbers x18."
  (declare (type a64 cpu) (type u32 id))
  (let ((res (darwin-libsystem-call id
                                    (aref (a64-x cpu) 0)
                                    (aref (a64-x cpu) 1)
                                    (aref (a64-x cpu) 2))))
    (declare (type u64 res))
    (unless (or (= id +stub-free+) (= id +stub-exit+) (>= id +stub-count+) (= id +stub-unresolved+))
      (setf (aref (a64-x cpu) 0) (wrap 64 res))))
  nil)
