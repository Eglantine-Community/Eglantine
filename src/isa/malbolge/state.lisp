;;;; state.lisp - Malbolge's state: A, C and D, the memory of cells, the exceptions, the I/O calls.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [MBSPEC] "Environment": "there are three registers. A is the
;;;; accumulator ... C is the code pointer ... D is the data pointer ... All
;;;; registers begin with the value 0." C is the pc of core's DEFCONTROL; A
;;;; and D are registers (DEFREGS). One struct serves both models.
;;;;
;;;; The memory. A cell holds one word, kept in core's wide space (DEFMEM
;;;; :space 39) as 8 bytes, the value plus 1: a 0 there is a cell that
;;;; nothing wrote. The cell of address V:
;;;;
;;;;   classic  cell V, V < 59049. The loader writes all of them ([MBSPEC]:
;;;;            "Cells which are not initialized are set by performing op on
;;;;            the previous two cells repetitively").
;;;;   unshack  cell (mb-zigzag 40 V) (trit.lisp), which must be below
;;;;            +MB-CELLS+ (2^36, the 2^39 bytes of the space), else the run
;;;;            stops with +exc-limit+. A cell that nothing wrote holds the
;;;;            fill of its class mod 6 (MALBOLGE-FILL): [ESO-MU],
;;;;            "Initialization", "the memory after the program is filled by
;;;;            an iterative procedure, which repeats the values every 6
;;;;            cells", and [UNSHK]'s restArray, the six values in the order
;;;;            of the classes.
;;;;
;;;; A machine reserves the space once, before it loads a program:
;;;; (host-wmem-reserve 39).
;;;;
;;;; I/O are call effects (core's DEFCALL): (malbolge-in cpu), a character or
;;;; -1 at the end of the input, (malbolge-out cpu code) and
;;;; (malbolge-end cpu), the end of the output (Unshackled's ...22). They call
;;;; MALBOLGE-INPUT, MALBOLGE-OUTPUT and MALBOLGE-OUTPUT-END, which a machine
;;;; defines again: here the output goes to the console and there is no input.

(in-package :isa.malbolge)

(defstruct (malbolge (:conc-name malbolge-))
  (a 0 :type (unsigned-byte 64))        ; the accumulator
  (c 0 :type (unsigned-byte 64))        ; the code pointer: the instruction being executed
  (npc 0 :type (unsigned-byte 64))      ; the next C (each body writes it)
  (d 0 :type (unsigned-byte 64))        ; the data pointer
  (exc 0 :type (unsigned-byte 8))       ; a pending exception, polled by the run loop
  (bad 0 :type (unsigned-byte 64))      ; the address of the exception
  (rot 10 :type (unsigned-byte 8))      ; unshack: the rotation width ([ESO-MU], "Rotation width")
  (closed 0 :type (unsigned-byte 8))    ; unshack: 1 after the output of ...22, the end of the output
  (pos 0 :type (unsigned-byte 64))      ; the loader: the cells loaded
  (p1 0 :type (unsigned-byte 64))       ; the loader: the last value loaded
  (p2 0 :type (unsigned-byte 64))       ; the loader: the one before it
  (fill (make-array 6 :element-type '(unsigned-byte 64) :initial-element 0)
   :type (simple-array (unsigned-byte 64) (6))))

;;; pending exceptions (malbolge-exc)
(defconstant +exc-none+ 0)
(defconstant +exc-halt+ 1)     ; v, or (classic) a value at C that is not graphic ASCII ([MBSPEC] "Commands")
(defconstant +exc-illegal+ 2)  ; unshack: a value at C that is not 33 .. 126 ([UNSHK] hangs: *our choice*)
(defconstant +exc-crypt+ 3)    ; the value at C after an instruction is not 33 .. 126: no encryption for it
(defconstant +exc-limit+ 4)    ; unshack: a value, the rotation width or an address past the build's bound
(defconstant +exc-io+ 5)       ; unshack: the output of a reserved value, or of a character after the end

;;; the loader's results (exec.lisp, M-load-char and M-load-end)
(defconstant +load-ok+ 0)
(defconstant +load-invalid+ 1) ; a graphic character that is not an operation where it is, or a code too large
(defconstant +load-long+ 2)    ; more cells than the memory has
(defconstant +load-short+ 3)   ; fewer than two cells: the fill has no two cells to start from

(defconstant +mb-cells+ #x1000000000) ; 2^36 cells of 8 bytes: the wide space of 2^39 bytes

(defexceptions malbolge :place (malbolge-exc cpu)
  :record ((:address (malbolge-bad cpu) 64))
  :kinds ((:halt +exc-halt+) (:illegal +exc-illegal+) (:crypt +exc-crypt+) (:limit +exc-limit+)
          (:io +exc-io+)))
(defregs malbolge
  (a :width 64 :slot malbolge-a)
  (d :width 64 :slot malbolge-d))
(defcontrol malbolge :pc (malbolge-c cpu) :npc (malbolge-npc cpu) :addr-width 64 :insn-bytes 1 :rel-base :pc)
(defmem malbolge :order :le :addr-width 64 :space 39)

;;; ---- cells ------------------------------------------------------------------------------

(defun malbolge-cell-get (cpu idx class)
  "the value of cell IDX, whose address has CLASS (mb-class): the fill of the class mod 6 if nothing wrote it"
  (declare (type malbolge cpu) (type (unsigned-byte 64) idx) (type (unsigned-byte 16) class))
  (let ((s (with-isa (malbolge) (mem 64 (* 8 (ldb (byte 36 0) idx))))))
    (declare (type (unsigned-byte 64) s))
    (if (= s 0)
        (aref (malbolge-fill cpu) (mod class 6))
        (- s 1))))

(defun malbolge-cell-put (idx v)
  "V into cell IDX"
  (declare (type (unsigned-byte 64) idx v))
  (with-isa (malbolge) (set-mem 64 (* 8 (ldb (byte 36 0) idx)) (wrap 64 (+ v 1))))
  nil)

;; in a body or a function of the model in scope: the cell of address V, whether it is in the memory,
;; its value, a write
(defmacro cell-index (v)
  `(model-case (:classic ,v) (:unshack (ldb (byte 64 0) (mb-zigzag (model-value :trits) ,v)))))

(defmacro index-ok (v)
  `(model-case (:classic t) (:unshack (< (mb-zigzag (model-value :trits) ,v) +mb-cells+))))

(defmacro cell (v)
  `(malbolge-cell-get cpu (cell-index ,v) (mb-class (model-value :trits) ,v)))

(defmacro set-cell (v x)
  `(malbolge-cell-put (cell-index ,v) ,x))

;;; ---- I/O -------------------------------------------------------------------------------

;; a machine defines them again
(declaim (notinline malbolge-output malbolge-input malbolge-output-end))

(defun malbolge-output (cpu code)
  "the character CODE out: the reference writes it to the console"
  (declare (type malbolge cpu) (type (unsigned-byte 32) code) (ignore cpu))
  (host-write-char code)
  nil)

(defun malbolge-output-end (cpu)
  "the end of the output (Unshackled's ...22: [UNSHK] closes stdout): the reference does nothing"
  (declare (type malbolge cpu) (ignore cpu))
  nil)

(defun malbolge-input (cpu)
  "the next character in, or -1 at the end of the input: the reference has none"
  (declare (type malbolge cpu) (ignore cpu))
  (the (signed-byte 32) -1))

(defcall malbolge-out (cpu malbolge) ((code u32)) nil
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "A character to the output")
  (malbolge-output cpu code))

(defcall malbolge-end (cpu malbolge) () nil
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "The end of the output")
  (malbolge-output-end cpu))

(defcall malbolge-in (cpu malbolge) () s32
  (:memory nil :channels nil :blocking nil :registers nil :flags nil :end-block nil
   :doc "A character from the input, or -1 at its end")
  (malbolge-input cpu))
