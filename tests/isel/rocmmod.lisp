;;;; rocmmod.lisp - the build model of a kit with the ROCm host (gpu-rocm), for rocmkit.cmake's kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Its one switch makes the ROCm host's setting active (HSA_RUNTIME, src/isa/rdna/host.lisp), whose option
;;;; (--hsa-runtime) the kit's entry then takes (src/core/setting.lisp).
(in-package :core)
(defmodel build :family build :role :build :features (:gpu-rocm))
