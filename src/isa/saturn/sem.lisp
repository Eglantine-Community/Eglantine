;;;; sem.lisp - the Saturn's instructions: each code of gen/opcodes.lisp with its meaning, from its HP mnemonic.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The encodings come from [SASM]'s chapter 9 (tools/isagen/saturn.lisp,
;;;; gen/opcodes.lisp). HP's mnemonics are register algebra: "A=A+B fs" is
;;;; "Add s(fs) to r(fs)" ([SASM] 6.11.10), "?C#D A" is "True if r(fs) and
;;;; s(fs) are not equal" (6.8.1). SAT-MEANING reads that notation once, at
;;;; transpile time, into a body in core's forms: one reading of a
;;;; mnemonic for each of its forms, never a body typed for one code. Its
;;;; rules quote [SASM] chapter 6:
;;;;
;;;;   r=0 r=s r=r+s r=s-r r=r+1 r=r-1 r=-r r=-r-1 r=r&s r=r!s rsEX
;;;;   r=r+CON r=r-CON           6.11.10, 6.11.11 (r, s of A B C D)
;;;;   rSL rSR rSLC rSRC rSRB rSRB.F   6.11.9
;;;;   ?r=s ?r#s ?r<s ?r>s ?r<=s ?r>=s ?r=0 ?r#0   6.8.1, then GOYES/RTNYES
;;;;   A=DATk DATk=A (C too), Dk=..., ss=A ... 6.11.5 to 6.11.8
;;;;   the jumps, calls and returns 6.5 to 6.7, P 6.9, the bits 6.10, the
;;;;   status 6.11.1 to 6.11.4
;;;;
;;;; A test and its GOYES or RTNYES are one opcode (6.8): its last two
;;;; nibbles yy are an offset from their own address, and yy = 00 is RTNYES
;;;; (chapter 9 codes RTNC as GOC's 400). The Carry is the test's result. A
;;;; jump's offset is from the address of its own offset nibbles (GOC, GONC,
;;;; GOTO, GOLONG), a call's from the next instruction (GOSUB, GOSUBL):
;;;; 6.5's and 6.6's ranges say so (GOTO "-2047, +2048", GOSUB "-2044,
;;;; +2051", GOYES "-125, +130 nibs from test").
;;;;
;;;; Where [SASM] leaves a result open:
;;;;   - r=r+CON and r=r-CON with P, WP, XS or S: chapter 10 says the 1LR2
;;;;     makes them "fail for single-nibble fields"; the register and the
;;;;     Carry are (undefined) here.
;;;;   - A=PC, C=PC, APCEX, CPCEX: the PC is "the next instruction to be
;;;;     executed" (2.5), so A(A) gets the address after the instruction.
;;;;   - SREQ? writes C nibble 0 and sets SR when it is not 0 (6.11.3).
;;;;   - an "f" field of 8 to E is an illegal instruction (field.lisp).

(in-package :isa.saturn)

;;; ---- the table of gen/opcodes.lisp -----------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *saturn-encs* nil "the encodings, each (name encoding plist), in reverse order")

  (defun saturn-encs () (reverse *saturn-encs*))
  (defun saturn-enc-name (e) (first e))
  (defun saturn-enc-encoding (e) (second e))
  (defun saturn-enc-code (e) (getf (third e) :code))
  (defun saturn-enc-mnemonic (e) (getf (third e) :mnemonic))
  (defun saturn-enc-mod (e) (getf (third e) :mod))
  (defun saturn-enc-level (e) (getf (third e) :level))
  (defun saturn-enc-nibbles (e) (getf (third e) :nibbles))
  (defun saturn-enc-load (e) (getf (third e) :load)))

(defmacro defsatenc (name encoding &rest plist)
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (setq *saturn-encs* (cons '(,name ,encoding ,plist) (remove ',name *saturn-encs* :key #'first)))
     ',name))

;;; ---- the bodies' words ------------------------------------------------------------------

(defmacro rw (i) `(reg w ,i))
(defmacro set-rw (i v) `(set-reg w ,i ,v))

(defmacro sat-return () `(branch-to (saturn-pop cpu)))

(defmacro sat-goyes (test nibbles)
  "TEST (0 or 1) to Carry; when 1, GOYES to the offset y from its own nibbles, or RTNYES for y = 0"
  `(let ((tv ,test))
     (declare (type (unsigned-byte 1) tv))
     (set-reg carry tv)
     (when (= tv 1)
       (if (= y 0)
           (sat-return)
           (branch-to (+ (insn-pc) ,(- nibbles 2) (sext 8 y)))))))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun sat-reg-index (c)
    "the working register of letter C, or nil"
    (position c "ABCD"))

  (defun sat-rn (s at)
    "the scratch register Rn named at AT in S (\"R0\" to \"R4\"), or nil"
    (and (> (length s) (1+ at)) (char= (char s at) #\R) (digit-char-p (char s (1+ at)))
         (< (digit-char-p (char s (1+ at))) 5) (digit-char-p (char s (1+ at)))))

  (defun sat-field (mod code mn)
    "the bindings of ST and LN for MOD and CODE, and the guard of an \"f\" field: (bindings guard)"
    (cond ((string= mod "A") (list '((st 0) (ln 5)) nil))
          ((string= mod "B") (list '((st 0) (ln 2)) nil))
          ((member mod '("W" "") :test #'string=) (list '((st 0) (ln 16)) nil))
          ((and (string= mod "d") (search "DAT" mn)) (list '((st 0) (ln (+ m 1))) nil))
          ((member mod '("fs" "rfs,d") :test #'string=)
           (if (find #\f code)
               (list '((f (if (= fs 15) +f-a+ fs)) (st (sat-fstart cpu f)) (ln (sat-flen cpu f)))
                     '(and (>= fs 8) (< fs 15)))
               (list '((st (sat-fstart cpu fs)) (ln (sat-flen cpu fs))) nil)))
          (t (error "saturn ~A: no field for the modifier ~S" mn mod))))

  (defun sat-test-op (s)
    (cond ((string= s "=") 0) ((string= s "#") 1) ((string= s "<") 2) ((string= s ">") 3)
          ((string= s "<=") 4) ((string= s ">=") 5)))

  (defun sat-field-body (mn mod code body)
    "BODY with ST and LN bound for MOD"
    (destructuring-bind (binds guard) (sat-field mod code mn)
      (let ((form `(let* ,binds
                     (declare (type (unsigned-byte 8) ,@(mapcar #'first binds)))
                     ,body)))
        (if guard `(if ,guard (raise :illegal :address insn) ,form) form))))

  (defun sat-algebra (mn mod code)
    "the body of a register-algebra mnemonic r=..., or nil"
    (let ((r (sat-reg-index (char mn 0))))
      (when (and r (> (length mn) 2) (char= (char mn 1) #\=))
        (let* ((rhs (subseq mn 2))
               (n (length rhs))
               (reg1 (and (= n 1) (sat-reg-index (char rhs 0))))
               (op (and (= n 3) (sat-reg-index (char rhs 0)) (position (char rhs 1) "+-&!")
                        (char rhs 1)))
               (a (and op (sat-reg-index (char rhs 0))))
               (b (and op (sat-reg-index (char rhs 2)))))
          (flet ((fld (body) (sat-field-body mn mod code body)))
            (cond
              ((string= rhs "0") (fld `(set-rw ,r (sat-fput (rw ,r) st ln 0))))
              (reg1 (fld `(set-rw ,r (sat-fput (rw ,r) st ln (sat-fget (rw ,reg1) st ln)))))
              ((and (= n 3) (eql (sat-reg-index (char rhs 0)) r) (string= (subseq rhs 1) "+1"))
               (fld `(set-rw ,r (sat-add cpu (rw ,r) 0 st ln 1 (sat-base cpu)))))
              ((and (= n 3) (eql (sat-reg-index (char rhs 0)) r) (string= (subseq rhs 1) "-1"))
               (fld `(set-rw ,r (sat-sub cpu (rw ,r) 0 st ln 1 (sat-base cpu)))))
              ((and (= n 2) (char= (char rhs 0) #\-) (eql (sat-reg-index (char rhs 1)) r))
               (fld `(set-rw ,r (sat-sub cpu 0 (rw ,r) st ln 0 (sat-base cpu)))))
              ((and (= n 4) (string= (subseq rhs 0 1) "-") (eql (sat-reg-index (char rhs 1)) r)
                    (string= (subseq rhs 2) "-1"))
               (fld `(set-rw ,r (sat-not cpu (rw ,r) st ln (sat-base cpu)))))
              ((and op b (or (= a r) (= b r)))
               (fld (ecase op
                      (#\+ `(set-rw ,r (sat-add cpu (rw ,a) (rw ,b) st ln 0 (sat-base cpu))))
                      (#\- `(set-rw ,r (sat-sub cpu (rw ,a) (rw ,b) st ln 0 (sat-base cpu))))
                      (#\& `(set-rw ,r (sat-fput (rw ,r) st ln
                                                 (logand (sat-fget (rw ,a) st ln) (sat-fget (rw ,b) st ln)))))
                      (#\! `(set-rw ,r (sat-fput (rw ,r) st ln
                                                 (logior (sat-fget (rw ,a) st ln) (sat-fget (rw ,b) st ln))))))))
              ((and (= n 5) (eql (sat-reg-index (char rhs 0)) r) (string= (subseq rhs 2) "CON"))
               ;; [SASM] 2.7: always hexadecimal; chapter 10: single-nibble fields "fail" on the 1LR2
               (fld `(if (or (= fs 0) (= fs 1) (= fs 2) (= fs 4))
                         (progn (set-rw ,r (undefined 64)) (set-reg carry (undefined 1)))
                         (set-rw ,r ,(if (char= (char rhs 1) #\+)
                                         `(sat-add cpu (rw ,r) (wrap 64 (ash (+ m 1) (* 4 st))) st ln 0 16)
                                         `(sat-sub cpu (rw ,r) (wrap 64 (ash (+ m 1) (* 4 st))) st ln 0 16))))))
              ;; ss=A.F, A=ss: the scratch registers (6.11.5)
              ((sat-rn rhs 0)
               (fld `(set-rw ,r (sat-fput (rw ,r) st ln (sat-fget (reg r ,(sat-rn rhs 0)) st ln)))))
              ;; A=DATk: "Read data pointed to by Dk into A(fsd)" (6.11.7); lowest address to lowest nibble
              ((member rhs '("DAT0" "DAT1") :test #'string=)
               (fld `(set-rw ,r (sat-fput (rw ,r) st ln (saturn-nibs cpu (reg d ,(digit-char-p (char rhs 3))) ln)))))
              ((string= rhs "IN") `(set-rw ,r (sat-fput (rw ,r) 0 4 (sat-in cpu))))
              ((string= rhs "PC") `(set-rw ,r (sat-fput (rw ,r) 0 5 (saturn-npc cpu))))
              ((string= rhs "ID") `(set-rw ,r (sat-fput (rw ,r) 0 5 (wrap 20 (sat-id cpu)))))
              ((string= rhs "RSTK") `(set-rw ,r (sat-fput (rw ,r) 0 5 (saturn-pop cpu))))
              ((string= rhs "ST") `(set-rw ,r (sat-fput (rw ,r) 0 3 (wrap 12 (reg st)))))
              ((string= rhs "P") `(set-rw ,r (sat-fput (rw ,r) n 1 (reg pr))))
              (t nil)))))))

  (defun sat-meaning (e)
    "the body of encoding E, from its mnemonic"
    (let* ((mn (saturn-enc-mnemonic e)) (mod (saturn-enc-mod e)) (code (saturn-enc-code e))
           (nib (saturn-enc-nibbles e)) (len (length mn)))
      (flet ((fld (body) (sat-field-body mn mod code body))
             (is (s) (string= mn s)))
        (or
         ;; tests (6.8)
         (and (char= (char mn 0) #\?)
              (let ((r (sat-reg-index (char mn 1))))
                (cond
                  ((and r (member (subseq mn 2 (1- len)) '("=" "#" "<" ">" "<=" ">=") :test #'string=))
                   (let ((op (sat-test-op (subseq mn 2 (1- len)))) (s (char mn (1- len))))
                     (fld `(sat-goyes (sat-test ,op (sat-fget (rw ,r) st ln)
                                                ,(if (char= s #\0) 0 `(sat-fget (rw ,(sat-reg-index s)) st ln)))
                                      ,nib))))
                  ((and r (prefixp* "BIT=" mn 2))
                   `(sat-goyes (b2i (= (bit-at (rw ,r) n) ,(digit-char-p (char mn 6)))) ,nib))
                  ((prefixp* "ST=" mn 1)
                   `(sat-goyes (b2i (= (bit-at (reg st) n) ,(digit-char-p (char mn 4)))) ,nib))
                  ((is "?P=") `(sat-goyes (b2i (= (reg pr) n)) ,nib))
                  ((is "?P#") `(sat-goyes (b2i (/= (reg pr) n)) ,nib))
                  ((is "?HS=0") `(sat-goyes (b2i (= (logand (reg hst) n) 0)) ,nib)))))
         (sat-algebra mn mod code)
         (cond
           ;; exchanges rsEX, ArEX, AdEX, AdXS (6.11.5, 6.11.6, 6.11.10)
           ((and (= len 4) (sat-reg-index (char mn 0)) (sat-reg-index (char mn 1)) (string= (subseq mn 2) "EX"))
            (let ((r (sat-reg-index (char mn 0))) (s (sat-reg-index (char mn 1))))
              (fld `(let ((x (sat-fget (rw ,r) st ln)))
                      (set-rw ,r (sat-fput (rw ,r) st ln (sat-fget (rw ,s) st ln)))
                      (set-rw ,s (sat-fput (rw ,s) st ln x))))))
           ((and (>= len 5) (sat-rn mn 1) (string= (subseq mn 3 5) "EX"))
            (let ((r (sat-reg-index (char mn 0))) (k (sat-rn mn 1)))
              (fld `(let ((x (sat-fget (rw ,r) st ln)))
                      (set-rw ,r (sat-fput (rw ,r) st ln (sat-fget (reg r ,k) st ln)))
                      (set-reg r ,k (sat-fput (reg r ,k) st ln x))))))
           ((and (= len 5) (char= (char mn 1) #\D) (member (subseq mn 3) '("EX" "XS") :test #'string=))
            (let ((r (sat-reg-index (char mn 0))) (k (digit-char-p (char mn 2)))
                  (ln (if (string= (subseq mn 3) "EX") 5 4)))
              `(let ((x (sat-fget (rw ,r) 0 ,ln)))
                 (set-rw ,r (sat-fput (rw ,r) 0 ,ln (reg d ,k)))
                 (set-reg d ,k (wrap 20 (sat-fput (reg d ,k) 0 ,ln x))))))
           ((member mn '("APCEX" "CPCEX") :test #'string=)
            (let ((r (sat-reg-index (char mn 0))))
              `(let ((to (sat-fget (rw ,r) 0 5)))
                 (set-rw ,r (sat-fput (rw ,r) 0 5 (saturn-npc cpu)))
                 (branch-to to))))
           ((is "CPEX") `(let ((x (reg pr)))
                           (set-reg pr (nib (rw +rc+) n))
                           (set-rw +rc+ (set-nib (rw +rc+) n x))))
           ((is "CSTEX") `(let ((x (wrap 12 (reg st))))
                            (set-reg st (dpb (sat-fget (rw +rc+) 0 3) (byte 12 0) (reg st)))
                            (set-rw +rc+ (sat-fput (rw +rc+) 0 3 x))))
           ;; shifts (6.11.9)
           ((and (sat-reg-index (char mn 0)) (prefixp* "S" mn 1) (> len 2))
            (let ((r (sat-reg-index (char mn 0))) (s (subseq mn 1)))
              (cond ((string= s "SL") (fld `(set-rw ,r (sat-shift cpu (rw ,r) st ln 0))))
                    ((string= s "SR") (fld `(set-rw ,r (sat-shift cpu (rw ,r) st ln 1))))
                    ((string= s "SRB.F") (fld `(set-rw ,r (sat-shift cpu (rw ,r) st ln 2))))
                    ((string= s "SRB") `(set-rw ,r (sat-shift cpu (rw ,r) 0 16 2)))
                    ((string= s "SLC") `(set-rw ,r (rotl 64 (rw ,r) 4)))
                    ((string= s "SRC") `(progn (sat-sticky cpu (wrap 4 (rw ,r)))
                                               (set-rw ,r (rotr 64 (rw ,r) 4))))
                    (t nil))))
           ;; the scratch registers (6.11.5): ss=A, ss=A.F
           ((and (sat-rn mn 0) (char= (char mn 2) #\=))
            (let ((k (sat-rn mn 0)) (r (sat-reg-index (char mn 3))))
              (fld `(set-reg r ,k (sat-fput (reg r ,k) st ln (sat-fget (rw ,r) st ln))))))
           ;; memory (6.11.7): DATk=A fsd, the lowest nibble to the lowest address
           ((prefixp* "DAT" mn 0)
            (let ((k (digit-char-p (char mn 3))) (r (sat-reg-index (char mn 5))))
              (fld `(let ((v (sat-fget (rw ,r) st ln)) (a (reg d ,k)))
                      (declare (type (unsigned-byte 64) v) (type (unsigned-byte 32) a))
                      (dotimes (i ln) (saturn-set-nib cpu (+ a i) (nib v i)))))))
           ;; the data pointers (6.11.6)
           ((and (char= (char mn 0) #\D) (digit-char-p (char mn 1)) (char= (char mn 2) #\=))
            (let ((k (digit-char-p (char mn 1))) (rhs (subseq mn 3)))
              (cond ((member rhs '("A" "C") :test #'string=)
                     `(set-reg d ,k (sat-fget (rw ,(sat-reg-index (char rhs 0))) 0 5)))
                    ((member rhs '("AS" "CS") :test #'string=)
                     `(set-reg d ,k (wrap 20 (sat-fput (reg d ,k) 0 4 (sat-fget (rw ,(sat-reg-index (char rhs 0))) 0 4)))))
                    ((string= rhs (format nil "D~D+" k))
                     `(let ((s (+ (reg d ,k) m 1)))
                        (set-reg carry (b2i (> s #xFFFFF)))
                        (set-reg d ,k (wrap 20 s))))
                    ((string= rhs (format nil "D~D-" k))
                     `(let ((s (- (reg d ,k) m 1)))
                        (set-reg carry (b2i (< s 0)))
                        (set-reg d ,k (wrap 20 s))))
                    ((member rhs '("(2)" "(4)" "(5)") :test #'string=)
                     (let ((k2 (digit-char-p (char rhs 1))))
                       `(set-reg d ,k (wrap 20 (sat-fput (reg d ,k) 0 ,k2 n)))))
                    (t nil))))
           ;; P (6.9)
           ((is "P=") `(set-reg pr n))
           ((is "P=P+1") `(progn (set-reg carry (b2i (= (reg pr) 15))) (set-reg pr (wrap 4 (+ (reg pr) 1)))))
           ((is "P=P-1") `(progn (set-reg carry (b2i (= (reg pr) 0))) (set-reg pr (wrap 4 (- (reg pr) 1)))))
           ((is "P=C") `(set-reg pr (nib (rw +rc+) n)))
           ((is "C+P+1") `(set-rw +rc+ (sat-add cpu (rw +rc+) (+ (reg pr) 1) 0 5 0 16)))
           ;; bits (6.10), status (6.11.1, 6.11.2)
           ((and (= len 6) (prefixp* "BIT=" mn 1))
            (let ((r (sat-reg-index (char mn 0))))
              (if (char= (char mn 5) #\0)
                  `(set-rw ,r (dpb 0 (byte 1 n) (rw ,r)))
                  `(set-rw ,r (dpb 1 (byte 1 n) (rw ,r))))))
           ((is "ST=0") `(set-reg st (dpb 0 (byte 1 n) (reg st))))
           ((is "ST=1") `(set-reg st (dpb 1 (byte 1 n) (reg st))))
           ((is "ST=C") `(set-reg st (dpb (sat-fget (rw +rc+) 0 3) (byte 12 0) (reg st))))
           ((is "CLRST") `(set-reg st (logand (reg st) #xF000)))
           ((is "HS=0") `(set-reg hst (logandc2 (reg hst) n)))
           ;; jumps, calls and returns (6.5 to 6.7)
           ((is "GOC") `(when (= (reg carry) 1) (if (= y 0) (sat-return) (branch-to (+ (insn-pc) 1 (sext 8 y))))))
           ((is "GONC") `(when (= (reg carry) 0) (if (= y 0) (sat-return) (branch-to (+ (insn-pc) 1 (sext 8 y))))))
           ((is "GOTO") `(branch-to (+ (insn-pc) 1 (sext 12 y))))
           ((is "GOLONG") `(branch-to (+ (insn-pc) 2 (sext 16 y))))
           ((is "GOVLNG") `(branch-to y))
           ((is "GOSUB") `(progn (saturn-push cpu (+ (insn-pc) 4)) (branch-to (+ (insn-pc) 4 (sext 12 y)))))
           ((is "GOSUBL") `(progn (saturn-push cpu (+ (insn-pc) 6)) (branch-to (+ (insn-pc) 6 (sext 16 y)))))
           ((is "GOSBVL") `(progn (saturn-push cpu (+ (insn-pc) 7)) (branch-to y)))
           ((is "RTN") `(sat-return))
           ((is "RTNSC") `(progn (set-reg carry 1) (sat-return)))
           ((is "RTNCC") `(progn (set-reg carry 0) (sat-return)))
           ((is "RTNSXM") `(progn (set-reg hst (logior (reg hst) +hst-xm+)) (sat-return)))
           ((is "RTI") `(progn (set-reg inirq 0) (sat-return)))
           ((is "PC=A") `(branch-to (sat-fget (rw +ra+) 0 5)))
           ((is "PC=C") `(branch-to (sat-fget (rw +rc+) 0 5)))
           ((is "PC=(A)") `(branch-to (saturn-nibs cpu (sat-fget (rw +ra+) 0 5) 5)))
           ((is "PC=(C)") `(branch-to (saturn-nibs cpu (sat-fget (rw +rc+) 0 5) 5)))
           ((is "RSTK=C") `(saturn-push cpu (sat-fget (rw +rc+) 0 5)))
           ;; the system (6.11.3, 6.11.4)
           ((is "SETHEX") `(set-reg dec 0))
           ((is "SETDEC") `(set-reg dec 1))
           ((is "INTON") `(set-reg ie 1))
           ((is "INTOFF") `(set-reg ie 0))
           ((is "OUT=CS") `(progn (set-reg out (dpb (nib (rw +rc+) 0) (byte 4 0) (reg out))) (sat-out cpu (reg out))))
           ((is "OUT=C") `(progn (set-reg out (sat-fget (rw +rc+) 0 3)) (sat-out cpu (reg out))))
           ((is "CONFIG") `(sat-cmd cpu +bus-config+ (sat-fget (rw +rc+) 0 5)))
           ((is "UNCNFG") `(sat-cmd cpu +bus-uncnfg+ (sat-fget (rw +rc+) 0 5)))
           ((is "RESET") `(sat-cmd cpu +bus-reset+ 0))
           ((is "BUSCB") `(sat-cmd cpu +bus-buscb+ 0))
           ((is "BUSCC") `(sat-cmd cpu +bus-buscc+ 0))
           ((is "BUSCD") `(sat-cmd cpu +bus-buscd+ 0))
           ((is "RSI") `(sat-cmd cpu +bus-rsi+ 0))
           ((is "SREQ?") `(let ((v (wrap 4 (sat-sreq cpu))))
                            (set-rw +rc+ (set-nib (rw +rc+) 0 v))
                            (unless (= v 0) (set-reg hst (logior (reg hst) +hst-sr+)))))
           ((is "SHUTDN") `(raise :shutdown :address (insn-pc)))
           ;; LC, LA (6.11.8): "the least significant nibble loaded into r(P) and subsequent nibbles loaded at
           ;; r(P+1), r(P+2), etc.", wrapping from 15 to 0; c+1 nibbles after the code
           ((member mn '("LC" "LA") :test #'string=)
            (let ((r (sat-reg-index (char mn 1))))
              `(let ((x (rw ,r)))
                 (declare (type (unsigned-byte 64) x))
                 (dotimes (i (+ c 1))
                   (setq x (set-nib x (wrap 4 (+ (reg pr) i)) (saturn-nib cpu (+ (insn-pc) ,nib i)))))
                 (set-rw ,r x))))
           (t nil))
         (error "saturn: no meaning for the mnemonic ~S ~S (~A)" mn mod code)))))

  (defun prefixp* (p s at)
    (and (<= (+ at (length p)) (length s)) (string= p s :start2 at :end2 (+ at (length p))))))

;;; ---- the instructions, for each model ----------------------------------------------------

(defmacro define-saturn-insns ()
  `(progn
     ,@(loop for m in (saturn-models)
             append (loop for e in (saturn-encs)
                          for level = (saturn-enc-level e)
                          collect `(definsn ,(saturn-model-isa m) ,(saturn-enc-name e) ,(saturn-enc-encoding e)
                                     ,@(case level (1 '((:feature :l1))) (2 '((:feature :l2))))
                                     (:asm ,(saturn-enc-mnemonic e) ,(saturn-enc-mod e))
                                     (:doc ,(format nil "~A ~A (~A)" (saturn-enc-mnemonic e) (saturn-enc-mod e)
                                                    (saturn-enc-code e)))
                                     ,(sat-meaning e))))))
