;;;; exec.lisp - Sony SPC700 complete 256-opcode (00h..FFh) interpreter, reset, step and run.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.spc700)

;;; ---- 6-Operation ALU Dispatch (OR/AND/EOR/CMP/ADC/SBC) ------------------------------------------

(defun spc-alu-apply (cpu kind dst src)
  "apply ALU KIND (0=OR, 1=AND, 2=EOR, 3=CMP, 4=ADC, 5=SBC) to DST and SRC"
  (declare (type spc700 cpu) (type u8 kind dst src))
  (case kind
    (0 (spc-or8  cpu dst src))
    (1 (spc-and8 cpu dst src))
    (2 (spc-eor8 cpu dst src))
    (3 (spc-cmp8 cpu dst src) dst)
    (4 (spc-adc8 cpu dst src))
    (t (spc-sbc8 cpu dst src))))

(defun spc-exec-alu-group (cpu op)
  "execute opcodes 04..BF with low nibble 4..9 (OR, AND, EOR, CMP, ADC, SBC)"
  (declare (type spc700 cpu) (type u8 op))
  (let* ((hi (ash op -4))
         (lo (logand op #x0F))
         (kind (ash hi -1))
         (odd (logand hi 1))
         (write-back (if (= kind 3) 0 1)))
    (declare (type u8 hi lo kind odd write-back))
    (if (= odd 0)
        (case lo
          (4 ; OP A,dp (3)
           (let ((r (spc-alu-apply cpu kind (spc700-a cpu) (spc-rd8 (spc-dp-addr cpu (spc-fetch8 cpu))))))
             (when (= write-back 1) (setf (spc700-a cpu) r)))
           (spc-add-cycles cpu 3))
          (5 ; OP A,!a16 (4)
           (let ((r (spc-alu-apply cpu kind (spc700-a cpu) (spc-rd8 (spc-fetch16 cpu)))))
             (when (= write-back 1) (setf (spc700-a cpu) r)))
           (spc-add-cycles cpu 4))
          (6 ; OP A,(X) (3)
           (let ((r (spc-alu-apply cpu kind (spc700-a cpu) (spc-rd8 (spc-dp-addr cpu (spc700-x cpu))))))
             (when (= write-back 1) (setf (spc700-a cpu) r)))
           (spc-add-cycles cpu 3))
          (7 ; OP A,[dp+X] (6)
           (let* ((ptr (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF))
                  (ea (spc-dp-rd16 cpu ptr))
                  (r (spc-alu-apply cpu kind (spc700-a cpu) (spc-rd8 ea))))
             (when (= write-back 1) (setf (spc700-a cpu) r)))
           (spc-add-cycles cpu 6))
          (8 ; OP A,#imm (2)
           (let ((r (spc-alu-apply cpu kind (spc700-a cpu) (spc-fetch8 cpu))))
             (when (= write-back 1) (setf (spc700-a cpu) r)))
           (spc-add-cycles cpu 2))
          (t ; 9: OP dp_dst, dp_src (6; 1st byte=src, 2nd byte=dst)
           (let* ((src-v (spc-rd8 (spc-dp-addr cpu (spc-fetch8 cpu))))
                  (dst-ea (spc-dp-addr cpu (spc-fetch8 cpu)))
                  (r (spc-alu-apply cpu kind (spc-rd8 dst-ea) src-v)))
             (when (= write-back 1) (spc-wr8 dst-ea r)))
           (spc-add-cycles cpu 6)))
        (case lo
          (4 ; OP A,dp+X (4)
           (let* ((ea (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF)))
                  (r (spc-alu-apply cpu kind (spc700-a cpu) (spc-rd8 ea))))
             (when (= write-back 1) (setf (spc700-a cpu) r)))
           (spc-add-cycles cpu 4))
          (5 ; OP A,!a16+X (5)
           (let* ((ea (logand (+ (spc-fetch16 cpu) (spc700-x cpu)) #xFFFF))
                  (r (spc-alu-apply cpu kind (spc700-a cpu) (spc-rd8 ea))))
             (when (= write-back 1) (setf (spc700-a cpu) r)))
           (spc-add-cycles cpu 5))
          (6 ; OP A,!a16+Y (5)
           (let* ((ea (logand (+ (spc-fetch16 cpu) (spc700-y cpu)) #xFFFF))
                  (r (spc-alu-apply cpu kind (spc700-a cpu) (spc-rd8 ea))))
             (when (= write-back 1) (setf (spc700-a cpu) r)))
           (spc-add-cycles cpu 5))
          (7 ; OP A,[dp]+Y (6)
           (let* ((ea (logand (+ (spc-dp-rd16 cpu (spc-fetch8 cpu)) (spc700-y cpu)) #xFFFF))
                  (r (spc-alu-apply cpu kind (spc700-a cpu) (spc-rd8 ea))))
             (when (= write-back 1) (setf (spc700-a cpu) r)))
           (spc-add-cycles cpu 6))
          (8 ; OP dp,#imm (5; 1st byte=imm, 2nd byte=dp)
           (let* ((imm (spc-fetch8 cpu))
                  (ea (spc-dp-addr cpu (spc-fetch8 cpu)))
                  (r (spc-alu-apply cpu kind (spc-rd8 ea) imm)))
             (when (= write-back 1) (spc-wr8 ea r)))
           (spc-add-cycles cpu 5))
          (t ; 9: OP (X),(Y) (5)
           (let* ((src-v (spc-rd8 (spc-dp-addr cpu (spc700-y cpu))))
                  (dst-ea (spc-dp-addr cpu (spc700-x cpu)))
                  (r (spc-alu-apply cpu kind (spc-rd8 dst-ea) src-v)))
             (when (= write-back 1) (spc-wr8 dst-ea r)))
           (spc-add-cycles cpu 5)))))
  nil)

;;; ---- Reset & Single Instruction Execution -------------------------------------------------------

(defun spc700-reset (cpu)
  "reset Sony SPC700 from FFFEh reset vector"
  (declare (type spc700 cpu))
  (let ((pc (spc-rd16 +vec-reset+)))
    (declare (type u16 pc))
    (setf (spc700-a cpu) 0
          (spc700-x cpu) 0
          (spc700-y cpu) 0
          (spc700-sp cpu) #xEF
          (spc700-psw cpu) +psw-z+
          (spc700-pc cpu) pc
          (spc700-npc cpu) pc
          (spc700-stopped cpu) 0
          (spc700-cycles cpu) 0
          (spc700-exc cpu) 0
          (spc700-refused cpu) 0))
  nil)

(defun spc700-step (cpu)
  "execute one Sony SPC700 instruction across the full 256-opcode space"
  (declare (type spc700 cpu))
  (when (/= (spc700-stopped cpu) 0)
    (spc-add-cycles cpu 2)
    (return-from spc700-step nil))
  (let* ((op (spc-fetch8 cpu))
         (lo (logand op #x0F)))
    (declare (type u8 op lo))
    (cond
      ;; TCALL 0..15 (x1)
      ((= lo 1)
       (let* ((n (ash op -4))
              (vec (- #xFFDE (* n 2))))
         (declare (type u8 n) (type u16 vec))
         (spc-push16 cpu (spc700-pc cpu))
         (setf (spc700-pc cpu) (spc-rd16 vec))
         (spc-add-cycles cpu 8)))
      ;; SET1 / CLR1 dp.b (x2)
      ((= lo 2)
       (let* ((ea (spc-dp-addr cpu (spc-fetch8 cpu)))
              (mask (ash 1 (ash op -5)))
              (v (spc-rd8 ea)))
         (declare (type u16 ea) (type u8 mask v))
         (if (= (logand op #x10) 0)
             (spc-wr8 ea (logior v mask))
             (spc-wr8 ea (logand v (logxor #xFF mask))))
         (spc-add-cycles cpu 4)))
      ;; BBS / BBC dp.b,rel (x3)
      ((= lo 3)
       (let* ((ea (spc-dp-addr cpu (spc-fetch8 cpu)))
              (rel (spc-fetch8 cpu))
              (bit-set (if (/= (logand (spc-rd8 ea) (ash 1 (ash op -5))) 0) 1 0)))
         (declare (type u16 ea) (type u8 rel bit-set))
         (spc-add-cycles cpu 5)
         (spc-branch cpu rel (if (= (logand op #x10) 0) bit-set (logxor bit-set 1)))))
      ;; ALU group 04..BF with low nibble 4..9
      ((and (< op #xC0) (>= lo 4) (<= lo 9))
       (spc-exec-alu-group cpu op))
      (t
       (case op
         ;; Low nibble 0: flags & branches
         (#x00 (spc-add-cycles cpu 2)) ; NOP
         (#x10 (let ((r (spc-fetch8 cpu))) (spc-add-cycles cpu 2) (spc-branch cpu r (if (= (logand (spc700-psw cpu) +psw-n+) 0) 1 0)))) ; BPL
         (#x20 (spc-set-flag cpu +psw-p+ 0) (spc-add-cycles cpu 2)) ; CLRP
         (#x30 (let ((r (spc-fetch8 cpu))) (spc-add-cycles cpu 2) (spc-branch cpu r (if (/= (logand (spc700-psw cpu) +psw-n+) 0) 1 0)))) ; BMI
         (#x40 (spc-set-flag cpu +psw-p+ 1) (spc-add-cycles cpu 2)) ; SETP
         (#x50 (let ((r (spc-fetch8 cpu))) (spc-add-cycles cpu 2) (spc-branch cpu r (if (= (logand (spc700-psw cpu) +psw-v+) 0) 1 0)))) ; BVC
         (#x60 (spc-set-flag cpu +psw-c+ 0) (spc-add-cycles cpu 2)) ; CLRC
         (#x70 (let ((r (spc-fetch8 cpu))) (spc-add-cycles cpu 2) (spc-branch cpu r (if (/= (logand (spc700-psw cpu) +psw-v+) 0) 1 0)))) ; BVS
         (#x80 (spc-set-flag cpu +psw-c+ 1) (spc-add-cycles cpu 2)) ; SETC
         (#x90 (let ((r (spc-fetch8 cpu))) (spc-add-cycles cpu 2) (spc-branch cpu r (if (= (logand (spc700-psw cpu) +psw-c+) 0) 1 0)))) ; BCC
         (#xA0 (spc-set-flag cpu +psw-i+ 1) (spc-add-cycles cpu 3)) ; EI
         (#xB0 (let ((r (spc-fetch8 cpu))) (spc-add-cycles cpu 2) (spc-branch cpu r (if (/= (logand (spc700-psw cpu) +psw-c+) 0) 1 0)))) ; BCS
         (#xC0 (spc-set-flag cpu +psw-i+ 0) (spc-add-cycles cpu 3)) ; DI
         (#xD0 (let ((r (spc-fetch8 cpu))) (spc-add-cycles cpu 2) (spc-branch cpu r (if (= (logand (spc700-psw cpu) +psw-z+) 0) 1 0)))) ; BNE
         (#xE0 (spc-set-flag cpu (logior +psw-v+ +psw-h+) 0) (spc-add-cycles cpu 2)) ; CLRV
         (#xF0 (let ((r (spc-fetch8 cpu))) (spc-add-cycles cpu 2) (spc-branch cpu r (if (/= (logand (spc700-psw cpu) +psw-z+) 0) 1 0)))) ; BEQ

         ;; C4..F9 MOV & CMP X,#imm
         (#xC4 (spc-wr8 (spc-dp-addr cpu (spc-fetch8 cpu)) (spc700-a cpu)) (spc-add-cycles cpu 4))
         (#xC5 (spc-wr8 (spc-fetch16 cpu) (spc700-a cpu)) (spc-add-cycles cpu 5))
         (#xC6 (spc-wr8 (spc-dp-addr cpu (spc700-x cpu)) (spc700-a cpu)) (spc-add-cycles cpu 4))
         (#xC7 (spc-wr8 (spc-dp-rd16 cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF)) (spc700-a cpu)) (spc-add-cycles cpu 7))
         (#xC8 (spc-cmp8 cpu (spc700-x cpu) (spc-fetch8 cpu)) (spc-add-cycles cpu 2))
         (#xC9 (spc-wr8 (spc-fetch16 cpu) (spc700-x cpu)) (spc-add-cycles cpu 5))
         (#xD4 (spc-wr8 (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF)) (spc700-a cpu)) (spc-add-cycles cpu 5))
         (#xD5 (spc-wr8 (logand (+ (spc-fetch16 cpu) (spc700-x cpu)) #xFFFF) (spc700-a cpu)) (spc-add-cycles cpu 6))
         (#xD6 (spc-wr8 (logand (+ (spc-fetch16 cpu) (spc700-y cpu)) #xFFFF) (spc700-a cpu)) (spc-add-cycles cpu 6))
         (#xD7 (spc-wr8 (logand (+ (spc-dp-rd16 cpu (spc-fetch8 cpu)) (spc700-y cpu)) #xFFFF) (spc700-a cpu)) (spc-add-cycles cpu 7))
         (#xD8 (spc-wr8 (spc-dp-addr cpu (spc-fetch8 cpu)) (spc700-x cpu)) (spc-add-cycles cpu 4))
         (#xD9 (spc-wr8 (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-y cpu)) #xFF)) (spc700-x cpu)) (spc-add-cycles cpu 5))
         (#xE4 (setf (spc700-a cpu) (spc-set-nz8 cpu (spc-rd8 (spc-dp-addr cpu (spc-fetch8 cpu))))) (spc-add-cycles cpu 3))
         (#xE5 (setf (spc700-a cpu) (spc-set-nz8 cpu (spc-rd8 (spc-fetch16 cpu)))) (spc-add-cycles cpu 4))
         (#xE6 (setf (spc700-a cpu) (spc-set-nz8 cpu (spc-rd8 (spc-dp-addr cpu (spc700-x cpu))))) (spc-add-cycles cpu 3))
         (#xE7 (setf (spc700-a cpu) (spc-set-nz8 cpu (spc-rd8 (spc-dp-rd16 cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF))))) (spc-add-cycles cpu 6))
         (#xE8 (setf (spc700-a cpu) (spc-set-nz8 cpu (spc-fetch8 cpu))) (spc-add-cycles cpu 2))
         (#xE9 (setf (spc700-x cpu) (spc-set-nz8 cpu (spc-rd8 (spc-fetch16 cpu)))) (spc-add-cycles cpu 4))
         (#xF4 (setf (spc700-a cpu) (spc-set-nz8 cpu (spc-rd8 (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF))))) (spc-add-cycles cpu 4))
         (#xF5 (setf (spc700-a cpu) (spc-set-nz8 cpu (spc-rd8 (logand (+ (spc-fetch16 cpu) (spc700-x cpu)) #xFFFF)))) (spc-add-cycles cpu 5))
         (#xF6 (setf (spc700-a cpu) (spc-set-nz8 cpu (spc-rd8 (logand (+ (spc-fetch16 cpu) (spc700-y cpu)) #xFFFF)))) (spc-add-cycles cpu 5))
         (#xF7 (setf (spc700-a cpu) (spc-set-nz8 cpu (spc-rd8 (logand (+ (spc-dp-rd16 cpu (spc-fetch8 cpu)) (spc700-y cpu)) #xFFFF)))) (spc-add-cycles cpu 6))
         (#xF8 (setf (spc700-x cpu) (spc-set-nz8 cpu (spc-rd8 (spc-dp-addr cpu (spc-fetch8 cpu))))) (spc-add-cycles cpu 3))
         (#xF9 (setf (spc700-x cpu) (spc-set-nz8 cpu (spc-rd8 (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-y cpu)) #xFF))))) (spc-add-cycles cpu 4))

         ;; Low nibble A: 13-bit bit ops, 16-bit YA ops & MOV dp,dp
         (#x0A (let* ((w (spc-fetch16 cpu)) (b (if (/= (logand (spc-rd8 (logand w #x1FFF)) (ash 1 (ash w -13))) 0) 1 0)))
                 (when (= b 1) (spc-set-flag cpu +psw-c+ 1)) (spc-add-cycles cpu 5))) ; OR1 C,m.b
         (#x1A (let* ((d (spc-fetch8 cpu)) (v (logand (- (spc-dp-rd16 cpu d) 1) #xFFFF)))
                 (spc-wr8 (spc-dp-addr cpu d) (logand v #xFF))
                 (spc-wr8 (spc-dp-addr cpu (logand (+ d 1) #xFF)) (ash v -8))
                 (spc-set-nz16 cpu v) (spc-add-cycles cpu 6))) ; DECW dp
         (#x2A (let* ((w (spc-fetch16 cpu)) (b (if (/= (logand (spc-rd8 (logand w #x1FFF)) (ash 1 (ash w -13))) 0) 1 0)))
                 (when (= b 0) (spc-set-flag cpu +psw-c+ 1)) (spc-add-cycles cpu 5))) ; OR1 C,/m.b
         (#x3A (let* ((d (spc-fetch8 cpu)) (v (logand (+ (spc-dp-rd16 cpu d) 1) #xFFFF)))
                 (spc-wr8 (spc-dp-addr cpu d) (logand v #xFF))
                 (spc-wr8 (spc-dp-addr cpu (logand (+ d 1) #xFF)) (ash v -8))
                 (spc-set-nz16 cpu v) (spc-add-cycles cpu 6))) ; INCW dp
         (#x4A (let* ((w (spc-fetch16 cpu)) (b (if (/= (logand (spc-rd8 (logand w #x1FFF)) (ash 1 (ash w -13))) 0) 1 0)))
                 (when (= b 0) (spc-set-flag cpu +psw-c+ 0)) (spc-add-cycles cpu 4))) ; AND1 C,m.b
         (#x5A (let* ((ya (spc700-ya cpu)) (v (spc-dp-rd16 cpu (spc-fetch8 cpu))))
                 (spc-set-flag cpu +psw-c+ (if (>= ya v) 1 0))
                 (spc-set-nz16 cpu (logand (- ya v) #xFFFF)) (spc-add-cycles cpu 4))) ; CMPW YA,dp
         (#x6A (let* ((w (spc-fetch16 cpu)) (b (if (/= (logand (spc-rd8 (logand w #x1FFF)) (ash 1 (ash w -13))) 0) 1 0)))
                 (when (= b 1) (spc-set-flag cpu +psw-c+ 0)) (spc-add-cycles cpu 4))) ; AND1 C,/m.b
         (#x7A (spc-addw cpu (spc700-ya cpu) (spc-dp-rd16 cpu (spc-fetch8 cpu))) (spc-add-cycles cpu 5)) ; ADDW YA,dp
         (#x8A (let* ((w (spc-fetch16 cpu)) (b (if (/= (logand (spc-rd8 (logand w #x1FFF)) (ash 1 (ash w -13))) 0) 1 0)))
                 (when (= b 1) (setf (spc700-psw cpu) (logxor (spc700-psw cpu) +psw-c+))) (spc-add-cycles cpu 5))) ; EOR1 C,m.b
         (#x9A (spc-subw cpu (spc700-ya cpu) (spc-dp-rd16 cpu (spc-fetch8 cpu))) (spc-add-cycles cpu 5)) ; SUBW YA,dp
         (#xAA (let* ((w (spc-fetch16 cpu)) (b (if (/= (logand (spc-rd8 (logand w #x1FFF)) (ash 1 (ash w -13))) 0) 1 0)))
                 (spc-set-flag cpu +psw-c+ b) (spc-add-cycles cpu 4))) ; MOV1 C,m.b
         (#xBA (spc700-set-ya cpu (spc-set-nz16 cpu (spc-dp-rd16 cpu (spc-fetch8 cpu)))) (spc-add-cycles cpu 5)) ; MOVW YA,dp
         (#xCA (let* ((w (spc-fetch16 cpu)) (ea (logand w #x1FFF)) (mask (ash 1 (ash w -13))) (v (spc-rd8 ea)))
                 (if (/= (logand (spc700-psw cpu) +psw-c+) 0)
                     (spc-wr8 ea (logior v mask))
                     (spc-wr8 ea (logand v (logxor #xFF mask))))
                 (spc-add-cycles cpu 6))) ; MOV1 m.b,C
         (#xDA (let ((d (spc-fetch8 cpu)))
                 (spc-wr8 (spc-dp-addr cpu d) (spc700-a cpu))
                 (spc-wr8 (spc-dp-addr cpu (logand (+ d 1) #xFF)) (spc700-y cpu))
                 (spc-add-cycles cpu 5))) ; MOVW dp,YA
         (#xEA (let* ((w (spc-fetch16 cpu)) (ea (logand w #x1FFF)) (mask (ash 1 (ash w -13))))
                 (spc-wr8 ea (logxor (spc-rd8 ea) mask)) (spc-add-cycles cpu 5))) ; NOT1 m.b
         (#xFA (let* ((v (spc-rd8 (spc-dp-addr cpu (spc-fetch8 cpu))))
                      (dst (spc-dp-addr cpu (spc-fetch8 cpu))))
                 (spc-wr8 dst v) (spc-add-cycles cpu 5))) ; MOV dp_dst,dp_src

         ;; Low nibbles B & C: shifts, rotates, INC/DEC, MOV Y
         (#x0B (let ((ea (spc-dp-addr cpu (spc-fetch8 cpu)))) (spc-wr8 ea (spc-asl8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 4)))
         (#x0C (let ((ea (spc-fetch16 cpu))) (spc-wr8 ea (spc-asl8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 5)))
         (#x1B (let ((ea (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF)))) (spc-wr8 ea (spc-asl8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 5)))
         (#x1C (setf (spc700-a cpu) (spc-asl8 cpu (spc700-a cpu))) (spc-add-cycles cpu 2))
         (#x2B (let ((ea (spc-dp-addr cpu (spc-fetch8 cpu)))) (spc-wr8 ea (spc-rol8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 4)))
         (#x2C (let ((ea (spc-fetch16 cpu))) (spc-wr8 ea (spc-rol8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 5)))
         (#x3B (let ((ea (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF)))) (spc-wr8 ea (spc-rol8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 5)))
         (#x3C (setf (spc700-a cpu) (spc-rol8 cpu (spc700-a cpu))) (spc-add-cycles cpu 2))
         (#x4B (let ((ea (spc-dp-addr cpu (spc-fetch8 cpu)))) (spc-wr8 ea (spc-lsr8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 4)))
         (#x4C (let ((ea (spc-fetch16 cpu))) (spc-wr8 ea (spc-lsr8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 5)))
         (#x5B (let ((ea (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF)))) (spc-wr8 ea (spc-lsr8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 5)))
         (#x5C (setf (spc700-a cpu) (spc-lsr8 cpu (spc700-a cpu))) (spc-add-cycles cpu 2))
         (#x6B (let ((ea (spc-dp-addr cpu (spc-fetch8 cpu)))) (spc-wr8 ea (spc-ror8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 4)))
         (#x6C (let ((ea (spc-fetch16 cpu))) (spc-wr8 ea (spc-ror8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 5)))
         (#x7B (let ((ea (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF)))) (spc-wr8 ea (spc-ror8 cpu (spc-rd8 ea))) (spc-add-cycles cpu 5)))
         (#x7C (setf (spc700-a cpu) (spc-ror8 cpu (spc700-a cpu))) (spc-add-cycles cpu 2))
         (#x8B (let ((ea (spc-dp-addr cpu (spc-fetch8 cpu)))) (spc-wr8 ea (spc-set-nz8 cpu (logand (- (spc-rd8 ea) 1) #xFF))) (spc-add-cycles cpu 4)))
         (#x8C (let ((ea (spc-fetch16 cpu))) (spc-wr8 ea (spc-set-nz8 cpu (logand (- (spc-rd8 ea) 1) #xFF))) (spc-add-cycles cpu 5)))
         (#x9B (let ((ea (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF)))) (spc-wr8 ea (spc-set-nz8 cpu (logand (- (spc-rd8 ea) 1) #xFF))) (spc-add-cycles cpu 5)))
         (#x9C (setf (spc700-a cpu) (spc-set-nz8 cpu (logand (- (spc700-a cpu) 1) #xFF))) (spc-add-cycles cpu 2))
         (#xAB (let ((ea (spc-dp-addr cpu (spc-fetch8 cpu)))) (spc-wr8 ea (spc-set-nz8 cpu (logand (+ (spc-rd8 ea) 1) #xFF))) (spc-add-cycles cpu 4)))
         (#xAC (let ((ea (spc-fetch16 cpu))) (spc-wr8 ea (spc-set-nz8 cpu (logand (+ (spc-rd8 ea) 1) #xFF))) (spc-add-cycles cpu 5)))
         (#xBB (let ((ea (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF)))) (spc-wr8 ea (spc-set-nz8 cpu (logand (+ (spc-rd8 ea) 1) #xFF))) (spc-add-cycles cpu 5)))
         (#xBC (setf (spc700-a cpu) (spc-set-nz8 cpu (logand (+ (spc700-a cpu) 1) #xFF))) (spc-add-cycles cpu 2))
         (#xCB (spc-wr8 (spc-dp-addr cpu (spc-fetch8 cpu)) (spc700-y cpu)) (spc-add-cycles cpu 4))
         (#xCC (spc-wr8 (spc-fetch16 cpu) (spc700-y cpu)) (spc-add-cycles cpu 5))
         (#xDB (spc-wr8 (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF)) (spc700-y cpu)) (spc-add-cycles cpu 5))
         (#xDC (setf (spc700-y cpu) (spc-set-nz8 cpu (logand (- (spc700-y cpu) 1) #xFF))) (spc-add-cycles cpu 2))
         (#xEB (setf (spc700-y cpu) (spc-set-nz8 cpu (spc-rd8 (spc-dp-addr cpu (spc-fetch8 cpu))))) (spc-add-cycles cpu 3))
         (#xEC (setf (spc700-y cpu) (spc-set-nz8 cpu (spc-rd8 (spc-fetch16 cpu)))) (spc-add-cycles cpu 4))
         (#xFB (setf (spc700-y cpu) (spc-set-nz8 cpu (spc-rd8 (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF))))) (spc-add-cycles cpu 4))
         (#xFC (setf (spc700-y cpu) (spc-set-nz8 cpu (logand (+ (spc700-y cpu) 1) #xFF))) (spc-add-cycles cpu 2))

         ;; Low nibble D: PUSH, reg transfers, INC/DEC X, CMP Y,#imm, NOTC
         (#x0D (spc-push8 cpu (spc700-psw cpu)) (spc-add-cycles cpu 4))
         (#x1D (setf (spc700-x cpu) (spc-set-nz8 cpu (logand (- (spc700-x cpu) 1) #xFF))) (spc-add-cycles cpu 2))
         (#x2D (spc-push8 cpu (spc700-a cpu)) (spc-add-cycles cpu 4))
         (#x3D (setf (spc700-x cpu) (spc-set-nz8 cpu (logand (+ (spc700-x cpu) 1) #xFF))) (spc-add-cycles cpu 2))
         (#x4D (spc-push8 cpu (spc700-x cpu)) (spc-add-cycles cpu 4))
         (#x5D (setf (spc700-x cpu) (spc-set-nz8 cpu (spc700-a cpu))) (spc-add-cycles cpu 2))
         (#x6D (spc-push8 cpu (spc700-y cpu)) (spc-add-cycles cpu 4))
         (#x7D (setf (spc700-a cpu) (spc-set-nz8 cpu (spc700-x cpu))) (spc-add-cycles cpu 2))
         (#x8D (setf (spc700-y cpu) (spc-set-nz8 cpu (spc-fetch8 cpu))) (spc-add-cycles cpu 2))
         (#x9D (setf (spc700-x cpu) (spc-set-nz8 cpu (spc700-sp cpu))) (spc-add-cycles cpu 2))
         (#xAD (spc-cmp8 cpu (spc700-y cpu) (spc-fetch8 cpu)) (spc-add-cycles cpu 2))
         (#xBD (setf (spc700-sp cpu) (spc700-x cpu)) (spc-add-cycles cpu 2))
         (#xCD (setf (spc700-x cpu) (spc-set-nz8 cpu (spc-fetch8 cpu))) (spc-add-cycles cpu 2))
         (#xDD (setf (spc700-a cpu) (spc-set-nz8 cpu (spc700-y cpu))) (spc-add-cycles cpu 2))
         (#xED (setf (spc700-psw cpu) (logxor (spc700-psw cpu) +psw-c+)) (spc-add-cycles cpu 3))
         (#xFD (setf (spc700-y cpu) (spc-set-nz8 cpu (spc700-a cpu))) (spc-add-cycles cpu 2))

         ;; Low nibble E: TSET1, TCLR1, CMP X/Y, CBNE, DBNZ, POP, DIV, DAS
         (#x0E (let* ((ea (spc-fetch16 cpu)) (v (spc-rd8 ea)))
                 (spc-set-nz8 cpu (logand (- (spc700-a cpu) v) #xFF))
                 (spc-wr8 ea (logior v (spc700-a cpu))) (spc-add-cycles cpu 6))) ; TSET1 !a16
         (#x1E (spc-cmp8 cpu (spc700-x cpu) (spc-rd8 (spc-fetch16 cpu))) (spc-add-cycles cpu 4))
         (#x2E (let* ((v (spc-rd8 (spc-dp-addr cpu (spc-fetch8 cpu)))) (r (spc-fetch8 cpu)))
                 (spc-add-cycles cpu 5) (spc-branch cpu r (if (/= (spc700-a cpu) v) 1 0)))) ; CBNE dp,rel
         (#x3E (spc-cmp8 cpu (spc700-x cpu) (spc-rd8 (spc-dp-addr cpu (spc-fetch8 cpu)))) (spc-add-cycles cpu 3))
         (#x4E (let* ((ea (spc-fetch16 cpu)) (v (spc-rd8 ea)))
                 (spc-set-nz8 cpu (logand (- (spc700-a cpu) v) #xFF))
                 (spc-wr8 ea (logand v (logxor #xFF (spc700-a cpu)))) (spc-add-cycles cpu 6))) ; TCLR1 !a16
         (#x5E (spc-cmp8 cpu (spc700-y cpu) (spc-rd8 (spc-fetch16 cpu))) (spc-add-cycles cpu 4))
         (#x6E (let* ((ea (spc-dp-addr cpu (spc-fetch8 cpu)))
                      (nv (logand (- (spc-rd8 ea) 1) #xFF))
                      (r (spc-fetch8 cpu)))
                 (spc-wr8 ea nv) (spc-add-cycles cpu 5) (spc-branch cpu r (if (/= nv 0) 1 0)))) ; DBNZ dp,rel
         (#x7E (spc-cmp8 cpu (spc700-y cpu) (spc-rd8 (spc-dp-addr cpu (spc-fetch8 cpu)))) (spc-add-cycles cpu 3))
         (#x8E (setf (spc700-psw cpu) (spc-pop8 cpu)) (spc-add-cycles cpu 4))
         (#x9E (spc-div cpu) (spc-add-cycles cpu 12)) ; DIV YA,X
         (#xAE (setf (spc700-a cpu) (spc-pop8 cpu)) (spc-add-cycles cpu 4))
         (#xBE (spc-das cpu) (spc-add-cycles cpu 3)) ; DAS A
         (#xCE (setf (spc700-x cpu) (spc-pop8 cpu)) (spc-add-cycles cpu 4))
         (#xDE (let* ((v (spc-rd8 (spc-dp-addr cpu (logand (+ (spc-fetch8 cpu) (spc700-x cpu)) #xFF))))
                      (r (spc-fetch8 cpu)))
                 (spc-add-cycles cpu 6) (spc-branch cpu r (if (/= (spc700-a cpu) v) 1 0)))) ; CBNE dp+X,rel
         (#xEE (setf (spc700-y cpu) (spc-pop8 cpu)) (spc-add-cycles cpu 4))
         (#xFE (let ((ny (logand (- (spc700-y cpu) 1) #xFF)) (r (spc-fetch8 cpu)))
                 (setf (spc700-y cpu) ny) (spc-add-cycles cpu 4) (spc-branch cpu r (if (/= ny 0) 1 0)))) ; DBNZ Y,rel

         ;; Low nibble F: BRK, JMP, BRA, CALL, PCALL, RET, RETI, MOV dp,#imm, XCN, (X)+, MUL, DAA, SLEEP, STOP
         (#x0F (spc-push16 cpu (spc700-pc cpu))
               (spc-push8 cpu (spc700-psw cpu))
               (spc-set-flag cpu +psw-b+ 1)
               (spc-set-flag cpu +psw-i+ 0)
               (setf (spc700-pc cpu) (spc-rd16 +vec-brk+))
               (spc-add-cycles cpu 8)) ; BRK
         (#x1F (let ((ea (logand (+ (spc-fetch16 cpu) (spc700-x cpu)) #xFFFF)))
                 (setf (spc700-pc cpu) (spc-rd16 ea)) (spc-add-cycles cpu 6))) ; JMP [!a16+X]
         (#x2F (let ((r (spc-fetch8 cpu))) (spc-add-cycles cpu 2) (spc-branch cpu r 1))) ; BRA (total 4)
         (#x3F (let ((t16 (spc-fetch16 cpu)))
                 (spc-push16 cpu (spc700-pc cpu)) (setf (spc700-pc cpu) t16) (spc-add-cycles cpu 8))) ; CALL
         (#x4F (let ((u (spc-fetch8 cpu)))
                 (spc-push16 cpu (spc700-pc cpu)) (setf (spc700-pc cpu) (logior #xFF00 u)) (spc-add-cycles cpu 6))) ; PCALL
         (#x5F (setf (spc700-pc cpu) (spc-fetch16 cpu)) (spc-add-cycles cpu 3)) ; JMP !a16
         (#x6F (setf (spc700-pc cpu) (spc-pop16 cpu)) (spc-add-cycles cpu 5)) ; RET
         (#x7F (setf (spc700-psw cpu) (spc-pop8 cpu)
                     (spc700-pc cpu) (spc-pop16 cpu)) (spc-add-cycles cpu 6)) ; RETI
         (#x8F (let* ((imm (spc-fetch8 cpu)) (dst (spc-dp-addr cpu (spc-fetch8 cpu))))
                 (spc-wr8 dst imm) (spc-add-cycles cpu 5))) ; MOV dp,#imm
         (#x9F (let ((a (spc700-a cpu)))
                 (setf (spc700-a cpu) (spc-set-nz8 cpu (logior (ash a -4) (logand (ash a 4) #xF0))))
                 (spc-add-cycles cpu 5))) ; XCN A
         (#xAF (let ((x (spc700-x cpu)))
                 (spc-wr8 (spc-dp-addr cpu x) (spc700-a cpu))
                 (setf (spc700-x cpu) (logand (+ x 1) #xFF))
                 (spc-add-cycles cpu 4))) ; MOV (X)+,A
         (#xBF (let ((x (spc700-x cpu)))
                 (setf (spc700-a cpu) (spc-set-nz8 cpu (spc-rd8 (spc-dp-addr cpu x)))
                       (spc700-x cpu) (logand (+ x 1) #xFF))
                 (spc-add-cycles cpu 4))) ; MOV A,(X)+
         (#xCF (spc-mul cpu) (spc-add-cycles cpu 9)) ; MUL YA
         (#xDF (spc-daa cpu) (spc-add-cycles cpu 3)) ; DAA A
         (#xEF (setf (spc700-stopped cpu) 1) (spc-add-cycles cpu 3)) ; SLEEP
         (#xFF (setf (spc700-stopped cpu) 1) (spc-add-cycles cpu 3)) ; STOP
         (t
          (setf (spc700-exc cpu) +exc-refused+
                (spc700-refused cpu) op))))))
  (setf (spc700-npc cpu) (spc700-pc cpu))
  nil)

(defun spc700-run (cpu n)
  "execute up to N Sony SPC700 instructions, stopping on refusal or STOP/SLEEP"
  (declare (type spc700 cpu) (type u32 n))
  (dotimes (i n)
    (when (or (/= (spc700-exc cpu) 0) (/= (spc700-stopped cpu) 0)) (return))
    (spc700-step cpu))
  nil)
