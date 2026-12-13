;;;; mem.lisp - Darwin/XNU 39-bit wide virtual address space, shared run state and clock hooks.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :os.darwin)

(defconstant +page-size+ #x4000)        ; 16 KiB Darwin ARM64 VM page size
(defconstant +aspace-bits+ 39)          ; 39-bit wide virtual address space
(defconstant +aspace-mask+ #x7FFFFFFFFF)
(defconstant +screen-w+ 320)
(defconstant +screen-h+ 240)

;; 64-bit guest virtual address layout (inside 39-bit wide space)
(defconstant +default-image-base+ #x0000000100000000) ; Mach-O default __TEXT vmaddr (4 GiB)
(defconstant +stub-base+          #x0000000200000000) ; 64 KiB libSystem HLE stub trampolines
(defconstant +exit-thunk+         #x000000020000F000) ; default LR return thunk -> BSD exit(x0)
(defconstant +tls-base+           #x0000000300000000) ; 64 KiB Darwin TLS / TSD page
(defconstant +fb-base+            #x0000000400000000) ; 320x240 XRGB8888 display framebuffer
(defconstant +heap-base+          #x0000001000000000) ; 256 MiB libSystem malloc heap
(defconstant +heap-limit+         #x0000002000000000)
(defconstant +mmap-base+          #x0000002000000000) ; 1 GiB anonymous mmap arena
(defconstant +mmap-limit+         #x0000006000000000)
(defconstant +stack-top+          #x0000007F00000000) ; 8 MiB EL0 stack (16-byte aligned)

;; 32-bit staging memory (host file staging & console print mirror)
(defconstant +console-mem+ #x00100000)  ; 4 KiB mirror of *console-buf* for (text ...)
(defconstant +stage-base+  #x01000000)  ; 16 MiB loader staging buffer

(declaim (type u8 *ios-stop* *frame-done*)
         (type u32 *exit-code*)
         (type u64 *frames*))
(defparameter *ios-stop* 0)             ; 0: running, 1: limit, 2: guest exit, 3: fault/refusal
(defparameter *frame-done* 0)
(defparameter *exit-code* 0)
(defparameter *frames* 0)

;;; ---- 39-bit wide address space accessors (little-endian) -----------------------------------

(defun ios-r8 (addr)
  (declare (type u64 addr))
  (wmem-read 8 (logand addr +aspace-mask+)))

(defun ios-r16 (addr)
  (declare (type u64 addr))
  (wmem-read 16 (logand addr +aspace-mask+) :le))

(defun ios-r32 (addr)
  (declare (type u64 addr))
  (wmem-read 32 (logand addr +aspace-mask+) :le))

(defun ios-r64 (addr)
  (declare (type u64 addr))
  (wmem-read 64 (logand addr +aspace-mask+) :le))

(defun ios-w8 (addr v)
  (declare (type u64 addr) (type u8 v))
  (wmem-write 8 (logand addr +aspace-mask+) v)
  nil)

(defun ios-w16 (addr v)
  (declare (type u64 addr) (type u16 v))
  (wmem-write 16 (logand addr +aspace-mask+) v :le)
  nil)

(defun ios-w32 (addr v)
  (declare (type u64 addr) (type u32 v))
  (wmem-write 32 (logand addr +aspace-mask+) v :le)
  nil)

(defun ios-w64 (addr v)
  (declare (type u64 addr) (type u64 v))
  (wmem-write 64 (logand addr +aspace-mask+) v :le)
  nil)

(defun ios-peek32 (offset)
  "Read 32-bit little-endian word at (+ +default-image-base+ OFFSET) for --peek."
  (declare (type u32 offset))
  (ios-r32 (wrap 64 (+ +default-image-base+ offset))))

;;; ---- Overridable board clock hooks ---------------------------------------------------------

(declaim (notinline darwin-clock-usec darwin-abstime darwin-timebase-numer darwin-timebase-denom))

(defun darwin-clock-usec ()
  "Elapsed virtual microseconds (overridden by board sched.lisp)."
  0)

(defun darwin-abstime ()
  "Monotonic virtual counter ticks for mach_absolute_time (overridden by board sched.lisp)."
  0)

(defun darwin-timebase-numer ()
  "mach_timebase_info numerator in ns/tick (default 125 for 24 MHz)."
  125)

(defun darwin-timebase-denom ()
  "mach_timebase_info denominator in ns/tick (default 3 for 24 MHz)."
  3)
