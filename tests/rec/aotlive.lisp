;;;; aotlive.lisp - a function's liveness read from the C bitcode's description, and aotopt dropping a write no
;;;; path of its function reads (src/rec/aot.lisp, E3 on #214: #963, #965).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each instruction as the liveness reads it from its semantics (where it goes on, what it reads and writes),
;;;; then small functions through aotopt, each word after it with the registers its live-in lacks. A copy that
;;;; both arms of a branch overwrite is dropped, and one whose register a loop writes again before reading it;
;;;; outside a function (no liveness) and before a call (every register live: the callee may read them) the
;;;; copy stays, as it did when every register was live at a segment's end. A compare whose 0 or 1 only the
;;;; branch after it reads is dead past the branch (what fusing the two needs, #965).

(in-package :rec)

(aot-lv-describe)

(defun aotlive-run (name program &optional (fn t))
  "PROGRAM (cbc-assemble's) as the image's code, its blocks marked as an image's are (aot-mark-all), one function
   from its first word when FN, through aotopt: each word after it, an emptied one said, and the registers its
   live-in lacks"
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
          do (format t "  ~A~A~@[; dead~{ r~D~}~]~%" (isa-listing 'isa.cbc::cbc (aot-word (+ +aot-load+ (* 8 i))))
                     (if (logtest 8 (mem-read 8 (+ +aot-mark+ i))) " (emptied)" "")
                     (and fn (loop for r below 256 unless (logbitp (logand r 63) (aot-live-in i (ash r -6)))
                                   collect r))))))

(aotlive-run "a copy both arms overwrite"
             '((add64 3 1 2) (zext64 4 3) (bnz 1 l) (li 4 5) (br m) l (li 4 6) m (add64 0 4 3) (jr 254)))
(aotlive-run "the same outside a function"
             '((add64 3 1 2) (zext64 4 3) (bnz 1 l) (li 4 5) (br m) l (li 4 6) m (add64 0 4 3) (jr 254)) nil)
(aotlive-run "a copy a loop writes again"
             '((li 3 0) top (add64 3 3 1) (zext64 5 3) (bnz 2 top) (li 5 0) (jr 254)))
(aotlive-run "a copy before a call"
             '((add64 3 1 2) (zext64 4 3) (call f) (li 4 0) (jr 254) f (jr 254)))
(aotlive-run "a compare only its branch reads"
             '((ltu64 3 1 2) (bnz 3 l) (li 3 0) (jr 254) l (li 3 1) (jr 254)))
