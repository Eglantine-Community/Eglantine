;;;; os_dev.lisp - ISA-independent unit tests for the OS.ANDROID layer (no guest ISA loaded).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :os.android)

(defparameter *os-fail* 0)
(defun os-chk (name got want)
  (when (/= got want)
    (setq *os-fail* (+ *os-fail* 1))
    (format t "FAIL ~A: got ~16,'0X want ~16,'0X~%" name got want)))

(defun run-os-android-tests ()
  (mem-reset)
  (display-reset)
  (svc-reset)
  ;; 1. Wide memory + bionic TLS + allocators
  (os-chk "tls-self" (android-read64 (+ +tls-base+ (* +tls-slot-self+ 8))) +tls-base+)
  (os-chk "tls-canary" (android-read64 (+ +tls-base+ (* +tls-slot-stack-guard+ 8))) +tls-stack-canary+)
  (os-chk "brk" (android-brk (+ +brk-base+ #x1000)) (+ +brk-base+ #x1000))
  (let ((ma (android-mmap 0 #x2000))
        (mp (android-malloc #x80)))
    (os-chk "mmap" ma +mmap-base+)
    (os-chk "munmap" (android-munmap ma #x2000) 0)
    (os-chk "malloc" mp +malloc-base+)
    (os-chk "free" (android-free mp) 1))
  ;; 2. ISA-parametric Linux asm-generic syscall dispatch
  (os-chk "sys-getpid" (android-linux-syscall 172 0 0 0 0) 1000)
  (os-chk "sys-getuid" (android-linux-syscall 174 0 0 0 0) 10000)
  (os-chk "sys-uname" (android-linux-syscall 160 #x00100300 0 0 0) 0)
  (os-chk "uname-linux" (android-read8 #x00100300) 76) ; 'L'
  (os-chk "uname-generic" (android-read8 (+ #x00100300 260)) 103) ; 'g' ("generic")
  ;; 3. Bionic HLE call dispatch (no CPU ISA needed)
  (let ((p (android-bionic-call +hook-malloc+ #x40 0 0)))
    (os-chk "bionic-malloc" p (+ +malloc-base+ #x80))
    (os-chk "bionic-errno" (android-bionic-call +hook-errno+ 0 0 0) (+ +tls-base+ +tls-errno-off+))
    (android-bionic-call +hook-free+ p 0 0))
  (format t "os_android_dev: ~D failures~%" *os-fail*))

(run-os-android-tests)
