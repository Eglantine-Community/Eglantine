;;;; guest.lisp - IA-32 as a guest: decoding guest code, the executor over the forms, the step.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The guest role (docs/isa.md, "As a guest"), as src/isa/x86/guest.lisp
;;;; is x86-64's, with 32-bit mode's decoding ([SDM] Vol. 2A, 2.1-2.2):
;;;;
;;;;   (i386-step cpu)   decode the instruction at EIP (a cache by address),
;;;;                     run its form, move EIP on -> 0, or a stop code
;;;;
;;;; The legacy prefixes: 66H, F2H, F3H, LOCK (F0H: the model of one thread in
;;;; order needs nothing of it), the segment overrides (FS and GS give their
;;;; base, to a ModR/M address and to MOV A0-A3's moffs; CS, DS, ES and SS a
;;;; flat program's base 0, Vol. 3A, 3.2.1); 67H (a
;;;; 16-bit address) is a stop. There is no REX and no VEX. The candidates of
;;;; an opcode are tried in definition order (the aliases decode as the first).
;;;; A form the model has not (model.lisp) raises #UD, as the processor does.
;;;; A byte register 4-7 is AH..BH: the form's functions read register N's low
;;;; byte, so the step puts bits 15-8 of register N - 4 there before and back
;;;; after (src/isa/x86/guest.lisp, "AH..BH"). A string instruction under REP
;;;; repeats while ECX is not 0 (the REP page's Operation).
;;;;
;;;; Stop codes: +I386-OK+, +I386-FAULT+ (a form raised: I386-FAULT has the
;;;; kind; #UD for a form the model hasn't), +I386-UNDECODED+ (no form has the
;;;; bytes), +I386-UNREAD+ (the form's Operation isn't read: *I386-LAST-FORM*
;;;; says which), +I386-HIREG+ (AH..BH and the same register otherwise in one
;;;; instruction), +I386-ABSENT+ is not returned (#UD is a fault), +I386-PORT+
;;;; (IN or OUT at a port the machine refuses: *I386-PORT-REFUSED*, state.lisp).

(in-package :isa.i386)

(defconstant +i386-ok+ 0)
(defconstant +i386-fault+ 1)
(defconstant +i386-undecoded+ 2)
(defconstant +i386-unread+ 3)
(defconstant +i386-hireg+ 4)
(defconstant +i386-absent+ 5)
(defconstant +i386-port+ 6)

(declaim (type (signed-byte 32) *i386-last-form*))
(defparameter *i386-last-form* -1)

;;; ---- the candidates of an opcode ---------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun i386-buckets ()
    "key (map * 256 + opcode byte) -> the forms (indices, in order) of that opcode"
    (let ((h (make-hash-table)))
      (dolist (f (i386-form-list))
        (let* ((e (x86f-enc f)) (map (ldb (byte 2 8) e)) (opc (ldb (byte 8 0) e)))
          (dolist (k (if (= (ldb (byte 1 23) e) 1)
                         (loop for r below 8 collect (+ (* map 256) (logior (logand opc #xF8) r)))
                         (list (+ (* map 256) opc))))
            (push (x86f-index f) (gethash k h)))))
      (let ((out nil))
        (maphash (lambda (k v) (push (cons k (sort (copy-list v) #'<)) out)) h)
        (sort out #'< :key #'car)))))

;; (i386-find-form key p66 rep map opc modrm) -> the first form of the opcode whose encoding matches, or -1
(defmacro define-i386-find-form ()
  `(defun i386-find-form (key p66 rep map opc modrm)
     (declare (type u32 key) (type u8 p66 rep map opc modrm))
     (case key
       ,@(mapcar (lambda (b)
                   `(,(car b)
                     (cond ,@(mapcar (lambda (i) `((i386-match-p ,(aref *i386-enc* i) p66 rep map opc modrm) ,i))
                                     (cdr b))
                           (t -1))))
                 (i386-buckets))
       (otherwise -1))))

(define-i386-find-form)

;;; ---- decoding from guest memory, the decode cache ----------------------------------------
;;; Guest code is not written while it runs; a machine that loads code over code calls
;;; i386-cache-flush.

(defmacro i386-byte (a) `(with-isa (i386) (mem 8 ,a)))

(defun i386-read-le (a n)
  "the N bytes at guest address A, little-endian"
  (declare (type u32 a) (type u8 n))
  (let ((v 0))
    (declare (type u64 v))
    (dotimes (i n v)
      (setq v (logior v (ash (i386-byte (+ a i)) (* 8 i)))))))

(defconstant +i386-cache+ 65536)
(defmacro define-i386-cache (&rest slots)
  `(progn
     (declaim ,@(mapcar (lambda (s) `(type (simple-array ,(second s) (,+i386-cache+)) ,(first s))) slots))
     ,@(mapcar (lambda (s) `(defparameter ,(first s) (make-array ,+i386-cache+ :element-type ',(second s)
                                                                                 :initial-element ,(third s))))
               slots)))
;; *IC-PC* holds the address + 1 (0: empty)
(define-i386-cache
  (*ic-pc* u64 0) (*ic-form* (signed-byte 32) -1) (*ic-reg* u8 0) (*ic-rm* u8 0)
  (*ic-mem* u8 0) (*ic-base* u8 0) (*ic-index* u8 0) (*ic-scale* u8 1)
  (*ic-disp* (signed-byte 32) 0) (*ic-imm* u64 0) (*ic-len* u8 0) (*ic-seg* u8 0) (*ic-rep* u8 0)
  (*ic-hi* u8 0)
  ;; the system level's (sys.lisp): the operand and address sizes (1: 16 bits), the code's version
  (*ic-o16* u8 0) (*ic-a16* u8 0) (*ic-ver* u64 0))

(defun i386-cache-flush ()
  (dotimes (i +i386-cache+) (setf (aref *ic-pc* i) 0)))

;; which of a form's register fields name byte registers: bit 0 its ModRM.reg operand, bit 1 its r/m (or
;; +r) operand; and which name a general register of any size: bit 2 ModRM.reg (not an opcode extension,
;; /digit), bit 3 r/m or +r
(defmacro define-i386-byteroles ()
  (let ((v (mapcar (lambda (f)
                     (let ((m 0))
                       (dolist (o (x86f-operands f) m)
                         (when (and (eq (third o) 'gpr) (= (fourth o) 8))
                           (case (second o) (:reg (setq m (logior m 1))) ((:rm :opreg) (setq m (logior m 2)))))
                         (when (eq (third o) 'gpr)
                           (case (second o) (:reg (setq m (logior m 4))) ((:rm :opreg) (setq m (logior m 8))))))))
                   (i386-form-list))))
    `(progn
       (declaim (type (simple-array u8 (,(length v))) *i386-byteroles*))
       (defparameter *i386-byteroles* (make-array ,(length v) :element-type 'u8 :initial-contents ',v)))))
(define-i386-byteroles)

(defun i386-decode-into (pc i)
  "decode the instruction at guest address PC into cache slot I -> its form, or -1"
  (declare (type u32 pc i))
  (let ((p pc) (p66 0) (rep 0) (seg 0) (map 0) (form -1) (go t) (bad 0))
    (declare (type u32 p) (type u8 p66 rep seg map bad) (type (signed-byte 32) form))
    ;; legacy prefixes (Vol. 2A, 2.1.1), in any order
    (loop while go do
      (let ((c (i386-byte p)))
        (cond ((= c #x66) (setq p66 1))
              ((= c #xF3) (setq rep 1))
              ((= c #xF2) (setq rep 2))
              ((= c #x64) (setq seg 1))
              ((= c #x65) (setq seg 2))
              ((= c #x67) (setq bad 1))
              ((or (= c #xF0) (= c #x2E) (= c #x36) (= c #x3E) (= c #x26)) nil)
              (t (setq go nil)))
        (when go (setq p (wrap 32 (+ p 1))))))
    (when (= (i386-byte p) #x0F)
      (setq map 1 p (wrap 32 (+ p 1)))
      (when (or (= (i386-byte p) #x38) (= (i386-byte p) #x3A))
        (setq map (if (= (i386-byte p) #x38) 2 3) p (wrap 32 (+ p 1)))))
    (let* ((opc (i386-byte p)) (modrm (i386-byte (+ p 1))) (key (+ (* map 256) opc)) (rep-of 0))
      (declare (type u8 rep-of))
      (setq form (if (= bad 1) -1 (i386-find-form key p66 rep map opc modrm)))
      ;; a repeat prefix no form of the opcode names (a string instruction's, REP RET's)
      (when (and (< form 0) (= bad 0) (/= rep 0))
        (setq rep-of rep form (i386-find-form key p66 0 map opc modrm)))
      ;; an operand-size prefix on a form of no 16-bit size (padding)
      (when (and (< form 0) (= bad 0) (= p66 1))
        (setq form (i386-find-form key 0 rep map opc modrm)))
      (when (>= form 0)
        (let ((e (aref *i386-enc* form)))
          (setq p (wrap 32 (+ p 1)))
          (setf (aref *ic-mem* i) 0 (aref *ic-reg* i) 0 (aref *ic-rm* i) 0 (aref *ic-seg* i) seg
                (aref *ic-rep* i) rep-of)
          (cond ((= (i386e plusr e) 1) (setf (aref *ic-rm* i) (logand opc 7)))
                ((>= (i386e extra e) 256) (setq p (wrap 32 (+ p 1))))
                ((/= (i386e modrm e) 0)
                 (let ((mod (ldb (byte 2 6) modrm)) (rm (ldb (byte 3 0) modrm)))
                   (setf (aref *ic-reg* i) (ldb (byte 3 3) modrm))
                   (setq p (wrap 32 (+ p 1)))
                   (if (= mod 3)
                       (setf (aref *ic-rm* i) rm)
                       (let ((base rm) (index 8) (scale 1) (dispsize (case mod (1 1) (2 4) (t 0))))
                         (declare (type u8 base index scale dispsize))
                         (setf (aref *ic-mem* i) 1)
                         (when (= rm 4)
                           (let ((sib (i386-byte p)))
                             (setq p (wrap 32 (+ p 1))
                                   scale (ash 1 (ldb (byte 2 6) sib))
                                   index (ldb (byte 3 3) sib)
                                   base (ldb (byte 3 0) sib))
                             (when (= index 4) (setq index 8))
                             (when (and (= mod 0) (= base 5)) (setq dispsize 4 base 8))))
                         (when (and (= mod 0) (= rm 5)) (setq base 8 dispsize 4))
                         ;; base 8: none (a displacement alone)
                         (setf (aref *ic-base* i) base (aref *ic-index* i) index (aref *ic-scale* i) scale
                               (aref *ic-disp* i) (if (= dispsize 1)
                                                      (sext 8 (i386-read-le p 1))
                                                      (sext 32 (i386-read-le p dispsize))))
                         (setq p (wrap 32 (+ p dispsize))))))))
          (setf (aref *ic-imm* i) (logior (i386-read-le p (i386e imm e))
                                          (ash (i386-read-le (+ p (i386e imm e)) (i386e imm2 e)) 32)))
          (setq p (wrap 32 (+ p (i386e imm e) (i386e imm2 e))))
          (setf (aref *ic-len* i) (wrap 8 (- p pc)))
          ;; which byte register operands are AH..BH (Vol. 2A, 2.1.5, Table 2-2)
          (let ((b (aref *i386-byteroles* form)) (h 0))
            (declare (type u8 h))
            (when (and (logbitp 0 b) (>= (aref *ic-reg* i) 4)) (setq h (logior h 1)))
            (when (and (logbitp 1 b) (= (aref *ic-mem* i) 0) (>= (aref *ic-rm* i) 4)) (setq h (logior h 2)))
            (setf (aref *ic-hi* i) h))))
      (setf (aref *ic-form* i) form)
      form)))

;;; ---- the system level's decoding (the i386-sys switch) -------------------------------------
;;; The default operand and address size is CS's D bit (16 bits when it is clear, real-address mode's),
;;; which 66H and 67H invert ([SDM] Vol. 2A, 2.1.1, 3.1.1.1 *(unverified)*); the forms are found by the
;;; effective operand size. A 16-bit address is [SDM] Vol. 2A, Table 2-1's: BX+SI, BX+DI, BP+SI, BP+DI,
;;; SI, DI, BP (with mod 00, disp16 alone), BX, with a displacement of 8 or 16 bits. The segment is a
;;; prefix's (26H ES, 2EH CS, 36H SS, 3EH DS, 64H FS, 65H GS), else SS for an address based on (E)BP or
;;; ESP, else DS (Vol. 3A, 3.7.4 *(unverified)*). The cache's tag holds the D bit, and its slot the
;;; machine's version of the code's page (I386-CODE-VERSION, sys.lisp).

(build-case
  (:i386-sys
    (defun i386-decode-sys (pc i d)
      "decode the instruction at linear address PC into cache slot I, CS's D bit D -> its form, or -1"
      (declare (type u32 pc i) (type u8 d))
      (let ((p pc) (p66 0) (a67 0) (rep 0) (seg 8) (map 0) (form -1) (go t))
        (declare (type u32 p) (type u8 p66 a67 rep seg map) (type (signed-byte 32) form))
        (loop while go do
          (let ((c (i386-byte p)))
            (cond ((= c #x66) (setq p66 1))
                  ((= c #x67) (setq a67 1))
                  ((= c #xF3) (setq rep 1))
                  ((= c #xF2) (setq rep 2))
                  ((= c #x26) (setq seg 0))
                  ((= c #x2E) (setq seg 1))
                  ((= c #x36) (setq seg 2))
                  ((= c #x3E) (setq seg 3))
                  ((= c #x64) (setq seg 4))
                  ((= c #x65) (setq seg 5))
                  ((= c #xF0) nil)
                  (t (setq go nil)))
            (when go (setq p (wrap 32 (+ p 1))))))
        (when (= (i386-byte p) #x0F)
          (setq map 1 p (wrap 32 (+ p 1)))
          (when (or (= (i386-byte p) #x38) (= (i386-byte p) #x3A))
            (setq map (if (= (i386-byte p) #x38) 2 3) p (wrap 32 (+ p 1)))))
        (let* ((o16 (logxor p66 (- 1 d))) (a16 (logxor a67 (- 1 d)))
               (opc (i386-byte p)) (modrm (i386-byte (+ p 1))) (key (+ (* map 256) opc)) (rep-of 0))
          (declare (type u8 o16 a16 rep-of))
          (setq form (i386-find-form key o16 rep map opc modrm))
          (when (and (< form 0) (/= rep 0))
            (setq rep-of rep form (i386-find-form key o16 0 map opc modrm)))
          (when (and (< form 0) (= o16 1))
            (setq form (i386-find-form key 0 (if (= rep-of 0) rep 0) map opc modrm)))
          (when (>= form 0)
            (let ((e (aref *i386-enc* form)) (sseg 0))
              (declare (type u8 sseg))
              (setq p (wrap 32 (+ p 1)))
              (setf (aref *ic-mem* i) 0 (aref *ic-reg* i) 0 (aref *ic-rm* i) 0 (aref *ic-rep* i) rep-of
                    (aref *ic-o16* i) o16 (aref *ic-a16* i) a16)
              (cond ((= (i386e plusr e) 1) (setf (aref *ic-rm* i) (logand opc 7)))
                    ((>= (i386e extra e) 256) (setq p (wrap 32 (+ p 1))))
                    ((/= (i386e modrm e) 0)
                     (let ((mod (ldb (byte 2 6) modrm)) (rm (ldb (byte 3 0) modrm)))
                       (setf (aref *ic-reg* i) (ldb (byte 3 3) modrm))
                       (setq p (wrap 32 (+ p 1)))
                       (cond
                         ((= mod 3) (setf (aref *ic-rm* i) rm))
                         ((= a16 1)
                          ;; Table 2-1: (base index) of each r/m, 8 for none
                          (let ((base (case rm ((0 1 7) 3) ((2 3) 5) (4 6) (5 7) (otherwise (if (= mod 0) 8 5))))
                                (index (case rm ((0 2) 6) ((1 3) 7) (otherwise 8)))
                                (dispsize (case mod (1 1) (2 2) (t (if (= rm 6) 2 0)))))
                            (declare (type u8 base index dispsize))
                            (setf (aref *ic-mem* i) 1 (aref *ic-base* i) base (aref *ic-index* i) index
                                  (aref *ic-scale* i) 1
                                  (aref *ic-disp* i) (if (= dispsize 1)
                                                         (sext 8 (i386-read-le p 1))
                                                         (sext 16 (i386-read-le p dispsize))))
                            (when (= base 5) (setq sseg 1))
                            (setq p (wrap 32 (+ p dispsize)))))
                         (t
                          (let ((base rm) (index 8) (scale 1) (dispsize (case mod (1 1) (2 4) (t 0))))
                            (declare (type u8 base index scale dispsize))
                            (setf (aref *ic-mem* i) 1)
                            (when (= rm 4)
                              (let ((sib (i386-byte p)))
                                (setq p (wrap 32 (+ p 1))
                                      scale (ash 1 (ldb (byte 2 6) sib))
                                      index (ldb (byte 3 3) sib)
                                      base (ldb (byte 3 0) sib))
                                (when (= index 4) (setq index 8))
                                (when (and (= mod 0) (= base 5)) (setq dispsize 4 base 8))))
                            (when (and (= mod 0) (= rm 5)) (setq base 8 dispsize 4))
                            (when (or (= base 4) (= base 5)) (setq sseg 1))
                            (setf (aref *ic-base* i) base (aref *ic-index* i) index (aref *ic-scale* i) scale
                                  (aref *ic-disp* i) (if (= dispsize 1)
                                                         (sext 8 (i386-read-le p 1))
                                                         (sext 32 (i386-read-le p dispsize))))
                            (setq p (wrap 32 (+ p dispsize)))))))))
              (setf (aref *ic-seg* i) (cond ((/= seg 8) seg) ((= sseg 1) 2) (t 3)))
              ;; a moffs (MOV A0-A3) is an offset of the address size
              (let ((isz (i386e imm e)))
                (declare (type u8 isz))
                (when (and (= map 0) (>= opc #xA0) (<= opc #xA3)) (setq isz (if (= a16 1) 2 4)))
                (setf (aref *ic-imm* i) (logior (i386-read-le p isz)
                                                (ash (i386-read-le (+ p isz) (i386e imm2 e)) 32)))
                (setq p (wrap 32 (+ p isz (i386e imm2 e)))))
              (setf (aref *ic-len* i) (wrap 8 (- p pc)))
              (let ((b (aref *i386-byteroles* form)) (h 0))
                (declare (type u8 h))
                (when (and (logbitp 0 b) (>= (aref *ic-reg* i) 4)) (setq h (logior h 1)))
                (when (and (logbitp 1 b) (= (aref *ic-mem* i) 0) (>= (aref *ic-rm* i) 4)) (setq h (logior h 2)))
                (setf (aref *ic-hi* i) h))))
          (setf (aref *ic-form* i) form)
          form)))

    (defun i386-fetch-sys (cpu pc d)
      "the cache slot of the instruction at linear PC with CS's D bit D, decoded now unless the slot holds it
       and its page's version is unchanged"
      (declare (type i386 cpu) (type u32 pc) (type u8 d))
      (let ((i (wrap 16 (logxor pc (ash pc -16)))) (ver (i386-code-version cpu pc)))
        (declare (type u32 i) (type u64 ver))
        (unless (and (= (aref *ic-pc* i) (+ pc 1 (ash d 40))) (= (aref *ic-ver* i) ver))
          (setf (aref *ic-pc* i) (+ pc 1 (ash d 40)) (aref *ic-ver* i) ver)
          (i386-decode-sys pc i d))
        i))))

(defun i386-fetch (pc)
  "the cache slot holding the decoded instruction at PC (decoded now if it isn't there); its form < 0
   when nothing decodes"
  (declare (type u32 pc))
  (let ((i (wrap 16 (logxor pc (ash pc -16)))))
    (declare (type u32 i))
    (unless (= (aref *ic-pc* i) (+ pc 1))
      (setf (aref *ic-pc* i) (+ pc 1))
      (i386-decode-into pc i))
    i))

;;; ---- AH..BH ------------------------------------------------------------------------------

(defun i386-hi-clash-p (hi r m memp roles)
  "the AH..BH register of one field (HI bit 0 reg, bit 1 r/m) is the other field's register of another size, which
   the trick of I386-HI-IN would change under it; a field that is an opcode extension (/digit) or memory names no
   register (ROLES: the form's *I386-BYTEROLES*)"
  (declare (type u8 hi r m memp roles))
  (or (and (= hi 2) (= r m) (logbitp 2 roles)) (and (= hi 1) (= memp 0) (= r m) (logbitp 3 roles))))

(defun i386-hi-in (cpu n)
  (declare (type i386 cpu) (type u8 n))
  (setf (aref (i386-gprs cpu) n) (dpb (ldb (byte 8 8) (aref (i386-gprs cpu) (- n 4))) (byte 8 0) (aref (i386-gprs cpu) n)))
  nil)

(defun i386-hi-out (cpu n saved orig)
  (declare (type i386 cpu) (type u8 n) (type u32 saved) (type u8 orig))
  (let ((b (ldb (byte 8 0) (aref (i386-gprs cpu) n))))
    (setf (aref (i386-gprs cpu) n) saved)
    (unless (= b orig)
      (setf (aref (i386-gprs cpu) (- n 4)) (dpb b (byte 8 8) (aref (i386-gprs cpu) (- n 4))))))
  nil)

;;; ---- the executor ------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun i386-exec-arm (f)
    (let* ((m (isa.x86:x86-mem-operand (x86f-operands f)))
           (mode (x86-mode :i386))
           (reg `(,(isa.x86:x86-fn-name (x86f-name f) mode) cpu ,@(isa.x86::x86-call-args f nil)))
           (mem (when m `(,(isa.x86:x86-mem-fn-name (x86f-name f) mode) cpu ,@(isa.x86::x86-call-args f t)))))
      `(,(x86f-index f)
        ,(cond ((x86f-absent f) '(setq absent t))
               ((x86f-unread f) '(setq unread t))
               ((not (isa.x86::x86-guest-runnable-p f)) '(setq unread t))
               ((and m (eq (third m) 'mem)) mem)
               (m `(if (= memp 1) ,mem ,reg))
               (t reg))))))

;; (i386-execute cpu form reg rm vvvv memp ea imm) -> 0 run, 1 its Operation isn't read, 2 the model
;; hasn't it
(defmacro define-i386-execute ()
  `(defun i386-execute (cpu form reg rm vvvv memp ea imm)
     (declare (type i386 cpu) (type (signed-byte 32) form) (type u8 reg rm vvvv memp) (type u32 ea) (type u64 imm)
              (ignorable reg rm vvvv memp ea imm))
     (let ((unread nil) (absent nil))
       (case form
         ,@(mapcar #'i386-exec-arm (i386-form-list))
         (otherwise (setq unread t)))
       (cond (absent 2) (unread 1) (t 0)))))

(define-i386-execute)

;;; ---- the step ---------------------------------------------------------------------------

(defun i386-seg-addr (cpu i a)
  "offset A in cache slot I's segment -> the linear address (a flat segment's base 0; FS's, GS's)"
  (declare (type i386 cpu) (type u32 i a))
  (case (aref *ic-seg* i)
    (1 (wrap 32 (+ a (i386-fsbase cpu))))
    (2 (wrap 32 (+ a (i386-gsbase cpu))))
    (otherwise a)))

(defun i386-ea (cpu i)
  "the effective address of cache slot I's memory operand"
  (declare (type i386 cpu) (type u32 i))
  (let* ((base (aref *ic-base* i)) (index (aref *ic-index* i)))
    (i386-seg-addr cpu i (wrap 32 (+ (if (= base 8) 0 (aref (i386-gprs cpu) base))
                                     (if (= index 8) 0 (* (aref (i386-gprs cpu) index) (aref *ic-scale* i)))
                                     (aref *ic-disp* i))))))

;; MOV A0-A3: the moffs is an offset in the segment, as a ModR/M displacement is ([SDM] "MOV", A0-A3:
;; "Move byte at (seg:offset) to AL" ...; the segment DS unless a prefix overrides it)
(defmacro i386-moffs-opc-p (e)
  `(and (= (i386e map ,e) 0) (>= (i386e opc ,e) #xA0) (<= (i386e opc ,e) #xA3)))

;; string instructions (MOVS ... SCAS: A4-A7, AA-AF of the one-byte map; INS and OUTS: 6C-6F, which REP
;; repeats too, [SDM] Vol. 2B "REP/REPE/REPZ/REPNE/REPNZ"), and those whose repetition stops on ZF (CMPS, SCAS)
(defmacro i386-string-opc-p (e)
  `(and (= (i386e map ,e) 0) (or (and (>= (i386e opc ,e) #xA4) (<= (i386e opc ,e) #xA7))
                                (and (>= (i386e opc ,e) #xAA) (<= (i386e opc ,e) #xAF))
                                (and (>= (i386e opc ,e) #x6C) (<= (i386e opc ,e) #x6F)))))
(defmacro i386-zf-string-p (e)
  `(or (= (i386e opc ,e) #xA6) (= (i386e opc ,e) #xA7) (= (i386e opc ,e) #xAE) (= (i386e opc ,e) #xAF)))

(defconstant +i386-refused+ 7)
(defconstant +i386-shut+ 8)

(build-case
  (:i386-sys
    (declaim (type (simple-array u32 (9)) *i386-snap*) (type u64 *i386-exceptions*))
    ;; the general registers and EFLAGS before an instruction: a fault puts them back, so that the
    ;; instruction can be run again after its handler (a fault's return address is the instruction itself,
    ;; Vol. 3A, 7.5)
    (defparameter *i386-snap* (make-array 9 :element-type 'u32 :initial-element 0))
    (defparameter *i386-exceptions* 0)

    (defun i386-snap-take (cpu)
      (declare (type i386 cpu))
      (dotimes (k 8) (setf (aref *i386-snap* k) (aref (i386-gprs cpu) k)))
      (setf (aref *i386-snap* 8) (i386-eflags cpu))
      nil)
    (defun i386-snap-back (cpu)
      (declare (type i386 cpu))
      (dotimes (k 8) (setf (aref (i386-gprs cpu) k) (aref *i386-snap* k)))
      (setf (i386-eflags cpu) (aref *i386-snap* 8))
      nil)

    (defun i386-fault-sys (cpu)
      "the fault the instruction at EIP raised delivered -> +I386-OK+, or +I386-SHUT+ (a shutdown)"
      (declare (type i386 cpu))
      (setq *i386-exceptions* (+ *i386-exceptions* 1))
      (if (= (i386-exception cpu) +i386-delivered+)
          (cond ((/= *i386-sys-refused* 0) +i386-refused+)
                (t (setf (i386-eip cpu) (i386-neip cpu)) +i386-ok+))
          (progn (i386-refuse +rf-shutdown+) +i386-shut+)))

    (defun i386-step-sys (cpu)
      "run the instruction at CS:EIP -> +I386-OK+ (run, or a fault it raised delivered to its handler), or a
       stop code (EIP stays at the instruction)"
      (declare (type i386 cpu))
      (setf (i386-fault cpu) 0 (i386-errcode cpu) 0)
      (let* ((d (if (i386-code32-p cpu) 1 0)) (eip (i386-eip cpu))
             (pc (wrap 32 (+ (aref (i386-sbase cpu) 1) eip)))
             (i (i386-fetch-sys cpu pc d)) (form (aref *ic-form* i)))
        (declare (type u8 d) (type u32 eip pc i) (type (signed-byte 32) form))
        (setq *i386-last-form* form)
        ;; the fetch faulted (a #PF of the code's page): nothing of it is kept
        (unless (= (i386-fault cpu) 0)
          (setf (aref *ic-pc* i) 0 (i386-neip cpu) eip)
          (return-from i386-step-sys (i386-fault-sys cpu)))
        (cond ((< form 0) +i386-undecoded+)
              ((and (/= (aref *ic-hi* i) 0)
                    (i386-hi-clash-p (aref *ic-hi* i) (aref *ic-reg* i) (aref *ic-rm* i) (aref *ic-mem* i) (aref *i386-byteroles* form)))
               +i386-hireg+)
              (t
               (let* ((len (aref *ic-len* i)) (o16 (aref *ic-o16* i)) (a16 (aref *ic-a16* i)) (sg (aref *ic-seg* i))
                      (fall (if (= d 1) (wrap 32 (+ eip len)) (logand (+ eip len) #xFFFF)))
                      (memp (aref *ic-mem* i)) (e (aref *i386-enc* form))
                      (off (if (= memp 1)
                               (let* ((base (aref *ic-base* i)) (index (aref *ic-index* i))
                                      (o (wrap 32 (+ (if (= base 8) 0 (aref (i386-gprs cpu) base))
                                                     (if (= index 8) 0 (* (aref (i386-gprs cpu) index) (aref *ic-scale* i)))
                                                     (aref *ic-disp* i)))))
                                 (declare (type u8 base index) (type u32 o))
                                 (if (= a16 1) (logand o #xFFFF) o))
                               0))
                      (ea (if (= memp 1) (wrap 32 (+ (aref (i386-sbase cpu) sg) off)) 0))
                      (st 0) (hi (aref *ic-hi* i)) (r (aref *ic-reg* i)) (m (aref *ic-rm* i))
                      (imm (if (i386-moffs-opc-p e)
                               (wrap 32 (+ (aref (i386-sbase cpu) sg) (aref *ic-imm* i)))
                               (aref *ic-imm* i)))
                      (sr (aref (i386-gprs cpu) r)) (sm (aref (i386-gprs cpu) m))
                      (hr (ldb (byte 8 8) (aref (i386-gprs cpu) (logand (- r 4) 7))))
                      (hm (ldb (byte 8 8) (aref (i386-gprs cpu) (logand (- m 4) 7)))))
                 (declare (type u8 len o16 a16 sg hi r m hr hm st memp) (type u32 fall off ea sr sm) (type u64 imm))
                 (setf (i386-neip cpu) fall (i386-farx cpu) 0 (i386-shadow cpu) 0
                       (i386-osize cpu) (if (= o16 1) 16 32) (i386-asize cpu) (if (= a16 1) 16 32)
                       (i386-dseg cpu) sg (i386-eoff cpu) off)
                 (i386-snap-take cpu)
                 (when (logbitp 0 hi) (i386-hi-in cpu r))
                 (when (and (logbitp 1 hi) (or (not (logbitp 0 hi)) (/= m r))) (i386-hi-in cpu m))
                 (if (and (/= (aref *ic-rep* i) 0) (i386-string-opc-p e))
                     ;; REP/REPE/REPNE: the count is CX or ECX by the address size; each repetition done is kept
                     (loop while (and (= st 0) (/= (if (= a16 1) (logand (aref (i386-gprs cpu) 1) #xFFFF) (aref (i386-gprs cpu) 1)) 0)
                                      (= (i386-fault cpu) 0) (= *i386-sys-refused* 0) (= *i386-port-refused* 0))
                           do (i386-snap-take cpu)
                              (setq st (i386-execute cpu form r m 0 memp ea imm))
                              (when (or (/= (i386-fault cpu) 0) (/= *i386-sys-refused* 0)) (return))
                              (let ((c (wrap 32 (- (aref (i386-gprs cpu) 1) 1))))
                                (declare (type u32 c))
                                (setf (aref (i386-gprs cpu) 1)
                                      (if (= a16 1) (logior (logand (aref (i386-gprs cpu) 1) #xFFFF0000) (logand c #xFFFF)) c)))
                              (when (and (i386-zf-string-p e)
                                         (if (= (aref *ic-rep* i) 1)
                                             (= (ldb (byte 1 6) (i386-eflags cpu)) 0)
                                             (= (ldb (byte 1 6) (i386-eflags cpu)) 1)))
                                (return)))
                     (setq st (i386-execute cpu form r m 0 memp ea imm)))
                 (when (logbitp 0 hi) (i386-hi-out cpu r sr hr))
                 (when (and (logbitp 1 hi) (or (not (logbitp 0 hi)) (/= m r))) (i386-hi-out cpu m sm hm))
                 (cond ((= st 1) (i386-snap-back cpu) +i386-unread+)
                       ((= st 2) (i386-snap-back cpu) (setf (i386-fault cpu) (+ +v-ud+ 1)) (i386-fault-sys cpu))
                       ((/= *i386-sys-refused* 0) (i386-snap-back cpu) +i386-refused+)
                       ((/= (i386-fault cpu) 0)
                        ;; a fault: the instruction undone, its handler entered with EIP the instruction's
                        (i386-snap-back cpu)
                        (i386-fault-sys cpu))
                       ((/= *i386-port-refused* 0) (i386-snap-back cpu) +i386-port+)
                       (t
                        ;; a near branch with a 16-bit operand size keeps 16 bits of its target, and so does
                        ;; any instruction in a 16-bit code segment but a branch with a 32-bit operand size
                        ;; (the branches' pages: "IF OperandSize = 16 THEN EIP := tempEIP AND 0000FFFFH")
                        (when (= (i386-farx cpu) 0)
                          (let ((branched (/= (i386-neip cpu) fall)))
                            (when (if (= d 0) (or (= o16 1) (not branched)) (and (= o16 1) branched))
                              (setf (i386-neip cpu) (logand (i386-neip cpu) #xFFFF)))))
                        (setf (i386-eip cpu) (i386-neip cpu))
                        +i386-ok+)))))))))

(defun i386-step (cpu)
  "run the instruction at EIP -> +I386-OK+ or a stop code (EIP stays at the instruction)"
  (declare (type i386 cpu))
  (build-case (:i386-sys (return-from i386-step (i386-step-sys cpu))))
  (let* ((pc (i386-eip cpu)) (i (i386-fetch pc)) (form (aref *ic-form* i)))
    (setq *i386-last-form* form)
    (cond ((< form 0) +i386-undecoded+)
          ((and (/= (aref *ic-hi* i) 0)
                (i386-hi-clash-p (aref *ic-hi* i) (aref *ic-reg* i) (aref *ic-rm* i) (aref *ic-mem* i) (aref *i386-byteroles* form)))
           +i386-hireg+)
          (t
           (setf (i386-neip cpu) (wrap 32 (+ pc (aref *ic-len* i))) (i386-fault cpu) 0)
           (let* ((memp (aref *ic-mem* i)) (ea (if (= memp 1) (i386-ea cpu i) 0)) (e (aref *i386-enc* form))
                  (st 0) (hi (aref *ic-hi* i)) (r (aref *ic-reg* i)) (m (aref *ic-rm* i))
                  (imm (if (i386-moffs-opc-p e) (i386-seg-addr cpu i (wrap 32 (aref *ic-imm* i))) (aref *ic-imm* i)))
                  (sr (aref (i386-gprs cpu) r)) (sm (aref (i386-gprs cpu) m))
                  (hr (ldb (byte 8 8) (aref (i386-gprs cpu) (logand (- r 4) 7))))
                  (hm (ldb (byte 8 8) (aref (i386-gprs cpu) (logand (- m 4) 7)))))
             (declare (type u8 hi r m hr hm st) (type u32 sr sm) (type u64 imm))
             (when (logbitp 0 hi) (i386-hi-in cpu r))
             (when (and (logbitp 1 hi) (or (not (logbitp 0 hi)) (/= m r))) (i386-hi-in cpu m))
             (if (and (/= (aref *ic-rep* i) 0) (i386-string-opc-p e))
                 ;; REP/REPE/REPNE ([SDM] "REP/REPE/REPZ/REPNE/REPNZ", Operation)
                 (loop while (and (= st 0) (/= (aref (i386-gprs cpu) 1) 0) (= (i386-fault cpu) 0))
                       do (setq st (i386-execute cpu form r m 0 memp ea imm))
                          (setf (aref (i386-gprs cpu) 1) (wrap 32 (- (aref (i386-gprs cpu) 1) 1)))
                          (when (and (i386-zf-string-p e)
                                     (if (= (aref *ic-rep* i) 1)
                                         (= (ldb (byte 1 6) (i386-eflags cpu)) 0)
                                         (= (ldb (byte 1 6) (i386-eflags cpu)) 1)))
                            (return)))
                 (setq st (i386-execute cpu form r m 0 memp ea imm)))
             (when (logbitp 0 hi) (i386-hi-out cpu r sr hr))
             (when (and (logbitp 1 hi) (or (not (logbitp 0 hi)) (/= m r))) (i386-hi-out cpu m sm hm))
             (cond ((= st 1) +i386-unread+)
                   ;; a form the model hasn't: #UD, as the processor raises it
                   ((= st 2) (setf (i386-fault cpu) 7) +i386-fault+)
                   ((/= (i386-fault cpu) 0) +i386-fault+)
                   ((/= *i386-port-refused* 0) +i386-port+)
                   (t (setf (i386-eip cpu) (i386-neip cpu)) +i386-ok+)))))))

;; (i386-say-form form): print form FORM's name (for a stop's report)
(defmacro define-i386-say-form ()
  `(defun i386-say-form (form)
     (declare (type (signed-byte 32) form))
     (case form
       ,@(mapcar (lambda (f) `(,(x86f-index f) (host-write-string ,(string-downcase (symbol-name (x86f-name f))))))
                 (i386-form-list))
       (otherwise (host-write-string "(none)")))
     nil))

(define-i386-say-form)
