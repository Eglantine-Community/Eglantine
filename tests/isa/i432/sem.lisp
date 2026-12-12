;; iAPX 432 (src/isa/i432): the tables and the operators against the rules of [I432-GDP], run by the interpreter.
;;
;; The values come from the manual's text: 7-4 (the fields of INC I 1,1), 10-23 and 10-41 (8 / 3 = 2,
;; -8 / 3 = -2, the sign of a remainder), 10-22 and 10-34 (SIG of 0), 10-15 to 10-39 (the overflow and
;; divide faults), 10-50 (MIR), 8-4 (a bit field that wraps), Table 7-1 (stk1 and stk2), 11-9 (branch
;; references).
(in-package :isa.i432)

(defvar *fails* 0)

(defun want (what got expected)
  (let ((*print-pretty* nil)) (format t "~44A ~S~:[  WRONG, want ~S~;~]~%" what got (equal got expected) expected))
  (unless (equal got expected) (incf *fails*)))

(defconstant +code+ #x1000)
(defconstant +data+ #x2000)
(defconstant +stack+ #x3000)

(defun fresh ()
  (let ((cpu (make-gdp)))
    (setf (gdp-ibase cpu) +code+ (gdp-ilen cpu) 256 (gdp-stkbase cpu) +stack+ (gdp-stklen cpu) 64)
    ;; ENV 0, access index 1: a data object of 64 bytes
    (setf (aref (gdp-ad-base cpu) 1) +data+ (aref (gdp-ad-len cpu) 1) 64)
    (with-isa (i432) (dotimes (i 256) (set-mem 8 (+ +code+ i) 0)) (dotimes (i 64) (set-mem 8 (+ +data+ i) 0)))
    cpu))

(defun put-d (cpu disp len v) (i432-store (+ +data+ disp) len v))
(defun get-d (cpu disp len) (declare (ignore cpu)) (i432-load (+ +data+ disp) len))
(defun push-v (cpu len v) (i432-push cpu len v))

(defun load-program (cpu items)
  (let ((at 0))
    (loop for (v . k) in (i432-assemble items) do (i432-put-bits cpu at v k) (incf at k))
    at))

(defun run (cpu items &optional (steps 1))
  (load-program cpu items)
  (setf (gdp-ip cpu) 0 (gdp-exc cpu) 0)
  (i432-run cpu steps))

(defun d (disp) (list :d 0 1 disp))

(defun op3 (name x y len &key (rlen len))
  "operands 1 and 2 at 0 and 8, the result at 16 -> (result fault)"
  (let ((cpu (fresh)))
    (put-d cpu 0 len x) (put-d cpu 8 len y)
    (run cpu `((,name ,(d 0) ,(d 8) ,(d 16))))
    (list (get-d cpu 16 rlen) (gdp-exc cpu))))

(defun op2 (name x len rlen)
  (let ((cpu (fresh)))
    (put-d cpu 0 len x)
    (run cpu `((,name ,(d 0) ,(d 16))))
    (list (get-d cpu 16 rlen) (gdp-exc cpu))))

(defun t-s32 (v) (ldb (byte 32 0) v))
(defun t-s16 (v) (ldb (byte 16 0) v))

;; 1. the fields of 7-4's example, INC I 1,1: class 1100, format 10, a data reference, opcode 0001
(let ((f (i432-assemble `((inc-i ,(d 8) ,(d 8))))))
  (want "INC I 1,1: class, format, opcode"
        (list (first f) (second f) (car (last f)))
        (list (cons #b1100 4) (cons #b10 2) (cons #b0001 4))))

;; 2. the integer operators
(want "DIV I 8 / 3" (op3 'div-i 3 8 4) (list 2 0))
(want "DIV I -8 / 3" (op3 'div-i 3 (t-s32 -8) 4) (list (t-s32 -2) 0))
(want "REM I -8 rem 3: the dividend's sign" (op3 'rem-i 3 (t-s32 -8) 4) (list (t-s32 -2) 0))
(want "DIV SO 8 / 3" (op3 'div-so 3 8 2) (list 2 0))
(want "SUB I: operand 2 less operand 1" (op3 'sub-i 3 10 4) (list 7 0))
(want "DIV I by 0: fault, nothing stored" (op3 'div-i 0 8 4) (list 0 +exc-divide-zero+))
(want "ADD C 255 + 1: overflow" (op3 'add-c 255 1 1) (list 0 +exc-overflow+))
(want "SUB C 1 - 2: overflow" (op3 'sub-c 2 1 1) (list 0 +exc-overflow+))
(want "ADD SI 32767 + 1: overflow" (op3 'add-si 32767 1 2) (list 0 +exc-overflow+))
(want "ADD SI -1 + -1" (op3 'add-si (t-s16 -1) (t-s16 -1) 2) (list (t-s16 -2) 0))
(want "MUL O 65536 * 65536: overflow" (op3 'mul-o 65536 65536 4) (list 0 +exc-overflow+))
(want "ADD O" (op3 'add-o #x7FFFFFFF 1 4) (list #x80000000 0))
(want "ADD I 2^31-1 + 1: overflow" (op3 'add-i #x7FFFFFFF 1 4) (list 0 +exc-overflow+))
(want "LSS SI -1 < 1" (op3 'lss-si (t-s16 -1) 1 2 :rlen 1) (list 1 0))
(want "LSS SO 65535 < 1" (op3 'lss-so 65535 1 2 :rlen 1) (list 0 0))
(want "SIG SO of 0" (op2 'sig-so 0 2 2) (list 16 0))
(want "SIG SO of 0x0100" (op2 'sig-so #x100 2 2) (list 8 0))
(want "SIG O of 0" (op2 'sig-o 0 4 2) (list 32 0))
(want "NEG I of -2^31: overflow" (op2 'neg-i #x80000000 4 4) (list 0 +exc-overflow+))
(want "POS I of 0: FALSE" (op2 'pos-i 0 4 1) (list 0 0))
(want "NTV SI of -5: TRUE" (op2 'ntv-si (t-s16 -5) 2 1) (list 1 0))
(want "CVT SI I of -5" (op2 'cvt-si-i (t-s16 -5) 2 4) (list (t-s32 -5) 0))
(want "CVT I C of 256: overflow" (op2 'cvt-i-c 256 4 1) (list 0 +exc-overflow+))
(want "CVT I O of -1: overflow" (op2 'cvt-o-i #xFFFFFFFF 4 4) (list 0 +exc-overflow+))
(want "EQZ O of 0: TRUE" (op2 'eqz-o 0 4 1) (list 1 0))

;; 3. MIR I: the bounds packed in a double word, the lower in bits 0 to 31
(flet ((mir (v)
         (let ((cpu (fresh)))
           (put-d cpu 0 8 (logior (t-s32 -10) (ash 10 32))) (put-d cpu 8 4 (t-s32 v))
           (run cpu `((mir-i ,(d 0) ,(d 8) ,(d 16))))
           (list (get-d cpu 16 4) (gdp-exc cpu)))))
  (want "MIR I 5 in -10..10" (mir 5) (list 5 0))
  (want "MIR I -11: underflow" (mir -11) (list 0 +exc-underflow+))
  (want "MIR I 11: overflow" (mir 11) (list 0 +exc-overflow+)))

;; 4. bit fields (8-4): first bit 14, width 4 in a short ordinal: bits 14, 15, 0, 1
(want "EXT SO wraps" (op3 'ext-so (logior 14 (ash 3 8)) #b1100000000000010 2) (list #b1011 0))
(let ((cpu (fresh)))
  (put-d cpu 0 2 (logior 14 (ash 3 8))) (put-d cpu 8 2 #b1111) (put-d cpu 16 2 0)
  (run cpu `((ins-so ,(d 0) ,(d 8) ,(d 16))))
  (want "INS SO wraps" (list (get-d cpu 16 2) (gdp-exc cpu)) (list #b1100000000000011 0)))

;; 5. the stack (Table 7-1): stk1 the top, stk2 the next
(let ((cpu (fresh)))
  (push-v cpu 4 10) (push-v cpu 4 3)
  (run cpu '((sub-i :s :s :s)))
  (want "SUB I stk1 stk2 -> stk: 10 - 3" (list (i432-pop cpu 4) (gdp-sp cpu) (gdp-exc cpu)) (list 7 0 0)))
(let ((cpu (fresh)) (f (i432-pick-format 3 '(:s :s :s))))
  (want "SUB I :s :s :s picks format 1011" (first f) "1011")
  (push-v cpu 4 10) (push-v cpu 4 3)
  ;; the stk2 stk1 form, written by hand: class 1010, format 1101, opcode 0011
  (loop for (v . k) in (list (cons #b1010 4) (cons #b1101 4) (cons #b0011 4)) for at = 0 then (+ at kk)
        for kk = k do (i432-put-bits cpu at v k))
  (setf (gdp-ip cpu) 0) (i432-run cpu 1)
  (want "SUB I stk2 stk1 -> stk: 3 - 10" (list (i432-pop cpu 4) (gdp-exc cpu)) (list (t-s32 -7) 0)))
(let ((cpu (fresh)))
  (put-d cpu 0 1 65)
  (run cpu `((mov-c ,(d 0) :s) (sav-c ,(d 4))) 2)
  (want "MOV C push, SAV C: sp, (4)" (list (gdp-sp cpu) (get-d cpu 4 1)) (list 2 65)))
(let ((cpu (fresh)))
  (run cpu '((add-i :s :s :s)))
  (want "ADD I on an empty stack: fault" (list (gdp-exc cpu) (gdp-ip cpu)) (list +exc-stack+ 0)))

;; 6. the branches (11-9): relative to the instruction's start, or absolute
(let ((cpu (fresh)))
  (put-d cpu 0 1 1)
  (run cpu `((br-t ,(d 0) (:rel there)) (one-o ,(d 8)) (:label there) (brk)) 10)
  (want "BR T on TRUE: ONE O skipped, (8), fault" (list (get-d cpu 8 4) (gdp-exc cpu)) (list 0 +exc-breakpoint+)))
(let ((cpu (fresh)))
  (run cpu `((br-f ,(d 0) (:rel there)) (one-o ,(d 8)) (:label there) (brk)) 10)
  (want "BR F on FALSE (0): ONE O skipped" (list (get-d cpu 8 4) (gdp-exc cpu)) (list 0 +exc-breakpoint+)))
(let ((cpu (fresh)))
  (put-d cpu 0 1 1)
  (run cpu `((br-f ,(d 0) (:rel there)) (one-o ,(d 8)) (:label there) (brk)) 10)
  (want "BR F on TRUE: ONE O runs" (list (get-d cpu 8 4) (gdp-exc cpu)) (list 1 +exc-breakpoint+)))
(let ((cpu (fresh)))
  (run cpu `((br (:abs there)) (brk) (:label there) (one-o ,(d 8)) (brk)) 10)
  (want "BR absolute: (8)" (list (get-d cpu 8 4) (gdp-exc cpu)) (list 1 +exc-breakpoint+)))

;; 7. the faults and what is refused
(let ((cpu (fresh)))
  (run cpu `((one-o (:d 0 1 62))))
  (want "a word at 62 of 64 bytes: displacement fault" (gdp-exc cpu) +exc-displacement+))
(let ((cpu (fresh)))
  (run cpu `((one-o (:d 0 2 0))))
  (want "a null AD: displacement fault" (gdp-exc cpu) +exc-displacement+))
(let ((cpu (fresh)))
  ;; class 101011 (w, w, ew: the short-real arithmetic), format 0000, three scalar references
  (load-program cpu nil)
  (loop for (v . k) in (append (list (cons #b101011 6) (cons 0 4)) (i432-dref-fields (d 0)) (i432-dref-fields (d 4))
                               (i432-dref-fields (d 8)))
        for at = 0 then (+ at kk) for kk = k do (i432-put-bits cpu at v k))
  (setf (gdp-ip cpu) 0) (i432-run cpu 1)
  (want "ADD SR: refused, its class" (list (gdp-exc cpu) (gdp-fault cpu)) (list +exc-refused+ (+ #x1000 #b101011))))
(let ((cpu (fresh)))
  ;; ONE O with a record item reference (mode 01)
  (loop for (v . k) in (list (cons #b110110 6) (cons 0 1) (cons 1 2)) for at = 0 then (+ at kk) for kk = k
        do (i432-put-bits cpu at v k))
  (setf (gdp-ip cpu) 0) (i432-run cpu 1)
  (want "a record item reference: refused" (list (gdp-exc cpu) (gdp-fault cpu)) (list +exc-refused+ #x101)))
(let ((cpu (fresh)))
  (setf (gdp-ilen cpu) 0)
  (run cpu '((brk)))
  (want "an instruction past its object: fault" (gdp-exc cpu) +exc-instruction+))

(format t "~D wrong~%" *fails*)
