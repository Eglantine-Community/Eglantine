;;;; hle.lisp - the HLE of the PSP's kernel and libraries: declarative :mips-eabi32 hooks by NID.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;;   (defphle #x42EC03AC "sceIoWrite" (fd data size) body...)
;;;; registers the hook in core's shared hook table (src/core/hook.lisp,
;;;; :abi :mips-eabi32, :via :import, :install :thunk) and defines the HLE
;;;; function of that NID (its name pspsdk's stub [PSPSDK]); each parameter
;;;; is placed by HOOK-LAYOUT :mips-eabi32 (a0-a3 and t0-t3), and the body's
;;;; value is the result in v0 ((phle-result64 v) a 64-bit one in v0 and v1).
;;;; A function that switches threads (a wait, an exit) says so with
;;;; HLE-SWITCHED: its result was written before the switch. An import with
;;;; no HLE says so at its first call, by NID and library, and returns 0
;;;; (counted: the run's summary).

(in-package :sys.psp)

(declaim (type u8 *hle-switched*) (type u32 *hle-unknown-calls*) (type u64 *hle-hi*))
(defparameter *hle-switched* 0)
(defparameter *hle-unknown-calls* 0)
(defparameter *hle-hi* 0)             ; v1, for a 64-bit result

(defmacro defphle (nid name (&rest args) &body body)
  (let ((sym (intern (format nil "PHLE-~:@(~A~)" name) :sys.psp))
        (typed (mapcar (lambda (a) (list a :u32)) args)))
    (hook-declare name (list :abi :mips-eabi32 :via :import :install :thunk
                             :nid nid :handler sym :ret :u32 :args typed
                             :effects :any :outcomes '(:go :blocked :ended)))
    `(defun ,sym (,@args)
       (declare (type u32 ,@args) (ignorable ,@args))
       ,@body)))

;; a 64-bit result: its high word to v1
(defmacro phle-result64 (v) `(let ((x ,v)) (setq *hle-hi* (ash x -32)) (wrap 32 x)))
