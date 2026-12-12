;;;; ops.lisp - the F8 opcode table, typed from the 3850 data sheet's table 3, and DEFF8, an instruction for each model.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; No source gives these codes as data: the two manuals are scans
;;;; ([F3850DS] has no text layer, [F8GP77]'s OCR text has wrong digits in its
;;;; tables). So this table is typed from [F3850DS] table 3 "Instruction Cycle
;;;; Execution and Timing" (printed pages 15 to 19), and checked against
;;;; [F8GP77] appendix D "Instruction Summary". Each row:
;;;;
;;;;   (f8op NAME ENCODING CLOCKS &key TAKEN HOLD MODELS)
;;;;
;;;; ENCODING is the 24-bit instruction word, MSB first in DEFINSN's notation:
;;;; the opcode byte, then the second and third bytes. An instruction of one
;;;; or two bytes leaves the low bytes undecoded. The fields keep the manuals'
;;;; names where Lisp allows: r (a scratchpad operand, table 6-2 of
;;;; [F8GP77]), e (an octal digit), ii (a byte), aaaa (a 16-bit address), pp
;;;; (a port). The others: nib (LIS's 4-bit "a"), p (the short port "P"), tm
;;;; (a branch's test "t": T is Lisp's truth) and disp (the displacement
;;;; "ii" of a branch). PI and POP are Lisp's names: their rows are PI-AAAA
;;;; and POP-PC.
;;;;
;;;; CLOCKS is the time in clock periods: table 3 lists the cycles of each
;;;; instruction, "S for a short (four clock period) cycle or ... L for a long
;;;; (six clock period) cycle". TAKEN is the time of a branch that is taken,
;;;; or of INS and OUTS at the ports 4 to 15.
;;;; HOLD is T for the instructions with an "x" in the column "Interrupt": the
;;;; CPU does not acknowledge an interrupt at their end (OUTS has it only for
;;;; the ports 4 to 15: its body says so). MODELS, when given,
;;;; lists the models that have the row (the 3850 decodes every row; a model
;;;; without it is a chip set where the row has no effect, see XDC).
;;;;
;;;; The opcodes that no row has: 2D, 2E, 2F, A2, A3, B2, B3, and r = 15 in
;;;; 3r, 4r, 5r, Cr, Dr, Er, Fr. [F8GP77] table 6-2 gives r 0 to 14 only, and
;;;; table 3 gives the short ports 0, 1 and 4 to 15 only. They raise
;;;; :illegal (*our choice*: the sources do not say what the 3850 does).

(in-package :isa.f8)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defstruct (f8-op (:conc-name f8-op-)) name encoding bytes clocks taken hold models)

  (defvar *f8-ops* nil "every row, the last defined first")

  (defun f8-ops (&optional m)
    "every row in table order, or the rows that model M (a keyword) has"
    (remove-if-not (lambda (o) (or (null m) (null (f8-op-models o)) (member m (f8-op-models o))))
                   (reverse *f8-ops*)))

  (defun f8-op (name)
    (or (find name *f8-ops* :key #'f8-op-name) (error "F8: no row ~S in ops.lisp" name)))

  (defun f8-op-bits (enc)
    "the bits of ENCODING with the spaces removed and each field expanded to its width"
    (with-output-to-string (s)
      (dolist (tok (let ((out nil) (cur nil))
                     (loop for ch across enc
                           do (if (char= ch #\Space)
                                  (when cur (push (coerce (nreverse cur) 'string) out) (setq cur nil))
                                  (push ch cur)))
                     (when cur (push (coerce (nreverse cur) 'string) out))
                     (nreverse out)))
        (let ((colon (position #\: tok)))
          (if colon
              (dotimes (i (parse-integer tok :start (1+ colon))) (write-char #\f s))
              (write-string tok s))))))

  (defun f8-enc-bytes (enc)
    "1, 2 or 3: the bytes of ENCODING that are decoded (the undecoded ones are at the end)"
    (let* ((bits (f8-op-bits enc)) (n (length bits)))
      (unless (= n 24) (error "F8 encoding ~S has ~D bits, not 24" enc n))
      (cond ((every (lambda (ch) (char= ch #\-)) (subseq bits 8)) 1)
            ((every (lambda (ch) (char= ch #\-)) (subseq bits 16)) 2)
            (t 3)))))

(defmacro f8op (name encoding clocks &key taken hold models)
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (setq *f8-ops* (cons (make-f8-op :name ',name :encoding ,encoding :bytes (f8-enc-bytes ,encoding)
                                      :clocks ,clocks :taken ,taken :hold ,hold :models ',models)
                          (remove ',name *f8-ops* :key #'f8-op-name)))
     ',name))

;;; S = 4 clocks, L = 6 clocks ([F3850DS] "Cycle")

;; 00 to 11: moves between A, K, Q, H, DC0, PC0, PC1 and the ISAR
(f8op lr-a-ku  "00000000 ----------------" 4)
(f8op lr-a-kl  "00000001 ----------------" 4)
(f8op lr-a-qu  "00000010 ----------------" 4)
(f8op lr-a-ql  "00000011 ----------------" 4)
(f8op lr-ku-a  "00000100 ----------------" 4)
(f8op lr-kl-a  "00000101 ----------------" 4)
(f8op lr-qu-a  "00000110 ----------------" 4)
(f8op lr-ql-a  "00000111 ----------------" 4)
(f8op lr-k-p   "00001000 ----------------" 16)            ; L L S
(f8op lr-p-k   "00001001 ----------------" 16)
(f8op lr-a-is  "00001010 ----------------" 4)
(f8op lr-is-a  "00001011 ----------------" 4)
(f8op pk       "00001100 ----------------" 16 :hold t)    ; see the README, "Choices"
(f8op lr-p0-q  "00001101 ----------------" 16 :hold t)
(f8op lr-q-dc  "00001110 ----------------" 16)
(f8op lr-dc-q  "00001111 ----------------" 16)
(f8op lr-dc-h  "00010000 ----------------" 16)
(f8op lr-h-dc  "00010001 ----------------" 16)
;; 12 to 1F
(f8op sr1      "00010010 ----------------" 4)
(f8op sl1      "00010011 ----------------" 4)
(f8op sr4      "00010100 ----------------" 4)
(f8op sl4      "00010101 ----------------" 4)
(f8op lm       "00010110 ----------------" 10)            ; L S
(f8op st       "00010111 ----------------" 10)
(f8op com      "00011000 ----------------" 4)
(f8op lnk      "00011001 ----------------" 4)
(f8op di       "00011010 ----------------" 8)             ; S S
(f8op ei       "00011011 ----------------" 8 :hold t)
(f8op pop-pc   "00011100 ----------------" 8 :hold t)
(f8op lr-w-j   "00011101 ----------------" 8 :hold t)
(f8op lr-j-w   "00011110 ----------------" 4)
(f8op inc      "00011111 ----------------" 4)
;; 20 to 2C: immediates, long I/O, the 16-bit forms
(f8op li       "00100000 ii:8 --------" 10)
(f8op ni       "00100001 ii:8 --------" 10)
(f8op oi       "00100010 ii:8 --------" 10)
(f8op xi       "00100011 ii:8 --------" 10)
(f8op ai       "00100100 ii:8 --------" 10)
(f8op ci       "00100101 ii:8 --------" 10)
(f8op in       "00100110 pp:8 --------" 16)               ; L L S
(f8op out      "00100111 pp:8 --------" 16 :hold t)
(f8op pi-aaaa  "00101000 aaaa:16" 26 :hold t)             ; L S L L S
(f8op jmp      "00101001 aaaa:16" 22 :hold t)             ; L L L S
(f8op dci      "00101010 aaaa:16" 24)                     ; L S L S S
(f8op nop      "00101011 ----------------" 4)
(f8op xdc      "00101100 ----------------" 8)
;; 3r to 7a: the scratchpad, the ISAR, the short immediates
(f8op ds       "0011 r:4 ----------------" 6)             ; L
(f8op lr-a-r   "0100 r:4 ----------------" 4)
(f8op lr-r-a   "0101 r:4 ----------------" 4)
(f8op lisu     "01100 e:3 ----------------" 4)
(f8op lisl     "01101 e:3 ----------------" 4)
(f8op lis      "0111 nib:4 ----------------" 4)
;; 8t to 8F: branch on true, the memory group, ADC, BR7
(f8op bt       "10000 tm:3 disp:8 --------" 12 :taken 14)    ; S S S, or S L S
(f8op am       "10001000 ----------------" 10)
(f8op amd      "10001001 ----------------" 10)
(f8op nm       "10001010 ----------------" 10)
(f8op om       "10001011 ----------------" 10)
(f8op xm       "10001100 ----------------" 10)
(f8op cm       "10001101 ----------------" 10)
(f8op adc      "10001110 ----------------" 10)
(f8op br7      "10001111 disp:8 --------" 8 :taken 10)      ; S S, or L S
;; 9t: branch on false
(f8op bf       "1001 tm:4 disp:8 --------" 12 :taken 14)
;; Aa, Ba: the short I/O; 8 clocks for ports 0 and 1, 16 (L L S) for ports 4 to 15
(f8op ins      "1010 p:4 ----------------" 8 :taken 16)
(f8op outs     "1011 p:4 ----------------" 8 :taken 16)
;; Cr to Fr: the scratchpad ALU
(f8op as       "1100 r:4 ----------------" 4)
(f8op asd      "1101 r:4 ----------------" 8)
(f8op xs       "1110 r:4 ----------------" 4)
(f8op ns       "1111 r:4 ----------------" 4)

;; (f8-insn-length opcode): 1, 2 or 3, from the table
(defmacro define-f8-length ()
  (let ((two nil) (three nil))
    (dotimes (op 256)
      (let ((o (find-if (lambda (o) (let ((bits (f8-op-bits (f8-op-encoding o))))
                                      (loop for i below 8
                                            for ch = (char bits i)
                                            always (or (char= ch #\f)
                                                       (char= ch (if (logbitp (- 7 i) op) #\1 #\0))))))
                        *f8-ops*)))
        (when o
          (case (f8-op-bytes o)
            (2 (push op two))
            (3 (push op three))))))
    `(defun f8-insn-length (op)
       "the bytes of the instruction whose opcode is OP ([F3850DS] table 3)"
       (declare (type (unsigned-byte 8) op))
       (the (unsigned-byte 8)
            (case op
              (,(sort three #'<) 3)
              (,(sort two #'<) 2)
              (t 1))))))

(define-f8-length)

;; (deff8 NAME (:asm ...) (:doc ...) body): NAME's semantics, a DEFINSN of each model that has its row. A
;; row with HOLD gets (hold-interrupt) after BODY
(defmacro deff8 (name &rest options-and-body)
  (let* ((o (f8-op name))
         (opts (loop while (and (consp (car options-and-body)) (keywordp (caar options-and-body)))
                     collect (pop options-and-body))))
    `(progn
       ,@(loop for m in (f8-models)
               when (or (null (f8-op-models o)) (member m (f8-op-models o)))
                 collect `(definsn ,(f8-model-isa m) ,name ,(f8-op-encoding o) ,@opts
                            ,@options-and-body
                            ,@(when (f8-op-hold o) '((hold-interrupt)))))
       ',name)))
