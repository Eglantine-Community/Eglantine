;;;; mipsmips.lisp - MIPS guests on a MIPS host: R5900 -> R5900 and R3000A -> R5900 (the PS1's code on the PS2's EE), covered and verified.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The pairs of src/isa/mips with itself, the host side being mips.lisp's
;;;; tiles of the host model (the R5900): one description in both roles
;;;; (docs/isa.md). For each guest instruction with one GPR result, or a
;;;; store and nothing else, the guest side gives the expression to cover in
;;;; the host's terms; the generic matcher covers it with the host model's
;;;; tiles; VERIFY-MIPS runs the guest instruction (its interpreter
;;;; function) and the plan (the tiles' bodies) on random registers, fields
;;;; and memory, and compares; PROVE-MIPS-MIPS proves the plan equal to what
;;;; the instruction writes (prove.lisp: SAT), for every value of them.
;;;;
;;;;  - R5900 -> R5900: the identity; host registers are the guest's.
;;;;  - R3000A -> R5900: a guest register (32 bits) lives in a host register
;;;;    as its image, the value sign-extended to 64 bits, which is what the
;;;;    R5900's 32-bit instructions write ([MIPSIV] 1.4). A guest read of
;;;;    register r is (wrap 32 R) for the host register R; a guest result v
;;;;    is to be written as (wrap 64 (sext 32 v)); and because the images
;;;;    are sign extensions, (sext 32 R) = (sext 64 R), and comparing two
;;;;    32-bit values signed or unsigned is comparing their images
;;;;    (sign extension preserves both orders): MIPS-IMAGE rewrites the guest
;;;;    expression so, and the R3000A's slt, sltu, lw ... are then covered by
;;;;    the R5900's own. A tile that reads its operand as (sext 32 v), the
;;;;    R5900's sra and srav, takes the image's (sext 64 R) with v the
;;;;    register (MIPS-IMAGE-UNIFY, the pair's unify hook).
;;;;
;;;; Loads and the R3000A's load delay. A load on the R3000A does not write
;;;; its register: it leaves the value in flight (mips-ldr, mips-ldv), which
;;;; lands after the next instruction (src/isa/mips/exec.lisp). The delay is
;;;; a property of the guest's step, not of the instruction's value: the
;;;; pair covers the value the load delivers to its register (the plan is
;;;; the load's), and when that value becomes visible is the translator's
;;;; business, as the step is the interpreter's: a recompiler for this pair
;;;; writes the loaded value to a host temporary and moves it into the
;;;; register after the next guest instruction (or loads straight into the
;;;; register when that instruction neither reads nor writes it).
;;;; Verification compares the plan with the value in flight.
;;;;
;;;; Traps (mips.lisp): a guest instruction that can raise an exception on
;;;; data (lw's address error, add's overflow) is covered for the case where
;;;; it does not; its trap conditions are part of the plan (printed after
;;;; "unless"); verification checks that they hold exactly when the guest
;;;; raises, and that no host tile of the plan traps when the guest does
;;;; not.
;;;;
;;;; The pairs cover whatever instructions have semantics when they run:
;;;; adding DEFMIPS forms to a model adds guest instructions and host tiles
;;;; with no change here.

(in-package :isel)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export '(mips-mips-tilings verify-mips prove-mips-mips print-mips-mips))

  ;; ---- the guest side (guest-mips.lisp: what an instruction writes) ----------------

  (defun mips-image (x)
    "a 32-bit guest's expression X (registers read as (wrap 32 (:reg r)))
     with comparisons of 32-bit values made comparisons of their 64-bit
     images (header)"
    (cond ((atom x) x)
          ((eq (car x) 'quote) x)
          (t (let ((x (cons (car x) (mapcar #'mips-image (cdr x)))))
               (flet ((form-p (y op) (and (consp y) (eq (car y) op) (eql (second y) 32))))
                 (cond ((and (member (car x) '(< <= > >= = /=)) (= (length x) 3)
                             (every (lambda (y) (form-p y 'wrap)) (cdr x)))
                        (cons (car x) (mapcar (lambda (y) `(wrap 64 (sext 32 ,y))) (cdr x))))
                       ((and (member (car x) '(< <= > >= = /=)) (= (length x) 3)
                             (every (lambda (y) (form-p y 'sext)) (cdr x)))
                        (cons (car x) (mapcar (lambda (y) `(sext 64 (wrap 64 ,y))) (cdr x))))
                       (t x)))))))

  (defun image-bits-p (x)
    "is X, made of host registers holding images, an image itself: bits
     63..31 all equal? Registers are; and, or, xor of images and of values
     below 2^31, and the complement of an image, are"
    (cond ((and (consp x) (eq (car x) :reg)) t)
          ((and (consp x) (member (car x) '(logand logior logxor)))
           (and (some #'image-bits-p (cdr x))
                (every (lambda (y) (or (image-bits-p y) (let ((w (uwidth y))) (and w (<= w 31))))) (cdr x))))
          ((and (consp x) (eq (car x) 'lognot)) (image-bits-p (second x)))
          (t nil)))

  (defun sext-images (x)
    "X with the sign extensions of 32 bits that the images make redundant:
     (sext 32 (:reg r)) is (sext 64 (:reg r)), (sext 32 y) of an image y is
     (wrap 64 y)"
    (cond ((atom x) x)
          ((and (eq (car x) 'sext) (eql (second x) 32) (consp (third x)) (eq (car (third x)) :reg))
           (list 'sext 64 (third x)))
          ((and (eq (car x) 'sext) (eql (second x) 32) (image-bits-p (third x)))
           (list 'wrap 64 (sext-images (third x))))
          (t (mapcar #'sext-images x))))

  (defun mips-image-unify (pattern subject vars bindings)
    "the pair's reading of a tile's operand it sign-extends from 32 bits,
     (sext 32 v): the guest's (sext 64 (:reg r)), which is (sext 32 (:reg
     r)) of an image as SEXT-IMAGES wrote it, with v the register (the
     R5900's sra and srav shift (sext 32 rt)); :none for anything else"
    (if (and (eq (car pattern) 'sext) (= (length pattern) 3) (eql (second pattern) 32)
             (member (third pattern) vars)
             (consp subject) (eq (car subject) 'sext) (= (length subject) 3) (eql (second subject) 64)
             (consp (third subject)) (eq (car (third subject)) :reg))
        (unify (third pattern) (third subject) vars bindings)
        :none))

  (defun mips-pair-host (guest host)
    "the host table of the pair GUEST on HOST (model ISAs): MIPS-HOST of
     HOST, read through MIPS-IMAGE-UNIFY when GUEST's registers are images
     (a 32-bit guest's on a 64-bit host)"
    (if (and (= (mips-xlen guest) 32) (= (mips-xlen host) 64))
        (list* :unify-hook #'mips-image-unify (mips-host host))
        (mips-host host)))

  (defun mips-to-host (guest e insn)
    "E, a value or a store of GUEST's instruction INSN, in the host's terms
     (normal form)"
    (if (= (mips-xlen guest) 64)
        (width-normal e insn)
        (let* ((regs (loop for f in (insn-fields insn) collect (cons (list :reg (first f)) `(wrap 32 (:reg ,(first f))))))
               (x (mips-image (sublis regs e :test #'equal)))
               (x (if (and (consp x) (eq (car x) 'mem-write)) x `(sext 32 ,x))))
          (width-normal (let ((*uwidth-leaf* (guest-uwidth-leaf insn))) (sext-images (width-normal x insn))) insn))))

  (defun mips-guest-result (guest insn)
    "-> the register field written (nil for a store), the value in the host's
     terms, the trap conditions in the host's terms; nil when INSN has no
     such result"
    (multiple-value-bind (dest e traps ok) (mips-guest-raw insn)
      (when ok
        (values dest (mips-to-host guest e insn)
                (mapcar (lambda (tr) (mips-to-host guest `(b2i ,tr) insn)) traps)))))

  (defun mips-mips-tilings (guest host)
    "for each instruction of model GUEST with one GPR result, or a store and
     nothing else: (name cost plan dest guards traps), cost and plan nil when
     the tiles of model HOST cover none (INSN-PAIR-TILINGS, the guest's
     result in the host's terms)"
    (insn-pair-tilings guest (mips-pair-host guest host) :result (lambda (i) (mips-guest-result guest i)) :uwidth t))

  ;; ---- verification ----------------------------------------------------------------

  (defun verify-mips (guest host name plan dest traps samples)
    "VERIFY-INSN-PAIR of GUEST instruction NAME's PLAN on HOST, a 32-bit
     guest's registers held as their images"
    (verify-insn-pair guest (mips-host host) name plan dest traps samples
                      :image (mips-mips-image guest host)))

  (defun mips-mips-image (guest host)
    "a 32-bit guest's register on a 64-bit host: its value sign-extended, as the host's 32-bit
     operations leave it (a form -> form, PROVE-WRITE's and VERIFY-INSN-PAIR's IMAGE); else nil"
    (and (= (mips-xlen guest) 32) (= (mips-xlen host) 64)
         (lambda (x) `(wrap 64 (sext 32 ,x)))))

  ;; ---- proofs ----------------------------------------------------------------------

  (defun prove-mips-mips (guest host tilings)
    "((name status microseconds) ...) for every covering of TILINGS
     (MIPS-MIPS-TILINGS of GUEST on HOST): the plan proved equal to what the
     guest instruction writes as symexec finds it (a load's value in flight;
     the trap conditions apart, which VERIFY-MIPS samples), for every value
     of its registers, fields and memory. A 32-bit guest on a 64-bit host:
     the plan reads each register as its image, (wrap 64 (sext 32 r)), and
     what it writes to a register must be the image of the guest's value"
    (let ((table (mips-host host)) (image (mips-mips-image guest host)))
      (loop for (name cost plan dest) in tilings
            when plan
              collect (multiple-value-bind (r us)
                          (timed
                            (let* ((insn (find-insn guest name))
                                   (fields (mapcar (lambda (f) (cons (first f) (third f))) (insn-fields insn))))
                              (prove-write (if dest (list :gpr dest) '(:store)) (nth-value 1 (mips-guest-raw insn)) plan
                                           :host table :fields fields :isa guest :image image)))
                        (list name r us)))))

  (defun print-mips-mips (guest host &optional (samples 0))
    "every plan of GUEST on HOST (model ISAs), verified on SAMPLES random
     inputs, then proved"
    (let ((ts (mips-mips-tilings guest host)) (*print-pretty* nil))
      (format t "~(~A -> ~A~): ~D ~(~A~) tiles (no MIPS cost model: each costs 1, 2 if it can trap)~%"
              guest host (length (insn-tiles host)) host)
      (dolist (x ts)
        (when (second x)
          (format t "~(~A~) [~D]~{ ~(~A~)~}~@[ when~{ ~(~A~)~}~]~@[ unless~{ ~(~A~)~}~]~@[ verified ~A~]~%"
                  (first x) (second x) (plan-ssa (third x)) (fifth x)
                  (mapcar (lambda (tr) (if (and (consp tr) (eq (car tr) 'b2i)) (second tr) tr)) (sixth x))
                  (and (> samples 0)
                       (format nil "~D/~D" (verify-mips guest host (first x) (third x) (fourth x) (sixth x) samples)
                               samples)))))
      (format t "~(~A~): ~D instructions with one GPR result or a store, ~D covered~%"
              guest (length ts) (count-if #'second ts))
      (format t "not covered:~{ ~(~A~)~}~%" (mapcar #'first (remove-if #'second ts)))
      (format t "no result to cover (control flow, other state...):~{ ~(~A~)~}~%"
              (loop for i in (isa-insn-list guest)
                    unless (find (insn-name i) ts :key #'first) collect (insn-name i)))
      (prove-report (format nil "~(~A -> ~A~)" guest host) (prove-mips-mips guest host ts)))))
