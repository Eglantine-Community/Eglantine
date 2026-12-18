;;;; stokecore.lisp - STOKE's MCMC chains [STOKE13], in the static subset.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A chain is a Metropolis-Hastings walk [METROPOLIS53] [HASTINGS70] over straight-line
;;;; programs of +STK-MAXLEN+ slots: each step changes the current program at random (an opcode,
;;;; an operand, a swap of two slots, a slot on or off, a constant), and keeps the change when its
;;;; cost is lower, or else with probability exp(-beta * the cost difference). The cost is the
;;;; distance from the tests (Hamming bits, per test) and the price of the live slots. The steps,
;;;; the PRNG (xorshift64* [VIGNA-XORSHIFT]), the fixed-point costs (+STK-UNIT+ ticks a
;;;; unit) and the acceptance test with its integer exp(-d) are those of ucas src/stoch.c [UCAS]
;;;; as tools/ctil/src/stoke.c had them, which this file replaces: one seed gives one result.
;;;;
;;;; The chains are independent: STKK-CHAIN-ITEM is chain CID, a function of its index that reads
;;;; the configuration and the tests from the store and writes only the store's slots of CID (its
;;;; programs, PRNG state, scratch and its output). It is the kernel. STKK-COLLECT then takes the
;;;; chains' best programs in chain order, as the C did: normalized to their live slots,
;;;; duplicates out, sorted by (price, live slots, hash), +STK-MAXHITS+ at most.
;;;;
;;;; The GPU: stoke.c ran the chains on a Vulkan device too (stoke_vk.c, stoke.comp, a GLSL copy of
;;;; the chain). That copy is gone. The kernel comes back to the GPU through ctil's kernel dispatch,
;;;; which lowers a marked kernel to the build's GPU and chooses the CPU or the GPU per dispatch
;;;; from cost models. Until that exists, the chains run on the CPU, whatever backend the caller
;;;; asks for (stoke.lisp's %STOKE-SEARCH says :CPU).
;;;;
;;;; This file is an engine (docs/ctil.md, "Engines"). ctil lowers the entries (STKC-...) to C and
;;;; runs that C in their place; ECL runs this Lisp. Entries take and give integers only:
;;;; stoke.lisp's %STOKE-SEARCH puts the configuration, the tests and the start program in with one
;;;; call for each value, and reads each hit out with one call for each field.

(in-package :isel)

;;; ---- capacities ---------------------------------------------------------------------------

;; stoke.c's own limits: slots, inputs, tests, hits, the constant pool. A caller that gives more
;; tests than +STK-MAXT+ gets the first +STK-MAXT+, as from the C.
(defconstant +stk-maxlen+ 12 "slots of a program")
(defconstant +stk-maxp+ 4 "inputs")
(defconstant +stk-maxt+ 64 "tests")
(defconstant +stk-maxhits+ 16 "hits kept")
(defconstant +stk-maxpool+ 24 "constants of the pool")
(defconstant +stk-nop+ 20 "opcodes, UNUSED included")
;; The chains, which the C allocated: measured with the C on the isel tests that use STOKE (stoke:
;; 9 searches, port: 122) and the PPU -> x86-64 search (21), at most 16 chains and 25 tests in one
;; search. PASSPLAN-LOOP-COUNT picks up to 256 chains from the pass's effort budget and runtime
;; device prices; a search of more chains is not run (+STK-FULL-CHAINS+), and %STOKE-SEARCH answers no hits.
(defconstant +stk-chains+ 256 "chains of a search")
(defconstant +stk-progs+ (+ 2 16 (* 3 256)) "programs: the start, the scratch, the hits, 3 of each chain")
(defconstant +stk-slots+ (* (+ 2 16 (* 3 256)) 12) "their slots")
(defconstant +stk-chain-slots+ (* (+ 256 1) 12) "a chain's scratch slots, and the collection's")
(defconstant +stk-tin+ (* 64 4) "the tests' inputs")

;;; ---- codes ----------------------------------------------------------------------------------

(defconstant +stk-unit+ 64 "a cost unit (1.0 cycle) in ticks: stoke.h's CTIL_ST_COST_UNIT")

;; why a search did not run (STKC-FAILED)
(defconstant +stk-full-chains+ 1 "+STK-CHAINS+")

;; an opcode (stoke.h's enum ctil_stoke_op)
(defconstant +stko-unused+ 0)
(defconstant +stko-add+ 1 "a + b")
(defconstant +stko-sub+ 2 "a - b")
(defconstant +stko-mul+ 3 "a * b")
(defconstant +stko-and+ 4 "a & b")
(defconstant +stko-or+ 5 "a | b")
(defconstant +stko-xor+ 6 "a ^ b")
(defconstant +stko-shl+ 7 "a << b; bad when b >= the width")
(defconstant +stko-shr+ 8 "logical a >> b; bad when b >= the width")
(defconstant +stko-sar+ 9 "arithmetic a >> b; bad when b >= the width")
(defconstant +stko-not+ 10 "~a")
(defconstant +stko-neg+ 11 "-a")
(defconstant +stko-andn+ 12 "~a & b (BMI1)")
(defconstant +stko-blsr+ 13 "a & (a - 1) (BMI1)")
(defconstant +stko-blsi+ 14 "a & -a (BMI1)")
(defconstant +stko-blsmsk+ 15 "a ^ (a - 1) (BMI1)")
(defconstant +stko-ltu+ 16 "a < b unsigned: 1 or 0")
(defconstant +stko-lts+ 17 "a < b signed: 1 or 0")
(defconstant +stko-eq+ 18 "a = b: 1 or 0")
(defconstant +stko-sel+ 19 "a /= 0 ? b : c")

;; an operand's kind
(defconstant +stkv-in+ 0 "input IX")
(defconstant +stkv-tmp+ 1 "the value of an earlier slot IX")
(defconstant +stkv-k+ 2 "the constant K")

;; the programs of the pool
(defconstant +stkp-start+ 0 "the start program of chain 0")
(defconstant +stkp-norm+ 1 "the collection's scratch: a best program's live slots")
(defconstant +stkp-hit+ 2 "the first hit's; hit H is +STKP-HIT+ + H")
(defconstant +stkp-chain+ 18 "chain CID's current program; + +STK-CHAINS+ its proposal, + 2 * that its best")

(defconstant +stk-m64+ #xFFFFFFFFFFFFFFFF)
(defconstant +stk-m32+ #xFFFFFFFF)
(defconstant +stk-golden+ #x9e3779b97f4a7c15)
(defconstant +stk-xs-mul+ #x2545F4914F6CDD1D "xorshift64*'s multiplier [VIGNA-XORSHIFT]")
(defconstant +stk-hash-mul+ #xff51afd7ed558ccd "MurmurHash3's fmix64 multiplier [MURMUR3]")

;;; ---- the store ----------------------------------------------------------------------------

(defstore stks *stks*
  (failed)
  ;; the configuration (stoke.h's struct ctil_stoke_cfg)
  (width nil (signed-byte 32)) (np nil (signed-byte 32)) (nt nil (signed-byte 32))
  (len nil (signed-byte 32))
  (steps) (nchains) (beta)              ; beta: the inverse temperature * 1024
  (seed nil (unsigned-byte 64))
  (bmi1) (cmp) (has-start)
  (op-cost +stk-nop+)                   ; ticks
  (tin +stk-tin+ (unsigned-byte 64))    ; test T's input P at 4 T + P
  (tout +stk-maxt+ (unsigned-byte 64))
  ;; what STKK-PREPARE makes of it
  (mask nil (unsigned-byte 64))
  (nops) (ops +stk-nop+ (unsigned-byte 8))
  (npool) (pool +stk-maxpool+ (unsigned-byte 64))
  ;; the programs: slot I of program P at 12 P + I; an operand is its kind, index and constant
  (p-op +stk-slots+ (unsigned-byte 8))
  (p-ka +stk-slots+ (unsigned-byte 8)) (p-ia +stk-slots+ (unsigned-byte 8))
  (p-a +stk-slots+ (unsigned-byte 64))
  (p-kb +stk-slots+ (unsigned-byte 8)) (p-ib +stk-slots+ (unsigned-byte 8))
  (p-b +stk-slots+ (unsigned-byte 64))
  (p-kc +stk-slots+ (unsigned-byte 8)) (p-ic +stk-slots+ (unsigned-byte 8))
  (p-c +stk-slots+ (unsigned-byte 64))
  ;; each chain's own: its PRNG state, a run's slot values and badness, the live slots, and what
  ;; the last STKK-COST found (the collection uses the slots of chain +STK-CHAINS+)
  (rng +stk-chains+ (unsigned-byte 64))
  (tmp +stk-chain-slots+ (unsigned-byte 64))
  (bad +stk-chains+)
  (live +stk-chain-slots+ (unsigned-byte 8)) (lmap +stk-chain-slots+ (unsigned-byte 8))
  (c-dist +stk-chains+) (c-perf +stk-chains+) (c-live +stk-chains+)
  ;; each chain's output (stoke.h's struct ctil_stoke_chain_out); its best program is in the pool
  (o-found +stk-chains+) (o-perf +stk-chains+) (o-props +stk-chains+) (o-acc +stk-chains+)
  (o-zeros +stk-chains+) (o-live +stk-chains+)
  ;; the hits (struct ctil_stoke_result); hit H's live program is pool program +STKP-HIT+ + H
  (nhits)
  (h-n +stk-maxhits+) (h-perf +stk-maxhits+) (h-hash +stk-maxhits+ (unsigned-byte 64))
  (proposals nil (unsigned-byte 64)) (accepted nil (unsigned-byte 64)) (zeros nil (unsigned-byte 64)))

(defmacro stks (slot &optional (index nil index-p))
  "the store's counter SLOT, or element INDEX of its array SLOT"
  (let ((reader (intern (format nil "STKS-~A" slot) :isel)))
    (if index-p `(aref (,reader *stks*) ,index) `(,reader *stks*))))

(defmacro stkk-u64 (x)
  "X modulo 2^64"
  `(logand +stk-m64+ ,x))

(defmacro stkk-u32 (x)
  "X modulo 2^32"
  `(logand +stk-m32+ ,x))

;;; ---- helpers (stoke.c's) ------------------------------------------------------------------

(defun stkk-wmask (width)
  "ctil_stoke_wmask: the mask of WIDTH bits"
  (declare (type (signed-byte 32) width))
  (cond ((<= width 0) 0)
        ((>= width 64) +stk-m64+)
        (t (ldb (byte width 0) +stk-m64+))))

(defun stkk-sext (v width)
  "ctil_stoke_sext as 64 bits: V of WIDTH bits, sign-extended, modulo 2^64"
  (declare (type u64 v) (type (signed-byte 32) width))
  (let ((m (stkk-wmask width)) (x (logand v (stkk-wmask width))))
    (declare (type u64 m x))
    (when (and (> width 0) (< width 64) (logbitp (- width 1) x))
      (setq x (logior x (stkk-u64 (lognot m)))))
    x))

(defun stkk-sar (a sh width)
  "A (masked to WIDTH bits) shifted right by SH (below WIDTH) with its sign, masked: the C's
   arithmetic shift of the sign-extended value"
  (declare (type u64 a) (type u32 sh) (type (signed-byte 32) width))
  (let ((m (stkk-wmask width)))
    (declare (type u64 m))
    (if (and (> width 0) (logbitp (- width 1) a))
        (logior (ash a (- sh)) (logand m (stkk-u64 (lognot (ash m (- sh))))))
        (ash a (- sh)))))

(defun stkk-arity (op)
  "ctil_stoke_op_arity"
  (declare (type u32 op))
  (cond ((or (= op +stko-not+) (= op +stko-neg+) (= op +stko-blsr+) (= op +stko-blsi+)
             (= op +stko-blsmsk+))
         1)
        ((= op +stko-sel+) 3)
        ((= op +stko-unused+) 0)
        (t 2)))

(defun stkk-xorshift (cid)
  "ctil_stoke_xorshift64s on chain CID's state [VIGNA-XORSHIFT]"
  (declare (type u32 cid))
  (let ((x (stks rng cid)))
    (declare (type u64 x))
    (when (= x 0) (setq x +stk-golden+))
    (setq x (logxor x (ash x -12)))
    (setq x (logxor x (stkk-u64 (ash x 25))))
    (setq x (logxor x (ash x -27)))
    (setf (stks rng cid) x)
    (stkk-u64 (* x +stk-xs-mul+))))

(defun stkk-rng32 (cid)
  "st_rng32: the high half of the next output"
  (declare (type u32 cid))
  (ash (stkk-xorshift cid) -32))

(defun stkk-exp-neg (d)
  "ctil_stoke_exp_neg_u32: floor(exp(-D / 65536) * 2^32) in integers only: D * log2(e) split into
   2^-K and 2^-F, 2^-F as exp(-F ln 2) by its Taylor series to x^5"
  (declare (type u32 d))
  (cond ((= d 0) +stk-m32+)
        ((>= d 1441792) 0)              ; 22.0: exp(-22) < 2^-31.7
        (t
         (let* ((q (ash (* d 94548) -16)) ; log2(e) * 65536 = 94548
                (k (ash q -16)))
           (declare (type u32 q k))
           (if (>= k 32)
               0
               (let* ((f (logand q #xFFFF))
                      (x (ash (* f 45426) -16)) ; ln(2) * 65536 = 45426
                      (x2 (ash (* x x) -16)) (x3 (ash (* x2 x) -16))
                      (x4 (ash (* x3 x) -16)) (x5 (ash (* x4 x) -16))
                      (val (stkk-u32 (+ (- 65536 x) (ash x2 -1) (- (floor x3 6)) (floor x4 24)
                                        (- (floor x5 120))))))
                 (declare (type u32 f x x2 x3 x4 x5 val))
                 (if (= k 0)
                     (if (>= val 65536) +stk-m32+ (stkk-u32 (ash val 16)))
                     (stkk-u32 (ash (stkk-u32 (ash val 15)) (- (- k 1)))))))))))

(defun stkk-popcount (v)
  (declare (type u64 v))
  (let ((n 0))
    (declare (type u32 n))
    (loop while (/= v 0)
          do (setq v (logand v (stkk-u64 (- v 1))) n (+ n 1)))
    n))

;;; ---- slots and operands -------------------------------------------------------------------

(defun stkk-kind (s q)
  "the kind of operand Q (0 a, 1 b, 2 c) of pool slot S"
  (declare (type u32 s q))
  (case q (0 (stks p-ka s)) (1 (stks p-kb s)) (t (stks p-kc s))))

(defun stkk-ix (s q)
  (declare (type u32 s q))
  (case q (0 (stks p-ia s)) (1 (stks p-ib s)) (t (stks p-ic s))))

(defun stkk-k (s q)
  (declare (type u32 s q))
  (case q (0 (stks p-a s)) (1 (stks p-b s)) (t (stks p-c s))))

(defun stkk-set-opnd (s q kind ix k)
  (declare (type u32 s q kind ix) (type u64 k))
  (case q
    (0 (setf (stks p-ka s) kind (stks p-ia s) ix (stks p-a s) k))
    (1 (setf (stks p-kb s) kind (stks p-ib s) ix (stks p-b s) k))
    (t (setf (stks p-kc s) kind (stks p-ic s) ix (stks p-c s) k)))
  0)

(defun stkk-set-k (s q k)
  (declare (type u32 s q) (type u64 k))
  (case q (0 (setf (stks p-a s) k)) (1 (setf (stks p-b s) k)) (t (setf (stks p-c s) k)))
  0)

(defun stkk-zero-ins (s)
  (declare (type u32 s))
  (setf (stks p-op s) 0)
  (dotimes (q 3) (stkk-set-opnd s q 0 0 0))
  0)

(defun stkk-copy-ins (d s)
  "pool slot S into pool slot D"
  (declare (type u32 d s))
  (setf (stks p-op d) (stks p-op s)
        (stks p-ka d) (stks p-ka s) (stks p-ia d) (stks p-ia s) (stks p-a d) (stks p-a s)
        (stks p-kb d) (stks p-kb s) (stks p-ib d) (stks p-ib s) (stks p-b d) (stks p-b s)
        (stks p-kc d) (stks p-kc s) (stks p-ic d) (stks p-ic s) (stks p-c d) (stks p-c s))
  0)

(defun stkk-copy-prog (d s n)
  "the first N slots of program S into program D"
  (declare (type u32 d s n))
  (dotimes (i n) (stkk-copy-ins (+ (* d +stk-maxlen+) i) (+ (* s +stk-maxlen+) i)))
  0)

(defun stkk-zero-prog (p)
  (declare (type u32 p))
  (dotimes (i +stk-maxlen+) (stkk-zero-ins (+ (* p +stk-maxlen+) i)))
  0)

(defun stkk-pcur (cid) (declare (type u32 cid)) (+ +stkp-chain+ cid))
(defun stkk-pprop (cid) (declare (type u32 cid)) (+ +stkp-chain+ +stk-chains+ cid))
(defun stkk-pbest (cid) (declare (type u32 cid)) (+ +stkp-chain+ (* 2 +stk-chains+) cid))

;;; ---- running, liveness, cost --------------------------------------------------------------

(defun stkk-opnd-val (cid s q tst)
  "st_opnd_val: operand Q of pool slot S, on test TST, with chain CID's slot values"
  (declare (type u32 cid s q tst))
  (let ((kind (stkk-kind s q)))
    (declare (type u32 kind))
    (cond ((= kind +stkv-in+) (stks tin (+ (* tst +stk-maxp+) (stkk-ix s q))))
          ((= kind +stkv-tmp+) (stks tmp (+ (* cid +stk-maxlen+) (min (stkk-ix s q) (- +stk-maxlen+ 1)))))
          (t (stkk-k s q)))))

(defun stkk-shift-bad (cid b width)
  "B >= WIDTH: a shift that is bad, said in chain CID's BAD"
  (declare (type u32 cid) (type u64 b) (type (signed-byte 32) width))
  (if (>= b width) (progn (setf (stks bad cid) 1) t) nil))

(defun stkk-run (cid p tst)
  "ctil_stoke_run: program P (+STK-MAXLEN+ slots, LEN run) on test TST, with chain CID's slot values
   and BAD (set when a shift is by the width or more) -> the last slot's value"
  (declare (type u32 cid p tst))
  (let ((m (stks mask)) (width (stks width)) (out 0) (t0 (* cid +stk-maxlen+)))
    (declare (type u64 m out) (type (signed-byte 32) width) (type u32 t0))
    (dotimes (i (stks len))
      (let* ((s (+ (* p +stk-maxlen+) i)) (op (stks p-op s)))
        (declare (type u32 s op))
        (if (= op +stko-unused+)
            (setf (stks tmp (+ t0 i)) 0)
            (let ((a (logand (stkk-opnd-val cid s 0 tst) m))
                  (b (logand (stkk-opnd-val cid s 1 tst) m))
                  (c (logand (stkk-opnd-val cid s 2 tst) m)))
              (declare (type u64 a b c))
              (setq a
                    (case op
                      (1 (stkk-u64 (+ a b)))
                      (2 (stkk-u64 (- a b)))
                      (3 (stkk-u64 (* a b)))
                      (4 (logand a b))
                      (5 (logior a b))
                      (6 (logxor a b))
                      (7 (if (stkk-shift-bad cid b width) 0 (stkk-u64 (ash a (the (unsigned-byte 6) b)))))
                      (8 (if (stkk-shift-bad cid b width) 0 (ash a (- (the (unsigned-byte 6) b)))))
                      (9 (if (stkk-shift-bad cid b width) 0 (stkk-sar a (the (unsigned-byte 6) b) width)))
                      (10 (stkk-u64 (lognot a)))
                      (11 (stkk-u64 (- a)))
                      (12 (logand (stkk-u64 (lognot a)) b))
                      (13 (logand a (stkk-u64 (- a 1))))
                      (14 (logand a (stkk-u64 (- a))))
                      (15 (logxor a (stkk-u64 (- a 1))))
                      (16 (if (< a b) 1 0))
                      (17 (if (< (logxor (stkk-sext a width) #x8000000000000000)
                                 (logxor (stkk-sext b width) #x8000000000000000))
                              1 0))
                      (18 (if (= a b) 1 0))
                      (19 (if (/= a 0) b c))
                      (t 0)))
              (setq out (logand a m))
              (setf (stks tmp (+ t0 i)) out)))))
    (logand out m)))

(defun stkk-mark (p lb)
  "ctil_stoke_live's first half: the live slots of program P (LEN of them) into LIVE from LB, those
   a later live slot reads back from the last slot that is not UNUSED -> that slot; -1: none"
  (declare (type u32 p lb))
  (let ((last -1) (p0 (* p +stk-maxlen+)))
    (declare (type (signed-byte 32) last) (type u32 p0))
    (dotimes (i (stks len))
      (setf (stks live (+ lb i)) 0)
      (when (/= (stks p-op (+ p0 i)) +stko-unused+) (setq last i)))
    (when (>= last 0)
      (setf (stks live (+ lb last)) 1)
      (loop for i from last downto 0
            do (when (= (stks live (+ lb i)) 1)
                 (let ((s (+ p0 i)))
                   (declare (type u32 s))
                   (dotimes (q (stkk-arity (stks p-op s)))
                     (let ((ix (stkk-ix s q)))
                       (declare (type u32 ix))
                       (when (and (= (stkk-kind s q) +stkv-tmp+) (< ix i)
                                  (/= (stks p-op (+ p0 ix)) +stko-unused+))
                         (setf (stks live (+ lb ix)) 1))))))))
    last))

(defun stkk-perf (cid p)
  "ctil_stoke_perf: the price of program P's live slots in ticks, with chain CID's scratch; their
   number into C-LIVE"
  (declare (type u32 cid p))
  (let* ((lb (* cid +stk-maxlen+)) (last (stkk-mark p lb)) (perf 0) (n 0))
    (declare (type u32 lb perf n) (type (signed-byte 32) last))
    (loop for i from 0 to last
          do (when (= (stks live (+ lb i)) 1)
               (setq perf (stkk-u32 (+ perf (stks op-cost (stks p-op (+ (* p +stk-maxlen+) i)))))
                     n (+ n 1))))
    (setf (stks c-live cid) n)
    perf))

(defun stkk-cost (cid p)
  "ctil_stoke_cost: program P's cost in ticks, with chain CID's scratch; the distance, the price and
   the live slots into C-DIST, C-PERF and C-LIVE. A distance above 0 costs 8 units and the
   distance per test (rounded up) in units: the 8 units cancel between two programs of a distance
   above 0, and favor a distance of 0"
  (declare (type u32 cid p))
  (let ((d 0) (d-ticks 0) (perf 0) (width (stks width)))
    (declare (type u32 d d-ticks perf) (type (signed-byte 32) width))
    (dotimes (tst (stks nt))
      (setf (stks bad cid) 0)
      (let ((got (stkk-run cid p tst)))
        (declare (type u64 got))
        (setq d (stkk-u32 (+ d (stkk-popcount (logxor got (stks tout tst))))))
        (when (/= (stks bad cid) 0) (setq d (stkk-u32 (+ d width))))))
    (setq perf (stkk-perf cid p))
    (when (> d 0)
      (let ((nt (if (> (stks nt) 0) (stks nt) 1)))
        (declare (type u32 nt))
        (setq d-ticks (stkk-u32 (+ (* 8 +stk-unit+)
                                   (floor (stkk-u32 (+ (stkk-u32 (* d +stk-unit+)) nt -1)) nt))))))
    (setf (stks c-dist cid) d (stks c-perf cid) perf)
    (stkk-u32 (+ d-ticks perf))))

;;; ---- the configuration --------------------------------------------------------------------

(defun stkk-defaults (width np)
  "ctil_stoke_cfg_defaults"
  (declare (type (signed-byte 32) width np))
  (setf (stks width) (if (and (>= width 1) (<= width 64)) width 64)
        (stks np) (if (and (>= np 1) (<= np +stk-maxp+)) np 1)
        (stks nt) 0 (stks len) 6 (stks steps) 4000 (stks nchains) 8 (stks beta) 1024
        (stks seed) #x570CE123456789AB (stks bmi1) 1 (stks cmp) 0 (stks has-start) 0)
  (dotimes (i (* +stk-maxt+ +stk-maxp+)) (setf (stks tin i) 0))
  (dotimes (i +stk-maxt+) (setf (stks tout i) 0))
  (stkk-zero-prog +stkp-start+)
  (dotimes (i +stk-nop+) (setf (stks op-cost i) +stk-unit+))
  (setf (stks op-cost +stko-unused+) 0
        (stks op-cost +stko-mul+) (* 3 +stk-unit+)
        (stks op-cost +stko-sel+) (* 2 +stk-unit+))
  0)

(defun stkk-pool-at (i)
  "stoke.c's st_default_pool[I]"
  (declare (type u32 i))
  (case i
    (0 0) (1 1) (2 2) (3 3) (4 4) (5 5) (6 7) (7 8) (8 15) (9 16) (10 31) (11 32) (12 63) (13 64)
    (14 127) (15 255) (16 #x5555555555555555) (17 #x3333333333333333) (18 #x0f0f0f0f0f0f0f0f)
    (19 #xffff) (20 +stk-m64+) (t #x0101010101010101)))

(defun stkk-prepare ()
  "ctil_stoke_cfg_prepare: the configuration clamped, the opcodes, the pool and the mask"
  (let ((n 0))
    (declare (type u32 n))
    (setf (stks width) (min 64 (max 1 (stks width)))
          (stks np) (min +stk-maxp+ (max 1 (stks np)))
          (stks nt) (min +stk-maxt+ (max 0 (stks nt)))
          (stks len) (min +stk-maxlen+ (max 1 (stks len))))
    (when (< (stks nchains) 1) (setf (stks nchains) 1))
    (when (= (stks beta) 0) (setf (stks beta) 1024))
    (setf (stks mask) (stkk-wmask (stks width)))
    (loop for i from +stko-add+ to +stko-neg+ do (setf (stks ops n) i n (+ n 1)))
    (when (/= (stks bmi1) 0)
      (loop for i from +stko-andn+ to +stko-blsmsk+ do (setf (stks ops n) i n (+ n 1))))
    (when (/= (stks cmp) 0)
      (loop for i from +stko-ltu+ to +stko-sel+ do (setf (stks ops n) i n (+ n 1))))
    (setf (stks nops) n (stks npool) 22)
    (dotimes (i 22) (setf (stks pool i) (logand (stkk-pool-at i) (stks mask))))
    (dotimes (i (stks nt))
      (dotimes (p (stks np))
        (setf (stks tin (+ (* i +stk-maxp+) p)) (logand (stks tin (+ (* i +stk-maxp+) p)) (stks mask))))
      (setf (stks tout i) (logand (stks tout i) (stks mask))))
    0))

;;; ---- proposals ----------------------------------------------------------------------------

(defun stkk-rand-opnd (cid s q at)
  "st_rand_opnd: operand Q of pool slot S, of program slot AT, at random: an input (8 in 20, all 15
   at slot 0), an earlier slot (7 in 20), a constant of the pool (5 in 20)"
  (declare (type u32 cid s q at))
  (let* ((r (mod (stkk-rng32 cid) 20)) (pick (stkk-rng32 cid)))
    (declare (type u32 r pick))
    (cond ((or (< r 8) (and (= at 0) (< r 15)))
           (stkk-set-opnd s q +stkv-in+ (mod pick (stks np)) 0))
          ((< r 15) (stkk-set-opnd s q +stkv-tmp+ (mod pick at) 0))
          (t (stkk-set-opnd s q +stkv-k+ 0 (logand (stks pool (mod pick (stks npool))) (stks mask)))))))

(defun stkk-rand-op (cid s at)
  "st_rand_op: the opcode of pool slot S at random, and its third operand when it has one"
  (declare (type u32 cid s at))
  (setf (stks p-op s) (stks ops (mod (stkk-rng32 cid) (stks nops))))
  (when (= (stkk-arity (stks p-op s)) 3) (stkk-rand-opnd cid s 2 at))
  0)

(defun stkk-rand-ins (cid s at)
  "st_rand_ins"
  (declare (type u32 cid s at))
  (stkk-zero-ins s)
  (stkk-rand-op cid s at)
  (stkk-rand-opnd cid s 0 at)
  (stkk-rand-opnd cid s 1 at)
  0)

(defun stkk-swap-fields (s1 s2)
  "pool slots S1 and S2 swapped"
  (declare (type u32 s1 s2))
  (let ((op (stks p-op s1)) (ka (stks p-ka s1)) (ia (stks p-ia s1)) (a (stks p-a s1))
        (kb (stks p-kb s1)) (ib (stks p-ib s1)) (b (stks p-b s1))
        (kc (stks p-kc s1)) (ic (stks p-ic s1)) (c (stks p-c s1)))
    (declare (type u32 op ka ia kb ib kc ic) (type u64 a b c))
    (stkk-copy-ins s1 s2)
    (setf (stks p-op s2) op (stks p-ka s2) ka (stks p-ia s2) ia (stks p-a s2) a
          (stks p-kb s2) kb (stks p-ib s2) ib (stks p-b s2) b
          (stks p-kc s2) kc (stks p-ic s2) ic (stks p-c s2) c))
  0)

(defun stkk-propose (cid p)
  "st_propose: change program P at random: an opcode (2 in 10), an operand (3), a swap of two slots
   (1), a slot off or new (2), a constant (2)"
  (declare (type u32 cid p))
  (let* ((len (stks len)) (p0 (* p +stk-maxlen+))
         (i (mod (stkk-rng32 cid) len)) (r (mod (stkk-rng32 cid) 10)) (s (+ p0 i))
         (op (stks p-op s)))
    (declare (type u32 len p0 i r s op))
    (cond ((< r 2) (when (/= op +stko-unused+) (stkk-rand-op cid s i)))
          ((< r 5)
           (let ((ar (if (= op +stko-unused+) 2 (stkk-arity op))))
             (declare (type u32 ar))
             (cond ((= ar 3) (stkk-rand-opnd cid s (mod (stkk-rng32 cid) 3) i))
                   ((= ar 1) (stkk-rand-opnd cid s 0 i))
                   (t (stkk-rand-opnd cid s (if (/= (logand (stkk-rng32 cid) 1) 0) 0 1) i)))))
          ((< r 6)
           (let ((j (mod (stkk-rng32 cid) len)))
             (declare (type u32 j))
             (stkk-swap-fields s (+ p0 j))
             (dotimes (k len)
               (let ((sk (+ p0 k)))
                 (declare (type u32 sk))
                 (dotimes (q 3)
                   (when (and (= (stkk-kind sk q) +stkv-tmp+) (>= (stkk-ix sk q) k))
                     (stkk-rand-opnd cid sk q k)))))))
          ((< r 8)
           (if (/= (logand (stkk-rng32 cid) 1) 0)
               (setf (stks p-op s) +stko-unused+)
               (stkk-rand-ins cid s i)))
          (t
           (let ((q (cond ((= (stks p-kb s) +stkv-k+) 1) ((= (stks p-ka s) +stkv-k+) 0) (t 3))))
             (declare (type u32 q))
             (when (< q 3)
               (let ((mode (mod (stkk-rng32 cid) 5)) (k (stkk-k s q)))
                 (declare (type u32 mode) (type u64 k))
                 (setq k (case mode
                           (0 (stkk-u64 (+ k 1)))
                           (1 (stkk-u64 (- k 1)))
                           (2 (logxor k (ash 1 (the (unsigned-byte 6)
                                                    (mod (stkk-rng32 cid) (stks width))))))
                           (3 (stkk-u64 (ash k 1)))
                           (t (ash k -1))))
                 (stkk-set-k s q (logand k (stks mask))))))))
    0))

;;; ---- a chain: the kernel ------------------------------------------------------------------

;; kernel: one item per I
(defun stkk-chain-item (cid)
  "ctil_stoke_run_chain_cpu: chain CID from its seed, STEPS proposals; its best program of distance 0
   into its best program, and its counts into the O-... slots of CID. It reads the configuration,
   the tests and the start program, and writes only the store's slots of CID"
  (declare (type u32 cid))
  (let ((cur (stkk-pcur cid)) (prop (stkk-pprop cid)) (best (stkk-pbest cid)) (len (stks len))
        (ccur 0))
    (declare (type u32 cur prop best len ccur))
    (setf (stks rng cid) (logxor (stks seed) (stkk-u64 (* (+ cid 1) +stk-golden+))))
    (when (= (stks rng cid) 0) (setf (stks rng cid) +stk-xs-mul+))
    (setf (stks o-found cid) 0 (stks o-perf cid) 0 (stks o-props cid) 0 (stks o-acc cid) 0
          (stks o-zeros cid) 0 (stks o-live cid) 0)
    (stkk-zero-prog cur)
    (if (and (/= (stks has-start) 0) (= cid 0))
        (stkk-copy-prog cur +stkp-start+ +stk-maxlen+)
        (dotimes (i len)
          (when (/= (logand (stkk-rng32 cid) 1) 0)
            (stkk-rand-ins cid (+ (* cur +stk-maxlen+) i) i))))
    (setq ccur (stkk-cost cid cur))
    (when (= (stks c-dist cid) 0)
      (setf (stks o-found cid) 1 (stks o-perf cid) (stks c-perf cid) (stks o-live cid) (stks c-live cid)
            (stks o-zeros cid) 1)
      (stkk-copy-prog best cur len))
    (dotimes (n (stks steps))
      (stkk-copy-prog prop cur len)
      (stkk-propose cid prop)
      (setf (stks o-props cid) (stkk-u32 (+ (stks o-props cid) 1)))
      (let ((cprop (stkk-cost cid prop)) (accept nil))
        (declare (type u32 cprop))
        (if (<= cprop ccur)
            (setq accept t)
            (let* ((diff (- cprop ccur))
                   (dq (if (> diff #xFFFF) +stk-m32+ (stkk-u32 (* diff (stks beta))))))
              (declare (type u32 diff dq))
              (setq accept (< (stkk-rng32 cid) (stkk-exp-neg dq)))))
        (when accept
          (setf (stks o-acc cid) (stkk-u32 (+ (stks o-acc cid) 1)))
          (stkk-copy-prog cur prop len)
          (setq ccur cprop)
          (when (= (stks c-dist cid) 0)
            (setf (stks o-zeros cid) (stkk-u32 (+ (stks o-zeros cid) 1)))
            (let ((nperf (stks c-perf cid)) (nlive (stks c-live cid)))
              (declare (type u32 nperf nlive))
              (when (or (= (stks o-found cid) 0) (< nperf (stks o-perf cid))
                        (and (= nperf (stks o-perf cid)) (< nlive (stks o-live cid))))
                (setf (stks o-found cid) 1 (stks o-perf cid) nperf (stks o-live cid) nlive)
                (stkk-copy-prog best cur len)))))))
    0))

;;; ---- the hits: in chain order, as the C ---------------------------------------------------

(defun stkk-live (p d)
  "ctil_stoke_live: program P's live slots renumbered into program D (zeroed first): an operand of
   an earlier live slot keeps it, a constant is masked, an operand of no live slot is the constant
   0, the operands past the arity are 0 -> their number"
  (declare (type u32 p d))
  (let* ((lb (* +stk-chains+ +stk-maxlen+)) (last (stkk-mark p lb)) (n 0) (m (stks mask))
         (p0 (* p +stk-maxlen+)) (d0 (* d +stk-maxlen+)))
    (declare (type u32 lb n p0 d0) (type (signed-byte 32) last) (type u64 m))
    (stkk-zero-prog d)
    (loop for i from 0 to last
          do (when (= (stks live (+ lb i)) 1)
               (let ((s (+ p0 i)) (o (+ d0 n)))
                 (declare (type u32 s o))
                 (setf (stks p-op o) (stks p-op s))
                 (dotimes (q (stkk-arity (stks p-op s)))
                   (let ((kind (stkk-kind s q)) (ix (stkk-ix s q)))
                     (declare (type u32 kind ix))
                     (cond ((= kind +stkv-in+) (stkk-set-opnd o q +stkv-in+ ix 0))
                           ((and (= kind +stkv-tmp+) (< ix i) (/= (stks p-op (+ p0 ix)) +stko-unused+))
                            (stkk-set-opnd o q +stkv-tmp+ (stks lmap (+ lb ix)) 0))
                           (t (stkk-set-opnd o q +stkv-k+ 0
                                             (if (= kind +stkv-k+) (logand (stkk-k s q) m) 0))))))
                 (setf (stks lmap (+ lb i)) n)
                 (setq n (+ n 1)))))
    n))

(defun stkk-mix (h v)
  "one step of st_live_hash"
  (declare (type u64 h v))
  (let ((x (stkk-u64 (* (logxor h v) +stk-hash-mul+))))
    (declare (type u64 x))
    (logxor x (ash x -32))))

(defun stkk-hash (d n)
  "st_live_hash of the N slots of program D"
  (declare (type u32 d n))
  (let ((h (stkk-u64 (* (logxor +stk-golden+ n) +stk-hash-mul+))))
    (declare (type u64 h))
    (dotimes (i n)
      (let ((s (+ (* d +stk-maxlen+) i)))
        (declare (type u32 s))
        (setq h (stkk-mix h (logior (stks p-op s) (ash (stks p-ka s) 8) (ash (stks p-ia s) 16)
                                    (ash (stks p-kb s) 24) (ash (stks p-ib s) 32)
                                    (ash (stks p-kc s) 40) (ash (stks p-ic s) 48))))
        (setq h (stkk-mix h (stks p-a s)))
        (setq h (stkk-mix h (stks p-b s)))
        (setq h (stkk-mix h (stks p-c s)))))
    h))

(defun stkk-same (a na b nb)
  "st_live_equal: the NA slots of program A are the NB of program B"
  (declare (type u32 a na b nb))
  (let ((same (= na nb)))
    (dotimes (i na)
      (when same
        (let ((x (+ (* a +stk-maxlen+) i)) (y (+ (* b +stk-maxlen+) i)))
          (declare (type u32 x y))
          (unless (and (= (stks p-op x) (stks p-op y))
                       (= (stks p-ka x) (stks p-ka y)) (= (stks p-ia x) (stks p-ia y))
                       (= (stks p-a x) (stks p-a y))
                       (= (stks p-kb x) (stks p-kb y)) (= (stks p-ib x) (stks p-ib y))
                       (= (stks p-b x) (stks p-b y))
                       (= (stks p-kc x) (stks p-kc y)) (= (stks p-ic x) (stks p-ic y))
                       (= (stks p-c x) (stks p-c y)))
            (setq same nil)))))
    same))

(defun stkk-hit-set (pos n perf h)
  "hit POS: the scratch program, of N slots, price PERF and hash H"
  (declare (type u32 pos n perf) (type u64 h))
  (stkk-copy-prog (+ +stkp-hit+ pos) +stkp-norm+ +stk-maxlen+)
  (setf (stks h-n pos) n (stks h-perf pos) perf (stks h-hash pos) h)
  0)

(defun stkk-hit-move (d s)
  "hit S into hit D"
  (declare (type u32 d s))
  (stkk-copy-prog (+ +stkp-hit+ d) (+ +stkp-hit+ s) +stk-maxlen+)
  (setf (stks h-n d) (stks h-n s) (stks h-perf d) (stks h-perf s) (stks h-hash d) (stks h-hash s))
  0)

(defun stkk-before (perf n h pos)
  "hit POS sorts before (PERF, N, H) or with it: (price, live slots, hash) of hit POS <= these"
  (declare (type u32 perf n pos) (type u64 h))
  (or (< (stks h-perf pos) perf)
      (and (= (stks h-perf pos) perf) (< (stks h-n pos) n))
      (and (= (stks h-perf pos) perf) (= (stks h-n pos) n) (<= (stks h-hash pos) h))))

(defun stkk-collect ()
  "ctil_stoke_collect_hits: the chains' counts summed, and their best programs normalized to their
   live slots, without duplicates, sorted by (price, live slots, hash) into the hits, in chain order"
  (setf (stks nhits) 0 (stks proposals) 0 (stks accepted) 0 (stks zeros) 0)
  (dotimes (cid (stks nchains))
    (setf (stks proposals) (stkk-u64 (+ (stks proposals) (stks o-props cid)))
          (stks accepted) (stkk-u64 (+ (stks accepted) (stks o-acc cid)))
          (stks zeros) (stkk-u64 (+ (stks zeros) (stks o-zeros cid))))
    (when (/= (stks o-found cid) 0)
      (let* ((n (stkk-live (stkk-pbest cid) +stkp-norm+)) (perf 0) (h 0) (dup nil))
        (declare (type u32 n perf) (type u64 h))
        (dotimes (i n)
          (setq perf (stkk-u32 (+ perf (stks op-cost (stks p-op (+ (* +stkp-norm+ +stk-maxlen+) i)))))))
        (setq h (stkk-hash +stkp-norm+ n))
        (dotimes (i (stks nhits))
          (when (and (not dup) (= (stks h-hash i) h)
                     (stkk-same (+ +stkp-hit+ i) (stks h-n i) +stkp-norm+ n))
            (setq dup t)))
        (unless dup
          (let ((pos (stks nhits)) (keep t))
            (declare (type u32 pos))
            (if (>= pos +stk-maxhits+)
                (let ((last (- +stk-maxhits+ 1)))
                  (declare (type u32 last))
                  ;; the last hit sorts before this one, or with it: not kept
                  (if (or (> perf (stks h-perf last))
                          (and (= perf (stks h-perf last)) (> n (stks h-n last)))
                          (and (= perf (stks h-perf last)) (= n (stks h-n last)) (>= h (stks h-hash last))))
                      (setq keep nil)
                      (setq pos last)))
                (setf (stks nhits) (+ pos 1)))
            (when keep
              (loop while (and (> pos 0) (not (stkk-before perf n h (- pos 1))))
                    do (stkk-hit-move pos (- pos 1))
                       (setq pos (- pos 1)))
              (stkk-hit-set pos n perf h)))))))
  0)

;;; ---- the entries: what stoke.lisp calls ---------------------------------------------------

(defmacro stk-entry (name c-name lambda-list &body body)
  "an entry of the store, for stoke.lisp: ctil lowers it into itself, as stk_C-NAME (core's
   DEFINE-ENGINE-ENTRY), and runs that C in its place"
  `(define-engine-entry stokecore ,name ,c-name ,lambda-list ,@body))

(stk-entry stkc-failed "failed" ()
  "0, or why the last STKC-SEARCH did not run (+STK-FULL-...+)"
  (stks failed))

(stk-entry stkc-begin "begin" (width np len steps nchains seed bmi1 cmp)
  "a new configuration: stoke.c's defaults for WIDTH and NP (an out-of-range one is 64, or 1),
   then LEN, STEPS, NCHAINS, SEED, and BMI1's and the comparisons' opcodes (1) or not (0); no tests
   and no start program"
  (declare (type (signed-byte 32) width np len) (type u32 steps nchains bmi1 cmp) (type u64 seed))
  (stkk-defaults width np)
  (setf (stks len) len (stks steps) steps (stks nchains) nchains (stks seed) seed
        (stks bmi1) bmi1 (stks cmp) cmp)
  0)

(stk-entry stkc-beta "beta" (q10)
  "the inverse temperature * 1024"
  (declare (type u32 q10))
  (setf (stks beta) q10)
  0)

(stk-entry stkc-op-cost "op_cost" (op ticks)
  "opcode OP's price in ticks"
  (declare (type u32 op ticks))
  (setf (stks op-cost (min op (- +stk-nop+ 1))) ticks)
  0)

(stk-entry stkc-test-in "test_in" (tst p v)
  "input P of test TST"
  (declare (type u32 tst p) (type u64 v))
  (setf (stks tin (+ (* (min tst (- +stk-maxt+ 1)) +stk-maxp+) (min p (- +stk-maxp+ 1)))) v)
  0)

(stk-entry stkc-test-out "test_out" (tst v)
  "the output of test TST; the tests are 0 to TST"
  (declare (type u32 tst) (type u64 v))
  (let ((i (min tst (- +stk-maxt+ 1))))
    (declare (type u32 i))
    (setf (stks tout i) v (stks nt) (+ i 1)))
  0)

(stk-entry stkc-start-op "start_op" (i op)
  "slot I of the start program has opcode OP; the start program seeds chain 0"
  (declare (type u32 i op))
  (setf (stks p-op (+ (* +stkp-start+ +stk-maxlen+) (min i (- +stk-maxlen+ 1)))) op
        (stks has-start) 1)
  0)

(stk-entry stkc-start-opnd "start_opnd" (i q kind ix k)
  "operand Q (0 to 2) of slot I of the start program"
  (declare (type u32 i q kind ix) (type u64 k))
  (stkk-set-opnd (+ (* +stkp-start+ +stk-maxlen+) (min i (- +stk-maxlen+ 1))) (min q 2)
                 (min kind 255) (min ix 255) k))

(stk-entry stkc-prepare "prepare" ()
  "the configuration clamped and made ready (ctil_stoke_cfg_prepare) -> the chains; 0 when they are
   more than +STK-CHAINS+ (STKC-FAILED says +STK-FULL-CHAINS+)"
  (setf (stks failed) 0)
  (stkk-prepare)
  (if (> (stks nchains) +stk-chains+)
      (progn (setf (stks failed) +stk-full-chains+) 0)
      (stks nchains)))

(stk-entry stkc-chain "chain" (cid)
  "chain CID alone, after STKC-PREPARE"
  (declare (type u32 cid))
  (if (< cid +stk-chains+) (stkk-chain-item cid) 0))

(stk-entry stkc-search "search" ()
  "ctil_stoke_search: the configuration prepared, each chain run, the hits collected -> the hits;
   0 and STKC-FAILED when the chains do not fit"
  (if (= (stkc-prepare) 0)
      0
      (progn
        (dotimes (cid (stks nchains)) (stkk-chain-item cid))
        (stkk-collect)
        (stks nhits))))

(stk-entry stkc-total "total" (k)
  "the search's proposals (K 0), accepted proposals (1) or programs of distance 0 accepted (2)"
  (declare (type u32 k))
  (case k (0 (stks proposals)) (1 (stks accepted)) (t (stks zeros))))

(stk-entry stkc-out "out" (cid k)
  "chain CID's output: found (K 0), best price (1), proposals (2), accepted (3), zeros (4), live
   slots (5)"
  (declare (type u32 cid k))
  (let ((c (min cid (- +stk-chains+ 1))))
    (declare (type u32 c))
    (case k
      (0 (stks o-found c)) (1 (stks o-perf c)) (2 (stks o-props c)) (3 (stks o-acc c))
      (4 (stks o-zeros c)) (t (stks o-live c)))))

(stk-entry stkc-hit "hit" (h k)
  "hit H's live slots (K 0) or price in ticks (1)"
  (declare (type u32 h k))
  (let ((i (min h (- +stk-maxhits+ 1))))
    (declare (type u32 i))
    (if (= k 0) (stks h-n i) (stks h-perf i))))

(stk-entry stkc-p-op "p_op" (p i)
  "the opcode of slot I of pool program P: +STKP-HIT+ + H is hit H"
  (declare (type u32 p i))
  (stks p-op (+ (* (min p (- +stk-progs+ 1)) +stk-maxlen+) (min i (- +stk-maxlen+ 1)))))

(stk-entry stkc-p-kind "p_kind" (p i q)
  (declare (type u32 p i q))
  (stkk-kind (+ (* (min p (- +stk-progs+ 1)) +stk-maxlen+) (min i (- +stk-maxlen+ 1))) (min q 2)))

(stk-entry stkc-p-ix "p_ix" (p i q)
  (declare (type u32 p i q))
  (stkk-ix (+ (* (min p (- +stk-progs+ 1)) +stk-maxlen+) (min i (- +stk-maxlen+ 1))) (min q 2)))

(stk-entry stkc-p-k "p_k" (p i q)
  (declare (type u32 p i q))
  (stkk-k (+ (* (min p (- +stk-progs+ 1)) +stk-maxlen+) (min i (- +stk-maxlen+ 1))) (min q 2)))

;; for the checks of stokenative.lisp: the pieces of a chain on the start program
(stk-entry stkc-exp-neg "exp_neg" (d)
  "floor(exp(-D / 65536) * 2^32), as the chains' acceptance test has it"
  (declare (type u32 d))
  (stkk-exp-neg d))

(stk-entry stkc-run-start "run_start" (tst)
  "the start program on test TST, after STKC-PREPARE, with chain 0's scratch -> its value"
  (declare (type u32 tst))
  (setf (stks bad 0) 0)
  (stkk-run 0 +stkp-start+ (min tst (- +stk-maxt+ 1))))

(stk-entry stkc-cost-start "cost_start" (k)
  "the start program's cost in ticks (K 0), with chain 0's scratch; then its distance (1), price
   (2), live slots (3) or the last run's badness (4)"
  (declare (type u32 k))
  (case k
    (0 (stkk-cost 0 +stkp-start+)) (1 (stks c-dist 0)) (2 (stks c-perf 0)) (3 (stks c-live 0))
    (t (stks bad 0))))

(stk-entry stkc-live-start "live_start" ()
  "the start program's live slots into the scratch program (+STKP-NORM+) -> their number"
  (stkk-live +stkp-start+ +stkp-norm+))

;; the evaluator runs ctil's C of the entries above from here on, when ctil was built from this file
#+ctil (%engine 'stokecore)
