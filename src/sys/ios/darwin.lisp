;;;; darwin.lisp - Darwin/XNU ARM64 svc #0x80 BSD/Mach syscall dispatch, TLS (TPIDRRO_EL0) & libSystem HLE.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :sys.ios)

;; Mach port names (deterministic non-zero send-right names)
(defconstant +mach-reply-port+  #x00000103)
(defconstant +mach-thread-self+ #x00000203)
(defconstant +mach-task-self+   #x00000303)
(defconstant +mach-host-self+   #x00000403)

;; Darwin BSD errno values
(defconstant +ebadf+  9)
(defconstant +enomem+ 12)
(defconstant +einval+ 22)
(defconstant +enosys+ 78)

;; BSD syscall numbers (XNU bsd/kern/syscalls.master)
(defconstant +sys-exit+               1)
(defconstant +sys-read+               3)
(defconstant +sys-write+              4)
(defconstant +sys-getpid+            20)
(defconstant +sys-munmap+            73)
(defconstant +sys-gettimeofday+     116)
(defconstant +sys-mmap+             197)
(defconstant +sys-bsdthread-reg+    366)
(defconstant +sys-thread-selfid+    372)

;; Mach trap magnitudes (negative X16; XNU osfmk/arm64/sleh.c & osfmk/kern/syscall_sw.c)
(defconstant +trap-mach-abstime+      3)  ; -3  MACH_ARM_TRAP_ABSTIME
(defconstant +trap-mach-conttime+     4)  ; -4  MACH_ARM_TRAP_CONTTIME
(defconstant +trap-mach-reply-port+  26)  ; -26 _kernelrpc_mach_reply_port
(defconstant +trap-mach-thread-self+ 27)  ; -27 thread_self_trap
(defconstant +trap-mach-task-self+   28)  ; -28 task_self_trap
(defconstant +trap-mach-host-self+   29)  ; -29 host_self_trap
(defconstant +trap-mach-timebase+    89)  ; -89 mach_timebase_info_trap

;; libSystem HLE symbol stub IDs (each stub at +stub-base+ + id*8: SVC #(#x1000+id); RET)
(defconstant +stub-unresolved+   0)
(defconstant +stub-puts+         1)
(defconstant +stub-write+        2)
(defconstant +stub-malloc+       3)
(defconstant +stub-calloc+       4)
(defconstant +stub-free+         5)
(defconstant +stub-memcpy+       6)
(defconstant +stub-memset+       7)
(defconstant +stub-exit+         8)
(defconstant +stub-mach-abstime+ 9)
(defconstant +stub-getpid+      10)
(defconstant +stub-pthread-self+ 11)
(defconstant +stub-count+       12)

;; mmap tracking table (64 active anonymous regions)
(defconstant +max-mmaps+ 64)

(declaim (type u32 *ios-pid* *bsd-calls* *mach-calls* *libsys-calls* *unhandled-syscalls*
                   *bsdthread-registered* *mmap-count* *free-count* *console-len*)
         (type u64 *heap-ptr* *mmap-ptr* *bsdthread-start* *bsdthread-wq* *bsdthread-tsd-off*)
         (type (simple-array (unsigned-byte 64) (64)) *mmap-va* *mmap-len*)
         (type (simple-array (unsigned-byte 8) (1024)) *console-buf*))

(defparameter *ios-pid* 1000)
(defparameter *bsd-calls* 0)
(defparameter *mach-calls* 0)
(defparameter *libsys-calls* 0)
(defparameter *unhandled-syscalls* 0)
(defparameter *bsdthread-registered* 0)
(defparameter *bsdthread-start* 0)
(defparameter *bsdthread-wq* 0)
(defparameter *bsdthread-tsd-off* 0)
(defparameter *heap-ptr* +heap-base+)
(defparameter *mmap-ptr* +mmap-base+)
(defparameter *mmap-count* 0)
(defparameter *free-count* 0)
(defparameter *console-len* 0)
(defparameter *mmap-va*  (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mmap-len* (make-array 64 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *console-buf* (make-array 1024 :element-type '(unsigned-byte 8) :initial-element 0))

(defun darwin-reset ()
  (setq *ios-pid* 1000
        *bsd-calls* 0
        *mach-calls* 0
        *libsys-calls* 0
        *unhandled-syscalls* 0
        *bsdthread-registered* 0
        *bsdthread-start* 0
        *bsdthread-wq* 0
        *bsdthread-tsd-off* 0
        *heap-ptr* +heap-base+
        *mmap-ptr* +mmap-base+
        *mmap-count* 0
        *free-count* 0
        *console-len* 0)
  (dotimes (i +max-mmaps+)
    (setf (aref *mmap-va* i) 0
          (aref *mmap-len* i) 0))
  (dotimes (i 1024)
    (setf (aref *console-buf* i) 0))
  nil)

(defun ios-stub-addr (id)
  "Return the guest virtual address of libSystem HLE trampoline ID."
  (declare (type u32 id))
  (wrap 64 (+ +stub-base+ (* id 8))))

(defun ios-install-stubs ()
  "Populate libSystem HLE trampolines at +stub-base+ and exit thunk at +exit-thunk+."
  (dotimes (id +stub-count+)
    (let* ((va (ios-stub-addr id))
           (imm (if (= id +stub-unresolved+) #x1FFF (+ #x1000 id)))
           (svc-insn (logior #xD4000001 (ash imm 5))))
      (declare (type u64 va) (type u32 imm svc-insn))
      (ios-w32 va svc-insn)
      (ios-w32 (wrap 64 (+ va 4)) #xD65F03C0))) ; RET
  ;; Default return thunk for main(): MOVZ X16, #1; SVC #0x80
  (ios-w32 +exit-thunk+ #xD2800030)            ; MOVZ X16, #1 (BSD exit)
  (ios-w32 (wrap 64 (+ +exit-thunk+ 4)) #xD4001001) ; SVC #0x80
  nil)

(defun ios-tls-init (cpu)
  "Initialise Darwin ARM64 TLS page (TPIDRRO_EL0 TSD slots) and preserve x18 platform register."
  (declare (type a64 cpu))
  ;; Clear first 512 bytes of TSD page
  (dotimes (i 64)
    (ios-w64 (wrap 64 (+ +tls-base+ (* i 8))) 0))
  ;; Standard Darwin libpthread TSD slot layout (libpthread tsd_private.h)
  (ios-w64 (wrap 64 (+ +tls-base+ #x00)) +tls-base+)         ; slot 0: pthread_self()
  (ios-w64 (wrap 64 (+ +tls-base+ #x08)) (+ +tls-base+ #x800)) ; slot 1: errno pointer
  (ios-w64 (wrap 64 (+ +tls-base+ #x10)) +mach-reply-port+)  ; slot 2: mig_reply_port
  (ios-w64 (wrap 64 (+ +tls-base+ #x18)) +mach-thread-self+) ; slot 3: mach_thread_self
  (ios-w64 (wrap 64 (+ +tls-base+ #x20)) +stack-top+)        ; slot 4: stack top
  (ios-w64 (wrap 64 (+ +tls-base+ #x28)) #x5A5A5A5A5A5A5A5A) ; slot 5: stack guard
  (ios-w64 (wrap 64 (+ +tls-base+ #x800)) 0)                 ; errno storage = 0
  ;; TPIDRRO_EL0 holds the TSD base pointer (low 3 bits = 0 -> CPU 0); TPIDR_EL0 = 0
  (setf (a64-tpidrro cpu) +tls-base+
        (a64-tpidr cpu) 0
        ;; Darwin ARM64 ABI reserves x18 as platform register; never clobbered by syscalls/stubs
        (aref (a64-x cpu) 18) +tls-base+)
  nil)

;;; ---- Console output buffer -----------------------------------------------------------------

(defun console-push-byte (b)
  (declare (type u8 b))
  (when (< *console-len* 1024)
    (setf (aref *console-buf* *console-len*) b)
    (mem-write 8 (+ +console-mem+ *console-len*) b)
    (setq *console-len* (+ *console-len* 1)))
  nil)

(defun ios-flush-console ()
  "Print captured console bytes (trimmed of trailing newline) if non-empty."
  (when (> *console-len* 0)
    (let ((n *console-len*))
      (declare (type u32 n))
      (loop while (and (> n 0)
                       (let ((c (aref *console-buf* (- n 1))))
                         (declare (type u8 c))
                         (or (= c 10) (= c 13))))
            do (setq n (- n 1)))
      (when (> n 0)
        (say 0 "ios console: " (text +console-mem+ n)))))
  nil)

;;; ---- Heap & anonymous mmap allocators ------------------------------------------------------

(defun ios-heap-alloc (sz zero-p)
  (declare (type u64 sz) (type u8 zero-p))
  (let* ((req (if (> sz 0) sz 16))
         (aligned (logand (wrap 64 (+ req 15)) #xFFFFFFFFFFFFFFF0))
         (p *heap-ptr*))
    (declare (type u64 req aligned p))
    (if (> (+ p aligned) +heap-limit+)
        0
        (progn
          (setq *heap-ptr* (+ p aligned))
          (when (= zero-p 1)
            (let ((i 0))
              (declare (type u64 i))
              (loop while (< i aligned) do
                (ios-w8 (wrap 64 (+ p i)) 0)
                (setq i (+ i 1)))))
          p))))

(defun ios-mmap-alloc (hint len flags)
  (declare (type u64 hint len) (type u32 flags) (ignore flags))
  (when (= len 0) (return-from ios-mmap-alloc 0))
  (let* ((aligned (logand (wrap 64 (+ len (- +page-size+ 1))) #xFFFFFFFFFFFFC000))
         (va (if (and (>= hint +mmap-base+) (< (+ hint aligned) +mmap-limit+)
                      (= (logand hint (- +page-size+ 1)) 0))
                 hint
                 *mmap-ptr*)))
    (declare (type u64 aligned va))
    (when (> (+ va aligned) +mmap-limit+)
      (return-from ios-mmap-alloc 0))
    (when (= va *mmap-ptr*)
      (setq *mmap-ptr* (+ va aligned)))
    ;; Zero newly mapped pages (bounded to first 1 MiB for fast deterministic startup)
    (let ((zlen (min aligned #x100000))
          (i 0))
      (declare (type u64 zlen i))
      (loop while (< i zlen) do
        (ios-w64 (wrap 64 (+ va i)) 0)
        (setq i (+ i 8))))
    ;; Record in mapping table
    (dotimes (slot +max-mmaps+)
      (when (= (aref *mmap-len* slot) 0)
        (setf (aref *mmap-va* slot) va
              (aref *mmap-len* slot) aligned)
        (setq *mmap-count* (+ *mmap-count* 1))
        (return)))
    va))

(defun ios-munmap (va len)
  (declare (type u64 va len) (ignore len))
  (dotimes (slot +max-mmaps+)
    (when (and (> (aref *mmap-len* slot) 0) (= (aref *mmap-va* slot) va))
      (setf (aref *mmap-va* slot) 0
            (aref *mmap-len* slot) 0)
      (when (> *mmap-count* 0)
        (setq *mmap-count* (- *mmap-count* 1)))
      (return-from ios-munmap 0)))
  0)

;;; ---- Darwin ARM64 carry-flag return helpers ------------------------------------------------
;;; On Darwin ARM64, BSD syscalls return with PSTATE.C=0 on success (X0=result) and PSTATE.C=1
;;; on error (X0=positive errno). NZCV layout in isa.a64: bit 1 is C.

(defun bsd-ok (cpu val)
  (declare (type a64 cpu) (type u64 val))
  (setf (aref (a64-x cpu) 0) (wrap 64 val)
        (a64-nzcv cpu) (logand (a64-nzcv cpu) #xD))
  nil)

(defun bsd-err (cpu err)
  (declare (type a64 cpu) (type u32 err))
  (setf (aref (a64-x cpu) 0) err
        (a64-nzcv cpu) (logior (a64-nzcv cpu) #x2))
  nil)

;;; ---- Darwin/XNU svc #0x80 & libSystem declarative :aapcs64 hooks (src/core/hook.lisp) ------

(defconstant +darwin-bsd-entry+  +exit-thunk+)
(defconstant +darwin-mach-entry+ (+ +exit-thunk+ #x100))

(defun darwin-write-guest (fd buf count)
  "Write COUNT bytes from guest VA BUF to console if FD is 1 or 2 -> bytes written, or -1."
  (declare (type u32 fd) (type u64 buf count))
  (if (or (= fd 1) (= fd 2))
      (let ((n (min count 1024))
            (i 0))
        (declare (type u64 n i))
        (loop while (< i n) do
          (console-push-byte (ios-r8 (wrap 64 (+ buf i))))
          (setq i (+ i 1)))
        (wrap 64 count))
      #xFFFFFFFFFFFFFFFF))

(define-swi-hook-macro defdarwin-bsd
  :abi :aapcs64
  :at +darwin-bsd-entry+
  :selector "X16"
  :selector-mask nil
  :prefix "IOS/BSD-"
  :package :sys.ios
  :outcomes (:go :error :ended)
  :cpu-sym cpu
  :cpu-type a64
  :arg-type u64
  :reg-form (lambda (idx) `(aref (a64-x cpu) ,idx))
  :stack-form (lambda (off) `(ios-r64 (wrap 64 (+ (aref (a64-x cpu) 31) ,off)))))

(defdarwin-bsd +sys-exit+ "bsd::exit" :ret :void :args ((code :u32)) :outcomes (:ended)
  (setq *exit-code* (logand code #xFF)
        *ios-stop* 2)
  (bsd-ok cpu 0))

(defdarwin-bsd +sys-read+ "bsd::read" :ret :isize :args ((fd :u32)) :outcomes (:error)
  (if (= (logand fd #xFFFFFFFF) 0)
      (bsd-ok cpu 0)                    ; stdin EOF
      (bsd-err cpu +ebadf+)))

(defdarwin-bsd +sys-write+ "bsd::write" :ret :isize :args ((fd :u32) (buf :addr) (count :usize)) :outcomes (:error)
  (let ((fd32 (logand fd #xFFFFFFFF)))
    (declare (type u32 fd32))
    (if (or (= fd32 1) (= fd32 2))
        (bsd-ok cpu (darwin-write-guest fd32 buf count))
        (bsd-err cpu +ebadf+))))

(defdarwin-bsd +sys-getpid+ "bsd::getpid" :ret :u32 :args ()
  (bsd-ok cpu *ios-pid*))

(defdarwin-bsd +sys-munmap+ "bsd::munmap" :ret :i32 :args ((va :addr) (len :usize))
  (ios-munmap va len)
  (bsd-ok cpu 0))

(defdarwin-bsd +sys-gettimeofday+ "bsd::gettimeofday" :ret :i32 :args ((tv :addr) (tz :addr))
  (let* ((us (ios-clock-usec))
         (sec (+ 1700000000 (floor us 1000000)))
         (usec (mod us 1000000)))
    (declare (type u64 us sec usec))
    (when (/= tv 0)
      (ios-w64 tv sec)
      (ios-w32 (wrap 64 (+ tv 8)) (logand usec #xFFFFFFFF))
      (ios-w32 (wrap 64 (+ tv 12)) 0))
    (when (/= tz 0)
      (ios-w64 tz 0))
    (bsd-ok cpu 0)))

(defdarwin-bsd +sys-mmap+ "bsd::mmap" :ret :addr
  :args ((hint :addr) (len :usize) (prot :u32) (flags :u32)) :outcomes (:error)
  (let ((va (ios-mmap-alloc hint len (logand flags #xFFFFFFFF))))
    (declare (type u64 va))
    (if (= va 0)
        (bsd-err cpu +enomem+)
        (bsd-ok cpu va))))

(defdarwin-bsd +sys-bsdthread-reg+ "bsd::bsdthread_register" :ret :i32
  :args ((start :addr) (wq :addr) (p-size :u32) (data :addr) (data-size :u32) (tsd-off :u64))
  (setq *bsdthread-start* start
        *bsdthread-wq* wq
        *bsdthread-tsd-off* tsd-off
        *bsdthread-registered* 1)
  (bsd-ok cpu 0))

(defdarwin-bsd +sys-thread-selfid+ "bsd::thread_selfid" :ret :u64 :args ()
  (bsd-ok cpu 1))

(define-swi-dispatch darwin-bsd-syscall
  :abi :aapcs64
  :at +darwin-bsd-entry+
  :mask nil
  :cpu-sym cpu
  :cpu-type a64
  :num-sym num
  :doc "Dispatch a Darwin/XNU BSD syscall NUM on CPU."
  :prologue ((setq *bsd-calls* (+ *bsd-calls* 1)))
  :otherwise ((setq *unhandled-syscalls* (+ *unhandled-syscalls* 1))
              (say 1 "ios: unhandled BSD syscall " (udec num))
              (bsd-err cpu +enosys+)))

(define-swi-hook-macro defdarwin-mach
  :abi :aapcs64
  :at +darwin-mach-entry+
  :selector "X16"
  :selector-mask nil
  :prefix "IOS/MACH-"
  :package :sys.ios
  :cpu-sym cpu
  :cpu-type a64
  :arg-type u64
  :reg-form (lambda (idx) `(aref (a64-x cpu) ,idx))
  :stack-form (lambda (off) `(ios-r64 (wrap 64 (+ (aref (a64-x cpu) 31) ,off))))
  :ret-form (lambda (place val) (declare (ignore place)) `(setf (aref (a64-x cpu) 0) (wrap 64 ,val))))

(defdarwin-mach (+trap-mach-abstime+ +trap-mach-conttime+) "mach::absolute_time" :ret :u64 :args ()
  *now*)

(defdarwin-mach +trap-mach-reply-port+ "mach::reply_port" :ret :u32 :args ()
  +mach-reply-port+)

(defdarwin-mach +trap-mach-thread-self+ "mach::thread_self_trap" :ret :u32 :args ()
  +mach-thread-self+)

(defdarwin-mach +trap-mach-task-self+ "mach::task_self_trap" :ret :u32 :args ()
  +mach-task-self+)

(defdarwin-mach +trap-mach-host-self+ "mach::host_self_trap" :ret :u32 :args ()
  +mach-host-self+)

(defdarwin-mach +trap-mach-timebase+ "mach::timebase_info_trap" :ret :u32 :args ((info :addr))
  ;; 24 MHz -> 125/3 ns per tick
  (when (/= info 0)
    (ios-w32 info 125)
    (ios-w32 (wrap 64 (+ info 4)) 3))
  0)

(define-swi-dispatch darwin-mach-trap
  :abi :aapcs64
  :at +darwin-mach-entry+
  :mask nil
  :cpu-sym cpu
  :cpu-type a64
  :num-sym trap
  :doc "Dispatch a Darwin/XNU Mach trap TRAP on CPU."
  :prologue ((setq *mach-calls* (+ *mach-calls* 1)))
  :otherwise ((setq *unhandled-syscalls* (+ *unhandled-syscalls* 1))
              (say 1 "ios: unhandled Mach trap -" (udec trap))
              (setf (aref (a64-x cpu) 0) #xFFFFFFFFFFFFFFFD))) ; KERN_FAILURE / -3

(defun darwin-syscall (cpu)
  "Dispatch Darwin/XNU ARM64 svc #0x80 via signed 32-bit X16 (positive: BSD, negative: Mach)."
  (declare (type a64 cpu))
  (let ((raw32 (logand (aref (a64-x cpu) 16) #xFFFFFFFF)))
    (declare (type u32 raw32))
    (if (/= (logand raw32 #x80000000) 0)
        (darwin-mach-trap cpu (wrap 32 (- 0 raw32)))
        (darwin-bsd-syscall cpu raw32)))
  nil)

;;; ---- Minimal libSystem HLE stub handlers ---------------------------------------------------

(define-swi-hook-macro deflibsystem
  :abi :aapcs64
  :at +stub-base+
  :selector :imm
  :selector-mask nil
  :prefix "IOS/LIBSYS-"
  :package :sys.ios
  :outcomes (:go :ended)
  :cpu-sym cpu
  :cpu-type a64
  :arg-type u64
  :reg-form (lambda (idx) `(aref (a64-x cpu) ,idx))
  :stack-form (lambda (off) `(ios-r64 (wrap 64 (+ (aref (a64-x cpu) 31) ,off))))
  :ret-form (lambda (place val) (declare (ignore place)) `(setf (aref (a64-x cpu) 0) (wrap 64 ,val))))

(deflibsystem +stub-puts+ "libSystem::puts" :ret :i32 :args ((s :addr))
  (let ((p s) (n 0))
    (declare (type u64 p) (type u32 n))
    (loop
      (let ((b (ios-r8 p)))
        (declare (type u8 b))
        (when (or (= b 0) (>= n 512)) (return))
        (console-push-byte b)
        (setq p (wrap 64 (+ p 1)) n (+ n 1))))
    (console-push-byte 10)
    (+ n 1)))

(deflibsystem +stub-write+ "libSystem::write" :ret :isize :args ((fd :u32) (buf :addr) (count :usize))
  (darwin-write-guest (logand fd #xFFFFFFFF) buf count))

(deflibsystem +stub-malloc+ "libSystem::malloc" :ret :addr :args ((sz :usize))
  (ios-heap-alloc sz 0))

(deflibsystem +stub-calloc+ "libSystem::calloc" :ret :addr :args ((nmemb :usize) (sz :usize))
  (ios-heap-alloc (wrap 64 (* nmemb sz)) 1))

(deflibsystem +stub-free+ "libSystem::free" :ret :void :args ((ptr :addr))
  (when (and (>= ptr +heap-base+) (< ptr +heap-limit+))
    (setq *free-count* (+ *free-count* 1))))

(deflibsystem +stub-memcpy+ "libSystem::memcpy" :ret :addr
  :args ((dst :addr) (src :addr) (n :usize))
  :effects ((:writes dst n) (:reads src n))
  (let ((i 0))
    (declare (type u64 i))
    (loop while (< i n) do
      (ios-w8 (wrap 64 (+ dst i)) (ios-r8 (wrap 64 (+ src i))))
      (setq i (+ i 1))))
  dst)

(deflibsystem +stub-memset+ "libSystem::memset" :ret :addr
  :args ((dst :addr) (ch :u32) (n :usize))
  :effects ((:writes dst n))
  (let ((b (logand ch #xFF))
        (i 0))
    (declare (type u8 b) (type u64 i))
    (loop while (< i n) do
      (ios-w8 (wrap 64 (+ dst i)) b)
      (setq i (+ i 1))))
  dst)

(deflibsystem +stub-exit+ "libSystem::exit" :ret :void :args ((code :u32)) :outcomes (:ended)
  (setq *exit-code* (logand code #xFF)
        *ios-stop* 2))

(deflibsystem +stub-mach-abstime+ "libSystem::mach_absolute_time" :ret :u64 :args ()
  *now*)

(deflibsystem +stub-getpid+ "libSystem::getpid" :ret :u32 :args ()
  *ios-pid*)

(deflibsystem +stub-pthread-self+ "libSystem::pthread_self" :ret :addr :args ()
  +tls-base+)

(define-swi-dispatch libsystem-call
  :abi :aapcs64
  :at +stub-base+
  :mask nil
  :cpu-sym cpu
  :cpu-type a64
  :num-sym id
  :doc "Handle a bound libSystem HLE stub call ID (from SVC #(#x1000 + ID)). Never clobbers x18."
  :prologue ((setq *libsys-calls* (+ *libsys-calls* 1)))
  :otherwise ((say 0 "ios: call to unresolved libSystem symbol (stub " (udec id) ")")
              (setq *ios-stop* 3)))

;;; ---- Symbol name lookup in 32-bit staging memory (for Mach-O bind / symtab) ----------------

(defmacro stage-streq (addr literal)
  "Compile-time-unrolled ASCII NUL-terminated string comparison at staging ADDR."
  (let ((a (gensym "A"))
        (n (length literal)))
    `(let ((,a ,addr))
       (declare (type u32 ,a))
       (and ,@(loop for idx from 0 below n
                    collect `(= (mem-read 8 (+ ,a ,idx)) ,(char-code (char literal idx))))
            (= (mem-read 8 (+ ,a ,n)) 0)))))

(defun lookup-libsystem-sym (stage-str-addr)
  "Match a Mach-O symbol name at staging STAGE-STR-ADDR to a libSystem HLE stub ID (0 = unknown)."
  (declare (type u32 stage-str-addr))
  (cond
    ((or (stage-streq stage-str-addr "_puts") (stage-streq stage-str-addr "puts")) +stub-puts+)
    ((or (stage-streq stage-str-addr "_write") (stage-streq stage-str-addr "write")) +stub-write+)
    ((or (stage-streq stage-str-addr "_malloc") (stage-streq stage-str-addr "malloc")) +stub-malloc+)
    ((or (stage-streq stage-str-addr "_calloc") (stage-streq stage-str-addr "calloc")) +stub-calloc+)
    ((or (stage-streq stage-str-addr "_free") (stage-streq stage-str-addr "free")) +stub-free+)
    ((or (stage-streq stage-str-addr "_memcpy") (stage-streq stage-str-addr "memcpy")) +stub-memcpy+)
    ((or (stage-streq stage-str-addr "_memset") (stage-streq stage-str-addr "memset")) +stub-memset+)
    ((or (stage-streq stage-str-addr "_exit") (stage-streq stage-str-addr "__exit")
         (stage-streq stage-str-addr "exit")) +stub-exit+)
    ((or (stage-streq stage-str-addr "_mach_absolute_time")
         (stage-streq stage-str-addr "mach_absolute_time")) +stub-mach-abstime+)
    ((or (stage-streq stage-str-addr "_getpid") (stage-streq stage-str-addr "getpid")) +stub-getpid+)
    ((or (stage-streq stage-str-addr "_pthread_self")
         (stage-streq stage-str-addr "pthread_self")) +stub-pthread-self+)
    (t +stub-unresolved+)))
