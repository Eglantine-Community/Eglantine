;;;; sem.lisp - brainfuck's eight commands, for each model: > < + - . , [ ].
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [BF2] (Müller's readme): "+ Increases element under pointer, -
;;;; Decrases element under pointer, > Increases pointer, < Decreases
;;;; pointer, [ Starts loop, flag under pointer, ] Indicates end of loop, .
;;;; Outputs ASCII code under pointer, , Reads char and stores ASCII under
;;;; ptr". [ESO-BF] "Language overview": "[ Jump past the matching ] if the
;;;; cell at the pointer is 0; ] Jump back to the matching [ if the cell at
;;;; the pointer is nonzero"; "All characters other than ><+-.,[] should be
;;;; considered comments and ignored".
;;;;
;;;; The word of the decoder is the program's byte at the pc; each command is
;;;; its ASCII code. Every other byte is a comment: the executor's :illegal
;;;; (exec.lisp) goes on to the next byte. The matching bracket comes from
;;;; the loader's table (exec.lisp), made from the program by the nesting of
;;;; its brackets. ] goes to the command after its [ (the [ would test the
;;;; same cell, which is not 0, and go on: the same state, one step less).
;;;;
;;;; The cell's width, the tape's length and the end of the input are the
;;;; model's (model.lisp). . writes the low 8 bits of the cell (*our choice*
;;;; for cells wider than 8 bits: [ESO-BF] "Outputs the character
;;;; signified by the cell"). , stores the byte read.

(in-package :isa.bf)

(defmacro bf-op (op &environment env)
  (ecase op
    (:right `(let ((p (+ (reg ptr) 1)))
               (if (>= p (model-value :cells))
                   (raise :address-error :address p :access :load)
                   (set-reg ptr p))))
    (:left `(if (= (reg ptr) 0)
                (raise :address-error :address #xFFFFFFFF :access :load)
                (set-reg ptr (- (reg ptr) 1))))
    (:inc `(set-cell-at (reg ptr) (wrap (model-value :cell) (+ (cell-at (reg ptr)) 1))))
    (:dec `(set-cell-at (reg ptr) (wrap (model-value :cell) (- (cell-at (reg ptr)) 1))))
    (:out `(bf-out cpu (ldb (byte 8 0) (cell-at (reg ptr)))))
    (:in `(let ((x (bf-in cpu)))
            (declare (type (signed-byte 32) x))
            (if (>= x 0)
                (set-cell-at (reg ptr) (ldb (byte 8 0) x))
                ,(ecase (static-value '(model-value :eof) env)
                   (:keep nil)
                   (:zero '(set-cell-at (reg ptr) 0))
                   (:minus-one '(set-cell-at (reg ptr) (wrap (model-value :cell) -1)))))))
    (:open `(when (= (cell-at (reg ptr)) 0)
              (branch-to (+ (mem 32 (+ +bf-match+ (* 4 (insn-pc)))) 1))))
    (:close `(unless (= (cell-at (reg ptr)) 0)
               (branch-to (+ (mem 32 (+ +bf-match+ (* 4 (insn-pc)))) 1))))))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *bf-commands* '((#\> . :right) (#\< . :left) (#\+ . :inc) (#\- . :dec) (#\. . :out)
                                (#\, . :in) (#\[ . :open) (#\] . :close))))

;; the eight commands, once for each model of the build
(defmacro defbf ()
  `(progn
     ,@(loop for m in (bf-models)
             append (loop for (ch . op) in *bf-commands*
                          collect `(definsn ,(bf-model-isa m) ,(intern (format nil "CMD-~A" op))
                                     ,(format nil "~8,'0B" (char-code ch))
                                     (:asm ,(string ch))
                                     (:doc ,(format nil "brainfuck ~A (~(~A~))" ch op))
                                     (bf-op ,op))))))

(defbf)
