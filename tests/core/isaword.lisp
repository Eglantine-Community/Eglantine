;;;; isaword.lisp - a variable-length ISA on DEFINSN: encodings over a normalised word, units by an encoder.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Four forms of IA-32's ADD and SUB, each a word of 32 bits whose fields are facts of the instruction, not
;;;; places in its bytes: the 66 prefix (p66), whether a ModRM byte follows (modrm) and an imm8 (ib), the
;;;; opcode, ModRM's reg (a register, or the opcode's digit fixed in the encoding) and r/m (mod 11 here, a
;;;; register). XW-UNITS writes the bytes. The bytes wanted are llvm-mc 23.1.7's (--triple=i386
;;;; -show-encoding): addl %edx, %ecx [01 d1]; addw %dx, %cx [66 01 d1]; addl $5, %ecx [83 c1 05];
;;;; subl %ebx, %esi [29 de]. The semantics run on the word as a fixed-width ISA's run on theirs.

(in-package :core)

(defstruct (xw (:conc-name xw-))
  (gpr (make-array 8 :element-type '(unsigned-byte 32) :initial-element 0)
   :type (simple-array (unsigned-byte 32) (8))))

(defun xw-units (insn word)
  "the bytes of INSN (an insn-info of XW) whose normalised word is WORD"
  (declare (ignore insn))
  (let ((out nil))
    (when (= (ldb (byte 1 31) word) 1) (push #x66 out))
    (push (ldb (byte 8 16) word) out)
    (when (= (ldb (byte 1 30) word) 1)
      (push (logior #xC0 (ash (ldb (byte 3 11) word) 3) (ldb (byte 3 8) word)) out))
    (when (= (ldb (byte 1 29) word) 1) (push (ldb (byte 8 0) word) out))
    (nreverse out)))

(defisa xw :width 8 :word 32 :endian :little :state xw :encoder xw-units)
(defregs xw (gpr :count 8 :width 32 :role :gpr :slot xw-gpr))

;;               p66 modrm ib  pad   opcode    pad reg  rm   imm
(definsn xw add32 "0 1 0 00000 00000001 00 reg:3 rm:3 00000000"
  (:operands (dst :rm gpr 32 :rw) (src :reg gpr 32 :r)) (:props :asm "add r/m32, r32")
  (set-reg gpr rm (wrap 32 (+ (reg gpr rm) (reg gpr reg)))))
(definsn xw add16 "1 1 0 00000 00000001 00 reg:3 rm:3 00000000"
  (:operands (dst :rm gpr 16 :rw) (src :reg gpr 16 :r)) (:props :asm "add r/m16, r16")
  (set-reg gpr rm (dpb (+ (reg gpr rm) (reg gpr reg)) (byte 16 0) (reg gpr rm))))
(definsn xw addi8 "0 1 1 00000 10000011 00 000 rm:3 imm:8"
  (:operands (dst :rm gpr 32 :rw) (src :imm imm 8 :r))
  (set-reg gpr rm (wrap 32 (+ (reg gpr rm) (sext 8 imm)))))
(definsn xw sub32 "0 1 0 00000 00101001 00 reg:3 rm:3 00000000"
  (set-reg gpr rm (wrap 32 (- (reg gpr rm) (reg gpr reg)))))

(dolist (c '((add32 (:reg 2 :rm 1) "addl %edx, %ecx" (#x01 #xd1))
             (add16 (:reg 2 :rm 1) "addw %dx, %cx" (#x66 #x01 #xd1))
             (addi8 (:rm 1 :imm 5) "addl $5, %ecx" (#x83 #xc1 #x05))
             (sub32 (:reg 3 :rm 6) "subl %ebx, %esi" (#x29 #xde))))
  (destructuring-bind (name fields text want) c
    (let ((got (apply #'isa-encode-units 'xw name fields)))
      (format t "~(~8A~) ~16A ~{~2,'0X~^ ~}~:[  WRONG, want ~{~2,'0X~^ ~}~;~]~%" name text got (equal got want) want))))

;; the operands and props as written, and a word as its units in memory order (ISA-WORD-UNITS)
(let ((i (find-insn 'xw 'add16)))
  (format t "add16 operands ~(~S~) props ~S~%" (insn-operands i) (insn-props i)))
(format t "xw's word: ~D bits; #x01020304 as units ~{~2,'0X~^ ~}~%" (isa-word-bits (find-isa 'xw))
        (isa-word-units (find-isa 'xw) #x01020304))

;; the semantics, run on the normalised word
(let ((cpu (make-xw)))
  (setf (aref (xw-gpr cpu) 1) #xFFFF0010 (aref (xw-gpr cpu) 2) #x0001FFF5)
  (funcall (insn-fn (find-insn 'xw 'add16)) cpu (isa-encode 'xw 'add16 :reg 2 :rm 1))
  (format t "add16 cx += dx: ~8,'0X~%" (aref (xw-gpr cpu) 1))
  (funcall (insn-fn (find-insn 'xw 'addi8)) cpu (isa-encode 'xw 'addi8 :rm 1 :imm #xFE))
  (format t "addi8 ecx += -2: ~8,'0X~%" (aref (xw-gpr cpu) 1)))
