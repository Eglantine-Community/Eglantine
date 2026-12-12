;;;; exec.lisp - Intel MCS-48 complete opcode interpreter, timer/counter, interrupts and run loop.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.mcs48)

;;; ---- Internal RAM, Register Banks & Stack -------------------------------------------------------

(defun mcs48-ram-read (cpu addr)
  (declare (type mcs48 cpu) (type u8 addr))
  (aref (mcs48-ram cpu) (logand addr (mcs48-ram-mask cpu))))

(defun mcs48-ram-write (cpu addr val)
  (declare (type mcs48 cpu) (type u8 addr val))
  (setf (aref (mcs48-ram cpu) (logand addr (mcs48-ram-mask cpu))) val)
  nil)

(defun mcs48-reg-addr (cpu r)
  (declare (type mcs48 cpu) (type u8 r))
  (let ((base (if (/= (logand (mcs48-psw cpu) +psw-bs+) 0) #x18 #x00)))
    (declare (type u8 base))
    (logior base (logand r 7))))

(defun mcs48-reg-read (cpu r)
  (declare (type mcs48 cpu) (type u8 r))
  (mcs48-ram-read cpu (mcs48-reg-addr cpu r)))

(defun mcs48-reg-write (cpu r val)
  (declare (type mcs48 cpu) (type u8 r val))
  (mcs48-ram-write cpu (mcs48-reg-addr cpu r) val)
  nil)

(defun mcs48-fetch8 (cpu)
  (declare (type mcs48 cpu))
  (let* ((pc (mcs48-pc cpu))
         (v (mcs48-rom-read8 pc)))
    (declare (type u16 pc) (type u8 v))
    (setf (mcs48-pc cpu) (logior (logand pc #x800) (logand (+ pc 1) #x7FF)))
    v))

(defun mcs48-push-pc (cpu)
  (declare (type mcs48 cpu))
  (let* ((psw (mcs48-psw cpu))
         (sp (logand psw +psw-sp-mask+))
         (slot (+ #x08 (* sp 2)))
         (pc (mcs48-pc cpu)))
    (declare (type u8 psw sp slot) (type u16 pc))
    (mcs48-ram-write cpu slot (logand pc #xFF))
    (mcs48-ram-write cpu (+ slot 1) (logior (logand psw #xF0) (logand (ash pc -8) #x0F)))
    (setf (mcs48-psw cpu) (logior (logand psw #xF8) (logand (+ sp 1) 7) +psw-fixed+)))
  nil)

(defun mcs48-pop-pc (cpu restore-psw)
  (declare (type mcs48 cpu) (type u8 restore-psw))
  (let* ((psw (mcs48-psw cpu))
         (sp (logand (- (logand psw +psw-sp-mask+) 1) 7))
         (slot (+ #x08 (* sp 2)))
         (lo (mcs48-ram-read cpu slot))
         (hi (mcs48-ram-read cpu (+ slot 1))))
    (declare (type u8 psw sp slot lo hi))
    (setf (mcs48-pc cpu) (logior (ash (logand hi #x0F) 8) lo))
    (if (/= restore-psw 0)
        (setf (mcs48-psw cpu) (logior (logand hi #xF0) +psw-fixed+ sp)
              (mcs48-in-irq cpu) 0)
        (setf (mcs48-psw cpu) (logior (logand psw #xF8) +psw-fixed+ sp))))
  nil)

;;; ---- Timer / Counter ----------------------------------------------------------------------------

(defun mcs48-inc-timer (cpu)
  (declare (type mcs48 cpu))
  (let ((nt (logand (+ (mcs48-timer cpu) 1) #xFF)))
    (declare (type u8 nt))
    (setf (mcs48-timer cpu) nt)
    (when (= nt 0)
      (setf (mcs48-tf cpu) 1)
      (when (/= (mcs48-tirq-en cpu) 0)
        (setf (mcs48-tirq-pend cpu) 1))))
  nil)

(defun mcs48-tick-timer (cpu mcycles)
  (declare (type mcs48 cpu) (type u32 mcycles))
  (setf (mcs48-cycles cpu) (wrap 64 (+ (mcs48-cycles cpu) mcycles)))
  (when (= (mcs48-tmode cpu) 1)
    (let ((p (+ (mcs48-tprescale cpu) mcycles)))
      (declare (type u32 p))
      (loop while (>= p 32) do
        (setq p (- p 32))
        (mcs48-inc-timer cpu))
      (setf (mcs48-tprescale cpu) (logand p #x1F))))
  nil)

(defun mcs48-set-t1 (cpu level)
  "drive T1 test/counter input; falling edge (1->0) increments T in counter mode"
  (declare (type mcs48 cpu) (type u8 level))
  (let ((l (if (/= level 0) 1 0)))
    (declare (type u8 l))
    (when (and (= (mcs48-tmode cpu) 2) (= (mcs48-t1-last cpu) 1) (= l 0))
      (mcs48-inc-timer cpu))
    (setf (mcs48-t1-last cpu) l
          (mcs48-t1 cpu) l))
  nil)

;;; ---- ALU Helpers --------------------------------------------------------------------------------

(defun mcs48-add (cpu val carry-in)
  (declare (type mcs48 cpu) (type u8 val carry-in))
  (let* ((a (mcs48-a cpu))
         (lo (+ (logand a #x0F) (logand val #x0F) carry-in))
         (sum (+ a val carry-in))
         (psw (logand (mcs48-psw cpu) #x3F)))
    (declare (type u8 a psw) (type u16 lo sum))
    (when (> lo #x0F) (setq psw (logior psw +psw-ac+)))
    (when (> sum #xFF) (setq psw (logior psw +psw-cy+)))
    (setf (mcs48-a cpu) (logand sum #xFF)
          (mcs48-psw cpu) (logior psw +psw-fixed+)))
  nil)

(defun mcs48-daa (cpu)
  (declare (type mcs48 cpu))
  (let* ((a (mcs48-a cpu))
         (psw (mcs48-psw cpu))
         (cy (if (/= (logand psw +psw-cy+) 0) 1 0))
         (ac (if (/= (logand psw +psw-ac+) 0) 1 0))
         (res a))
    (declare (type u8 a psw cy ac) (type u16 res))
    (when (or (> (logand res #x0F) 9) (= ac 1))
      (setq res (+ res 6))
      (when (> res #xFF) (setq cy 1)))
    (when (or (> (logand (ash res -4) #x0F) 9) (= cy 1))
      (setq res (+ res #x60))
      (when (> res #xFF) (setq cy 1)))
    (setf (mcs48-a cpu) (logand res #xFF)
          (mcs48-psw cpu) (logior (logand psw #x7F) (if (= cy 1) +psw-cy+ 0) +psw-fixed+)))
  nil)

(defun mcs48-jcc (cpu cond-p)
  (declare (type mcs48 cpu) (type u8 cond-p))
  (let ((addr (mcs48-fetch8 cpu)))
    (declare (type u8 addr))
    (when (/= cond-p 0)
      (setf (mcs48-pc cpu) (logior (logand (mcs48-pc cpu) #xF00) addr))))
  nil)

(defun mcs48-jmp-target (cpu op addr)
  (declare (type mcs48 cpu) (type u8 op addr))
  (let ((page (logand (ash op -5) 7))
        (bank (if (= (mcs48-in-irq cpu) 0) (ash (logand (mcs48-dbf cpu) 1) 11) 0)))
    (declare (type u16 page bank))
    (logior bank (ash page 8) addr)))

;;; ---- Interrupt Handling & Reset -----------------------------------------------------------------

(defun mcs48-check-irqs (cpu)
  "check external /INT (003h) and timer overflow (007h); returns 1 if an interrupt was taken"
  (declare (type mcs48 cpu))
  (if (/= (mcs48-in-irq cpu) 0)
      0
      (cond
        ((and (/= (mcs48-irq-en cpu) 0) (/= (mcs48-irq cpu) 0))
         (mcs48-push-pc cpu)
         (setf (mcs48-in-irq cpu) 1
               (mcs48-pc cpu) +vec-irq+)
         (mcs48-tick-timer cpu 2)
         1)
        ((and (/= (mcs48-tirq-en cpu) 0) (/= (mcs48-tirq-pend cpu) 0))
         (mcs48-push-pc cpu)
         (setf (mcs48-tirq-pend cpu) 0
               (mcs48-in-irq cpu) 1
               (mcs48-pc cpu) +vec-timer+)
         (mcs48-tick-timer cpu 2)
         1)
        (t 0))))

(defun mcs48-reset (cpu &optional (ram-mask #x7F))
  "reset MCS-48 MCU to power-on state (RAM-MASK 3Fh=64B 8048/8035, 7Fh=128B 8049/8039)"
  (declare (type mcs48 cpu) (type u8 ram-mask))
  (dotimes (i 256) (setf (aref (mcs48-ram cpu) i) 0))
  (setf (mcs48-a cpu) 0
        (mcs48-psw cpu) +psw-fixed+
        (mcs48-f1 cpu) 0
        (mcs48-pc cpu) +vec-reset+
        (mcs48-npc cpu) +vec-reset+
        (mcs48-dbf cpu) 0
        (mcs48-timer cpu) 0
        (mcs48-tprescale cpu) 0
        (mcs48-tmode cpu) 0
        (mcs48-tf cpu) 0
        (mcs48-tirq-en cpu) 0
        (mcs48-tirq-pend cpu) 0
        (mcs48-irq-en cpu) 0
        (mcs48-irq cpu) 0
        (mcs48-in-irq cpu) 0
        (mcs48-t0 cpu) 0
        (mcs48-t1 cpu) 0
        (mcs48-t1-last cpu) 0
        (mcs48-p1 cpu) #xFF
        (mcs48-p2 cpu) #xFF
        (mcs48-bus cpu) #xFF
        (mcs48-ram-mask cpu) ram-mask
        (mcs48-cycles cpu) 0
        (mcs48-exc cpu) 0
        (mcs48-refused cpu) 0)
  nil)

;;; ---- Single Instruction Execution ---------------------------------------------------------------

(defun mcs48-step (cpu)
  "execute one MCS-48 instruction or pending interrupt"
  (declare (type mcs48 cpu))
  (when (= (mcs48-check-irqs cpu) 1)
    (setf (mcs48-npc cpu) (mcs48-pc cpu))
    (return-from mcs48-step nil))
  (let* ((op (mcs48-fetch8 cpu))
         (cyc 1))
    (declare (type u8 op) (type u32 cyc))
    (cond
      ;; JMP addr11: 04, 24, 44, 64, 84, A4, C4, E4
      ((= (logand op #x1F) #x04)
       (let ((lo (mcs48-fetch8 cpu)))
         (declare (type u8 lo))
         (setf (mcs48-pc cpu) (mcs48-jmp-target cpu op lo))
         (setq cyc 2)))
      ;; CALL addr11: 14, 34, 54, 74, 94, B4, D4, F4
      ((= (logand op #x1F) #x14)
       (let ((lo (mcs48-fetch8 cpu)))
         (declare (type u8 lo))
         (mcs48-push-pc cpu)
         (setf (mcs48-pc cpu) (mcs48-jmp-target cpu op lo))
         (setq cyc 2)))
      ;; JBn addr8: 12, 32, 52, 72, 92, B2, D2, F2
      ((= (logand op #x1F) #x12)
       (let ((bit (logand (ash op -5) 7)))
         (declare (type u8 bit))
         (mcs48-jcc cpu (if (logbitp bit (mcs48-a cpu)) 1 0))
         (setq cyc 2)))
      ;; Register-indexed ops (bits 2:0 = r)
      ((and (>= op #x18) (<= op #x1F)) ; INC Rr
       (let ((r (logand op 7)))
         (mcs48-reg-write cpu r (logand (+ (mcs48-reg-read cpu r) 1) #xFF))))
      ((and (>= op #x28) (<= op #x2F)) ; XCH A,Rr
       (let* ((r (logand op 7)) (v (mcs48-reg-read cpu r)))
         (declare (type u8 r v))
         (mcs48-reg-write cpu r (mcs48-a cpu))
         (setf (mcs48-a cpu) v)))
      ((and (>= op #x48) (<= op #x4F)) ; ORL A,Rr
       (setf (mcs48-a cpu) (logior (mcs48-a cpu) (mcs48-reg-read cpu (logand op 7)))))
      ((and (>= op #x58) (<= op #x5F)) ; ANL A,Rr
       (setf (mcs48-a cpu) (logand (mcs48-a cpu) (mcs48-reg-read cpu (logand op 7)))))
      ((and (>= op #x68) (<= op #x6F)) ; ADD A,Rr
       (mcs48-add cpu (mcs48-reg-read cpu (logand op 7)) 0))
      ((and (>= op #x78) (<= op #x7F)) ; ADDC A,Rr
       (mcs48-add cpu (mcs48-reg-read cpu (logand op 7))
                  (if (/= (logand (mcs48-psw cpu) +psw-cy+) 0) 1 0)))
      ((and (>= op #xA8) (<= op #xAF)) ; MOV Rr,A
       (mcs48-reg-write cpu (logand op 7) (mcs48-a cpu)))
      ((and (>= op #xB8) (<= op #xBF)) ; MOV Rr,#imm
       (mcs48-reg-write cpu (logand op 7) (mcs48-fetch8 cpu))
       (setq cyc 2))
      ((and (>= op #xC8) (<= op #xCF)) ; DEC Rr
       (let ((r (logand op 7)))
         (mcs48-reg-write cpu r (logand (- (mcs48-reg-read cpu r) 1) #xFF))))
      ((and (>= op #xD8) (<= op #xDF)) ; XRL A,Rr
       (setf (mcs48-a cpu) (logxor (mcs48-a cpu) (mcs48-reg-read cpu (logand op 7)))))
      ((and (>= op #xE8) (<= op #xEF)) ; DJNZ Rr,addr8
       (let* ((r (logand op 7))
              (nv (logand (- (mcs48-reg-read cpu r) 1) #xFF)))
         (declare (type u8 r nv))
         (mcs48-reg-write cpu r nv)
         (mcs48-jcc cpu (if (/= nv 0) 1 0))
         (setq cyc 2)))
      ((and (>= op #xF8) (<= op #xFF)) ; MOV A,Rr
       (setf (mcs48-a cpu) (mcs48-reg-read cpu (logand op 7))))
      ;; Expander 4-bit port ops P4..P7
      ((and (>= op #x0C) (<= op #x0F)) ; MOVD A,Pp
       (setf (mcs48-a cpu) (logand (mcs48-io-read8 (+ 4 (logand op 3))) #x0F))
       (setq cyc 2))
      ((and (>= op #x3C) (<= op #x3F)) ; MOVD Pp,A
       (mcs48-io-write8 (+ 4 (logand op 3)) (logand (mcs48-a cpu) #x0F))
       (setq cyc 2))
      ((and (>= op #x8C) (<= op #x8F)) ; ORLD Pp,A
       (let* ((p (+ 4 (logand op 3)))
              (nv (logior (logand (mcs48-io-read8 p) #x0F) (logand (mcs48-a cpu) #x0F))))
         (declare (type u8 p nv))
         (mcs48-io-write8 p nv)
         (setq cyc 2)))
      ((and (>= op #x9C) (<= op #x9F)) ; ANLD Pp,A
       (let* ((p (+ 4 (logand op 3)))
              (nv (logand (mcs48-io-read8 p) (mcs48-a cpu) #x0F)))
         (declare (type u8 p nv))
         (mcs48-io-write8 p nv)
         (setq cyc 2)))
      (t
       (case op
         (#x00 nil) ; NOP
         (#x02 ; OUTL BUS,A
          (setf (mcs48-bus cpu) (mcs48-a cpu))
          (mcs48-io-write8 0 (mcs48-a cpu))
          (setq cyc 2))
         (#x03 ; ADD A,#imm
          (mcs48-add cpu (mcs48-fetch8 cpu) 0)
          (setq cyc 2))
         (#x05 (setf (mcs48-irq-en cpu) 1)) ; EN I
         (#x07 (setf (mcs48-a cpu) (logand (- (mcs48-a cpu) 1) #xFF))) ; DEC A
         (#x08 ; INS A,BUS
          (setf (mcs48-a cpu) (mcs48-io-read8 0))
          (setq cyc 2))
         (#x09 ; IN A,P1
          (setf (mcs48-a cpu) (logand (mcs48-p1 cpu) (mcs48-io-read8 1)))
          (setq cyc 2))
         (#x0A ; IN A,P2
          (setf (mcs48-a cpu) (logand (mcs48-p2 cpu) (mcs48-io-read8 2)))
          (setq cyc 2))
         ((#x10 #x11) ; INC @Ri
          (let ((ea (mcs48-reg-read cpu (logand op 1))))
            (mcs48-ram-write cpu ea (logand (+ (mcs48-ram-read cpu ea) 1) #xFF))))
         (#x13 ; ADDC A,#imm
          (mcs48-add cpu (mcs48-fetch8 cpu)
                     (if (/= (logand (mcs48-psw cpu) +psw-cy+) 0) 1 0))
          (setq cyc 2))
         (#x15 (setf (mcs48-irq-en cpu) 0)) ; DIS I
         (#x16 ; JTF addr8 (clears TF)
          (let ((f (mcs48-tf cpu)))
            (declare (type u8 f))
            (setf (mcs48-tf cpu) 0)
            (mcs48-jcc cpu f)
            (setq cyc 2)))
         (#x17 (setf (mcs48-a cpu) (logand (+ (mcs48-a cpu) 1) #xFF))) ; INC A
         ((#x20 #x21) ; XCH A,@Ri
          (let* ((ea (mcs48-reg-read cpu (logand op 1)))
                 (v (mcs48-ram-read cpu ea)))
            (declare (type u8 ea v))
            (mcs48-ram-write cpu ea (mcs48-a cpu))
            (setf (mcs48-a cpu) v)))
         (#x23 ; MOV A,#imm
          (setf (mcs48-a cpu) (mcs48-fetch8 cpu))
          (setq cyc 2))
         (#x25 (setf (mcs48-tirq-en cpu) 1)) ; EN TCNTI
         (#x26 (mcs48-jcc cpu (if (= (mcs48-t0 cpu) 0) 1 0)) (setq cyc 2)) ; JNT0
         (#x27 (setf (mcs48-a cpu) 0)) ; CLR A
         ((#x30 #x31) ; XCHD A,@Ri (exchange low nibbles)
          (let* ((ea (mcs48-reg-read cpu (logand op 1)))
                 (v (mcs48-ram-read cpu ea))
                 (a (mcs48-a cpu)))
            (declare (type u8 ea v a))
            (mcs48-ram-write cpu ea (logior (logand v #xF0) (logand a #x0F)))
            (setf (mcs48-a cpu) (logior (logand a #xF0) (logand v #x0F)))))
         (#x35 (setf (mcs48-tirq-en cpu) 0 (mcs48-tirq-pend cpu) 0)) ; DIS TCNTI
         (#x36 (mcs48-jcc cpu (if (/= (mcs48-t0 cpu) 0) 1 0)) (setq cyc 2)) ; JT0
         (#x37 (setf (mcs48-a cpu) (logxor (mcs48-a cpu) #xFF))) ; CPL A
         (#x39 ; OUTL P1,A
          (setf (mcs48-p1 cpu) (mcs48-a cpu))
          (mcs48-io-write8 1 (mcs48-a cpu))
          (setq cyc 2))
         (#x3A ; OUTL P2,A
          (setf (mcs48-p2 cpu) (mcs48-a cpu))
          (mcs48-io-write8 2 (mcs48-a cpu))
          (setq cyc 2))
         ((#x40 #x41) ; ORL A,@Ri
          (setf (mcs48-a cpu) (logior (mcs48-a cpu) (mcs48-ram-read cpu (mcs48-reg-read cpu (logand op 1))))))
         (#x42 (setf (mcs48-a cpu) (mcs48-timer cpu))) ; MOV A,T
         (#x43 (setf (mcs48-a cpu) (logior (mcs48-a cpu) (mcs48-fetch8 cpu))) (setq cyc 2)) ; ORL A,#imm
         (#x45 (setf (mcs48-tmode cpu) 2)) ; STRT CNT
         (#x46 (mcs48-jcc cpu (if (= (mcs48-t1 cpu) 0) 1 0)) (setq cyc 2)) ; JNT1
         (#x47 ; SWAP A
          (let ((a (mcs48-a cpu)))
            (setf (mcs48-a cpu) (logior (logand (ash a 4) #xF0) (ash a -4)))))
         ((#x50 #x51) ; ANL A,@Ri
          (setf (mcs48-a cpu) (logand (mcs48-a cpu) (mcs48-ram-read cpu (mcs48-reg-read cpu (logand op 1))))))
         (#x53 (setf (mcs48-a cpu) (logand (mcs48-a cpu) (mcs48-fetch8 cpu))) (setq cyc 2)) ; ANL A,#imm
         (#x55 (setf (mcs48-tmode cpu) 1)) ; STRT T
         (#x56 (mcs48-jcc cpu (if (/= (mcs48-t1 cpu) 0) 1 0)) (setq cyc 2)) ; JT1
         (#x57 (mcs48-daa cpu)) ; DA A
         ((#x60 #x61) ; ADD A,@Ri
          (mcs48-add cpu (mcs48-ram-read cpu (mcs48-reg-read cpu (logand op 1))) 0))
         (#x62 (setf (mcs48-timer cpu) (mcs48-a cpu))) ; MOV T,A
         (#x65 (setf (mcs48-tmode cpu) 0)) ; STOP TCNT
         (#x67 ; RRC A
          (let* ((a (mcs48-a cpu))
                 (cy (if (/= (logand (mcs48-psw cpu) +psw-cy+) 0) #x80 0))
                 (nc (if (/= (logand a 1) 0) +psw-cy+ 0)))
            (declare (type u8 a cy nc))
            (setf (mcs48-a cpu) (logior (ash a -1) cy)
                  (mcs48-psw cpu) (logior (logand (mcs48-psw cpu) #x7F) nc +psw-fixed+))))
         ((#x70 #x71) ; ADDC A,@Ri
          (mcs48-add cpu (mcs48-ram-read cpu (mcs48-reg-read cpu (logand op 1)))
                     (if (/= (logand (mcs48-psw cpu) +psw-cy+) 0) 1 0)))
         (#x75 nil) ; ENT0 CLK (clock output enable, no architectural state effect)
         (#x76 (mcs48-jcc cpu (mcs48-f1 cpu)) (setq cyc 2)) ; JF1
         (#x77 ; RR A
          (let ((a (mcs48-a cpu)))
            (setf (mcs48-a cpu) (logior (ash a -1) (if (/= (logand a 1) 0) #x80 0)))))
         ((#x80 #x81) ; MOVX A,@Ri
          (setf (mcs48-a cpu) (mcs48-xram-read8 (mcs48-reg-read cpu (logand op 1))))
          (setq cyc 2))
         (#x83 (mcs48-pop-pc cpu 0) (setq cyc 2)) ; RET
         (#x85 (setf (mcs48-psw cpu) (logand (mcs48-psw cpu) (logxor #xFF +psw-f0+)))) ; CLR F0
         (#x86 (mcs48-jcc cpu (if (/= (mcs48-irq cpu) 0) 1 0)) (setq cyc 2)) ; JNI
         (#x88 ; ORL BUS,#imm
          (let ((nv (logior (mcs48-bus cpu) (mcs48-fetch8 cpu))))
            (setf (mcs48-bus cpu) nv)
            (mcs48-io-write8 0 nv)
            (setq cyc 2)))
         (#x89 ; ORL P1,#imm
          (let ((nv (logior (mcs48-p1 cpu) (mcs48-fetch8 cpu))))
            (setf (mcs48-p1 cpu) nv)
            (mcs48-io-write8 1 nv)
            (setq cyc 2)))
         (#x8A ; ORL P2,#imm
          (let ((nv (logior (mcs48-p2 cpu) (mcs48-fetch8 cpu))))
            (setf (mcs48-p2 cpu) nv)
            (mcs48-io-write8 2 nv)
            (setq cyc 2)))
         ((#x90 #x91) ; MOVX @Ri,A
          (mcs48-xram-write8 (mcs48-reg-read cpu (logand op 1)) (mcs48-a cpu))
          (setq cyc 2))
         (#x93 (mcs48-pop-pc cpu 1) (setq cyc 2)) ; RETR
         (#x95 (setf (mcs48-psw cpu) (logxor (mcs48-psw cpu) +psw-f0+))) ; CPL F0
         (#x96 (mcs48-jcc cpu (if (/= (mcs48-a cpu) 0) 1 0)) (setq cyc 2)) ; JNZ
         (#x97 (setf (mcs48-psw cpu) (logand (mcs48-psw cpu) #x7F))) ; CLR C
         (#x98 ; ANL BUS,#imm
          (let ((nv (logand (mcs48-bus cpu) (mcs48-fetch8 cpu))))
            (setf (mcs48-bus cpu) nv)
            (mcs48-io-write8 0 nv)
            (setq cyc 2)))
         (#x99 ; ANL P1,#imm
          (let ((nv (logand (mcs48-p1 cpu) (mcs48-fetch8 cpu))))
            (setf (mcs48-p1 cpu) nv)
            (mcs48-io-write8 1 nv)
            (setq cyc 2)))
         (#x9A ; ANL P2,#imm
          (let ((nv (logand (mcs48-p2 cpu) (mcs48-fetch8 cpu))))
            (setf (mcs48-p2 cpu) nv)
            (mcs48-io-write8 2 nv)
            (setq cyc 2)))
         ((#xA0 #xA1) ; MOV @Ri,A
          (mcs48-ram-write cpu (mcs48-reg-read cpu (logand op 1)) (mcs48-a cpu)))
         (#xA3 ; MOVP A,@A
          (setf (mcs48-a cpu) (mcs48-rom-read8 (logior (logand (mcs48-pc cpu) #xF00) (mcs48-a cpu))))
          (setq cyc 2))
         (#xA5 (setf (mcs48-f1 cpu) 0)) ; CLR F1
         (#xA7 (setf (mcs48-psw cpu) (logxor (mcs48-psw cpu) +psw-cy+))) ; CPL C
         ((#xB0 #xB1) ; MOV @Ri,#imm
          (mcs48-ram-write cpu (mcs48-reg-read cpu (logand op 1)) (mcs48-fetch8 cpu))
          (setq cyc 2))
         (#xB3 ; JMPP @A
          (let* ((base (logand (mcs48-pc cpu) #xF00))
                 (lo (mcs48-rom-read8 (logior base (mcs48-a cpu)))))
            (declare (type u16 base) (type u8 lo))
            (setf (mcs48-pc cpu) (logior base lo))
            (setq cyc 2)))
         (#xB5 (setf (mcs48-f1 cpu) (logxor (mcs48-f1 cpu) 1))) ; CPL F1
         (#xB6 (mcs48-jcc cpu (if (/= (logand (mcs48-psw cpu) +psw-f0+) 0) 1 0)) (setq cyc 2)) ; JF0
         (#xC5 (setf (mcs48-psw cpu) (logand (mcs48-psw cpu) (logxor #xFF +psw-bs+)))) ; SEL RB0
         (#xC6 (mcs48-jcc cpu (if (= (mcs48-a cpu) 0) 1 0)) (setq cyc 2)) ; JZ
         (#xC7 (setf (mcs48-a cpu) (logior (mcs48-psw cpu) +psw-fixed+))) ; MOV A,PSW
         ((#xD0 #xD1) ; XRL A,@Ri
          (setf (mcs48-a cpu) (logxor (mcs48-a cpu) (mcs48-ram-read cpu (mcs48-reg-read cpu (logand op 1))))))
         (#xD3 (setf (mcs48-a cpu) (logxor (mcs48-a cpu) (mcs48-fetch8 cpu))) (setq cyc 2)) ; XRL A,#imm
         (#xD5 (setf (mcs48-psw cpu) (logior (mcs48-psw cpu) +psw-bs+))) ; SEL RB1
         (#xD7 (setf (mcs48-psw cpu) (logior (mcs48-a cpu) +psw-fixed+))) ; MOV PSW,A
         (#xE3 ; MOVP3 A,@A
          (setf (mcs48-a cpu) (mcs48-rom-read8 (logior #x300 (mcs48-a cpu))))
          (setq cyc 2))
         (#xE5 (setf (mcs48-dbf cpu) 0)) ; SEL MB0
         (#xE6 (mcs48-jcc cpu (if (= (logand (mcs48-psw cpu) +psw-cy+) 0) 1 0)) (setq cyc 2)) ; JNC
         (#xE7 ; RL A
          (let ((a (mcs48-a cpu)))
            (setf (mcs48-a cpu) (logior (logand (ash a 1) #xFE) (if (/= (logand a #x80) 0) 1 0)))))
         ((#xF0 #xF1) ; MOV A,@Ri
          (setf (mcs48-a cpu) (mcs48-ram-read cpu (mcs48-reg-read cpu (logand op 1)))))
         (#xF5 (setf (mcs48-dbf cpu) 1)) ; SEL MB1
         (#xF6 (mcs48-jcc cpu (if (/= (logand (mcs48-psw cpu) +psw-cy+) 0) 1 0)) (setq cyc 2)) ; JC
         (#xF7 ; RLC A
          (let* ((a (mcs48-a cpu))
                 (cy (if (/= (logand (mcs48-psw cpu) +psw-cy+) 0) 1 0))
                 (nc (if (/= (logand a #x80) 0) +psw-cy+ 0)))
            (declare (type u8 a cy nc))
            (setf (mcs48-a cpu) (logior (logand (ash a 1) #xFE) cy)
                  (mcs48-psw cpu) (logior (logand (mcs48-psw cpu) #x7F) nc +psw-fixed+))))
         (t
          (setf (mcs48-exc cpu) +exc-refused+
                (mcs48-refused cpu) op)))))
    (mcs48-tick-timer cpu cyc)
    (setf (mcs48-npc cpu) (mcs48-pc cpu)))
  nil)

(defun mcs48-run (cpu n)
  "execute up to N MCS-48 instructions, stopping on refusal"
  (declare (type mcs48 cpu) (type u32 n))
  (dotimes (i n)
    (when (/= (mcs48-exc cpu) 0) (return))
    (mcs48-step cpu))
  nil)
