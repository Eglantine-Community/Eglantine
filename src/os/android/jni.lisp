;;;; jni.lisp - Android JNI JavaVM / JNIEnv vtables, handle table and HLE call dispatch.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Populates JNI 1.6 compliant JavaVM (JNIInvokeInterface) and JNIEnv (JNINativeInterface)
;;;; function-pointer tables in wide guest memory at +jni-base+ (#x0000210000), backed by
;;;; ISA-specific trap+return thunks at +jni-thunk-base+ (hook IDs 64..95).
;;;; Native guest libraries (including JNI_OnLoad(JavaVM*, void*)) invoke JNI functions
;;;; directly through standard (*vm)->GetEnv and (*env)->... indirect calls.

(in-package :os.android)

(defconstant +jni-version-1-6+    #x00010006)
(defconstant +jni-ok+             0)
(defconstant +jni-err+            #xFFFFFFFFFFFFFFFF)
(defconstant +jni-hook-base+      64)
(defconstant +jni-hook-count+     32) ; hook IDs 64..95

;; JNI hook IDs (64..86; disjoint from bionic hooks 1..31)
(defconstant +jni-destroy-vm+         64)
(defconstant +jni-attach-thread+      65)
(defconstant +jni-detach-thread+      66)
(defconstant +jni-get-env+            67)
(defconstant +jni-get-version+        68)
(defconstant +jni-find-class+         69)
(defconstant +jni-exception-occurred+ 70)
(defconstant +jni-exception-clear+    71)
(defconstant +jni-delete-local-ref+   72)
(defconstant +jni-get-method-id+      73)
(defconstant +jni-call-int-method+    74)
(defconstant +jni-get-static-mid+     75)
(defconstant +jni-call-static-int+    76)
(defconstant +jni-new-string-utf+     77)
(defconstant +jni-get-string-len+     78)
(defconstant +jni-get-string-chars+   79)
(defconstant +jni-rel-string-chars+   80)
(defconstant +jni-get-array-len+      81)
(defconstant +jni-new-int-array+      82)
(defconstant +jni-get-int-region+     83)
(defconstant +jni-set-int-region+     84)
(defconstant +jni-exception-check+    85)
(defconstant +jni-unknown+            86)

;; Reference kinds in *jni-ref-kind* (0 = free; 1-based guest handle = idx + 1)
(defconstant +jni-ref-free+      0)
(defconstant +jni-ref-class+     1)
(defconstant +jni-ref-string+    2)
(defconstant +jni-ref-intarray+  3)
(defconstant +jni-max-refs+      256)

(declaim (type u8 *jni-exception*)
         (type u64 *jni-calls*)
         (type (simple-array (unsigned-byte 8) (256)) *jni-ref-kind*)
         (type (simple-array (unsigned-byte 64) (256)) *jni-ref-ptr*)
         (type (simple-array (unsigned-byte 32) (256)) *jni-ref-len*))

(defparameter *jni-exception* 0)
(defparameter *jni-calls* 0)
(defparameter *jni-ref-kind* (make-array 256 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *jni-ref-ptr* (make-array 256 :element-type '(unsigned-byte 64) :initial-element 0))
(defparameter *jni-ref-len* (make-array 256 :element-type '(unsigned-byte 32) :initial-element 0))

(defun jni-thunk-addr (hook-id)
  "Guest VA of the 8-byte trap+return thunk stub for JNI HOOK-ID (64..95)."
  (declare (type u32 hook-id))
  (+ +jni-thunk-base+ (* (- hook-id +jni-hook-base+) 8)))

(defun jni-set-vm-slot (slot hook-id)
  (declare (type u32 slot hook-id))
  (wmem-write 64 (+ +jni-vm-vtable+ (* slot 8)) (jni-thunk-addr hook-id))
  nil)

(defun jni-set-env-slot (slot hook-id)
  (declare (type u32 slot hook-id))
  (wmem-write 64 (+ +jni-env-vtable+ (* slot 8)) (jni-thunk-addr hook-id))
  nil)

(defun jni-reset ()
  "Reset JNI handle table/exception state and populate JavaVM + JNIEnv vtables in guest wide memory."
  (setq *jni-exception* 0
        *jni-calls* 0)
  (dotimes (i +jni-max-refs+)
    (setf (aref *jni-ref-kind* i) 0
          (aref *jni-ref-ptr* i) 0
          (aref *jni-ref-len* i) 0))
  ;; JavaVM struct (*vm -> JNIInvokeInterface)
  (wmem-write 64 +jni-vm-ptr+ +jni-vm-vtable+)
  (dotimes (i 8) (jni-set-vm-slot i +jni-unknown+))
  (jni-set-vm-slot 3 +jni-destroy-vm+)
  (jni-set-vm-slot 4 +jni-attach-thread+)
  (jni-set-vm-slot 5 +jni-detach-thread+)
  (jni-set-vm-slot 6 +jni-get-env+)
  ;; JNIEnv struct (*env -> JNINativeInterface, 232 slots per JNI 1.6 specification)
  (wmem-write 64 +jni-env-ptr+ +jni-env-vtable+)
  (dotimes (i 232) (jni-set-env-slot i +jni-unknown+))
  (jni-set-env-slot 4   +jni-get-version+)
  (jni-set-env-slot 6   +jni-find-class+)
  (jni-set-env-slot 15  +jni-exception-occurred+)
  (jni-set-env-slot 17  +jni-exception-clear+)
  (jni-set-env-slot 23  +jni-delete-local-ref+)
  (jni-set-env-slot 33  +jni-get-method-id+)
  (jni-set-env-slot 49  +jni-call-int-method+)
  (jni-set-env-slot 113 +jni-get-static-mid+)
  (jni-set-env-slot 129 +jni-call-static-int+)
  (jni-set-env-slot 167 +jni-new-string-utf+)
  (jni-set-env-slot 168 +jni-get-string-len+)
  (jni-set-env-slot 169 +jni-get-string-chars+)
  (jni-set-env-slot 170 +jni-rel-string-chars+)
  (jni-set-env-slot 171 +jni-get-array-len+)
  (jni-set-env-slot 179 +jni-new-int-array+)
  (jni-set-env-slot 203 +jni-get-int-region+)
  (jni-set-env-slot 211 +jni-set-int-region+)
  (jni-set-env-slot 228 +jni-exception-check+)
  nil)

(defun jni-alloc-ref (kind ptr len)
  "Allocate a 1-based guest JNI reference handle (1..256), or 0 if table is full."
  (declare (type u8 kind) (type u64 ptr) (type u32 len))
  (dotimes (i +jni-max-refs+ 0)
    (when (= (aref *jni-ref-kind* i) +jni-ref-free+)
      (setf (aref *jni-ref-kind* i) kind
            (aref *jni-ref-ptr* i) ptr
            (aref *jni-ref-len* i) len)
      (return-from jni-alloc-ref (+ i 1)))))

(defun jni-ref-valid-p (ref want-kind)
  (declare (type u64 ref) (type u8 want-kind))
  (and (>= ref 1) (<= ref +jni-max-refs+)
       (= (aref *jni-ref-kind* (wrap 32 (- ref 1))) want-kind)))

(defun jni-new-string-utf (utf-va)
  "JNI NewStringUTF(env, utf) -> jstring handle (or 0 on OOM/NULL)."
  (declare (type u64 utf-va))
  (when (= utf-va 0) (return-from jni-new-string-utf 0))
  (let* ((len (wrap 32 (min (wmem-cstr-len utf-va) 4095)))
         (buf (android-malloc (+ len 1))))
    (declare (type u32 len) (type u64 buf))
    (when (= buf 0) (return-from jni-new-string-utf 0))
    (dotimes (i len)
      (wmem-write 8 (+ buf i) (wmem-read 8 (+ utf-va i))))
    (wmem-write 8 (+ buf len) 0)
    (jni-alloc-ref +jni-ref-string+ buf len)))

(defun jni-new-int-array (len)
  "JNI NewIntArray(env, len) -> jintArray handle (or 0 on invalid/OOM)."
  (declare (type u64 len))
  (when (> len #x00100000) (return-from jni-new-int-array 0))
  (let* ((n (wrap 32 len))
         (bytes (* n 4))
         (buf (android-malloc (max bytes 4))))
    (declare (type u32 n bytes) (type u64 buf))
    (when (= buf 0) (return-from jni-new-int-array 0))
    (dotimes (i n) (wmem-write 32 (+ buf (* i 4)) 0))
    (jni-alloc-ref +jni-ref-intarray+ buf n)))

(defun jni-get-int-region (arr start len dst-va)
  (declare (type u64 arr start len dst-va))
  (when (and (jni-ref-valid-p arr +jni-ref-intarray+) (/= dst-va 0))
    (let* ((slot (wrap 32 (- arr 1)))
           (base (aref *jni-ref-ptr* slot))
           (alen (aref *jni-ref-len* slot)))
      (declare (type u32 slot alen) (type u64 base))
      (if (> (+ start len) alen)
          (setq *jni-exception* 1)
          (dotimes (i (wrap 32 len))
            (wmem-write 32 (+ dst-va (* i 4))
                        (wmem-read 32 (+ base (* (+ (wrap 32 start) i) 4))))))))
  0)

(defun jni-set-int-region (arr start len src-va)
  (declare (type u64 arr start len src-va))
  (when (and (jni-ref-valid-p arr +jni-ref-intarray+) (/= src-va 0))
    (let* ((slot (wrap 32 (- arr 1)))
           (base (aref *jni-ref-ptr* slot))
           (alen (aref *jni-ref-len* slot)))
      (declare (type u32 slot alen) (type u64 base))
      (if (> (+ start len) alen)
          (setq *jni-exception* 1)
          (dotimes (i (wrap 32 len))
            (wmem-write 32 (+ base (* (+ (wrap 32 start) i) 4))
                        (wmem-read 32 (+ src-va (* i 4))))))))
  0)

(defun android-jni-call (hook-id a0 a1 a2 a3 a4 a5)
  "Dispatch a JNI JavaVM / JNIEnv vtable call (AAPCS64 X0..X5 -> X0)."
  (declare (type u32 hook-id) (type u64 a0 a1 a2 a3 a4 a5) (ignore a0))
  (setq *jni-calls* (+ *jni-calls* 1))
  (case hook-id
    ;; JavaVM methods: a0=vm, a1=penv/thr, a2=version/args
    (#.+jni-destroy-vm+ +jni-ok+)
    (#.+jni-attach-thread+
     (when (/= a1 0) (wmem-write 64 a1 +jni-env-ptr+))
     +jni-ok+)
    (#.+jni-detach-thread+ +jni-ok+)
    (#.+jni-get-env+
     (when (/= a1 0) (wmem-write 64 a1 +jni-env-ptr+))
     +jni-ok+)
    ;; JNIEnv methods: a0=env, a1..a5 = method parameters
    (#.+jni-get-version+ +jni-version-1-6+)
    (#.+jni-find-class+
     (let ((cidx (dex-find-class-wmem a1)))
       (declare (type s32 cidx))
       (if (< cidx 0)
           (progn (setq *jni-exception* 1) 0)
           (jni-alloc-ref +jni-ref-class+ (wrap 64 cidx) 0))))
    (#.+jni-exception-occurred+ (if (/= *jni-exception* 0) 1 0))
    (#.+jni-exception-clear+ (setq *jni-exception* 0) 0)
    (#.+jni-exception-check+ (if (/= *jni-exception* 0) 1 0))
    (#.+jni-delete-local-ref+
     (when (and (>= a1 1) (<= a1 +jni-max-refs+))
       (let ((slot (wrap 32 (- a1 1))))
         (declare (type u32 slot))
         (when (or (= (aref *jni-ref-kind* slot) +jni-ref-string+)
                   (= (aref *jni-ref-kind* slot) +jni-ref-intarray+))
           (android-free (aref *jni-ref-ptr* slot)))
         (setf (aref *jni-ref-kind* slot) +jni-ref-free+
               (aref *jni-ref-ptr* slot) 0
               (aref *jni-ref-len* slot) 0)))
     0)
    (#.+jni-get-method-id+
     (if (jni-ref-valid-p a1 +jni-ref-class+)
         (let ((mid (dex-find-method-wmem (wrap 32 (aref *jni-ref-ptr* (wrap 32 (- a1 1)))) a2 a3 0)))
           (declare (type u32 mid))
           (when (= mid 0) (setq *jni-exception* 1))
           mid)
         (progn (setq *jni-exception* 1) 0)))
    (#.+jni-get-static-mid+
     (if (jni-ref-valid-p a1 +jni-ref-class+)
         (let ((mid (dex-find-method-wmem (wrap 32 (aref *jni-ref-ptr* (wrap 32 (- a1 1)))) a2 a3 1)))
           (declare (type u32 mid))
           (when (= mid 0) (setq *jni-exception* 1))
           mid)
         (progn (setq *jni-exception* 1) 0)))
    (#.+jni-call-int-method+
     ;; a1=obj, a2=mid, a3..a5=args (instance method receives this=a1 then args)
     (dex-exec-method (wrap 32 a2) a1 a3 a4))
    (#.+jni-call-static-int+
     ;; a1=clazz, a2=mid, a3..a5=args
     (dex-exec-method (wrap 32 a2) a3 a4 a5))
    (#.+jni-new-string-utf+ (jni-new-string-utf a1))
    (#.+jni-get-string-len+
     (if (jni-ref-valid-p a1 +jni-ref-string+)
         (aref *jni-ref-len* (wrap 32 (- a1 1)))
         0))
    (#.+jni-get-string-chars+
     (when (/= a2 0) (wmem-write 8 a2 0)) ; *isCopy = JNI_FALSE
     (if (jni-ref-valid-p a1 +jni-ref-string+)
         (aref *jni-ref-ptr* (wrap 32 (- a1 1)))
         0))
    (#.+jni-rel-string-chars+ 0)
    (#.+jni-get-array-len+
     (if (jni-ref-valid-p a1 +jni-ref-intarray+)
         (aref *jni-ref-len* (wrap 32 (- a1 1)))
         0))
    (#.+jni-new-int-array+ (jni-new-int-array a1))
    (#.+jni-get-int-region+ (jni-get-int-region a1 a2 a3 a4))
    (#.+jni-set-int-region+ (jni-set-int-region a1 a2 a3 a4))
    (t 0)))
