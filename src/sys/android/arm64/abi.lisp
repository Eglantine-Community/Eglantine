;;;; abi.lisp - AArch64 EL0 ABI adapters for the shared Android OS/HLE layer (src/os/android).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Two trap paths on AArch64 EL0 SVC:
;;;;   1. SVC #0 (#xD4000001): standard Linux AArch64 ABI (X8 = syscall number from
;;;;      asm-generic/unistd.h, X0..X5 = arguments, X0 = return value).
;;;;   2. SVC #<id> (#xD4000001 | (id << 5)) followed by RET (#xD65F03C0) inside
;;;;      +hle-thunk-base+: bionic HLE hook thunks bound to ELF64 GOT/PLT entries
;;;;      (AAPCS64: X0..X7 arguments, X0 return value).

(in-package :sys.android)

(defconstant +em-aarch64+           183)
(defconstant +r-aarch64-abs64+      257)
(defconstant +r-aarch64-glob-dat+   1025)
(defconstant +r-aarch64-jump-slot+  1026)
(defconstant +r-aarch64-relative+   1027)

(defun android-configure-abi ()
  "Configure OS.ANDROID ELF64 loader parameters for little-endian AArch64 ([AAELF64])."
  (setq *android-elf-machine*     +em-aarch64+
        *android-reloc-abs64*     +r-aarch64-abs64+
        *android-reloc-glob-dat*  +r-aarch64-glob-dat+
        *android-reloc-jump-slot* +r-aarch64-jump-slot+
        *android-reloc-relative*  +r-aarch64-relative+)
  nil)

;; Override OS.ANDROID:ANDROID-WRITE-UNAME-MACHINE for AArch64
(defun android-write-uname-machine (dst)
  (declare (type u64 dst))
  (write-cstr-literal dst "aarch64")
  nil)

;; Override OS.ANDROID:BIONIC-INSTALL-THUNKS with AArch64 (SVC #<id>; RET) stubs
(defun bionic-install-thunks ()
  "Install 8-byte AArch64 (SVC #<id>; RET) thunks for bionic hooks (+hle-thunk-base+)
   and JNI JavaVM/JNIEnv hooks (+jni-thunk-base+)."
  (dotimes (i +max-bionic-hooks+)
    (when (> i 0)
      (let ((va (bionic-thunk-addr i)))
        (declare (type u64 va))
        (wmem-write 32 va (logior #xD4000001 (ash (logand i #xFFFF) 5))) ; svc #i
        (wmem-write 32 (+ va 4) #xD65F03C0))))                          ; ret
  (dotimes (j +jni-hook-count+)
    (let* ((id (+ +jni-hook-base+ j))
           (va (jni-thunk-addr id)))
      (declare (type u32 id) (type u64 va))
      (wmem-write 32 va (logior #xD4000001 (ash (logand id #xFFFF) 5))) ; svc #id
      (wmem-write 32 (+ va 4) #xD65F03C0)))                             ; ret
  (dotimes (k +vk-thunk-count+)
    (let* ((id (+ +vk-hook-base+ k))
           (va (vk-thunk-addr id)))
      (declare (type u32 id) (type u64 va))
      (wmem-write 32 va (logior #xD4000001 (ash (logand id #xFFFF) 5))) ; svc #id
      (wmem-write 32 (+ va 4) #xD65F03C0)))                             ; ret
  (dotimes (m +gles-thunk-count+)
    (let* ((id (+ +gles-hook-base+ m))
           (va (gles-thunk-addr id)))
      (declare (type u32 id) (type u64 va))
      (wmem-write 32 va (logior #xD4000001 (ash (logand id #xFFFF) 5))) ; svc #id
      (wmem-write 32 (+ va 4) #xD65F03C0)))                             ; ret
  nil)

(defun svc-dispatch (cpu)
  "Dispatch a Linux AArch64 SVC #0 syscall (X8 = nr, X0..X3 = args, X0 = result)."
  (declare (type a64 cpu))
  (let ((res (android-linux-syscall
               (aref (a64-x cpu) 8)
               (aref (a64-x cpu) 0)
               (aref (a64-x cpu) 1)
               (aref (a64-x cpu) 2)
               (aref (a64-x cpu) 3))))
    (declare (type u64 res))
    (setf (aref (a64-x cpu) 0) res))
  nil)

(defun bionic-dispatch (cpu hook-id)
  "Dispatch a bionic HLE hook (1..31, X0..X2), JNI hook (64..95, X0..X5),
   guest Vulkan 1.3 hook (128..207, X0..X5), or guest EGL/GLES 3.2 hook
   (256..335, X0..X6 + S0..S3) -> X0."
  (declare (type a64 cpu) (type u32 hook-id))
  (let ((res (cond
               ((>= hook-id +gles-hook-base+)
                (android-gles-call
                  hook-id
                  (aref (a64-x cpu) 0)
                  (aref (a64-x cpu) 1)
                  (aref (a64-x cpu) 2)
                  (aref (a64-x cpu) 3)
                  (aref (a64-x cpu) 4)
                  (aref (a64-x cpu) 5)
                  (aref (a64-x cpu) 6)
                  (wrap 32 (aref (a64-v cpu) 0))
                  (wrap 32 (aref (a64-v cpu) 1))
                  (wrap 32 (aref (a64-v cpu) 2))
                  (wrap 32 (aref (a64-v cpu) 3))))
               ((>= hook-id +vk-hook-base+)
                (android-vulkan-call
                  hook-id
                  (aref (a64-x cpu) 0)
                  (aref (a64-x cpu) 1)
                  (aref (a64-x cpu) 2)
                  (aref (a64-x cpu) 3)
                  (aref (a64-x cpu) 4)
                  (aref (a64-x cpu) 5)))
               ((>= hook-id +jni-hook-base+)
                (android-jni-call
                  hook-id
                  (aref (a64-x cpu) 0)
                  (aref (a64-x cpu) 1)
                  (aref (a64-x cpu) 2)
                  (aref (a64-x cpu) 3)
                  (aref (a64-x cpu) 4)
                  (aref (a64-x cpu) 5)))
               (t
                (android-bionic-call
                  hook-id
                  (aref (a64-x cpu) 0)
                  (aref (a64-x cpu) 1)
                  (aref (a64-x cpu) 2))))))
    (declare (type u64 res))
    (setf (aref (a64-x cpu) 0) res))
  nil)
