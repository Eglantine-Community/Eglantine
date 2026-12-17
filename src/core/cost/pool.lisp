;;;; pool.lisp - what a pool of threads costs on a CPU of a cost model: measured props, by model.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The pool of resolute/common/ctilpool.h (ctil's engines' workers, tools/btil/src/pool.c; the
;;;; unix resolute's host_par_for) runs an independent loop's iterations on threads (docs/ctil.md,
;;;; "Independent loops"). What it costs is a fact of the machine, as a cost model's rows are, but
;;;; no ucas table has it, so it is measured here and kept beside the models: one entry for each
;;;; model (src/isa/x86/cost/<model>.lisp, src/core/cost/generic.lisp) that a machine of ours was
;;;; measured on. ctil's plan engine (tools/ctil/src/plancore.lisp) reads the entry of the build CPU's
;;;; model; a model with no entry gets the fixed plan, and plancore says so.
;;;;
;;;; An entry: (model :threads W :start S :item I :call C :machine "..."), in the model's unit
;;;; (cycles of the core):
;;;;   :threads  the pool's size with its caller when it was measured: the online CPUs
;;;;   :start    a loop of W empty iterations on the made pool: the wake of the W - 1 threads and the
;;;;             wait for the last (the pool is made once, at the first loop of a process: not here)
;;;;   :item     each iteration more, in a loop of 2^20 empty ones: the shared counter's atomic add
;;;;             under contention, the call of the iteration's function
;;;;   :call     a call of an empty function through a pointer, the caller alone
;;;;
;;;; How: tools/ctil/tests/poolbench.c (its header), the median of 9 runs each, cycles from ns by
;;;; the clock it measures (a chain of 2^28 dependent adds). Repeat it on an idle machine: a loaded
;;;; one gives a start twice as long.

(in-package :core)

(defparameter *pool-costs*
  '(;; Intel Core i5-9400 (Coffee Lake, 6 cores, no SMT), FreeBSD 15.0, clang 19, on fbsd-srv, 2026-12-10:
    ;; idle, clock 3.85 cycles/ns
    ("SKL" :threads 6 :start 22400 :item 72 :call 6
     :machine "i5-9400, FreeBSD 15.0, tools/ctil/tests/poolbench.c 2026-12-10")
    ;; AMD Ryzen 5 7500F (Zen 4, 6 cores / 12 threads), Linux 6.18.60, clang 23.1.6, 2026-12-14:
    ;; idle, clock 5.20 cycles/ns (median of 3x9 runs: start 51746, item 44.3, call 6.0)
    ("ZNVER4" :threads 12 :start 51746 :item 44 :call 6
     :machine "Ryzen 5 7500F, Linux 6.18.60, clang 23.1.6, tools/ctil/tests/poolbench.c 2026-12-14"))
  "(model :threads W :start S :item I :call C :machine TEXT) for each cost model measured; the
   file's header says what each is and how it was measured")

(defun pool-costs (model)
  "the plist of the pool's costs on cost model MODEL (a name, any case), or nil when none was
   measured"
  (cdr (assoc (string-upcase (if (symbolp model) (symbol-name model) model)) *pool-costs* :test #'string=)))
