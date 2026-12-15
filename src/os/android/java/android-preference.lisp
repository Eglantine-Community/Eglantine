;;;; android-preference.lisp - Java classes of android-preference, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/preference/PreferenceManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/preference/PreferenceManager.java")
(defjava "Landroid/preference/PreferenceManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/preference/PreferenceManager;" "getDefaultSharedPreferencesName"
  "(Landroid/content/Context;)Ljava/lang/String;"
  :ret :jstring
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual context "Landroid/content/Context;" "getPackageName" "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "_preferences"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/preference/PreferenceManager;" "getDefaultSharedPreferences"
  "(Landroid/content/Context;)Landroid/content/SharedPreferences;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual context "Landroid/content/Context;" "getSharedPreferences"
        "(Ljava/lang/String;I)Landroid/content/SharedPreferences;"
        (dex-invoke-static "Landroid/preference/PreferenceManager;" "getDefaultSharedPreferencesName"
          "(Landroid/content/Context;)Ljava/lang/String;"
          context)
        (dex-sget "Landroid/content/Context;" "MODE_PRIVATE" "I")))))
