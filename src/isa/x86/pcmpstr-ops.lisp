;;;; pcmpstr-ops.lisp - x86-64 PCMP{E,I}STR{I,M} helper functions (SDM Vol. 2B, section 4.1).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded before gen/sse.lisp so generated PCMP{E,I}STR{I,M} bodies and
;;;; pcmpstr.lisp's REX.W/VEX.W1 overrides share the same implementation.

(in-package :isa.x86)

(defun x86-pcmpstr-elt (v i imm)
  "element I of V as the control byte IMM says (bytes or words, signed or not) -> its value, s32"
  (declare (type (unsigned-byte 128) v) (type u64 i imm))
  (if (logbitp 0 imm)
      (let ((w (bit-field v (* 16 i) 16))) (if (logbitp 1 imm) (sext 16 w) w))
      (let ((b (bit-field v (* 8 i) 8))) (if (logbitp 1 imm) (sext 8 b) b))))

(defun x86-pcmpstr-implicit (v imm)
  "the index of V's first zero element, or the element count"
  (declare (type (unsigned-byte 128) v) (type u64 imm))
  (let ((n (if (logbitp 0 imm) 8 16)) (len 0) (more 1))
    (declare (type u64 n len more))
    (setq len n)
    (dotimes (i n)
      (when (and (= more 1) (= (x86-pcmpstr-elt v i imm) 0))
        (setq len i more 0)))
    len))

(defun x86-pcmpstr-explicit (r imm wide)
  "|R|, at most the element count: R a signed 32-bit length (EAX, EDX), or 64-bit with WIDE 1 (RAX, RDX)"
  (declare (type u64 r imm wide))
  (let ((n (if (logbitp 0 imm) 8 16)) (s (if (= wide 1) (sext 64 r) (sext 32 (wrap 32 r)))))
    (declare (type s64 n s))
    ;; saturated before the negation: -(-2^63) has no s64
    (cond ((or (>= s n) (<= s (- n))) n)
          ((< s 0) (- s))
          (t s))))

(defun x86-pcmpstr-bool (a b i j la lb imm)
  "BoolRes[I,J] of xmm1 A (length LA) and xmm2 B (length LB), forced past the lengths -> 0 or 1"
  (declare (type (unsigned-byte 128) a b) (type u64 i j la lb imm))
  (let ((agg (ldb (byte 2 2) imm)) (av (< i la)) (bv (< j lb)))
    (cond ((and (not av) (not bv)) (if (>= agg 2) 1 0))
          ((not av) (if (= agg 3) 1 0))
          ((not bv) 0)
          ((= agg 1)
           (let ((x (x86-pcmpstr-elt a i imm)) (y (x86-pcmpstr-elt b j imm)))
             (if (if (logbitp 0 i) (<= y x) (>= y x)) 1 0)))
          (t (if (= (x86-pcmpstr-elt a i imm) (x86-pcmpstr-elt b j imm)) 1 0)))))

(defun x86-pcmpstr (a b la lb imm)
  "IntRes2 of xmm1 A and xmm2 B of lengths LA and LB under the control byte IMM"
  (declare (type (unsigned-byte 128) a b) (type u64 la lb imm))
  (let ((n (if (logbitp 0 imm) 8 16)) (agg (ldb (byte 2 2) imm)) (r 0))
    (declare (type u64 n agg r))
    (dotimes (j n)
      (let ((bit 0))
        (declare (type u64 bit))
        (case agg
          (0 (dotimes (i n) (setq bit (logior bit (x86-pcmpstr-bool a b i j la lb imm)))))
          (1 (dotimes (k (floor n 2))
               (setq bit (logior bit (logand (x86-pcmpstr-bool a b (* 2 k) j la lb imm)
                                             (x86-pcmpstr-bool a b (+ (* 2 k) 1) j la lb imm))))))
          (2 (setq bit (x86-pcmpstr-bool a b j j la lb imm)))
          (otherwise
           (setq bit 1)
           (dotimes (k (- n j)) (setq bit (logand bit (x86-pcmpstr-bool a b k (+ j k) la lb imm))))))
        (setq r (logior r (ash bit j)))))
    (case (ldb (byte 2 4) imm)
      (1 (logxor r (- (ash 1 n) 1)))
      (3 (logxor r (- (ash 1 (min lb n)) 1)))
      (otherwise r))))

(defun x86-pcmpstr-index (r imm)
  "ECX of IntRes2 R: its least (imm8 [6] clear) or most significant set bit, or the element count"
  (declare (type u64 r imm))
  (let ((n (if (logbitp 0 imm) 8 16)) (x 0))
    (declare (type u64 n x))
    (setq x n)
    (dotimes (i n)
      (when (logbitp i r)
        (when (or (logbitp 6 imm) (= x n)) (setq x i))))
    x))

(defun x86-pcmpstr-mask (r imm)
  "XMM0 of IntRes2 R: the bits zero-extended (imm8 [6] clear), or each made its element's all ones"
  (declare (type u64 r imm))
  (if (not (logbitp 6 imm))
      r
      (let ((m 0) (w (if (logbitp 0 imm) 16 8)) (n (if (logbitp 0 imm) 8 16)))
        (declare (type (unsigned-byte 128) m) (type u64 w n))
        (dotimes (i n)
          (when (logbitp i r)
            (setq m (logior m (ash (- (ash 1 w) 1) (* w i))))))
        m)))

(defmacro x86-pcmpstr-exec (explicit index dest src1 src2 &optional (wide 0))
  "execute PCMP{E,I}STR{I,M} (SDM Vol. 2B section 4.1) on DEST, SRC1 and imm8 SRC2"
  `(let ((la 0) (lb 0) (r 0))
     (setq la ,(if explicit `(x86-pcmpstr-explicit rax ,src2 ,wide) `(x86-pcmpstr-implicit ,dest ,src2))
           lb ,(if explicit `(x86-pcmpstr-explicit rdx ,src2 ,wide) `(x86-pcmpstr-implicit ,src1 ,src2)))
     (setq r (x86-pcmpstr ,dest ,src1 la lb ,src2))
     ,(if index
          `(setq rcx (x86-pcmpstr-index r ,src2))
          `(setq res (x86-pcmpstr-mask r ,src2)))
     (setq cf (if (= r 0) 0 1)
           zf (if (< lb (if (logbitp 0 ,src2) 8 16)) 1 0)
           sf (if (< la (if (logbitp 0 ,src2) 8 16)) 1 0)
           of (logand r 1) af 0 pf 0)))
