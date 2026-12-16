;;;; aotlive.lisp - a function's liveness read from the C bitcode's description, and aotopt dropping a write no
;;;; path of its function reads (src/rec/aot.lisp, E3 on #214: #963, #965).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each instruction as the liveness reads it from its semantics (where it goes on, what it reads and writes),
;;;; then small functions through aotopt, each word after it with its live-in (the registers in it, or those it
;;;; lacks where it holds most). A copy that
;;;; both arms of a branch overwrite is dropped, and one whose register a loop writes again before reading it;
;;;; outside a function (no liveness) the copy stays, as it did when every register was live at a segment's end.
;;;; A compare whose 0 or 1 only the branch after it reads is dead past the branch (what fusing the two needs,
;;;; #965). At a call and a return, the bitcode's convention (src/core/abi.lisp, xcc) says what stays live (#964):
;;;; a copy into an argument register before a call stays, one into a register no argument is goes; a write
;;;; before a return goes unless it is the result; a jump through a register other than the link (a switch)
;;;; keeps every register.

(in-package :rec)

(aot-lv-describe)

(defun aotlive-run (name program &optional (fn t))
  "PROGRAM (cbc-assemble's) as the image's code, its blocks marked as an image's are (aot-mark-all), one function
   from its first word when FN, through aotopt: each word after it, an emptied one said, and its live-in: the
   registers in it where they are fewer than half, else those it lacks"
  (let ((words (isa.cbc::cbc-assemble program #x10000)))
    (setq *aot-base* #x10000 *aot-ncode* (length words) *aot-words* (length words) *aot-entry* #x10000
          *aot-nsyms* 0)
    (loop for w in words for i from 0 do (aot-put-word (+ +aot-load+ (* 8 i)) w))
    (aot-mark-all)
    (when fn (mem-write 8 +aot-mark+ (logior (mem-read 8 +aot-mark+) 4)))
    (setq *aot-opt-dropped* 0 *aot-opt-copied* 0)
    (aot-opt-all)
    (format t "~A: ~D copied, ~D dropped~%" name *aot-opt-copied* *aot-opt-dropped*)
    (loop for w in words for i from 0
          do (let ((live (and fn (loop for r below 256 when (logbitp (logand r 63) (aot-live-in i (ash r -6)))
                                       collect r))))
               (format t "  ~A~A~:[~;; ~:[dead~{ r~D~}~;live~{ r~D~}~]~]~%"
                       (isa-listing 'isa.cbc::cbc (aot-word (+ +aot-load+ (* 8 i))))
                       (if (logtest 8 (mem-read 8 (+ +aot-mark+ i))) " (emptied)" "")
                       fn (< (length live) 128)
                       (if (< (length live) 128)
                           live
                           (loop for r below 256 unless (member r live) collect r)))))))

(aotlive-run "a copy both arms overwrite"
             '((add64 3 1 2) (zext64 4 3) (bnz 1 l) (li 4 5) (br m) l (li 4 6) m (add64 0 4 3) (jr 254)))
(aotlive-run "the same outside a function"
             '((add64 3 1 2) (zext64 4 3) (bnz 1 l) (li 4 5) (br m) l (li 4 6) m (add64 0 4 3) (jr 254)) nil)
(aotlive-run "a copy a loop writes again"
             '((li 3 0) top (add64 3 3 1) (zext64 5 3) (bnz 2 top) (li 5 0) (jr 254)))
(aotlive-run "a copy into an argument before a call"
             '((add64 3 1 2) (zext64 4 3) (call f) (li 4 0) (jr 254) f (jr 254)))
(aotlive-run "a copy into no argument before a call"
             '((add64 20 1 2) (zext64 21 20) (call f) (li 21 0) (jr 254) f (jr 254)))
(aotlive-run "writes before a return"
             '((add64 0 1 2) (add64 20 1 2) (jr 254)))
(aotlive-run "writes before a jump through another register"
             '((add64 0 1 2) (add64 20 1 2) (jr 5)))
(aotlive-run "a compare only its branch reads"
             '((ltu64 3 1 2) (bnz 3 l) (li 3 0) (jr 254) l (li 3 1) (jr 254)))
