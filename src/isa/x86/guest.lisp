;;;; guest.lisp - x86-64 as a guest: decoding guest code, the executor over the forms, the step.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The guest role of the description (docs/isa.md, "As a guest"): the same
;;;; forms the host role emits are decoded from guest memory and run.
;;;;
;;;;   (x86-step cpu)   decode the instruction at RIP (a cache by address),
;;;;                    run its form, move RIP on -> 0, or a stop code
;;;;
;;;; Decoding ([SDM] Vol. 2A, 2.1-2.3): the legacy prefixes (66, F2, F3,
;;;; LOCK, the segment overrides; FS and GS give their base, the others
;;;; nothing in 64-bit mode, Vol. 3A, 3.4.4), REX, VEX (C4, C5), the opcode
;;;; and the ModRM/SIB/displacement/immediates as each form's encoding word
;;;; (defx86.lisp) says. The candidates of an opcode are tried in definition
;;;; order (the aliases decode as the first, as enc.lisp's x86-decode). A
;;;; REX.W or a repeat prefix that no form of the opcode has is the prefix of
;;;; one that doesn't name it (REX.W on JMP r/m64; REP on a string
;;;; instruction, below).
;;;;
;;;; Running: a form's register function (X86/<name>) or, when its r/m is
;;;; memory, its memory function (X86M/<name>) with the operand's effective
;;;; address: base + index * scale + displacement (RIP-relative: from the next
;;;; instruction), plus the FS or GS base under that override (Vol. 2A, 2.2.1.6
;;;; and 3.7.5). A string instruction under REP/REPE/REPNE repeats as the REP
;;;; page's Operation says: while RCX is not 0, the instruction, RCX less 1,
;;;; and for CMPS and SCAS the stop on ZF (REPE: ZF = 0, REPNE: ZF = 1).
;;;;
;;;; Forms of 256-bit operands (ymm) run as the SDM says, on 256-bit values
;;;; (docs/ctil.md): a ymm register is its xmm and ymmh halves (state.lisp).
;;;;
;;;; Stop codes: +X86-OK+, +X86-FAULT+ (a form raised: X86-FAULT has the
;;;; kind), +X86-UNDECODED+ (no form has the bytes), +X86-UNREAD+ (the form's
;;;; Operation isn't read: no function; X86-LAST-FORM says which),
;;;; +X86-HIREG+ (AH..BH and the same register otherwise in one instruction, MOVZX ESP, AH).

(in-package :isa.x86)

(defconstant +x86-ok+ 0)
(defconstant +x86-fault+ 1)
(defconstant +x86-undecoded+ 2)
(defconstant +x86-unread+ 3)
(defconstant +x86-hireg+ 4)

;; the decoded instruction
(defstruct (x86-dec (:conc-name x86d-))
  (form -1 :type (signed-byte 32))
  (reg 0 :type u8) (rm 0 :type u8) (vvvv 0 :type u8)
  (mem 0 :type u8) (base 0 :type u8) (index 0 :type u8) (scale 1 :type u8) (disp 0 :type (signed-byte 32))
  (imm 0 :type u64) (len 0 :type u8)
  (seg 0 :type u8)                 ; 0 none, 1 FS, 2 GS
  (rep 0 :type u8)                 ; 0 none, 1 F3 (REP, REPE), 2 F2 (REPNE)
  (rex 0 :type u8)                 ; 1 when a REX prefix was there
  (asize 64 :type u8))             ; 32 under the 67 prefix

(declaim (type x86-dec *x86-dec*) (type (signed-byte 32) *x86-last-form*))
(defparameter *x86-dec* (make-x86-dec))
(defparameter *x86-last-form* -1)

;;; ---- the candidates of an opcode ---------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun x86-opcode-keys (f)
    "the keys (map * 256 + opcode byte) form F decodes from"
    (let* ((e (x86f-enc f)) (map (ldb (byte 2 8) e)) (opc (ldb (byte 8 0) e)))
      (if (= (ldb (byte 1 23) e) 1)
          (loop for r below 8 collect (+ (* map 256) (logior (logand opc #xF8) r)))
          (list (+ (* map 256) opc)))))

  (defun x86-buckets ()
    "key -> the forms (indices, in order) of that opcode"
    (let ((h (make-hash-table)))
      (dolist (f (x86-form-list))
        (dolist (k (x86-opcode-keys f))
          (push (x86f-index f) (gethash k h))))
      (let ((out nil))
        (maphash (lambda (k v) (push (cons k (sort (copy-list v) #'<)) out)) h)
        (sort out #'< :key #'car)))))

;; (x86-find-form key vex p66 rep w l pp opc modrm) -> the first form of the
;; opcode whose encoding matches, or -1
(defmacro define-x86-find-form ()
  `(defun x86-find-form (key vex p66 rep w l pp map opc modrm)
     (declare (type u32 key) (type u8 vex p66 rep w l pp map opc modrm))
     (case key
       ,@(mapcar (lambda (b)
                   `(,(car b)
                     (cond ,@(mapcar (lambda (i)
                                       `((x86-match-p ,(aref *x86-enc* i) vex p66 rep w l pp map opc modrm) ,i))
                                     (cdr b))
                           (t -1))))
                 (x86-buckets))
       (otherwise -1))))

(define-x86-find-form)

;;; ---- decoding from guest memory ---------------------------------------------------------

(defmacro x86-byte (a) `(with-isa (x86) (mem 8 ,a)))   ; through the machine's bus with the x86-bus switch

(defun x86-read-le (a n)
  "the N bytes at guest address A, little-endian"
  (declare (type u64 a) (type u8 n))
  (let ((v 0))
    (declare (type u64 v))
    (dotimes (i n v)
      (setq v (logior v (ash (x86-byte (+ a i)) (* 8 i)))))))

(defun x86-decode-at (pc d)
  "decode the instruction at guest address PC into D -> its form, or -1"
  (declare (type u64 pc) (type x86-dec d))
  (let ((p pc) (p66 0) (rep 0) (rex 0) (vex 0) (w 0) (l 0) (pp 0) (map 0) (vvvv 0)
        (r 0) (x 0) (b 0) (seg 0) (asize 64) (form -1) (go t))
    (declare (type u64 p) (type u8 p66 rep rex vex w l pp map vvvv r x b seg asize) (type (signed-byte 32) form))
    ;; legacy prefixes (Vol. 2A, 2.1.1), in any order
    (loop while go do
      (let ((c (x86-byte p)))
        (cond ((= c #x66) (setq p66 1))
              ((= c #xF3) (setq rep 1))
              ((= c #xF2) (setq rep 2))
              ((= c #x64) (setq seg 1))
              ((= c #x65) (setq seg 2))
              ((= c #x67) (setq asize 32))
              ((or (= c #xF0) (= c #x2E) (= c #x36) (= c #x3E) (= c #x26)) nil)
              (t (setq go nil)))
        (when go (setq p (+ p 1)))))
    (when (= (logand (x86-byte p) #xF0) #x40)
      (setq rex (x86-byte p) p (+ p 1)
            w (ldb (byte 1 3) rex) r (ldb (byte 1 2) rex) x (ldb (byte 1 1) rex) b (ldb (byte 1 0) rex)))
    (cond ((= (x86-byte p) #xC5)
           (let ((v1 (x86-byte (+ p 1))))
             (setq vex 1 map 1 r (- 1 (ldb (byte 1 7) v1)) vvvv (logxor 15 (ldb (byte 4 3) v1))
                   l (ldb (byte 1 2) v1) pp (ldb (byte 2 0) v1) p (+ p 2))))
          ((= (x86-byte p) #xC4)
           (let ((v1 (x86-byte (+ p 1))) (v2 (x86-byte (+ p 2))))
             (setq vex 1 r (- 1 (ldb (byte 1 7) v1)) x (- 1 (ldb (byte 1 6) v1)) b (- 1 (ldb (byte 1 5) v1))
                   map (ldb (byte 5 0) v1) w (ldb (byte 1 7) v2) vvvv (logxor 15 (ldb (byte 4 3) v2))
                   l (ldb (byte 1 2) v2) pp (ldb (byte 2 0) v2) p (+ p 3))))
          ((= (x86-byte p) #x0F)
           (setq map 1 p (+ p 1))
           (when (or (= (x86-byte p) #x38) (= (x86-byte p) #x3A))
             (setq map (if (= (x86-byte p) #x38) 2 3) p (+ p 1)))))
    (let* ((opc (x86-byte p)) (modrm (x86-byte (+ p 1))) (key (+ (* (wrap 2 map) 256) opc)) (rep-of 0))
      (declare (type u8 rep-of))
      (setq form (if (> map 3) -1 (x86-find-form key vex p66 rep w l pp map opc modrm)))
      ;; REX.W takes precedence over 66 ([SDM] Vol. 2A, 2.2.1.2): beside REX.W an operand-size prefix is
      ;; padding when the opcode has a REX.W form without it (the linker's TLS sequence 66 66 66 64 48 8B
      ;; 04 25, MOV RAX, FS:[0]); a mandatory 66 whose form ignores W (66 REX.W 0F 6F) finds none here
      (when (and (< form 0) (= vex 0) (= w 1) (= p66 1))
        (setq form (x86-find-form key vex 0 rep w l pp map opc modrm)))
      ;; a prefix no form of the opcode names: REX.W (JMP r/m64's), the repeat prefixes (a string
      ;; instruction's, REP RET's), both
      (when (and (< form 0) (= vex 0) (= w 1))
        (setq form (x86-find-form key vex p66 rep 0 l pp map opc modrm)))
      (when (and (< form 0) (= vex 0) (/= rep 0))
        (setq rep-of rep form (x86-find-form key vex p66 0 w l pp map opc modrm))
        (when (and (< form 0) (= w 1))
          (setq form (x86-find-form key vex p66 0 0 l pp map opc modrm))))
      (when (and (< form 0) (= vex 0) (= p66 1))
        ;; an operand-size prefix on a form of no 16-bit size (a padding 66 before a NOP or a call)
        (setq form (x86-find-form key vex 0 rep w l pp map opc modrm))
        ;; both, padding (the TLS call sequence's 66 66 48 E8: REX.W takes precedence over 66,
        ;; Vol. 2A, 2.2.1.2, and a near call's operand size is 64 bits anyway)
        (when (and (< form 0) (= w 1))
          (setq form (x86-find-form key vex 0 rep 0 l pp map opc modrm))))
      (when (>= form 0)
        (let ((e (aref *x86-enc* form)))
          (setq p (+ p 1))
          (setf (x86d-form d) form (x86d-vvvv d) vvvv (x86d-mem d) 0 (x86d-reg d) 0 (x86d-rm d) 0
                (x86d-seg d) seg (x86d-rep d) rep-of (x86d-rex d) (if (= rex 0) 0 1) (x86d-asize d) asize)
          (cond ((= (x86e plusr e) 1) (setf (x86d-rm d) (logior (ash b 3) (logand opc 7))))
                ((>= (x86e extra e) 256) (setq p (+ p 1)))
                ((/= (x86e modrm e) 0)
                 (let ((mod (ldb (byte 2 6) modrm)) (rm (ldb (byte 3 0) modrm)))
                   (setf (x86d-reg d) (logior (ash r 3) (ldb (byte 3 3) modrm)))
                   (setq p (+ p 1))
                   (if (= mod 3)
                       (setf (x86d-rm d) (logior (ash b 3) rm))
                       (let ((base (logior (ash b 3) rm)) (index 16) (scale 1) (dispsize (case mod (1 1) (2 4) (t 0))))
                         (declare (type u8 base index scale dispsize))
                         (setf (x86d-mem d) 1)
                         (when (= rm 4)
                           (let ((sib (x86-byte p)))
                             (setq p (+ p 1)
                                   scale (ash 1 (ldb (byte 2 6) sib))
                                   index (logior (ash x 3) (ldb (byte 3 3) sib))
                                   base (logior (ash b 3) (ldb (byte 3 0) sib)))
                             (when (= index 4) (setq index 16))
                             (when (and (= mod 0) (= (ldb (byte 3 0) sib) 5)) (setq dispsize 4 base 17))))
                         (when (and (= mod 0) (= rm 5)) (setq base 16 dispsize 4))
                         ;; base 16: RIP-relative; 17: none (SIB's base 5 with mod 0)
                         (setf (x86d-base d) base (x86d-index d) index (x86d-scale d) scale
                               (x86d-disp d) (if (= dispsize 1)
                                                 (sext 8 (x86-read-le p 1))
                                                 (sext 32 (x86-read-le p dispsize))))
                         (setq p (+ p dispsize)))))))
          (setf (x86d-imm d) (logior (x86-read-le p (x86e imm e))
                                     (ash (x86-read-le (+ p (x86e imm e)) (x86e imm2 e)) 32)))
          (setq p (+ p (x86e imm e) (x86e imm2 e)))
          (setf (x86d-len d) (wrap 8 (- p pc)))))
      (setf (x86d-form d) form)
      form)))

;;; ---- the decode cache -------------------------------------------------------------------
;;; Guest code is not written while it runs (no JIT on the machines that use this guest); a
;;; machine that loads code over code calls x86-cache-flush.

(defconstant +x86-cache+ 65536)
(defmacro define-x86-cache (&rest slots)
  `(progn
     (declaim ,@(mapcar (lambda (s) `(type (simple-array ,(second s) (,+x86-cache+)) ,(first s))) slots))
     ,@(mapcar (lambda (s) `(defparameter ,(first s) (make-array ,+x86-cache+ :element-type ',(second s)
                                                                               :initial-element ,(third s))))
               slots)))
(define-x86-cache
  (*xc-pc* u64 #xFFFFFFFFFFFFFFFF) (*xc-form* (signed-byte 32) -1) (*xc-reg* u8 0) (*xc-rm* u8 0)
  (*xc-vvvv* u8 0) (*xc-mem* u8 0) (*xc-base* u8 0) (*xc-index* u8 0) (*xc-scale* u8 1)
  (*xc-disp* (signed-byte 32) 0) (*xc-imm* u64 0) (*xc-len* u8 0) (*xc-seg* u8 0) (*xc-rep* u8 0)
  (*xc-asize* u8 64) (*xc-hi* u8 0) (*xc-ver* u64 0))

(defun x86-cache-flush ()
  (dotimes (i +x86-cache+) (setf (aref *xc-pc* i) #xFFFFFFFFFFFFFFFF)))

;; which of a form's register fields name byte registers: bit 0 its ModRM.reg operand, bit 1 its r/m
;; (or +r) operand
(defmacro define-x86-byteroles ()
  (let ((v (mapcar (lambda (f)
                     (let ((m 0))
                       (dolist (o (x86f-operands f) m)
                         (when (and (eq (third o) 'gpr) (= (fourth o) 8))
                           (case (second o) (:reg (setq m (logior m 1))) ((:rm :opreg) (setq m (logior m 2))))))))
                   (x86-form-list))))
    `(progn
       (declaim (type (simple-array u8 (,(length v))) *x86-byteroles*))
       (defparameter *x86-byteroles* (make-array ,(length v) :element-type 'u8 :initial-contents ',v)))))
(define-x86-byteroles)

;; which of form FORM's byte register operands are AH..BH: numbered 4-7 with no REX (Vol. 2A, 2.1.5,
;; Table 2-2): bit 0 its ModRM.reg operand, bit 1 its r/m (or +r) operand
(defun x86-hireg (form d)
  (declare (type (signed-byte 32) form) (type x86-dec d))
  (let ((b (aref *x86-byteroles* form)) (h 0))
    (declare (type u8 h))
    (when (= (x86d-rex d) 0)
      (when (and (logbitp 0 b) (>= (x86d-reg d) 4) (< (x86d-reg d) 8)) (setq h (logior h 1)))
      (when (and (logbitp 1 b) (= (x86d-mem d) 0) (>= (x86d-rm d) 4) (< (x86d-rm d) 8)) (setq h (logior h 2))))
    h))

;; AH..BH (bits 15-8 of RAX..RBX) run as the byte registers of the same numbers (SPL..DIL, the low
;; bytes of RSP..RDI): before the instruction, register N's low byte holds bits 15-8 of register
;; N - 4; after it, a byte changed from that (ORIG) goes back there and register N is as it was.
;; ORIG is the byte before the instruction, not register N - 4's after it: MOVZX EAX, AH writes EAX
;; itself. An instruction that names register N otherwise too (MOVZX EDI, BH: 0F B6 FF) runs with
;; R15 in the byte register's place, saved and put back (with no REX no operand is R8..R15, and no
;; form names one implicitly): X86-HI-CLASH-P
(defun x86-hi-clash-p (hi r m memp)
  (declare (type u8 hi r m memp))
  (or (and (= hi 2) (= r m)) (and (= hi 1) (= memp 0) (= r m))))

(defun x86-hi-in (cpu n src)
  "register N's low byte the bits 15-8 of register SRC"
  (declare (type x86 cpu) (type u8 n src))
  (setf (aref (x86-gprs cpu) n) (dpb (ldb (byte 8 8) (aref (x86-gprs cpu) src)) (byte 8 0) (aref (x86-gprs cpu) n)))
  nil)

(defun x86-hi-out (cpu n src saved orig)
  "register N as it was (SAVED), and its low byte, if changed from ORIG, register SRC's bits 15-8"
  (declare (type x86 cpu) (type u8 n src) (type u64 saved) (type u8 orig))
  (let ((b (ldb (byte 8 0) (aref (x86-gprs cpu) n))))
    (setf (aref (x86-gprs cpu) n) saved)
    (unless (= b orig)
      (setf (aref (x86-gprs cpu) src) (dpb b (byte 8 8) (aref (x86-gprs cpu) src)))))
  nil)

(defun x86-fetch-ver (pc ver)
  "the cache slot holding the decoded instruction at PC whose code's version is VER (a machine's count of its
   page's writes and mappings: a slot of another version is decoded again); its form < 0 when nothing decodes"
  (declare (type u64 pc ver))
  (let ((i (wrap 16 (logxor pc (ash pc -16)))))
    (declare (type u32 i))
    (unless (and (= (aref *xc-pc* i) pc) (= (aref *xc-ver* i) ver))
      (let* ((d *x86-dec*) (f (x86-decode-at pc d)))
        (setf (aref *xc-pc* i) pc (aref *xc-form* i) f (aref *xc-ver* i) ver)
        (when (>= f 0)
          (setf (aref *xc-reg* i) (x86d-reg d) (aref *xc-rm* i) (x86d-rm d) (aref *xc-vvvv* i) (x86d-vvvv d)
                (aref *xc-mem* i) (x86d-mem d) (aref *xc-base* i) (x86d-base d) (aref *xc-index* i) (x86d-index d)
                (aref *xc-scale* i) (x86d-scale d) (aref *xc-disp* i) (x86d-disp d) (aref *xc-imm* i) (x86d-imm d)
                (aref *xc-len* i) (x86d-len d) (aref *xc-seg* i) (x86d-seg d) (aref *xc-rep* i) (x86d-rep d)
                (aref *xc-asize* i) (x86d-asize d)
                (aref *xc-hi* i) (x86-hireg f d)))))
    i))

(defun x86-fetch (pc)
  "the cache slot holding the decoded instruction at PC (decoded now if it isn't there); its form < 0
   when nothing decodes"
  (declare (type u64 pc))
  (x86-fetch-ver pc 0))

;;; ---- the executor ------------------------------------------------------------------------

;; FXSAVE m512 and FXRSTOR m512: x87stack.lisp's image (FCW, FSW, the abridged tags, MXCSR and its mask,
;; ST(0)..ST(7), the 16 xmm registers), by opcode below
(defun x86-fxsave (cpu memp ea)
  (declare (type x86 cpu) (type u8 memp) (type u64 ea) (ignorable memp))
  (x87-fxsave cpu ea))

(defun x86-fxrstor (cpu memp ea)
  (declare (type x86 cpu) (type u8 memp) (type u64 ea) (ignorable memp))
  (x87-fxrstor cpu ea))

;; VZEROALL clears the register file. VZEROUPPER uses its generated operation.
(defun x86-vzeroall (cpu memp ea)
  (declare (type x86 cpu) (type u8 memp) (type u64 ea) (ignorable memp ea))
  (dotimes (i 16) (setf (aref (x86-xmm cpu) i) 0 (aref (x86-ymmh cpu) i) 0))
  nil)

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; FXSAVE and FXRSTOR, by opcode (their rows' operand 'm' is misread: the forms have odd names), whose
  ;; Operation is the 512-byte layout of their page's Table 3-53; VZEROALL
  (defparameter *x86-state-forms* '(("NP 0F AE /0" . x86-fxsave) ("NP 0F AE /1" . x86-fxrstor)
                                    ("VEX.256.0F.WIG 77" . x86-vzeroall)))

  (defun x86-exec-arm (f)
    (let* ((m (x86-mem-operand (x86f-operands f)))
           (reg `(,(x86-fn-name (x86f-name f)) cpu ,@(x86-call-args f nil)))
           (mem (when m `(,(x86-mem-fn-name (x86f-name f)) cpu ,@(x86-call-args f t)))))
      `(,(x86f-index f)
        ,(cond ((assoc (x86f-opcode f) *x86-state-forms* :test #'string=)
                `(,(cdr (assoc (x86f-opcode f) *x86-state-forms* :test #'string=)) cpu memp ea))
               ((x86f-unread f) '(setq unread t))
               ((not (x86-guest-runnable-p f)) '(setq unread t))
               ((and m (eq (third m) 'mem)) mem)
               (m `(if (= memp 1) ,mem ,reg))
               (t reg))))))

(defmacro define-x86-execute ()
  `(defun x86-execute (cpu form reg rm vvvv memp ea imm)
     "run FORM with its decoded operands (EA: the memory operand's address) -> T, or NIL when the
      form's Operation isn't read"
     (declare (type x86 cpu) (type (signed-byte 32) form) (type u8 reg rm vvvv memp) (type u64 ea imm)
              (ignorable reg rm vvvv memp ea imm))
     (let ((unread nil))
       (case form
         ,@(mapcar #'x86-exec-arm (x86-form-list))
         (otherwise (setq unread t)))
       (not unread))))

(define-x86-execute)

;;; ---- the step ---------------------------------------------------------------------------

(defun x86-ea (cpu i)
  "the effective address of cache slot I's memory operand"
  (declare (type x86 cpu) (type u32 i))
  (let* ((base (aref *xc-base* i)) (index (aref *xc-index* i))
         (a (+ (cond ((= base 16) (x86-nrip cpu)) ((= base 17) 0) (t (aref (x86-gprs cpu) base)))
               (if (= index 16) 0 (* (aref (x86-gprs cpu) index) (aref *xc-scale* i)))
               (aref *xc-disp* i)))
         (a2 (if (= (aref *xc-asize* i) 32) (wrap 32 a) (wrap 64 a))))
    (case (aref *xc-seg* i)
      (1 (wrap 64 (+ a2 (x86-fsbase cpu))))
      (2 (wrap 64 (+ a2 (x86-gsbase cpu))))
      (otherwise a2))))

;; string instructions (MOVS ... SCAS: opcodes A4-A7, AA-AF of the one-byte map), and those whose
;; repetition stops on ZF (CMPS A6 A7, SCAS AE AF)
(defmacro x86-string-opc-p (e)
  "MOVS, CMPS, STOS, LODS, SCAS, and INS, OUTS (6Ch-6Fh: a system level's, x86/sysforms.lisp)"
  `(and (= (x86e map ,e) 0) (or (and (>= (x86e opc ,e) #xA4) (<= (x86e opc ,e) #xA7))
                               (and (>= (x86e opc ,e) #xAA) (<= (x86e opc ,e) #xAF))
                               (and (>= (x86e opc ,e) #x6C) (<= (x86e opc ,e) #x6F)))))
(defmacro x86-zf-string-p (e) `(or (= (x86e opc ,e) #xA6) (= (x86e opc ,e) #xA7) (= (x86e opc ,e) #xAE) (= (x86e opc ,e) #xAF)))

(defun x86-step (cpu)
  "run the instruction at RIP -> +X86-OK+ or a stop code (RIP stays at the instruction)"
  (declare (type x86 cpu))
  (let* ((pc (x86-rip cpu)) (i (x86-fetch pc)) (form (aref *xc-form* i)))
    (setq *x86-last-form* form)
    (cond ((< form 0) +x86-undecoded+)
          (t
           (setf (x86-nrip cpu) (wrap 64 (+ pc (aref *xc-len* i))) (x86-fault cpu) 0)
           (let* ((memp (aref *xc-mem* i)) (ea (if (= memp 1) (x86-ea cpu i) 0)) (e (aref *x86-enc* form))
                  (ok t) (hi (aref *xc-hi* i)) (r0 (aref *xc-reg* i)) (m0 (aref *xc-rm* i))
                  ;; a clash: the byte register's operand in R15's place
                  (clash (and (/= hi 0) (x86-hi-clash-p hi r0 m0 memp)))
                  (r (if (and clash (= hi 1)) 15 r0)) (m (if (and clash (= hi 2)) 15 m0))
                  (rs (logand (- r0 4) 15)) (ms (logand (- m0 4) 15))
                  (sr (aref (x86-gprs cpu) r)) (sm (aref (x86-gprs cpu) m))
                  (hr (ldb (byte 8 8) (aref (x86-gprs cpu) rs)))
                  (hm (ldb (byte 8 8) (aref (x86-gprs cpu) ms))))
             (declare (type u8 hi r0 m0 r m rs ms hr hm) (type u64 sr sm))
             (when (logbitp 0 hi) (x86-hi-in cpu r rs))
             (when (and (logbitp 1 hi) (or (not (logbitp 0 hi)) (/= m r))) (x86-hi-in cpu m ms))
             (if (and (/= (aref *xc-rep* i) 0) (x86-string-opc-p e))
                 ;; REP/REPE/REPNE ([SDM] "REP/REPE/REPZ/REPNE/REPNZ", Operation)
                 (loop while (and ok (/= (aref (x86-gprs cpu) 1) 0) (= (x86-fault cpu) 0))
                       do (setq ok (x86-execute cpu form r m (aref *xc-vvvv* i)
                                                memp ea (aref *xc-imm* i)))
                          (setf (aref (x86-gprs cpu) 1) (wrap 64 (- (aref (x86-gprs cpu) 1) 1)))
                          (when (and (x86-zf-string-p e)
                                     (if (= (aref *xc-rep* i) 1) (= (ldb (byte 1 6) (x86-rflags cpu)) 0) (= (ldb (byte 1 6) (x86-rflags cpu)) 1)))
                            (return)))
                 (setq ok (x86-execute cpu form r m (aref *xc-vvvv* i)
                                       memp ea (aref *xc-imm* i))))
             (when (logbitp 0 hi) (x86-hi-out cpu r rs sr hr))
             (when (and (logbitp 1 hi) (or (not (logbitp 0 hi)) (/= m r))) (x86-hi-out cpu m ms sm hm))
             (cond ((not ok) +x86-unread+)
                   ((/= (x86-fault cpu) 0) +x86-fault+)
                   (t (setf (x86-rip cpu) (x86-nrip cpu)) +x86-ok+)))))))

;; (x86-say-form form): print form FORM's name (for a stop's report)
(defmacro define-x86-say-form ()
  `(defun x86-say-form (form)
     (declare (type (signed-byte 32) form))
     (case form
       ,@(mapcar (lambda (f) `(,(x86f-index f) (host-write-string ,(string-downcase (symbol-name (x86f-name f))))))
                 (x86-form-list))
       (otherwise (host-write-string "(none)")))
     nil))

(define-x86-say-form)
