;;;; state.lisp - brainfuck's state: the pc, the data pointer, the program, its bracket table and the tape.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [ESO-BF] "Language overview": "an array of memory cells, each initially
;;;; set to zero ... There is a pointer, initially pointing to the first
;;;; memory cell." The program is its bytes; the pc is a byte's index in it,
;;;; and the program ends when the pc reaches its length.
;;;;
;;;; In core's flat memory (DEFMEM), little-endian:
;;;;
;;;;   +BF-CODE+    the program's bytes, at most +BF-CODE-MAX+ of them
;;;;   +BF-MATCH+   for each [ and ], the index of its matching bracket, a
;;;;                u32 (the loader's table, exec.lisp)
;;;;   +BF-STACK+   the loader's stack of open brackets
;;;;   +BF-TAPE+    the tape: cell N at +BF-TAPE+ + N * cell/8
;;;;
;;;; I/O are call effects (core's DEFCALL): (bf-in cpu), a byte or -1 at the
;;;; end of the input, and (bf-out cpu v). They call BF-INPUT and BF-OUTPUT,
;;;; which a machine defines again: here the output goes to the console and
;;;; there is no input.

(in-package :isa.bf)

(defstruct (bf (:conc-name bf-))
  (pc 0 :type (unsigned-byte 32))       ; the command being executed: an index in the program
  (npc 0 :type (unsigned-byte 32))      ; the next one
  (ptr 0 :type (unsigned-byte 32))      ; the data pointer: a cell's index
  (len 0 :type (unsigned-byte 32))      ; the program's length in bytes
  (exc 0 :type (unsigned-byte 8))       ; a pending exception, polled by the run loop
  (bad 0 :type (unsigned-byte 32))      ; the cell index of an address error
  (stop 0 :type (unsigned-byte 8)))     ; the loader: 1 once a byte ended the program (:load-end)

;;; pending exceptions (bf-exc)
(defconstant +exc-none+ 0)
(defconstant +exc-halt+ 1)              ; the pc is at the end of the program: it ended
(defconstant +exc-address+ 2)           ; a move of the pointer off the tape

;;; the loader's results (exec.lisp)
(defconstant +load-ok+ 0)
(defconstant +load-long+ 1)             ; more bytes than +BF-CODE-MAX+
(defconstant +load-unbalanced+ 2)       ; a [ without its ], or a ] without its [

(defconstant +bf-code-max+ #x100000)    ; 1 MiB of program: *our choice*
(defconstant +bf-code+ #x00000000)
(defconstant +bf-match+ #x01000000)
(defconstant +bf-stack+ #x02000000)
(defconstant +bf-tape+ #x10000000)

(defexceptions bf :place (bf-exc cpu)
  :record ((:address (bf-bad cpu) 32))
  :kinds ((:breakpoint +exc-halt+)
          (:address-error (:load +exc-address+) (:store +exc-address+))))
(defregs bf (ptr :width 32 :slot bf-ptr))
(defcontrol bf :pc (bf-pc cpu) :npc (bf-npc cpu) :addr-width 32 :insn-bytes 1 :rel-base :pc)
(defmem bf :order :le :addr-width 32)

;; the program's byte at index I, and the matching bracket of the bracket at I (outside an instruction)
(defmacro bf-code-byte (i) `(with-isa (bf) (mem 8 (+ +bf-code+ ,i))))
(defmacro bf-match-of (i) `(with-isa (bf) (mem 32 (+ +bf-match+ (* 4 ,i)))))

;; in a body, with the model in scope: the cell under the pointer, and a write of it
(defmacro cell-at (n &environment env)
  (let ((w (static-value '(model-value :cell) env)))
    `(mem ,w (+ +bf-tape+ (* ,(floor w 8) ,n)))))
(defmacro set-cell-at (n v &environment env)
  (let ((w (static-value '(model-value :cell) env)))
    `(set-mem ,w (+ +bf-tape+ (* ,(floor w 8) ,n)) ,v)))

;;; ---- I/O -------------------------------------------------------------------------------

(declaim (notinline bf-output bf-input))

(defun bf-output (cpu v)
  "the byte V out: the reference writes it to the console"
  (declare (type bf cpu) (type (unsigned-byte 8) v) (ignore cpu))
  (host-write-char v)
  nil)

(defun bf-input (cpu)
  "the next byte in, or -1 at the end of the input: the reference has none"
  (declare (type bf cpu) (ignore cpu))
  (the (signed-byte 32) -1))

(defcall bf-out (cpu bf) ((v u8)) nil
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "A byte to the output")
  (bf-output cpu v))

(defcall bf-in (cpu bf) () s32
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "A byte from the input, or -1 at its end")
  (bf-input cpu))
