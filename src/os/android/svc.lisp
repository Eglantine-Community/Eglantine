;;;; svc.lisp - ISA-parametric Linux asm-generic/unistd.h syscall and bionic HLE core.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Guest boards under src/sys/android/<board>/ extract trap arguments from their CPU
;;;; registers and call ANDROID-LINUX-SYSCALL / ANDROID-BIONIC-CALL, storing the u64
;;;; result back into the guest ABI return register.

(in-package :os.android)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun bionic-fnv32-string (s)
    (let ((h #x811C9DC5))
      (dotimes (i (length s) h)
        (setq h (logand (* (logxor h (char-code (char s i))) #x01000193) #xFFFFFFFF))))))

;; Linux AArch64 (asm-generic/unistd.h) syscall numbers ([LINUX-A64-ABI])
(defconstant +sys-openat+          56)
(defconstant +sys-close+           57)
(defconstant +sys-lseek+           62)
(defconstant +sys-read+            63)
(defconstant +sys-write+           64)
(defconstant +sys-writev+          66)
(defconstant +sys-pread64+         67)
(defconstant +sys-pwrite64+        68)
(defconstant +sys-newfstatat+      79)
(defconstant +sys-fstat+           80)
(defconstant +sys-exit+            93)
(defconstant +sys-exit-group+      94)
(defconstant +sys-set-tid-addr+    96)
(defconstant +sys-futex+           98)
(defconstant +sys-nanosleep+       101)
(defconstant +sys-clock-gettime+   113)
(defconstant +sys-sched-yield+     124)
(defconstant +sys-uname+           160)
(defconstant +sys-getpid+          172)
(defconstant +sys-getppid+         173)
(defconstant +sys-getuid+          174)
(defconstant +sys-geteuid+         175)
(defconstant +sys-getgid+          176)
(defconstant +sys-getegid+         177)
(defconstant +sys-gettid+          178)
(defconstant +sys-brk+             214)
(defconstant +sys-munmap+          215)
(defconstant +sys-mmap+            222)
(defconstant +sys-mprotect+        226)
(defconstant +sys-getrandom+       278)

;; Linux negative errno constants (+neg-enoent+, +neg-ebadf+, etc.) are defined in vfs.lisp.

;; Bionic HLE hook IDs (1..+max-bionic-hooks+; 0 = reserved for Linux SVC #0)
(defconstant +hook-log-print+      1)
(defconstant +hook-log-write+      2)
(defconstant +hook-malloc+         3)
(defconstant +hook-calloc+         4)
(defconstant +hook-free+           5)
(defconstant +hook-memcpy+         6)
(defconstant +hook-memmove+        7)
(defconstant +hook-memset+         8)
(defconstant +hook-strlen+         9)
(defconstant +hook-puts+           10)
(defconstant +hook-exit+           11)
(defconstant +hook-errno+          12)
(defconstant +hook-cxa-atexit+     13)
(defconstant +hook-present+        14)
(defconstant +hook-abort+          15)
(defconstant +hook-dlopen+         16)
(defconstant +hook-dlsym+          17)
(defconstant +hook-dlclose+        18)
(defconstant +hook-unknown+        31)
(defconstant +max-bionic-hooks+    32)

(defconstant +buf-cap+             1024)

(declaim (type u32 *cur-pid* *cur-tid* *stdout-len* *log-len* *log-count* *prng-state*)
         (type u64 *svc-calls* *svc-unknown-calls* *bionic-calls* *clear-tid-addr*)
         (type (simple-array (unsigned-byte 8) (1024)) *stdout-buf* *log-buf*))
(defparameter *cur-pid* 1000)
(defparameter *cur-tid* 1000)
(defparameter *stdout-len* 0)
(defparameter *log-len* 0)
(defparameter *log-count* 0)
(defparameter *prng-state* #x243F6A88)
(defparameter *svc-calls* 0)
(defparameter *svc-unknown-calls* 0)
(defparameter *bionic-calls* 0)
(defparameter *clear-tid-addr* 0)
(defparameter *stdout-buf* (make-array 1024 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *log-buf* (make-array 1024 :element-type '(unsigned-byte 8) :initial-element 0))

(defun bionic-thunk-addr (hook-id)
  "Guest VA of the 8-byte trap+return thunk slot for HOOK-ID."
  (declare (type u32 hook-id))
  (+ +hle-thunk-base+ (* hook-id 8)))

;; Board/ISA hooks: declared notinline so each hardware board under src/sys/android/<board>/
;; redefines them for its guest clock, uname machine name, and trap+return thunk encoding.
(declaim (notinline android-clock-usec android-sleep-cycles android-write-uname-machine bionic-install-thunks))

(defun android-clock-usec ()
  "Virtual elapsed microseconds from the board's CPU clock (overridden by board)."
  0)

(defun android-sleep-cycles (cycles)
  "Advance the board's virtual clock by CYCLES on nanosleep (overridden by board)."
  (declare (type u64 cycles) (ignore cycles))
  nil)

(defun bionic-install-thunks ()
  "Install ISA-specific bionic HLE thunks at +hle-thunk-base+ (overridden by board)."
  nil)

(defun svc-reset ()
  (setq *cur-pid* 1000
        *cur-tid* 1000
        *stdout-len* 0
        *log-len* 0
        *log-count* 0
        *prng-state* #x243F6A88
        *svc-calls* 0
        *svc-unknown-calls* 0
        *bionic-calls* 0
        *clear-tid-addr* 0)
  (dotimes (i +buf-cap+)
    (setf (aref *stdout-buf* i) 0
          (aref *log-buf* i) 0))
  (vfs-reset)
  (bionic-install-thunks)
  nil)

(defun stdout-push-byte (b)
  (declare (type u8 b))
  (when (< *stdout-len* +buf-cap+)
    (setf (aref *stdout-buf* *stdout-len*) b)
    (setq *stdout-len* (+ *stdout-len* 1)))
  nil)

(defun log-push-byte (b)
  (declare (type u8 b))
  (when (< *log-len* +buf-cap+)
    (setf (aref *log-buf* *log-len*) b)
    (setq *log-len* (+ *log-len* 1)))
  nil)

(defun wmem-cstr-len (va)
  (declare (type u64 va))
  (when (= va 0) (return-from wmem-cstr-len 0))
  (let ((n 0))
    (declare (type u64 n))
    (loop
      (when (or (>= n 4096) (= (wmem-read 8 (+ va n)) 0))
        (return n))
      (setq n (+ n 1)))))

(defun wmem-fnv32-cstr (va)
  "32-bit FNV-1a hash of NUL-terminated ASCII string in wide guest memory at VA."
  (declare (type u64 va))
  (let ((h #x811C9DC5)
        (i 0))
    (declare (type u32 h i))
    (loop
      (when (>= i 256) (return h))
      (let ((b (wmem-read 8 (+ va i))))
        (declare (type u8 b))
        (when (= b 0) (return h))
        (setq h (wrap 32 (* (logxor h b) #x01000193))
              i (+ i 1))))))

(defmacro define-bionic-lookup ()
  `(defun bionic-lookup-name (va)
     "Map a NUL-terminated dynamic symbol name in wide memory at VA to a bionic HLE hook ID."
     (declare (type u64 va))
     (case (wmem-fnv32-cstr va)
       (,(bionic-fnv32-string "__android_log_print") +hook-log-print+)
       (,(bionic-fnv32-string "__android_log_write") +hook-log-write+)
       (,(bionic-fnv32-string "malloc") +hook-malloc+)
       (,(bionic-fnv32-string "calloc") +hook-calloc+)
       (,(bionic-fnv32-string "free") +hook-free+)
       (,(bionic-fnv32-string "memcpy") +hook-memcpy+)
       (,(bionic-fnv32-string "memmove") +hook-memmove+)
       (,(bionic-fnv32-string "memset") +hook-memset+)
       (,(bionic-fnv32-string "strlen") +hook-strlen+)
       (,(bionic-fnv32-string "puts") +hook-puts+)
       (,(bionic-fnv32-string "exit") +hook-exit+)
       (,(bionic-fnv32-string "_exit") +hook-exit+)
       (,(bionic-fnv32-string "abort") +hook-abort+)
       (,(bionic-fnv32-string "__errno") +hook-errno+)
       (,(bionic-fnv32-string "__cxa_atexit") +hook-cxa-atexit+)
       (,(bionic-fnv32-string "__cxa_finalize") +hook-cxa-atexit+)
       (,(bionic-fnv32-string "android_present_frame") +hook-present+)
       (,(bionic-fnv32-string "dlopen") +hook-dlopen+)
       (,(bionic-fnv32-string "dlsym") +hook-dlsym+)
       (,(bionic-fnv32-string "dlclose") +hook-dlclose+)
       (t +hook-unknown+))))
(define-bionic-lookup)

(defmacro write-cstr-literal (dst s)
  (let ((g (gensym "DST")))
    `(let ((,g ,dst))
       (declare (type u64 ,g))
       ,@(loop for i from 0 below (length s)
               collect `(wmem-write 8 (+ ,g ,i) ,(char-code (char s i))))
       (wmem-write 8 (+ ,g ,(length s)) 0))))

(defun android-write-uname-machine (dst)
  "Write the guest architecture name into struct utsname.machine at DST (overridden by board)."
  (declare (type u64 dst))
  (write-cstr-literal dst "generic")
  nil)

;; Declarative Linux asm-generic/unistd.h syscall hooks (src/core/hook.lisp, ABI from build)
(define-swi-hook-macro defandroid-svc
  :abi :build
  :at 0
  :selector :imm
  :selector-mask nil
  :prefix "ANDROID/SVC-"
  :package :os.android
  :outcomes (:go :ended)
  :cpu-sym nil
  :extra-params ((a0 u64) (a1 u64) (a2 u64) (a3 u64))
  :arg-type u64
  :return-value t
  :reg-form (lambda (idx) (nth idx '(a0 a1 a2 a3)))
  :stack-form (lambda (off) (declare (ignore off)) 0))

(defandroid-svc +sys-openat+ "linux::openat" :ret :u64
  :args ((dirfd :u64) (pathname :addr) (flags :u64) (mode :u64))
  (vfs-openat dirfd pathname flags mode))

(defandroid-svc +sys-close+ "linux::close" :ret :u64 :args ((fd :u64))
  (vfs-close fd))

(defandroid-svc +sys-lseek+ "linux::lseek" :ret :u64 :args ((fd :u64) (offset :u64) (whence :u64))
  (vfs-lseek fd offset whence))

(defandroid-svc +sys-read+ "linux::read" :ret :u64 :args ((fd :u64) (buf :addr) (count :usize))
  (vfs-read fd buf count))

(defandroid-svc +sys-pread64+ "linux::pread64" :ret :u64
  :args ((fd :u64) (buf :addr) (count :usize) (offset :u64))
  (vfs-pread fd buf count offset))

(defandroid-svc +sys-pwrite64+ "linux::pwrite64" :ret :u64
  :args ((fd :u64) (buf :addr) (count :usize) (offset :u64))
  (vfs-pwrite fd buf count offset))

(defandroid-svc +sys-newfstatat+ "linux::newfstatat" :ret :u64
  :args ((dirfd :u64) (pathname :addr) (statbuf :addr) (flags :u64))
  (vfs-newfstatat dirfd pathname statbuf flags))

(defandroid-svc +sys-fstat+ "linux::fstat" :ret :u64 :args ((fd :u64) (statbuf :addr))
  (vfs-fstat fd statbuf))

(defandroid-svc (+sys-sched-yield+ +sys-mprotect+) "linux::noop0" :ret :u64 :args () 0)

(defandroid-svc +sys-write+ "linux::write" :ret :u64 :args ((fd :u64) (buf :addr) (count :usize))
  (if (or (= fd 1) (= fd 2))
      (let ((cnt (min count 4096)))
        (declare (type u64 cnt))
        (dotimes (i (wrap 32 cnt))
          (stdout-push-byte (wmem-read 8 (+ buf i))))
        count)
      (vfs-write fd buf count)))

(defandroid-svc +sys-writev+ "linux::writev" :ret :u64 :args ((fd :u64) (iov :addr) (iovcnt :usize))
  (let ((total 0)
        (err 0)
        (n (min iovcnt 32)))
    (declare (type u64 total err n))
    (dotimes (i (wrap 32 n))
      (let* ((base (wmem-read 64 (+ iov (* i 16))))
             (len (wmem-read 64 (+ iov (* i 16) 8))))
        (declare (type u64 base len))
        (cond
          ((or (= fd 1) (= fd 2))
           (let ((c (min len 1024)))
             (declare (type u64 c))
             (dotimes (k (wrap 32 c))
               (stdout-push-byte (wmem-read 8 (+ base k)))))
           (setq total (+ total len)))
          (t
           (let ((w (vfs-write fd base len)))
             (declare (type u64 w))
             (when (>= w #x8000000000000000)
               (setq err w)
               (return))
             (setq total (+ total w)))))))
    (if (and (/= err 0) (= total 0)) err total)))

(defandroid-svc (+sys-exit+ +sys-exit-group+) "linux::exit" :ret :u64 :args ((code :u64))
  :outcomes (:go :ended)
  (setq *exit-code* (wrap 32 code)
        *android-stop* 2)
  0)

(defandroid-svc +sys-set-tid-addr+ "linux::set_tid_address" :ret :u64 :args ((tidptr :addr))
  (setq *clear-tid-addr* tidptr)
  *cur-tid*)

(defandroid-svc +sys-futex+ "linux::futex" :ret :u64 :args ((uaddr :addr) (op :u64) (val :u64))
  (let ((cmd (logand op #x7F)))
    (declare (type u64 cmd))
    (cond ((or (= cmd 0) (= cmd 9)) ; FUTEX_WAIT / FUTEX_WAIT_BITSET
           (if (and (/= uaddr 0) (/= (wmem-read 32 uaddr) (wrap 32 val)))
               +neg-eagain+
               0))
          (t 0))))

(defandroid-svc +sys-nanosleep+ "linux::nanosleep" :ret :u64 :args ()
  (android-sleep-cycles 1000)
  0)

(defandroid-svc +sys-clock-gettime+ "linux::clock_gettime" :ret :u64 :args ((clk-id :u64) (tp :addr))
  (when (/= tp 0)
    (let* ((us (android-clock-usec))
           (sec (+ 1700000000 (floor us 1000000)))
           (nsec (* (mod us 1000000) 1000)))
      (declare (type u64 us sec nsec))
      (wmem-write 64 tp sec)
      (wmem-write 64 (+ tp 8) nsec)))
  0)

(defandroid-svc +sys-uname+ "linux::uname" :ret :u64 :args ((buf :addr))
  ;; struct utsname: 5 fields of 65 bytes each (sysname, nodename, release, version, machine)
  (when (/= buf 0)
    (dotimes (i 390) (wmem-write 8 (+ buf i) 0))
    (write-cstr-literal (+ buf 0)   "Linux")
    (write-cstr-literal (+ buf 65)  "android")
    (write-cstr-literal (+ buf 130) "6.1.0")
    (write-cstr-literal (+ buf 195) "#1 SMP")
    (android-write-uname-machine (+ buf 260)))
  0)

(defandroid-svc +sys-getpid+ "linux::getpid" :ret :u64 :args () *cur-pid*)
(defandroid-svc +sys-getppid+ "linux::getppid" :ret :u64 :args () 1)
(defandroid-svc (+sys-getuid+ +sys-geteuid+ +sys-getgid+ +sys-getegid+) "linux::getid" :ret :u64 :args () 10000)
(defandroid-svc +sys-gettid+ "linux::gettid" :ret :u64 :args () *cur-tid*)
(defandroid-svc +sys-brk+ "linux::brk" :ret :u64 :args ((addr :addr)) (android-brk addr))
(defandroid-svc +sys-munmap+ "linux::munmap" :ret :u64 :args ((addr :addr) (len :usize)) (android-munmap addr len))

(defandroid-svc +sys-mmap+ "linux::mmap" :ret :u64 :args ((addr :addr) (len :usize))
  (let ((va (android-mmap addr len)))
    (declare (type u64 va))
    (if (= va 0) +neg-enomem+ va)))

(defandroid-svc +sys-getrandom+ "linux::getrandom" :ret :u64 :args ((buf :addr) (buflen :usize))
  (let ((cnt (min buflen 256)))
    (declare (type u64 cnt))
    (dotimes (i (wrap 32 cnt))
      (setq *prng-state* (wrap 32 (+ (* *prng-state* 1664525) 1013904223)))
      (wmem-write 8 (+ buf i) (ldb (byte 8 16) *prng-state*)))
    cnt))

(define-swi-dispatch android-linux-syscall
  :abi :build
  :at 0
  :mask nil
  :cpu-sym nil
  :num-sym nr
  :num-type u64
  :extra-params ((a0 u64) (a1 u64) (a2 u64) (a3 u64))
  :return-value t
  :doc "Dispatch a Linux asm-generic/unistd.h syscall and return its 64-bit result."
  :prologue ((setq *svc-calls* (+ *svc-calls* 1)))
  :otherwise ((setq *svc-unknown-calls* (+ *svc-unknown-calls* 1))
              (when (>= *fmt-verbose* 1)
                (say 0 "android: unimplemented Linux syscall " (udec nr)))
              +neg-enosys+))

(defun log-capture-cstr (va)
  (declare (type u64 va))
  (when (= va 0) (return-from log-capture-cstr 0))
  (let ((i 0))
    (declare (type u32 i))
    (loop
      (when (>= i 256) (return i))
      (let ((b (wmem-read 8 (+ va i))))
        (declare (type u8 b))
        (when (= b 0) (return i))
        (log-push-byte b)
        (setq i (+ i 1))))))

;; Declarative bionic HLE hooks at +HLE-THUNK-BASE+ (src/core/hook.lisp, ABI from build)
(define-swi-hook-macro defandroid-bionic
  :abi :build
  :at +hle-thunk-base+
  :selector :imm
  :selector-mask #xFFFF
  :prefix "ANDROID/BIONIC-"
  :package :os.android
  :outcomes (:go :ended)
  :cpu-sym nil
  :extra-params ((a0 u64) (a1 u64) (a2 u64))
  :arg-type u64
  :return-value t
  :reg-form (lambda (idx) (nth idx '(a0 a1 a2)))
  :stack-form (lambda (off) (declare (ignore off)) 0))

(defandroid-bionic (+hook-log-print+ +hook-log-write+) "bionic::__android_log_write"
  :ret :u64 :args ((prio :u64) (tag :addr) (text :addr))
  (setq *log-count* (+ *log-count* 1))
  (let ((n1 (log-capture-cstr tag)))
    (declare (type u32 n1))
    (log-push-byte 58) ; ':'
    (let ((n2 (log-capture-cstr text)))
      (declare (type u32 n2))
      (log-push-byte 10) ; '\n'
      (+ n1 n2 2))))

(defandroid-bionic +hook-malloc+ "bionic::malloc" :ret :addr :args ((size :usize))
  (android-malloc size))

(defandroid-bionic +hook-calloc+ "bionic::calloc" :ret :addr :args ((nmemb :usize) (size :usize))
  (let* ((tot (wrap 64 (* nmemb size)))
         (p (android-malloc tot)))
    (declare (type u64 tot p))
    (when (and (/= p 0) (<= tot #x01000000))
      (dotimes (i (wrap 32 tot))
        (wmem-write 8 (+ p i) 0)))
    p))

(defandroid-bionic +hook-free+ "bionic::free" :ret :u64 :args ((ptr :addr))
  (android-free ptr)
  0)

(defandroid-bionic +hook-memcpy+ "bionic::memcpy"
  :ret :addr :args ((dst :addr) (src :addr) (n :usize))
  :effects ((:writes dst n) (:reads src n))
  (let ((cnt (min n #x01000000)))
    (declare (type u64 cnt))
    (dotimes (i (wrap 32 cnt))
      (wmem-write 8 (+ dst i) (wmem-read 8 (+ src i)))))
  dst)

(defandroid-bionic +hook-memmove+ "bionic::memmove"
  :ret :addr :args ((dst :addr) (src :addr) (n :usize))
  :effects ((:writes dst n) (:reads src n))
  (let ((cnt (min n #x01000000)))
    (declare (type u64 cnt))
    (if (or (<= dst src) (>= dst (+ src cnt)))
        (dotimes (i (wrap 32 cnt))
          (wmem-write 8 (+ dst i) (wmem-read 8 (+ src i))))
        (let ((i (wrap 32 cnt)))
          (declare (type u32 i))
          (loop
            (when (= i 0) (return))
            (setq i (- i 1))
            (wmem-write 8 (+ dst i) (wmem-read 8 (+ src i)))))))
  dst)

(defandroid-bionic +hook-memset+ "bionic::memset"
  :ret :addr :args ((dst :addr) (c :u64) (n :usize))
  :effects ((:writes dst n))
  (let ((cnt (min n #x01000000))
        (b (wrap 8 c)))
    (declare (type u64 cnt) (type u8 b))
    (dotimes (i (wrap 32 cnt))
      (wmem-write 8 (+ dst i) b)))
  dst)

(defandroid-bionic +hook-strlen+ "bionic::strlen" :ret :usize :args ((s :addr))
  (wmem-cstr-len s))

(defandroid-bionic +hook-puts+ "bionic::puts" :ret :u64 :args ((s :addr))
  (let ((n (wmem-cstr-len s)))
    (declare (type u64 n))
    (dotimes (i (wrap 32 n))
      (stdout-push-byte (wmem-read 8 (+ s i))))
    (stdout-push-byte 10)
    (+ n 1)))

(defandroid-bionic +hook-exit+ "bionic::exit" :ret :u64 :args ((code :u64))
  :outcomes (:go :ended)
  (setq *exit-code* (wrap 32 code)
        *android-stop* 2)
  0)

(defandroid-bionic +hook-abort+ "bionic::abort" :ret :u64 :args ()
  :outcomes (:go :ended)
  (setq *exit-code* 134
        *android-stop* 2)
  0)

(defandroid-bionic +hook-errno+ "bionic::__errno" :ret :addr :args ()
  (+ +tls-base+ +tls-errno-off+))

(defandroid-bionic +hook-cxa-atexit+ "bionic::__cxa_atexit" :ret :u64 :args ()
  0)

(defandroid-bionic +hook-present+ "bionic::android_present_frame"
  :ret :u64 :args ((fb :addr) (w :u64) (h :u64))
  (when (and (/= fb 0) (> w 0) (<= w 2160) (> h 0) (<= h 3840))
    (setq *fb-addr* fb
          *fb-w* (wrap 32 w)
          *fb-h* (wrap 32 h)
          *fb-stride* (wrap 32 w)
          *fb-fmt* +fb-fmt-rgba8888+
          *fb-enabled* 1))
  (setq *present-count* (+ *present-count* 1)
        *frames* (+ *frames* 1)
        *frame-done* 1)
  (android-frame)
  0)

(declaim (notinline android-dlsym-resolve))
(defun android-dlsym-resolve (name-va)
  "Resolve symbol NAME-VA for guest dlsym (extended by loader.lisp for Vulkan & loaded ELF exports)."
  (declare (type u64 name-va))
  (let ((hid (bionic-lookup-name name-va)))
    (declare (type u32 hid))
    (if (= hid +hook-unknown+) 0 (bionic-thunk-addr hid))))

(defandroid-bionic +hook-dlopen+ "bionic::dlopen" :ret :u64 :args ()
  1)

(defandroid-bionic +hook-dlsym+ "bionic::dlsym" :ret :u64 :args ((handle :u64) (sym :addr))
  (if (or (= sym 0) (= handle #xFFFFFFFFFFFFFFFF)) 0 (android-dlsym-resolve sym)))

(defandroid-bionic +hook-dlclose+ "bionic::dlclose" :ret :u64 :args ()
  0)

(define-swi-dispatch android-bionic-call
  :abi :build
  :at +hle-thunk-base+
  :mask #xFFFF
  :cpu-sym nil
  :num-sym hook-id
  :num-type u32
  :extra-params ((a0 u64) (a1 u64) (a2 u64))
  :return-value t
  :doc "Dispatch a bionic HLE hook call and return its 64-bit result."
  :prologue ((setq *bionic-calls* (+ *bionic-calls* 1)))
  :otherwise ((when (>= *fmt-verbose* 1)
                (say 0 "android: unimplemented bionic hook " (udec hook-id)))
              0))
