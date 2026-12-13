;;;; bios.lisp - the HLE ARM9 BIOS: its interrupt entry and its software interrupts (SWI), done by the machine, no BIOS image read.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A port of [SCARLETNX-NDS] src/nds/bios/bios.c and the BIOS's part of
;;;; src/nds/cpu/cpu.c; the calls' numbers, arguments and results are
;;;; GBATEK's "BIOS Functions" *(unverified)*. The machine (cpu.lisp) takes
;;;; the exception as the CPU does, to the vectors at FFFF0000h, and gives
;;;; every pc in the BIOS's range to BIOS-CALL (sched.lisp's hook, defined
;;;; again here):
;;;;
;;;; - FFFF0018h, the IRQ vector (IRQ mode, its LR the interrupted
;;;;   instruction + 4): R0-R3, R12 and LR pushed on the IRQ stack, R0 the
;;;;   DTCM's end, LR FFFF0290h, then the handler the game left at the DTCM's
;;;;   last word (ARM or Thumb by its bit 0). With none there yet, the
;;;;   interrupt returns at once and 64 bus cycles pass.
;;;; - FFFF0290h, the handler's return: the registers popped, the CPSR from
;;;;   the SPSR, the pc LR - 4 (the BIOS's SUBS PC, LR, #4).
;;;; - FFFF0008h, the SWI vector (supervisor mode, its LR after the SWI): the
;;;;   call's number from the instruction (bits 16-23 of an ARM SWI, 0-7 of a
;;;;   Thumb one). A call that ends at once runs on R0-R3 and returns (the
;;;;   CPSR from the SPSR, the pc LR). Halt, IntrWait and VBlankIntrWait wait
;;;;   as the BIOS does: the caller's CPSR, R11, R12 and return on the
;;;;   supervisor's stack, system mode with the caller's I bit, R2 and LR on
;;;;   its stack, LR FFFF0310h, the pc FFFF02F0h (Halt) or FFFF02D0h
;;;;   (IntrWait's loop), the ARM9 halted.
;;;; - FFFF02D0h, IntrWait's loop, reached when the ARM9 woke and no
;;;;   interrupt it may take came, or after a handler: the flags R1 names out
;;;;   of those the handler keeps at the DTCM's end - 8, IME on; any of them
;;;;   ends the wait, else the ARM9 halts again.
;;;; - FFFF02F0h (Halt's wake) and FFFF0310h: the waiting call's return.
;;;;
;;;; The entry, the return, the waits' frames and IntrWait's check are
;;;; src/sys/gbads/bios.lisp's, the GBA's too, with this file's places and
;;;; addresses (BIOS-HANDLER-SLOT, ...).
;;;;
;;;; LZ77UnCompReadByCallback, RLUnCompReadByCallback and HuffUnCompReadBy-
;;;; Callback read through functions the game gives (R3); every one the SDK
;;;; gives reads memory from R0 on, so memory is read here and the functions
;;;; are not called, as [SCARLETNX-NDS] does (said once). SoftReset and the
;;;; numbers the BIOS does not have are counted and said once each: the call
;;;; returns with the registers as they were.

(in-package :sys.nds)

(defconstant +bios-swi-entry+ #xFFFF0008)
(defconstant +bios-irq-return+ #xFFFF0290)
(defconstant +bios-intr-wait+ #xFFFF02D0)
(defconstant +bios-halt+ #xFFFF02F0)
(defconstant +bios-swi-return+ #xFFFF0310)

(defun dtcm-end () (+ (logand *cp15-dtcm* #xFFFFF000) #x4000))

;;; ---- the interrupt's entry and return -------------------------------------------------------------------

;; the running CPU's: the ARM9's, or an ARM7's that runs its program (bios7.lisp: its handler at 0380FFFCh, its
;; flags at 0380FFF8h, R0 04000000h)
(defun bios-handler-slot () (if (= *running-cpu* 1) #x0380FFFC (- (dtcm-end) 4)))
(defun bios-irq-r0 () (if (= *running-cpu* 1) #x04000000 (dtcm-end)))
(defun bios-irq-return-at () (if (= *running-cpu* 1) +bios7-irq-return+ +bios-irq-return+))
(defun bios-swi-return-at () (if (= *running-cpu* 1) +bios7-swi-return+ +bios-swi-return+))
(defun bios-flags-at () (if (= *running-cpu* 1) #x0380FFF8 (- (dtcm-end) 8)))

;;; ---- the calls that wait ----------------------------------------------------------------------------------

(defun bios-wait-at (at)
  "a call that waits: its frames (src/sys/gbads/bios.lisp), then the pc AT, the ARM9 halted"
  (declare (type u32 at))
  (bios-wait-enter)
  (setf (arm-pc *cpu*) at)
  (setq *halted* 1)
  nil)

;;; ---- the calls that end at once -----------------------------------------------------------------------------
;;; Div, Sqrt, CpuSet, CpuFastSet, BitUnPack, the decompressors and the unfilters are src/sys/gbads/bios.lisp's,
;;; the GBA's BIOS's too; GetCRC16 is the DS's own (below)

(defun bios-say-callback ()
  (when (once 41)
    (say 1 "bios: the game decompresses through the BIOS with its own reader: taken as one that reads memory"))
  nil)

(define-swi-hook-macro defnds9-swi
  :abi :aapcs32
  :at +bios-swi-entry+
  :selector :imm
  :selector-mask #xFF
  :prefix "NDS9/SWI-"
  :package :sys.nds
  :outcomes (:go :wait)
  :cpu-sym nil
  :arg-type u32
  :return-value t
  :reg-form (lambda (idx) `(gr ,idx))
  :stack-form (lambda (off) `(cr32 (wrap 32 (+ (gr 13) ,off)))))

(defnds9-swi #x03 "BIOS9::WaitByLoop" :ret :void :args ((count :u32))
  (setq *cycles* (+ *cycles* (* 2 count))) 0)

(defnds9-swi #x04 "BIOS9::IntrWait" :ret :void :args ((discard :u32) (flags :u32)) :outcomes (:wait)
  (bios-wait-at +bios-intr-wait+)
  (when (/= discard 0) (intr-check))
  (setq *ime* 1)
  1)

(defnds9-swi #x05 "BIOS9::VBlankIntrWait" :ret :void :args () :outcomes (:wait)
  (setf (gr 0) 1 (gr 1) 1)
  (bios-wait-at +bios-intr-wait+)
  (intr-check)
  (setq *ime* 1)
  1)

(defnds9-swi #x06 "BIOS9::Halt" :ret :void :args () :outcomes (:wait)
  (bios-wait-at +bios-halt+) 1)

(defnds9-swi #x09 "BIOS9::Div" :ret :i32 :args ((num :i32) (den :i32)) :clobbers ("R0" "R1" "R3")
  (bios-div (sext 32 num) (sext 32 den)) 0)

(defnds9-swi #x0B "BIOS9::CpuSet" :ret :void :args ((src :addr) (dst :addr) (cnt :u32))
  (bios-cpu-set src dst cnt 0) 0)

(defnds9-swi #x0C "BIOS9::CpuFastSet" :ret :void :args ((src :addr) (dst :addr) (cnt :u32))
  (bios-cpu-set src dst cnt 1) 0)

(defnds9-swi #x0D "BIOS9::Sqrt" :ret :u32 :args ((x :u32))
  (setf (gr 0) (bios-sqrt x)) 0)

(defnds9-swi #x0E "BIOS9::GetCRC16" :ret :u32 :args ((crc :u32) (at :addr) (n :u32))
  (unless (= (ash at -24) 4) (setf (gr 0) (bios-crc16 crc at n))) 0)

(defnds9-swi #x0F "BIOS9::IsDebugger" :ret :u32 :args ()
  (setf (gr 0) 0) 0)

(defnds9-swi #x10 "BIOS9::BitUnPack" :ret :void :args ((src :addr) (dst :addr) (info :addr))
  (bios-bit-unpack src dst info) 0)

(defnds9-swi #x11 "BIOS9::LZ77UnCompWram" :ret :void :args ((src :addr) (dst :addr))
  (bios-lz77 src dst 0) 0)

(defnds9-swi #x12 "BIOS9::LZ77UnCompReadByCallback" :ret :u32 :args ((src :addr) (dst :addr))
  (bios-say-callback) (bios-lz77 src dst 1) (setf (gr 0) (ash (cr32 src) -8)) 0)

(defnds9-swi #x13 "BIOS9::HuffUnCompReadByCallback" :ret :u32 :args ((src :addr) (dst :addr))
  (bios-say-callback) (bios-huffman src dst) (setf (gr 0) (ash (cr32 src) -8)) 0)

(defnds9-swi #x14 "BIOS9::RLUnCompWram" :ret :void :args ((src :addr) (dst :addr))
  (bios-run-length src dst 0) 0)

(defnds9-swi #x15 "BIOS9::RLUnCompReadByCallback" :ret :u32 :args ((src :addr) (dst :addr))
  (bios-say-callback) (bios-run-length src dst 1) (setf (gr 0) (ash (cr32 src) -8)) 0)

(defnds9-swi #x16 "BIOS9::Diff8bitUnFilterWram" :ret :void :args ((src :addr) (dst :addr))
  (bios-unfilter src dst 1 1) 0)

(defnds9-swi #x18 "BIOS9::Diff16bitUnFilter" :ret :void :args ((src :addr) (dst :addr))
  (bios-unfilter src dst 2 2) 0)

(defnds9-swi #x1F "BIOS9::CustomPost" :ret :void :args ((val :u32))
  (setq *postflg* (logior (logand val 3) (logand *postflg* 1))) 0)

(define-swi-dispatch bios-swi
  :abi :aapcs32
  :at +bios-swi-entry+
  :mask #xFF
  :cpu-sym nil
  :num-sym number
  :return-value t
  :doc "the call NUMBER, on the registers -> 1 when it waits (its frames made), else 0"
  :prologue ((setq *bios-calls* (+ *bios-calls* 1)))
  :otherwise ((setq *bios-unknown* (+ *bios-unknown* 1) *bios-unknown-last* number)
              (when (once (+ 42 (logand number 15)))
                (say 0 "bios: SWI " (hex number 2) " is not described (SoftReset, or no such call): it returns at once"))
              0))

;;; ---- the hooks ------------------------------------------------------------------------------------------------

(defun bios-call (pc)
  (declare (type u32 pc))
  (case pc
    (#xFFFF0018 (bios-irq-enter) t)
    (#xFFFF0290 (bios-irq-return) t)
    (#xFFFF0008
     (let* ((back (gr 14)) (thumb (logbitp 5 (cpu-spsr)))
            (number (if thumb (logand (cr16 (- back 2)) #xFF) (ldb (byte 8 16) (cr32 (- back 4))))))
       (declare (type u32 back number))
       (when (= (bios-swi number) 0)
         (cpu-cpsr-set (cpu-spsr))
         (setf (arm-pc *cpu*) back)))
     t)
    (#xFFFF02D0
     (if (/= (intr-check) 0) (bios-wait-return) (setq *halted* 1))
     t)
    ((#xFFFF02F0 #xFFFF0310) (bios-wait-return) t)
    (t nil)))

(defun bios-reset ()
  (setq *bios-calls* 0 *bios-unknown* 0 *bios-irqs* 0)
  nil)

(defun bios-say-summary ()
  (say 1 "bios: calls " (udec *bios-calls*) ", interrupts entered " (udec *bios-irqs*) ", calls not described "
       (udec *bios-unknown*) " (the last " (hex *bios-unknown-last* 2) ")")
  nil)
