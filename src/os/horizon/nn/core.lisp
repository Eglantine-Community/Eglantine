;;;; core.lisp - os_core: the core the calling thread runs on.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; Copyright 2026 the ScarletNX contributors
;;;; After ScarletNX's src/nx/nn/os_sync.c (os_core_number) ([SCARLETNX]).
;;;;
;;;; nn::os::GetCurrentCoreNumber and ThreadManagerImplByHorizon's: the core
;;;; the kernel runs the calling thread on, as svcGetCurrentProcessorNumber
;;;; answers, with no SVC.

(in-package :os.horizon.nn)

(defhook os-core-number "_ZN2nn2os20GetCurrentCoreNumberEv"
  :family os-core :ret :i32 :args ()
  (aref *thr-core* *thr-current*))

(defhook os-core-number-impl "_ZNK2nn2os6detail26ThreadManagerImplByHorizon20GetCurrentCoreNumberEv"
  :family os-core :ret :i32 :args ((self :addr))
  (aref *thr-core* *thr-current*))
