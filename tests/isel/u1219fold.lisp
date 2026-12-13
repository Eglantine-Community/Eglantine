;;;; u1219fold.lisp - a right shift by a constant has a range, and core's (ones n) folds, on the UNIVAC 1219's words.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Two gaps of the cover that RV32I on the 1219 found (G7, G8). CONST-RANGE (tile.lisp) took a left shift by
;;;; a constant only, so the high half of a literal, (ash (ash imm20 12) -18), had no range and was no literal
;;;; word. SIMP (match.lisp) kept (ones n), so the 1219's one's complement add (OC-ADD, src/isa/u1219/ops.lisp)
;;;; did not unify with a guest's all-ones, a number. Each value is checked against the number computed here.

(in-package :isel)

(defun u1219fold-check (what got want)
  (format t "~A: ~S~%" what got)
  (unless (equal got want) (error "~A: ~S, not ~S" what got want)))

(let ((*field-widths* '((imm20 . 20) (k . 5))))
  ;; the 1219's high half of a 32-bit literal: bits 18 to 31 of imm20 << 12
  (u1219fold-check "range of (ash (ash imm20 12) -18)"
                   (multiple-value-list (const-range '(ash (ash imm20 12) -18)))
                   (list 0 (ash (ash (1- (ash 1 20)) 12) -18)))
  ;; a signed value shifted right: both ends round down
  (u1219fold-check "range of (ash (sext 32 x) -4)"
                   (multiple-value-list (const-range '(ash (sext 32 x) -4)))
                   (list (- (ash 1 27)) (1- (ash 1 27))))
  ;; a left shift as before
  (u1219fold-check "range of (ash k 3)" (multiple-value-list (const-range '(ash k 3))) (list 0 (* 31 8))))

(u1219fold-check "simp (ones 36)" (simp '(ones 36)) (1- (ash 1 36)))
(u1219fold-check "simp (ones 4 8)" (simp '(ones 4 8)) #xf00)
(u1219fold-check "simp (logxor y (ones 18))" (simp '(logxor y (ones 18))) '(logxor y 262143))

;; ADDALK, AL + the sign-extended constant u, as the 1219's OC-ADD writes it: its (ones 18) is a number
(let* ((isa 'isa.u1219::u1219)
       (effects (guest-effects isa (find-insn isa 'isa.u1219::addalk) nil))
       (expr (simp (cdr (first effects)))))
  (format t "addalk: ~D write, ~:[no (ones n) left~;(ones n) left~]~%" (length effects) (mentions-p expr '(ones)))
  (when (mentions-p expr '(ones)) (error "addalk: SIMP kept (ones n)")))
