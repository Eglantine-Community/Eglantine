;;;; state.lisp - SUBLEQ's state: the pc, the pending exception, the cells in memory, the I/O calls.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; SUBLEQ has no registers: its state is the pc and the memory
;;;; ([ESO-SUBLEQ], [MK2011] section 2). The pc is a cell's address (a word
;;;; index, not a byte address), kept as the word's bits, zero-extended: a
;;;; pc with the word's top bit set is negative, the halt (model.lisp). One
;;;; struct serves every model (model.lisp); the word width is the model's.
;;;;
;;;; The cells are in core's flat memory from +SQ-BASE+, cell N at byte
;;;; +SQ-BASE+ + N * word/8, little-endian (core's DEFMEM). The bytes below
;;;; +SQ-BASE+ are the machine's (src/sys/subleq: the paths of its files).
;;;;
;;;; In a body, with the model in scope:
;;;;
;;;;   (word-bits)          the model's word width, a constant
;;;;   (cell a)             the cell at address A (A < :mem-words), its W bits
;;;;   (set-cell a v)       V's low W bits into it
;;;;   (cell-ok-p a)        is A, an address as W bits, a cell of the memory?
;;;;   (negative-p v)       is V, W bits, negative as a word?
;;;;
;;;; I/O are call effects (core's DEFCALL): (subleq-in cpu), a byte or -1 at
;;;; the end of the input, and (subleq-out cpu v). They call SUBLEQ-INPUT and
;;;; SUBLEQ-OUTPUT, which a machine defines again (src/sys/subleq/main.lisp):
;;;; here, the reference writes the byte to the console and has no input.

(in-package :isa.subleq)

(defstruct (subleq (:conc-name subleq-))
  (pc 0 :type (unsigned-byte 64))       ; the instruction being executed: a cell's address
  (npc 0 :type (unsigned-byte 64))      ; the next one (a taken branch writes it)
  (exc 0 :type (unsigned-byte 8))       ; a pending exception, polled by the run loop
  (bad 0 :type (unsigned-byte 64)))     ; the address of an address error

;;; pending exceptions (subleq-exc)
(defconstant +exc-none+ 0)
(defconstant +exc-halt+ 1)              ; the pc is negative: the program halted ([MK2011] section 2)
(defconstant +exc-address+ 2)           ; an operand or a fetch outside the memory

(defconstant +sq-base+ #x10000000)      ; cell 0 in the flat memory

(defexceptions subleq :place (subleq-exc cpu)
  :record ((:address (subleq-bad cpu) 64))
  :kinds ((:breakpoint +exc-halt+)
          (:address-error (:fetch +exc-address+) (:load +exc-address+) (:store +exc-address+))))
;; no register: the memory is the whole state (an empty declaration, which isel's readers ask for)
(defregs subleq)
(defcontrol subleq :pc (subleq-pc cpu) :npc (subleq-npc cpu) :addr-width 64 :insn-bytes 3 :rel-base :pc)
(defmem subleq :order :le :addr-width 32)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun env-word (env form)
    "the word width of the model in scope"
    (declare (ignore form))
    (static-value '(model-value :word) env)))

(defmacro word-bits (&environment env) (env-word env '(word-bits)))

(defmacro cell (a &environment env)
  (let ((w (env-word env '(cell))))
    `(mem ,w (+ +sq-base+ (* ,(floor w 8) ,a)))))

(defmacro set-cell (a v &environment env)
  (let ((w (env-word env '(set-cell))))
    `(set-mem ,w (+ +sq-base+ (* ,(floor w 8) ,a)) ,v)))

(defmacro cell-ok-p (a)
  `(< ,a (model-value :mem-words)))

(defmacro negative-p (v &environment env)
  `(logbitp ,(1- (env-word env '(negative-p))) ,v))

;; the cell at address A of a model's memory, for code outside an instruction (loaders, tests): W bits
(defmacro subleq-word (w a) `(with-isa (subleq) (mem ,w (+ +sq-base+ (* ,(floor w 8) ,a)))))
(defmacro subleq-set-word (w a v) `(with-isa (subleq) (set-mem ,w (+ +sq-base+ (* ,(floor w 8) ,a)) ,v)))

;;; ---- I/O -------------------------------------------------------------------------------

;; a machine defines them again (src/sys/subleq/main.lisp)
(declaim (notinline subleq-output subleq-input))

(defun subleq-output (cpu v)
  "the byte V out: the reference writes it to the console"
  (declare (type subleq cpu) (type (unsigned-byte 8) v) (ignore cpu))
  (host-write-char v)
  nil)

(defun subleq-input (cpu)
  "the next byte in, or -1 at the end of the input: the reference has none"
  (declare (type subleq cpu) (ignore cpu))
  (the (signed-byte 32) -1))

(defcall subleq-out (cpu subleq) ((v u8)) nil
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "A byte to the output (the I/O convention of the model, model.lisp)")
  (subleq-output cpu v))

;; the main memory: the machine's SUBLEQ-INPUT reads its byte from a file into the memory below +SQ-BASE+
;; (HOST-FILE-READ) and back from there. The reference touches none, but the declaration is every machine's
(defcall subleq-in (cpu subleq) () s32
  (:memory (:read (:mem) :write (:mem)) :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "A byte from the input, or -1 at its end")
  (subleq-input cpu))
