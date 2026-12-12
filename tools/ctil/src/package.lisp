;;;; package.lisp - the package of ctil in Lisp
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; ctil in Lisp (tools/btil/README.md): the transpiler written in the static subset, part by part,
;;;; beside btil's C. Its first part is the reader (form.lisp, rdnum.lisp, read.lisp). It runs in btil's
;;;; evaluator and in ECL, and btil lowers it to C as an engine.

(defpackage :ctil
  (:use :cl :core)
  (:export
   ;; the form store (form.lisp)
   #:rd-reset #:rd-text-byte #:rd-feature #:rd-read-all #:rd-failed #:rd-fail-line #:rd-fail-arg #:rd-ntop #:rd-top #:rd-top-end
   #:rd-kind #:rd-a #:rd-b #:rd-iv #:rd-mark #:rd-line #:rd-pkp #:rd-pkl #:rd-pool-byte #:rd-limb
   #:+f-nil+ #:+f-cons+ #:+f-sym+ #:+f-int+ #:+f-big+ #:+f-float+ #:+f-str+ #:+f-char+ #:+f-vec+
   #:+f-readeval+
   #:+m-here+ #:+m-external+ #:+m-internal+ #:+m-keyword+ #:+m-uninterned+ #:+m-cl+))
