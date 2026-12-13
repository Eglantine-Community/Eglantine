;;;; prog.lisp - a UNIVAC 1219 program, assembled by u1219-assemble, run to its STOP (evaluated and lowered to C).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The sum 100 + 99 + ... + 1 by BJP (5050); times -3 (MULAL); the ADDA of
;;;; [PX3943] Table 1.2-9 and a SUBA; a DIVA; shifts; the logical codes;
;;;; compares and jumps; an ISK loop, a BSK loop, ENTBKB and JPB; RJP and
;;;; IRJP subroutines; STRADR; the decimal digits of the sum by DIVA, and
;;;; "S=5050" CR LF printed by EXF and OUT on the teletype. STOP 1 ends it.
;;;; Only codes that [U1219-SE]'s emulator runs, and no case where it and
;;;; [PX3943] differ (README.md): the same words run there give the same
;;;; memory and the same time (README.md, "Checked against the oracle").

(in-package :isa.u1219)

(defconstant +org+ #o1000)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *forms*
    '((enticr 0) (entsr 0)
      (entbk 100) (entalk 0)
      sum-loop (strb tmp) (addal tmp) (bjp sum-loop)
      (stral sum)
      (mulal m3) (stral prod) (strau (+ prod 1))
      (ental a20) (entau (+ a20 1)) (adda y20) (stral r20) (strau (+ r20 1))
      (suba y22) (stral r22) (strau (+ r22 1))
      (ental prod) (entau (+ prod 1)) (diva seven) (stral q) (strau r)
      (ental pat) (entau (+ pat 1)) (rsha 5) (lshal 7) (rshau 3) (lsha 13) (rshal 17)
      (stral sh) (strau (+ sh 1))
      (entau mask) (ental l1) (slsu l2) (slset l3) (slcl l4) (slcp l5) (cpal) (stral lg) (cpau) (strau (+ lg 1))
      (entau rnd-u) (ental rnd-l) (rnd) (stral rn)
      (ental m3) (addal seven) (subal sum) (addalk -100) (stral ar)
      ;; compares: 5050 < 5051, 5050 > 5049, 5050 = 5050, then AU zero or not with no compare
      (ental sum) (cmal s1) (jpalng c1) (jp bad)
      c1 (cmal s0) (jpalp c2) (jp bad)
      c2 (cmal sum) (jpalnz bad) (cmal s1) (jpalz bad)
      (entau zero) (jpauz c3) (jp bad)
      c3 (entau minus) (jpaung c4) (jp bad)
      c4 (jpaup bad)
      ;; ISK: 4 passes; BSK: B up to 5; ENTBKB and JPB
      (entalk 0)
      isk-loop (addalk 1) (isk cnt) (jp isk-loop) (stral isr)
      (entbk 0)
      bsk-loop (bsk five) (jp bsk-loop) (strb bsr)
      (entbk 2) (entbkb -1) (jpb jt)
      jt (jp bad) (strb jbr)
      ;; subroutines
      (entalk 1) (rjp sub) (irjp subp) (stral sbr)
      (ental adrv) (stradr adrw)
      ;; the digits of the sum, last first, from B = 3 down to 0
      (ental sum) (stral val) (entbk 3)
      dig-loop (entau zero) (ental val) (diva ten) (stral val) (strau dig) (ental dig) (addalk 48) (stralb digits)
      (bjp dig-loop)
      (exf 0) (:word fn) (:word fn)
      (out 0) (:word msg-end) (:word msg)
      (stop 1)
      end (jp end)
      bad (entalk -1) (stral badw) (jp end)
      sub (:word 0) (addalk 6) (ijp sub)
      sub2 (:word 0) (addalk 7) (ijp sub2)
      subp (:word sub2)
      ;; data
      tmp (:word 0) sum (:word 0) m3 (:word -3) seven (:word 7) ten (:word 10) zero (:word 0) minus (:word -9)
      s0 (:word 5049) s1 (:word 5051) cnt (:word 3) five (:word 5)
      (:even) prod (:word 0) (:word 0)
      a20 (:word #o430145) (:word #o201007)
      y20 (:word #o351123) (:word #o077430)
      y22 (:word #o012345) (:word #o000077)
      r20 (:word 0) (:word 0) r22 (:word 0) (:word 0)
      q (:word 0) r (:word 0)
      pat (:word #o123456) (:word #o654321) sh (:word 0) (:word 0)
      mask (:word #o007777) l1 (:word #o666666) l2 (:word #o123451) l3 (:word #o100100) l4 (:word #o707070)
      l5 (:word #o070007) lg (:word 0) (:word 0)
      rnd-u (:word #o777772) rnd-l (:word #o400000) rn (:word 0)
      ar (:word 0) isr (:word 0) bsr (:word 0) jbr (:word 0) sbr (:word 0)
      adrv (:word #o742504) adrw (:word #o567777) badw (:word 0)
      val (:word 0) dig (:word 0)
      fn (:word 11)
      msg (:text "S=") digits (:word 0) (:word 0) (:word 0) (:word 0) (:word 13) msg-end (:word 10))))

(defmacro program-end () (+ +org+ (length (u1219-assemble *forms* +org+))))

(defvar *cpu* (make-u1219))
(declaim (type u1219 *cpu*))

(defun octal (v)
  (declare (type (unsigned-byte 32) v))
  (loop for i from 5 downto 0
        do (host-write-char (+ 48 (logand (ash v (* -3 i)) 7))))
  nil)

(define-entry main "main" ()
  (dotimes (a #o200) (u1219-set-word *cpu* a 0))
  (u1219-load-image *cpu* (u1219-assemble *forms* +org+))
  (u1219-set-keys *cpu* 1 0)
  (u1219-start *cpu* +org+)
  (let ((n (u1219-run *cpu* 10000)))
    (host-write-string "ran ")
    (host-write-dec n)
    (host-write-string " steps, ")
    (host-write-dec (u1219-us *cpu*))
    (host-write-string " us, stop ")
    (host-write-dec (u1219-stop *cpu*))
    (host-write-string " exc ")
    (host-write-dec (u1219-exc *cpu*))
    (host-write-string " P ")
    (octal (u1219-pc *cpu*))
    (host-newline))
  ;; every word of the program and its data, 8 to a line
  (let ((from +org+) (to (program-end)))
    (loop for a from from below to
          do (when (= (logand (- a from) 7) 0)
               (unless (= a from) (host-newline))
               (octal a)
               (host-write-string ":"))
             (host-write-string " ")
             (octal (u1219-word *cpu* a)))
    (host-newline))
  (host-write-string "B ")
  (octal (u1219-word *cpu* 8))
  (host-newline))

#-ctil (main)
