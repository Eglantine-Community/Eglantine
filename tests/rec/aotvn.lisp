;;;; aotvn.lisp - aotopt's value numbering read from the C bitcode's description (src/rec/aot.lisp, #1300).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each instruction as the pass reads it from its semantics (a value, a store or neither, its sources, its
;;;; operation), then small segments through the pass, each word after it. What a list of opcode numbers got
;;;; wrong or missed: the floating-point instructions are values (they neither raise nor record an exception),
;;;; so a product computed twice is a copy the second time; sext64 means its source register, a copy as zext64
;;;; is; a word with add's opcode and a bit of its zero fields set is no instruction (it raises :illegal), which
;;;; the opcode alone read as add64 and dropped as a dead write. And what it held by hand, now from the
;;;; description: addi with 0 a copy, a load after a store of its width and address reading the stored
;;;; register (by zext32's operation), a dead write dropped, a division and an atomic load (its memory order)
;;;; ending a segment.

(in-package :rec)

(aot-vn-describe)

(defun aotvn-run (name program)
  "PROGRAM (cbc-assemble's) as the image's code, its segments through the pass: each word after it, an emptied one
   said"
  (let ((words (isa.cbc::cbc-assemble program #x10000)))
    (setq *aot-base* #x10000 *aot-ncode* (length words) *aot-words* (length words))
    (loop for w in words for i from 0
          do (aot-put-word (+ +aot-load+ (* 8 i)) w)
             (mem-write 8 (+ +aot-mark+ i) 0))
    (setq *aot-opt-dropped* 0 *aot-opt-copied* 0)
    (aot-opt-all)
    (format t "~A: ~D copied, ~D dropped~%" name *aot-opt-copied* *aot-opt-dropped*)
    (loop for w in words for i from 0
          do (format t "  ~A~A~%" (isa-listing 'isa.cbc::cbc (aot-word (+ +aot-load+ (* 8 i))))
                     (if (logtest 8 (mem-read 8 (+ +aot-mark+ i))) " (emptied)" "")))))

(aotvn-run "a product twice" '((fmul64 3 1 2) (fmul64 4 1 2) (fadd64 5 3 4)))
(aotvn-run "sext64, a copy" '((sext64 3 1) (add64 4 3 2)))
(aotvn-run "addi 0, a copy; addi 8 not" '((addi 3 1 0) (addi 4 1 8) (add64 5 3 4)))
(aotvn-run "a load after a store" '((st32 2 0 1) (zext32 3 2) (ld32 4 0 1) (add64 5 4 4)))
(aotvn-run "a load after a store elsewhere" '((st32 2 4 1) (ld32 4 0 1) (ld32 5 0 1)))
(aotvn-run "a dead write" '((add64 3 1 2) (add64 3 1 1) (sub64 4 3 2)))
(aotvn-run "a word of no instruction ends a segment" '((add64 5 1 2) #x0130010300010002 (add64 3 1 1)))
(aotvn-run "a division ends a segment" '((mul64 3 1 2) (divu64 4 1 2) (mul64 5 1 2)))
(aotvn-run "an acquire load ends a segment" '((lda64 3 1) (lda64 4 1) (ld64 5 0 1) (ld64 6 0 1)))
