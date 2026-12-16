;;;; dev.lisp - unit tests for Android arm64 bionic TLS, brk/mmap/malloc, Linux SVC and bionic HLE.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.android)

(defparameter *fail* 0)
(defun chk (name got want)
  (when (/= got want)
    (setq *fail* (+ *fail* 1))
    (format t "FAIL ~A: got ~16,'0X want ~16,'0X~%" name got want)))

(defun run-dev-tests ()
  (android-reset)
  ;; 1. Bionic TPIDR_EL0 TLS slot layout
  (chk "tpidr-el0" (a64-tpidr *cpu*) +tls-base+)
  (chk "tls-slot-self" (android-read64 (+ +tls-base+ (* +tls-slot-self+ 8))) +tls-base+)
  (chk "tls-slot-canary" (android-read64 (+ +tls-base+ (* +tls-slot-stack-guard+ 8))) +tls-stack-canary+)
  (chk "tls-slot-errno" (android-read64 (+ +tls-base+ (* +tls-slot-errno+ 8))) (+ +tls-base+ #x100))

  ;; 2. brk, mmap/munmap, and bionic malloc/free allocators
  (chk "brk-query" (android-brk 0) +brk-base+)
  (chk "brk-grow" (android-brk (+ +brk-base+ #x2000)) (+ +brk-base+ #x2000))
  (let ((ma (android-mmap 0 #x3000))
        (mp (android-malloc #x100)))
    (chk "mmap-base" ma +mmap-base+)
    (chk "munmap-ok" (android-munmap ma #x3000) 0)
    (chk "malloc-base" mp +malloc-base+)
    (chk "free-ok" (android-free mp) 1))

  ;; 3. Linux AArch64 SVC dispatch (getpid, gettid, write, clock_gettime, uname, futex)
  (setf (aref (a64-x *cpu*) 8) 172) ; getpid
  (svc-dispatch *cpu*)
  (chk "svc-getpid" (aref (a64-x *cpu*) 0) 1000)
  (setf (aref (a64-x *cpu*) 8) 178) ; gettid
  (svc-dispatch *cpu*)
  (chk "svc-gettid" (aref (a64-x *cpu*) 0) 1000)
  ;; write(1, "A64", 3)
  (android-write8 #x00100200 65) ; 'A'
  (android-write8 #x00100201 54) ; '6'
  (android-write8 #x00100202 52) ; '4'
  (setf (aref (a64-x *cpu*) 8) 64
        (aref (a64-x *cpu*) 0) 1
        (aref (a64-x *cpu*) 1) #x00100200
        (aref (a64-x *cpu*) 2) 3)
  (svc-dispatch *cpu*)
  (chk "svc-write-ret" (aref (a64-x *cpu*) 0) 3)
  (chk "stdout-len" *stdout-len* 3)
  (chk "stdout-ch0" (aref *stdout-buf* 0) 65)
  ;; clock_gettime(CLOCK_MONOTONIC, 0x00100240)
  (setf (aref (a64-x *cpu*) 8) 113
        (aref (a64-x *cpu*) 0) 1
        (aref (a64-x *cpu*) 1) #x00100240)
  (svc-dispatch *cpu*)
  (chk "svc-clock-ret" (aref (a64-x *cpu*) 0) 0)
  (chk "svc-clock-sec" (android-read64 #x00100240) 1700000000)
  ;; uname(0x00100300) -> "Linux"
  (setf (aref (a64-x *cpu*) 8) 160
        (aref (a64-x *cpu*) 0) #x00100300)
  (svc-dispatch *cpu*)
  (chk "svc-uname-L" (android-read8 #x00100300) 76)
  (chk "svc-uname-mach" (android-read8 (+ #x00100300 260)) 97) ; 'a' ("aarch64")

  ;; 4. Bionic symbol lookup, thunk words, log/string/memory hooks and display scan-out
  (let ((sa #x00100500))
    ;; "__android_log_print\0"
    (let ((bytes '(95 95 97 110 100 114 111 105 100 95 108 111 103 95 112 114 105 110 116 0))
          (i 0))
      (dolist (b bytes)
        (android-write8 (+ sa i) b)
        (setq i (+ i 1))))
    (chk "lookup-log" (bionic-lookup-name sa) +hook-log-print+)
    (let ((ta (bionic-thunk-addr +hook-log-print+)))
      (chk "thunk-svc" (android-read32 ta) (logior #xD4000001 (ash +hook-log-print+ 5)))
      (chk "thunk-ret" (android-read32 (+ ta 4)) #xD65F03C0)))

  ;; __android_log_print(4, "TAG", "OK")
  (android-write8 #x00100600 84) (android-write8 #x00100601 65)
  (android-write8 #x00100602 71) (android-write8 #x00100603 0)
  (android-write8 #x00100610 79) (android-write8 #x00100611 75)
  (android-write8 #x00100612 0)
  (setf (aref (a64-x *cpu*) 0) 4
        (aref (a64-x *cpu*) 1) #x00100600
        (aref (a64-x *cpu*) 2) #x00100610)
  (bionic-dispatch *cpu* +hook-log-print+)
  (chk "log-count" *log-count* 1)
  (chk "log-len" *log-len* 7) ; "TAG:OK\n"

  ;; Display surface present + RGBA8888 and RGB565 pixel scan-out
  (android-write32 #x00101000 #xFF563412) ; LE bytes: R=12, G=34, B=56, A=FF -> #x123456
  (setf (aref (a64-x *cpu*) 0) #x00101000
        (aref (a64-x *cpu*) 1) 16
        (aref (a64-x *cpu*) 2) 8)
  (bionic-dispatch *cpu* +hook-present+)
  (chk "present-cnt" *present-count* 1)
  (chk "fb-rgba-px" (android-pixel 0 0) #x123456)
  (setq *fb-fmt* +fb-fmt-rgb565+)
  (android-write16 #x00101000 #xF800) ; pure red
  (chk "fb-rgb565-px" (android-pixel 0 0) #xFF0000)

  ;; 4. the reference device's clocks (Pixel 9, Tensor G4): the virtual core is the X4's and the generic timer is
  ;; converted by the exact ratio, one second of the core's cycles being one second of the 19.2 MHz counter
  (chk "clock-x4" +cpu-hz-x4+ 3105000000)
  (chk "clock-a720" +cpu-hz-a720+ 2600000000)
  (chk "clock-a520" +cpu-hz-a520+ 1950000000)
  (chk "clock" +cpu-hz+ +cpu-hz-x4+)
  (chk "frame-cycles" +frame-cycles+ 51750000)
  (let ((now *now*))
    (setq *now* +cpu-hz+)
    (chk "counter-one-second" (a64-counter *cpu*) +cntfrq+)
    (setq *now* now))

  (format t "android_dev: ~D failures~%" *fail*))

(run-dev-tests)
