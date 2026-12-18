;;;; rolllanes.lisp - a lane map written lane by lane is matched as the map.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The SDM's pseudocode of some forms is unrolled, one DPB a lane (the
;;;; generated EVEX VPMAXSW: lane 0 reads (wrap 16 src1), lane k
;;;; (bit-field src1 16k 16)), while the other encoding of the same
;;;; instruction is a VMAP. SIMP rolls such a chain into the VMAP
;;;; (match.lisp, ROLL-LANES), so the cover matches both encodings. Before,
;;;; 37 instructions had a tile the cover could not use (31 now can; the
;;;; four moves were no gap; VSQRTPS and VSQRTPD write MXCSR in each lane),
;;;; and VMAXSH got the VEX VPMAXSW (253) when the EVEX one costs 252.

(in-package :isel)

(defun unrolled (w n body-fn)
  "(wrap n (dpb lane-k (byte w k*w) ...)) of BODY-FN's lane k, from operands A and B"
  (let ((e 0))
    (dotimes (k (floor n w))
      (let ((a (if (= k 0) `(wrap ,w a) `(bit-field a ,(* k w) ,w)))
            (b (if (= k 0) `(wrap ,w b) `(bit-field b ,(* k w) ,w))))
        (setq e `(dpb ,(funcall body-fn a b k) (byte ,w ,(* k w)) ,e))))
    `(wrap ,n ,e)))

(defun head (x) (if (consp x) (car x) x))

(defun rolled (x)
  "X's SIMP, and whether the SAT prover finds it equal to X for every 128-bit A and B"
  (let ((r (simp x)))
    (values r (car (prove-same x r :fields '((a . 128) (b . 128)))))))

;; a 32-bit add in each of four lanes: the map
(multiple-value-bind (r p) (rolled (unrolled 32 128 (lambda (a b k) (declare (ignore k)) `(+ ,a ,b))))
  (format t "add: ~S ~S, the same as the map: ~:[no~;yes~]~%" (head r) p
          (equal r (simp '(vmap 32 (lambda (x y) (+ x y)) a b)))))
;; a signed maximum, lane 0 through SEXT of the whole operand
(multiple-value-bind (r p) (rolled (unrolled 16 128 (lambda (a b k)
                                   (let ((a (if (= k 0) '(sext 16 a) `(sext 16 ,a)))
                                         (b (if (= k 0) '(sext 16 b) `(sext 16 ,b))))
                                     `(if (> ,a ,b) ,a ,b)))))
  (format t "max: ~S ~S~%" (head r) p))
;; a part of each lane: the signed product of the low halves of 64-bit lanes (PMULDQ), lane 0 through
;; SEXT of the whole operand
(multiple-value-bind (r p) (rolled (unrolled 64 128 (lambda (a b k) (declare (ignore a b))
                                  (if (= k 0)
                                      '(* (sext 32 a) (sext 32 b))
                                      '(* (sext 32 (bit-field a 64 32)) (sext 32 (bit-field b 64 32)))))))
  (format t "low halves: ~S ~S~%" (head r) p))
;; a lane's sign bit (VPSRAVD past its count)
(multiple-value-bind (r p) (rolled (unrolled 32 128 (lambda (a b k)
                                  `(if (/= (bit-at a ,(+ (* 32 k) 31)) 0) (logior ,a ,b) ,b))))
  (format t "sign bit: ~S ~S~%" (head r) p))
;; not a map: lane k reads lane k+1 of A
(let ((r (simp (unrolled 32 128 (lambda (a b k) (declare (ignore a))
                                  `(+ (bit-field a ,(* 32 (mod (1+ k) 4)) 32) ,b))))))
  (format t "lanes crossed: ~S~%" (head r)))
;; not a map: each byte of B at the place A's byte gives (PSHUFB)
(let ((r (simp (unrolled 8 128 (lambda (a b k) (declare (ignore b k))
                                 `(bit-field b (* 8 (logand ,a 15)) 8))))))
  (format t "a byte at a computed place: ~S~%" (head r)))
;; not a map: lane 3 differs
(let ((r (simp (unrolled 32 128 (lambda (a b k) (if (= k 3) `(- ,a ,b) `(+ ,a ,b)))))))
  (format t "a lane differs: ~S~%" (head r)))

(with-isel-host ((isel-host :x86))
  (let ((tl (find 'isa.x86::vpmaxsw.xmm.xmm.xmm/m128~2 (funcall *tile-source*) :key (lambda (tl) (getf tl :op)))))
    (format t "the EVEX VPMAXSW tile: ~S~%" (head (tile-defined-body tl)))))
(let ((plan (second (assoc 'isa.ppc::vmaxsh (auto-pair-search 'isa.ppc::ppu :x86 :names (list 'isa.ppc::vmaxsh))))))
  (format t "vmaxsh: cost ~D, ~S~%" (first plan) (third (first (third plan)))))
