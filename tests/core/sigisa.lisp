;;;; sigisa.lisp - signature patterns in an ISA's own terms (SIGMATCH-INSNS), on A64 code.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Four patterns written with the A64 description's instructions and fields, with no A64 assembler
;;;; (src/core/sigmatch.lisp): a virtual call (the vptr and the slot captured from one instruction to the next), a
;;;; byte string's length, a byte fill and a read of TPIDRRO_EL0. Their instances and near misses are llvm-mc
;;;; 23.1.6's words (-triple=aarch64 -filetype=obj, then llvm-objdump -d), planted in 2048 random words. The
;;;; tree's scan and the naive scan must give the same hits, and the words of each hit must decode (A64-DECODE)
;;;; as the pattern's instructions.

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *sia-names* '("vcall" "strlen" "memset" "tpidrro"))
  (defparameter *sia-pats*
    '(;; ldr x8, [x0]; ldr x9, [x8, #16]; blr x9: the vptr, a slot of it, the call through the slot
      ((ldr-64-uimm :rt %vp :rn _ :imm12 0) (ldr-64-uimm :rt %fn :rn %vp) (blr :rn %fn))
      ;; mov x1, x0; 1: ldrb w2, [x1], #1; cbnz w2, 1b; sub x0, x1, x0; sub x0, x0, #1; ret
      ((orr-log-shift-64 :rd %p :rn 31 :rm %s :imm6 0 :shift 0) (ldrb-post :rt %c :rn %p :imm9 1)
       (cbnz-32 :rt %c :imm19 -1) (sub-addsub-shift-64 :rd 0 :rn %p :rm %s :imm6 0 :shift 0)
       (sub-addsub-imm-64 :rd 0 :rn 0 :sh 0 :imm12 1) (ret :rn 30))
      ;; cbz x2, 2f; 1: strb w1, [x0], #1; subs x2, x2, #1; b.ne 1b; 2: ret
      ((cbz-64 :rt %n :imm19 4) (strb-post :imm9 1) (subs-addsub-imm-64 :rd %n :rn %n :sh 0 :imm12 1)
       (b-cond :cond 1 :imm19 -2) (ret :rn 30))
      ;; mrs x0, tpidrro_el0 (op0 3: o0 1, op1 3, CRn 13, CRm 0, op2 3); ret
      ((mrs :o0 1 :op1 3 :crn 13 :crm 0 :op2 3 :rt 0) (ret :rn 30))))

  ;; (label words): llvm-mc's, each planted once; a near miss differs from its pattern in one place
  (defparameter *sia-code*
    '(("vcall" (#xf9400008 #xf9400909 #xd63f0120))
      ("vcall, x10 the slot's base (not the vptr's register)" (#xf9400008 #xf9400949 #xd63f0120))
      ("vcall, other registers, slot 5" (#xf9400263 #xf9401464 #xd63f0080))
      ("strlen" (#xaa0003e1 #x38401422 #x35ffffe2 #xcb000020 #xd1000400 #xd65f03c0))
      ("strlen, a step of 2" (#xaa0003e1 #x38402422 #x35ffffe2 #xcb000020 #xd1000400 #xd65f03c0))
      ("memset" (#xb4000082 #x38001401 #xf1000442 #x54ffffc1 #xd65f03c0))
      ("memset, subs x2, x3 (the count not its own)" (#xb4000082 #x38001401 #xf1000462 #x54ffffc1 #xd65f03c0))
      ("memset, other registers" (#xb4000085 #x380014c7 #xf10004a5 #x54ffffc1 #xd65f03c0))
      ("tpidrro" (#xd53bd060 #xd65f03c0))
      ("tpidr_el0 (another register)" (#xd53bd040 #xd65f03c0))))

  (defparameter *sia-seed* 2718281)
  (defun sia-rand ()
    (setq *sia-seed* (ldb (byte 32 0) (+ (* *sia-seed* 1664525) 1013904223)))
    *sia-seed*)

  (defun sia-segment ()
    "2048 random words, the code's sequences at word 64, 256, 448 ..."
    (let ((seg (loop repeat 2048 collect (sia-rand))))
      (loop for c in *sia-code* for at from 64 by 192
            do (loop for w in (second c) for k from 0 do (setf (nth (+ at k) seg) w)))
      seg)))

(defmacro sia-define ()
  `(progn
     (declaim (type (simple-array (unsigned-byte 32) (2048)) *sia-seg*))
     (defparameter *sia-seg* (make-array 2048 :element-type '(unsigned-byte 32) :initial-contents ',(sia-segment)))
     (defsigmatch-isa sia sia-rd isa.a64::a64 64 ,@*sia-pats*)))

(defmacro sia-rd (a) `(aref *sia-seg* (floor ,a 4)))

(sia-define)

(defun sia-planted (a)
  "the label of the code planted at byte address A, else nil"
  (let ((k (- (floor a 4) 64)))
    (and (>= k 0) (= (mod k 192) 0) (< (floor k 192) (length *sia-code*)) (first (nth (floor k 192) *sia-code*)))))

(defun sia-insn-name (w)
  "the name of the description's instruction the word W decodes as"
  (let* ((k (isa.a64:a64-decode w))
         (i (find k (isa-insns (find-isa 'isa.a64::a64)) :key #'insn-index)))
    (if i (string-downcase (symbol-name (insn-name i))) "(none)")))

;; each pattern's words, from the description: VALUE/MASK, then each captured field as %name@lsb:width
(loop for p in *sia-pats* for n in *sia-names*
      do (format t "~A:~%" n)
         (loop for x in p for w in (sigmatch-insns 'isa.a64::a64 p)
               do (format t "  ~(~A~) ~8,'0X/~8,'0X~{ ~A~}~%" (car x) (first w) (second w)
                          (mapcar (lambda (c) (format nil "%~(~A~)@~D:~D" (symbol-name (first c)) (second c) (third c)))
                                  (third w)))))

(let ((n (sia-scan 0 8192 1)) (same 1))
  (declare (type (unsigned-byte 32) n same))
  (let ((pats (make-array 64 :element-type '(unsigned-byte 32) :initial-element 0))
        (addrs (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0)))
    (dotimes (i n) (setf (aref pats i) (aref *sia-hit-pat* i) (aref addrs i) (aref *sia-hit-addr* i)))
    (let ((m (sia-scan 0 8192 0)))
      (declare (type (unsigned-byte 32) m))
      (unless (= m n) (setq same 0))
      (dotimes (i (min n m))
        (unless (and (= (aref pats i) (aref *sia-hit-pat* i)) (= (aref addrs i) (aref *sia-hit-addr* i)))
          (setq same 0)))
      (format t "sigisa: naive ~D hits, tree ~D hits, ~A~%" n m (if (= same 1) "the same" "DIFFERENT"))
      (dotimes (i m)
        (let* ((p (aref *sia-hit-pat* i)) (a (aref *sia-hit-addr* i))
               (planted (sia-planted a))
               (want (mapcar (lambda (x) (string-downcase (symbol-name (car x)))) (nth p *sia-pats*)))
               (got (loop for k below (length want) collect (sia-insn-name (sia-rd (+ a (* 4 k)))))))
          (format t "  ~A at ~4,'0X (~A): ~{~A~^ ~}, ~A~%" (nth p *sia-names*) a (or planted "random words")
                  got (if (equal got want) "the pattern's instructions" "NOT the pattern's instructions")))))))
