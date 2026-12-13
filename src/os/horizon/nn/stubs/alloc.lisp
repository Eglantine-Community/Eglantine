;;;; alloc.lisp - the nn functions of the family alloc with no body here yet.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; Copyright 2026 the ScarletNX contributors
;;;;
;;;; Each function a DEFHOOK with no body (../hook.lisp): its prototype, and the versions it holds for; its own
;;;; code runs. First taken from ScarletNX's .hook files ([SCARLETNX]).

(in-package :os.horizon.nn)

(defhook alloc-vector-free "_ZNSt3__113__vector_baseI*NS_9allocatorI*EEED1Ev"
  :family alloc :ret :void :args ((self :addr))
  :pattern 1 :check alloc-vector-shape)

(defhook alloc-vector-free "_ZNSt3__113__vector_baseI*NS_9allocatorI*EEED2Ev"
  :family alloc :ret :void :args ((self :addr))
  :pattern 1 :check alloc-vector-shape)

(defhook alloc-new "_Znam"
  :family alloc :ret :addr :args ((size :u64))
  :check alloc-new-shape)

(defhook alloc-new "_Znwm"
  :family alloc :ret :addr :args ((size :u64))
  :check alloc-new-shape)

(defhook alloc-new-nothrow "_ZnamRKSt9nothrow_t"
  :family alloc :ret :addr :args ((size :u64) (nothrow :addr))
  :check alloc-new-shape)

(defhook alloc-new-nothrow "_ZnwmRKSt9nothrow_t"
  :family alloc :ret :addr :args ((size :u64) (nothrow :addr))
  :check alloc-new-shape)

(defhook alloc-new-aligned "_ZnamSt11align_val_t"
  :family alloc :ret :addr :args ((size :u64) (align :u64))
  :check alloc-new-shape)

(defhook alloc-new-aligned "_ZnwmSt11align_val_t"
  :family alloc :ret :addr :args ((size :u64) (align :u64))
  :check alloc-new-shape)

(defhook alloc-new-aligned-nothrow "_ZnamSt11align_val_tRKSt9nothrow_t"
  :family alloc :ret :addr :args ((size :u64) (align :u64) (nothrow :addr))
  :check alloc-new-shape)

(defhook alloc-new-aligned-nothrow "_ZnwmSt11align_val_tRKSt9nothrow_t"
  :family alloc :ret :addr :args ((size :u64) (align :u64) (nothrow :addr))
  :check alloc-new-shape)
