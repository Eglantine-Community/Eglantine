;;;; sigdecode.lisp - DEFSIGMATCH-ISA's :decoder option: a hit's words decode as its pattern's instructions.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Two A64 patterns whose instruction leaves free some bits that the description decodes as another,
;;;; more specific instruction (src/core/sigmatch.lisp): REV (64-bit) with its opc bit free, so REV32's words
;;;; match it, and SHL (vector) with immh free, so the modified immediates' words (immh 0000: ORR, vector,
;;;; immediate) match it. One matcher has no option and one :decoder A64-DECODE; their code is llvm-mc
;;;; 23.1.6's words (-triple=aarch64 -show-encoding), planted in 512 random words. Without the option each
;;;; pattern hits its own code and the other instruction's; with it, its own alone. For each matcher the
;;;; tree's scan, at every position and with its shifts, and the naive scan must give the same hits. First,
;;;; the words SIGMATCH-INSNS gives a pattern with every kind of element, and the instruction each names.

(in-package :core)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *sdc-names* '("bswap64" "shl4s"))
  (defparameter *sdc-pats*
    '(;; rev xN, xN; ret: a 64-bit value's bytes swapped in place
      ((rev-64 :rd %r :rn %r) (ret :rn 30))
      ;; shl vN.4s, vN.4s, #S (any element size and shift: immh free); ret
      ((shl-advsimd-left-simd :q 1 :rd %v :rn %v) (ret :rn 30))))

  ;; (label words), each planted once
  (defparameter *sdc-code*
    '(("rev x3, x3" (#xdac00c63 #xd65f03c0))
      ("rev32 x5, x5" (#xdac008a5 #xd65f03c0))
      ("rev x3, x4 (the registers differ)" (#xdac00c83 #xd65f03c0))
      ("shl v2.4s, v2.4s, #3" (#x4f235442 #xd65f03c0))
      ("orr v1.4s, #1, lsl #16" (#x4f005421 #xd65f03c0))))

  (defparameter *sdc-seed* 1414213)
  (defun sdc-rand ()
    (setq *sdc-seed* (ldb (byte 32 0) (+ (* *sdc-seed* 1664525) 1013904223)))
    *sdc-seed*)

  (defun sdc-segment ()
    "512 random words, the code at word 32, 96, 160 ..."
    (let ((seg (loop repeat 512 collect (sdc-rand))))
      (loop for c in *sdc-code* for at from 32 by 64
            do (loop for w in (second c) for k from 0 do (setf (nth (+ at k) seg) w)))
      seg)))

(defmacro sdc-rd (a) `(aref *sdc-seg* (floor ,a 4)))

(defmacro sdc-define ()
  `(progn
     (declaim (type (simple-array (unsigned-byte 32) (512)) *sdc-seg*))
     (defparameter *sdc-seg* (make-array 512 :element-type '(unsigned-byte 32) :initial-contents ',(sdc-segment)))
     (defsigmatch-isa sdn sdc-rd isa.a64::a64 16 ,@*sdc-pats*)
     (defsigmatch-isa sdd sdc-rd isa.a64::a64 16 :decoder isa.a64:a64-decode ,@*sdc-pats*)))

(sdc-define)

(defun sdc-planted (a)
  "the label of the code planted at byte address A, else nil"
  (let ((j (- (floor a 4) 32)))
    (and (>= j 0) (= (mod j 64) 0) (< (floor j 64) (length *sdc-code*)) (first (nth (floor j 64) *sdc-code*)))))

(defun sdc-insn-name (w)
  "the name of the description's instruction the word W decodes as"
  (let* ((k (isa.a64:a64-decode w))
         (i (find k (isa-insns (find-isa 'isa.a64::a64)) :key #'insn-index)))
    (if i (string-downcase (symbol-name (insn-name i))) "(none)")))

;; the report of one matcher: the three scans' hits, then each hit with its words decoded
(defmacro sdc-report (name title)
  (flet ((sym (fmt) (intern (format nil fmt (symbol-name name)))))
    (let ((scan (sym "~A-SCAN")) (hpat (sym "*~A-HIT-PAT*")) (haddr (sym "*~A-HIT-ADDR*")))
      `(let ((pats (make-array 16 :element-type '(unsigned-byte 32) :initial-element 0))
             (addrs (make-array 16 :element-type '(unsigned-byte 64) :initial-element 0))
             (n (,scan 0 2048 1)))
         (declare (type (unsigned-byte 32) n))
         (dotimes (i n) (setf (aref pats i) (aref ,hpat i) (aref addrs i) (aref ,haddr i)))
         (format t "~A: naive ~D hits~%" ,title n)
         (dolist (mode '(2 0))
           (let ((m (,scan 0 2048 mode)) (same 1))
             (declare (type (unsigned-byte 32) m same))
             (unless (= m n) (setq same 0))
             (dotimes (i (min n m))
               (unless (and (= (aref pats i) (aref ,hpat i)) (= (aref addrs i) (aref ,haddr i)))
                 (setq same 0)))
             (format t "~A: ~A ~D hits, ~A~%" ,title (if (= mode 2) "tree at every position" "tree and shifts") m
                     (if (= same 1) "the same" "DIFFERENT"))))
         (dotimes (i n)
           (let* ((p (aref pats i)) (a (aref addrs i))
                  (want (mapcar (lambda (x) (string-downcase (symbol-name (car x)))) (nth p *sdc-pats*)))
                  (got (loop for k below (length want) collect (sdc-insn-name (sdc-rd (+ a (* 4 k)))))))
             (format t "  ~A at ~3,'0X (~A): ~{~A~^ ~}, ~A~%" (nth p *sdc-names*) a (or (sdc-planted a) "random words")
                     got (if (equal got want) "the pattern's instructions" "NOT the pattern's instructions"))))))))

;; the words of a pattern with every kind of element, each with the instruction it must decode as under :decoder
;; (SIGMATCH-INSNS's second value: 1 + its index, 0 for any)
(multiple-value-bind (words wants)
    (sigmatch-insns 'isa.a64::a64 '((rev-64 :rd %r :rn %r) * (* 2) #xd65f03c0 (ret :rn 30)))
  (loop for w in words for want in wants
        do (format t "~8,'0X/~8,'0X ~A~%" (first w) (second w)
                   (if (= want 0)
                       "any"
                       (string-downcase (symbol-name (insn-name (find (- want 1) (isa-insns (find-isa 'isa.a64::a64))
                                                                      :key #'insn-index))))))))

(sdc-report sdn "no option")
(sdc-report sdd ":decoder a64-decode")
