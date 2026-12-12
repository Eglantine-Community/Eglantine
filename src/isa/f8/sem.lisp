;;;; sem.lisp - the F8 instructions: their semantics, from the 3850 data sheet's table 3 and the Guide to Programming.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The status bits ([F3850DS] "Status Registers" and table 1):
;;;;
;;;;   OVERFLOW = CARRY7 xor CARRY6     (core's add-overflow)
;;;;   ZERO     = the result is 0
;;;;   CARRY    = CARRY7                (core's carry-out)
;;;;   SIGN     = not ALU7: "the S bit is set to the complement of the
;;;;              accumulator bit 7"
;;;;
;;;; A logic operation, a shift, COM, INS and IN clear OVF and CARRY and set
;;;; ZERO and SIGN from the result (table 3: "0 1/0 0 1/0"). A subtract is the
;;;; add of the complement plus 1: CI and CM "Perform H'aa' + (not A) + 1. Do
;;;; not save result, but modify status flags". DS adds H'FF'.
;;;;
;;;; The scratchpad operand r ([F8GP77] table 6-2): 0 to 11 name the byte
;;;; itself; 12 (S) the byte at the ISAR; 13 (I) the same, and then the low
;;;; octal digit of the ISAR counts up; 14 (D) the same, and then it counts
;;;; down. "Only the low-order octal digit (LO) is incremented or decremented;
;;;; thus ISAR is incremented from O'27' to O'20', not to O'30'" ([F3850DS]
;;;; "Scratchpad and ISAR"). r = 15 raises :illegal (ops.lisp).
;;;;
;;;; The decimal add AMD and ASD ([F8GP77] 6.4): the program first adds H'66'
;;;; to one operand (AI H'66'), then AMD or ASD adds the other in binary, keeps
;;;; the carry C out of bit 7 and the intermediate carry IC out of bit 3, and
;;;; adds a factor to each digit with no carry from the low digit to the high
;;;; one: H'A' to the high digit when C = 0, H'A' to the low digit when IC = 0.
;;;; CARRY is C and ZERO is the result's. [F8GP77] says that OVF and SIGN are
;;;; "not significant" after them; table 3 marks them "1/0". *Our choice*:
;;;; OVF is the overflow of the binary add, SIGN the complement of the
;;;; result's bit 7 (the README, "Choices").
;;;;
;;;; A branch adds its displacement to the address of the displacement byte:
;;;; "PC0 = (PC0) + H'ii' + 1", PC0 the address of the opcode ([F3850DS]
;;;; table 3, BT; [F8GP77] 6.7, figure 6-2). BT t branches when any bit of
;;;; t AND W is 1 (t tests SIGN, CARRY and ZERO); BF t when every bit of t
;;;; AND W is 0 (t tests SIGN, CARRY, ZERO and OVF); BR7 when the low octal
;;;; digit of the ISAR is not 7.

(in-package :isa.f8)

;;; ---- helpers -----------------------------------------------------------------------------

(defmacro hold-interrupt () `(setf (f8-hold cpu) 1))

;; W's OVF ZERO CARRY SIGN from the 8-bit result RES, the overflow O and the carry C; ICB kept
(defmacro set-status (res o c)
  `(set-reg-fields w o ,o z (b2i (= ,res 0)) c ,c s (logxor 1 (bit-at ,res 7))))

;; X + Y + CIN in 8 bits, its status written
(defmacro add8 (x y &optional (cin 0))
  (let ((a (gensym "X")) (b (gensym "Y")) (r (gensym "R")))
    `(let* ((,a ,x) (,b ,y) (,r (wrap 8 (+ ,a ,b ,cin))))
       (set-status ,r (add-overflow 8 ,a ,b ,cin) (carry-out 8 ,a ,b ,cin))
       ,r)))

;; a logic result: OVF and CARRY 0
(defmacro logic8 (v)
  (let ((r (gensym "R")))
    `(let ((,r ,v)) (set-status ,r 0 0) ,r)))

;; the decimal add of [F8GP77] 6.4, its status written
(defmacro dec-add8 (x y)
  (let ((a (gensym "X")) (b (gensym "Y")) (s (gensym "S")) (c (gensym "C")) (ic (gensym "IC")) (r (gensym "R")))
    `(let* ((,a ,x) (,b ,y)
            (,s (wrap 8 (+ ,a ,b)))
            (,c (carry-out 8 ,a ,b))
            (,ic (carry-out 4 ,a ,b))
            (,r (logior (ash (wrap 4 (+ (bit-field ,s 4 4) (if (= ,c 0) 10 0))) 4)
                        (wrap 4 (+ (bit-field ,s 0 4) (if (= ,ic 0) 10 0))))))
       (set-status ,r (add-overflow 8 ,a ,b) ,c)
       ,r)))

;; the scratchpad byte that operand R names (R below 15)
(defmacro sreg-index (r) `(if (< ,r 12) ,r (reg isar)))
(defmacro sreg (r) `(reg pad (sreg-index ,r)))
(defmacro set-sreg (r v) `(set-reg pad (sreg-index ,r) ,v))

;; after the access: I counts the low octal digit of the ISAR up, D down
(defmacro isar-step (r)
  `(cond ((= ,r 13) (set-reg isar (logior (logand (reg isar) #o70) (wrap 3 (+ (reg isar) 1)))))
         ((= ,r 14) (set-reg isar (logior (logand (reg isar) #o70) (wrap 3 (- (reg isar) 1)))))))

;; BODY with the operand R of the instruction; r = 15 is no operand
(defmacro with-sreg ((r) &body body)
  `(if (= ,r 15)
       (raise :illegal :address (insn-pc))
       (progn ,@body (isar-step ,r))))

;; the 16-bit pair of scratchpad bytes HI and HI + 1 (K, Q, H)
(defmacro pair (hi) `(logior (ash (reg pad ,hi) 8) (reg pad ,(1+ hi))))
(defmacro set-pair (hi v)
  (let ((x (gensym "V")))
    `(let ((,x ,v))
       (set-reg pad ,hi (bit-field ,x 8 8))
       (set-reg pad ,(1+ hi) (bit-field ,x 0 8)))))

;; the byte at DC0, and DC0 counted up after it ("DC0 <- (DC0) + 1")
(defmacro mem-dc () `(mem 8 (reg dc0)))
(defmacro dc-next () `(set-reg dc0 (wrap 16 (+ (reg dc0) 1))))

;; the target of a branch
(defmacro rel-target (disp) `(pc-rel (+ 1 (sext 8 ,disp))))

;;; ---- 00 to 11: A, K, Q, H, the ISAR, PC0, PC1, DC0 ---------------------------------------

(deff8 lr-a-ku (:asm "lr a,ku") (:doc "A <- r12") (set-reg a (reg pad 12)))
(deff8 lr-a-kl (:asm "lr a,kl") (:doc "A <- r13") (set-reg a (reg pad 13)))
(deff8 lr-a-qu (:asm "lr a,qu") (:doc "A <- r14") (set-reg a (reg pad 14)))
(deff8 lr-a-ql (:asm "lr a,ql") (:doc "A <- r15") (set-reg a (reg pad 15)))
(deff8 lr-ku-a (:asm "lr ku,a") (:doc "r12 <- A") (set-reg pad 12 (reg a)))
(deff8 lr-kl-a (:asm "lr kl,a") (:doc "r13 <- A") (set-reg pad 13 (reg a)))
(deff8 lr-qu-a (:asm "lr qu,a") (:doc "r14 <- A") (set-reg pad 14 (reg a)))
(deff8 lr-ql-a (:asm "lr ql,a") (:doc "r15 <- A") (set-reg pad 15 (reg a)))
(deff8 lr-k-p (:asm "lr k,p") (:doc "K <- PC1") (set-pair 12 (reg pc1)))
(deff8 lr-p-k (:asm "lr p,k") (:doc "PC1 <- K") (set-reg pc1 (pair 12)))
(deff8 lr-a-is (:asm "lr a,is") (:doc "A <- ISAR") (set-reg a (reg isar)))
(deff8 lr-is-a (:asm "lr is,a") (:doc "ISAR <- A") (set-reg isar (wrap 6 (reg a))))
(deff8 pk (:asm "pk") (:doc "PC1 <- PC0 (the next instruction); PC0 <- K")
  (set-reg pc1 (f8-npc cpu))
  (branch-to (pair 12)))
(deff8 lr-p0-q (:asm "lr p0,q") (:doc "PC0 <- Q") (branch-to (pair 14)))
(deff8 lr-q-dc (:asm "lr q,dc") (:doc "Q <- DC0") (set-pair 14 (reg dc0)))
(deff8 lr-dc-q (:asm "lr dc,q") (:doc "DC0 <- Q") (set-reg dc0 (pair 14)))
(deff8 lr-dc-h (:asm "lr dc,h") (:doc "DC0 <- H") (set-reg dc0 (pair 10)))
(deff8 lr-h-dc (:asm "lr h,dc") (:doc "H <- DC0") (set-pair 10 (reg dc0)))

;;; ---- 12 to 1F ------------------------------------------------------------------------------

(deff8 sr1 (:asm "sr 1") (:doc "shift A right one bit, zero fill") (set-reg a (logic8 (ash (reg a) -1))))
(deff8 sl1 (:asm "sl 1") (:doc "shift A left one bit, zero fill") (set-reg a (logic8 (wrap 8 (ash (reg a) 1)))))
(deff8 sr4 (:asm "sr 4") (:doc "shift A right four bits, zero fill") (set-reg a (logic8 (ash (reg a) -4))))
(deff8 sl4 (:asm "sl 4") (:doc "shift A left four bits, zero fill") (set-reg a (logic8 (wrap 8 (ash (reg a) 4)))))
(deff8 lm (:asm "lm") (:doc "A <- (DC0); DC0 + 1") (set-reg a (mem-dc)) (dc-next))
(deff8 st (:asm "st") (:doc "(DC0) <- A; DC0 + 1") (set-mem 8 (reg dc0) (reg a)) (dc-next))
(deff8 com (:asm "com") (:doc "A <- A xor H'FF'") (set-reg a (logic8 (logxor (reg a) #xFF))))
(deff8 lnk (:asm "lnk") (:doc "A <- A + CARRY") (set-reg a (add8 (reg a) (reg-field w c))))
(deff8 di (:asm "di") (:doc "ICB <- 0") (set-reg-field w icb 0))
(deff8 ei (:asm "ei") (:doc "ICB <- 1") (set-reg-field w icb 1))
(deff8 pop-pc (:asm "pop") (:doc "PC0 <- PC1") (branch-to (reg pc1)))
(deff8 lr-w-j (:asm "lr w,j") (:doc "W <- r9") (set-reg w (wrap 5 (reg pad 9))))
(deff8 lr-j-w (:asm "lr j,w") (:doc "r9 <- W") (set-reg pad 9 (reg w)))
(deff8 inc (:asm "inc") (:doc "A <- A + 1") (set-reg a (add8 (reg a) 1)))

;;; ---- 20 to 2C ------------------------------------------------------------------------------

(deff8 li (:asm "li" ii) (:doc "A <- ii") (set-reg a ii))
(deff8 ni (:asm "ni" ii) (:doc "A <- A and ii") (set-reg a (logic8 (logand (reg a) ii))))
(deff8 oi (:asm "oi" ii) (:doc "A <- A or ii") (set-reg a (logic8 (logior (reg a) ii))))
(deff8 xi (:asm "xi" ii) (:doc "A <- A xor ii") (set-reg a (logic8 (logxor (reg a) ii))))
(deff8 ai (:asm "ai" ii) (:doc "A <- A + ii") (set-reg a (add8 (reg a) ii)))
(deff8 ci (:asm "ci" ii) (:doc "status of ii + (not A) + 1") (add8 ii (logxor (reg a) #xFF) 1))
(deff8 in (:asm "in" pp) (:doc "A <- port pp") (set-reg a (logic8 (f8-port-in cpu pp))))
(deff8 out (:asm "out" pp) (:doc "port pp <- A") (f8-port-out cpu pp (reg a)))
(deff8 pi-aaaa (:asm "pi" aaaa) (:doc "A <- the high byte; PC1 <- PC0 (the next instruction); PC0 <- aaaa")
  (set-reg a (bit-field aaaa 8 8))
  (set-reg pc1 (f8-npc cpu))
  (branch-to aaaa))
(deff8 jmp (:asm "jmp" aaaa) (:doc "A <- the high byte; PC0 <- aaaa")
  (set-reg a (bit-field aaaa 8 8))
  (branch-to aaaa))
(deff8 dci (:asm "dci" aaaa) (:doc "DC0 <- aaaa") (set-reg dc0 aaaa))
(deff8 nop (:asm "nop") (:doc "no operation") nil)
(deff8 xdc (:asm "xdc") (:doc "DC0 <-> DC1 (no effect on a model without DC1)")
  (feature-case
    (:dc1 (let ((d (reg dc0))) (set-reg dc0 (reg dc1)) (set-reg dc1 d)))
    (t nil)))

;;; ---- 3r to 7a ------------------------------------------------------------------------------

(deff8 ds (:asm "ds" r) (:doc "r <- r + H'FF'")
  (with-sreg (r) (set-sreg r (add8 (sreg r) #xFF))))
(deff8 lr-a-r (:asm "lr a," r) (:doc "A <- r") (with-sreg (r) (set-reg a (sreg r))))
(deff8 lr-r-a (:asm "lr ,a" r) (:doc "r <- A") (with-sreg (r) (set-sreg r (reg a))))
(deff8 lisu (:asm "lisu" e) (:doc "ISARU <- e") (set-reg isar (logior (ash e 3) (logand (reg isar) 7))))
(deff8 lisl (:asm "lisl" e) (:doc "ISARL <- e") (set-reg isar (logior (logand (reg isar) #o70) e)))
(deff8 lis (:asm "lis" nib) (:doc "A <- a (4 bits); LIS 0 is CLR") (set-reg a nib))

;;; ---- 8t to 9t: branches, the memory group, ADC --------------------------------------------

(deff8 bt (:asm "bt" tm disp) (:doc "branch if any bit of t and W is 1")
  (when (/= (logand (reg w) tm) 0) (branch-to (rel-target disp))))
(deff8 am (:asm "am") (:doc "A <- A + (DC0), binary; DC0 + 1") (set-reg a (add8 (reg a) (mem-dc))) (dc-next))
(deff8 amd (:asm "amd") (:doc "A <- A + (DC0), decimal; DC0 + 1") (set-reg a (dec-add8 (reg a) (mem-dc))) (dc-next))
(deff8 nm (:asm "nm") (:doc "A <- A and (DC0); DC0 + 1") (set-reg a (logic8 (logand (reg a) (mem-dc)))) (dc-next))
(deff8 om (:asm "om") (:doc "A <- A or (DC0); DC0 + 1") (set-reg a (logic8 (logior (reg a) (mem-dc)))) (dc-next))
(deff8 xm (:asm "xm") (:doc "A <- A xor (DC0); DC0 + 1") (set-reg a (logic8 (logxor (reg a) (mem-dc)))) (dc-next))
(deff8 cm (:asm "cm") (:doc "status of (DC0) + (not A) + 1; DC0 + 1") (add8 (mem-dc) (logxor (reg a) #xFF) 1) (dc-next))
(deff8 adc (:asm "adc") (:doc "DC0 <- DC0 + A, A signed")
  (set-reg dc0 (wrap 16 (+ (reg dc0) (sext 8 (reg a))))))
(deff8 br7 (:asm "br7" disp) (:doc "branch if ISARL is not 7")
  (when (/= (logand (reg isar) 7) 7) (branch-to (rel-target disp))))
(deff8 bf (:asm "bf" tm disp) (:doc "branch if every bit of t and W is 0")
  (when (= (logand (reg w) tm) 0) (branch-to (rel-target disp))))

;;; ---- Aa, Ba: short I/O ----------------------------------------------------------------------

(deff8 ins (:asm "ins" p) (:doc "A <- port p (0, 1, 4 to 15)")
  (if (or (= p 2) (= p 3))
      (raise :illegal :address (insn-pc))
      (set-reg a (logic8 (f8-port-in cpu p)))))
(deff8 outs (:asm "outs" p) (:doc "port p <- A (0, 1, 4 to 15)")
  (if (or (= p 2) (= p 3))
      (raise :illegal :address (insn-pc))
      (progn (f8-port-out cpu p (reg a))
             (when (>= p 4) (hold-interrupt)))))

;;; ---- Cr to Fr: the scratchpad ALU -----------------------------------------------------------

(deff8 as (:asm "as" r) (:doc "A <- A + r, binary") (with-sreg (r) (set-reg a (add8 (reg a) (sreg r)))))
(deff8 asd (:asm "asd" r) (:doc "A <- A + r, decimal") (with-sreg (r) (set-reg a (dec-add8 (reg a) (sreg r)))))
(deff8 xs (:asm "xs" r) (:doc "A <- A xor r") (with-sreg (r) (set-reg a (logic8 (logxor (reg a) (sreg r))))))
(deff8 ns (:asm "ns" r) (:doc "A <- A and r") (with-sreg (r) (set-reg a (logic8 (logand (reg a) (sreg r))))))
