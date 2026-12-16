;;;; devinfo.lisp - what the Intel GPUs of a generation share (Mesa's GFX<n>_FEATURES and _MAX_THREADS), and DEFI915-MODEL, a model of one.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Mesa's device table ([MESAINTEL] src/intel/dev/intel_device_info.c) gives each device its generation's
;;;; features and thread limits, then its own: KBL_CONFIG and CFL_CONFIG are both GFX9_FEATURES and
;;;; GFX9_MAX_THREADS with a platform of their own, and intel_device_info_kbl_gt2 and _cfl_gt2 add a GT and a
;;;; topology. The same here: *I915-GEN-FACTS* holds what a generation's devices share, under its :gen, and a
;;;; model (model/<name>.lisp) declares what is its own:
;;;;
;;;;   (defi915-model kbl :doc "..." :gen 90 :eu-encoding "Pre_Xe" :device-id #x5921 :platform "KBL" :gt 2
;;;;     :num-slices 1 :num-subslices 3 :max-eus-per-subslice 8 :l3-banks 4)
;;;;
;;;; is core's DEFMODEL of role :gpu with the properties given, then each of its generation's that it does not
;;;; give (a device gives its own value where it differs, as Mesa's kbl_gt1 its max_cs_threads). A generation
;;;; with no entry adds nothing: its models declare what they have.
;;;;
;;;; Gen 9 (90; Skylake, Kaby Lake, Coffee Lake): GFX8_FEATURES' 7 threads per EU, 32-byte GRF registers, the
;;;; LLC, 64-bit floats and integers; GFX9_FEATURES' 12 MHz timestamp; GFX9_MAX_THREADS' 336 threads of each
;;;; geometry stage and 56 compute threads a subslice.

(in-package :isa.i915)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *i915-gen-facts*
    '((90 :num-thread-per-eu 7 :grf-size 32 :has-llc t :has-64bit-float t :has-64bit-int t
          :timestamp-frequency 12000000 :max-vs-threads 336 :max-gs-threads 336 :max-tcs-threads 336
          :max-tes-threads 336 :max-cs-threads 56))
    "((gen property value ...) ...): what the devices of a generation (Mesa's verx10) share")

  (defun i915-gen-facts (gen)
    "the properties generation GEN's devices share (nil: none described)"
    (rest (assoc gen *i915-gen-facts*))))

(defmacro defi915-model (name &rest props &key gen &allow-other-keys)
  "core's DEFMODEL NAME of an Intel GPU (:family i915, :isa i915, :role :gpu): PROPS, then each property of its
   generation's (*I915-GEN-FACTS* under GEN) that PROPS do not give"
  (unless (integerp gen)
    (error "the Intel GPU model ~(~A~) gives :gen ~S: its generation is Mesa's verx10 (90 for gen 9)" name gen))
  `(defmodel ,name :family i915 :isa i915 :role :gpu ,@props
     ,@(loop for (k v) on (i915-gen-facts gen) by #'cddr
             when (eq (getf props k :none) :none) append (list k v))))
