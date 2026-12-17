;;;; main.lisp - the Xbox Series X|S as a program: load a title's executable and DLLs, run it.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The machine's part of the emulator binary of XSPE_MACHINE=xsx; the
;;;; command line's shared options, the run loop and save states are the run
;;;; interface's (src/run/machine.lisp). IMAGE is the title's executable (a
;;;; PE32+ image); the DLLs it imports that the HLE does not provide are
;;;; loaded from its directory. There is no GPU yet: the run ends when the
;;;; program exits or faults.

(defpackage :sys.xsx.main
  (:use :cl :core :lib :sys.x64 :os.xbox :run))

(in-package :sys.xsx.main)

(define-machine-options "IMAGE: an Xbox title's executable (a PE32+ image)")

;; the machine's state, for save states
(define-state :packages (:sys.x64 :os.xbox))

(defun apply-options ()
  (setq *fmt-verbose* (min *opt-log* 3)))

;;; ---- the run interface's hooks (src/run/machine.lisp) ----------------------------------------

(define-machine-counters :insns *cpu-insns* :loaded ((apply-options) (hle-loaded)))

(defun machine-boot ()
  (apply-options)
  ;; the wide space, for the decoders that run in it (src/os/xbox/hle/xapush.lisp stages into it)
  (host-wmem-reserve 32)
  (stage-reset)
  (let* ((p (stage-alloc 4096)) (n (host-arg *opt-image* p 4096)))
    (if (<= n 0)
        fmt-e-io
        (let ((r (xbox-load-title p (wrap 32 n))))
          (when (= r fmt-ok)
            (xbox-say 0 "entry " (hex (aref *mod-entry* 0) 8) " of " (udec *mod-count*) " modules; imports: "
                      (udec *link-module*) " from modules, " (udec *link-hle*) " HLE, " (udec *link-unknown*) " unknown")
            (xbox-start))
          r))))

(defun machine-exit-status ()
  "the title's exit code (its entry's result, or ExitProcess's), a 32-bit Windows code as the signed status the host takes"
  (sext 32 (wrap 32 *exit-code*)))

(defun machine-peek (address) (declare (type u32 address)) (mem-read 32 address :le))

(defun machine-run (until)
  (declare (type u64 until) (ignorable until))
  ;; the threads, at most a million instructions, and no more than --insns leaves (os-xbox's xbox-run)
  (let ((more (xbox-run (if (= *opt-insns* 0) 1000000 (max 1 (min 1000000 (- *opt-insns* (min *opt-insns* *cpu-insns*))))))))
    (hle-slice)
    (if (and (= more 1) (= *cpu-stopped* 0)) +run-go+ +run-exit+)))

(defun machine-summary (real-us)
  (declare (type u64 real-us))
  (when (>= *fmt-verbose* 2)
    (say 0 "cpu: at " (hex (isa.x86:x86-rip *cpu*) 8))
    (say-trail))
  (say 0 "run: instructions " (udec *cpu-insns*) ", hle todo calls " (udec *hle-todo-calls*)
       ", unknown calls " (udec *hle-unknown-calls*) ", exit " (udec *exit-code*)
       ", real " (udec (floor real-us 1000)) " ms"))

(define-machine-entry)
