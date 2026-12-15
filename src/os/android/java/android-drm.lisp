;;;; android-drm.lisp - Java classes of android-drm, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/drm/DrmManagerClient;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/AutoCloseable;")
  :access (:public)
  :source "android/drm/DrmManagerClient.java")
(defjava "Landroid/drm/DrmManagerClient;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/drm/DrmManagerClient;" "close" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/drm/DrmManagerClient;" "release" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
