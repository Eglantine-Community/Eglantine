;;;; cost.lisp - what a UNIVAC 1219 instruction takes: its execution time in microseconds, from ops.lisp's table.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [PX3943] Tables 1.2-2 to 1.2-15. A shift's time depends on k (ops.lisp,
;;;; :shift): its cost here is for k from 1 to 3, 4 microseconds, and the
;;;; caller that knows k adds 2 for each 4 (U1219-SHIFT-US). SF's depends
;;;; on the shifts that it makes: 4 is its least.

(in-package :isa.u1219)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun u1219-shift-us (k)
    "the time of a shift by K ([PX3943] Table 1.2-11 and its footnote)"
    (if (= k 0) 2 (+ 4 (* 2 (floor k 4)))))

  (defun u1219-insn-cost-units (name)
    (let ((tm (u1219-time-of name)))
      (case tm
        (:shift 4)
        (:sf 4)
        ((nil) (error "u1219-insn-cost-units: no instruction ~S" name))
        (t tm)))))
