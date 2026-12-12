;;;; sem.lisp - the AGC Block II instructions: the opcode table and the semantics, from AGC4 Memo #9.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Each DEFAGC is a row of [M9] p.34 (the table of order codes, checked
;;;; against the etext [M9PS]) and its semantics from [M9] p.3 to p.21:
;;;;
;;;;   (defagc NAME ENCODING MCT (:asm ...) (:doc ...) BODY)
;;;;
;;;; ENCODING is the 17-bit decoded word, MSB first: RAW, EXT (the extracode
;;;; switch), the order code (bits 14-12 of B), then the quarter code QC
;;;; (bits 11-10) or the peripheral code PC (bits 11-9), and the address.
;;;; The pseudo-codes RELINT, INHINT and EXTEND need RAW = 1 (a word fetched
;;;; from memory): an INDEX sum of 4 is TC 4 ([E2052] 1-30). The decoder
;;;; takes the most specific row, so CCS (QC0) is before TCF (QC1-3), DV
;;;; before BZF, SU before BZMF, RESUME before INDEX. MCT is the time in
;;;; memory cycles; BZF and BZMF take 1 more when they do not branch.
;;;;
;;;; DAS, DXCH, DCA and DCS assemble as 20001+K, 52001+K, 30001+K and
;;;; 40001+K: "consider DAS as the operation code 20001, to which the address
;;;; is added" ([M9] p.8), because the low-order word K+1 is addressed first.
;;;; Their field is KP = K+1.
;;;;
;;;; "Set c(K) = b(K), re-editing" ([M9]): each instruction that reads K
;;;; writes the word back (RD-BACK), and a write to 0020-0023 edits it again.
;;;; MASK, DV and MP do not ([M9] p.11, p.12, p.14).
;;;; Extracodes reset the extracode switch, except INDEX ([M9] p.8, p.14).

(in-package :isa.agc)

;;; ---- ones' complement on the 16-bit write lines ---------------------------------------------

(declaim (inline add1c neg16 ovf16))

(defun add1c (x y)
  "the 16-bit ones' complement sum of X and Y: the carry out of bit 15 is added back (end-around)"
  (declare (type (unsigned-byte 16) x y))
  (let ((s (+ x y)))
    (declare (type (unsigned-byte 17) s))
    (the (unsigned-byte 16) (wrap 16 (+ (logand s #xFFFF) (ash s -16))))))

(defun neg16 (x)
  (declare (type (unsigned-byte 16) x))
  (the (unsigned-byte 16) (logxor x #xFFFF)))

(defun ovf16 (v)
  "the overflow of V as a 16-bit value: +1 (bits 15,14 = 01), -1 = 177776 (10), or +0"
  (declare (type (unsigned-byte 16) v))
  (the (unsigned-byte 16)
       (cond ((and (= (bit-at v 15) 0) (= (bit-at v 14) 1)) 1)
             ((and (= (bit-at v 15) 1) (= (bit-at v 14) 0)) #xFFFE)
             (t 0))))

(defun sign15 (s m)
  "the 15-bit word of sign S (0 or 1) and 14-bit magnitude M"
  (declare (type (unsigned-byte 8) s) (type (unsigned-byte 16) m))
  (the (unsigned-byte 16) (if (= s 1) (logxor m #x7FFF) m)))

(defun mag15 (w)
  "the 14-bit magnitude of the 15-bit word W"
  (declare (type (unsigned-byte 16) w))
  (the (unsigned-byte 16) (logand (if (= (bit-at w 14) 1) (logxor w #x7FFF) w) #x3FFF)))

;;; ---- the helpers of the bodies (CPU in scope) -----------------------------------------------

(defmacro rd (k) `(agc-read cpu ,k))
(defmacro wr (k v) `(agc-write cpu ,k ,v))

(defmacro rd-back (k)
  "b(K), written back: \"Set c(K) = b(K), re-editing if K is 0020-0023\""
  (let ((kk (gensym "K")) (v (gensym "V")))
    `(let* ((,kk ,k) (,v (rd ,kk)))
       (wr ,kk ,v)
       ,v)))

(defmacro take (k w raw)
  "B <- the word W (from the address K), Z <- K+1: the instruction gives the next word itself"
  `(setf (agc-b cpu) (correct ,w)
         (agc-s cpu) ,k
         (agc-z cpu) (wrap 16 (+ ,k 1))
         (agc-raw cpu) ,raw
         (agc-fetched cpu) 1))

(defmacro skip (n)
  "take the next instruction from I+1+N"
  `(branch-to (+ (reg z) ,n)))

(defmacro index-next (k)
  "INDEX: B <- [b(K) + c(I+1)]', fetched from Z ([M9] p.10)"
  `(let* ((v (rd-back ,k))
          (at (logand (reg z) #o7777))
          (w (rd at)))
     (take at (add1c v w) 0)))

(defun agc-rupt (cpu zz w vector)
  "the RUPT sequence: ZRUPT <- ZZ, BRUPT <- W, interrupts off until RESUME, next from VECTOR ([M9] p.21)"
  (declare (type agc cpu) (type (unsigned-byte 16) zz w vector))
  (agc-write cpu +zrupt+ zz)
  (agc-write cpu +brupt+ (ext16 w))
  (setf (agc-irupt cpu) 1)
  (take vector (agc-read cpu vector) 1)
  nil)

;;; ---- DV and MP --------------------------------------------------------------------------------

(defun agc-divide (cpu d)
  "DV: (A,L) / D ([M9] p.12, [E2052] 1-37, [AGCIS32] 32-112) -> 1, or 0 when the quotient is not defined"
  (declare (type agc cpu) (type (unsigned-byte 16) d))
  (let* ((a (correct (agc-a cpu))) (l (agc-l cpu)) (dw (correct d))
         (sa (bit-at a 14)) (sl (bit-at l 14)) (sd (bit-at dw 14))
         (ma (mag15 a)) (ml (mag15 l)) (md (mag15 dw))
         (azero (or (= a 0) (= a #x7FFF)))
         ;; the sign of the dividend: A's, or L's when A is +0 or -0
         (sn (if azero sl sa))
         (sq (logxor sn sd))
         ;; |A,L|: the magnitudes add when the signs agree
         (dd (cond (azero ml)
                   ((= sa sl) (+ (* ma 16384) ml))
                   (t (- (* ma 16384) ml))))
         (top (* md 16384)))
    (declare (type (unsigned-byte 8) sa sl sd sn sq) (type (unsigned-byte 16) a l dw ma ml md)
             (type (unsigned-byte 32) dd top))
    (cond ((< dd top)
           (let* ((q (floor dd md)) (r (- dd (* q md))))
             (declare (type (unsigned-byte 32) q r))
             (setf (agc-a cpu) (ext16 (sign15 sq q))
                   (agc-l cpu) (sign15 sn r))
             1))
          ;; |divisor| = |dividend|, or a divisor of +0 or -0: the largest
          ;; magnitude, the remainder the dividend ([E2052] 1-37, [AGCIS32] 32-112)
          ((or (= dd top) (= md 0))
           (setf (agc-a cpu) (ext16 (sign15 sq #x3FFF))
                 (agc-l cpu) (sign15 sn ma))
           1)
          (t 0))))

(defun agc-multiply (cpu k)
  "MP: (A,L) <- b(A) x c(K), the two words of one sign ([M9] p.14)"
  (declare (type agc cpu) (type (unsigned-byte 16) k))
  (let* ((a (correct (agc-a cpu))) (kw (correct (agc-read cpu k)))
         (sa (bit-at a 14)) (sk (bit-at kw 14))
         (p (* (mag15 a) (mag15 kw)))
         (azero (or (= a 0) (= a #x7FFF)))
         (kzero (or (= kw 0) (= kw #x7FFF)))
         ;; "A zero result is positive unless b(A) = +-0 and c(K) is non-zero
         ;; with the opposite sign"
         (s (if (/= p 0)
                (logxor sa sk)
                (if (and azero (not kzero) (/= sa sk)) 1 0))))
    (declare (type (unsigned-byte 16) a kw) (type (unsigned-byte 8) sa sk s) (type (unsigned-byte 32) p))
    (setf (agc-a cpu) (ext16 (sign15 s (ash p -14)))
          (agc-l cpu) (sign15 s (logand p #x3FFF))))
  nil)

;;; ---- the table --------------------------------------------------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defstruct (agc-op (:conc-name agc-op-)) name encoding mct extra)
  (defvar *agc-ops* nil "every row, the last defined first")
  (defun agc-ops () "every row, in table order" (reverse *agc-ops*)))

(defmacro defagc (name encoding mct &rest options-and-body)
  (let* ((opts (loop while (and (consp (car options-and-body)) (keywordp (caar options-and-body)))
                     collect (pop options-and-body)))
         (bits (remove #\Space encoding))
         (extra (char= (char bits 1) #\1)))
    `(progn
       (eval-when (:compile-toplevel :load-toplevel :execute)
         (setq *agc-ops* (cons (make-agc-op :name ',name :encoding ,encoding :mct ,mct :extra ,extra)
                               (remove ',name *agc-ops* :key #'agc-op-name))))
       (definsn agc ,name ,encoding ,@opts
         (setf (agc-mct cpu) (+ (agc-mct cpu) ,mct))
         ,@(when (and extra (not (eq name 'index-x))) '((setf (agc-ext cpu) 0)))
         ,@options-and-body)
       ',name)))

;;; ---- the basic instructions ([M9] p.3 to p.11) -----------------------------------------------

(defagc relint "1 0 000 000000000011" 1 (:asm "relint") (:doc "TC 3: allow interrupt")
  (setf (agc-inhint cpu) 0))
(defagc inhint "1 0 000 000000000100" 1 (:asm "inhint") (:doc "TC 4: inhibit interrupt")
  (setf (agc-inhint cpu) 1))
(defagc extend "1 0 000 000000000110" 1 (:asm "extend") (:doc "TC 6: set the extracode switch")
  (setf (agc-ext cpu) 1))

(defagc tc "- 0 000 k:12" 1 (:asm "tc" k)
  (:doc "c(Q) = I+1; take the next instruction from K. It is read before Q is written (TC0, [M9] p.35)")
  (let ((w (rd k)))
    (set-reg q (reg z))
    (take k w 1)))

(defagc ccs "- 0 001 00 k:10" 2 (:asm "ccs" k)
  (:doc "c(A) = DABS[b(K)]; next from I+1, I+2, I+3, I+4 for b(K) > +0, = +0, < -0, = -0")
  (let* ((v (rd-back k))
         (m (if (= (bit-at v 15) 1) (neg16 v) v)))
    (set-reg a (if (> m 1) (- m 1) 0))
    (skip (cond ((= v 0) 1) ((= v #xFFFF) 3) ((= (bit-at v 15) 1) 2) (t 0)))))

(defagc tcf "- 0 001 k:12" 1 (:asm "tcf" k) (:doc "take the next instruction from K (QC1-3)")
  (branch-to k))

(defagc das "- 0 010 00 kp:10" 3 (:asm "das" kp)
  (:doc "c(K,K+1) = b(A,L) + b(K,K+1); if K /= 0, c(L) = +0 and c(A) = the net overflow")
  (let* ((k (wrap 10 (- kp 1)))
         (lo (add1c (ext16 (reg l)) (rd kp)))
         (hi (add1c (add1c (reg a) (rd k)) (ovf16 lo))))
    (wr kp lo)
    (wr k hi)
    (when (/= k 0)
      (set-reg l 0)
      (set-reg a (ovf16 hi)))))

(defagc lxch "- 0 010 01 k:10" 2 (:asm "lxch" k) (:doc "c(L) = b'(K); c(K) = b(L)")
  (let ((v (rd k)) (old (reg l)))
    (set-reg l (correct v))
    (wr k (ext16 old))))

(defagc incr "- 0 010 10 k:10" 2 (:asm "incr" k) (:doc "c(K) = b(K) + 1, ones' complement")
  (wr k (add1c (rd k) 1)))

(defagc ads "- 0 010 11 k:10" 2 (:asm "ads" k) (:doc "c(A), c(K) = b(K) + b(A)")
  (let ((s (add1c (rd k) (reg a))))
    (set-reg a s)
    (wr k s)))

(defagc ca "- 0 011 k:12" 2 (:asm "ca" k) (:doc "c(A) = b(K)")
  (set-reg a (rd-back k)))

(defagc cs "- 0 100 k:12" 2 (:asm "cs" k) (:doc "c(A) = -b(K)")
  (set-reg a (neg16 (rd-back k))))

(defagc resume "- 0 101 00 0000001111" 2 (:asm "resume")
  (:doc "INDEX 17: c(Z) = c(0015); c(0017) is the next instruction")
  (let ((zz (rd +zrupt+)))
    (take (wrap 16 (- zz 1)) (rd +brupt+) 0)
    (setf (agc-irupt cpu) 0)))

(defagc index "- 0 101 00 k:10" 2 (:asm "index" k) (:doc "use [b(K) + c(I+1)]' as the next instruction")
  (index-next k))

(defagc dxch "- 0 101 01 kp:10" 3 (:asm "dxch" kp) (:doc "c(A,L) = b(K,K+1); c(K,K+1) = b(A,L)")
  (let* ((k (wrap 10 (- kp 1)))
         (vlo (rd kp)) (vhi (rd k))
         (oa (reg a)) (ol (reg l)))
    (wr kp (ext16 ol))
    (wr k oa)
    (set-reg a vhi)
    (set-reg l (correct vlo))))

(defagc ts "- 0 101 10 k:10" 2 (:asm "ts" k)
  (:doc "c(K) = b(A); on overflow c(A) = +1 or -1 and next from I+2 (TS A keeps A; TS Z does not skip)")
  (let* ((v (reg a)) (o (ovf16 v)))
    (wr k v)
    (when (/= o 0)
      (when (/= k 0) (set-reg a o))
      (when (/= k 5) (skip 1)))))

(defagc xch "- 0 101 11 k:10" 2 (:asm "xch" k) (:doc "c(A) = b(K); c(K) = b(A)")
  (let ((v (rd k)) (old (reg a)))
    (wr k old)
    (set-reg a v)))

(defagc ad "- 0 110 k:12" 2 (:asm "ad" k) (:doc "c(A) = b(A) + b(K)")
  (set-reg a (add1c (reg a) (rd-back k))))

(defagc mask "- 0 111 k:12" 2 (:asm "mask" k) (:doc "c(A) = b(A) AND c(K); no re-editing")
  (set-reg a (logand (reg a) (rd k))))

;;; ---- the extracodes ([M9] p.11 to p.14) ------------------------------------------------------

(defagc read-ch "- 1 000 000 kc:9" 2 (:asm "read" kc) (:doc "c(A) = c(KC)")
  (set-reg a (agc-read-channel cpu kc)))
(defagc write-ch "- 1 000 001 kc:9" 2 (:asm "write" kc) (:doc "c(KC) = c(A)")
  (agc-write-channel cpu kc (reg a)))
(defagc rand "- 1 000 010 kc:9" 2 (:asm "rand" kc) (:doc "c(A) = b(A) AND c(KC)")
  (set-reg a (logand (reg a) (agc-read-channel cpu kc))))
(defagc wand "- 1 000 011 kc:9" 2 (:asm "wand" kc) (:doc "c(KC), c(A) = b(A) AND b(KC)")
  (let ((v (logand (reg a) (agc-read-channel cpu kc))))
    (agc-write-channel cpu kc v)
    (set-reg a v)))
(defagc ror "- 1 000 100 kc:9" 2 (:asm "ror" kc) (:doc "c(A) = b(A) OR c(KC)")
  (set-reg a (logior (reg a) (agc-read-channel cpu kc))))
(defagc wor "- 1 000 101 kc:9" 2 (:asm "wor" kc) (:doc "c(KC), c(A) = b(A) OR b(KC)")
  (let ((v (logior (reg a) (agc-read-channel cpu kc))))
    (agc-write-channel cpu kc v)
    (set-reg a v)))
(defagc rxor "- 1 000 110 kc:9" 2 (:asm "rxor" kc) (:doc "c(A) = b(A) XOR c(KC)")
  (set-reg a (logxor (reg a) (agc-read-channel cpu kc))))
(defagc edrupt "- 1 000 111 kc:9" 3 (:asm "edrupt" kc)
  (:doc "for machine checkout: a RUPT to address 0 ([VAGC-ALM], a secondary source)")
  (let* ((at (logand (reg z) #o7777)) (w (rd at)))
    (agc-rupt cpu (wrap 16 (+ at 1)) (correct w) 0)))

(defagc dv "- 1 001 00 k:10" 6 (:asm "dv" k) (:doc "c(A) = b(A,L) / c(K); c(L) = the remainder")
  (if (= (agc-divide cpu (rd k)) 0)
      (raise :undefined :address (insn-pc))
      nil))

(defagc bzf "- 1 001 k:12" 1 (:asm "bzf" k) (:doc "if c(A) = +0 or -0, next from K (1 MCT); else I+1 (2 MCT)")
  (if (or (= (reg a) 0) (= (reg a) #xFFFF))
      (branch-to k)
      (setf (agc-mct cpu) (+ (agc-mct cpu) 1))))

(defagc msu "- 1 010 00 k:10" 2 (:asm "msu" k)
  (:doc "c(A) = b(A) - b(K) as two's complement, decremented when negative, not corrected")
  (let* ((x (correct (reg a))) (y (correct (rd-back k)))
         (d (wrap 16 (- x y))))
    (set-reg a (if (= (bit-at d 15) 1) (wrap 16 (- d 1)) d))))

(defagc qxch "- 1 010 01 k:10" 2 (:asm "qxch" k) (:doc "c(Q) = b(K); c(K) = b(Q)")
  (let ((v (rd k)) (old (reg q)))
    (set-reg q v)
    (wr k old)))

(defagc aug "- 1 010 10 k:10" 2 (:asm "aug" k) (:doc "b(K) >= +0: c(K) = b(K) + 1; b(K) <= -0: c(K) = b(K) - 1")
  (let ((v (rd k)))
    (wr k (add1c v (if (= (bit-at v 15) 0) 1 #xFFFE)))))

(defagc dim "- 1 010 11 k:10" 2 (:asm "dim" k)
  (:doc "b(K) > +0: c(K) = b(K) - 1; < -0: b(K) + 1; +-0 kept. The adder's sum: DIM of +1 is -0 (DIM0, MONEX)")
  (let ((v (rd k)))
    (wr k (cond ((or (= v 0) (= v #xFFFF)) v)
                ((= (bit-at v 15) 0) (add1c v #xFFFE))
                (t (add1c v 1))))))

(defagc dca "- 1 011 kp:12" 3 (:asm "dca" kp) (:doc "c(A,L) = b(K,K+1)")
  (let* ((k (wrap 12 (- kp 1)))
         (lo (rd-back kp)) (hi (rd-back k)))
    (set-reg a hi)
    (set-reg l (correct lo))))

(defagc dcs "- 1 100 kp:12" 3 (:asm "dcs" kp) (:doc "c(A,L) = -b(K,K+1)")
  (let* ((k (wrap 12 (- kp 1)))
         (lo (rd-back kp)) (hi (rd-back k)))
    (set-reg a (neg16 hi))
    (set-reg l (correct (neg16 lo)))))

(defagc index-x "- 1 101 k:12" 2 (:asm "index" k)
  (:doc "INDEX as an extracode: the switch stays on; never RESUME ([M9] p.14)")
  (index-next k))

(defagc su "- 1 110 00 k:10" 2 (:asm "su" k) (:doc "c(A) = b(A) - b(K)")
  (set-reg a (add1c (reg a) (neg16 (rd-back k)))))

(defagc bzmf "- 1 110 k:12" 1 (:asm "bzmf" k)
  (:doc "if c(A) <= +0 (+0, -0 or negative), next from K (1 MCT); else I+1 (2 MCT)")
  (if (or (= (reg a) 0) (= (bit-at (reg a) 15) 1))
      (branch-to k)
      (setf (agc-mct cpu) (+ (agc-mct cpu) 1))))

(defagc mp "- 1 111 k:12" 3 (:asm "mp" k) (:doc "c(A,L) = b(A) x c(K); no re-editing")
  (agc-multiply cpu k))
