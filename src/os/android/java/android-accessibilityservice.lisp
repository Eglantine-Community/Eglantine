;;;; android-accessibilityservice.lisp - Java classes of android-accessibilityservice, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/accessibilityservice/AccessibilityServiceInfo;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/accessibilityservice/AccessibilityServiceInfo.java")
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;"
  "CAPABILITY_CAN_RETRIEVE_WINDOW_CONTENT"
  "I"
  :type :jint
  :access (:public :static :final)
  :value 1)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;"
  "CAPABILITY_CAN_REQUEST_TOUCH_EXPLORATION"
  "I"
  :type :jint
  :access (:public :static :final)
  :value 2)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;"
  "CAPABILITY_CAN_REQUEST_FILTER_KEY_EVENTS"
  "I"
  :type :jint
  :access (:public :static :final)
  :value 8)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "CAPABILITY_CAN_CONTROL_MAGNIFICATION"
  "I"
  :type :jint
  :access (:public :static :final)
  :value 16)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "CAPABILITY_CAN_PERFORM_GESTURES" "I"
  :type :jint
  :access (:public :static :final)
  :value 32)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;"
  "CAPABILITY_CAN_REQUEST_FINGERPRINT_GESTURES"
  "I"
  :type :jint
  :access (:public :static :final)
  :value 64)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "CAPABILITY_CAN_TAKE_SCREENSHOT" "I"
  :type :jint
  :access (:public :static :final)
  :value 128)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "FEEDBACK_SPOKEN" "I" :type :jint
  :access (:public :static :final)
  :value 1)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "FEEDBACK_HAPTIC" "I" :type :jint
  :access (:public :static :final)
  :value 2)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "FEEDBACK_AUDIBLE" "I" :type :jint
  :access (:public :static :final)
  :value 4)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "FEEDBACK_VISUAL" "I" :type :jint
  :access (:public :static :final)
  :value 8)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "FEEDBACK_GENERIC" "I" :type :jint
  :access (:public :static :final)
  :value 16)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "FEEDBACK_BRAILLE" "I" :type :jint
  :access (:public :static :final)
  :value 32)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "FEEDBACK_ALL_MASK" "I" :type :jint
  :access (:public :static :final)
  :value -1)
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "eventTypes" "I" :type :jint :access
  (:public))
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "feedbackType" "I" :type :jint :access
  (:public))
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "flags" "I" :type :jint :access
  (:public))
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "notificationTimeout" "J" :type :jlong
  :access (:public))
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "packageNames" "[Ljava/lang/String;"
  :type :jarray
  :access (:public))
(defjava-field "Landroid/accessibilityservice/AccessibilityServiceInfo;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/accessibilityservice/AccessibilityServiceInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/accessibilityservice/AccessibilityServiceInfo;" "getCapabilities" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/accessibilityservice/AccessibilityServiceInfo;" "loadDescription"
  "(Landroid/content/pm/PackageManager;)Ljava/lang/String;"
  :ret :jstring
  :args ((package-manager :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/accessibilityservice/AccessibilityServiceInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/accessibilityservice/AccessibilityServiceInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V"
  :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/accessibilityservice/AccessibilityServiceInfo;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/accessibilityservice/AccessibilityServiceInfo;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/accessibilityservice/AccessibilityServiceInfo$1;")))
        (dex-invoke-direct %new-1 "Landroid/accessibilityservice/AccessibilityServiceInfo$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/accessibilityservice/AccessibilityServiceInfo$1;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable$Creator;")
  :source "android/accessibilityservice/AccessibilityServiceInfo.java")
(defjava "Landroid/accessibilityservice/AccessibilityServiceInfo$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/accessibilityservice/AccessibilityServiceInfo$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/accessibilityservice/AccessibilityServiceInfo;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/accessibilityservice/AccessibilityServiceInfo;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/accessibilityservice/AccessibilityServiceInfo$1;" "newArray"
  "(I)[Landroid/accessibilityservice/AccessibilityServiceInfo;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/accessibilityservice/AccessibilityServiceInfo;" size))))
