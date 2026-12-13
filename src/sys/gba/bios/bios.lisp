;;;; bios.lisp - the HLE BIOS: its interrupt entry and its software interrupts (SWI), done by the machine, no BIOS image read.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; Copyright 2026 the ScarletNX contributors
;;;;
;;;; A port of [SCARLETNX-AGB] src/agb/cpu/cpu.c's BIOS entries (its interrupt
;;;; stub, the calls that wait, their frames on the stacks and the BIOS's
;;;; addresses); the calls' numbers and arguments are GBATEK's "BIOS
;;;; Functions" *(unverified)*. The machine (cpu.lisp) takes the exception
;;;; as the CPU does, to the vectors at 0, and gives every pc below 4000h to
;;;; BIOS-CALL (sched.lisp's hook, defined again here):
;;;;
;;;; - 18h, the IRQ vector (IRQ mode, its LR the interrupted instruction + 4):
;;;;   R0-R3, R12 and LR pushed on the IRQ stack, R0 04000000h, LR 138h, then
;;;;   the handler the game left at 03007FFCh (read at its mirror 03FFFFFCh),
;;;;   ARM or Thumb by its bit 0. With none there yet the interrupt returns at
;;;;   once. In the handler the BIOS's last fetched opcode is E25EF004h.
;;;; - 138h, the handler's return: the registers popped, the CPSR from the
;;;;   SPSR, the pc LR - 4 (the BIOS's SUBS PC, LR, #4); the last opcode
;;;;   E55EC002h.
;;;; - 08h, the SWI vector (supervisor mode, its LR after the SWI): the call's
;;;;   number from the instruction (bits 16-23 of an ARM SWI, 0-7 of a Thumb
;;;;   one); the last opcode E3A02004h. A call that ends at once runs and
;;;;   returns (the CPSR from the SPSR, the pc LR). Halt, Stop, IntrWait and
;;;;   VBlankIntrWait wait as the BIOS does: the caller's CPSR, R11, R12 and
;;;;   return on the supervisor's stack, system mode in ARM state with the
;;;;   caller's I bit, R2 and LR on its stack, LR 170h; Halt and Stop with R2
;;;;   0 and R12 04000000h at 1B4h; IntrWait with R4 and its return below them,
;;;;   R3 0, R4 1, R12 04000000h at 348h; the CPU halted.
;;;; - 348h, IntrWait's loop: the flags R1 names, out of those the game's
;;;;   handler keeps at 03007FF8h, come out of them into R0 (the rest in R2),
;;;;   IME on; any of them ends the wait (R4 and the return popped, to 170h),
;;;;   else the CPU halts again. VBlankIntrWait is IntrWait with R0 and R1 1;
;;;;   with R0 not 0 the flags asked for are dropped first and the CPU halts.
;;;; - 1B4h (Halt's wake) and 170h: the waiting call's return.
;;;; - 3FF0h: a call that returns at once (SoundDriverGetJumpList's pointers).
;;;;
;;;; The entry, the return, the waits' frames and IntrWait's check are
;;;; src/sys/gbads/bios.lisp's, the DS's too, with this file's places and
;;;; addresses (BIOS-HANDLER-SLOT, ...). The calls that end at once are
;;;; calls.lisp's and src/sys/gbads/bios.lisp's; a number the BIOS does not
;;;; have is counted and said once, and returns with the registers as they
;;;; were. Not described: the BIOS's own time for a call ([SCARLETNX-AGB]
;;;; bios_time.c replays it), so a call takes the cycles of its memory
;;;; accesses only.

(in-package :sys.gba)

(defconstant +bios-irq-entry+ #x18)
(defconstant +bios-swi-entry+ #x08)
(defconstant +bios-irq-return+ #x138)
(defconstant +bios-swi-return+ #x170)
(defconstant +bios-halt+ #x1B4)
(defconstant +bios-intr-wait+ #x348)
(defconstant +bios-flags+ #x03007FF8)    ; the interrupts the game's handler flags for IntrWait

;; the counters, the entry, the return, the waits' frames and IntrWait's check are src/sys/gbads/bios.lisp's; this
;; file gives their places and addresses
(declaim (type u64 *bios-sound*))
(defparameter *bios-sound* 0)

;;; ---- the interrupt's entry and return -------------------------------------------------------------------

(defun bios-handler-slot () #x03FFFFFC)      ; 03007FFCh, read at its mirror
(defun bios-irq-r0 () #x04000000)
(defun bios-irq-return-at () +bios-irq-return+)
(defun bios-swi-return-at () +bios-swi-return+)
(defun bios-flags-at () +bios-flags+)
(defun bios-left (where)
  "the BIOS's last fetched opcode where control leaves it"
  (declare (type u8 where))
  (setq *bios-op* (case where (1 +bios-op-irq+) (2 +bios-op-irq-return+) (t +bios-op-swi+)))
  nil)

;;; ---- the calls that wait ----------------------------------------------------------------------------------

(defun intr-wait ()
  "IntrWait's loop at 348h: over once a flag it waits for is set (R4 and its return popped), else halted"
  (setf (gr 14) (+ +bios-intr-wait+ 4))
  (if (= (intr-check) 0)
      (setq *halted* 1)
      (let ((sp (gr 13)))
        (declare (type u32 sp))
        (setf (gr 4) (cr32 sp) (gr 14) (cr32 (+ sp 4)) (gr 13) (wrap 32 (+ sp 8)))
        (setf (arm-pc *cpu*) (logand (gr 14) #xFFFFFFFC))))
  nil)

;;; ---- the calls -------------------------------------------------------------------------------------------------

(defun bios-refused-p (number src)
  "the call NUMBER from the source SRC does nothing: a copy or an unpack from below EWRAM, a decompression from an
   address with none of bits 25-27 (calls.lisp)"
  (declare (type u32 number src))
  (case number
    ((#x0B #x0C #x10) (< src #x02000000))
    ((#x11 #x12 #x13 #x14 #x15 #x16 #x17 #x18) (= (logand src #x0E000000) 0))
    (t nil)))

(defun bios-sound-driver (number)
  "the BIOS's sound driver, not described: the call returns at once, said once"
  (declare (type u32 number))
  (setq *bios-sound* (+ *bios-sound* 1))
  (when (once (+ 48 (logand number 15)))
    (say 1 "bios: SWI " (hex number 2) " is the BIOS's sound driver, not described: it returns at once"))
  nil)

(defun bios-stream-ends ()
  "R0 and R1 where Huffman's or an unfilter's streams ended, as the GBA's BIOS leaves them"
  (setf (gr 0) *bios-src-end* (gr 1) *bios-dst-end*)
  nil)

(defun bios-intr-wait (discard)
  (declare (type u32 discard))
  (bios-wait-enter)
  (let ((sp (wrap 32 (- (gr 13) 8))))
    (declare (type u32 sp))
    (cw32 sp (gr 4)) (cw32 (+ sp 4) (gr 14))
    (setf (gr 13) sp))
  (setf (gr 3) 0 (gr 4) 1 (gr 12) #x04000000 (arm-pc *cpu*) +bios-intr-wait+)
  (when (/= discard 0)
    (intr-check)
    (setf (gr 14) (- +bios-intr-wait+ 4))
    (setq *halted* 1))
  1)

(define-swi-hook-macro defgba-swi
  :abi :aapcs32
  :at +bios-swi-entry+
  :selector :imm
  :selector-mask #xFF
  :prefix "GBA/SWI-"
  :package :sys.gba
  :outcomes (:go :wait)
  :cpu-sym nil
  :arg-type u32
  :return-value t
  :reg-form (lambda (idx) `(gr ,idx))
  :stack-form (lambda (off) `(cr32 (wrap 32 (+ (gr 13) ,off)))))

(defgba-swi #x00 "BIOS::SoftReset" :ret :void :args () :outcomes (:wait)
  (bios-soft-reset) 1)

(defgba-swi #x01 "BIOS::RegisterRamReset" :ret :void :args ((flags :u32))
  (bios-register-ram-reset flags) 0)

(defgba-swi (#x02 #x03) "BIOS::Halt" :ret :void :args () :outcomes (:wait)
  (bios-wait-enter)
  (setf (gr 2) 0 (gr 12) #x04000000 (arm-pc *cpu*) +bios-halt+)
  (setq *halted* 1)
  1)

(defgba-swi #x04 "BIOS::IntrWait" :ret :void :args ((discard :u32) (flags :u32)) :outcomes (:wait)
  (bios-intr-wait discard))

(defgba-swi #x05 "BIOS::VBlankIntrWait" :ret :void :args () :outcomes (:wait)
  (setf (gr 0) 1 (gr 1) 1)
  (bios-intr-wait 1))

(defgba-swi #x06 "BIOS::Div" :ret :i32 :args ((num :i32) (den :i32)) :clobbers ("R0" "R1" "R3")
  (bios-div (sext 32 num) (sext 32 den)) 0)

(defgba-swi #x07 "BIOS::DivArm" :ret :i32 :args ((den :i32) (num :i32)) :clobbers ("R0" "R1" "R3")
  (bios-div (sext 32 num) (sext 32 den)) 0)

(defgba-swi #x08 "BIOS::Sqrt" :ret :u32 :args ((x :u32))
  (setf (gr 0) (bios-sqrt x)) 0)

(defgba-swi #x09 "BIOS::ArcTan" :ret :i32 :args ((tan :i32)) :clobbers ("R0" "R1" "R3")
  (setf (gr 0) (wrap 32 (bios-arctan (sext 32 tan))) (gr 1) (wrap 32 *atan-a*) (gr 3) (wrap 32 *atan-b*)) 0)

(defgba-swi #x0A "BIOS::ArcTan2" :ret :u32 :args ((x :i32) (y :i32)) :clobbers ("R0" "R1" "R3")
  (setq *atan-a* (sext 32 y))
  (setf (gr 0) (bios-arctan2 (sext 32 x) (sext 32 y)) (gr 1) (wrap 32 *atan-a*) (gr 3) #x170) 0)

(defgba-swi #x0B "BIOS::CpuSet" :ret :void :args ((src :addr) (dst :addr) (cnt :u32))
  (bios-cpu-set src dst cnt 0) 0)

(defgba-swi #x0C "BIOS::CpuFastSet" :ret :void :args ((src :addr) (dst :addr) (cnt :u32))
  (bios-cpu-set src dst cnt 1) 0)

(defgba-swi #x0D "BIOS::GetBiosChecksum" :ret :u32 :args ()
  (setf (gr 0) #xBAAE187F) 0)

(defgba-swi #x0E "BIOS::BgAffineSet" :ret :void :args ((src :addr) (dst :addr) (cnt :u32))
  (bios-bg-affine-set src dst cnt) 0)

(defgba-swi #x0F "BIOS::ObjAffineSet" :ret :void :args ((src :addr) (dst :addr) (cnt :u32) (off :u32))
  (bios-obj-affine-set src dst cnt off) 0)

(defgba-swi #x10 "BIOS::BitUnPack" :ret :void :args ((src :addr) (dst :addr) (info :addr))
  (bios-bit-unpack src dst info) 0)

(defgba-swi #x11 "BIOS::LZ77UnCompWram" :ret :void :args ((src :addr) (dst :addr))
  (bios-lz77 src dst 0) 0)

(defgba-swi #x12 "BIOS::LZ77UnCompVram" :ret :void :args ((src :addr) (dst :addr))
  (bios-lz77 src dst 1) 0)

(defgba-swi #x13 "BIOS::HuffUnComp" :ret :void :args ((src :addr) (dst :addr)) :clobbers ("R0" "R1")
  (bios-huffman src dst) (bios-stream-ends) 0)

(defgba-swi #x14 "BIOS::RLUnCompWram" :ret :void :args ((src :addr) (dst :addr))
  (bios-run-length src dst 0) 0)

(defgba-swi #x15 "BIOS::RLUnCompVram" :ret :void :args ((src :addr) (dst :addr))
  (bios-run-length src dst 1) 0)

(defgba-swi #x16 "BIOS::Diff8bitUnFilterWram" :ret :void :args ((src :addr) (dst :addr)) :clobbers ("R0" "R1")
  (bios-unfilter src dst 1 1) (bios-stream-ends) 0)

(defgba-swi #x17 "BIOS::Diff8bitUnFilterVram" :ret :void :args ((src :addr) (dst :addr)) :clobbers ("R0" "R1")
  (bios-unfilter src dst 1 2) (bios-stream-ends) 0)

(defgba-swi #x18 "BIOS::Diff16bitUnFilter" :ret :void :args ((src :addr) (dst :addr)) :clobbers ("R0" "R1")
  (bios-unfilter src dst 2 2) (bios-stream-ends) 0)

;; SoundBias: the level at once (the BIOS steps it there)
(defgba-swi #x19 "BIOS::SoundBias" :ret :void :args ((level :u32))
  (cw16 #x04000088 (logior (logand (cr16 #x04000088) #xFC00) (if (= level 0) 0 #x200))) 0)

(defgba-swi #x1F "BIOS::MidiKey2Freq" :ret :u32 :args ((wd :addr) (mk :u32) (fp :u32))
  (setf (gr 0) (bios-midi-key-2-freq wd mk fp)) 0)

(defgba-swi #x1A "BIOS::SoundDriverInit" :ret :void :args () (bios-sound-driver #x1A) 0)
(defgba-swi #x1B "BIOS::SoundDriverMode" :ret :void :args () (bios-sound-driver #x1B) 0)
(defgba-swi #x1C "BIOS::SoundDriverMain" :ret :void :args () (bios-sound-driver #x1C) 0)
(defgba-swi #x1D "BIOS::SoundDriverVSync" :ret :void :args () (bios-sound-driver #x1D) 0)
(defgba-swi #x1E "BIOS::SoundChannelClear" :ret :void :args () (bios-sound-driver #x1E) 0)
(defgba-swi #x20 "BIOS::SoundDriver20" :ret :void :args () (bios-sound-driver #x20) 0)
(defgba-swi #x21 "BIOS::SoundDriver21" :ret :void :args () (bios-sound-driver #x21) 0)
(defgba-swi #x22 "BIOS::SoundDriver22" :ret :void :args () (bios-sound-driver #x22) 0)
(defgba-swi #x23 "BIOS::SoundDriver23" :ret :void :args () (bios-sound-driver #x23) 0)
(defgba-swi #x24 "BIOS::SoundDriver24" :ret :void :args () (bios-sound-driver #x24) 0)
(defgba-swi #x28 "BIOS::SoundDriverVSyncOff" :ret :void :args () (bios-sound-driver #x28) 0)
(defgba-swi #x29 "BIOS::SoundDriverVSyncOn" :ret :void :args () (bios-sound-driver #x29) 0)
(defgba-swi #x2F "BIOS::SoundDriver2F" :ret :void :args () (bios-sound-driver #x2F) 0)

;; MultiBoot: no cable, the transfer fails
(defgba-swi #x25 "BIOS::MultiBoot" :ret :u32 :args ()
  (setf (gr 0) 1) 0)

;; SoundDriverGetJumpList: 36 pointers to a call that returns at once
(defgba-swi #x2A "BIOS::SoundDriverGetJumpList" :ret :addr :args ((dst :addr)) :clobbers ("R0" "R1")
  (dotimes (i 36) (cw32 (wrap 32 (+ dst (* 4 i))) +bios-nop+))
  (setf (gr 0) (wrap 32 (+ dst (* 36 4))) (gr 1) 0)
  0)

(define-swi-dispatch bios-swi-dispatch
  :abi :aapcs32
  :at +bios-swi-entry+
  :mask #xFF
  :cpu-sym nil
  :num-sym number
  :return-value t
  :otherwise ((setq *bios-unknown* (+ *bios-unknown* 1) *bios-unknown-last* number)
              (when (once (+ 16 (logand number 31)))
                (say 0 "bios: SWI " (hex number 2) " is not described: it returns at once, the registers as they were"))
              0))

(defun bios-swi (number)
  "the call NUMBER, on the registers -> 1 when it does not return to its caller (it waits, its frames made, or it
   reset the machine), else 0"
  (declare (type u32 number))
  (setq *bios-calls* (+ *bios-calls* 1))
  (if (bios-refused-p number (gr 0)) 0 (bios-swi-dispatch number)))

;;; ---- the hooks ------------------------------------------------------------------------------------------------

(defun bios-call (pc)
  (declare (type u32 pc))
  (case pc
    (#x18 (bios-irq-enter) t)
    (#x138 (bios-irq-return) t)
    (#x08
     (let* ((back (gr 14)) (thumb (logbitp 5 (cpu-spsr)))
            (number (if thumb (logand (cr16 (- back 2)) #xFF) (ldb (byte 8 16) (cr32 (- back 4))))))
       (declare (type u32 back number))
       (setq *bios-op* +bios-op-swi+)
       (when (= (bios-swi number) 0)
         (cpu-cpsr-set (cpu-spsr))
         (setf (arm-pc *cpu*) back)))
     t)
    (#x348 (intr-wait) t)
    (#x3FF0 (cpu-jump (gr 14)) t)
    ((#x1B4 #x170) (bios-wait-return) t)
    (t nil)))

(defun bios-reset ()
  (setq *bios-calls* 0 *bios-unknown* 0 *bios-irqs* 0 *bios-unknown-last* 0 *bios-sound* 0)
  nil)

(defun bios-say-summary ()
  (say 1 "bios: calls " (udec *bios-calls*) ", interrupts entered " (udec *bios-irqs*) ", the sound driver's "
       (udec *bios-sound*) ", calls not described " (udec *bios-unknown*) " (the last " (hex *bios-unknown-last* 2) ")")
  nil)
