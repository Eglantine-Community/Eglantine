;;;; loop.lisp - Android reset, SVC/bionic trap handling and AArch64 EL0 run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.android)

(defun vsync-event ()
  "Periodic 60 Hz display VSync event: advances VBL count, schedules next VSync and runs frame hook."
  (setq *vbl-count* (+ *vbl-count* 1)
        *frames* (+ *frames* 1)
        *frame-done* 1)
  (sched-in ev-vsync +frame-cycles+)
  (android-frame)
  nil)

(defun run-event (slot)
  (declare (type u8 slot))
  (case slot
    (t (vsync-event)))
  nil)

(defun emit-a64-mov64 (pc rd val)
  "Emit MOVZ + 2x MOVK (12 bytes) at PC to load 48-bit guest VA VAL into AArch64 X<RD> -> next PC."
  (declare (type u64 pc val) (type u32 rd))
  (let ((r (logand rd 31)))
    (declare (type u32 r))
    (wmem-write 32 pc (logior #xD2800000 (ash (ldb (byte 16 0) val) 5) r))
    (wmem-write 32 (+ pc 4) (logior #xF2A00000 (ash (ldb (byte 16 16) val) 5) r))
    (wmem-write 32 (+ pc 8) (logior #xF2C00000 (ash (ldb (byte 16 32) val) 5) r)))
  (+ pc 12))

(defun install-init-trampoline ()
  "Emit an AArch64 trampoline at +init-trampoline+ that calls *init-fns* in dependency order,
   invokes JNI_OnLoad(+jni-vm-ptr+, NULL) if exported, and then branches to *android-entry*
   (or exits cleanly if *android-entry* is 0)."
  (let ((pc +init-trampoline+)
        (exit-thunk (bionic-thunk-addr +hook-exit+)))
    (declare (type u64 pc exit-thunk))
    (dotimes (i *init-fn-count*)
      (setq pc (emit-a64-mov64 pc 16 (aref *init-fns* i)))
      (wmem-write 32 pc #xD63F0200) ; blr x16
      (setq pc (+ pc 4)))
    (when (/= *android-jni-onload* 0)
      (setq pc (emit-a64-mov64 pc 0 +jni-vm-ptr+))
      (wmem-write 32 pc #xD2800001) ; movz x1, #0
      (setq pc (+ pc 4))
      (setq pc (emit-a64-mov64 pc 16 *android-jni-onload*))
      (wmem-write 32 pc #xD63F0200) ; blr x16
      (setq pc (+ pc 4)))
    (setq pc (emit-a64-mov64 pc 30 exit-thunk))
    (if (/= *android-entry* 0)
        (progn
          (setq pc (emit-a64-mov64 pc 16 *android-entry*))
          (wmem-write 32 pc #xD61F0200)) ; br x16
        (progn
          (wmem-write 32 pc #xD2800000) ; movz x0, #0 (exit status 0)
          (setq pc (+ pc 4))
          (setq pc (emit-a64-mov64 pc 16 exit-thunk))
          (wmem-write 32 pc #xD61F0200)))) ; br x16
  +init-trampoline+)

(defun android-boot ()
  "Initialize AArch64 EL0 CPU state at *android-entry* (or init/JNI_OnLoad trampoline) with stack, bionic TPIDR_EL0 and exit LR."
  (let ((cpu *cpu*)
        (start-pc (if (or (> *init-fn-count* 0) (/= *android-jni-onload* 0))
                      (install-init-trampoline)
                      *android-entry*)))
    (declare (type a64 cpu) (type u64 start-pc))
    (dotimes (i 32)
      (setf (aref (a64-x cpu) i) 0
            (aref (a64-v cpu) i) 0))
    (setf (a64-nzcv cpu) 0
          (a64-fpcr cpu) 0
          (a64-fpsr cpu) 0
          (a64-excl-on cpu) 0
          (a64-exc cpu) 0
          (a64-tpidr cpu) +tls-base+
          (a64-tpidrro cpu) +tls-base+
          (a64-pc cpu) start-pc
          (a64-npc cpu) start-pc
          (aref (a64-x cpu) 31) (- +stack-top+ #x80)
          (aref (a64-x cpu) 30) (bionic-thunk-addr +hook-exit+)))
  nil)

(defun android-reset ()
  "Reset AArch64 EL0 CPU, 39-bit wide address space, bionic TLS, display, SVC/bionic HLE and scheduler."
  (setq *now* 0 *insns* 0 *frames* 0 *android-stop* 0 *frame-done* 0
        *exit-code* 0 *last-exc* 0 *last-exc-pc* 0)
  (sched-reset)
  (android-configure-abi)
  (mem-reset)
  (display-reset)
  (apk-reset)
  (dex-reset)
  (svc-reset)
  (jni-reset)
  (vk-reset)
  (gles-reset)
  (loader-reset)
  (android-boot)
  (sched-in ev-vsync +frame-cycles+)
  nil)

(defun android-handle-exception (cpu)
  "Handle AArch64 EL0 exception: SVC #0 -> Linux syscall, SVC #imm -> bionic hook, else fault."
  (declare (type a64 cpu))
  (let ((exc (a64-exc cpu))
        (pc (a64-pc cpu)))
    (declare (type u8 exc) (type u64 pc))
    (cond
      ((= exc +exc-none+) nil)
      ((= exc +exc-syscall+)
       (let* ((insn (wmem-read 32 pc))
              (imm (ldb (byte 16 5) insn)))
         (declare (type u32 insn imm))
         (setf (a64-exc cpu) +exc-none+
               (a64-pc cpu) (wrap 64 (+ pc 4))
               (a64-npc cpu) (wrap 64 (+ pc 4)))
         (if (= imm 0)
             (svc-dispatch cpu)
             (bionic-dispatch cpu imm))))
      (t
       (setq *last-exc* exc
             *last-exc-pc* pc
             *android-stop* 3)
       (setf (a64-exc cpu) +exc-none+))))
  nil)

(defun android-run ()
  "Run AArch64 EL0 until a frame ends, *frame-limit*, *insn-limit*, guest exit (*android-stop*=2) or fault (*android-stop*=3)."
  (let ((cpi *cpi*))
    (declare (type u32 cpi))
    (run-until-frame-end (*android-stop* *frame-done* *insns* *insn-limit* *frames* *frame-limit*)
      (let ((cpu *cpu*))
        (declare (type a64 cpu))
        (a64-step cpu)
        (when (/= (a64-exc cpu) +exc-none+)
          (android-handle-exception cpu))
        (setq *insns* (+ *insns* 1)
              *now* (+ *now* cpi))
        (when (and (= *android-stop* 0) (>= *now* *next-event*))
          (run-events)))))
  nil)
