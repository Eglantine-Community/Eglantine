;;;; mem.lisp - Android 39-bit wide address space, bionic TLS and brk/mmap/malloc allocators.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Guest virtual address layout (39-bit little-endian wide space, core/mem.lisp):
;;;;   0000200000-000020FFFF  Bionic HLE PLT/symbol thunk stubs & DT_INIT trampoline
;;;;   0000210000-000021FFFF  JNI JavaVM / JNIEnv vtables and JNI HLE trap stubs
;;;;   0000220000-000022FFFF  Guest Vulkan 1.3 HLE entry point thunks (libvulkan.so)
;;;;   0000230000-000023FFFF  Guest EGL 1.5 / GLES 3.2 HLE thunks & static strings
;;;;   0000400000-0000FFFFFF  Loaded ELF64 / ET_DYN / PIE main image (default bias 00400000h)
;;;;   0001000000-000100FFFF  Bionic TLS block, errno and pthread_internal_t stub
;;;;   0001E00000-0002000000  Main thread stack (2 MiB, SP initialized near 02000000h)
;;;;   0003000000-000EFFFFFF  DT_NEEDED shared library arena (192 MiB)
;;;;   0010000000-001FFFFFFF  Program break heap (sys_brk, 256 MiB)
;;;;   0020000000-002FFFFFFF  Bionic malloc/calloc heap (256 MiB)
;;;;   0040000000-007FFFFFFF  Anonymous mmap arena (1 GiB)
;;;;
;;;; Core 32-bit flat staging space (used by host file I/O and loader staging):
;;;;   00800000-00800FFF      VFS host path staging buffer (4 KiB)
;;;;   00810000-0081FFFF      VFS read/write chunk buffer (64 KiB)
;;;;   01000000-04FFFFFF      Main ELF64 file staging buffer (64 MiB)
;;;;   05000000-06FFFFFF      DT_NEEDED shared library staging buffer (32 MiB)
;;;;   08000000-0BFFFFFF      Mounted APK/ZIP raw archive staging buffer (64 MiB)
;;;;   0C000000-0FFFFFFF      Mounted APK/ZIP unpacked member pool (64 MiB)

(in-package :os.android)

(declaim (type u8 *android-stop* *frame-done*)
         (type u32 *exit-code*)
         (type u64 *frames*))
(defparameter *frames* 0)
(defparameter *android-stop* 0)         ; 0: running; 1: limit; 2: guest exit; 3: fault
(defparameter *frame-done* 0)           ; 1: a frame ended (vsync-event or present hook)
(defparameter *exit-code* 0)

(defconstant +aspace-bits+      39)
(defconstant +hle-thunk-base+   #x0000200000)
(defconstant +hle-thunk-size+   #x0000010000)
(defconstant +init-trampoline+  #x0000202000)
(defconstant +jni-base+         #x0000210000)
(defconstant +jni-vm-ptr+       #x0000210000)
(defconstant +jni-vm-vtable+    #x0000210020)
(defconstant +jni-env-ptr+      #x0000210100)
(defconstant +jni-env-vtable+   #x0000210120)
(defconstant +jni-thunk-base+   #x0000212000)
(defconstant +vk-thunk-base+    #x0000220000)
(defconstant +gles-thunk-base+  #x0000230000)
(defconstant +gles-str-base+    #x0000238000)
(defconstant +image-base+       #x0000400000)
(defconstant +tls-base+         #x0001000000)
(defconstant +stack-top+        #x0002000000)
(defconstant +lib-base+         #x0003000000)
(defconstant +lib-end+          #x000F000000)
(defconstant +brk-base+         #x0010000000)
(defconstant +brk-end+          #x0020000000)
(defconstant +malloc-base+      #x0020000000)
(defconstant +malloc-end+       #x0030000000)
(defconstant +mmap-base+        #x0040000000)
(defconstant +mmap-end+         #x0080000000)
(defconstant +vfs-path-stage+   #x00800000)
(defconstant +vfs-io-stage+     #x00810000)
(defconstant +stage-base+       #x01000000)
(defconstant +lib-stage-base+   #x05000000)
(defconstant +apk-raw-base+     #x08000000)
(defconstant +apk-raw-max+      #x04000000)
(defconstant +apk-pool-base+    #x0C000000)
(defconstant +apk-pool-end+     #x10000000)

;; AOSP bionic AArch64 TLS slot indices at [TPIDR_EL0 + slot*8] ([BIONIC-TLS])
(defconstant +tls-slot-self+        0)  ; pointer to TLS block itself
(defconstant +tls-slot-thread-id+   1)  ; pointer to pthread_internal_t
(defconstant +tls-slot-errno+       2)  ; pointer to thread-local errno
(defconstant +tls-slot-bionic-tls+  3)  ; pointer to bionic_tls
(defconstant +tls-slot-dtv+         4)  ; dynamic thread vector
(defconstant +tls-slot-stack-guard+ 5)  ; 64-bit stack protector canary (low byte 0)
(defconstant +tls-slot-dlerror+     6)
(defconstant +tls-slot-opengl-api+  7)
(defconstant +tls-slot-opengl+      8)
(defconstant +tls-slot-sanitizer+   9)
(defconstant +tls-slot-art-thread+  10)

;; Offsets inside +tls-base+ page for backing structs
(defconstant +tls-errno-off+        #x0100)
(defconstant +tls-pthread-off+      #x0200)
(defconstant +tls-bionic-off+       #x0400)
(defconstant +tls-dtv-off+          #x0600)
(defconstant +tls-stack-canary+     #x00A1B2C3D4E5F600)

(defconstant +max-mmaps+   256)
(defconstant +max-mallocs+ 256)

(declaim (type u64 *brk-cur* *mmap-cursor* *malloc-cursor* *malloc-used*)
         (type (simple-array (unsigned-byte 64) (256)) *mmap-addr* *mmap-len* *malloc-addr* *malloc-sz*)
         (type (simple-array (unsigned-byte 8) (256)) *mmap-used* *malloc-live*))
(defparameter *brk-cur* +brk-base+)
(defparameter *mmap-cursor* +mmap-base+)
(defparameter *malloc-cursor* +malloc-base+)
(defparameter *malloc-used* 0)
(defparameter *mmap-addr* (make-array 256 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mmap-len* (make-array 256 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *mmap-used* (make-array 256 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *malloc-addr* (make-array 256 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *malloc-sz* (make-array 256 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *malloc-live* (make-array 256 :element-type '(unsigned-byte 8) :initial-element 0))

(defun android-read8 (va)
  (declare (type u64 va))
  (wmem-read 8 va))

(defun android-read16 (va)
  (declare (type u64 va))
  (wmem-read 16 va))

(defun android-read32 (va)
  (declare (type u64 va))
  (wmem-read 32 va))

(defun android-read64 (va)
  (declare (type u64 va))
  (wmem-read 64 va))

(defun android-write8 (va v)
  (declare (type u64 va) (type u8 v))
  (wmem-write 8 va v)
  nil)

(defun android-write16 (va v)
  (declare (type u64 va) (type u16 v))
  (wmem-write 16 va v)
  nil)

(defun android-write32 (va v)
  (declare (type u64 va) (type u32 v))
  (wmem-write 32 va v)
  nil)

(defun android-write64 (va v)
  (declare (type u64 va v))
  (wmem-write 64 va v)
  nil)

(defun android-peek32 (va)
  "Little-endian 32-bit peek in wide guest memory for --peek and tests."
  (declare (type u32 va))
  (wmem-read 32 va))

(defun init-bionic-tls (tid)
  "Initialize AOSP bionic AArch64 TLS slots at +tls-base+ (pointed to by TPIDR_EL0)."
  (declare (type u32 tid))
  (dotimes (i 16)
    (wmem-write 64 (+ +tls-base+ (* i 8)) 0))
  (wmem-write 64 (+ +tls-base+ (* +tls-slot-self+ 8)) +tls-base+)
  (wmem-write 64 (+ +tls-base+ (* +tls-slot-thread-id+ 8)) (+ +tls-base+ +tls-pthread-off+))
  (wmem-write 64 (+ +tls-base+ (* +tls-slot-errno+ 8)) (+ +tls-base+ +tls-errno-off+))
  (wmem-write 64 (+ +tls-base+ (* +tls-slot-bionic-tls+ 8)) (+ +tls-base+ +tls-bionic-off+))
  (wmem-write 64 (+ +tls-base+ (* +tls-slot-dtv+ 8)) (+ +tls-base+ +tls-dtv-off+))
  (wmem-write 64 (+ +tls-base+ (* +tls-slot-stack-guard+ 8)) +tls-stack-canary+)
  ;; Backing errno = 0 and pthread_internal_t tid field
  (wmem-write 32 (+ +tls-base+ +tls-errno-off+) 0)
  (wmem-write 32 (+ +tls-base+ +tls-pthread-off+) tid)
  (wmem-write 32 (+ +tls-base+ +tls-pthread-off+ 16) tid)
  nil)

(defun mem-reset ()
  (host-wmem-reserve +aspace-bits+)
  (setq *brk-cur* +brk-base+
        *mmap-cursor* +mmap-base+
        *malloc-cursor* +malloc-base+
        *malloc-used* 0)
  (dotimes (i +max-mmaps+)
    (setf (aref *mmap-addr* i) 0
          (aref *mmap-len* i) 0
          (aref *mmap-used* i) 0))
  (dotimes (i +max-mallocs+)
    (setf (aref *malloc-addr* i) 0
          (aref *malloc-sz* i) 0
          (aref *malloc-live* i) 0))
  (init-bionic-tls 1000)
  nil)

(defun align-up64 (v align)
  (declare (type u64 v align))
  (let ((a (if (= align 0) 4096 align)))
    (declare (type u64 a))
    (logand (wrap 64 (+ v (- a 1))) (wrap 64 (lognot (- a 1))))))

(defun android-brk (new-brk)
  "Adjust or query the program break within [+brk-base+, +brk-end+]."
  (declare (type u64 new-brk))
  (when (or (= new-brk 0) (< new-brk +brk-base+) (> new-brk +brk-end+))
    (return-from android-brk *brk-cur*))
  (when (> new-brk *brk-cur*)
    (let ((n (- new-brk *brk-cur*)))
      (declare (type u64 n))
      (when (<= n #x01000000)
        (dotimes (i (wrap 32 n))
          (wmem-write 8 (+ *brk-cur* i) 0)))))
  (setq *brk-cur* new-brk)
  *brk-cur*)

(defun android-mmap (hint len)
  "Allocate page-aligned anonymous memory from the mmap arena; returns VA or 0 on failure."
  (declare (type u64 hint len) (ignore hint))
  (let* ((sz (align-up64 (if (= len 0) 4096 len) 4096))
         (base (align-up64 *mmap-cursor* 4096)))
    (declare (type u64 sz base))
    (when (or (< base +mmap-base+) (> (+ base sz) +mmap-end+))
      (return-from android-mmap 0))
    (dotimes (i +max-mmaps+)
      (when (= (aref *mmap-used* i) 0)
        (setf (aref *mmap-addr* i) base
              (aref *mmap-len* i) sz
              (aref *mmap-used* i) 1)
        (setq *mmap-cursor* (+ base sz))
        (when (<= sz #x01000000)
          (dotimes (k (wrap 32 sz))
            (wmem-write 8 (+ base k) 0)))
        (return-from android-mmap base)))
    0))

(defun android-munmap (addr len)
  "Release a tracked mmap region; returns 0 on success."
  (declare (type u64 addr len) (ignore len))
  (dotimes (i +max-mmaps+)
    (when (and (= (aref *mmap-used* i) 1) (= (aref *mmap-addr* i) addr))
      (setf (aref *mmap-addr* i) 0
            (aref *mmap-len* i) 0
            (aref *mmap-used* i) 0)
      (return-from android-munmap 0)))
  0)

(defun android-malloc (size)
  "Allocate 16-byte-aligned memory from the bionic malloc heap; returns VA or 0."
  (declare (type u64 size))
  (let* ((sz (align-up64 (if (= size 0) 16 size) 16))
         (base (align-up64 *malloc-cursor* 16)))
    (declare (type u64 sz base))
    (when (or (< base +malloc-base+) (> (+ base sz) +malloc-end+))
      (return-from android-malloc 0))
    (dotimes (i +max-mallocs+)
      (when (= (aref *malloc-live* i) 0)
        (setf (aref *malloc-addr* i) base
              (aref *malloc-sz* i) sz
              (aref *malloc-live* i) 1)
        (setq *malloc-cursor* (+ base sz)
              *malloc-used* (+ *malloc-used* sz))
        (return-from android-malloc base)))
    0))

(defun android-free (ptr)
  "Free a tracked bionic malloc block."
  (declare (type u64 ptr))
  (when (= ptr 0) (return-from android-free 0))
  (dotimes (i +max-mallocs+)
    (when (and (= (aref *malloc-live* i) 1) (= (aref *malloc-addr* i) ptr))
      (let ((sz (aref *malloc-sz* i)))
        (declare (type u64 sz))
        (setq *malloc-used* (if (>= *malloc-used* sz) (- *malloc-used* sz) 0)))
      (setf (aref *malloc-addr* i) 0
            (aref *malloc-sz* i) 0
            (aref *malloc-live* i) 0)
      (return-from android-free 1)))
  0)
