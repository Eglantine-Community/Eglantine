;;;; ic.lisp - two UNIVAC 1219s on an intercomputer link: A's channel 1 to B's channel 2 (evaluated and lowered to C).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; [PX3943] 1.6d.6 and Figure 1.6-4. A's channel 1 has its intercomputer
;;;; switch on. A sends an external function word (01234), which is B's
;;;; external interrupt on channel 2, then a buffer of three words, B's
;;;; input on channel 2. Each word waits in A's output register until B
;;;; acknowledges it (U1219-IC-LINK): A's resume designator, read by SKPNR.
;;;; B waits (WTFI); its external interrupt (entrance 0104) stores the code;
;;;; the end of its buffer, with the monitor bit, is its input monitor
;;;; interrupt (entrance 0164), which stops it. B's memory is at word 65536
;;;; of core's memory (MBASE), A's at 0.

(in-package :isa.u1219)

(defconstant +ic-org+ #o1000)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *ic-a*
    '((exf 1) (:word fa) (:word fa)
      (out 1) (:word (+ buf 2)) (:word buf)
      wt (skpoin 1) (jp wt)
      w2 (skpnr 1) (jp done) (jp w2)
      done (stop 1)
      end (jp end)
      fa (:word #o1234)
      buf (:word #o111) (:word #o222) (:word #o333)))
  (defparameter *ic-b*
    '((in 2) (:word (+ ib 2)) (:word (+ ib #o200000))
      l (wtfi) (jp l)
      ib (:word 0) (:word 0) (:word 0)
      code (:word 0) seen (:word 0)
      eis (:word 0) (ental #o105) (stral code) (entalk 1) (stral seen) (ijpei eis)
      ims (:word 0) (stop 1)
      end (jp end)))
  (defun ic-label (forms name) (cdr (assoc name (nth-value 1 (u1219-assemble forms +ic-org+))))))

(defvar *a* (make-u1219))
(defvar *b* (make-u1219 :mbase #x10000))
(declaim (type u1219 *a* *b*))

(defun ic-octal (v)
  (declare (type (unsigned-byte 32) v))
  (loop for i from 5 downto 0
        do (host-write-char (+ 48 (logand (ash v (* -3 i)) 7))))
  nil)

(defun ic-show (name v)
  (declare (type (unsigned-byte 32) v))
  (host-write-string " ")
  (host-write-string name)
  (host-write-string "=")
  (ic-octal v)
  nil)

(defmacro ic-setup ()
  `(progn
     (dotimes (a #o400) (u1219-set-word *a* a 0) (u1219-set-word *b* a 0))
     (u1219-load-image *a* (u1219-assemble *ic-a* +ic-org+))
     (u1219-load-image *b* (u1219-assemble *ic-b* +ic-org+))
     ;; B's entrance registers: RJP to its routines (y = u, bank 0)
     (u1219-set-word *b* #o104 ,(logior #o760000 (ic-label *ic-b* 'eis)))
     (u1219-set-word *b* #o164 ,(logior #o760000 (ic-label *ic-b* 'ims)))
     (u1219-set-console *a* 0 0 0 2 10)
     (u1219-set-keys *a* 1 0)
     (u1219-set-keys *b* 1 0)
     (u1219-start *a* +ic-org+)
     (u1219-start *b* +ic-org+)))

(defmacro ic-report ()
  `(progn
     (host-write-string "A:")
     (ic-show "P" (u1219-pc *a*))
     (ic-show "stop" (u1219-stop *a*))
     (ic-show "resume" (u1219-resume *a*))
     (ic-show "outam" (u1219-outam *a*))
     (host-write-string " ")
     (host-write-dec (u1219-us *a*))
     (host-write-string " us")
     (host-newline)
     (host-write-string "B:")
     (ic-show "P" (u1219-pc *b*))
     (ic-show "stop" (u1219-stop *b*))
     (ic-show "ib" (u1219-word *b* ,(ic-label *ic-b* 'ib)))
     (ic-show "ib1" (u1219-word *b* ,(+ 1 (ic-label *ic-b* 'ib))))
     (ic-show "ib2" (u1219-word *b* ,(+ 2 (ic-label *ic-b* 'ib))))
     (ic-show "code" (u1219-word *b* ,(ic-label *ic-b* 'code)))
     (ic-show "seen" (u1219-word *b* ,(ic-label *ic-b* 'seen)))
     (ic-show "eis" (u1219-word *b* ,(ic-label *ic-b* 'eis)))
     (ic-show "ims" (u1219-word *b* ,(ic-label *ic-b* 'ims)))
     (ic-show "065" (u1219-word *b* #o65))
     (host-write-string " ")
     (host-write-dec (u1219-us *b*))
     (host-write-string " us")
     (host-newline)
     (host-write-string "A's memory at B's addresses:")
     (ic-show "ib" (u1219-word *a* ,(ic-label *ic-b* 'ib)))
     (host-newline)))

(define-entry main "main" ()
  (ic-setup)
  (let ((n 0) (moved 0))
    (declare (type (unsigned-byte 32) n moved))
    (loop while (and (< n 200) (or (= (u1219-stop *a*) +stop-run+) (= (u1219-stop *b*) +stop-run+)))
          do (u1219-step *a*)
             (u1219-step *b*)
             (setq moved (+ moved (u1219-ic-link *a* 1 *b* 2)))
             (setq n (+ n 1)))
    (host-write-string "steps ")
    (host-write-dec n)
    (host-write-string ", words on the cable ")
    (host-write-dec moved)
    (host-newline))
  (ic-report))

#-ctil (main)
