;;;; java_load.lisp - actually load all imported src/os/android/java/*.lisp classes into
;;;; OS.ANDROID's DEX/Java class registry and verify JNI FindClass/GetMethodID/JavaVM/JNIEnv.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :os.android)

(defparameter *jload-fail* 0)
(defun jchk (name ok)
  (unless ok
    (setq *jload-fail* (+ *jload-fail* 1))
    (format t "FAIL ~A~%" name)))

(defun jchk-eq (name got want)
  (when (/= got want)
    (setq *jload-fail* (+ *jload-fail* 1))
    (format t "FAIL ~A: got ~16,'0X want ~16,'0X~%" name got want)))

(defun write-jstr (va s)
  (dotimes (i (length s))
    (android-write8 (+ va i) (char-code (char s i))))
  (android-write8 (+ va (length s)) 0)
  va)

(defun run-java-load-tests ()
  ;; Note: do NOT call dex-reset here — all src/os/android/java/*.lisp files were just loaded!
  (mem-reset)
  (display-reset)
  (svc-reset)
  (jni-reset)

  ;; 1. Verify all imported framework classes, fields, and methods were actually loaded
  (jchk "classes-loaded" (>= *dex-class-count* 1900))
  (jchk "fields-loaded" (>= *dex-field-count* 8000))
  (jchk "methods-loaded" (>= *dex-method-count* 18000))
  (jchk "todos-loaded" (>= *dex-todo-count* 1000))

  ;; 2. JavaVM->GetEnv and JNIEnv->GetVersion
  (let ((penv #x00100080))
    (jchk-eq "get-env-rc" (android-jni-call +jni-get-env+ +jni-vm-ptr+ penv +jni-version-1-6+ 0 0 0) +jni-ok+)
    (jchk-eq "get-env-ptr" (android-read64 penv) +jni-env-ptr+)
    (jchk-eq "get-version" (android-jni-call +jni-get-version+ +jni-env-ptr+ 0 0 0 0 0) +jni-version-1-6+))

  ;; 3. JNI FindClass + GetMethodID on real loaded Android framework classes
  (let* ((p-async (write-jstr #x00100100 "android/os/AsyncTask"))
         (p-act   (write-jstr #x00100140 "android/app/Activity"))
         (p-view  (write-jstr #x00100180 "android/view/View"))
         (p-ctx   (write-jstr #x001001C0 "android/content/Context"))
         (p-miss  (write-jstr #x00100200 "com/example/DoesNotExist"))
         (m-stat  (write-jstr #x00100240 "getStatus"))
         (s-stat  (write-jstr #x00100280 "()Landroid/os/AsyncTask$Status;"))
         (c-async (android-jni-call +jni-find-class+ +jni-env-ptr+ p-async 0 0 0 0))
         (c-act   (android-jni-call +jni-find-class+ +jni-env-ptr+ p-act 0 0 0 0))
         (c-view  (android-jni-call +jni-find-class+ +jni-env-ptr+ p-view 0 0 0 0))
         (c-ctx   (android-jni-call +jni-find-class+ +jni-env-ptr+ p-ctx 0 0 0 0)))
    (jchk "find-AsyncTask" (> c-async 0))
    (jchk "find-Activity" (> c-act 0))
    (jchk "find-View" (> c-view 0))
    (jchk "find-Context" (> c-ctx 0))
    (jchk-eq "exc-clear-before" (android-jni-call +jni-exception-check+ +jni-env-ptr+ 0 0 0 0 0) 0)
    (let ((mid (android-jni-call +jni-get-method-id+ +jni-env-ptr+ c-async m-stat s-stat 0 0)))
      (jchk "mid-getStatus" (> mid 0)))
    ;; Missing class sets pending JNI exception; ExceptionClear resets it
    (jchk-eq "find-missing" (android-jni-call +jni-find-class+ +jni-env-ptr+ p-miss 0 0 0 0) 0)
    (jchk-eq "exc-pending" (android-jni-call +jni-exception-check+ +jni-env-ptr+ 0 0 0 0 0) 1)
    (android-jni-call +jni-exception-clear+ +jni-env-ptr+ 0 0 0 0 0)
    (jchk-eq "exc-cleared" (android-jni-call +jni-exception-check+ +jni-env-ptr+ 0 0 0 0 0) 0)
    (android-jni-call +jni-delete-local-ref+ +jni-env-ptr+ c-async 0 0 0 0))

  ;; 4. JNI String & IntArray roundtrip
  (let* ((p-utf (write-jstr #x00100300 "HelloJNI"))
         (sref (android-jni-call +jni-new-string-utf+ +jni-env-ptr+ p-utf 0 0 0 0))
         (is-copy #x00100340)
         (chars (android-jni-call +jni-get-string-chars+ +jni-env-ptr+ sref is-copy 0 0 0)))
    (jchk "jstring-ref" (> sref 0))
    (jchk-eq "jstring-len" (android-jni-call +jni-get-string-len+ +jni-env-ptr+ sref 0 0 0 0) 8)
    (jchk "jstring-chars" (> chars 0))
    (jchk-eq "jstring-H" (android-read8 chars) (char-code #\H))
    (jchk-eq "jstring-I" (android-read8 (+ chars 7)) (char-code #\I))
    (android-jni-call +jni-rel-string-chars+ +jni-env-ptr+ sref chars 0 0 0)
    (android-jni-call +jni-delete-local-ref+ +jni-env-ptr+ sref 0 0 0 0))

  (let* ((arr (android-jni-call +jni-new-int-array+ +jni-env-ptr+ 4 0 0 0 0))
         (src #x00100400)
         (dst #x00100420))
    (jchk "jintarray-ref" (> arr 0))
    (jchk-eq "jintarray-len" (android-jni-call +jni-get-array-len+ +jni-env-ptr+ arr 0 0 0 0) 4)
    (android-write32 src #x11111111)
    (android-write32 (+ src 4) #x22222222)
    (android-write32 (+ src 8) #x33333333)
    (android-jni-call +jni-set-int-region+ +jni-env-ptr+ arr 1 3 src 0)
    (android-jni-call +jni-get-int-region+ +jni-env-ptr+ arr 2 2 dst 0)
    (jchk-eq "jintarray-r0" (android-read32 dst) #x22222222)
    (jchk-eq "jintarray-r1" (android-read32 (+ dst 4)) #x33333333)
    (android-jni-call +jni-delete-local-ref+ +jni-env-ptr+ arr 0 0 0 0))

  (format t "android_java_load: ~D failures~%" *jload-fail*))

(run-java-load-tests)
