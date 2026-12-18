;;;; sysinfo.lisp - the system, process, thread and token information, the time, KUSER_SHARED_DATA.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The bodies of the system calls of this area sit in dll/ntdll.lisp (the marker section of
;;;; nt/sysinfo.lisp); they call the functions here. The facts are Wine's (LGPL-2.1-or-later,
;;;; [WINESRC]): dlls/ntdll/unix/system.c, process.c, thread.c, sync.c, virtual.c, env.c, and
;;;; include/winternl.h, include/ddk/wdm.h, include/winnt.h for the layouts. A value this kit does not
;;;; track is a fixed one and is named a gap where it is written.
;;;;
;;;; The time:
;;;;   interrupt time  (nt-interrupt-time)  = 100 ns since the run began = 10 * (w32-usec)
;;;;   system time     (nt-system-time)     = +si-epoch+ + the interrupt time, a FILETIME
;;;;   The epoch is a fixed boot time *(unverified: a value chosen here)*. The host has no wall clock in
;;;;   the kit yet (gap): w32-usec is the host monotonic clock (nt/thread.lisp).
;;;;
;;;; KUSER_SHARED_DATA at +kuser-base+ ([WINESRC] dlls/ntdll/unix/virtual.c, init_shared_data, and
;;;; system.c, init_shared_data_cpuinfo; offsets from include/ddk/wdm.h). The fields the time calls
;;;; update are InterruptTime (8), SystemTime (14h) and TickCount (320h, in milliseconds). SystemCall
;;;; (308h) and the thunk (1000h) are syscall.lisp's: KUSER-INIT never writes them.
;;;;
;;;; The processor count is 1 (the scheduler runs one thread). The memory size is the flat 4 GiB of
;;;; layout.lisp, which is a fixed value here (gap).

(in-package :os.win32)

;;; ---- the statuses this area returns (ntstatus.h, facts from [WINESRC] include/ntstatus.h) -------

(defconstant +status-not-all-assigned+ #x00000106)
(defconstant +status-timer-resolution-not-set+ #xC0000245)
(defconstant +status-variable-not-found+ #xC0000100)
(defconstant +status-port-not-set+ #xC0000353)

;;; ---- the time ------------------------------------------------------------------------------------

(defconstant +si-epoch+ #x01DB5A3C4E8F0000
  "the FILETIME at the start of the run *(unverified: a fixed boot time, not the host's clock)*")
(defconstant +si-uuid-epoch+ #x01B21DD213814000
  "the FILETIME of 15 October 1582, the UUID epoch's offset *(unverified: from RFC 4122's table)*")
(defconstant +si-cookie+ #x2A5F1C3D "KUSER_SHARED_DATA's Cookie, a fixed value *(gap: Windows chooses it at random)*")
(defconstant +si-phys-pages+ #x100000 "the pages of guest memory: 4 GiB of 4 KiB *(gap: a fixed size)*")
(defconstant +si-qpc-freq+ 10000000 "the performance counter's frequency: 10 MHz ([WINESRC] sync.c, NtQueryPerformanceCounter)")
(defconstant +si-tmp+ (+ +buf-base+ #x80000) "the scratch memory of this area (64 KiB)")

(defun nt-interrupt-time ()
  "100 ns since the run began"
  (wrap 64 (* 10 (w32-usec))))

(defun nt-system-time ()
  "the system time, a FILETIME: the boot epoch and the interrupt time"
  (wrap 64 (+ +si-epoch+ (nt-interrupt-time))))

(defun kuser-ksys (at v)
  "a KSYSTEM_TIME at AT (LowPart, High1Time, High2Time) set to the 64-bit value V"
  (declare (type u64 at v))
  (let ((hi (logand (ash v -32) #xFFFFFFFF)))
    (mem-write 32 at (logand v #xFFFFFFFF) :le)
    (mem-write 32 (+ at 4) hi :le)
    (mem-write 32 (+ at 8) hi :le))
  nil)

(defun kuser-time-update ()
  "KUSER_SHARED_DATA's InterruptTime, SystemTime and TickCount (ms) for now"
  (let ((it (nt-interrupt-time)) (k +kuser-base+))
    (kuser-ksys (+ k #x8) it)
    (kuser-ksys (+ k #x14) (nt-system-time))
    (kuser-ksys (+ k #x320) (floor it 10000)))
  nil)

;;; ---- KUSER_SHARED_DATA ---------------------------------------------------------------------------

(defmacro kuser-wide (at s)
  "the NUL-ended UTF-16 literal S (ASCII) at AT"
  (let ((a (gensym "A")))
    `(let ((,a ,at))
       ,@(loop for c across s for k from 0
               collect `(mem-write 16 (+ ,a ,(* 2 k)) ,(char-code c) :le))
       (mem-write 16 (+ ,a ,(* 2 (length s))) 0 :le))))

(defun si-cpuid (leaf sub reg bit)
  "bit BIT of register REG (0 EAX, 1 EBX, 2 ECX, 3 EDX) of CPUID leaf LEAF, subleaf SUB -> 1 or 0 (0 where the host has no CPUID)"
  (declare (type u32 leaf sub reg bit))
  (if (= 0 (logand (host-cpuid leaf sub reg) (ash 1 bit))) 0 1))

(defun si-pf (k v)
  "ProcessorFeatures[K] (BOOLEAN) at KUSER+274h set to V"
  (declare (type u32 k v))
  (mem-write 8 (+ +kuser-base+ #x274 k) v)
  nil)

;; [WINESRC] dlls/ntdll/unix/system.c, init_shared_data_cpuinfo: the PF_ indices of winnt.h, from CPUID
(defun si-features ()
  "ProcessorFeatures from the host's CPUID (leaf 1, leaf 7, leaf 80000001h); the constant x64 ones"
  (si-pf 2 1)
  (si-pf 3 (si-cpuid 1 0 3 23))
  (si-pf 4 0)
  (si-pf 6 (si-cpuid 1 0 3 25))
  (si-pf 8 (si-cpuid 1 0 3 4))
  (si-pf 9 1)
  (si-pf 10 (si-cpuid 1 0 3 26))
  (si-pf 12 (si-cpuid #x80000001 0 3 20))
  (si-pf 13 (si-cpuid 1 0 2 0))
  (si-pf 14 (si-cpuid 1 0 2 13))
  (si-pf 15 (si-cpuid 1 0 2 13))
  (si-pf 17 (si-cpuid 1 0 2 27))
  (si-pf 22 (si-cpuid 7 0 1 0))
  (si-pf 28 (si-cpuid 1 0 2 30))
  (si-pf 32 (si-cpuid #x80000001 0 3 27))
  (si-pf 33 (si-cpuid 7 0 2 22))
  (si-pf 36 (si-cpuid 1 0 2 9))
  (si-pf 37 (si-cpuid 1 0 2 19))
  (si-pf 38 (si-cpuid 1 0 2 20))
  (si-pf 39 (si-cpuid 1 0 2 28))
  (si-pf 40 (si-cpuid 7 0 1 5))
  (si-pf 41 (si-cpuid 7 0 1 16))
  (si-pf 42 (si-cpuid 7 0 1 9))
  nil)

;; [WINESRC] dlls/ntdll/unix/virtual.c, init_shared_data: the fields the host decides; the time and the
;; cookie are written at the start of the run
(defun kuser-init ()
  "KUSER_SHARED_DATA filled: the version, the processor, the features, the XState, the time (the system
   call fields are syscall.lisp's)"
  (let ((k +kuser-base+) (xcr0 0) (xsize 0))
    (declare (type u64 k xcr0 xsize))
    (mem-write 32 (+ k 4) (ash 1 24) :le)  ; TickCountMultiplier, 1 << 24 ([WINESRC] virtual.c, init_shared_data)
    (kuser-ksys (+ k #x20) 0)
    (kuser-wide (+ k #x30) "C:\\windows")
    (mem-write 32 (+ k #x244) #x200000 :le)
    (mem-write 32 (+ k #x260) 19045 :le)
    (mem-write 32 (+ k #x264) 1 :le)
    (mem-write 8 (+ k #x268) 1)
    (mem-write 16 (+ k #x26A) 9 :le)
    (mem-write 32 (+ k #x26C) 10 :le)
    (mem-write 32 (+ k #x270) 0 :le)
    (si-features)
    (mem-write 8 (+ k #x2D4) 0)
    (mem-write 8 (+ k #x2D5) 2)
    (mem-write 32 (+ k #x2E8) +si-phys-pages+ :le)
    (mem-write 32 (+ k #x3A8) 1 :le)
    (mem-write 32 (+ k #x3C0) 1 :le)
    (mem-write 8 (+ k #x3C4) 1)
    (mem-write 64 (+ k #x300) +si-qpc-freq+ :le)
    (mem-write 32 (+ k #x330) +si-cookie+ :le)
    ;; the XState: XCR0 and the save area's size, where the host's OS saves XSAVE state ([SDM] Vol. 1, 13)
    (when (= 1 (si-cpuid 1 0 2 27))
      (setq xcr0 (host-xgetbv0))
      (setq xsize (host-cpuid #xD 0 1)))
    (mem-write 64 (+ k #x3D8) xcr0 :le)
    (mem-write 64 (+ k #x3E0) 0 :le)
    (mem-write 32 (+ k #x3E8) xsize :le)
    (mem-write 32 (+ k #x3EC) 0 :le)
    (kuser-time-update))
  nil)

;;; ---- the time calls -----------------------------------------------------------------------------

;; [WINESRC] dlls/ntdll/unix/time.c, NtQuerySystemTime
(defun si-query-system-time (time)
  "NtQuerySystemTime: the system time at TIME; KUSER's time fields brought up to date"
  (declare (type u64 time))
  (if (= time 0)
      +status-access-violation+
      (progn (kuser-time-update)
             (mem-write 64 time (nt-system-time) :le)
             +status-success+)))

;; [WINESRC] dlls/ntdll/unix/sync.c, NtQueryPerformanceCounter
(defun si-perf-counter (counter frequency)
  "NtQueryPerformanceCounter: the count at 10 MHz (100 ns a count) and the frequency"
  (declare (type u64 counter frequency))
  (put-u64 counter (nt-interrupt-time))
  (put-u64 frequency +si-qpc-freq+)
  +status-success+)

;; [WINESRC] dlls/ntdll/unix/sync.c, NtQueryTimerResolution: min 15.625 ms, max and current 1 ms (100 ns units)
(defun si-timer-query (min-res max-res current-res)
  "NtQueryTimerResolution"
  (declare (type u64 min-res max-res current-res))
  (put-u32 min-res 156250)
  (put-u32 max-res 10000)
  (put-u32 current-res 10000)
  +status-success+)

(defparameter *si-timer-req* 0)
(declaim (type u32 *si-timer-req*))

;; [WINESRC] dlls/ntdll/unix/sync.c, NtSetTimerResolution: the process's own request is kept, the
;; resolution is always 1 ms (no real timer change)
(defun si-timer-set (res set current-res)
  "NtSetTimerResolution: a request (SET 1) or a release (SET 0) of the process's own resolution"
  (declare (type u64 res set current-res) (ignorable res))
  (put-u32 current-res 10000)
  (if (and (= *si-timer-req* 0) (= set 0))
      +status-timer-resolution-not-set+
      (progn (setq *si-timer-req* (if (= set 0) 0 1))
             +status-success+)))

;; [WINESRC] dlls/ntdll/unix/sync.c, NtGetTickCount: the TickCount's low word
(defun si-tick-count ()
  "NtGetTickCount: the milliseconds since the run began, low 32 bits"
  (kuser-time-update)
  (wrap 32 (floor (nt-interrupt-time) 10000)))

;;; ---- the image's facts (the process's image, for the information classes) ----------------------

(defun si-image-name-len ()
  "the length in bytes of the executable's file name (no directory)"
  (- *prog-len* *prog-dir-len* 1))

(defun si-image-name-utf16 (dst)
  "the executable's file name written at DST as UTF-16 (no NUL) -> its length in characters"
  (declare (type u64 dst))
  (let ((n (si-image-name-len)) (src (+ *prog-path* *prog-dir-len* 1)))
    (declare (type u32 n src))
    (dotimes (i n) (mem-write 16 (+ dst (* 2 i)) (mem-read 8 (+ src i)) :le))
    n))

(defun si-image-win32-utf16 (dst)
  "the image's Win32 path, C:\\ and the file name, written at DST as UTF-16 (no NUL) -> its length in characters"
  (declare (type u64 dst))
  (let ((n (w32-image-path +si-tmp+)))
    (declare (type u32 n))
    (dotimes (i n) (mem-write 16 (+ dst (* 2 i)) (mem-read 8 (+ +si-tmp+ i)) :le))
    n))

;;; ---- NtQuerySystemInformation ------------------------------------------------------------------

(defun put-u16 (at v) (declare (type u64 at v)) (when (/= at 0) (mem-write 16 at v :le)) nil)

(defun si-mismatch (retp n)
  "STATUS_INFO_LENGTH_MISMATCH, the length the class needs (N) written at RETP"
  (declare (type u64 retp) (type u32 n))
  (put-u32 retp n)
  +status-info-length-mismatch+)

(defmacro si-refuse (what)
  "the class or call WHAT (a literal) is not described: said, and STATUS_NOT_IMPLEMENTED"
  `(progn (say 0 "win32: " ,what ": not implemented") +status-not-implemented+))

;; [WINESRC] dlls/ntdll/unix/system.c, NtQuerySystemInformation, SystemBasicInformation (0) and
;; SystemEmulationBasicInformation (62): the SYSTEM_BASIC_INFORMATION of the unix side's layout
(defun si-basic (info size retp)
  "the SYSTEM_BASIC_INFORMATION (40h bytes) at INFO"
  (declare (type u64 info size retp))
  (cond ((/= size #x40) (si-mismatch retp #x40))
        ((= info 0) +status-access-violation+)
        (t (put-u32 (+ info 0) 0)
           (put-u32 (+ info 4) 0)
           (put-u32 (+ info 8) 4096)
           (put-u32 (+ info #xC) +si-phys-pages+)
           (put-u32 (+ info #x10) 1)
           (put-u32 (+ info #x14) (+ +si-phys-pages+ 1))
           (put-u64 (+ info #x18) #x10000)
           (put-u64 (+ info #x20) #x10000)
           (put-u64 (+ info #x28) #x7FFEFFFF)
           (put-u64 (+ info #x30) 1)
           (mem-write 8 (+ info #x38) 1)
           (put-u32 retp #x40)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/system.c, get_cpuinfo: architecture 9 (AMD64), level 6 *(unverified)*,
;; the feature bits are 0 (gap: the KF_ bits are not translated from CPUID yet)
(defun si-cpu-info (info size retp arch)
  "SYSTEM_CPU_INFORMATION (0Ch bytes) at INFO with ARCH (9 AMD64, 0 Intel)"
  (declare (type u64 info size retp) (type u32 arch))
  (cond ((< size 12) (si-mismatch retp 12))
        ((= info 0) +status-access-violation+)
        (t (mem-write 16 info arch :le)
           (mem-write 16 (+ info 2) 6 :le)
           (mem-write 16 (+ info 4) 0 :le)
           (mem-write 16 (+ info 6) 1 :le)
           (put-u32 (+ info 8) 0)
           (put-u32 retp 12)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/system.c, SystemTimeOfDayInformation (3): boot time, system time, bias 0
(defun si-time-of-day (info size retp)
  "SYSTEM_TIMEOFDAY_INFORMATION (30h bytes): BootTime, SystemTime, TimeZoneBias 0, TimeZoneId 0"
  (declare (type u64 info size retp))
  (kuser-time-update)
  (cond ((> size #x30) (si-mismatch retp #x30))
        ((= info 0) +status-access-violation+)
        (t (let ((tmp +si-tmp+))
             (declare (type u64 tmp))
             (guest-zero tmp #x30)
             (mem-write 64 tmp +si-epoch+ :le)
             (mem-write 64 (+ tmp 8) (nt-system-time) :le)
             (guest-move info tmp size))
           (put-u32 retp size)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/system.c, SystemProcessInformation (5): the one process, its one thread
(defun si-process-info (info size retp)
  "SYSTEM_PROCESS_INFORMATION with one thread (the process's record is 100h bytes, its thread 50h bytes),
   the image name's buffer after them"
  (declare (type u64 info size retp))
  (let* ((n (si-image-name-len)) (need (+ #x150 (* 2 (+ n 1)))))
    (declare (type u64 n need))
    (cond ((< size need) (si-mismatch retp need))
          ((= info 0) +status-access-violation+)
          (t (guest-zero info need)
             (put-u32 info 0)
             (put-u32 (+ info 4) 1)
             (ustr-set (+ info #x38) (+ info #x150) (* 2 n))
             (si-image-name-utf16 (+ info #x150))
             (mem-write 16 (+ info #x150 (* 2 n)) 0 :le)
             (put-u32 (+ info #x48) 8)
             (put-u64 (+ info #x50) +pid+)
             (put-u64 (+ info #x58) 0)
             (put-u32 (+ info #x60) (si-handle-count))
             (put-u32 (+ info #x64) 1)
             ;; the one thread (SYSTEM_THREAD_INFORMATION, 50h bytes, at 100h)
             (put-u64 (+ info #x100) 0)
             (put-u64 (+ info #x108) 0)
             (put-u64 (+ info #x110) +si-epoch+)
             (put-u32 (+ info #x118) (wrap 32 (floor (nt-interrupt-time) 10000)))
             (put-u64 (+ info #x120) 0)
             (put-u64 (+ info #x128) +pid+)
             (put-u64 (+ info #x130) (thread-current))
             (put-u32 (+ info #x138) 8)
             (put-u32 (+ info #x13C) 8)
             (put-u32 (+ info #x140) 0)
             (put-u32 (+ info #x144) 2)
             (put-u32 (+ info #x148) 0)
             (put-u32 retp need)
             +status-success+))))

;; the handles in use by this process (the object table's count, nt/object.lisp)
(defun si-handle-count ()
  "the number of handles the object table holds"
  (let ((n 0))
    (declare (type u32 n))
    (dotimes (s +obj-max+) (when (/= (aref *obj-kind* s) 0) (setq n (+ n 1))))
    n))

;; [WINESRC] dlls/ntdll/unix/system.c, SystemProcessorPerformanceInformation (8): one processor, zero times
(defun si-proc-perf (info size retp)
  "SYSTEM_PROCESSOR_PERFORMANCE_INFORMATION (30h bytes) of the one processor: zero times (gap: not counted)"
  (declare (type u64 info size retp))
  (cond ((< size #x30) (si-mismatch retp #x30))
        ((= info 0) +status-access-violation+)
        (t (guest-zero info #x30)
           (put-u32 retp #x30)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/system.c, SystemKernelDebuggerInformation (35): no debugger
(defun si-kdbg (info size retp)
  "SYSTEM_KERNEL_DEBUGGER_INFORMATION: DebuggerEnabled 0, DebuggerNotPresent 1"
  (declare (type u64 info size retp))
  (cond ((< size 2) (si-mismatch retp 2))
        ((= info 0) +status-access-violation+)
        (t (mem-write 8 info 0)
           (mem-write 8 (+ info 1) 1)
           (put-u32 retp 2)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/system.c, SystemRecommendedSharedDataAlignment (58): 64 on x86-64
(defun si-align (info size retp)
  "SystemRecommendedSharedDataAlignment: a ULONG, 64"
  (declare (type u64 info size retp))
  (cond ((< size 4) (si-mismatch retp 4))
        ((= info 0) +status-access-violation+)
        (t (put-u32 info 64) (put-u32 retp 4) +status-success+)))

;; [WINESRC] dlls/ntdll/unix/system.c, SystemLogicalProcessorInformation (73): the core and the NUMA node
(defun si-logical-info (info size retp)
  "two SYSTEM_LOGICAL_PROCESSOR_INFORMATION (20h bytes each): the core (mask 1) and node 0"
  (declare (type u64 info size retp))
  (cond ((< size #x40) (si-mismatch retp #x40))
        ((= info 0) +status-access-violation+)
        (t (put-u64 info 1)
           (put-u32 (+ info 8) 0)
           (mem-write 8 (+ info #x10) 0)
           (put-u64 (+ info #x20) 1)
           (put-u32 (+ info #x28) 1)
           (put-u32 (+ info #x30) 0)
           (put-u32 retp #x40)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/system.c, SystemCodeIntegrityInformation (103): code integrity off
(defun si-ci-info (info size retp)
  "SYSTEM_CODEINTEGRITY_INFORMATION: Length 8, CodeIntegrityOptions 0 (not enforced)"
  (declare (type u64 info size retp))
  (cond ((< size 8) (si-mismatch retp 8))
        ((= info 0) +status-access-violation+)
        (t (put-u32 info 8) (put-u32 (+ info 4) 0) (put-u32 retp 8) +status-success+)))

;; [WINESRC] dlls/ntdll/unix/system.c, SystemKernelDebuggerInformationEx (149): no debugger, none allowed
(defun si-kdbg-ex (info size retp)
  "SYSTEM_KERNEL_DEBUGGER_INFORMATION_EX: DebuggerAllowed, DebuggerEnabled, DebuggerPresent all 0"
  (declare (type u64 info size retp))
  (cond ((< size 3) (si-mismatch retp 3))
        ((= info 0) +status-access-violation+)
        (t (mem-write 8 info 0) (mem-write 8 (+ info 1) 0) (mem-write 8 (+ info 2) 0)
           (put-u32 retp 3)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/system.c, NtQuerySystemInformation: the classes the PE DLLs ask for at start
(defun si-query (class info size retp)
  "NtQuerySystemInformation (CLASS, the buffer INFO of SIZE bytes, the length RETP)"
  (declare (type u64 class info size retp))
  (cond ((= class 0) (si-basic info size retp))
        ((= class 1) (si-cpu-info info size retp 9))
        ((= class 2)
         (cond ((< size #x138) (si-mismatch retp #x138))
               ((= info 0) +status-access-violation+)
               (t (guest-zero info #x138)
                  (put-u32 retp #x138)
                  +status-success+)))
        ((= class 3) (si-time-of-day info size retp))
        ((= class 5) (si-process-info info size retp))
        ((= class 8) (si-proc-perf info size retp))
        ((= class 35) (si-kdbg info size retp))
        ((= class 58) (si-align info size retp))
        ((= class 62) (si-basic info size retp))
        ((= class 63) (si-cpu-info info size retp 0))
        ((= class 73) (si-logical-info info size retp))
        ((= class 103) (si-ci-info info size retp))
        ((= class 149) (si-kdbg-ex info size retp))
        (t (si-refuse "NtQuerySystemInformation class"))))

;;; ---- NtQuerySystemInformationEx -----------------------------------------------------------------

;; [WINESRC] dlls/ntdll/unix/system.c, NtQuerySystemInformationEx, SystemLogicalProcessorInformationEx
;; (107): the core (relationship 0) and the NUMA node (1), 30h bytes each; 0FFFFh is both
(defun si-logical-ex-write (info rel)
  "the core (REL 0 or 0FFFFh) and the NUMA node (REL 1 or 0FFFFh) entries at INFO, 30h bytes each"
  (declare (type u64 info) (type u32 rel))
  (let ((at info))
    (declare (type u64 at))
    (when (or (= rel 0) (= rel #xFFFF))
      (put-u32 at 0) (put-u32 (+ at 4) 48)
      (guest-zero (+ at 8) 40)
      (mem-write 16 (+ at 30) 1 :le)
      (put-u64 (+ at 32) 1)
      (setq at (+ at 48)))
    (when (or (= rel 1) (= rel #xFFFF))
      (put-u32 at 1) (put-u32 (+ at 4) 48)
      (guest-zero (+ at 8) 40)
      (put-u64 (+ at 32) 1))
    nil))

;; [WINESRC] dlls/ntdll/unix/system.c, NtQuerySystemInformationEx, SystemLogicalProcessorInformationEx:
;; the query's relationship (0 core, 1 NUMA node, 0FFFFh both); the cache and group ones are refused
(defun si-logical-ex (query qlen info size retp)
  "SYSTEM_LOGICAL_PROCESSOR_INFORMATION_EX for the relationship at QUERY"
  (declare (type u64 query qlen info size retp))
  (if (< qlen 4)
      +status-invalid-parameter+
      (let* ((rel (mem-read 32 query :le))
             (want (if (or (= rel 0) (= rel 1) (= rel #xFFFF)) 1 0))
             (need (* 48 (+ (if (or (= rel 0) (= rel #xFFFF)) 1 0) (if (or (= rel 1) (= rel #xFFFF)) 1 0)))))
        (declare (type u32 rel want) (type u64 need))
        (cond ((= want 0) (si-refuse "NtQuerySystemInformationEx: a cache or group relationship"))
              ((< size need) (si-mismatch retp need))
              ((= info 0) +status-access-violation+)
              (t (si-logical-ex-write info rel)
                 (put-u32 retp need)
                 +status-success+)))))

;; [WINESRC] dlls/ntdll/unix/system.c, NtQuerySystemInformationEx, SystemCpuSetInformation (175): one CPU set
(defun si-cpuset (info size retp)
  "SYSTEM_CPU_SET_INFORMATION (20h bytes): Id 256 (*unverified*), group 0, logical processor 0, efficiency 0"
  (declare (type u64 info size retp))
  (cond ((< size #x20) (si-mismatch retp #x20))
        ((= info 0) +status-access-violation+)
        (t (put-u32 info #x20)
           (put-u32 (+ info 4) 0)
           (put-u32 (+ info 8) 256)
           (mem-write 16 (+ info #xC) 0 :le)
           (guest-zero (+ info #xE) 18)
           (put-u32 retp #x20)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/system.c, NtQuerySystemInformationEx (the classes the PE DLLs ask for)
(defun si-query-ex (class query qlen info size retp)
  "NtQuerySystemInformationEx (CLASS, the query QUERY of QLEN bytes, the buffer INFO of SIZE bytes)"
  (declare (type u64 class query qlen info size retp))
  (cond ((= class 107) (si-logical-ex query qlen info size retp))
        ((= class 175) (si-cpuset info size retp))
        (t (si-refuse "NtQuerySystemInformationEx class"))))

;;; ---- NtQueryInformationProcess and NtSetInformationProcess --------------------------------------

(defparameter *si-proc-class* 2)                  ; PROCESS_PRIORITY_CLASS_NORMAL (*unverified*: Windows' default)
(defparameter *si-proc-exec* 2)                   ; ProcessExecuteFlags: MEM_EXECUTE_OPTION_ENABLE (*unverified*)
(defparameter *si-proc-hard* 0)                   ; ProcessDefaultHardErrorMode
(defparameter *si-proc-aff* 1)                    ; ProcessAffinityMask: the one CPU
(declaim (type u32 *si-proc-class* *si-proc-exec* *si-proc-hard*) (type u64 *si-proc-aff*))

(defun si-self-process-p (h) (declare (type u64 h)) (= h +h-process+))

;; [WINESRC] dlls/ntdll/unix/process.c, NtQueryInformationProcess, ProcessBasicInformation (0): the PEB at
;; +peb-base+, the process 10h, no parent (gap), priority 8
(defun si-proc-basic (info size retp)
  "PROCESS_BASIC_INFORMATION (30h bytes)"
  (declare (type u64 info size retp))
  (cond ((/= size #x30) (si-mismatch retp #x30))
        ((= info 0) +status-access-violation+)
        (t (guest-zero info #x30)
           (put-u32 info +status-pending+)
           (put-u64 (+ info 8) +peb-base+)
           (put-u64 (+ info #x10) 1)
           (put-u32 (+ info #x18) 8)
           (put-u64 (+ info #x20) +pid+)
           (put-u64 (+ info #x28) 0)
           (put-u32 retp #x30)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/process.c, ProcessImageInformation (37): the SECTION_IMAGE_INFORMATION of the
;; executable, from its PE optional header ([PECOFF] offsets: 28h, 30h, 38h, 40h, 44h, 46h, 48h, 50h)
(defun si-image-info (info size retp)
  "SECTION_IMAGE_INFORMATION (40h bytes) of module 0"
  (declare (type u64 info size retp))
  (cond ((/= size #x40) (si-mismatch retp #x40))
        ((= info 0) +status-access-violation+)
        ((= *mod-count* 0) +status-invalid-image-format+)
        (t (let* ((opt (aref *mod-opt* 0)) (coff (- opt (guest-sizeof coff-header))))
             (declare (type u64 opt coff))
             (guest-zero info #x40)
             (put-u64 info (aref *mod-entry* 0))
             (put-u64 (+ info #x10) (mem-read 64 (+ opt #x48) :le))
             (put-u64 (+ info #x18) (mem-read 64 (+ opt #x50) :le))
             (put-u32 (+ info #x20) (mem-read 16 (+ opt #x44) :le))
             (put-u16 (+ info #x24) (mem-read 16 (+ opt #x32) :le))
             (put-u16 (+ info #x26) (mem-read 16 (+ opt #x30) :le))
             (put-u16 (+ info #x28) (mem-read 16 (+ opt #x28) :le))
             (put-u16 (+ info #x2A) (mem-read 16 (+ opt #x2A) :le))
             (put-u16 (+ info #x2C) (mem-read 16 (+ coff 18) :le))
             (put-u16 (+ info #x2E) (mem-read 16 (+ opt #x46) :le))
             (put-u16 (+ info #x30) (mem-read 16 coff :le))
             (mem-write 8 (+ info #x32) 1)
             (put-u32 (+ info #x3C) (mem-read 32 (+ opt #x40) :le))
             (put-u32 retp #x40)
             +status-success+))))

;; [WINESRC] dlls/ntdll/unix/process.c, ProcessImageFileNameWin32 (43): the Win32 path, a UNICODE_STRING
;; and its characters after it
(defun si-image-win32 (info size retp)
  "UNICODE_STRING (C:\\ and the file name) with its characters after it"
  (declare (type u64 info size retp))
  (let* ((n (+ (si-image-name-len) 3)) (need (+ 16 (* 2 (+ n 1)))))
    (declare (type u64 n need))
    (cond ((< size need) (si-mismatch retp need))
          ((= info 0) +status-access-violation+)
          (t (let ((len (w32-image-path +si-tmp+)))
               (declare (type u64 len))
               (ustr-set info (+ info 16) (* 2 len))
               (dotimes (i len) (mem-write 16 (+ info 16 (* 2 i)) (mem-read 8 (+ +si-tmp+ i)) :le))
               (mem-write 16 (+ info 16 (* 2 len)) 0 :le))
             (put-u32 retp need)
             +status-success+))))

;; [WINESRC] dlls/ntdll/unix/process.c, ProcessQuotaLimits (1): the defaults Wine reports
(defun si-quota (info size retp)
  "QUOTA_LIMITS (30h bytes): pool limits -1, working set 204800 / 1413120, pagefile -1, time -1"
  (declare (type u64 info size retp))
  (cond ((/= size #x30) (si-mismatch retp #x30))
        ((= info 0) +status-access-violation+)
        (t (put-u64 info #xFFFFFFFFFFFFFFFF)
           (put-u64 (+ info 8) #xFFFFFFFFFFFFFFFF)
           (put-u64 (+ info #x10) 204800)
           (put-u64 (+ info #x18) 1413120)
           (put-u64 (+ info #x20) #xFFFFFFFFFFFFFFFF)
           (put-u64 (+ info #x28) #xFFFFFFFFFFFFFFFF)
           (put-u32 retp #x30)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/process.c, ProcessVmCounters (3): zero counts (gap: no memory accounting)
(defun si-vm-counters (info size retp)
  "VM_COUNTERS (58h) or VM_COUNTERS_EX (60h): zero counts"
  (declare (type u64 info size retp))
  (cond ((and (/= size #x58) (/= size #x60)) (si-mismatch retp #x58))
        ((= info 0) +status-access-violation+)
        (t (guest-zero info size) (put-u32 retp size) +status-success+)))

;; [WINESRC] dlls/ntdll/unix/process.c, ProcessTimes (4): the creation time, zero run times (gap)
(defun si-proc-times (info size retp)
  "KERNEL_USER_TIMES (20h bytes): CreateTime the boot epoch, the others zero (gap: no CPU time counted)"
  (declare (type u64 info size retp))
  (cond ((/= size #x20) (si-mismatch retp #x20))
        ((= info 0) +status-access-violation+)
        (t (guest-zero info #x20)
           (put-u64 info +si-epoch+)
           (put-u32 retp #x20)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/process.c, NtQueryInformationProcess: the classes the PE DLLs ask for
(defun si-proc-query (handle class info size retp)
  "NtQueryInformationProcess for the current process (other processes do not exist in this kit)"
  (declare (type u64 handle class info size retp))
  (cond ((not (si-self-process-p handle)) +status-invalid-handle+)
        ((= class 0) (si-proc-basic info size retp))
        ((= class 1) (si-quota info size retp))
        ((= class 2)
         (cond ((/= size #x30) (si-mismatch retp #x30))
               ((= info 0) +status-access-violation+)
               (t (guest-zero info #x30) (put-u32 retp #x30) +status-success+)))
        ((= class 3) (si-vm-counters info size retp))
        ((= class 4) (si-proc-times info size retp))
        ((= class 7)
         (cond ((/= size 8) (si-mismatch retp 8))
               ((= info 0) +status-access-violation+)
               (t (put-u64 info 0) (put-u32 retp 8) +status-success+)))
        ((= class 12)
         (cond ((/= size 4) (si-mismatch retp 4))
               ((= info 0) +status-access-violation+)
               (t (put-u32 info *si-proc-hard*) (put-u32 retp 4) +status-success+)))
        ((= class 18)
         (cond ((/= size 2) (si-mismatch retp 2))
               ((= info 0) +status-access-violation+)
               (t (mem-write 8 info 0) (mem-write 8 (+ info 1) *si-proc-class*)
                  (put-u32 retp 2) +status-success+)))
        ((= class 20)
         (cond ((/= size 4) (si-mismatch retp 4))
               ((= info 0) +status-access-violation+)
               (t (put-u32 info (si-handle-count)) (put-u32 retp 4) +status-success+)))
        ((= class 21)
         (cond ((/= size 8) (si-mismatch retp 8))
               ((= info 0) +status-access-violation+)
               (t (put-u64 info *si-proc-aff*) (put-u32 retp 8) +status-success+)))
        ((= class 24)
         (cond ((/= size 4) (si-mismatch retp 4))
               ((= info 0) +status-access-violation+)
               (t (put-u32 info 1) (put-u32 retp 4) +status-success+)))
        ((= class 26)
         (cond ((/= size 8) (si-mismatch retp 8))
               ((= info 0) +status-access-violation+)
               (t (put-u64 info 0) (put-u32 retp 8) +status-success+)))
        ((= class 30)
         (cond ((/= size 8) (si-mismatch retp 8))
               (t (put-u32 retp 8) +status-port-not-set+)))
        ((= class 31)
         (cond ((/= size 4) (si-mismatch retp 4))
               ((= info 0) +status-access-violation+)
               (t (put-u32 info 1) (put-u32 retp 4) +status-success+)))
        ((= class 34)
         (cond ((/= size 4) (si-mismatch retp 4))
               ((= info 0) +status-access-violation+)
               (t (put-u32 info *si-proc-exec*) (put-u32 retp 4) +status-success+)))
        ((= class 36)
         (cond ((/= size 4) (si-mismatch retp 4))
               ((= info 0) +status-access-violation+)
               (t (put-u32 info +si-cookie+) (put-u32 retp 4) +status-success+)))
        ((= class 37) (si-image-info info size retp))
        ((= class 43) (si-image-win32 info size retp))
        (t (si-refuse "NtQueryInformationProcess class"))))

;; [WINESRC] dlls/ntdll/unix/process.c, NtSetInformationProcess: the settings the kit keeps
(defun si-proc-set (handle class info size)
  "NtSetInformationProcess for the current process"
  (declare (type u64 handle class info size))
  (cond ((not (si-self-process-p handle)) +status-invalid-handle+)
        ((= class 12)
         (if (or (/= size 4) (= info 0)) +status-info-length-mismatch+
             (progn (setq *si-proc-hard* (mem-read 32 info :le)) +status-success+)))
        ((= class 18)
         (if (or (/= size 2) (= info 0)) +status-info-length-mismatch+
             (progn (setq *si-proc-class* (mem-read 8 (+ info 1))) +status-success+)))
        ((= class 21)
         (cond ((or (/= size 8) (= info 0)) +status-info-length-mismatch+)
               ((= (logand (mem-read 64 info :le) 1) 0) +status-invalid-parameter+)
               (t (setq *si-proc-aff* 1) +status-success+)))
        ((= class 34)
         (if (or (/= size 4) (= info 0)) +status-info-length-mismatch+
             (progn (setq *si-proc-exec* (mem-read 32 info :le)) +status-success+)))
        ((= class 40) (si-refuse "NtSetInformationProcess ProcessInstrumentationCallback"))
        ((= class 52) (si-refuse "NtSetInformationProcess ProcessMitigationPolicy"))
        (t (si-refuse "NtSetInformationProcess class"))))

;;; ---- NtQueryInformationThread and NtSetInformationThread ------------------------------------

(defparameter *si-thr-prio* 0)
(defparameter *si-thr-base* 8)
(defparameter *si-thr-aff* 1)
(defparameter *si-thr-start* 0)
(defparameter *si-thr-ideal* 0)
(defparameter *si-thr-hide* 0)
(defparameter *si-thr-power* 0)
(defparameter *si-thr-name-len* 0)
(declaim (type u32 *si-thr-prio* *si-thr-base* *si-thr-ideal* *si-thr-hide* *si-thr-power* *si-thr-name-len*)
         (type u64 *si-thr-aff* *si-thr-start*)
         (type (simple-array u8 (256)) *si-thr-name*))
(defparameter *si-thr-name* (make-array 256 :element-type 'u8 :initial-element 0))

(defun si-self-thread-p (h)
  "the handle names the current thread"
  (declare (type u64 h))
  (or (= h +h-thread+)
      (and (= (obj-kind h) +obj-thread+) (= (obj-payload h) (thread-current)))))

(defun si-data-len (retp info size need)
  "the data of NEED bytes at INFO: SIZE must be NEED, the length at RETP -> 0 when it is, else
   STATUS_INFO_LENGTH_MISMATCH or STATUS_ACCESS_VIOLATION"
  (declare (type u64 retp info size need))
  (cond ((/= size need) (si-mismatch retp need))
        ((= info 0) +status-access-violation+)
        (t 0)))

;; [WINESRC] dlls/ntdll/unix/thread.c, NtQueryInformationThread, ThreadBasicInformation (0): the TEB from
;; the CPU's GS base, the client id, the affinity mask 1
(defun si-thr-basic (info size retp)
  "THREAD_BASIC_INFORMATION (30h bytes)"
  (declare (type u64 info size retp))
  (let ((bad (si-data-len retp info size #x30)))
    (cond ((/= bad 0) bad)
          (t (guest-zero info #x30)
             (put-u32 info +status-pending+)
             (put-u64 (+ info 8) (isa.x86:x86-gsbase *cpu*))
             (put-u64 (+ info #x10) +pid+)
             (put-u64 (+ info #x18) (thread-current))
             (put-u64 (+ info #x20) *si-thr-aff*)
             (put-u32 (+ info #x28) *si-thr-prio*)
             (put-u32 (+ info #x2C) *si-thr-base*)
             (put-u32 retp #x30)
             +status-success+))))

;; [WINESRC] dlls/ntdll/unix/thread.c, NtQueryInformationThread, ThreadTimes (1): the creation time
(defun si-thr-times (info size retp)
  "KERNEL_USER_TIMES (20h bytes) of the thread: CreateTime the boot epoch, the others zero (gap)"
  (declare (type u64 info size retp))
  (let ((bad (si-data-len retp info size #x20)))
    (cond ((/= bad 0) bad)
          (t (guest-zero info #x20)
             (put-u64 info +si-epoch+)
             (put-u32 retp #x20)
             +status-success+))))

;; [WINESRC] dlls/ntdll/unix/thread.c, ThreadNameInformation (38): a UNICODE_STRING and its characters
(defun si-thr-name (info size retp)
  "THREAD_NAME_INFORMATION: the UNICODE_STRING of the name kept, its characters after it"
  (declare (type u64 info size retp))
  (let ((need (+ 16 *si-thr-name-len*)))
    (declare (type u64 need))
    (cond ((< size need) (si-mismatch retp need))
          ((= info 0) +status-access-violation+)
          (t (ustr-set info (+ info 16) *si-thr-name-len*)
             (dotimes (i *si-thr-name-len*) (mem-write 8 (+ info 16 i) (aref *si-thr-name* i)))
             (put-u32 retp need)
             +status-success+))))

;; [WINESRC] dlls/ntdll/unix/thread.c, NtQueryInformationThread: the classes the PE DLLs ask for
(defun si-thr-query (handle class info size retp)
  "NtQueryInformationThread for the current thread (one thread in this kit)"
  (declare (type u64 handle class info size retp))
  (cond ((not (si-self-thread-p handle)) (si-refuse "NtQueryInformationThread of another thread"))
        ((= class 0) (si-thr-basic info size retp))
        ((= class 1) (si-thr-times info size retp))
        ((= class 2)
         (let ((bad (si-data-len retp info size 4)))
           (cond ((/= bad 0) bad) (t (put-u32 info *si-thr-prio*) (put-u32 retp 4) +status-success+))))
        ((= class 3)
         (let ((bad (si-data-len retp info size 4)))
           (cond ((/= bad 0) bad) (t (put-u32 info *si-thr-base*) (put-u32 retp 4) +status-success+))))
        ((= class 4)
         (let ((bad (si-data-len retp info size 8)))
           (cond ((/= bad 0) bad) (t (put-u64 info *si-thr-aff*) (put-u32 retp 8) +status-success+))))
        ((= class 9)
         (let ((bad (si-data-len retp info size 8)))
           (cond ((/= bad 0) bad) (t (put-u64 info *si-thr-start*) (put-u32 retp 8) +status-success+))))
        ((= class 12)
         (let ((bad (si-data-len retp info size 4)))
           (cond ((/= bad 0) bad) (t (put-u32 info 1) (put-u32 retp 4) +status-success+))))
        ((= class 20)
         (let ((bad (si-data-len retp info size 4)))
           (cond ((/= bad 0) bad) (t (put-u32 info 0) (put-u32 retp 4) +status-success+))))
        ((= class 30)
         (let ((bad (si-data-len retp info size 16)))
           (cond ((/= bad 0) bad)
                 (t (guest-zero info 16) (put-u64 info 1) (put-u32 retp 16) +status-success+))))
        ((= class 33)
         (let ((bad (si-data-len retp info size 4)))
           (cond ((/= bad 0) bad) (t (put-u32 info *si-thr-ideal*) (put-u32 retp 4) +status-success+))))
        ((= class 38) (si-thr-name info size retp))
        (t (si-refuse "NtQueryInformationThread class"))))

;; [WINESRC] dlls/ntdll/unix/thread.c, NtSetInformationThread: the settings the kit keeps
(defun si-thr-set (handle class info size)
  "NtSetInformationThread for the current thread"
  (declare (type u64 handle class info size))
  (cond ((not (si-self-thread-p handle)) (si-refuse "NtSetInformationThread of another thread"))
        ((= class 2)
         (if (or (/= size 4) (= info 0)) +status-info-length-mismatch+
             (progn (setq *si-thr-prio* (mem-read 32 info :le)) +status-success+)))
        ((= class 3)
         (if (or (/= size 4) (= info 0)) +status-info-length-mismatch+
             (progn (setq *si-thr-base* (mem-read 32 info :le)) +status-success+)))
        ((= class 4)
         (cond ((or (/= size 8) (= info 0)) +status-info-length-mismatch+)
               ((= (logand (mem-read 64 info :le) 1) 0) +status-invalid-parameter+)
               (t (setq *si-thr-aff* 1) +status-success+)))
        ((= class 9)
         (if (or (/= size 8) (= info 0)) +status-info-length-mismatch+
             (progn (setq *si-thr-start* (mem-read 64 info :le)) +status-success+)))
        ((= class 10)
         (let ((idx (if (or (/= size 4) (= info 0)) #xFFFFFFFF (mem-read 32 info :le))))
           (declare (type u64 idx))
           (cond ((>= idx 64) +status-invalid-parameter+)
                 (t (mem-write 64 (+ (isa.x86:x86-gsbase *cpu*) +tls-slots+ (* 8 idx)) 0 :le)
                    +status-success+))))
        ((= class 17)
         (if (/= size 0) +status-info-length-mismatch+
             (progn (setq *si-thr-hide* 1) +status-success+)))
        ((= class 30)
         (cond ((or (/= size 16) (= info 0)) +status-info-length-mismatch+)
               ((= (logand (mem-read 64 info :le) 1) 0) +status-invalid-parameter+)
               (t +status-success+)))
        ((= class 33)
         (if (or (/= size 4) (= info 0)) +status-info-length-mismatch+
             (progn (setq *si-thr-ideal* (mem-read 32 info :le)) +status-success+)))
        ((= class 38)
         (cond ((= info 0) (progn (setq *si-thr-name-len* 0) +status-success+))
               ((< size 16) +status-info-length-mismatch+)
               (t (let ((n (ustr-len info)) (buf (ustr-buf info)))
                    (declare (type u64 n buf))
                    (setq *si-thr-name-len* (if (> n 256) 256 n))
                    (dotimes (i *si-thr-name-len*)
                      (setf (aref *si-thr-name* i) (mem-read 8 (+ buf i))))
                    +status-success+))))
        ((= class 49)
         (if (or (/= size 4) (= info 0)) +status-info-length-mismatch+
             (progn (setq *si-thr-power* (mem-read 32 info :le)) +status-success+)))
        ((= class 1000) +status-success+)
        (t (si-refuse "NtSetInformationThread class"))))

;;; ---- tokens -----------------------------------------------------------------------------------------

;; the token slots: slot 0 is the process's primary token; a duplicate takes a free slot. The token
;; handle's payload is the slot (nt/object.lisp, OBJ-NEW with +obj-token+).
(defconstant +si-tok-max+ 64)
(declaim (type (simple-array u8 (64)) *si-tok-type* *si-tok-level* *si-tok-used*)
         (type u32 *si-luid*) (type (simple-array u8 (4096)) *si-dbg*))
;; slot 0: the process's primary token (type 1), in use from the start
(defparameter *si-tok-type* (let ((a (make-array 64 :element-type 'u8 :initial-element 0))) (setf (aref a 0) 1) a))
(defparameter *si-tok-level* (make-array 64 :element-type 'u8 :initial-element 0))  ; the impersonation level
(defparameter *si-tok-used* (let ((a (make-array 64 :element-type 'u8 :initial-element 0))) (setf (aref a 0) 1) a))
(defparameter *si-luid* 1000)
(defparameter *si-dbg* (make-array 4096 :element-type 'u8 :initial-element 0))

(defun si-tok-slot (token)
  "the slot of the token handle TOKEN (+si-tok-max+ when it names none); the process token's pseudo handles name slot 0"
  (declare (type u64 token))
  (cond ((or (= token +h-process-token+) (= token +h-effective-token+)) 0)
        ((= token +h-thread-token+) +si-tok-max+)
        ((= (obj-kind token) +obj-token+) (obj-payload token))
        (t +si-tok-max+)))

(defun si-sid-user (at)
  "S-1-5-21-0-0-0-1000 (the user) written at AT: 28 bytes"
  (declare (type u64 at))
  (mem-write 8 at 1) (mem-write 8 (+ at 1) 5)
  (guest-zero (+ at 2) 6) (mem-write 8 (+ at 7) 5)
  (put-u32 (+ at 8) 21) (put-u32 (+ at 12) 0) (put-u32 (+ at 16) 0)
  (put-u32 (+ at 20) 0) (put-u32 (+ at 24) 1000)
  nil)

(defun si-sid-one (at auth sub)
  "a one-subauthority SID (revision 1, identifier authority AUTH, subauthority SUB) written at AT: 12 bytes"
  (declare (type u64 at auth sub))
  (mem-write 8 at 1) (mem-write 8 (+ at 1) 1)
  (guest-zero (+ at 2) 6) (mem-write 8 (+ at 7) auth)
  (put-u32 (+ at 8) sub)
  nil)

;; [WINESRC] dlls/ntdll/unix/security.c: the token's information (TokenUser, TokenGroups, ...) written at
;; INFO; the pointers in it are INFO's own addresses, so the data is written where it is returned
(defun si-tok-query (token class info length retp)
  "NtQueryInformationToken for the token handle TOKEN"
  (declare (type u64 token class info length retp))
  (cond ((= token +h-thread-token+) +status-no-token+)
        ((= (si-tok-slot token) +si-tok-max+) +status-invalid-handle+)
        (t (si-tok-info (si-tok-slot token) class info length retp))))

(defun si-tok-info (slot class info length retp)
  "the token in SLOT's information of CLASS"
  (declare (type u64 slot class info length retp))
  (let ((need 0) (ok 1))
    (declare (type u64 need) (type u32 ok))
    (cond ((= class 1) (setq need #x2C))
          ((= class 2) (setq need #x24))
          ((= class 3) (setq need 4))
          ((or (= class 4) (= class 5)) (setq need #x24))
          ((= class 6) (setq need 8))
          ((or (= class 8) (= class 9) (= class 12) (= class 18) (= class 20) (= class 29)) (setq need 4))
          ((= class 10) (setq need #x38))
          ((= class 25) (setq need #x1C))
          (t (setq ok 0)))
    (cond ((= ok 0) (si-refuse "NtQueryInformationToken class"))
          ((< length need) (put-u32 retp need) +status-buffer-too-small+)
          ((= info 0) +status-access-violation+)
          ((and (= class 9) (= (aref *si-tok-type* slot) 1))
           (put-u32 retp need) +status-invalid-parameter+)
          (t (si-tok-write slot class info)
             (put-u32 retp need)
             +status-success+))))

(defun si-tok-write (slot class info)
  "the bytes of the class CLASS of the token SLOT at INFO (its length checked by the caller)"
  (declare (type u64 slot class info))
  (cond ((= class 1)
         (mem-write 64 info (+ info #x10) :le) (put-u32 (+ info 8) 0) (si-sid-user (+ info #x10)))
        ((= class 2)
         (put-u32 info 1) (put-u32 (+ info 4) 0)
         (mem-write 64 (+ info 8) (+ info #x18) :le) (put-u32 (+ info #x10) 7)
         (si-sid-one (+ info #x18) 1 0))
        ((= class 3) (put-u32 info 0))
        ((= class 4) (mem-write 64 info (+ info 8) :le) (si-sid-user (+ info 8)))
        ((= class 5) (mem-write 64 info (+ info 8) :le) (si-sid-user (+ info 8)))
        ((= class 6) (mem-write 64 info 0 :le))
        ((= class 8) (put-u32 info (wrap 32 (aref *si-tok-type* slot))))
        ((= class 9) (put-u32 info (wrap 32 (aref *si-tok-level* slot))))
        ((= class 10)
         (put-u64 info #x1000) (put-u64 (+ info 8) #x3E7) (put-u64 (+ info 16) #x7FFFFFFFFFFFFFFF)
         (put-u32 (+ info 24) (wrap 32 (aref *si-tok-type* slot)))
         (put-u32 (+ info 28) (wrap 32 (aref *si-tok-level* slot)))
         (put-u32 (+ info 32) 0) (put-u32 (+ info 36) 0) (put-u32 (+ info 40) 1)
         (put-u32 (+ info 44) 0) (put-u64 (+ info 48) #x1001))
        ((= class 12) (put-u32 info 1))
        ((= class 18) (put-u32 info 1))
        ((= class 20) (put-u32 info 0))
        ((= class 25)
         (mem-write 64 info (+ info #x10) :le) (put-u32 (+ info 8) #x60) (si-sid-one (+ info #x10) 16 #x2000))
        ((= class 29) (put-u32 info 0))
        (t nil)))

;; [WINESRC] dlls/ntdll/unix/security.c, NtOpenProcessToken: the process's own token, a new handle
(defun si-tok-open-process (process access handle)
  "NtOpenProcessToken (and the Ex form): a token handle to the process's primary token"
  (declare (type u64 process access handle))
  (cond ((not (si-self-process-p process)) +status-invalid-handle+)
        (t (let ((h (obj-new +obj-token+ 0 (wrap 32 access))))
             (declare (type u64 h))
             (if (= h 0)
                 +status-insufficient-resources+
                 (progn (put-u64 handle h) +status-success+))))))

;; [WINESRC] dlls/ntdll/unix/security.c, NtOpenThreadToken: the kit's threads never impersonate
(defun si-tok-open-thread (thread handle)
  "NtOpenThreadToken (and the Ex form): no thread impersonates, so STATUS_NO_TOKEN"
  (declare (type u64 thread handle))
  (cond ((si-self-thread-p thread) (put-u64 handle 0) +status-no-token+)
        (t +status-invalid-handle+)))

;; [WINESRC] dlls/ntdll/unix/security.c, NtDuplicateToken: a primary (1) or impersonation (2) token
(defun si-tok-dup (token access ty handle)
  "NtDuplicateToken: a new token slot with TYPE (the impersonation level 2 for an impersonation token)"
  (declare (type u64 token access ty handle))
  (let ((src (si-tok-slot token)) (dst +si-tok-max+))
    (declare (type u64 src dst))
    (cond ((= token +h-thread-token+) +status-no-token+)
          ((= src +si-tok-max+) +status-invalid-handle+)
          ((and (/= ty 1) (/= ty 2)) +status-invalid-parameter+)
          (t (dotimes (i 63)
               (when (and (= dst +si-tok-max+) (= (aref *si-tok-used* (+ i 1)) 0)) (setq dst (+ i 1))))
             (if (= dst +si-tok-max+)
                 +status-insufficient-resources+
                 (let ((h 0))
                   (declare (type u64 h))
                   (setf (aref *si-tok-used* dst) 1
                         (aref *si-tok-type* dst) (wrap 8 ty)
                         (aref *si-tok-level* dst) (if (= ty 2) 2 0))
                   (setq h (obj-new +obj-token+ dst (wrap 32 access)))
                   (if (= h 0)
                       +status-insufficient-resources+
                       (progn (put-u64 handle h) +status-success+))))))))

;; [WINESRC] dlls/ntdll/unix/security.c, NtAdjustPrivilegesToken: the token holds no privilege, so a
;; request for one is STATUS_NOT_ALL_ASSIGNED
(defun si-tok-adjust (token disable newstate length prev retlen)
  "NtAdjustPrivilegesToken"
  (declare (type u64 token disable newstate length prev retlen) (ignorable length prev))
  (cond ((= token +h-thread-token+) +status-no-token+)
        ((= (si-tok-slot token) +si-tok-max+) +status-invalid-handle+)
        ((/= (logand disable #xFF) 0) (put-u32 retlen 0) +status-success+)
        ((= newstate 0) (put-u32 retlen 0) +status-invalid-parameter+)
        ((= (mem-read 32 newstate :le) 0) (put-u32 retlen 0) +status-success+)
        (t (put-u32 retlen 0) +status-not-all-assigned+)))

;; [WINESRC] dlls/ntdll/unix/security.c, NtPrivilegeCheck: the token holds none, so the set holds none
(defun si-priv-check (token privs res)
  "NtPrivilegeCheck: TRUE when the privilege set is empty (the token has no privileges)"
  (declare (type u64 token privs res))
  (cond ((= token +h-thread-token+) +status-no-token+)
        ((= (si-tok-slot token) +si-tok-max+) +status-invalid-handle+)
        ((= privs 0) +status-invalid-parameter+)
        (t (put-u32 res (if (= (mem-read 32 privs :le) 0) 1 0))
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/security.c, NtAccessCheck: the grant of the access asked (the descriptor's DACL
;; and the generic mapping are not read yet: gap)
(defun si-access-check (token access privs retlen granted status)
  "NtAccessCheck: the access asked is granted, MAXIMUM_ALLOWED gives every standard right"
  (declare (type u64 token access privs retlen granted status) (ignorable privs))
  (cond ((= (si-tok-slot token) +si-tok-max+) +status-invalid-handle+)
        (t (put-u32 retlen 8)
           (put-u32 granted (if (/= 0 (logand access #x02000000)) #x001F01FF access))
           (put-u32 status 0)
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/security.c, NtAllocateLocallyUniqueId: a counter from 1000
(defun si-luid (luid)
  "NtAllocateLocallyUniqueId: the next LUID (the low word; the high word 0)"
  (declare (type u64 luid))
  (if (= luid 0)
      +status-access-violation+
      (progn (mem-write 64 luid *si-luid* :le)
             (setq *si-luid* (wrap 32 (+ *si-luid* 1)))
             +status-success+)))

;; [WINESRC] dlls/ntdll/unix/security.c, NtAllocateUuids: the time in the UUID epoch; range and sequence 0,
;; the seed zero (gap: the seed is not random, so the UUIDs are not unique across runs)
(defun si-uuids (time delta sequence seed)
  "NtAllocateUuids"
  (declare (type u64 time delta sequence seed))
  (if (or (= time 0) (= delta 0) (= sequence 0) (= seed 0))
      +status-access-violation+
      (progn (mem-write 64 time (wrap 64 (+ (nt-system-time) +si-uuid-epoch+)) :le)
             (put-u32 delta 0)
             (put-u32 sequence 0)
             (guest-zero seed 6)
             +status-success+)))

;;; ---- the other calls of this area ----------------------------------------------------------------

;; [WINESRC] dlls/ntdll/unix/system.c, NtQuerySystemEnvironmentValue: no firmware variable exists
(defun si-env-value (name buffer length retlen)
  "NtQuerySystemEnvironmentValue: the kit has no firmware environment"
  (declare (type u64 name buffer length retlen) (ignorable name buffer length))
  (put-u32 retlen 0)
  +status-variable-not-found+)

;; [WINESRC] dlls/ntdll/unix/system.c, NtQuerySystemEnvironmentValueEx: no firmware variable exists
(defun si-env-value-ex (name vendor buffer retlen attrib)
  "NtQuerySystemEnvironmentValueEx: the kit has no firmware environment"
  (declare (type u64 name vendor buffer retlen attrib) (ignorable name vendor buffer attrib))
  (put-u32 retlen 0)
  +status-variable-not-found+)

;; [WINESRC] dlls/ntdll/unix/system.c, NtQueryLicenseValue: the kit has no licence values
(defun si-licence (name kind data length retlen)
  "NtQueryLicenseValue: no value of any name (gap: the licence store is not described)"
  (declare (type u64 name kind data length retlen) (ignorable name kind data length))
  (put-u32 retlen 0)
  (put-u32 kind 0)
  +status-object-name-not-found+)

;; [WINESRC] dlls/ntdll/unix/system.c, NtDisplayString: the characters of the UNICODE_STRING, then a newline
(defun si-display-string (string)
  "NtDisplayString: the string's low bytes to the host's output"
  (declare (type u64 string))
  (let ((buf (ustr-buf string)) (n (floor (ustr-len string) 2)))
    (declare (type u64 buf n))
    (dotimes (i n) (host-write-char (mem-read 16 (+ buf (* 2 i)) :le)))
    (host-newline)
    +status-success+))

;; [WINESRC] dlls/ntdll/unix/system.c, NtSetDebugFilterState: the state kept per component and level
(defun si-debug-filter (component level state)
  "NtSetDebugFilterState: 128 components, 32 levels"
  (declare (type u64 component level state))
  (cond ((or (>= component 128) (>= level 32)) +status-invalid-parameter+)
        (t (setf (aref *si-dbg* (+ (* component 32) level)) (if (= state 0) 0 1))
           +status-success+)))

;; [WINESRC] dlls/ntdll/unix/system.c, NtRaiseHardError: the message is said; the box is not shown
(defun si-hard-error (status count mask params option response)
  "NtRaiseHardError: the status said; no error box exists in the kit"
  (declare (type u64 status count mask params option response) (ignorable count mask params option response))
  (say 0 "win32: NtRaiseHardError " (hex status 8) ": not implemented")
  +status-not-implemented+)

;; [WINESRC] dlls/ntdll/unix/process.c, NtTerminateProcess: the current process ends with the code
(defun si-terminate-process (handle code)
  "NtTerminateProcess: the current process (the only one) ends"
  (declare (type u64 handle code))
  (cond ((si-self-process-p handle) (w32-exit (wrap 32 code)) +status-success+)
        (t +status-invalid-handle+)))

;; [WINESRC] dlls/ntdll/unix/thread.c, NtTerminateThread: the one thread ends, so the process ends (gap)
(defun si-terminate-thread (handle code)
  "NtTerminateThread: the current thread, which is the only one: the process ends"
  (declare (type u64 handle code))
  (cond ((si-self-thread-p handle)
         (say 0 "win32: NtTerminateThread of the only thread ends the process (gap)")
         (w32-exit (wrap 32 code))
         +status-success+)
        (t +status-invalid-handle+)))
