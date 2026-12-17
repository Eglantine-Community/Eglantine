;;;; plancore.lisp - ctil's plan of an independent loop, from the build CPU's cost model, in the static subset.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; ctil's lowering (tools/btil/src/lower.c, lw_independent) maps a loop declared (independent)
;;;; onto the host (docs/ctil.md, "Independent loops"). lower.c decides nothing by cost: it counts
;;;; the facts of the loop and asks this engine, which decides from the cost model of the BUILD CPU
;;;; (the CPU that runs ctil: cmake/hostcpu.cmake's model) and the pool's measured costs
;;;; (src/core/cost/pool.lisp). The plans:
;;;;
;;;;   serial   the ordinary loop
;;;;   lanes    the loop under CTIL_LANES, for the C compiler's SIMD lanes (a leaf body only)
;;;;   workers  the body as a function of (context, i), its iterations on the pool's threads
;;;;   split    both: n < T ? (serial or lanes) : workers, when the count is not a constant and T
;;;;            is in its type's range (PLNG-THRESHOLD, PLNG-SMALL)
;;;;
;;;; The facts (PLNG-BEGIN, PLNG-FACT), all counts, from the lowering of the body (the body's
;;;; operations, and those of the functions it calls, as lower.c lowered them):
;;;;   - the operations by class (+PLNK-ALU+ ... +PLNK-WIDE+), each at the depth of the inner loops of
;;;;     no constant count around it: 0 (once each iteration), 1, 2 (two or more). An inner loop of a
;;;;     constant count multiplies its operations instead;
;;;;   - a leaf body (lanes are a choice), the nesting in other independent loops (a loop inside a
;;;;     worker runs there: no workers), the count (a constant, or the bits of its type), the bytes
;;;;     of context a worker copies, the widest value of the body in bits (the lanes' element).
;;;;
;;;; The prices, all in thousandths of a cycle of the model's core:
;;;;   - an operation: COST-UNITS of its class's row in the model (src/core/cost.lisp: 1000 per cycle
;;;;     of reciprocal throughput, plus the latency): the body as a stream of independent operations;
;;;;     a call of a Lisp function, the pool's :call (the function's own operations count apart);
;;;;   - an iteration: the sum, an inner loop of no constant count +PLNK-TRIP+ times;
;;;;   - lanes: the vector's bits (the model's features: avx2 256, sse2 128) over the widest value;
;;;;   - workers: the pool's :start and the copy of the context once, then each iteration the pool's
;;;;     :item and its share of the work, 1 / :threads.
;;;; The loop goes to the workers from the count where they are cheaper than the plan of one
;;;; thread: n * (small - item / threads - pool item) > start.
;;;;
;;;; This file is an engine (docs/ctil.md, "Engines"): ctil lowers the entries (PLNG-...) into
;;;; ctil2 and ctil, and lower.c calls their C through the engine table. ctil1 has none and keeps
;;;; the fixed plan (a leaf: lanes; the outermost other: workers; else serial). Its load-time part
;;;; (the prices, from the model and the pool's entry) runs once, when ctil lowers this file: the
;;;; entries read only the integers it leaves.
;;;;
;;;; For the GPU (Phase 1.5 PR 3): a plan +PLNK-GPU+ priced from calibrated CPU/GPU probe costs
;;;; (ctil_cpu_probe / ctil_gpu_probe), launch latency, and transfer bandwidth over loop memory
;;;; bytes, taking its place in PLNK-DECIDE beside the workers. Uncalibrated (gpu-ok = 0) defaults
;;;; strictly to CPU with zero behavior change. The body is the kernel lower.c's kernel lowering
;;;; (tools/btil/src/kern.inc) makes, its calls inlined: the facts priced are the calls' too.
;;;;
;;;; A kernel runs an iteration in one lane, its operations one after another. The device's rate
;;;; (op_fs: an operation's time over all its lanes) is what n iterations cost once they fill the
;;;; lanes; fewer iterations still each take a lane's whole chain (lane_fs: an operation's time in a
;;;; lane that runs alone, measured by the probe as op_fs is). The GPU's price of n iterations:
;;;;   launch + context + n * item's bytes + max(ops * lane_fs, n * ops * op_fs)
;;;; and the GPU takes the loop from the first count where that is below the CPU's plans, as a line
;;;; each (PLNK-GPU-FROM).

(in-package :isel)

;;; ---- codes: what lower.c gives and takes (lower.c's PF_ and PLAN_ names, in the same order) ----

(defconstant +plnk-alu+ 0 "integer add, subtract, logic, min and max, of 64 bits at most")
(defconstant +plnk-mul+ 1 "integer multiply")
(defconstant +plnk-div+ 2 "integer divide, remainder, floor and the like")
(defconstant +plnk-shift+ 3 "shifts and bit fields (ash, ldb, dpb)")
(defconstant +plnk-branch+ 4 "compares and branches (if, =, <, ...)")
(defconstant +plnk-load8+ 5 "a load of an array element or a slot of 8 bits")
(defconstant +plnk-load16+ 6)
(defconstant +plnk-load32+ 7)
(defconstant +plnk-load64+ 8 "64 bits, a pointer, or wider")
(defconstant +plnk-store8+ 9 "a store of 8 bits")
(defconstant +plnk-store16+ 10)
(defconstant +plnk-store32+ 11)
(defconstant +plnk-store64+ 12)
(defconstant +plnk-fadd+ 13 "float add, subtract, compare, convert")
(defconstant +plnk-fmul+ 14 "float multiply")
(defconstant +plnk-fdiv+ 15 "float divide and square root")
(defconstant +plnk-call+ 16 "a call of a Lisp function (its operations count apart)")
(defconstant +plnk-host+ 17 "a call of a host function")
(defconstant +plnk-loop+ 18 "an inner loop met")
(defconstant +plnk-wide+ 19 "integer operation of more than 64 bits")
(defconstant +plnk-classes+ 20)
(defconstant +plnk-depths+ 3 "0: once each iteration; 1: in an inner loop of no constant count; 2: in two or more")

(defconstant +plnk-serial+ 0)
(defconstant +plnk-lanes+ 1)
(defconstant +plnk-workers+ 2)
(defconstant +plnk-split+ 3 "n < threshold: the small plan (PLNG-SMALL), else workers")
(defconstant +plnk-gpu+ 4 "n >= threshold: calibrated CPU-vs-GPU runtime dispatch (PLNG-GPU-*)")

;; GPU eligibility refusal codes (PLNG-GPU-REFUSE -> lower.c)
(defconstant +plnk-gpu-ok+ 0 "eligible for GPU dispatch")
(defconstant +plnk-gpu-uncal+ 1 "uncalibrated: no GPU/CPU probe prices")
(defconstant +plnk-gpu-nest+ 2 "nested inside an enclosing independent loop")
(defconstant +plnk-gpu-not-leaf+ 3 "non-leaf body (inner loop or call) that no kernel lowering took")
(defconstant +plnk-gpu-call+ 4 "calls a Lisp function that no kernel lowering inlined")
(defconstant +plnk-gpu-host+ 5 "calls a host function")
(defconstant +plnk-gpu-wide+ 6 "integer wider than 64 bits")
(defconstant +plnk-gpu-f64+ 7 "uses 64-bit float (f64)")
(defconstant +plnk-gpu-struct+ 8 "uses struct/string/aggregate capture")
(defconstant +plnk-gpu-global+ 9 "writes global scalar state")
(defconstant +plnk-gpu-indirect+ 10 "uses indirect array/pointer access")
(defconstant +plnk-gpu-no-int64+ 11 "uses 64-bit integer without device Int64 support")
(defconstant +plnk-gpu-kernel+ 12 "the kernel lowering refused the body (lower.c says why)")
(defconstant +plnk-gpu-price+ 13 "CPU is cheaper than GPU at loop count/type")

;; Loop GPU-eligibility flags bitmask (PLNG-GPU-FLAGS), from the kernel lowering (tools/btil/src/kern.inc)
(defconstant +plnk-flag-f64+ 1)
(defconstant +plnk-flag-struct+ 2)
(defconstant +plnk-flag-global+ 4)
(defconstant +plnk-flag-no-kernel+ 8 "the kernel lowering refused the body")
(defconstant +plnk-flag-indirect+ 16)
(defconstant +plnk-flag-int64+ 32)
(defconstant +plnk-flag-kernel+ 64
  "the kernel lowering took the body: its calls inlined, its inner loops thetas, the checks of its C (an index,
   a narrowing, a divisor) in the kernel, an iteration that fails one run again on the CPU")

(defconstant +plnk-trip+ 16
  "the iterations of an inner loop whose count is not a constant: no fact says it (a guess; a later
   step can give the count's range as a fact)")
(defconstant +plnk-fact-max+ #xFFFFF "a fact above it counts as it: no product overflows 64 bits")
(defconstant +plnk-wide-alus+ 4
  "an operation on more than 64 bits: two words and a carry or a borrow between them (kit_add128 and
   the like, ctilrt.h), about 4 integer operations")

;;; ---- the prices: computed once, when ctil loads this file ------------------------------------

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *plnk-rows*
    '((0 :alu) (1 :imul :mul) (2 :div64 :div) (3 :shift) (4 :br :branch)
      (5 :load) (6 :load) (7 :load) (8 :load) (9 :store) (10 :store) (11 :store) (12 :store)
      (13 :vfadd :fadd) (14 :vfmul :fmul) (15 :vfdivd :fdiv64))
    "(class row...): the rows of a cost model that price each class of operation, the first that the
     model has: an x86 model's class (src/isa/x86/cost/<model>.lisp), else the generic model's kind
     (src/core/cost/generic.lisp)")

  (defun plnk-model ()
    "the build CPU's cost model (the one the build loaded before this file)"
    (find-cost-model *cost-cpu*))

  (defun plnk-row-price (rows)
    "COST-UNITS of the first of ROWS that the model has"
    (let ((e (some (lambda (r) (cost-class-entry (plnk-model) r)) rows)))
      (unless e
        (error "plancore: cost model ~A has none of the rows ~S" (costm-name (plnk-model)) rows))
      (cost-units e)))

  (defun plnk-pool (key)
    "the pool's cost KEY on the model's machine, in thousandths of a cycle (:threads as it is); 0 when
     the model has no entry in src/core/cost/pool.lisp"
    (let ((p (core::pool-costs (costm-name (plnk-model)))))
      (cond ((null p) 0)
            ((eq key :threads) (getf p :threads))
            (t (round (* 1000 (getf p key)))))))

  (defun plnk-prices ()
    (let ((v (make-array +plnk-classes+ :element-type '(unsigned-byte 32) :initial-element 0)))
      (dolist (r *plnk-rows*)
        (setf (aref v (car r)) (plnk-row-price (cdr r))))
      (setf (aref v +plnk-call+) (plnk-pool :call)
            (aref v +plnk-host+) (plnk-pool :call)
            (aref v +plnk-loop+) (plnk-row-price '(:br :branch))
            (aref v +plnk-wide+) (* +plnk-wide-alus+ (aref v +plnk-alu+)))
      (dotimes (k +plnk-classes+)
        (unless (< (aref v k) #x1000000)
          (error "plancore: the price of class ~D, ~D, is not below 2^24 (PLNK-ITEM-COST)" k (aref v k))))
      v))

  (defun plnk-vector-bits ()
    "the widest vector the C compiler gives the lanes, from the model's features: 256 for AVX2 (also
     with AVX-512: clang and GCC prefer 256-bit vectors on those cores unless told), 128 for SSE2
     and for a model that names no features (the generic one: x86-64's baseline)"
    (let ((f (getf (costm-props (plnk-model)) :features)))
      (if (or (member "avx2" f :test #'string=) (member "avx" f :test #'string=)) 256 128))))

(declaim (type (simple-array (unsigned-byte 32) (20)) *plnk-price*))
(defparameter *plnk-price* (plnk-prices) "each class's price, in thousandths of a cycle")
(defconstant +plnk-vbits+ (plnk-vector-bits))
(defconstant +plnk-threads+ (max 1 (or (plnk-pool :threads) 1)))
(defconstant +plnk-measured+ (if (core::pool-costs (costm-name (plnk-model))) 1 0)
  "1 when the pool was measured on the model's machine: else the fixed plan")
(defconstant +plnk-start+ (plnk-pool :start))
(defconstant +plnk-item+ (plnk-pool :item))

(when (= +plnk-measured+ 0)
  (warn "plancore: cost model ~A has no pool costs (src/core/cost/pool.lisp): ctil plans its loops by ~
         the fixed rule" (costm-name (plnk-model))))

;;; ---- the store ----------------------------------------------------------------------------------

(defconstant +plnk-facts+ (* +plnk-classes+ +plnk-depths+))

(defstore plnkg *plnkg*
  (leaf) (nest) (has-const) (count) (cbits) (ctx) (wmax)
  (facts +plnk-facts+)
  (small) (threshold nil (unsigned-byte 32)) (item nil (unsigned-byte 64))
  (gpu-ok)
  (gpu-int64-ok)
  (gpu-flags)
  (gpu-refuse)
  (gpu-launch nil (unsigned-byte 64))
  (gpu-op-fs nil (unsigned-byte 64))
  (gpu-lane-fs nil (unsigned-byte 64))
  (gpu-copy-mbps nil (unsigned-byte 64))
  (cpu-op-fs nil (unsigned-byte 64))
  (gpu-bytes)
  (gpu-up-bytes nil (unsigned-byte 64))
  (gpu-rb-bytes nil (unsigned-byte 64))
  (gpu-xfer-set)
  (gpu-xfer-fs nil (unsigned-byte 64))
  (gpu-eff-launch nil (unsigned-byte 64))
  (gpu-per nil (unsigned-byte 64))
  (gpu-lat nil (unsigned-byte 64))
  (cpu-per nil (unsigned-byte 64)))

(defmacro plnkg (slot &optional i)
  "the store's SLOT (element I of an array)"
  (if i
      `(aref (,(intern (format nil "PLNKG-~A" slot) :isel) *plnkg*) ,i)
      `(,(intern (format nil "PLNKG-~A" slot) :isel) *plnkg*)))

;;; ---- the decision -----------------------------------------------------------------------------

(defun plnk-item-cost ()
  "an iteration's cost: each class's operations at their price, an inner loop's +PLNK-TRIP+ times"
  (let ((sum 0))
    (declare (type (unsigned-byte 64) sum))
    (dotimes (k +plnk-classes+)
      ;; a price is below 2^24 (16000 cycles: a row's dearest is a divide's tens), a fact at most
      ;; +PLNK-FACT-MAX+ (PLNG-FACT): each product fits 52 bits, their sum 58
      (let ((p (the (unsigned-byte 24) (aref *plnk-price* k)))
            (f0 (the (unsigned-byte 20) (plnkg facts (* k +plnk-depths+))))
            (f1 (the (unsigned-byte 20) (plnkg facts (+ (* k +plnk-depths+) 1))))
            (f2 (the (unsigned-byte 20) (plnkg facts (+ (* k +plnk-depths+) 2)))))
        (declare (type (unsigned-byte 24) p) (type (unsigned-byte 20) f0 f1 f2))
        (setq sum (the (unsigned-byte 64)
                       (+ sum (* p f0) (* p +plnk-trip+ f1) (* p +plnk-trip+ +plnk-trip+ f2))))))
    sum))

(defun plnk-lanes ()
  "the lanes of a vector for the widest value of the body: at least 1"
  (let ((w (plnkg wmax)) (e 8))
    (declare (type (unsigned-byte 32) w e))
    (loop while (and (< e w) (< e 64)) do (setq e (* e 2)))
    (max 1 (floor +plnk-vbits+ e))))

(defun plnk-total-ops ()
  "weighted operation count of one iteration across all classes and inner loop depths"
  (let ((sum 0))
    (declare (type (unsigned-byte 64) sum))
    (dotimes (k +plnk-classes+)
      (let* ((f0 (the (unsigned-byte 20) (plnkg facts (* k +plnk-depths+))))
             (f1 (the (unsigned-byte 20) (plnkg facts (+ (* k +plnk-depths+) 1))))
             (f2 (the (unsigned-byte 20) (plnkg facts (+ (* k +plnk-depths+) 2))))
             (w (if (= k +plnk-wide+) +plnk-wide-alus+ 1)))
        (declare (type (unsigned-byte 20) f0 f1 f2) (type (unsigned-byte 64) w))
        (setq sum (the (unsigned-byte 64)
                       (+ sum (* w (+ f0 (* +plnk-trip+ f1) (* +plnk-trip+ +plnk-trip+ f2))))))))
    sum))

(defun plnk-item-bytes ()
  "bytes transferred per iteration (upload + readback with staging widening: 4x for writable
   u8/i8, 2x for writable u16/i16, 1x for 32/64-bit or read-only)"
  (when (= (plnkg gpu-xfer-set) 1)
    (return-from plnk-item-bytes
      (the (unsigned-byte 64) (+ (plnkg gpu-up-bytes) (plnkg gpu-rb-bytes) (plnkg gpu-bytes)))))
  (let ((sum (the (unsigned-byte 64) (plnkg gpu-bytes))))
    (declare (type (unsigned-byte 64) sum))
    (dotimes (i 4)
      (let* ((bw (the (unsigned-byte 64) (ash 1 (the (unsigned-byte 2) i))))
             (lk (+ +plnk-load8+ i))
             (sk (+ +plnk-store8+ i))
             (lf0 (the (unsigned-byte 20) (plnkg facts (* lk +plnk-depths+))))
             (lf1 (the (unsigned-byte 20) (plnkg facts (+ (* lk +plnk-depths+) 1))))
             (lf2 (the (unsigned-byte 20) (plnkg facts (+ (* lk +plnk-depths+) 2))))
             (sf0 (the (unsigned-byte 20) (plnkg facts (* sk +plnk-depths+))))
             (sf1 (the (unsigned-byte 20) (plnkg facts (+ (* sk +plnk-depths+) 1))))
             (sf2 (the (unsigned-byte 20) (plnkg facts (+ (* sk +plnk-depths+) 2))))
             (ln (+ lf0 (* +plnk-trip+ lf1) (* +plnk-trip+ +plnk-trip+ lf2)))
             (sn (+ sf0 (* +plnk-trip+ sf1) (* +plnk-trip+ +plnk-trip+ sf2)))
             ;; Writable 8-bit/16-bit elements widen to 32-bit staging words (4x / 2x); read-only stays 1x.
             (wb (if (and (< i 2) (> sn 0)) 4 bw))
             (n (+ (* (if (> sn 0) wb bw) ln) (* wb sn))))
        (declare (type (unsigned-byte 64) bw ln sn wb n) (type (unsigned-byte 20) lf0 lf1 lf2 sf0 sf1 sf2))
        (setq sum (the (unsigned-byte 64) (+ sum n)))))
    sum))

(defun plnk-class-count (cls)
  "total operations of fact class CLS across depths 0..2"
  (declare (type u32 cls))
  (let ((f0 (the (unsigned-byte 20) (plnkg facts (* cls +plnk-depths+))))
        (f1 (the (unsigned-byte 20) (plnkg facts (+ (* cls +plnk-depths+) 1))))
        (f2 (the (unsigned-byte 20) (plnkg facts (+ (* cls +plnk-depths+) 2)))))
    (declare (type (unsigned-byte 20) f0 f1 f2))
    (the (unsigned-byte 32) (+ f0 f1 f2))))

(defun plnk-gpu-refuse ()
  "check GPU eligibility and record +PLNK-GPU-*+ refusal code in (PLNKG GPU-REFUSE) -> code (0 = eligible)"
  (let* ((flags (plnkg gpu-flags))
         (why
           (cond
             ((or (/= (plnkg gpu-ok) 1) (= (plnkg gpu-op-fs) 0) (= (plnkg gpu-lane-fs) 0) (= (plnkg cpu-op-fs) 0))
              +plnk-gpu-uncal+)
             ((/= (plnkg nest) 0) +plnk-gpu-nest+)
             ((> (plnk-class-count +plnk-host+) 0) +plnk-gpu-host+)
             ((/= (logand flags +plnk-flag-global+) 0) +plnk-gpu-global+)
             ((/= (logand flags +plnk-flag-f64+) 0) +plnk-gpu-f64+)
             ((/= (logand flags +plnk-flag-struct+) 0) +plnk-gpu-struct+)
             ((/= (logand flags +plnk-flag-indirect+) 0) +plnk-gpu-indirect+)
             ((/= (logand flags +plnk-flag-no-kernel+) 0) +plnk-gpu-kernel+)
             ;; a kernel the lowering took has its calls inlined and its inner loops as thetas
             ((and (> (plnk-class-count +plnk-call+) 0) (= (logand flags +plnk-flag-kernel+) 0))
              +plnk-gpu-call+)
             ((and (/= (plnkg leaf) 1) (= (logand flags +plnk-flag-kernel+) 0))
              +plnk-gpu-not-leaf+)
             ;; a kernel computes in 64 bits, and traps (to the CPU) where a value would pass them
             ((and (> (plnk-class-count +plnk-wide+) 0) (= (logand flags +plnk-flag-kernel+) 0))
              +plnk-gpu-wide+)
             ((and (/= (logand flags +plnk-flag-int64+) 0) (= (plnkg gpu-int64-ok) 0))
              +plnk-gpu-no-int64+)
             (t +plnk-gpu-ok+))))
    (declare (type (unsigned-byte 32) flags why))
    (setf (plnkg gpu-refuse) why)
    why))

(defun plnk-gpu-eligible-p ()
  "1 when calibrated GPU prices are available and the loop satisfies all GPU eligibility rules"
  (if (= (plnk-gpu-refuse) +plnk-gpu-ok+) 1 0))

(defun plnk-cycles-to-fs (mcycles op-fs alu-p)
  "convert MCYCLES (thousandths of a cycle) to femtoseconds via calibrated CPU OP-FS and ALU-P"
  (declare (type (unsigned-byte 64) mcycles op-fs alu-p))
  (let* ((q (floor mcycles alu-p))
         (r (mod mcycles alu-p))
         (hi (if (> q #xFFFFFFFF) #xFFFFFFFF q))
         (fs (+ (* hi op-fs) (floor (* r op-fs) alu-p))))
    (declare (type (unsigned-byte 64) q r hi fs))
    (max 1 fs)))

(defun plnk-gpu-from (g x c q a b)
  "the first count n (at least 1) from which the GPU's price G + n X + max(Q, n C) is below the line
   A + n B of a CPU plan, given B > X + C (the GPU's rate is below the line's: the counts where it is
   below are all those from one on). Up to the count Q / C the lanes are not full: G + Q + n X"
  (declare (type (unsigned-byte 64) g x c q a b))
  (let* ((k (floor q c))
         (n1 (if (<= (+ g q) a) 1 (+ (floor (- (+ g q) a) (- b x)) 1))))
    (declare (type (unsigned-byte 64) k n1))
    (if (<= n1 k)
        n1
        (max (+ k 1) (if (<= g a) 1 (+ (floor (- g a) (- b (+ x c))) 1))))))

(defun plnk-decide ()
  "the plan of the loop of the facts: +PLNK-SERIAL+, +PLNK-LANES+, +PLNK-WORKERS+, +PLNK-SPLIT+, or
   +PLNK-GPU+ (then THRESHOLD and SMALL)"
  (let* ((c (plnk-item-cost))
         (small-plan (if (= (plnkg leaf) 1) +plnk-lanes+ +plnk-serial+))
         (small (if (= (plnkg leaf) 1) (floor c (plnk-lanes)) c))
         (share (floor c +plnk-threads+))
         ;; the context, copied once: its 8-byte words at a store's price
         (start (+ +plnk-start+ (* (ceiling (plnkg ctx) 8) (aref *plnk-price* +plnk-store64+)))))
    (declare (type (unsigned-byte 64) c small share start) (type (unsigned-byte 32) small-plan))
    (setf (plnkg item) c (plnkg small) small-plan (plnkg threshold) 0
          (plnkg gpu-eff-launch) 0 (plnkg gpu-per) 0 (plnkg gpu-lat) 0 (plnkg cpu-per) 0 (plnkg gpu-xfer-fs) 0)
    (block decide
      ;; Calibrated GPU-vs-CPU decision from measured launch, compute, and transfer prices (zero fixed thresholds)
      (when (= (plnk-gpu-eligible-p) 1)
        (let* ((alu-p (max 1 (the (unsigned-byte 64) (aref *plnk-price* +plnk-alu+))))
               (cpu-op (plnkg cpu-op-fs))
               (cpu-small-fs (plnk-cycles-to-fs small cpu-op alu-p))
               (use-wrk (and (= +plnk-measured+ 1) (> +plnk-threads+ 1)))
               (cpu-wrk-launch (if use-wrk (plnk-cycles-to-fs start cpu-op alu-p) 0))
               (cpu-wrk-per (if use-wrk (plnk-cycles-to-fs (+ share +plnk-item+) cpu-op alu-p) cpu-small-fs))
               (cpu-best-per (if (and use-wrk (< cpu-wrk-per cpu-small-fs)) cpu-wrk-per cpu-small-fs))
               (ops (max 1 (plnk-total-ops)))
               (mbps (plnkg gpu-copy-mbps))
               (ctx-b (min (the (unsigned-byte 64) (plnkg ctx)) #xFFFFFFFF))
               (item-b (min (plnk-item-bytes) #xFFFFFFFF))
               (ctx-move (if (and (> ctx-b 0) (> mbps 0)) (floor (* ctx-b 1000000000) mbps) 0))
               (item-move (if (and (> item-b 0) (> mbps 0)) (floor (* item-b 1000000000) mbps) 0))
               (g-launch (+ (plnkg gpu-launch) ctx-move))
               (g-op (max 1 (* ops (plnkg gpu-op-fs))))
               (g-per (max 1 (+ (* ops (plnkg gpu-op-fs)) item-move)))
               ;; an iteration's chain in one lane: the operations each at the lane's time (both factors
               ;; below 2^32, the product below 2^62: no sum of prices passes 64 bits)
               (g-lat (min (* (min ops #xFFFFFFFF) (min (plnkg gpu-lane-fs) #xFFFFFFFF)) #x3FFFFFFFFFFFFFFF)))
          (declare (type (unsigned-byte 64) alu-p cpu-op cpu-small-fs cpu-wrk-launch cpu-wrk-per cpu-best-per
                                            ops mbps ctx-b item-b ctx-move item-move g-launch g-op g-per g-lat))
          (setf (plnkg gpu-eff-launch) g-launch (plnkg gpu-per) g-per (plnkg cpu-per) cpu-best-per
                (plnkg gpu-xfer-fs) item-move (plnkg gpu-lat) g-lat)
          (when (< g-per cpu-best-per)
            (let* ((th-small (plnk-gpu-from g-launch item-move g-op g-lat 0 cpu-small-fs))
                   (th-wrk (if use-wrk
                               (plnk-gpu-from g-launch item-move g-op g-lat cpu-wrk-launch cpu-wrk-per)
                               1))
                   (g-th (max th-small th-wrk)))
              (declare (type (unsigned-byte 64) th-small th-wrk g-th))
              (when (<= g-th #xFFFFFFFF)
                (cond ((= (plnkg has-const) 1)
                       (when (>= (plnkg count) g-th)
                         (setf (plnkg threshold) (the (unsigned-byte 32) g-th))
                         (return-from decide +plnk-gpu+)))
                      ((or (>= (plnkg cbits) 32)
                           (>= (- (ash 1 (the (unsigned-byte 5) (plnkg cbits))) 1) g-th))
                       (setf (plnkg threshold) (the (unsigned-byte 32) g-th))
                       (return-from decide +plnk-gpu+))))))
          (setf (plnkg gpu-refuse) +plnk-gpu-price+)))
      (when (= +plnk-measured+ 0)
        ;; the fixed rule (ctil1's): a leaf in lanes, the outermost other on the workers
        (return-from decide
          (cond ((= (plnkg leaf) 1) +plnk-lanes+) ((= (plnkg nest) 0) +plnk-workers+) (t +plnk-serial+))))
      ;; a loop inside a worker runs there: no workers
      (when (or (/= (plnkg nest) 0) (<= +plnk-threads+ 1)) (return-from decide small-plan))
      ;; what each iteration saves on the workers; none: never the workers
      (when (<= small (+ share +plnk-item+)) (return-from decide small-plan))
      (let* ((gain (- small (+ share +plnk-item+)))
             (tq (+ (floor start gain) 1))
             (th (min tq #xFFFFFFFF)))
        (declare (type (unsigned-byte 64) gain tq) (type (unsigned-byte 32) th))
        (setf (plnkg threshold) th)
        (cond ((= (plnkg has-const) 1)
               (if (>= (plnkg count) th) +plnk-workers+ small-plan))
              ;; the count's type cannot reach the threshold
              ((and (< (plnkg cbits) 32) (< (- (ash 1 (the (unsigned-byte 5) (plnkg cbits))) 1) th)) small-plan)
              ;; the pool runs a loop of one iteration in its caller: no test for so few
              ((<= th 2) +plnk-workers+)
              (t +plnk-split+))))))

;;; ---- the entries: what lower.c calls ---------------------------------------------------------

(defmacro plan-entry (name c-name lambda-list &body body)
  "an entry of the plan, for lower.c: ctil lowers it into itself, as plnc_C-NAME (core's
   DEFINE-ENGINE-ENTRY), and lower.c calls that C through the engine table"
  `(define-engine-entry plancore ,name ,c-name ,lambda-list ,@body))

(plan-entry plng-begin "begin" (leaf nest has-const count cbits ctx wmax)
  "a new loop: LEAF 1 for a leaf body, NEST the independent loops around it, HAS-CONST 1 and COUNT
   for a constant count, else CBITS the bits of the count's type; CTX the bytes of context a worker
   copies, WMAX the widest value of the body in bits; its facts all 0"
  (declare (type u32 leaf nest has-const count cbits ctx wmax))
  (setf (plnkg leaf) leaf (plnkg nest) nest (plnkg has-const) has-const (plnkg count) count
        (plnkg cbits) cbits (plnkg ctx) ctx (plnkg wmax) wmax
        (plnkg gpu-bytes) 0 (plnkg gpu-up-bytes) 0 (plnkg gpu-rb-bytes) 0
        (plnkg gpu-xfer-set) 0 (plnkg gpu-xfer-fs) 0
        (plnkg gpu-flags) 0 (plnkg gpu-refuse) 0)
  (dotimes (k +plnk-facts+) (setf (plnkg facts k) 0))
  0)

(plan-entry plng-fact "fact" (class depth n)
  "N operations of CLASS at DEPTH (0 to 2) of the body: they add to those given before"
  (declare (type u32 class depth n))
  (when (and (< class +plnk-classes+) (< depth +plnk-depths+))
    (let ((at (+ (* class +plnk-depths+) depth)))
      (declare (type u32 at))
      (setf (plnkg facts at) (min +plnk-fact-max+ (+ (plnkg facts at) (min n +plnk-fact-max+))))))
  0)

(plan-entry plng-decide "decide" ()
  "the plan of the loop of the facts given: +PLNK-SERIAL+, +PLNK-LANES+, +PLNK-WORKERS+, +PLNK-SPLIT+,
   or +PLNK-GPU+"
  (plnk-decide))

(plan-entry plng-threshold "threshold" ()
  "the last decision's count from which the workers or GPU are cheaper (0: none)"
  (plnkg threshold))

(plan-entry plng-small "small" ()
  "the last decision's plan of one thread, below the threshold: +PLNK-SERIAL+ or +PLNK-LANES+"
  (plnkg small))

(plan-entry plng-item "item" ()
  "the last decision's cost of an iteration, in thousandths of a cycle"
  (plnkg item))

(plan-entry plng-gpu-cal "gpu_cal" (ok gpu-launch-fs gpu-op-fs gpu-lane-fs gpu-copy-mbps cpu-op-fs)
  "set calibrated GPU and CPU probe prices for +PLNK-GPU+ (GPU-OP-FS an operation over the device's lanes,
   GPU-LANE-FS one in a lane that runs alone: ctil_gpu_probe's op_fs and lane_fs); OK 0, or a price of 0,
   resets to CPU-only default"
  (declare (type u32 ok) (type u64 gpu-launch-fs gpu-op-fs gpu-lane-fs gpu-copy-mbps cpu-op-fs))
  (if (and (= ok 1) (> gpu-op-fs 0) (> gpu-lane-fs 0) (> cpu-op-fs 0))
      (setf (plnkg gpu-ok) 1
            (plnkg gpu-int64-ok) 1
            (plnkg gpu-launch) gpu-launch-fs
            (plnkg gpu-op-fs) gpu-op-fs
            (plnkg gpu-lane-fs) gpu-lane-fs
            (plnkg gpu-copy-mbps) gpu-copy-mbps
            (plnkg cpu-op-fs) cpu-op-fs)
      (setf (plnkg gpu-ok) 0
            (plnkg gpu-int64-ok) 0
            (plnkg gpu-launch) 0
            (plnkg gpu-op-fs) 0
            (plnkg gpu-lane-fs) 0
            (plnkg gpu-copy-mbps) 0
            (plnkg cpu-op-fs) 0))
  (plnkg gpu-ok))

(plan-entry plng-gpu-ok "gpu_ok" ()
  "1 when PLNG-GPU-CAL gave the GPU's prices: a loop may be planned +PLNK-GPU+, its kernel worth lowering"
  (plnkg gpu-ok))

(plan-entry plng-gpu-caps "gpu_caps" (int64-ok)
  "set calibrated GPU device capability flags (INT64-OK 1 when shaderInt64 is supported)"
  (declare (type u32 int64-ok))
  (setf (plnkg gpu-int64-ok) (if (= int64-ok 0) 0 1))
  (plnkg gpu-int64-ok))

(plan-entry plng-gpu-flags "gpu_flags" (flags)
  "set GPU-eligibility bitmask (+PLNK-FLAG-*+) for the current loop"
  (declare (type u32 flags))
  (setf (plnkg gpu-flags) flags)
  flags)

(plan-entry plng-gpu-refuse "gpu_refuse" ()
  "the last decision's GPU refusal code (+PLNK-GPU-*+, 0 when chosen)"
  (plnkg gpu-refuse))

(plan-entry plng-gpu-bytes "gpu_bytes" (bytes)
  "additional host-device transfer bytes per iteration for the current loop"
  (declare (type u32 bytes))
  (setf (plnkg gpu-bytes) bytes)
  bytes)

(plan-entry plng-gpu-xfer "gpu_xfer" (up-bytes rb-bytes)
  "set split upload and readback staging bytes per iteration for the current loop"
  (declare (type u64 up-bytes rb-bytes))
  (setf (plnkg gpu-up-bytes) up-bytes
        (plnkg gpu-rb-bytes) rb-bytes
        (plnkg gpu-xfer-set) 1)
  (the u64 (min #xFFFFFFFFFFFFFFFF (+ up-bytes rb-bytes))))

(plan-entry plng-gpu-arr "gpu_arr" (bytes elem-bits writable)
  "accumulate one array's widened staging bytes per iteration (4x writable u8/i8, 2x writable u16/i16, 1x else)"
  (declare (type u64 bytes) (type u32 elem-bits writable))
  (let* ((mult (cond ((and (/= writable 0) (<= elem-bits 8)) 4)
                     ((and (/= writable 0) (<= elem-bits 16)) 2)
                     (t 1)))
         (wb (the u64 (min #xFFFFFFFFFFFFFFFF (* bytes mult))))
         (up (the u64 (min #xFFFFFFFFFFFFFFFF (+ (plnkg gpu-up-bytes) wb)))))
    (declare (type u64 mult wb up))
    (setf (plnkg gpu-up-bytes) up
          (plnkg gpu-xfer-set) 1)
    (when (/= writable 0)
      (setf (plnkg gpu-rb-bytes)
            (the u64 (min #xFFFFFFFFFFFFFFFF (+ (plnkg gpu-rb-bytes) wb)))))
    (the u64 (min #xFFFFFFFFFFFFFFFF (+ up (plnkg gpu-rb-bytes))))))

(plan-entry plng-gpu-xfer-fs "gpu_xfer_fs" ()
  "the last decision's per-item host-device transfer cost in femtoseconds"
  (plnkg gpu-xfer-fs))

(plan-entry plng-gpu-launch "gpu_launch" ()
  "the last decision's calibrated GPU launch + context transfer cost, in femtoseconds"
  (plnkg gpu-eff-launch))

(plan-entry plng-gpu-per "gpu_per" ()
  "the last decision's calibrated GPU per-item compute + transfer cost, in femtoseconds"
  (plnkg gpu-per))

(plan-entry plng-gpu-lat "gpu_lat" ()
  "the last decision's GPU time of one iteration alone in a lane (its operations at the lane's time), in
   femtoseconds: the least a kernel of fewer iterations than lanes costs past its launch"
  (plnkg gpu-lat))

(plan-entry plng-cpu-per "cpu_per" ()
  "the last decision's calibrated best CPU per-item cost, in femtoseconds"
  (plnkg cpu-per))

;; the evaluator runs ctil's C of the entries above from here on, when ctil was built from this file
#+ctil (%engine 'plancore)
