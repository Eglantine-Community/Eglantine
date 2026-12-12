;;;; state.lisp - the UNIVAC 1100's state: the 128 control registers, P, the PSR, main storage.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A word is 36 bits, one's complement, bit 35 the sign ([U1107] 3-1,
;;;; [U1108-R1] 4-1). The control registers ([U1108-R1] Table 3-6; the
;;;; 1107's film memory at the same addresses): X1 to X15 at 01 to 017, A0
;;;; to A15 at 014 to 033 (so A0 to A3 are X12 to X15), R0 to R15 at 0100 to
;;;; 0117; the exec set at 0140 (X), 0154 (A) and 0120 (R), chosen by the
;;;; PSR's D6. An operand address below 0200 is a control register, except
;;;; for an instruction fetch, an indirect word, a jump's target and an EX's
;;;; target ([U1108-R1] 3-7).
;;;;
;;;; The PSR here holds the designators D0 (carry) to D8 at bits 0 to 8 and
;;;; QW at bit 17 ([U1108-R1] Fig. 9-1 puts D8 to D0 at bits 35 to 27: the
;;;; bits of this slot are *our layout*; LPS and the interrupts, which read
;;;; the PSR as a word, are refused).
;;;;
;;;; Main storage: word w is the 8 bytes at 8w of core's memory, the low 36
;;;; bits the word: *our choice*. Relative addressing (the 1108's BI, BD and
;;;; BS bases, the SLR, the guard mode) is not described: addresses are
;;;; absolute, as with D7 = 1 ([U1108-R1] 9-16). That is :bank-relocation,
;;;; refused (README.md).

(in-package :isa.u1100)

(defstruct (u1100 (:conc-name u1100-))
  (cr (make-array 128 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (128)))
  (pc 0 :type (unsigned-byte 32))
  (npc 0 :type (unsigned-byte 32))
  (psr 0 :type (unsigned-byte 32))
  (exc 0 :type (unsigned-byte 8))
  (ex 0 :type (unsigned-byte 8))         ; 1: EX asked for the word exw to run as the next part of this step
  (exw 0 :type (unsigned-byte 64))
  (bad 0 :type (unsigned-byte 64)))

(defconstant +exc-none+ 0)
(defconstant +exc-illegal+ 1)    ; an illegal code: the interrupt to MSR+0241
(defconstant +exc-halt+ 2)       ; HJ, HKJ: the halt, the jump's target in u1100-bad
(defconstant +exc-divide+ 3)     ; a divide fault: MSR+0247, the registers kept
(defconstant +exc-er+ 4)         ; ER, the executive request: MSR+0242
(defconstant +exc-ts+ 5)         ; TS on a set bit: MSR+0244
(defconstant +exc-guard+ 6)      ; refused: a privileged instruction (the guard mode is not described)
(defconstant +exc-io+ 7)         ; refused: the I/O instructions of 75
(defconstant +exc-float+ 8)      ; refused: the floating point of 76
(defconstant +exc-refused+ 9)    ; refused: a code whose meaning the sources do not settle (README.md)

(defconstant +d-carry+ 1)
(defconstant +d-overflow+ 2)
(defconstant +d-exec+ 64)        ; D6: the exec register set
(defconstant +psr-qw+ #x20000)   ; QW, the quarter-word mode

(defexceptions u1100 :place (u1100-exc cpu)
  :record ((:address (u1100-bad cpu) 64))
  :kinds ((:illegal +exc-illegal+) (:halt +exc-halt+) (:divide +exc-divide+) (:er +exc-er+) (:ts +exc-ts+)
          (:guard +exc-guard+) (:io +exc-io+) (:float +exc-float+) (:refused +exc-refused+)))
(defregs u1100
  (cr :count 128 :width 36 :storage 64 :slot u1100-cr :role :gpr :doc "the control registers")
  (psr :width 32 :slot u1100-psr :doc "the designators and QW"))
(defcontrol u1100 :pc (u1100-pc cpu) :npc (u1100-npc cpu) :addr-width 18 :insn-bytes 1 :rel-base :pc)
(defmem u1100 :order :le :addr-width 32)

(defmacro with-u1100 (&body body)
  `(with-isa (,(u1100-model-isa (first (u1100-models)))) ,@body))

(defconstant +m36+ #xFFFFFFFFF)
(defconstant +m18+ #x3FFFF)

(defun u1100-word (cpu w)
  "main storage word W"
  (declare (type u1100 cpu) (type (unsigned-byte 32) w) (ignorable cpu))
  (with-u1100 (the (unsigned-byte 64) (wrap 36 (mem 64 (* 8 w))))))

(defun u1100-set-word (cpu w v)
  (declare (type u1100 cpu) (type (unsigned-byte 32) w) (type (unsigned-byte 64) v) (ignorable cpu))
  (with-u1100 (set-mem 64 (* 8 w) (wrap 36 v)))
  nil)

(defun u1100-a (cpu a)
  "the control register address of A(a), of the set that D6 chooses"
  (declare (type u1100 cpu) (type (unsigned-byte 8) a))
  (the (unsigned-byte 8) (+ a (if (= (logand (u1100-psr cpu) +d-exec+) 0) #o14 #o154))))

(defun u1100-x (cpu x)
  (declare (type u1100 cpu) (type (unsigned-byte 8) x))
  (the (unsigned-byte 8) (+ x (if (= (logand (u1100-psr cpu) +d-exec+) 0) 0 #o140))))

(defun u1100-r (cpu r)
  (declare (type u1100 cpu) (type (unsigned-byte 8) r))
  (the (unsigned-byte 8) (+ r (if (= (logand (u1100-psr cpu) +d-exec+) 0) #o100 #o120))))
