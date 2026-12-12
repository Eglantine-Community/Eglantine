;;;; state.lisp - the Saturn's state: A to D, R0 to R4, D0, D1, P, the status bits, the return stack, nibble memory.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [SASM] 2.1: "There are four working 64-bit registers, five scratch
;;;; 64-bit registers, two 20-bit data pointer registers, one 4-bit pointer
;;;; register, a 20-bit program counter, a 16-bit input register, and a
;;;; 12-bit output register. Return addresses are stored on an eight-level
;;;; hardware return stack that accepts 20-bit addresses. In addition, there
;;;; are 4 Hardware Status bits, a Carry bit, and 16 Program Status bits."
;;;; 2.6: the hardware status bits are MP (3), SR (2), SB (1) and XM (0).
;;;; 2.7: the arithmetic mode, hexadecimal or decimal (SETHEX, SETDEC).
;;;;
;;;; Memory. [SASM] 2: "Memory is accessed in 4-bit quantities called
;;;; nibbles ... Addresses are 20 bits". A nibble address is a byte of
;;;; core's flat memory (DEFMEM, 20-bit addresses), its low 4 bits the
;;;; nibble: one nibble for each byte, *our choice* (a machine's bus maps
;;;; its ROM and RAM into it). 2.8: "the CPU places the lowest addressed
;;;; nibble in the least significant nibble of the register".
;;;;
;;;; The return stack. Eight levels ([SASM] 2.1). What a push onto a full
;;;; stack and a pop of an empty one do, [SASM] does not say: here, as in
;;;; [MAME-SAT]'s saturn_push and saturn_pop, a push moves each level down
;;;; one and loses the eighth, and a pop moves them up and gives the eighth
;;;; level's place a 0, so that a pop of an empty stack gives 0.
;;;;
;;;; The bus. IN, OUT, the bus commands (CONFIG, UNCNFG, RESET, BUSCB,
;;;; BUSCC, BUSCD, RSI), C=ID and SREQ? reach the devices of the machine:
;;;; they are call effects (core's DEFCALL) of functions that a machine
;;;; defines again (SATURN-BUS-IN, -OUT, -CMD, -ID, -SREQ). Here the bus has
;;;; no device: IN reads 0, an ID is 0, no service is requested.

(in-package :isa.saturn)

(defstruct (saturn (:conc-name saturn-))
  (w (make-array 4 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (4)))          ; the working registers A B C D
  (r (make-array 5 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (5)))          ; the scratch registers R0 to R4
  (d (make-array 2 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (2)))          ; the data pointers D0 D1, 20 bits
  (pr 0 :type (unsigned-byte 8))                          ; P, 4 bits
  (pc 0 :type (unsigned-byte 32))                         ; 20 bits
  (npc 0 :type (unsigned-byte 32))
  (in 0 :type (unsigned-byte 16))                         ; IN, 16 bits
  (out 0 :type (unsigned-byte 16))                        ; OUT, 12 bits
  (carry 0 :type (unsigned-byte 8))
  (st 0 :type (unsigned-byte 16))                         ; the program status bits
  (hst 0 :type (unsigned-byte 8))                         ; the hardware status bits MP SR SB XM
  (dec 0 :type (unsigned-byte 8))                         ; 1: decimal mode (SETDEC)
  (rstk (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (8)))          ; the return stack, level 0 the top
  (ie 0 :type (unsigned-byte 8))                          ; 1: maskable interrupts on (INTON)
  (inirq 0 :type (unsigned-byte 8))                       ; 1: in an interrupt's service, until RTI
  (exc 0 :type (unsigned-byte 8))                         ; a pending exception, polled by the run loop
  (bad 0 :type (unsigned-byte 32)))                       ; the word of an illegal instruction

;;; pending exceptions (saturn-exc)
(defconstant +exc-none+ 0)
(defconstant +exc-illegal+ 1)           ; a code that the model does not decode
(defconstant +exc-shutdown+ 2)          ; SHUTDN: the CPU stops until a wake-up (M-wake, exec.lisp)

;;; the working registers' numbers
(defconstant +ra+ 0)
(defconstant +rb+ 1)
(defconstant +rc+ 2)
(defconstant +rd+ 3)

;;; the hardware status bits ([SASM] 2.6)
(defconstant +hst-xm+ 1)
(defconstant +hst-sb+ 2)
(defconstant +hst-sr+ 4)
(defconstant +hst-mp+ 8)

;;; the bus commands, the argument of SATURN-BUS-CMD (ours: [SASM] gives no numbers)
(defconstant +bus-config+ 1)
(defconstant +bus-uncnfg+ 2)
(defconstant +bus-reset+ 3)
(defconstant +bus-buscb+ 4)
(defconstant +bus-buscc+ 5)
(defconstant +bus-buscd+ 6)
(defconstant +bus-rsi+ 7)

(defexceptions saturn :place (saturn-exc cpu)
  :record ((:address (saturn-bad cpu) 32))
  :kinds ((:illegal +exc-illegal+)
          (:shutdown +exc-shutdown+)))
(defregs saturn
  (w :count 4 :width 64 :slot saturn-w :role :gpr :doc "the working registers A B C D")
  (r :count 5 :width 64 :slot saturn-r :doc "the scratch registers R0 to R4")
  (d :count 2 :width 20 :storage 32 :slot saturn-d :doc "the data pointers D0 D1")
  (pr :width 4 :storage 8 :slot saturn-pr :doc "the pointer register P")
  (carry :width 1 :storage 8 :slot saturn-carry)
  (st :width 16 :slot saturn-st :doc "the program status bits")
  (hst :width 4 :storage 8 :slot saturn-hst :doc "the hardware status bits MP SR SB XM")
  (dec :width 1 :storage 8 :slot saturn-dec :doc "the arithmetic mode: 1 decimal")
  (in :width 16 :slot saturn-in)
  (out :width 12 :storage 16 :slot saturn-out)
  (ie :width 1 :storage 8 :slot saturn-ie)
  (inirq :width 1 :storage 8 :slot saturn-inirq))
(defcontrol saturn :pc (saturn-pc cpu) :npc (saturn-npc cpu) :addr-width 20 :insn-bytes :variable
  :rel-base :pc)
(defmem saturn :order :le :addr-width 20)

;; helpers outside an instruction: the state's declarations, with the build's first model in scope
(defmacro with-saturn (&body body)
  `(with-isa (,(saturn-model-isa (first (saturn-models)))) ,@body))

;;; ---- nibbles -------------------------------------------------------------------------

(defun saturn-nib (cpu a)
  "the nibble at address A"
  (declare (type saturn cpu) (type (unsigned-byte 32) a) (ignorable cpu))
  (with-saturn (the (unsigned-byte 4) (wrap 4 (mem 8 (wrap 20 a))))))

(defun saturn-set-nib (cpu a v)
  "the nibble V to address A"
  (declare (type saturn cpu) (type (unsigned-byte 32) a) (type (unsigned-byte 4) v) (ignorable cpu))
  (with-saturn (set-mem 8 (wrap 20 a) v))
  nil)

(defun saturn-nibs (cpu a k)
  "K nibbles (at most 16) from address A, the first lowest"
  (declare (type saturn cpu) (type (unsigned-byte 32) a) (type (unsigned-byte 8) k))
  (let ((v 0))
    (declare (type (unsigned-byte 64) v))
    (dotimes (i k)
      (setq v (logior v (ash (saturn-nib cpu (+ a i)) (* 4 i)))))
    v))

;;; ---- the return stack -----------------------------------------------------------------

(defun saturn-push (cpu a)
  "A (20 bits) onto the return stack; the eighth level is lost"
  (declare (type saturn cpu) (type (unsigned-byte 32) a))
  (let ((s (saturn-rstk cpu)))
    (loop for i from 7 downto 1 do (setf (aref s i) (aref s (- i 1))))
    (setf (aref s 0) (wrap 20 a)))
  nil)

(defun saturn-pop (cpu)
  "the top of the return stack, taken off; an empty level gives 0"
  (declare (type saturn cpu))
  (let* ((s (saturn-rstk cpu)) (top (aref s 0)))
    (loop for i from 0 below 7 do (setf (aref s i) (aref s (+ i 1))))
    (setf (aref s 7) 0)
    top))

;;; ---- the bus ----------------------------------------------------------------------------

(declaim (notinline saturn-bus-in saturn-bus-out saturn-bus-cmd saturn-bus-id saturn-bus-sreq))

(defun saturn-bus-in (cpu)
  "the IN register's 16 bits, as the bus drives them: no device here"
  (declare (type saturn cpu) (ignore cpu))
  (the (unsigned-byte 16) 0))

(defun saturn-bus-out (cpu v)
  "OUT took the value V (12 bits): no device here"
  (declare (type saturn cpu) (type (unsigned-byte 16) v) (ignore cpu v))
  nil)

(defun saturn-bus-cmd (cpu cmd a)
  "the bus command CMD (+bus-config+ ...), with C(A) as A for CONFIG and UNCNFG: no device here"
  (declare (type saturn cpu) (type (unsigned-byte 8) cmd) (type (unsigned-byte 32) a) (ignore cpu cmd a))
  nil)

(defun saturn-bus-id (cpu)
  "the chip ID that the bus gives C=ID (20 bits): no device here, 0"
  (declare (type saturn cpu) (ignore cpu))
  (the (unsigned-byte 32) 0))

(defun saturn-bus-sreq (cpu)
  "the service request response that SREQ? reads (a nibble): no device here, 0"
  (declare (type saturn cpu) (ignore cpu))
  (the (unsigned-byte 8) 0))

(defcall sat-in (cpu saturn) () u16
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "The IN register from the bus")
  (saturn-bus-in cpu))

(defcall sat-out (cpu saturn) ((v u16)) nil
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "The OUT register's new value to the bus")
  (saturn-bus-out cpu v))

(defcall sat-cmd (cpu saturn) ((cmd u8) (a u32)) nil
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "A bus command")
  (saturn-bus-cmd cpu cmd a))

(defcall sat-id (cpu saturn) () u32
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "The chip ID from the bus")
  (saturn-bus-id cpu))

(defcall sat-sreq (cpu saturn) () u8
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "The service request response from the bus")
  (saturn-bus-sreq cpu))
