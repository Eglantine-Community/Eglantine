;;;; gpukern.lisp - the engines' own loops as GPU kernels: entries of a kit over holecore's and stokecore's
;;;; functions (src/isel/holecore.lisp, src/isel/stokecore.lisp), for gpukern_run.c to run on the CPU and on
;;;; the GPU and compare (tests/isel/gpukern.cmake). The loops are recognised (--recognise): the hole lookup's
;;;; fits (HLK-HOLES, an item HLK-FIT-ITEM) and STOKE's chains (STKC-SEARCH, an item STKK-CHAIN-ITEM).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isel)

;;; ---- holecore: a DB of N terms of random columns, and the column a lookup asks for ----

(define-entry hk_setup "hk_setup" (seed n w ask)
  "DB 0 of N terms of W bits (8 to 64), every 7th a constant, of columns from SEED; the column asked: term
   ASK's, xored with #x5A"
  (declare (type (unsigned-byte 64) seed) (type (unsigned-byte 32) n w ask))
  (let ((s seed) (m (hlk-mask w)))
    (declare (type (unsigned-byte 64) s m))
    (setf (hlcs db-t0 0) 0 (hlcs db-n 0) n (hlcs db-w 0) w (hlcs db-h0 0) 0 (hlcs db-hcap 0) 1 (hlcs slot 0) 0)
    (dotimes (i n)
      (setf (hlcs t-op i) (if (= (mod i 7) 0) +hlr-const+ +hlr-add+) (hlcs t-cost i) (mod i 3))
      (dotimes (p +hl-p+)
        (setq s (hlk-u64 (+ s #x9E3779B97F4A7C15)))
        ;; a few columns of one value, or of a value's affine images: fits the lookup finds
        (setf (hlcs t-col (+ (* i +hl-p+) p))
              (logand m (case (mod i 5)
                          (0 (hlk-splitmix s))
                          (1 (hlk-u64 (+ (* 3 p) 7)))
                          (2 (logand (hlk-splitmix s) #xF0F0F0F0F0F0F0F0))
                          (3 (logior (hlk-splitmix s) 1))
                          (t (hlk-u64 (* p #x10001))))))))
    (dotimes (p +hl-p+)
      (setf (hlcs tcol p) (logand (logxor (hlcs t-col (+ (* (min ask (- n 1)) +hl-p+) p)) #x5A) m))))
  0)

(define-entry hk_holes "hk_holes" (max)
  (declare (type (unsigned-byte 32) max))
  (hlc-holes 0 max))

(define-entry hk_fit "hk_fit" (k i)
  "fit K (xor, and, or, affine a, affine b) of term I"
  (declare (type (unsigned-byte 32) k i))
  (case k (0 (hlcs f-xor i)) (1 (hlcs f-and i)) (2 (hlcs f-or i)) (3 (hlcs f-aa i)) (t (hlcs f-ab i))))

(define-entry hk_hit "hk_hit" (h k)
  "hit H's kind (K 0), term (1), cost (2), a (3), b (4)"
  (declare (type (unsigned-byte 32) h k))
  (case k (0 (hlcs h-kind h)) (1 (hlcs h-term h)) (2 (hlcs h-cost h)) (3 (hlcs h-a h)) (t (hlcs h-b h))))

;;; ---- stokecore: a search of the tests of a target, its chains and hits ----

(define-entry sk_begin "sk_begin" (width np len steps nchains seed bmi1 cmp)
  (declare (type (signed-byte 32) width np len) (type (unsigned-byte 32) steps nchains bmi1 cmp)
           (type (unsigned-byte 64) seed))
  (stkc-begin width np len steps nchains seed bmi1 cmp))

(define-entry sk_test "sk_test" (tst p v)
  (declare (type (unsigned-byte 32) tst p) (type (unsigned-byte 64) v))
  (stkc-test-in tst p v))

(define-entry sk_result "sk_result" (tst v)
  (declare (type (unsigned-byte 32) tst) (type (unsigned-byte 64) v))
  (stkc-test-out tst v))

(define-entry sk_search "sk_search" () (stkc-search))

(define-entry sk_chain "sk_chain" (cid k)
  (declare (type (unsigned-byte 32) cid k))
  (stkc-out cid k))

(define-entry sk_hit "sk_hit" (h k)
  (declare (type (unsigned-byte 32) h k))
  (stkc-hit h k))

(define-entry sk_slot "sk_slot" (p i k)
  "slot I of pool program P: its opcode (K 0), operand Q's kind (1 + Q), index (4 + Q), constant (7 + Q)"
  (declare (type (unsigned-byte 32) p i k))
  (cond ((= k 0) (stkc-p-op p i))
        ((< k 4) (stkc-p-kind p i (- k 1)))
        ((< k 7) (stkc-p-ix p i (- k 4)))
        (t (stkc-p-k p i (- k 7)))))

;;; ---- a body that is no leaf, of the test's own: calls inlined, a DOTIMES, a LOOP WHILE, a LOOP FOR DOWNTO, a
;;; BLOCK left from inside a loop, a CASE, 64-bit arithmetic, a store (defstore) whose arrays are buffers and
;;; whose counters are parameters ----

(defconstant +gk-n+ 4096)
(defconstant +gk-tmp+ (* 4096 8))
(defstore gks *gks*
  (len) (mask nil (unsigned-byte 64)) (seed nil (unsigned-byte 64))
  (in +gk-n+ (unsigned-byte 64)) (out +gk-n+ (unsigned-byte 64)) (cnt +gk-n+ (unsigned-byte 8))
  (tmp +gk-tmp+))

(defmacro gks (slot &optional (index nil index-p))
  (let ((reader (intern (format nil "GKS-~A" slot) :isel)))
    (if index-p `(aref (,reader *gks*) ,index) `(,reader *gks*))))

(defun gk-mix (x)
  "xorshift64*'s step"
  (declare (type (unsigned-byte 64) x))
  (let ((y (logxor x (ash x -12))))
    (declare (type (unsigned-byte 64) y))
    (setq y (logxor y (logand #xFFFFFFFFFFFFFFFF (ash y 25))))
    (setq y (logxor y (ash y -27)))
    (logand #xFFFFFFFFFFFFFFFF (* y #x2545F4914F6CDD1D))))

(defun gk-popcount (v)
  (declare (type (unsigned-byte 64) v))
  (let ((n 0))
    (declare (type (unsigned-byte 32) n))
    (loop while (/= v 0) do (setq v (logand v (logand #xFFFFFFFFFFFFFFFF (- v 1))) n (+ n 1)))
    n))

(defun gk-last-odd (t0 len)
  "the last of the LEN values from T0 that is odd, or LEN"
  (declare (type (unsigned-byte 32) t0 len))
  (block found
    (loop for k from (- len 1) downto 0
          do (when (oddp (gks tmp (+ t0 k))) (return-from found k)))
    len))

(defun gk-item (i)
  (declare (type (unsigned-byte 32) i))
  (let ((x (logxor (gks in i) (gks seed))) (len (gks len)) (t0 (* i 8)))
    (declare (type (unsigned-byte 64) x) (type (unsigned-byte 32) len t0))
    (dotimes (k len)
      (setq x (gk-mix x))
      (setf (gks tmp (+ t0 k)) (logand x #xFFFFFFFF)))
    (setf (gks cnt i) (gk-popcount (logand x (gks mask))))
    (setf (gks out i)
          (case (gk-last-odd t0 len)
            (0 x)
            (1 (logxor x #xFFFFFFFFFFFFFFFF))
            (t (logand #xFFFFFFFFFFFFFFFF (+ x (gk-last-odd t0 len))))))
    0))

(define-entry gk_init "gk_init" (seed len mask)
  (declare (type (unsigned-byte 64) seed mask) (type (unsigned-byte 32) len))
  (setf (gks seed) seed (gks len) len (gks mask) mask)
  (dotimes (i +gk-n+)
    (setf (gks in i) (logand #xFFFFFFFFFFFFFFFF (* (+ i 1) #x9E3779B97F4A7C15)) (gks out i) 0 (gks cnt i) 0))
  (dotimes (i +gk-tmp+) (setf (gks tmp i) 0))
  0)

(define-entry gk_out "gk_out" (i) (declare (type (unsigned-byte 32) i)) (gks out i))
(define-entry gk_cnt "gk_cnt" (i) (declare (type (unsigned-byte 32) i)) (gks cnt i))
(define-entry gk_tmp "gk_tmp" (i) (declare (type (unsigned-byte 32) i)) (gks tmp i))

(define-entry gk_run "gk_run" (n)
  (declare (type (unsigned-byte 32) n))
  (dotimes (i n)
    (declare (independent))
    (gk-item i))
  0)

;;; ---- an iteration that fails a check of its C (an index past its array): the GPU's results dropped, the CPU
;;; runs the loop and traps where the C does ----

(declaim (type (simple-array (unsigned-byte 32) (4096)) *gk-small*))
(defvar *gk-small* (make-array 4096 :element-type '(unsigned-byte 32) :initial-element 0))
(define-entry gk_small "gk_small" (i) (declare (type (unsigned-byte 32) i)) (aref *gk-small* i))
(define-entry gk_small_set "gk_small_set" (i v)
  (declare (type (unsigned-byte 32) i v))
  (setf (aref *gk-small* i) v)
  0)
(define-entry gk_trap "gk_trap" (n over)
  (declare (type (unsigned-byte 32) n over))
  (dotimes (i n)
    (declare (independent))
    (let ((x (gk-mix (+ i 1))))
      (declare (type (unsigned-byte 64) x))
      (setf (aref *gk-small* (if (= i over) (+ i 4096) i)) (logand x #xFFFFFFFF))))
  0)
