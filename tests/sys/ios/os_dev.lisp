;;;; os_dev.lisp - ISA-independent unit tests for the OS.DARWIN layer (no guest ISA loaded).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :os.darwin)

(defparameter *os-fail* 0)
(defun os-chk (name got want)
  (when (/= got want)
    (setq *os-fail* (+ *os-fail* 1))
    (format t "FAIL ~A: got ~16,'0X want ~16,'0X~%" name got want)))

(defun run-os-darwin-tests ()
  (darwin-reset)
  (loader-reset)
  (darwin-tls-page-init)
  ;; 1. 39-bit wide memory & Darwin TSD/TLS page layout
  (os-chk "tls-self" (ios-r64 (+ +tls-base+ #x00)) +tls-base+)
  (os-chk "tls-reply" (ios-r64 (+ +tls-base+ #x10)) +mach-reply-port+)
  (os-chk "tls-thread" (ios-r64 (+ +tls-base+ #x18)) +mach-thread-self+)
  (os-chk "tls-guard" (ios-r64 (+ +tls-base+ #x28)) #x5A5A5A5A5A5A5A5A)
  ;; 2. ISA-parametric BSD syscall dispatch
  (os-chk "bsd-getpid" (darwin-bsd-call +sys-getpid+ 0 0 0 0 0 0) 1000)
  (os-chk "bsd-getpid-err" *bsd-last-err* 0)
  (os-chk "bsd-read-badfd" (darwin-bsd-call +sys-read+ 99 0 0 0 0 0) +ebadf+)
  (os-chk "bsd-read-err" *bsd-last-err* 1)
  (let ((va (darwin-bsd-call +sys-mmap+ 0 #x4000 3 #x1002 0 0)))
    (os-chk "bsd-mmap" va +mmap-base+)
    (os-chk "bsd-munmap" (darwin-bsd-call +sys-munmap+ va #x4000 0 0 0 0) 0))
  ;; 3. ISA-parametric Mach trap dispatch
  (os-chk "mach-reply" (darwin-mach-call +trap-mach-reply-port+ 0) +mach-reply-port+)
  (os-chk "mach-task" (darwin-mach-call +trap-mach-task-self+ 0) +mach-task-self+)
  ;; 4. ISA-parametric libSystem HLE dispatch
  (let ((p (darwin-libsystem-call +stub-malloc+ #x40 0 0)))
    (os-chk "libsys-malloc" p +heap-base+)
    (os-chk "libsys-pthread" (darwin-libsystem-call +stub-pthread-self+ 0 0 0) +tls-base+)
    (darwin-libsystem-call +stub-free+ p 0 0)
    (os-chk "libsys-free-cnt" *free-count* 1))
  (format t "os_darwin_dev: ~D failures~%" *os-fail*))

(run-os-darwin-tests)
