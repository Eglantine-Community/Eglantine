;; HP Saturn (src/isa/saturn): the generated codes against HP's own listing, and each kind of instruction on
;; values from [SASM]. Where a value comes from:
;;
;;   [SASM] 1      the listing of example.a (HP's assembler, Ver. 3.0.1): its bytes 25 A92 BF6 0D 5AF 20 03,
;;                 and its run ("shifts the C register right 6 digits without altering the sticky bit")
;;   [SASM] 2.7    "LCHEX 9 / C=C+1 P sets the carry if, and only if, the arithmetic mode is decimal"
;;   [SASM] 2.8    "LCHEX 9876 produces the opcode 336789", C=DAT1 4 of 6 7 8 9 at #1000 gives C 9876
;;   [SASM] 2.3    the field table; 6.8 "#FFFFF is greater than #7FFFF"; 6.5 and 6.6 the jump ranges
;;   [SASM] 6.11.10 r=-r: "clear Carry if r(fs) was zero, else set Carry"; r=-r-1 "unconditionally clear Carry"
;;   [SASM] 7.3    "Test bit 2 in A[S]" (A=A+A S twice, and ASRB.F S with SB), "Copy Sign field of C into
;;                 nib 4 of C" (P=C 15, C=P 4), "Write ASCII A to address #82000" (#82000 1, #82001 4)
;;   [SASM] 6      the levels: PC=(A) is level 1, LA and PC=(C) level 2
;;   [MAME-SAT]    the return stack past 8 levels (model-choice, state.lisp)
(in-package :isa.saturn)

(defvar *fails* 0)

(defun want (what got expected)
  (let ((*print-pretty* nil))
    (format t "~56A ~S~:[  WRONG, want ~S~;~]~%" what got (equal got expected) expected))
  (unless (equal got expected) (incf *fails*)))

(defun call (m suffix &rest args) (apply (saturn-sym m suffix) args))

(defun hexnibs (s)
  "the nibbles of hex string S, first first"
  (map 'list (lambda (c) (digit-char-p c 16)) s))

(defun asm (&rest insns)
  "INSNS, each (name field value ...) or a list of nibbles (:nibs ...), as one list of nibbles"
  (loop for i in insns
        append (if (eq (first i) :nibs) (rest i) (apply #'saturn-encode i))))

(defun poke (cpu a nibs)
  (loop for n in nibs for i from 0 do (saturn-set-nib cpu (+ a i) n)))

(defun fresh () (make-saturn))

(defun run-at (m cpu nibs &key (at #x100) (steps 1))
  "NIBS at AT, pc there, STEPS steps on model M -> the steps that ran"
  (poke cpu at nibs)
  (setf (saturn-pc cpu) at (saturn-exc cpu) +exc-none+)
  (call m 'run cpu steps))

(defun wr (cpu i) (aref (saturn-w cpu) i))
(defun set-wr (cpu i v) (setf (aref (saturn-w cpu) i) v))

;;; ---- the codes ------------------------------------------------------------------------------

(format t "~D encodings~%" (length (saturn-encs)))
;; [SASM] 1, example.l: the listing's bytes
(want "P= 5" (saturn-encode 'p=/n :n 5) (hexnibs "25"))
(want "C=0 WP" (saturn-encode 'c=0/f :fs 1) (hexnibs "A92"))
(want "CSR W" (saturn-encode 'csr/f :fs 7) (hexnibs "BF6"))
(want "P=P-1" (saturn-encode 'p=p-1) (hexnibs "0D"))
(want "GONC ENTRY2 (yy = -6)" (saturn-encode 'gonc :y #xFA) (hexnibs "5AF"))
(want "P= 0" (saturn-encode 'p=/n :n 0) (hexnibs "20"))
(want "RTNCC" (saturn-encode 'rtncc) (hexnibs "03"))
;; [SASM] 2.8: LCHEX 9876 is 336789 (the count 3, then the digits lowest first)
(want "LCHEX 9876 code" (append (saturn-encode 'lc :c 3) (hexnibs "6789")) (hexnibs "336789"))

;;; ---- the listing's program, run --------------------------------------------------------------

(dolist (m (saturn-models))
  (let ((cpu (fresh)))
    (set-wr cpu +rc+ #x123456789ABCDEF7)
    (setf (saturn-hst cpu) 0 (saturn-carry cpu) 1)
    (saturn-push cpu #x777)
    (run-at m cpu (hexnibs "25A92BF60D5AF2003") :at 0 :steps 22) ; 2, 6 times 3, 2
    (want (format nil "~(~A~): example.a C" m) (wr cpu +rc+) #x000000123456789A)
    (want (format nil "~(~A~): example.a P, Carry, SB, pc" m)
          (list (saturn-pr cpu) (saturn-carry cpu) (logand (saturn-hst cpu) 2) (saturn-pc cpu))
          (list 0 0 0 #x777))))

;;; ---- loads, memory, modes --------------------------------------------------------------------

(dolist (m (saturn-models))
  (let ((cpu (fresh)))
    (run-at m cpu (hexnibs "336789"))
    (want (format nil "~(~A~): LCHEX 9876 (P=0): C" m) (wr cpu +rc+) #x9876)
    ;; [SASM] 2.8: C=DAT1 4 of 6 7 8 9 at #1000
    (setf (aref (saturn-d cpu) 1) #x1000)
    (poke cpu #x1000 '(6 7 8 9))
    (set-wr cpu +rc+ 0)
    (run-at m cpu (saturn-encode 'c=dat1/n :m 3))
    (want (format nil "~(~A~): C=DAT1 4" m) (wr cpu +rc+) #x9876)
    ;; [SASM] 2.7: LCHEX 9, C=C+1 P
    (dolist (mode '(0 1))
      (setf (saturn-dec cpu) mode (saturn-pr cpu) 0 (saturn-carry cpu) 0)
      (run-at m cpu (asm '(lc :c 0) '(:nibs 9) '(c=c+1/f :fs 0)) :steps 2)
      (want (format nil "~(~A~): LCHEX 9, C=C+1 P, ~:[hex~;dec~]: Carry, C" m (= mode 1))
            (list (saturn-carry cpu) (logand (wr cpu +rc+) 15)) (if (= mode 1) '(1 0) '(0 10))))
    ;; [SASM] 7.3.4: "Write ASCII A to address #82000"
    (setf (saturn-dec cpu) 0)
    (run-at m cpu (asm '(p=/n :n 0) '(lc :c 1) '(:nibs 1 4) '(|D0=(5)| :n #x82000) '(dat0=c/b)) :steps 4)
    (want (format nil "~(~A~): ASCII A at #82000" m)
          (list (saturn-nib cpu #x82000) (saturn-nib cpu #x82001)) '(1 4))))

;;; ---- fields ------------------------------------------------------------------------------

;; [SASM] 2.3: A=0 fs on an all-ones A clears exactly the field's nibbles
(let ((cpu (fresh)))
  (dolist (f '((0 "P (P=3)" #xFFFFFFFFFFFF0FFF) (1 "WP (P=3)" #xFFFFFFFFFFFF0000) (2 "XS" #xFFFFFFFFFFFFF0FF)
               (3 "X" #xFFFFFFFFFFFFF000) (4 "S" #x0FFFFFFFFFFFFFFF) (5 "M" #xF000000000000FFF)
               (6 "B" #xFFFFFFFFFFFFFF00) (7 "W" 0)))
    (set-wr cpu +ra+ #xFFFFFFFFFFFFFFFF)
    (setf (saturn-pr cpu) 3)
    (run-at :lr2 cpu (saturn-encode 'a=0/f :fs (first f)))
    (want (format nil "A=0 ~A" (second f)) (wr cpu +ra+) (third f)))
  (set-wr cpu +ra+ #xFFFFFFFFFFFFFFFF)
  (run-at :lr2 cpu (saturn-encode 'a=0/a))
  (want "A=0 A" (wr cpu +ra+) #xFFFFFFFFFFF00000)
  ;; an "f" field of 8 to E is no field
  (run-at :lr2 cpu (saturn-encode 'a=a!b/f :fs 9))
  (want "A=A!B, f = 9: illegal" (saturn-exc cpu) +exc-illegal+))

;;; ---- arithmetic -------------------------------------------------------------------------------

(let ((cpu (fresh)))
  ;; decimal: 0999 + 0001 = 1000 in the A field, no carry; 99999 + 1 = 0 with carry
  (setf (saturn-dec cpu) 1)
  (set-wr cpu +ra+ #x999) (set-wr cpu +rb+ 1)
  (run-at :lr2 cpu (saturn-encode 'a=a+b/a))
  (want "dec A=A+B A: 999+1" (list (wr cpu +ra+) (saturn-carry cpu)) '(#x1000 0))
  (set-wr cpu +ra+ #x99999)
  (run-at :lr2 cpu (saturn-encode 'a=a+1/a))
  (want "dec A=A+1 A: 99999+1" (list (wr cpu +ra+) (saturn-carry cpu)) '(0 1))
  ;; [SASM] 6.11.10: r=-r, 10's complement, Carry from zero; r=-r-1, 9's complement, Carry cleared
  (set-wr cpu +ra+ 1)
  (run-at :lr2 cpu (saturn-encode 'a=-a/a))
  (want "dec A=-A A of 1" (list (wr cpu +ra+) (saturn-carry cpu)) '(#x99999 1))
  (set-wr cpu +ra+ 0)
  (run-at :lr2 cpu (saturn-encode 'a=-a/a))
  (want "dec A=-A A of 0" (list (wr cpu +ra+) (saturn-carry cpu)) '(0 0))
  (setf (saturn-carry cpu) 1)
  (set-wr cpu +ra+ #x12345)
  (run-at :lr2 cpu (saturn-encode 'a=-a-1/a))
  (want "dec A=-A-1 A of 12345" (list (wr cpu +ra+) (saturn-carry cpu)) '(#x87654 0))
  (setf (saturn-dec cpu) 0)
  (set-wr cpu +ra+ #x12345)
  (run-at :lr2 cpu (saturn-encode 'a=-a-1/a))
  (want "hex A=-A-1 A of 12345" (wr cpu +ra+) #xEDCBA)
  ;; hex: B=B-C borrows; A=B-A (r=s-r)
  (set-wr cpu +rb+ 3) (set-wr cpu +rc+ 5)
  (run-at :lr2 cpu (saturn-encode 'b=b-c/a))
  (want "hex B=B-C A: 3-5" (list (wr cpu +rb+) (saturn-carry cpu)) '(#xFFFFE 1))
  (set-wr cpu +ra+ 2) (set-wr cpu +rb+ 9)
  (run-at :lr2 cpu (saturn-encode 'a=b-a/a))
  (want "hex A=B-A A: 9-2" (list (wr cpu +ra+) (saturn-carry cpu)) '(7 0))
  ;; [SASM] 2.7: C+P+1 and r=r+CON are always hexadecimal
  (setf (saturn-dec cpu) 1 (saturn-pr cpu) 4)
  (set-wr cpu +rc+ 9)
  (run-at :lr2 cpu (saturn-encode 'c+p+1))
  (want "dec mode C+P+1 (P=4) of 9: hex" (wr cpu +rc+) #xE)
  (set-wr cpu +ra+ #xFFFF9)
  (run-at :lr2 cpu (saturn-encode 'a=a+con/f :fs 15 :m 7))
  (want "dec mode A=A+CON A,8 of FFFF9: hex, carry" (list (wr cpu +ra+) (saturn-carry cpu)) '(1 1))
  ;; the constant goes in at the field's lowest nibble (M starts at nibble 3)
  (set-wr cpu +ra+ #xFFF)
  (run-at :lr2 cpu (saturn-encode 'a=a+con/f :fs 5 :m 4))
  (want "A=A+CON M,5 of FFF" (list (wr cpu +ra+) (saturn-carry cpu)) '(#x5FFF 0))
  (set-wr cpu +ra+ 0)
  (run-at :lr2 cpu (saturn-encode 'a=a-con/f :fs 3 :m 0))
  (want "A=A-CON X,1 of 0" (list (wr cpu +ra+) (saturn-carry cpu)) '(#xFFF 1))
  (setf (saturn-dec cpu) 0)
  ;; [SASM] 7.3.2: A=A+A S twice, CS iff bit 2 of A[S]
  (dolist (s '(4 3))
    (set-wr cpu +ra+ (ash s 60))
    (run-at :lr2 cpu (asm '(a=a+a/f :fs 4) '(a=a+a/f :fs 4)) :steps 2)
    (want (format nil "A=A+A S twice, A[S]=~D: Carry" s) (saturn-carry cpu) (if (= s 4) 1 0)))
  ;; logic: A=A&B, B=B!C on a field
  (set-wr cpu +ra+ #xFF) (set-wr cpu +rb+ #x0F0F)
  (run-at :lr2 cpu (saturn-encode 'a=a&b/f :fs 6))
  (want "A=A&B B" (wr cpu +ra+) #x0F)
  (set-wr cpu +rb+ #x100) (set-wr cpu +rc+ #x2222)
  (run-at :lr2 cpu (saturn-encode 'b=b!c/f :fs 3))
  (want "B=B!C X" (wr cpu +rb+) #x322))

;;; ---- shifts and the sticky bit -----------------------------------------------------------------

(let ((cpu (fresh)))
  ;; [SASM] 7.3.2: ASRB.F S twice, SB=0, ASRB.F S: SB = bit 2 of A[S]
  (dolist (s '(4 3))
    (set-wr cpu +ra+ (ash s 60))
    (run-at :lr2 cpu (asm '(asrb.f/f :fs 4) '(asrb.f/f :fs 4) '(hs=0/n :n 2) '(asrb.f/f :fs 4)) :steps 4)
    (want (format nil "ASRB.F S x2, SB=0, ASRB.F S, A[S]=~D: SB" s) (ash (logand (saturn-hst cpu) 2) -1)
          (if (= s 4) 1 0)))
  (set-wr cpu +ra+ #x1234)
  (setf (saturn-hst cpu) 0)
  (run-at :lr2 cpu (saturn-encode 'asl/a))
  (want "ASL A of 1234" (list (wr cpu +ra+) (saturn-hst cpu)) '(#x12340 0))
  (run-at :lr2 cpu (saturn-encode 'asr/a))
  (want "ASR A of 12340: SB kept 0" (list (wr cpu +ra+) (saturn-hst cpu)) '(#x1234 0))
  (run-at :lr2 cpu (saturn-encode 'asr/a))
  (want "ASR A of 1234: SB" (list (wr cpu +ra+) (saturn-hst cpu)) '(#x123 2))
  (set-wr cpu +ra+ #x8000000000000001)
  (run-at :lr2 cpu (saturn-encode 'aslc))
  (want "ASLC" (wr cpu +ra+) #x0000000000000018)
  (run-at :lr2 cpu (saturn-encode 'asrc))
  (want "ASRC" (wr cpu +ra+) #x8000000000000001)
  ;; [SASM] 7.3.1: P=C 15, C=P 4 copies C's nibble 15 to nibble 4
  (set-wr cpu +rc+ #xA000000000000000)
  (run-at :lr2 cpu (asm '(p=c/n :n 15) '(c=p/n :n 4)) :steps 2)
  (want "P=C 15, C=P 4" (wr cpu +rc+) #xA0000000000A0000))

;;; ---- tests, jumps, calls -------------------------------------------------------------------------

(let ((cpu (fresh)))
  ;; [SASM] 6.8: "All register comparisons are unsigned (#FFFFF is greater than #7FFFF)"
  (set-wr cpu +ra+ #xFFFFF) (set-wr cpu +rb+ #x7FFFF)
  (run-at :lr2 cpu (saturn-encode '?a>b/a :y #x10))
  (want "?A>B A, GOYES +10: Carry, pc" (list (saturn-carry cpu) (saturn-pc cpu)) (list 1 (+ #x100 3 #x10)))
  (run-at :lr2 cpu (saturn-encode '?a<b/a :y #x10))
  (want "?A<B A, GOYES: Carry, pc (not taken)" (list (saturn-carry cpu) (saturn-pc cpu)) (list 0 #x105))
  ;; RTNYES: yy = 00
  (saturn-push cpu #x4444)
  (run-at :lr2 cpu (saturn-encode '?a#0/a :y 0))
  (want "?A#0 A, RTNYES" (saturn-pc cpu) #x4444)
  ;; [SASM] 6.5, 6.6: GOTO -2047..+2048, GOSUB -2044..+2051, GOC -127..+128 from the instruction
  (run-at :lr2 cpu (saturn-encode 'goto :y #x800) :at #x10000)
  (want "GOTO y=-2048" (saturn-pc cpu) (- #x10000 2047))
  (run-at :lr2 cpu (saturn-encode 'gosub :y #x7FF) :at #x10000)
  (want "GOSUB y=+2047: pc, return" (list (saturn-pc cpu) (saturn-pop cpu)) (list (+ #x10000 2051) #x10004))
  (setf (saturn-carry cpu) 1)
  (run-at :lr2 cpu (saturn-encode 'goc :y #x80) :at #x10000)
  (want "GOC y=-128" (saturn-pc cpu) (- #x10000 127))
  (run-at :lr2 cpu (saturn-encode 'golong :y #x7FFF) :at #x10000)
  (want "GOLONG y=+32767" (saturn-pc cpu) (+ #x10000 32769))
  (run-at :lr2 cpu (saturn-encode 'gosbvl :y #x12345) :at #x10000)
  (want "GOSBVL #12345" (list (saturn-pc cpu) (saturn-pop cpu)) (list #x12345 #x10007))
  ;; ?ST, ST=1, C=ST
  (setf (saturn-st cpu) 0)
  (run-at :lr2 cpu (asm '(st=1/n :n 6) '(?st=1/n :n 6 :y #x20)) :steps 2)
  (want "ST=1 6, ?ST=1 6 GOYES" (list (saturn-st cpu) (saturn-carry cpu) (saturn-pc cpu)) (list #x40 1 (+ #x103 3 #x20)))
  ;; data pointer carry
  (setf (aref (saturn-d cpu) 0) #xFFFFF)
  (run-at :lr2 cpu (saturn-encode 'd0=d0+/n :m 0))
  (want "D0=D0+ 1 of FFFFF" (list (aref (saturn-d cpu) 0) (saturn-carry cpu)) '(0 1))
  ;; the return stack: 9 pushes, 9 pops ([MAME-SAT])
  (let ((c2 (fresh)))
    (dotimes (i 9) (saturn-push c2 (+ i 1)))
    (want "9 pushes, 9 pops" (loop repeat 9 collect (saturn-pop c2)) '(9 8 7 6 5 4 3 2 0))))

;;; ---- the levels ----------------------------------------------------------------------------------

(dolist (m (saturn-models))
  (let ((cpu (fresh)))
    (dolist (c '(("PC=(A)" "808C") ("PC=(C)" "808E") ("LA(1)" "808201") ("C=PC" "81B5")))
      (run-at m cpu (hexnibs (second c)))
      (want (format nil "~(~A~): ~A decoded" m (first c)) (= (saturn-exc cpu) +exc-none+)
            (ecase m
              (:lr2 t)
              (:lk7 (string= (first c) "PC=(A)"))
              (:lf2 nil))))))

;; a shutdown and its wake
(let ((cpu (fresh)))
  (run-at :lr2 cpu (hexnibs "807"))
  (want "SHUTDN" (saturn-exc cpu) +exc-shutdown+)
  (call :lr2 'wake cpu)
  (want "the wake" (list (saturn-exc cpu) (saturn-pc cpu)) (list +exc-none+ #x103)))

(format t "~D wrong~%" *fails*)
