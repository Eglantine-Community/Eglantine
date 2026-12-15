;;;; sem.lisp - Uxn's 256 instructions: 32 base operations by their 3 mode bits, and the 8 special ones.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [UXNTAL7] "INSTRUCTION LAYOUT": the low 5 bits of an opcode are the
;;;; operation, 0x20 is the short mode (2), 0x40 the return mode (r) and 0x80
;;;; the keep mode (k). "Regular instructions have a single stack effect
;;;; which is modified in a predictable way by any additional modes", so one
;;;; entry of *UXN-OPS* describes an operation and DEFUXN makes its 8 forms:
;;;;
;;;;   2  each value marked V is a short, not a byte ("some instructions
;;;;      always read values of a fixed size": B a byte, S a short)
;;;;   r  "the stacks are reversed": the operation reads the return stack,
;;;;      and what it gives the "other" stack (STH, JSR) goes to the working
;;;;      one
;;;;   k  "all the values on the left-hand side of the stack effect will also
;;;;      appear on the right-hand side before the outputs": the inputs are
;;;;      read and not popped
;;;;
;;;; An entry is (name opcode inputs outputs): INPUTS the values from the top
;;;; of the stack down (X the top, then Y, then Z), each :v, :b or :s, and
;;;; OUTPUTS the forms of the body after the inputs are popped, in which
;;;; (push v) puts a value of the mode's size on the stack, (push-byte v) a
;;;; byte, (push-other-short v) a short on the other stack, (push-other v) a
;;;; value of the mode's size on it, W is the mode's width in bits and
;;;; (target x) is a jump's address: x itself in the short mode, else pc+1
;;;; plus x as a signed byte ([UXNTAL7] "JMP": "When x is a byte, it is
;;;; treated as relative (pc += x) and when x is a short it is treated as
;;;; absolute").
;;;;
;;;; The order is [UXN11]'s: every input is read, then the pointer drops by
;;;; their size (unless k), then the outputs are pushed. A short's high byte
;;;; is below its low byte. Each step wraps: the stacks at 256 bytes, the
;;;; memory at 64 KiB, the zero page at 256 bytes (LDZ2 at #ff reads #ff and
;;;; #00, [UXN11]'s (Uint8)(o+1)), the device page at 256 bytes.
;;;;
;;;; The special opcodes (the operation 0x00, [UXNTAL7] "SPECIAL
;;;; INSTRUCTIONS"): BRK (0x00) ends the vector; JCI, JMI, JSI (0x20, 0x40,
;;;; 0x60) read a short after the opcode, a jump's distance from the address
;;;; after it; LIT, LIT2, LITr, LIT2r (0x80, 0xa0, 0xc0, 0xe0) push the byte
;;;; or the short after the opcode.
;;;;
;;;; The instruction word (exec.lisp) is the opcode in bits 0-7 and the bytes
;;;; after it above: the byte at pc+1 in bits 8-15, at pc+2 in bits 16-23.
;;;; So an immediate short is "lo:8 hi:8 opcode", hi the byte at pc+1.

(in-package :isa.uxn)

(defisa uxn :width 24 :endian :little :state uxn
  :doc "Uxn, the 8-bit stack machine of the Varvara computer")

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; name opcode inputs outputs, [UXNTAL7] "REGULAR INSTRUCTIONS", in [UXN11]'s order
  (defparameter *uxn-ops*
    '((inc #x01 (:v) ((push (+ x 1))))
      (pop #x02 (:v) ())
      (nip #x03 (:v :v) ((push x)))
      (swp #x04 (:v :v) ((push x) (push y)))
      (rot #x05 (:v :v :v) ((push y) (push x) (push z)))
      (dup #x06 (:v) ((push x) (push x)))
      (ovr #x07 (:v :v) ((push y) (push x) (push y)))
      (equ #x08 (:v :v) ((push-byte (if (= y x) 1 0))))
      (neq #x09 (:v :v) ((push-byte (if (/= y x) 1 0))))
      (gth #x0a (:v :v) ((push-byte (if (> y x) 1 0))))
      (lth #x0b (:v :v) ((push-byte (if (< y x) 1 0))))
      (jmp #x0c (:v) ((branch-to (target x))))
      (jcn #x0d (:v :b) ((when (/= y 0) (branch-to (target x)))))
      (jsr #x0e (:v) ((push-other-short (+ (insn-pc) 1)) (branch-to (target x))))
      (sth #x0f (:v) ((push-other x)))
      (ldz #x10 (:b) ((load-push (lambda (k) (wrap 8 (+ x k))))))
      (stz #x11 (:b :v) ((store-pop (lambda (k) (wrap 8 (+ x k))) y)))
      (ldr #x12 (:b) ((load-push (lambda (k) (+ (insn-pc) 1 (sext 8 x) k)))))
      (str #x13 (:b :v) ((store-pop (lambda (k) (+ (insn-pc) 1 (sext 8 x) k)) y)))
      (lda #x14 (:s) ((load-push (lambda (k) (+ x k)))))
      (sta #x15 (:s :v) ((store-pop (lambda (k) (+ x k)) y)))
      (dei #x16 (:b) ((dei-push x)))
      (deo #x17 (:b :v) ((deo-pop x y)))
      (add #x18 (:v :v) ((push (+ y x))))
      (sub #x19 (:v :v) ((push (- y x))))
      (mul #x1a (:v :v) ((push (* y x))))
      ;; "Division by zero will return zero"
      (div #x1b (:v :v) ((push (if (= x 0) 0 (truncate y x)))))
      (and #x1c (:v :v) ((push (logand y x))))
      (ora #x1d (:v :v) ((push (logior y x))))
      (eor #x1e (:v :v) ((push (logxor y x))))
      ;; "shifts x left by l and then right by r" in the prose, but the effect is
      ;; ( x rl^ -- (x>>l)<<r ) and [UXN11] is (y>>(x&0xf))<<(x>>4): right by the low
      ;; nibble, then left by the high one ("#ff #03 SFT evaluates to 0x1f")
      (sft #x1f (:b :v) ((push (ash (ash y (- (logand x 15))) (ash x -4)))))))

  (defparameter *uxn-docs*
    '((inc "Increment") (pop "Pop") (nip "Nip: drop the second value") (swp "Swap")
      (rot "Rotate the top three values") (dup "Duplicate") (ovr "Over: copy the second value")
      (equ "Equal") (neq "Not equal") (gth "Greater than") (lth "Less than") (jmp "Jump")
      (jcn "Jump conditional") (jsr "Jump and stash the return address") (sth "Stash on the other stack")
      (ldz "Load zero-page") (stz "Store zero-page") (ldr "Load relative") (str "Store relative")
      (lda "Load absolute") (sta "Store absolute") (dei "Device in") (deo "Device out")
      (add "Add") (sub "Subtract") (mul "Multiply") (div "Divide") (and "And") (ora "Or")
      (eor "Exclusive or") (sft "Shift")))

  (defun uxn-mode-name (base short ret keep)
    "the Uxntal name of BASE (a string) with its modes: ADD2kr"
    (format nil "~A~:[~;2~]~:[~;k~]~:[~;r~]" base short keep ret))

  (defun uxn-size (kind short) (ecase kind (:v (if short 2 1)) (:b 1) (:s 2)))

  (defun uxn-read-form (s off size)
    "the value of SIZE bytes on stack S whose high byte is OFF bytes below the pointer P"
    (if (= size 1)
        `(stk ,s (- p ,off))
        `(logior (ash (stk ,s (- p ,off)) 8) (stk ,s (- p ,(1- off))))))

  (defun uxn-push-forms (s size v)
    (let ((g (gensym "V")))
      `(let ((,g ,v))
         ,@(if (= size 2)
               `((set-stk ,s (sp ,s) (ash ,g -8)) (set-sp ,s (+ (sp ,s) 1))
                 (set-stk ,s (sp ,s) ,g) (set-sp ,s (+ (sp ,s) 1)))
               `((set-stk ,s (sp ,s) ,g) (set-sp ,s (+ (sp ,s) 1)))))))

  (defun uxn-output-form (form s short)
    "an output form of *UXN-OPS* for the stack S and the mode's size"
    (let ((w (if short 16 8)) (o (- 1 s)))
      (labels ((walk (f)
                 (cond ((atom f) (if (eq f 'w) w f))
                       ((eq (first f) 'push) (uxn-push-forms s (if short 2 1) `(wrap ,w ,(walk (second f)))))
                       ((eq (first f) 'push-byte) (uxn-push-forms s 1 (walk (second f))))
                       ((eq (first f) 'push-other) (uxn-push-forms o (if short 2 1) (walk (second f))))
                       ((eq (first f) 'push-other-short) (uxn-push-forms o 2 `(wrap 16 ,(walk (second f)))))
                       ((eq (first f) 'target)
                        (let ((x (walk (second f))))
                          (if short x `(wrap 16 (+ (insn-pc) 1 (sext 8 ,x))))))
                       ;; (load-push (lambda (k) addr)): the byte at addr 0, and in the short mode at addr 1
                       ((eq (first f) 'load-push)
                        (destructuring-bind (lam (k) addr) (second f)
                          (declare (ignore lam))
                          (let ((at (lambda (n) (walk (subst n k addr)))))
                            `(progn
                               ,(uxn-push-forms s 1 `(ram ,(funcall at 0)))
                               ,@(when short (list (uxn-push-forms s 1 `(ram ,(funcall at 1)))))))))
                       ;; (store-pop (lambda (k) addr) v): v at addr 0, a short's low byte at addr 1
                       ((eq (first f) 'store-pop)
                        (destructuring-bind ((lam (k) addr) v) (rest f)
                          (declare (ignore lam))
                          (let ((at (lambda (n) (walk (subst n k addr)))) (v (walk v)))
                            (if short
                                `(progn (set-ram ,(funcall at 0) (ash ,v -8)) (set-ram ,(funcall at 1) ,v))
                                `(set-ram ,(funcall at 0) ,v)))))
                       ;; DEI: the port's byte through the device, and in the short mode the next
                       ;; port's byte from the page ([UXN11]: "if(d) Pb(r,dev[(x+d)&0xff])")
                       ((eq (first f) 'dei-push)
                        (let ((x (walk (second f))))
                          `(progn
                             ,(uxn-push-forms s 1 `(uxn-dei cpu (wrap 8 ,x)))
                             ,@(when short (list (uxn-push-forms s 1 `(dev (+ ,x 1))))))))
                       ;; DEO: in the short mode the high byte to the page, then the low byte to the
                       ;; next port through the device ("the effect (if any) is triggered by writing
                       ;; the lower byte", [UXNTAL7] "DEO")
                       ((eq (first f) 'deo-pop)
                        (let ((x (walk (second f))) (v (walk (third f))))
                          (if short
                              `(progn (set-dev ,x (ash ,v -8))
                                      (set-dev (+ ,x 1) ,v)
                                      (uxn-deo cpu (wrap 8 (+ ,x 1))))
                              `(progn (set-dev ,x ,v)
                                      (uxn-deo cpu (wrap 8 ,x))))))
                       (t (mapcar #'walk f)))))
        (walk form))))

  (defun uxn-op-body (inputs outputs short ret keep)
    (let* ((s (if ret 1 0)) (off 0) (binds nil))
      (loop for kind in inputs for var in '(x y z)
            do (let ((size (uxn-size kind short)))
                 (incf off size)
                 (push `(,var ,(uxn-read-form s off size)) binds)))
      `(let* ((p (sp ,s)) ,@(reverse binds))
         (declare (ignorable p))
         ,@(unless keep `((set-sp ,s (- p ,off))))
         ,@(mapcar (lambda (o) (uxn-output-form o s short)) outputs)
         nil)))

  (defun uxn-modes ()
    "the 8 mode combinations as (short ret keep bits)"
    (loop for bits in '(#x00 #x20 #x40 #x60 #x80 #xa0 #xc0 #xe0)
          collect (list (logbitp 5 bits) (logbitp 6 bits) (logbitp 7 bits) bits))))

;; the 31 regular operations, each in its 8 modes
(defmacro defuxn-regular ()
  `(progn
     ,@(loop for (name opcode inputs outputs) in *uxn-ops*
             append (loop for (short ret keep bits) in (uxn-modes)
                          for asm = (uxn-mode-name (string-upcase name) short ret keep)
                          collect `(definsn uxn ,(intern (string-upcase asm) :isa.uxn)
                                     ,(format nil "---------------- ~8,'0B" (logior opcode bits))
                                     (:asm ,asm)
                                     (:doc ,(format nil "~A~:[~;, short~]~:[~;, return stack~]~:[~;, keep~]"
                                                    (second (assoc name *uxn-docs*)) short ret keep))
                                     ,(uxn-op-body inputs outputs short ret keep))))))

(defuxn-regular)

;; (push-to s size v): V, SIZE bytes, pushed on stack S
(defmacro push-to (s size v) (uxn-push-forms s size v))

;;; the special instructions ([UXNTAL7] "SPECIAL INSTRUCTIONS"); a short immediate is HI (pc+1) and LO

(definsn uxn brk "---------------- 00000000"
  (:asm "BRK") (:doc "Break: the end of the vector")
  (raise :breakpoint))

(defmacro imm-target ()
  "the address of an immediate jump: the address after its 3 bytes plus the short, mod 2^16"
  `(wrap 16 (+ (insn-pc) 3 (logior (ash hi 8) lo))))

(definsn uxn jci "lo:8 hi:8 00100000"
  (:asm "JCI") (:doc "Jump conditional immediate: a byte popped from the working stack, non-zero to the address")
  (let* ((p (sp 0)) (c (stk 0 (- p 1))))
    (set-sp 0 (- p 1))
    (when (/= c 0) (branch-to (imm-target)))))

(definsn uxn jmi "lo:8 hi:8 01000000"
  (:asm "JMI") (:doc "Jump immediate")
  (branch-to (imm-target)))

(definsn uxn jsi "lo:8 hi:8 01100000"
  (:asm "JSI") (:doc "Jump to subroutine immediate: the address after the instruction to the return stack")
  (push-to 1 2 (wrap 16 (+ (insn-pc) 3)))
  (branch-to (imm-target)))

(definsn uxn lit "-------- x:8 10000000"
  (:asm "LIT") (:doc "Literal byte to the working stack")
  (push-to 0 1 x))

(definsn uxn lit2 "lo:8 hi:8 10100000"
  (:asm "LIT2") (:doc "Literal short to the working stack")
  (push-to 0 2 (logior (ash hi 8) lo)))

(definsn uxn litr "-------- x:8 11000000"
  (:asm "LITr") (:doc "Literal byte to the return stack")
  (push-to 1 1 x))

(definsn uxn lit2r "lo:8 hi:8 11100000"
  (:asm "LIT2r") (:doc "Literal short to the return stack")
  (push-to 1 2 (logior (ash hi 8) lo)))
