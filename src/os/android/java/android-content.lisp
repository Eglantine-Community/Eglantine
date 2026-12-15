;;;; android-content.lisp - Java classes of android-content, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/content/ActivityNotFoundException;" :super "Ljava/lang/RuntimeException;" :access
  (:public)
  :source "android/content/ActivityNotFoundException.java")
(defjava "Landroid/content/ActivityNotFoundException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "()V")))
(defjava "Landroid/content/ActivityNotFoundException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V" name)))
(defjava-class "Landroid/content/AttributionSource;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/content/AttributionSource.java")
(defjava-field "Landroid/content/AttributionSource;" "uid" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/content/AttributionSource;" "packageName" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/content/AttributionSource;" "attributionTag" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/content/AttributionSource;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/content/AttributionSource;" "<init>" "(ILjava/lang/String;Ljava/lang/String;)V" :ret :void
  :args ((uid :jint) (package-name :jstring) (attribution-tag :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/content/AttributionSource;" "uid" "I" uid)
    (dex-iput-object this "Landroid/content/AttributionSource;" "packageName" "Ljava/lang/String;" package-name)
    (dex-iput-object this "Landroid/content/AttributionSource;" "attributionTag" "Ljava/lang/String;"
      attribution-tag)))
(defjava "Landroid/content/AttributionSource;" "getUid" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/content/AttributionSource;" "uid" "I"))))
(defjava "Landroid/content/AttributionSource;" "getPid" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-invoke-static "Landroid/os/Process;" "myPid" "()I"))))
(defjava "Landroid/content/AttributionSource;" "getPackageName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/AttributionSource;" "packageName" "Ljava/lang/String;"))))
(defjava "Landroid/content/AttributionSource;" "getAttributionTag" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/AttributionSource;" "attributionTag" "Ljava/lang/String;"))))
(defjava "Landroid/content/AttributionSource;" "getNext" "()Landroid/content/AttributionSource;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/AttributionSource;" "isTrusted" "(Landroid/content/Context;)Z" :ret :jboolean :args
  ((context :jobject))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/content/AttributionSource;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((a 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (and
                (let
                  ((%object-1 o))
                  (and
                    (dex-if-nez (dex-instance-of %object-1 "Landroid/content/AttributionSource;"))
                    (progn (setq a (dex-check-cast "Landroid/content/AttributionSource;" %object-1)) t)))
                (dex-if-eq
                  (dex-iget a "Landroid/content/AttributionSource;" "uid" "I")
                  (dex-iget this "Landroid/content/AttributionSource;" "uid" "I")))
              (dex-if-nez
                (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                  (dex-iget-object a "Landroid/content/AttributionSource;" "packageName" "Ljava/lang/String;")
                  (dex-iget-object this "Landroid/content/AttributionSource;" "packageName"
                    "Ljava/lang/String;"))))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                (dex-iget-object a "Landroid/content/AttributionSource;" "attributionTag" "Ljava/lang/String;")
                (dex-iget-object this "Landroid/content/AttributionSource;" "attributionTag"
                  "Ljava/lang/String;")))))))))
(defjava "Landroid/content/AttributionSource;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Objects;" "hash" "([Ljava/lang/Object;)I"
        (let
          ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 3)))
          (dex-aput-object %varargs-1 0
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/content/AttributionSource;" "uid" "I")))
          (dex-aput-object %varargs-1 1
            (dex-iget-object this "Landroid/content/AttributionSource;" "packageName" "Ljava/lang/String;"))
          (dex-aput-object %varargs-1 2
            (dex-iget-object this "Landroid/content/AttributionSource;" "attributionTag" "Ljava/lang/String;"))
          %varargs-1)))))
(defjava "Landroid/content/AttributionSource;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/AttributionSource;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/content/AttributionSource;" "uid" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/content/AttributionSource;" "packageName" "Ljava/lang/String;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/content/AttributionSource;" "attributionTag" "Ljava/lang/String;"))))
(defjava "Landroid/content/AttributionSource;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/content/AttributionSource;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/AttributionSource$1;")))
        (dex-invoke-direct %new-1 "Landroid/content/AttributionSource$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/content/AttributionSource$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/content/AttributionSource.java")
(defjava "Landroid/content/AttributionSource$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/AttributionSource$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/content/AttributionSource;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/AttributionSource;")))
        (dex-invoke-direct %new-1 "Landroid/content/AttributionSource;" "<init>"
          "(ILjava/lang/String;Ljava/lang/String;)V"
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))
        %new-1))))
(defjava "Landroid/content/AttributionSource$1;" "newArray" "(I)[Landroid/content/AttributionSource;" :ret
  :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/content/AttributionSource;" size))))
(defjava-class "Landroid/content/AttributionSource$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/content/AttributionSource.java"
  :outer "Landroid/content/AttributionSource;")
(defjava-field "Landroid/content/AttributionSource$Builder;" "uid" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/content/AttributionSource$Builder;" "packageName" "Ljava/lang/String;" :type :jstring
  :access (:private))
(defjava-field "Landroid/content/AttributionSource$Builder;" "attributionTag" "Ljava/lang/String;" :type
  :jstring :access
  (:private))
(defjava "Landroid/content/AttributionSource$Builder;" "<init>" "(I)V" :ret :void :args
  ((uid :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/content/AttributionSource$Builder;" "uid" "I" uid)))
(defjava "Landroid/content/AttributionSource$Builder;" "<init>" "(Landroid/content/AttributionSource;)V" :ret
  :void :args
  ((current :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/content/AttributionSource$Builder;" "uid" "I"
      (dex-iget current "Landroid/content/AttributionSource;" "uid" "I"))
    (dex-iput-object this "Landroid/content/AttributionSource$Builder;" "packageName" "Ljava/lang/String;"
      (dex-iget-object current "Landroid/content/AttributionSource;" "packageName" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/AttributionSource$Builder;" "attributionTag" "Ljava/lang/String;"
      (dex-iget-object current "Landroid/content/AttributionSource;" "attributionTag" "Ljava/lang/String;"))))
(defjava "Landroid/content/AttributionSource$Builder;" "setPackageName"
  "(Ljava/lang/String;)Landroid/content/AttributionSource$Builder;"
  :ret :jobject
  :args ((value :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/AttributionSource$Builder;" "packageName" "Ljava/lang/String;"
      value)
    (return-from method this)))
(defjava "Landroid/content/AttributionSource$Builder;" "setAttributionTag"
  "(Ljava/lang/String;)Landroid/content/AttributionSource$Builder;"
  :ret :jobject
  :args ((value :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/AttributionSource$Builder;" "attributionTag" "Ljava/lang/String;"
      value)
    (return-from method this)))
(defjava "Landroid/content/AttributionSource$Builder;" "setPid"
  "(I)Landroid/content/AttributionSource$Builder;"
  :ret :jobject
  :args ((value :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/content/AttributionSource$Builder;" "setNext"
  "(Landroid/content/AttributionSource;)Landroid/content/AttributionSource$Builder;"
  :ret :jobject
  :args ((value :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/content/AttributionSource$Builder;" "build" "()Landroid/content/AttributionSource;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/AttributionSource;")))
        (dex-invoke-direct %new-1 "Landroid/content/AttributionSource;" "<init>"
          "(ILjava/lang/String;Ljava/lang/String;)V"
          (dex-iget this "Landroid/content/AttributionSource$Builder;" "uid" "I")
          (dex-iget-object this "Landroid/content/AttributionSource$Builder;" "packageName"
            "Ljava/lang/String;")
          (dex-iget-object this "Landroid/content/AttributionSource$Builder;" "attributionTag"
            "Ljava/lang/String;"))
        %new-1))))
(defjava-class "Landroid/content/BroadcastReceiver;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/content/BroadcastReceiver.java")
(defjava-field "Landroid/content/BroadcastReceiver;" "pendingResult"
  "Landroid/content/BroadcastReceiver$PendingResult;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/content/BroadcastReceiver;" "debugUnregister" "Z" :type :jboolean :access (:private))
(defjava "Landroid/content/BroadcastReceiver;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/BroadcastReceiver;" "onReceive"
  "(Landroid/content/Context;Landroid/content/Intent;)V"
  :ret :void
  :args ((context :jobject) (intent :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/BroadcastReceiver;" "goAsync" "()Landroid/content/BroadcastReceiver$PendingResult;"
  :ret :jobject
  :args ()
  :access (:public :final)
  (block method
    (let
      ((r (if (dex-if-nez (dex-iget-object this "Landroid/content/BroadcastReceiver;" "pendingResult" "Landroid/content/BroadcastReceiver$PendingResult;")) (dex-iget-object this "Landroid/content/BroadcastReceiver;" "pendingResult" "Landroid/content/BroadcastReceiver$PendingResult;") (let ((%new-1 (dex-new-instance "Landroid/content/BroadcastReceiver$PendingResult;"))) (dex-invoke-direct %new-1 "Landroid/content/BroadcastReceiver$PendingResult;" "<init>" "()V") %new-1))))
      (dex-iput-object this "Landroid/content/BroadcastReceiver;" "pendingResult"
        "Landroid/content/BroadcastReceiver$PendingResult;"
        0)
      (return-from method r))))
(defjava "Landroid/content/BroadcastReceiver;" "peekService"
  "(Landroid/content/Context;Landroid/content/Intent;)Landroid/os/IBinder;"
  :ret :jobject
  :args ((my-context :jobject) (service :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/BroadcastReceiver;" "setResultCode" "(I)V" :ret :void :args
  ((code :jint))
  :access (:public :final)
  (block method))
(defjava "Landroid/content/BroadcastReceiver;" "getResultCode" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/content/BroadcastReceiver;" "setResultData" "(Ljava/lang/String;)V" :ret :void :args
  ((data :jstring))
  :access (:public :final)
  (block method))
(defjava "Landroid/content/BroadcastReceiver;" "getResultData" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/content/BroadcastReceiver;" "setResultExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  :access (:public :final)
  (block method))
(defjava "Landroid/content/BroadcastReceiver;" "getResultExtras" "(Z)Landroid/os/Bundle;" :ret :jobject :args
  ((make-map :jboolean))
  :access (:public :final)
  (block method
    (return-from method
      (if
        (dex-if-nez make-map)
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
          %new-1)
        0))))
(defjava "Landroid/content/BroadcastReceiver;" "setResult" "(ILjava/lang/String;Landroid/os/Bundle;)V" :ret
  :void :args
  ((code :jint) (data :jstring) (extras :jobject))
  :access (:public :final)
  (block method))
(defjava "Landroid/content/BroadcastReceiver;" "getAbortBroadcast" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/content/BroadcastReceiver;" "abortBroadcast" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method))
(defjava "Landroid/content/BroadcastReceiver;" "clearAbortBroadcast" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method))
(defjava "Landroid/content/BroadcastReceiver;" "isOrderedBroadcast" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/content/BroadcastReceiver;" "isInitialStickyBroadcast" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/content/BroadcastReceiver;" "setOrderedHint" "(Z)V" :ret :void :args
  ((is-ordered :jboolean))
  :access (:public :final)
  (block method))
(defjava "Landroid/content/BroadcastReceiver;" "setPendingResult"
  "(Landroid/content/BroadcastReceiver$PendingResult;)V"
  :ret :void
  :args ((result :jobject))
  :access (:public :final)
  (block method
    (dex-iput-object this "Landroid/content/BroadcastReceiver;" "pendingResult"
      "Landroid/content/BroadcastReceiver$PendingResult;"
      result)))
(defjava "Landroid/content/BroadcastReceiver;" "getPendingResult"
  "()Landroid/content/BroadcastReceiver$PendingResult;"
  :ret :jobject
  :args ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/BroadcastReceiver;" "pendingResult"
        "Landroid/content/BroadcastReceiver$PendingResult;"))))
(defjava "Landroid/content/BroadcastReceiver;" "setDebugUnregister" "(Z)V" :ret :void :args
  ((debug :jboolean))
  :access (:public :final)
  (block method (dex-iput-boolean this "Landroid/content/BroadcastReceiver;" "debugUnregister" "Z" debug)))
(defjava "Landroid/content/BroadcastReceiver;" "getDebugUnregister" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/content/BroadcastReceiver;" "debugUnregister" "Z"))))
(defjava-class "Landroid/content/BroadcastReceiver$PendingResult;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/content/BroadcastReceiver.java"
  :outer "Landroid/content/BroadcastReceiver;")
(defjava-field "Landroid/content/BroadcastReceiver$PendingResult;" "code" "I" :type :jint :access (:private))
(defjava-field "Landroid/content/BroadcastReceiver$PendingResult;" "data" "Ljava/lang/String;" :type :jstring
  :access (:private))
(defjava-field "Landroid/content/BroadcastReceiver$PendingResult;" "extras" "Landroid/os/Bundle;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/content/BroadcastReceiver$PendingResult;" "abort" "Z" :type :jboolean :access
  (:private))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "setResultCode" "(I)V" :ret :void :args
  ((code :jint))
  :access (:public :final)
  (block method (dex-iput this "Landroid/content/BroadcastReceiver$PendingResult;" "code" "I" code)))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "getResultCode" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget this "Landroid/content/BroadcastReceiver$PendingResult;" "code" "I"))))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "setResultData" "(Ljava/lang/String;)V" :ret :void
  :args ((data :jstring))
  :access (:public :final)
  (block method
    (dex-iput-object this "Landroid/content/BroadcastReceiver$PendingResult;" "data" "Ljava/lang/String;" data)))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "getResultData" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/BroadcastReceiver$PendingResult;" "data" "Ljava/lang/String;"))))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "setResultExtras" "(Landroid/os/Bundle;)V" :ret
  :void :args
  ((extras :jobject))
  :access (:public :final)
  (block method
    (dex-iput-object this "Landroid/content/BroadcastReceiver$PendingResult;" "extras" "Landroid/os/Bundle;"
      extras)))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "getResultExtras" "(Z)Landroid/os/Bundle;" :ret
  :jobject :args
  ((make-map :jboolean))
  :access (:public :final)
  (block method
    (when
      (and
        (dex-if-eqz
          (dex-iget-object this "Landroid/content/BroadcastReceiver$PendingResult;" "extras"
            "Landroid/os/Bundle;"))
        (dex-if-nez make-map))
      (dex-iput-object this "Landroid/content/BroadcastReceiver$PendingResult;" "extras" "Landroid/os/Bundle;"
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
          %new-1)))
    (return-from method
      (dex-iget-object this "Landroid/content/BroadcastReceiver$PendingResult;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "setResult"
  "(ILjava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((code :jint) (data :jstring) (extras :jobject))
  :access (:public :final)
  (block method
    (dex-iput this "Landroid/content/BroadcastReceiver$PendingResult;" "code" "I" code)
    (dex-iput-object this "Landroid/content/BroadcastReceiver$PendingResult;" "data" "Ljava/lang/String;" data)
    (dex-iput-object this "Landroid/content/BroadcastReceiver$PendingResult;" "extras" "Landroid/os/Bundle;"
      extras)))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "getAbortBroadcast" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/content/BroadcastReceiver$PendingResult;" "abort" "Z"))))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "abortBroadcast" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method (dex-iput-boolean this "Landroid/content/BroadcastReceiver$PendingResult;" "abort" "Z" 1)))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "clearAbortBroadcast" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method (dex-iput-boolean this "Landroid/content/BroadcastReceiver$PendingResult;" "abort" "Z" 0)))
(defjava "Landroid/content/BroadcastReceiver$PendingResult;" "finish" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method))
(defjava-class "Landroid/content/ClipData;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/content/ClipData.java")
(defjava-field "Landroid/content/ClipData;" "description" "Landroid/content/ClipDescription;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/content/ClipData;" "items" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/content/ClipData;" "<init>"
  "(Ljava/lang/CharSequence;[Ljava/lang/String;Landroid/content/ClipData$Item;)V"
  :ret :void
  :args ((label :jobject) (mime-types :jarray) (item :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/ClipData;" "<init>"
      "(Landroid/content/ClipDescription;Landroid/content/ClipData$Item;)V"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/ClipDescription;")))
        (dex-invoke-direct %new-1 "Landroid/content/ClipDescription;" "<init>"
          "(Ljava/lang/CharSequence;[Ljava/lang/String;)V"
          label
          mime-types)
        %new-1)
      item)))
(defjava "Landroid/content/ClipData;" "<init>"
  "(Landroid/content/ClipDescription;Landroid/content/ClipData$Item;)V"
  :ret :void
  :args ((description :jobject) (item :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ClipData;" "items" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/content/ClipData;" "description" "Landroid/content/ClipDescription;"
      description)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ClipData;" "items" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      item)))
(defjava "Landroid/content/ClipData;" "<init>" "(Landroid/content/ClipData;)V" :ret :void :args
  ((other :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ClipData;" "items" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/content/ClipData;" "description" "Landroid/content/ClipDescription;"
      (dex-iget-object other "Landroid/content/ClipData;" "description" "Landroid/content/ClipDescription;"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ClipData;" "items" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      (dex-iget-object other "Landroid/content/ClipData;" "items" "Ljava/util/ArrayList;"))))
(defjava "Landroid/content/ClipData;" "newPlainText"
  "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Landroid/content/ClipData;"
  :ret :jobject
  :args ((label :jobject) (text :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-3 (dex-new-instance "Landroid/content/ClipData;")))
        (dex-invoke-direct %new-3 "Landroid/content/ClipData;" "<init>"
          "(Ljava/lang/CharSequence;[Ljava/lang/String;Landroid/content/ClipData$Item;)V"
          label
          (let
            ((%array-1 (dex-new-array "[Ljava/lang/String;" 1)))
            (dex-aput-object %array-1 0
              (dex-sget-object "Landroid/content/ClipDescription;" "MIMETYPE_TEXT_PLAIN" "Ljava/lang/String;"))
            %array-1)
          (let
            ((%new-2 (dex-new-instance "Landroid/content/ClipData$Item;")))
            (dex-invoke-direct %new-2 "Landroid/content/ClipData$Item;" "<init>" "(Ljava/lang/CharSequence;)V"
              text)
            %new-2))
        %new-3))))
(defjava "Landroid/content/ClipData;" "newHtmlText"
  "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;Ljava/lang/String;)Landroid/content/ClipData;"
  :ret :jobject
  :args ((label :jobject) (text :jobject) (html-text :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-3 (dex-new-instance "Landroid/content/ClipData;")))
        (dex-invoke-direct %new-3 "Landroid/content/ClipData;" "<init>"
          "(Ljava/lang/CharSequence;[Ljava/lang/String;Landroid/content/ClipData$Item;)V"
          label
          (let
            ((%array-1 (dex-new-array "[Ljava/lang/String;" 1)))
            (dex-aput-object %array-1 0
              (dex-sget-object "Landroid/content/ClipDescription;" "MIMETYPE_TEXT_HTML" "Ljava/lang/String;"))
            %array-1)
          (let
            ((%new-2 (dex-new-instance "Landroid/content/ClipData$Item;")))
            (dex-invoke-direct %new-2 "Landroid/content/ClipData$Item;" "<init>"
              "(Ljava/lang/CharSequence;Ljava/lang/String;)V"
              text
              html-text)
            %new-2))
        %new-3))))
(defjava "Landroid/content/ClipData;" "newIntent"
  "(Ljava/lang/CharSequence;Landroid/content/Intent;)Landroid/content/ClipData;"
  :ret :jobject
  :args ((label :jobject) (intent :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-3 (dex-new-instance "Landroid/content/ClipData;")))
        (dex-invoke-direct %new-3 "Landroid/content/ClipData;" "<init>"
          "(Ljava/lang/CharSequence;[Ljava/lang/String;Landroid/content/ClipData$Item;)V"
          label
          (let
            ((%array-1 (dex-new-array "[Ljava/lang/String;" 1)))
            (dex-aput-object %array-1 0
              (dex-sget-object "Landroid/content/ClipDescription;" "MIMETYPE_TEXT_INTENT" "Ljava/lang/String;"))
            %array-1)
          (let
            ((%new-2 (dex-new-instance "Landroid/content/ClipData$Item;")))
            (dex-invoke-direct %new-2 "Landroid/content/ClipData$Item;" "<init>" "(Landroid/content/Intent;)V"
              intent)
            %new-2))
        %new-3))))
(defjava "Landroid/content/ClipData;" "newRawUri"
  "(Ljava/lang/CharSequence;Landroid/net/Uri;)Landroid/content/ClipData;"
  :ret :jobject
  :args ((label :jobject) (uri :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-3 (dex-new-instance "Landroid/content/ClipData;")))
        (dex-invoke-direct %new-3 "Landroid/content/ClipData;" "<init>"
          "(Ljava/lang/CharSequence;[Ljava/lang/String;Landroid/content/ClipData$Item;)V"
          label
          (let
            ((%array-1 (dex-new-array "[Ljava/lang/String;" 1)))
            (dex-aput-object %array-1 0
              (dex-sget-object "Landroid/content/ClipDescription;" "MIMETYPE_TEXT_URILIST" "Ljava/lang/String;"))
            %array-1)
          (let
            ((%new-2 (dex-new-instance "Landroid/content/ClipData$Item;")))
            (dex-invoke-direct %new-2 "Landroid/content/ClipData$Item;" "<init>" "(Landroid/net/Uri;)V" uri)
            %new-2))
        %new-3))))
(defjava "Landroid/content/ClipData;" "newUri"
  "(Landroid/content/ContentResolver;Ljava/lang/CharSequence;Landroid/net/Uri;)Landroid/content/ClipData;"
  :ret :jobject
  :args ((resolver :jobject) (label :jobject) (uri :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/ClipData;" "newRawUri"
        "(Ljava/lang/CharSequence;Landroid/net/Uri;)Landroid/content/ClipData;"
        label
        uri))))
(defjava "Landroid/content/ClipData;" "getDescription" "()Landroid/content/ClipDescription;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/ClipData;" "description" "Landroid/content/ClipDescription;"))))
(defjava "Landroid/content/ClipData;" "addItem" "(Landroid/content/ClipData$Item;)V" :ret :void :args
  ((item :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ClipData;" "items" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      item)))
(defjava "Landroid/content/ClipData;" "addItem"
  "(Landroid/content/ContentResolver;Landroid/content/ClipData$Item;)V"
  :ret :void
  :args ((resolver :jobject) (item :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ClipData;" "items" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      item)))
(defjava "Landroid/content/ClipData;" "getItemCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ClipData;" "items" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/content/ClipData;" "getItemAt" "(I)Landroid/content/ClipData$Item;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/content/ClipData$Item;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/ClipData;" "items" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "get"
          "(I)Ljava/lang/Object;"
          index)))))
(defjava "Landroid/content/ClipData;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/ClipData;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/content/ClipData$Item;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/content/ClipData.java"
  :outer "Landroid/content/ClipData;")
(defjava-field "Landroid/content/ClipData$Item;" "text" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/content/ClipData$Item;" "html" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/content/ClipData$Item;" "intent" "Landroid/content/Intent;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/content/ClipData$Item;" "uri" "Landroid/net/Uri;" :type :jobject :access
  (:private :final))
(defjava "Landroid/content/ClipData$Item;" "<init>" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((text :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/ClipData$Item;" "<init>"
      "(Ljava/lang/CharSequence;Ljava/lang/String;Landroid/content/Intent;Landroid/net/Uri;)V"
      text
      0
      0
      0)))
(defjava "Landroid/content/ClipData$Item;" "<init>" "(Ljava/lang/CharSequence;Ljava/lang/String;)V" :ret :void
  :args ((text :jobject) (html-text :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/ClipData$Item;" "<init>"
      "(Ljava/lang/CharSequence;Ljava/lang/String;Landroid/content/Intent;Landroid/net/Uri;)V"
      text
      html-text
      0
      0)))
(defjava "Landroid/content/ClipData$Item;" "<init>" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/ClipData$Item;" "<init>"
      "(Ljava/lang/CharSequence;Ljava/lang/String;Landroid/content/Intent;Landroid/net/Uri;)V"
      0
      0
      intent
      0)))
(defjava "Landroid/content/ClipData$Item;" "<init>" "(Landroid/net/Uri;)V" :ret :void :args
  ((uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/ClipData$Item;" "<init>"
      "(Ljava/lang/CharSequence;Ljava/lang/String;Landroid/content/Intent;Landroid/net/Uri;)V"
      0
      0
      0
      uri)))
(defjava "Landroid/content/ClipData$Item;" "<init>"
  "(Ljava/lang/CharSequence;Landroid/content/Intent;Landroid/net/Uri;)V"
  :ret :void
  :args ((text :jobject) (intent :jobject) (uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/ClipData$Item;" "<init>"
      "(Ljava/lang/CharSequence;Ljava/lang/String;Landroid/content/Intent;Landroid/net/Uri;)V"
      text
      0
      intent
      uri)))
(defjava "Landroid/content/ClipData$Item;" "<init>"
  "(Ljava/lang/CharSequence;Ljava/lang/String;Landroid/content/Intent;Landroid/net/Uri;)V"
  :ret :void
  :args ((text :jobject) (html-text :jstring) (intent :jobject) (uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ClipData$Item;" "text" "Ljava/lang/CharSequence;" text)
    (dex-iput-object this "Landroid/content/ClipData$Item;" "html" "Ljava/lang/String;" html-text)
    (dex-iput-object this "Landroid/content/ClipData$Item;" "intent" "Landroid/content/Intent;" intent)
    (dex-iput-object this "Landroid/content/ClipData$Item;" "uri" "Landroid/net/Uri;" uri)))
(defjava "Landroid/content/ClipData$Item;" "getText" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/ClipData$Item;" "text" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/content/ClipData$Item;" "getHtmlText" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/ClipData$Item;" "html" "Ljava/lang/String;"))))
(defjava "Landroid/content/ClipData$Item;" "getIntent" "()Landroid/content/Intent;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/ClipData$Item;" "intent" "Landroid/content/Intent;"))))
(defjava "Landroid/content/ClipData$Item;" "getUri" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/ClipData$Item;" "uri" "Landroid/net/Uri;"))))
(defjava "Landroid/content/ClipData$Item;" "getTextLinks" "()Landroid/view/textclassifier/TextLinks;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/ClipData$Item;" "coerceToText" "(Landroid/content/Context;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/content/ClipData$Item;" "text" "Ljava/lang/CharSequence;"))
        (dex-iget-object this "Landroid/content/ClipData$Item;" "text" "Ljava/lang/CharSequence;")
        (if
          (dex-if-nez (dex-iget-object this "Landroid/content/ClipData$Item;" "uri" "Landroid/net/Uri;"))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/ClipData$Item;" "uri" "Landroid/net/Uri;")
            "Landroid/net/Uri;"
            "toString"
            "()Ljava/lang/String;")
          (if
            (dex-if-nez
              (dex-iget-object this "Landroid/content/ClipData$Item;" "intent" "Landroid/content/Intent;"))
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/ClipData$Item;" "intent" "Landroid/content/Intent;")
              "Landroid/content/Intent;"
              "toUri"
              "(I)Ljava/lang/String;"
              0)
            (dex-const-string "")))))))
(defjava "Landroid/content/ClipData$Item;" "coerceToStyledText"
  "(Landroid/content/Context;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ClipData$Item;" "coerceToText"
        "(Landroid/content/Context;)Ljava/lang/CharSequence;"
        context))))
(defjava "Landroid/content/ClipData$Item;" "coerceToHtmlText" "(Landroid/content/Context;)Ljava/lang/String;"
  :ret :jstring
  :args ((context :jobject))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-iget-object this "Landroid/content/ClipData$Item;" "html" "Ljava/lang/String;"))
        (dex-iget-object this "Landroid/content/ClipData$Item;" "html" "Ljava/lang/String;")
        (dex-invoke-static "Ljava/lang/String;" "valueOf" "(Ljava/lang/Object;)Ljava/lang/String;"
          (dex-invoke-virtual this "Landroid/content/ClipData$Item;" "coerceToText"
            "(Landroid/content/Context;)Ljava/lang/CharSequence;"
            context))))))
(defjava-class "Landroid/content/ClipDescription;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/content/ClipDescription.java")
(defjava-field "Landroid/content/ClipDescription;" "MIMETYPE_TEXT_PLAIN" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "text/plain"))
(defjava-field "Landroid/content/ClipDescription;" "MIMETYPE_TEXT_HTML" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "text/html"))
(defjava-field "Landroid/content/ClipDescription;" "MIMETYPE_TEXT_URILIST" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "text/uri-list"))
(defjava-field "Landroid/content/ClipDescription;" "MIMETYPE_TEXT_INTENT" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "text/vnd.android.intent"))
(defjava-field "Landroid/content/ClipDescription;" "MIMETYPE_UNKNOWN" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "application/octet-stream"))
(defjava-field "Landroid/content/ClipDescription;" "label" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/content/ClipDescription;" "mimeTypes" "[Ljava/lang/String;" :type :jarray :access
  (:private :final))
(defjava-field "Landroid/content/ClipDescription;" "CLASSIFICATION_NOT_COMPLETE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/ClipDescription;" "CLASSIFICATION_NOT_PERFORMED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/ClipDescription;" "CLASSIFICATION_COMPLETE" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava "Landroid/content/ClipDescription;" "<init>" "(Ljava/lang/CharSequence;[Ljava/lang/String;)V" :ret
  :void :args
  ((label :jobject) (mime-types :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ClipDescription;" "label" "Ljava/lang/CharSequence;" label)
    (dex-iput-object this "Landroid/content/ClipDescription;" "mimeTypes" "[Ljava/lang/String;" mime-types)))
(defjava "Landroid/content/ClipDescription;" "<init>" "(Landroid/content/ClipDescription;)V" :ret :void :args
  ((o :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ClipDescription;" "label" "Ljava/lang/CharSequence;"
      (dex-iget-object o "Landroid/content/ClipDescription;" "label" "Ljava/lang/CharSequence;"))
    (dex-iput-object this "Landroid/content/ClipDescription;" "mimeTypes" "[Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/ClipDescription;" "mimeTypes" "[Ljava/lang/String;"))))
(defjava "Landroid/content/ClipDescription;" "getLabel" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/ClipDescription;" "label" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/content/ClipDescription;" "getMimeTypeCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-array-length
        (dex-iget-object this "Landroid/content/ClipDescription;" "mimeTypes" "[Ljava/lang/String;")))))
(defjava "Landroid/content/ClipDescription;" "getMimeType" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget-object
        (dex-iget-object this "Landroid/content/ClipDescription;" "mimeTypes" "[Ljava/lang/String;")
        index))))
(defjava "Landroid/content/ClipDescription;" "hasMimeType" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((mime-type :jstring))
  :access (:public)
  (block method
    (let
      ((%array-3 (dex-iget-object this "Landroid/content/ClipDescription;" "mimeTypes" "[Ljava/lang/String;"))
        (%i-4 0)
        (m 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq m (dex-aget-object %array-3 %i-4))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-static "Landroid/content/ClipDescription;" "compareMimeTypes"
                  "(Ljava/lang/String;Ljava/lang/String;)Z"
                  m
                  mime-type))
              (return-from method 1)))
          (setq %i-4 (dex-add-int %i-4 1)))))
    (return-from method 0)))
(defjava "Landroid/content/ClipDescription;" "compareMimeTypes" "(Ljava/lang/String;Ljava/lang/String;)Z" :ret
  :jboolean :args
  ((concrete-type :jstring) (desired-type :jstring))
  :access (:public :static)
  (block method
    (when
      (or
        (dex-if-nez
          (dex-invoke-virtual desired-type "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
            (dex-const-string "*/*")))
        (dex-if-nez
          (dex-invoke-virtual concrete-type "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z" desired-type)))
      (return-from method 1))
    (return-from method
      (b2i
        (and
          (dex-if-nez
            (dex-invoke-virtual desired-type "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "/*")))
          (dex-if-nez
            (dex-invoke-virtual concrete-type "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
              (dex-invoke-virtual desired-type "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0
                (dex-sub-int (dex-invoke-virtual desired-type "Ljava/lang/String;" "length" "()I") 1)))))))))
(defjava "Landroid/content/ClipDescription;" "getExtras" "()Landroid/os/PersistableBundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/ClipDescription;" "setExtras" "(Landroid/os/PersistableBundle;)V" :ret :void :args
  ((extras :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/content/ClipDescription;" "getTimestamp" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/content/ClipDescription;" "isStyledText" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/ClipDescription;" "getClassificationStatus" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/content/ClipDescription;" "CLASSIFICATION_NOT_PERFORMED" "I"))))
(defjava "Landroid/content/ClipDescription;" "getConfidenceScore" "(Ljava/lang/String;)F" :ret :jfloat :args
  ((entity :jstring))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Classification not complete"))
        %new-1))))
(defjava "Landroid/content/ClipDescription;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/ClipDescription;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/content/ClipboardManager;" :super "Landroid/text/ClipboardManager;" :access
  (:public)
  :source "android/content/ClipboardManager.java")
(defjava-field "Landroid/content/ClipboardManager;" "primary" "Landroid/content/ClipData;" :type :jobject
  :access (:private))
(defjava-field "Landroid/content/ClipboardManager;" "listeners" "Ljava/util/concurrent/CopyOnWriteArrayList;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/content/ClipboardManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/ClipboardManager;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ClipboardManager;" "listeners"
      "Ljava/util/concurrent/CopyOnWriteArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/concurrent/CopyOnWriteArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/concurrent/CopyOnWriteArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/ClipboardManager;" "setPrimaryClip" "(Landroid/content/ClipData;)V" :ret :void :args
  ((clip :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/ClipboardManager;" "primary" "Landroid/content/ClipData;" clip)
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/content/ClipboardManager;" "listeners" "Ljava/util/concurrent/CopyOnWriteArrayList;") "Ljava/util/concurrent/CopyOnWriteArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (l 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq l (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-interface l "Landroid/content/ClipboardManager$OnPrimaryClipChangedListener;"
              "onPrimaryClipChanged"
              "()V")))))))
(defjava "Landroid/content/ClipboardManager;" "clearPrimaryClip" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/ClipboardManager;" "setPrimaryClip"
      "(Landroid/content/ClipData;)V"
      0)))
(defjava "Landroid/content/ClipboardManager;" "getPrimaryClip" "()Landroid/content/ClipData;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/ClipboardManager;" "primary" "Landroid/content/ClipData;"))))
(defjava "Landroid/content/ClipboardManager;" "getPrimaryClipDescription" "()Landroid/content/ClipDescription;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/content/ClipboardManager;" "primary" "Landroid/content/ClipData;"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/ClipboardManager;" "primary" "Landroid/content/ClipData;")
          "Landroid/content/ClipData;"
          "getDescription"
          "()Landroid/content/ClipDescription;")
        0))))
(defjava "Landroid/content/ClipboardManager;" "hasPrimaryClip" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-iget-object this "Landroid/content/ClipboardManager;" "primary" "Landroid/content/ClipData;"))))))
(defjava "Landroid/content/ClipboardManager;" "addPrimaryClipChangedListener"
  "(Landroid/content/ClipboardManager$OnPrimaryClipChangedListener;)V"
  :ret :void
  :args ((what :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ClipboardManager;" "listeners"
        "Ljava/util/concurrent/CopyOnWriteArrayList;")
      "Ljava/util/concurrent/CopyOnWriteArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      what)))
(defjava "Landroid/content/ClipboardManager;" "removePrimaryClipChangedListener"
  "(Landroid/content/ClipboardManager$OnPrimaryClipChangedListener;)V"
  :ret :void
  :args ((what :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ClipboardManager;" "listeners"
        "Ljava/util/concurrent/CopyOnWriteArrayList;")
      "Ljava/util/concurrent/CopyOnWriteArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      what)))
(defjava "Landroid/content/ClipboardManager;" "getText" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-nez
            (dex-iget-object this "Landroid/content/ClipboardManager;" "primary" "Landroid/content/ClipData;"))
          (dex-if-gtz
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/ClipboardManager;" "primary" "Landroid/content/ClipData;")
              "Landroid/content/ClipData;"
              "getItemCount"
              "()I")))
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/ClipboardManager;" "primary" "Landroid/content/ClipData;")
            "Landroid/content/ClipData;"
            "getItemAt"
            "(I)Landroid/content/ClipData$Item;"
            0)
          "Landroid/content/ClipData$Item;"
          "getText"
          "()Ljava/lang/CharSequence;")
        0))))
(defjava "Landroid/content/ClipboardManager;" "setText" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((text :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/ClipboardManager;" "setPrimaryClip"
      "(Landroid/content/ClipData;)V"
      (dex-invoke-static "Landroid/content/ClipData;" "newPlainText"
        "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Landroid/content/ClipData;"
        0
        text))))
(defjava "Landroid/content/ClipboardManager;" "hasText" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-invoke-virtual this "Landroid/content/ClipboardManager;" "getText" "()Ljava/lang/CharSequence;"))))))
(defjava-class "Landroid/content/ClipboardManager$OnPrimaryClipChangedListener;" :super "Ljava/lang/Object;"
  :access (:public :static :abstract :interface)
  :source "android/content/ClipboardManager.java"
  :outer "Landroid/content/ClipboardManager;")
(defjava "Landroid/content/ClipboardManager$OnPrimaryClipChangedListener;" "onPrimaryClipChanged" "()V" :ret
  :void :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/content/ComponentCallbacks;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/content/ComponentCallbacks.java")
(defjava "Landroid/content/ComponentCallbacks;" "onConfigurationChanged"
  "(Landroid/content/res/Configuration;)V"
  :ret :void
  :args ((new-config :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/ComponentCallbacks;" "onLowMemory" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/content/ComponentCallbacks2;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/content/ComponentCallbacks;")
  :access (:public :abstract :interface)
  :source "android/content/ComponentCallbacks2.java")
(defjava-field "Landroid/content/ComponentCallbacks2;" "TRIM_MEMORY_COMPLETE" "I" :type :jint :access
  (:public :static :final)
  :value 80)
(defjava-field "Landroid/content/ComponentCallbacks2;" "TRIM_MEMORY_MODERATE" "I" :type :jint :access
  (:public :static :final)
  :value 60)
(defjava-field "Landroid/content/ComponentCallbacks2;" "TRIM_MEMORY_BACKGROUND" "I" :type :jint :access
  (:public :static :final)
  :value 40)
(defjava-field "Landroid/content/ComponentCallbacks2;" "TRIM_MEMORY_UI_HIDDEN" "I" :type :jint :access
  (:public :static :final)
  :value 20)
(defjava-field "Landroid/content/ComponentCallbacks2;" "TRIM_MEMORY_RUNNING_CRITICAL" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/content/ComponentCallbacks2;" "TRIM_MEMORY_RUNNING_LOW" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/content/ComponentCallbacks2;" "TRIM_MEMORY_RUNNING_MODERATE" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava "Landroid/content/ComponentCallbacks2;" "onTrimMemory" "(I)V" :ret :void :args
  ((level :jint))
  :access (:public :abstract))
(defjava-class "Landroid/content/ComponentName;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;" "Ljava/lang/Cloneable;" "Ljava/lang/Comparable;")
  :access (:public :final)
  :source "android/content/ComponentName.java")
(defjava-field "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/content/ComponentName;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/content/ComponentName;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((pkg :jstring) (cls :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz pkg)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "package name is null"))
          %new-1)))
    (when
      (dex-if-eqz cls)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "class name is null"))
          %new-2)))
    (dex-iput-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;" pkg)
    (dex-iput-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;" cls)))
(defjava "Landroid/content/ComponentName;" "<init>" "(Landroid/content/Context;Ljava/lang/String;)V" :ret :void
  :args ((pkg :jobject) (cls :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/ComponentName;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-invoke-virtual pkg "Landroid/content/Context;" "getPackageName" "()Ljava/lang/String;")
      cls)))
(defjava "Landroid/content/ComponentName;" "<init>" "(Landroid/content/Context;Ljava/lang/Class;)V" :ret :void
  :args ((pkg :jobject) (cls :jclass))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/ComponentName;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-invoke-virtual pkg "Landroid/content/Context;" "getPackageName" "()Ljava/lang/String;")
      (dex-invoke-virtual cls "Ljava/lang/Class;" "getName" "()Ljava/lang/String;"))))
(defjava "Landroid/content/ComponentName;" "createRelative"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/ComponentName;"
  :ret :jobject
  :args ((pkg :jstring) (cls :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/content/ComponentName;")))
        (dex-invoke-direct %new-2 "Landroid/content/ComponentName;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;)V"
          pkg
          (if
            (dex-if-nez
              (dex-invoke-virtual cls "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                (dex-const-string ".")))
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                pkg)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                cls)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            cls))
        %new-2))))
(defjava "Landroid/content/ComponentName;" "createRelative"
  "(Landroid/content/Context;Ljava/lang/String;)Landroid/content/ComponentName;"
  :ret :jobject
  :args ((pkg :jobject) (cls :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/ComponentName;" "createRelative"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/ComponentName;"
        (dex-invoke-virtual pkg "Landroid/content/Context;" "getPackageName" "()Ljava/lang/String;")
        cls))))
(defjava "Landroid/content/ComponentName;" "getPackageName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;"))))
(defjava "Landroid/content/ComponentName;" "getClassName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;"))))
(defjava "Landroid/content/ComponentName;" "getShortClassName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "startsWith"
            "(Ljava/lang/String;)Z"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "."))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "substring"
          "(I)Ljava/lang/String;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "length"
            "()I"))
        (dex-iget-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;")))))
(defjava "Landroid/content/ComponentName;" "flattenToString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "/"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/content/ComponentName;" "flattenToShortString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "/"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual this "Landroid/content/ComponentName;" "getShortClassName" "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/content/ComponentName;" "toShortString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "{"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual this "Landroid/content/ComponentName;" "flattenToShortString"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/content/ComponentName;" "unflattenFromString"
  "(Ljava/lang/String;)Landroid/content/ComponentName;"
  :ret :jobject
  :args ((str :jstring))
  :access (:public :static)
  (block method
    (let
      ((sep (dex-invoke-virtual str "Ljava/lang/String;" "indexOf" "(I)I" 47)))
      (when
        (or
          (dex-if-ltz sep)
          (dex-if-ge (dex-add-int sep 1) (dex-invoke-virtual str "Ljava/lang/String;" "length" "()I")))
        (return-from method 0))
      (let
        ((p (dex-invoke-virtual str "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 sep)))
        (let
          ((c (dex-invoke-virtual str "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" (dex-add-int sep 1))))
          (return-from method
            (let
              ((%new-2 (dex-new-instance "Landroid/content/ComponentName;")))
              (dex-invoke-direct %new-2 "Landroid/content/ComponentName;" "<init>"
                "(Ljava/lang/String;Ljava/lang/String;)V"
                p
                (if
                  (dex-if-nez
                    (dex-invoke-virtual c "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                      (dex-const-string ".")))
                  (let
                    ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      p)
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      c)
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;"))
                  c))
              %new-2)))))))
(defjava "Landroid/content/ComponentName;" "clone" "()Landroid/content/ComponentName;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/ComponentName;")))
        (dex-invoke-direct %new-1 "Landroid/content/ComponentName;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;)V"
          (dex-iget-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;")
          (dex-iget-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;"))
        %new-1))))
(defjava "Landroid/content/ComponentName;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((c 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (let
                ((%object-1 o))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/content/ComponentName;"))
                  (progn (setq c (dex-check-cast "Landroid/content/ComponentName;" %object-1)) t)))
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-iget-object c "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  (dex-iget-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;"))))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object c "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;")))))))))
(defjava "Landroid/content/ComponentName;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "hashCode"
          "()I")
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "hashCode"
          "()I")))))
(defjava "Landroid/content/ComponentName;" "compareTo" "(Landroid/content/ComponentName;)I" :ret :jint :args
  ((that :jobject))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual (dex-iget-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;") "Ljava/lang/String;" "compareTo" "(Ljava/lang/String;)I" (dex-iget-object that "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;"))))
      (return-from method
        (if
          (dex-if-nez v)
          v
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "compareTo"
            "(Ljava/lang/String;)I"
            (dex-iget-object that "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;")))))))
(defjava "Landroid/content/ComponentName;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "ComponentInfo{"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "/"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/content/ComponentName;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/ComponentName;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual out "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/content/ComponentName;" "pkg" "Ljava/lang/String;"))
    (dex-invoke-virtual out "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/content/ComponentName;" "cls" "Ljava/lang/String;"))))
(defjava "Landroid/content/ComponentName;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/content/ComponentName;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/ComponentName$1;")))
        (dex-invoke-direct %new-1 "Landroid/content/ComponentName$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/content/ComponentName$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/content/ComponentName.java")
(defjava "Landroid/content/ComponentName$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/ComponentName$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/content/ComponentName;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/ComponentName;")))
        (dex-invoke-direct %new-1 "Landroid/content/ComponentName;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;)V"
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))
        %new-1))))
(defjava "Landroid/content/ComponentName$1;" "newArray" "(I)[Landroid/content/ComponentName;" :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/content/ComponentName;" size))))
(defjava-class "Landroid/content/ContentProvider;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/content/ComponentCallbacks2;")
  :access (:public :abstract)
  :source "android/content/ContentProvider.java")
(defjava-field "Landroid/content/ContentProvider;" "context" "Landroid/content/Context;" :type :jobject :access
  (:private))
(defjava-field "Landroid/content/ContentProvider;" "authority" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/content/ContentProvider;" "readPermission" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/content/ContentProvider;" "writePermission" "Ljava/lang/String;" :type :jstring
  :access (:private))
(defjava-field "Landroid/content/ContentProvider;" "exported" "Z" :type :jboolean :access (:private))
(defjava "Landroid/content/ContentProvider;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/ContentProvider;" "attachInfo"
  "(Landroid/content/Context;Landroid/content/pm/ProviderInfo;)V"
  :ret :void
  :args ((context :jobject) (info :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/content/ContentProvider;" "context" "Landroid/content/Context;"))
      (return-from method))
    (dex-iput-object this "Landroid/content/ContentProvider;" "context" "Landroid/content/Context;" context)
    (when
      (dex-if-nez info)
      (progn
        (dex-iput-object this "Landroid/content/ContentProvider;" "authority" "Ljava/lang/String;"
          (dex-iget-object info "Landroid/content/pm/ProviderInfo;" "authority" "Ljava/lang/String;"))
        (dex-iput-object this "Landroid/content/ContentProvider;" "readPermission" "Ljava/lang/String;"
          (dex-iget-object info "Landroid/content/pm/ProviderInfo;" "readPermission" "Ljava/lang/String;"))
        (dex-iput-object this "Landroid/content/ContentProvider;" "writePermission" "Ljava/lang/String;"
          (dex-iget-object info "Landroid/content/pm/ProviderInfo;" "writePermission" "Ljava/lang/String;"))
        (dex-iput-boolean this "Landroid/content/ContentProvider;" "exported" "Z"
          (dex-iget-boolean info "Landroid/content/pm/ComponentInfo;" "exported" "Z"))))
    (dex-invoke-virtual this "Landroid/content/ContentProvider;" "onCreate" "()Z")))
(defjava "Landroid/content/ContentProvider;" "getContext" "()Landroid/content/Context;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/ContentProvider;" "context" "Landroid/content/Context;"))))
(defjava "Landroid/content/ContentProvider;" "requireContext" "()Landroid/content/Context;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Landroid/content/ContentProvider;" "context" "Landroid/content/Context;"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Cannot find context from the provider."))
          %new-1)))
    (return-from method
      (dex-iget-object this "Landroid/content/ContentProvider;" "context" "Landroid/content/Context;"))))
(defjava "Landroid/content/ContentProvider;" "getCallingPackage" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/content/ContentProvider;" "context" "Landroid/content/Context;"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/ContentProvider;" "context" "Landroid/content/Context;")
          "Landroid/content/Context;"
          "getPackageName"
          "()Ljava/lang/String;")
        0))))
(defjava "Landroid/content/ContentProvider;" "getCallingPackageUnchecked" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentProvider;" "getCallingPackage" "()Ljava/lang/String;"))))
(defjava "Landroid/content/ContentProvider;" "getCallingAttributionTag" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/content/ContentProvider;" "setReadPermission" "(Ljava/lang/String;)V" :ret :void :args
  ((permission :jstring))
  :access (:protected :final)
  (block method
    (dex-iput-object this "Landroid/content/ContentProvider;" "readPermission" "Ljava/lang/String;" permission)))
(defjava "Landroid/content/ContentProvider;" "getReadPermission" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/ContentProvider;" "readPermission" "Ljava/lang/String;"))))
(defjava "Landroid/content/ContentProvider;" "setWritePermission" "(Ljava/lang/String;)V" :ret :void :args
  ((permission :jstring))
  :access (:protected :final)
  (block method
    (dex-iput-object this "Landroid/content/ContentProvider;" "writePermission" "Ljava/lang/String;" permission)))
(defjava "Landroid/content/ContentProvider;" "getWritePermission" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/ContentProvider;" "writePermission" "Ljava/lang/String;"))))
(defjava "Landroid/content/ContentProvider;" "setAuthorities" "(Ljava/lang/String;)V" :ret :void :args
  ((authorities :jstring))
  :access (:protected :final)
  (block method
    (dex-iput-object this "Landroid/content/ContentProvider;" "authority" "Ljava/lang/String;" authorities)))
(defjava "Landroid/content/ContentProvider;" "getAuthority" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/ContentProvider;" "authority" "Ljava/lang/String;"))))
(defjava "Landroid/content/ContentProvider;" "onCreate" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/ContentProvider;" "onConfigurationChanged" "(Landroid/content/res/Configuration;)V"
  :ret :void
  :args ((new-config :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/content/ContentProvider;" "onLowMemory" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/content/ContentProvider;" "onTrimMemory" "(I)V" :ret :void :args
  ((level :jint))
  :access (:public)
  (block method))
(defjava "Landroid/content/ContentProvider;" "query"
  "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((uri :jobject)
          (projection :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (sort-order :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/ContentProvider;" "query"
  "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((uri :jobject)
          (projection :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (sort-order :jstring)
          (cancellation-signal :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentProvider;" "query"
        "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
        uri
        projection
        selection
        selection-args
        sort-order))))
(defjava "Landroid/content/ContentProvider;" "query"
  "(Landroid/net/Uri;[Ljava/lang/String;Landroid/os/Bundle;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((uri :jobject) (projection :jarray) (query-args :jobject) (cancellation-signal :jobject))
  :access (:public)
  (block method
    (let
      ((selection (if (dex-if-nez query-args) (dex-invoke-virtual query-args "Landroid/os/Bundle;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/content/ContentResolver;" "QUERY_ARG_SQL_SELECTION" "Ljava/lang/String;")) 0)))
      (let
        ((args (if (dex-if-nez query-args) (dex-invoke-virtual query-args "Landroid/os/Bundle;" "getStringArray" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-sget-object "Landroid/content/ContentResolver;" "QUERY_ARG_SQL_SELECTION_ARGS" "Ljava/lang/String;")) 0)))
        (let
          ((sort (if (dex-if-nez query-args) (dex-invoke-virtual query-args "Landroid/os/Bundle;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/content/ContentResolver;" "QUERY_ARG_SQL_SORT_ORDER" "Ljava/lang/String;")) 0)))
          (return-from method
            (dex-invoke-virtual this "Landroid/content/ContentProvider;" "query"
              "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
              uri
              projection
              selection
              args
              sort
              cancellation-signal)))))))
(defjava "Landroid/content/ContentProvider;" "getType" "(Landroid/net/Uri;)Ljava/lang/String;" :ret :jstring
  :args ((uri :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/ContentProvider;" "getTypeAnonymous" "(Landroid/net/Uri;)Ljava/lang/String;" :ret
  :jstring :args
  ((uri :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentProvider;" "getType"
        "(Landroid/net/Uri;)Ljava/lang/String;"
        uri))))
(defjava "Landroid/content/ContentProvider;" "canonicalize" "(Landroid/net/Uri;)Landroid/net/Uri;" :ret
  :jobject :args
  ((url :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/ContentProvider;" "uncanonicalize" "(Landroid/net/Uri;)Landroid/net/Uri;" :ret
  :jobject :args
  ((url :jobject))
  :access (:public)
  (block method (return-from method url)))
(defjava "Landroid/content/ContentProvider;" "refresh"
  "(Landroid/net/Uri;Landroid/os/Bundle;Landroid/os/CancellationSignal;)Z"
  :ret :jboolean
  :args ((uri :jobject) (extras :jobject) (cancellation-signal :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/ContentProvider;" "insert"
  "(Landroid/net/Uri;Landroid/content/ContentValues;)Landroid/net/Uri;"
  :ret :jobject
  :args ((uri :jobject) (values :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/ContentProvider;" "insert"
  "(Landroid/net/Uri;Landroid/content/ContentValues;Landroid/os/Bundle;)Landroid/net/Uri;"
  :ret :jobject
  :args ((uri :jobject) (values :jobject) (extras :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentProvider;" "insert"
        "(Landroid/net/Uri;Landroid/content/ContentValues;)Landroid/net/Uri;"
        uri
        values))))
(defjava "Landroid/content/ContentProvider;" "bulkInsert"
  "(Landroid/net/Uri;[Landroid/content/ContentValues;)I"
  :ret :jint
  :args ((uri :jobject) (values :jarray))
  :access (:public)
  (block method
    (let
      ((n 0))
      (let
        ((%array-4 values) (%i-5 0) (v 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-1))
            (setq v (dex-aget-object %array-4 %i-5))
            (block continue-2
              (when
                (dex-if-nez
                  (dex-invoke-virtual this "Landroid/content/ContentProvider;" "insert"
                    "(Landroid/net/Uri;Landroid/content/ContentValues;)Landroid/net/Uri;"
                    uri
                    v))
                (setq n (dex-add-int n 1))))
            (setq %i-5 (dex-add-int %i-5 1)))))
      (return-from method n))))
(defjava "Landroid/content/ContentProvider;" "delete"
  "(Landroid/net/Uri;Ljava/lang/String;[Ljava/lang/String;)I"
  :ret :jint
  :args ((uri :jobject) (selection :jstring) (selection-args :jarray))
  :access (:public :abstract))
(defjava "Landroid/content/ContentProvider;" "delete" "(Landroid/net/Uri;Landroid/os/Bundle;)I" :ret :jint
  :args ((uri :jobject) (extras :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentProvider;" "delete"
        "(Landroid/net/Uri;Ljava/lang/String;[Ljava/lang/String;)I"
        uri
        (if
          (dex-if-nez extras)
          (dex-invoke-virtual extras "Landroid/os/Bundle;" "getString" "(Ljava/lang/String;)Ljava/lang/String;"
            (dex-sget-object "Landroid/content/ContentResolver;" "QUERY_ARG_SQL_SELECTION" "Ljava/lang/String;"))
          0)
        0))))
(defjava "Landroid/content/ContentProvider;" "update"
  "(Landroid/net/Uri;Landroid/content/ContentValues;Ljava/lang/String;[Ljava/lang/String;)I"
  :ret :jint
  :args ((uri :jobject) (values :jobject) (selection :jstring) (selection-args :jarray))
  :access (:public :abstract))
(defjava "Landroid/content/ContentProvider;" "update"
  "(Landroid/net/Uri;Landroid/content/ContentValues;Landroid/os/Bundle;)I"
  :ret :jint
  :args ((uri :jobject) (values :jobject) (extras :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentProvider;" "update"
        "(Landroid/net/Uri;Landroid/content/ContentValues;Ljava/lang/String;[Ljava/lang/String;)I"
        uri
        values
        (if
          (dex-if-nez extras)
          (dex-invoke-virtual extras "Landroid/os/Bundle;" "getString" "(Ljava/lang/String;)Ljava/lang/String;"
            (dex-sget-object "Landroid/content/ContentResolver;" "QUERY_ARG_SQL_SELECTION" "Ljava/lang/String;"))
          0)
        0))))
(defjava "Landroid/content/ContentProvider;" "openFile"
  "(Landroid/net/Uri;Ljava/lang/String;)Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ((uri :jobject) (mode :jstring))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/io/FileNotFoundException;")))
        (dex-invoke-direct %new-2 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "No files supported by provider at "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
              uri)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/content/ContentProvider;" "openFile"
  "(Landroid/net/Uri;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ((uri :jobject) (mode :jstring) (signal :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentProvider;" "openFile"
        "(Landroid/net/Uri;Ljava/lang/String;)Landroid/os/ParcelFileDescriptor;"
        uri
        mode))))
(defjava "Landroid/content/ContentProvider;" "openAssetFile"
  "(Landroid/net/Uri;Ljava/lang/String;)Landroid/content/res/AssetFileDescriptor;"
  :ret :jobject
  :args ((uri :jobject) (mode :jstring))
  :access (:public)
  (block method
    (let
      ((fd (dex-invoke-virtual this "Landroid/content/ContentProvider;" "openFile" "(Landroid/net/Uri;Ljava/lang/String;)Landroid/os/ParcelFileDescriptor;" uri mode)))
      (return-from method
        (if
          (dex-if-nez fd)
          (let
            ((%new-1 (dex-new-instance "Landroid/content/res/AssetFileDescriptor;")))
            (dex-invoke-direct %new-1 "Landroid/content/res/AssetFileDescriptor;" "<init>"
              "(Landroid/os/ParcelFileDescriptor;JJ)V"
              fd
              (dex-int-to-long 0)
              (dex-int-to-long -1))
            %new-1)
          0)))))
(defjava "Landroid/content/ContentProvider;" "openAssetFile"
  "(Landroid/net/Uri;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/content/res/AssetFileDescriptor;"
  :ret :jobject
  :args ((uri :jobject) (mode :jstring) (signal :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentProvider;" "openAssetFile"
        "(Landroid/net/Uri;Ljava/lang/String;)Landroid/content/res/AssetFileDescriptor;"
        uri
        mode))))
(defjava "Landroid/content/ContentProvider;" "getStreamTypes"
  "(Landroid/net/Uri;Ljava/lang/String;)[Ljava/lang/String;"
  :ret :jarray
  :args ((uri :jobject) (mime-type-filter :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/ContentProvider;" "openTypedAssetFile"
  "(Landroid/net/Uri;Ljava/lang/String;Landroid/os/Bundle;)Landroid/content/res/AssetFileDescriptor;"
  :ret :jobject
  :args ((uri :jobject) (mime-type-filter :jstring) (opts :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentProvider;" "openAssetFile"
        "(Landroid/net/Uri;Ljava/lang/String;)Landroid/content/res/AssetFileDescriptor;"
        uri
        (dex-const-string "r")))))
(defjava "Landroid/content/ContentProvider;" "call"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
  :ret :jobject
  :args ((method :jstring) (arg :jstring) (extras :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/ContentProvider;" "call"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
  :ret :jobject
  :args ((authority :jstring) (method :jstring) (arg :jstring) (extras :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentProvider;" "call"
        "(Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
        method
        arg
        extras))))
(defjava "Landroid/content/ContentProvider;" "shutdown" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/content/ContentProvider;" "applyBatch"
  "(Ljava/util/ArrayList;)[Landroid/content/ContentProviderResult;"
  :ret :jarray
  :args ((operations :jobject))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/content/ContentProviderResult;" 0))))
(defjava "Landroid/content/ContentProvider;" "isTemporary" "()Z" :ret :jboolean :args
  ()
  :access (:protected)
  (block method (return-from method 0)))
(defjava-class "Landroid/content/ContentProviderClient;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/AutoCloseable;")
  :access (:public)
  :source "android/content/ContentProviderClient.java")
(defjava-field "Landroid/content/ContentProviderClient;" "provider" "Landroid/content/ContentProvider;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/content/ContentProviderClient;" "<init>" "(Landroid/content/ContentProvider;)V" :ret :void
  :args ((provider :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ContentProviderClient;" "provider"
      "Landroid/content/ContentProvider;"
      provider)))
(defjava "Landroid/content/ContentProviderClient;" "getLocalContentProvider"
  "()Landroid/content/ContentProvider;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/ContentProviderClient;" "provider"
        "Landroid/content/ContentProvider;"))))
(defjava "Landroid/content/ContentProviderClient;" "query"
  "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((url :jobject)
          (projection :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (sort-order :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentProviderClient;" "provider"
          "Landroid/content/ContentProvider;")
        "Landroid/content/ContentProvider;"
        "query"
        "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
        url
        projection
        selection
        selection-args
        sort-order))))
(defjava "Landroid/content/ContentProviderClient;" "query"
  "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((url :jobject)
          (projection :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (sort-order :jstring)
          (cancellation-signal :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentProviderClient;" "provider"
          "Landroid/content/ContentProvider;")
        "Landroid/content/ContentProvider;"
        "query"
        "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
        url
        projection
        selection
        selection-args
        sort-order
        cancellation-signal))))
(defjava "Landroid/content/ContentProviderClient;" "insert"
  "(Landroid/net/Uri;Landroid/content/ContentValues;)Landroid/net/Uri;"
  :ret :jobject
  :args ((url :jobject) (initial-values :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentProviderClient;" "provider"
          "Landroid/content/ContentProvider;")
        "Landroid/content/ContentProvider;"
        "insert"
        "(Landroid/net/Uri;Landroid/content/ContentValues;)Landroid/net/Uri;"
        url
        initial-values))))
(defjava "Landroid/content/ContentProviderClient;" "delete"
  "(Landroid/net/Uri;Ljava/lang/String;[Ljava/lang/String;)I"
  :ret :jint
  :args ((url :jobject) (selection :jstring) (selection-args :jarray))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentProviderClient;" "provider"
          "Landroid/content/ContentProvider;")
        "Landroid/content/ContentProvider;"
        "delete"
        "(Landroid/net/Uri;Ljava/lang/String;[Ljava/lang/String;)I"
        url
        selection
        selection-args))))
(defjava "Landroid/content/ContentProviderClient;" "update"
  "(Landroid/net/Uri;Landroid/content/ContentValues;Ljava/lang/String;[Ljava/lang/String;)I"
  :ret :jint
  :args ((url :jobject) (values :jobject) (selection :jstring) (selection-args :jarray))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentProviderClient;" "provider"
          "Landroid/content/ContentProvider;")
        "Landroid/content/ContentProvider;"
        "update"
        "(Landroid/net/Uri;Landroid/content/ContentValues;Ljava/lang/String;[Ljava/lang/String;)I"
        url
        values
        selection
        selection-args))))
(defjava "Landroid/content/ContentProviderClient;" "call"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
  :ret :jobject
  :args ((method :jstring) (arg :jstring) (extras :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentProviderClient;" "provider"
          "Landroid/content/ContentProvider;")
        "Landroid/content/ContentProvider;"
        "call"
        "(Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
        method
        arg
        extras))))
(defjava "Landroid/content/ContentProviderClient;" "getType" "(Landroid/net/Uri;)Ljava/lang/String;" :ret
  :jstring :args
  ((url :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentProviderClient;" "provider"
          "Landroid/content/ContentProvider;")
        "Landroid/content/ContentProvider;"
        "getType"
        "(Landroid/net/Uri;)Ljava/lang/String;"
        url))))
(defjava "Landroid/content/ContentProviderClient;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/content/ContentProviderClient;" "release" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava-class "Landroid/content/ContentProviderOperation;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/ContentProviderOperation.java")
(defjava "Landroid/content/ContentProviderOperation;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/content/ContentProviderResult;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/ContentProviderResult.java")
(defjava-field "Landroid/content/ContentProviderResult;" "uri" "Landroid/net/Uri;" :type :jobject :access
  (:public :final))
(defjava-field "Landroid/content/ContentProviderResult;" "count" "Ljava/lang/Integer;" :type :jobject :access
  (:public :final))
(defjava "Landroid/content/ContentProviderResult;" "<init>" "(Landroid/net/Uri;)V" :ret :void :args
  ((uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ContentProviderResult;" "uri" "Landroid/net/Uri;" uri)
    (dex-iput-object this "Landroid/content/ContentProviderResult;" "count" "Ljava/lang/Integer;" 0)))
(defjava "Landroid/content/ContentProviderResult;" "<init>" "(I)V" :ret :void :args
  ((count :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ContentProviderResult;" "uri" "Landroid/net/Uri;" 0)
    (dex-iput-object this "Landroid/content/ContentProviderResult;" "count" "Ljava/lang/Integer;"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" count))))
(defjava-class "Landroid/content/ContentResolver;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/content/ContentResolver.java")
(defjava-field "Landroid/content/ContentResolver;" "SCHEME_CONTENT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "content"))
(defjava-field "Landroid/content/ContentResolver;" "SCHEME_ANDROID_RESOURCE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.resource"))
(defjava-field "Landroid/content/ContentResolver;" "SCHEME_FILE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "file"))
(defjava-field "Landroid/content/ContentResolver;" "CURSOR_ITEM_BASE_TYPE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "vnd.android.cursor.item"))
(defjava-field "Landroid/content/ContentResolver;" "CURSOR_DIR_BASE_TYPE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "vnd.android.cursor.dir"))
(defjava-field "Landroid/content/ContentResolver;" "QUERY_ARG_SQL_SELECTION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android:query-arg-sql-selection"))
(defjava-field "Landroid/content/ContentResolver;" "QUERY_ARG_SQL_SELECTION_ARGS" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android:query-arg-sql-selection-args"))
(defjava-field "Landroid/content/ContentResolver;" "QUERY_ARG_SQL_SORT_ORDER" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android:query-arg-sql-sort-order"))
(defjava-field "Landroid/content/ContentResolver;" "QUERY_ARG_LIMIT" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android:query-arg-limit"))
(defjava-field "Landroid/content/ContentResolver;" "QUERY_ARG_OFFSET" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android:query-arg-offset"))
(defjava-field "Landroid/content/ContentResolver;" "NOTIFY_SYNC_TO_NETWORK" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/ContentResolver;" "NOTIFY_SKIP_NOTIFY_FOR_DESCENDANTS" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/ContentResolver;" "NOTIFY_INSERT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/ContentResolver;" "NOTIFY_UPDATE" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/content/ContentResolver;" "NOTIFY_DELETE" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/content/ContentResolver;" "SYNC_EXTRAS_MANUAL" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "force"))
(defjava-field "Landroid/content/ContentResolver;" "SYNC_EXTRAS_EXPEDITED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "expedited"))
(defjava-field "Landroid/content/ContentResolver;" "context" "Landroid/content/Context;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/content/ContentResolver;" "observers" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :static :final))
(defjava "Landroid/content/ContentResolver;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ContentResolver;" "context" "Landroid/content/Context;" context)))
(defjava "Landroid/content/ContentResolver;" "provider" "(Ljava/lang/String;)Landroid/content/ContentProvider;"
  :ret :jobject
  :args ((authority :jstring))
  :access (:protected :abstract))
(defjava "Landroid/content/ContentResolver;" "providerFor"
  "(Landroid/net/Uri;)Landroid/content/ContentProvider;"
  :ret :jobject
  :args ((uri :jobject))
  :access (:private)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-sget-object "Landroid/content/ContentResolver;" "SCHEME_CONTENT" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "equals"
            "(Ljava/lang/Object;)Z"
            (dex-invoke-virtual uri "Landroid/net/Uri;" "getScheme" "()Ljava/lang/String;"))))
      (return-from method 0))
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentResolver;" "provider"
        "(Ljava/lang/String;)Landroid/content/ContentProvider;"
        (dex-invoke-virtual uri "Landroid/net/Uri;" "getAuthority" "()Ljava/lang/String;")))))
(defjava "Landroid/content/ContentResolver;" "getType" "(Landroid/net/Uri;)Ljava/lang/String;" :ret :jstring
  :args ((url :jobject))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" url)))
      (return-from method
        (if
          (dex-if-nez p)
          (dex-invoke-virtual p "Landroid/content/ContentProvider;" "getType"
            "(Landroid/net/Uri;)Ljava/lang/String;"
            url)
          0)))))
(defjava "Landroid/content/ContentResolver;" "getStreamTypes"
  "(Landroid/net/Uri;Ljava/lang/String;)[Ljava/lang/String;"
  :ret :jarray
  :args ((url :jobject) (mime-type-filter :jstring))
  :access (:public)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" url)))
      (return-from method
        (if
          (dex-if-nez p)
          (dex-invoke-virtual p "Landroid/content/ContentProvider;" "getStreamTypes"
            "(Landroid/net/Uri;Ljava/lang/String;)[Ljava/lang/String;"
            url
            mime-type-filter)
          0)))))
(defjava "Landroid/content/ContentResolver;" "query"
  "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((uri :jobject)
          (projection :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (sort-order :jstring))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentResolver;" "query"
        "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
        uri
        projection
        selection
        selection-args
        sort-order
        0))))
(defjava "Landroid/content/ContentResolver;" "query"
  "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((uri :jobject)
          (projection :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (sort-order :jstring)
          (cancellation-signal :jobject))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" uri)))
      (return-from method
        (if
          (dex-if-nez p)
          (dex-invoke-virtual p "Landroid/content/ContentProvider;" "query"
            "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
            uri
            projection
            selection
            selection-args
            sort-order
            cancellation-signal)
          0)))))
(defjava "Landroid/content/ContentResolver;" "query"
  "(Landroid/net/Uri;[Ljava/lang/String;Landroid/os/Bundle;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((uri :jobject) (projection :jarray) (query-args :jobject) (cancellation-signal :jobject))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" uri)))
      (return-from method
        (if
          (dex-if-nez p)
          (dex-invoke-virtual p "Landroid/content/ContentProvider;" "query"
            "(Landroid/net/Uri;[Ljava/lang/String;Landroid/os/Bundle;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
            uri
            projection
            query-args
            cancellation-signal)
          0)))))
(defjava "Landroid/content/ContentResolver;" "insert"
  "(Landroid/net/Uri;Landroid/content/ContentValues;)Landroid/net/Uri;"
  :ret :jobject
  :args ((url :jobject) (values :jobject))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" url)))
      (when
        (dex-if-eqz p)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Unknown URL "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  url)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-invoke-virtual p "Landroid/content/ContentProvider;" "insert"
          "(Landroid/net/Uri;Landroid/content/ContentValues;)Landroid/net/Uri;"
          url
          values)))))
(defjava "Landroid/content/ContentResolver;" "insert"
  "(Landroid/net/Uri;Landroid/content/ContentValues;Landroid/os/Bundle;)Landroid/net/Uri;"
  :ret :jobject
  :args ((url :jobject) (values :jobject) (extras :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentResolver;" "insert"
        "(Landroid/net/Uri;Landroid/content/ContentValues;)Landroid/net/Uri;"
        url
        values))))
(defjava "Landroid/content/ContentResolver;" "bulkInsert"
  "(Landroid/net/Uri;[Landroid/content/ContentValues;)I"
  :ret :jint
  :args ((url :jobject) (values :jarray))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" url)))
      (when
        (dex-if-eqz p)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Unknown URL "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  url)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-invoke-virtual p "Landroid/content/ContentProvider;" "bulkInsert"
          "(Landroid/net/Uri;[Landroid/content/ContentValues;)I"
          url
          values)))))
(defjava "Landroid/content/ContentResolver;" "delete"
  "(Landroid/net/Uri;Ljava/lang/String;[Ljava/lang/String;)I"
  :ret :jint
  :args ((url :jobject) (where :jstring) (selection-args :jarray))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" url)))
      (when
        (dex-if-eqz p)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Unknown URL "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  url)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-invoke-virtual p "Landroid/content/ContentProvider;" "delete"
          "(Landroid/net/Uri;Ljava/lang/String;[Ljava/lang/String;)I"
          url
          where
          selection-args)))))
(defjava "Landroid/content/ContentResolver;" "update"
  "(Landroid/net/Uri;Landroid/content/ContentValues;Ljava/lang/String;[Ljava/lang/String;)I"
  :ret :jint
  :args ((uri :jobject) (values :jobject) (where :jstring) (selection-args :jarray))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" uri)))
      (when
        (dex-if-eqz p)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Unknown URI "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  uri)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-invoke-virtual p "Landroid/content/ContentProvider;" "update"
          "(Landroid/net/Uri;Landroid/content/ContentValues;Ljava/lang/String;[Ljava/lang/String;)I"
          uri
          values
          where
          selection-args)))))
(defjava "Landroid/content/ContentResolver;" "call"
  "(Landroid/net/Uri;Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
  :ret :jobject
  :args ((uri :jobject) (method :jstring) (arg :jstring) (extras :jobject))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" uri)))
      (when
        (dex-if-eqz p)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Unknown URI "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  uri)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-invoke-virtual p "Landroid/content/ContentProvider;" "call"
          "(Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
          method
          arg
          extras)))))
(defjava "Landroid/content/ContentResolver;" "call"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
  :ret :jobject
  :args ((authority :jstring) (method :jstring) (arg :jstring) (extras :jobject))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-virtual this "Landroid/content/ContentResolver;" "provider" "(Ljava/lang/String;)Landroid/content/ContentProvider;" authority)))
      (when
        (dex-if-eqz p)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Unknown authority "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  authority)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-invoke-virtual p "Landroid/content/ContentProvider;" "call"
          "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
          authority
          method
          arg
          extras)))))
(defjava "Landroid/content/ContentResolver;" "acquireContentProviderClient"
  "(Landroid/net/Uri;)Landroid/content/ContentProviderClient;"
  :ret :jobject
  :args ((uri :jobject))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" uri)))
      (return-from method
        (if
          (dex-if-nez p)
          (let
            ((%new-1 (dex-new-instance "Landroid/content/ContentProviderClient;")))
            (dex-invoke-direct %new-1 "Landroid/content/ContentProviderClient;" "<init>"
              "(Landroid/content/ContentProvider;)V"
              p)
            %new-1)
          0)))))
(defjava "Landroid/content/ContentResolver;" "acquireContentProviderClient"
  "(Ljava/lang/String;)Landroid/content/ContentProviderClient;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-virtual this "Landroid/content/ContentResolver;" "provider" "(Ljava/lang/String;)Landroid/content/ContentProvider;" name)))
      (return-from method
        (if
          (dex-if-nez p)
          (let
            ((%new-1 (dex-new-instance "Landroid/content/ContentProviderClient;")))
            (dex-invoke-direct %new-1 "Landroid/content/ContentProviderClient;" "<init>"
              "(Landroid/content/ContentProvider;)V"
              p)
            %new-1)
          0)))))
(defjava "Landroid/content/ContentResolver;" "acquireUnstableContentProviderClient"
  "(Landroid/net/Uri;)Landroid/content/ContentProviderClient;"
  :ret :jobject
  :args ((uri :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentResolver;" "acquireContentProviderClient"
        "(Landroid/net/Uri;)Landroid/content/ContentProviderClient;"
        uri))))
(defjava "Landroid/content/ContentResolver;" "acquireUnstableContentProviderClient"
  "(Ljava/lang/String;)Landroid/content/ContentProviderClient;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentResolver;" "acquireContentProviderClient"
        "(Ljava/lang/String;)Landroid/content/ContentProviderClient;"
        name))))
(defjava "Landroid/content/ContentResolver;" "canonicalize" "(Landroid/net/Uri;)Landroid/net/Uri;" :ret
  :jobject :args
  ((url :jobject))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" url)))
      (return-from method
        (if
          (dex-if-nez p)
          (dex-invoke-virtual p "Landroid/content/ContentProvider;" "canonicalize"
            "(Landroid/net/Uri;)Landroid/net/Uri;"
            url)
          0)))))
(defjava "Landroid/content/ContentResolver;" "uncanonicalize" "(Landroid/net/Uri;)Landroid/net/Uri;" :ret
  :jobject :args
  ((url :jobject))
  :access (:public :final)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" url)))
      (return-from method
        (if
          (dex-if-nez p)
          (dex-invoke-virtual p "Landroid/content/ContentProvider;" "uncanonicalize"
            "(Landroid/net/Uri;)Landroid/net/Uri;"
            url)
          url)))))
(defjava "Landroid/content/ContentResolver;" "openInputStream" "(Landroid/net/Uri;)Ljava/io/InputStream;" :ret
  :jobject :args
  ((uri :jobject))
  :access (:public :final)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-sget-object "Landroid/content/ContentResolver;" "SCHEME_FILE" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "equals"
          "(Ljava/lang/Object;)Z"
          (dex-invoke-virtual uri "Landroid/net/Uri;" "getScheme" "()Ljava/lang/String;")))
      (return-from method
        (let
          ((%new-2 (dex-new-instance "Ljava/io/FileInputStream;")))
          (dex-invoke-direct %new-2 "Ljava/io/FileInputStream;" "<init>" "(Ljava/io/File;)V"
            (let
              ((%new-1 (dex-new-instance "Ljava/io/File;")))
              (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V"
                (dex-invoke-virtual uri "Landroid/net/Uri;" "getPath" "()Ljava/lang/String;"))
              %new-1))
          %new-2)))
    (let
      ((fd (dex-invoke-virtual this "Landroid/content/ContentResolver;" "openFileDescriptor" "(Landroid/net/Uri;Ljava/lang/String;)Landroid/os/ParcelFileDescriptor;" uri (dex-const-string "r"))))
      (return-from method
        (let
          ((%new-3 (dex-new-instance "Landroid/os/ParcelFileDescriptor$AutoCloseInputStream;")))
          (dex-invoke-direct %new-3 "Landroid/os/ParcelFileDescriptor$AutoCloseInputStream;" "<init>"
            "(Landroid/os/ParcelFileDescriptor;)V"
            fd)
          %new-3)))))
(defjava "Landroid/content/ContentResolver;" "openOutputStream" "(Landroid/net/Uri;)Ljava/io/OutputStream;"
  :ret :jobject
  :args ((uri :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentResolver;" "openOutputStream"
        "(Landroid/net/Uri;Ljava/lang/String;)Ljava/io/OutputStream;"
        uri
        (dex-const-string "w")))))
(defjava "Landroid/content/ContentResolver;" "openOutputStream"
  "(Landroid/net/Uri;Ljava/lang/String;)Ljava/io/OutputStream;"
  :ret :jobject
  :args ((uri :jobject) (mode :jstring))
  :access (:public :final)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-sget-object "Landroid/content/ContentResolver;" "SCHEME_FILE" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "equals"
          "(Ljava/lang/Object;)Z"
          (dex-invoke-virtual uri "Landroid/net/Uri;" "getScheme" "()Ljava/lang/String;")))
      (return-from method
        (let
          ((%new-2 (dex-new-instance "Ljava/io/FileOutputStream;")))
          (dex-invoke-direct %new-2 "Ljava/io/FileOutputStream;" "<init>" "(Ljava/io/File;Z)V"
            (let
              ((%new-1 (dex-new-instance "Ljava/io/File;")))
              (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V"
                (dex-invoke-virtual uri "Landroid/net/Uri;" "getPath" "()Ljava/lang/String;"))
              %new-1)
            (dex-invoke-virtual mode "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
              (dex-const-string "a")))
          %new-2)))
    (return-from method
      (let
        ((%new-3 (dex-new-instance "Landroid/os/ParcelFileDescriptor$AutoCloseOutputStream;")))
        (dex-invoke-direct %new-3 "Landroid/os/ParcelFileDescriptor$AutoCloseOutputStream;" "<init>"
          "(Landroid/os/ParcelFileDescriptor;)V"
          (dex-invoke-virtual this "Landroid/content/ContentResolver;" "openFileDescriptor"
            "(Landroid/net/Uri;Ljava/lang/String;)Landroid/os/ParcelFileDescriptor;"
            uri
            mode))
        %new-3))))
(defjava "Landroid/content/ContentResolver;" "openFileDescriptor"
  "(Landroid/net/Uri;Ljava/lang/String;)Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ((uri :jobject) (mode :jstring))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentResolver;" "openFileDescriptor"
        "(Landroid/net/Uri;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/os/ParcelFileDescriptor;"
        uri
        mode
        0))))
(defjava "Landroid/content/ContentResolver;" "openFileDescriptor"
  "(Landroid/net/Uri;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ((uri :jobject) (mode :jstring) (cancellation-signal :jobject))
  :access (:public :final)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-sget-object "Landroid/content/ContentResolver;" "SCHEME_FILE" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "equals"
          "(Ljava/lang/Object;)Z"
          (dex-invoke-virtual uri "Landroid/net/Uri;" "getScheme" "()Ljava/lang/String;")))
      (return-from method
        (dex-invoke-static "Landroid/os/ParcelFileDescriptor;" "open"
          "(Ljava/io/File;I)Landroid/os/ParcelFileDescriptor;"
          (let
            ((%new-1 (dex-new-instance "Ljava/io/File;")))
            (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V"
              (dex-invoke-virtual uri "Landroid/net/Uri;" "getPath" "()Ljava/lang/String;"))
            %new-1)
          (dex-invoke-static "Landroid/os/ParcelFileDescriptor;" "parseMode" "(Ljava/lang/String;)I" mode))))
    (let
      ((p (dex-invoke-direct this "Landroid/content/ContentResolver;" "providerFor" "(Landroid/net/Uri;)Landroid/content/ContentProvider;" uri)))
      (when
        (dex-if-eqz p)
        (dex-throw
          (let
            ((%new-3 (dex-new-instance "Ljava/io/FileNotFoundException;")))
            (dex-invoke-direct %new-3 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "No content provider: "))
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  uri)
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-3)))
      (return-from method
        (dex-invoke-virtual p "Landroid/content/ContentProvider;" "openFile"
          "(Landroid/net/Uri;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/os/ParcelFileDescriptor;"
          uri
          mode
          cancellation-signal)))))
(defjava "Landroid/content/ContentResolver;" "openAssetFileDescriptor"
  "(Landroid/net/Uri;Ljava/lang/String;)Landroid/content/res/AssetFileDescriptor;"
  :ret :jobject
  :args ((uri :jobject) (mode :jstring))
  :access (:public :final)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/res/AssetFileDescriptor;")))
        (dex-invoke-direct %new-1 "Landroid/content/res/AssetFileDescriptor;" "<init>"
          "(Landroid/os/ParcelFileDescriptor;JJ)V"
          (dex-invoke-virtual this "Landroid/content/ContentResolver;" "openFileDescriptor"
            "(Landroid/net/Uri;Ljava/lang/String;)Landroid/os/ParcelFileDescriptor;"
            uri
            mode)
          (dex-int-to-long 0)
          (dex-int-to-long -1))
        %new-1))))
(defjava "Landroid/content/ContentResolver;" "openTypedAssetFileDescriptor"
  "(Landroid/net/Uri;Ljava/lang/String;Landroid/os/Bundle;)Landroid/content/res/AssetFileDescriptor;"
  :ret :jobject
  :args ((uri :jobject) (mime-type :jstring) (opts :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/ContentResolver;" "openAssetFileDescriptor"
        "(Landroid/net/Uri;Ljava/lang/String;)Landroid/content/res/AssetFileDescriptor;"
        uri
        (dex-const-string "r")))))
(defjava "Landroid/content/ContentResolver;" "takePersistableUriPermission" "(Landroid/net/Uri;I)V" :ret :void
  :args ((uri :jobject) (mode-flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/content/ContentResolver;" "releasePersistableUriPermission" "(Landroid/net/Uri;I)V" :ret
  :void :args
  ((uri :jobject) (mode-flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/content/ContentResolver;" "getPersistedUriPermissions" "()Ljava/util/List;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-static "Ljava/util/Collections;" "emptyList" "()Ljava/util/List;"))))
(defjava "Landroid/content/ContentResolver;" "registerContentObserver"
  "(Landroid/net/Uri;ZLandroid/database/ContentObserver;)V"
  :ret :void
  :args ((uri :jobject) (notify-for-descendants :jboolean) (observer :jobject))
  :access (:public :final)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/content/ContentResolver;" "observers" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-sget-object "Landroid/content/ContentResolver;" "observers" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "add"
          "(Ljava/lang/Object;)Z"
          (let
            ((%array-2 (dex-new-array "[Ljava/lang/Object;" 3)))
            (dex-aput-object %array-2 0 uri)
            (dex-aput-object %array-2 1
              (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;"
                notify-for-descendants))
            (dex-aput-object %array-2 2 observer)
            %array-2))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/content/ContentResolver;" "unregisterContentObserver"
  "(Landroid/database/ContentObserver;)V"
  :ret :void
  :args ((observer :jobject))
  :access (:public :final)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/content/ContentResolver;" "observers" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-sget-object "Landroid/content/ContentResolver;" "observers" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "removeIf"
          "(Ljava/util/function/Predicate;)Z"
          (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
            (:invoke-static "Landroid/content/ContentResolver;" "lambda$unregisterContentObserver$0"
              "(Landroid/database/ContentObserver;[Ljava/lang/Object;)Z")
            observer))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/content/ContentResolver;" "notifyChange"
  "(Landroid/net/Uri;Landroid/database/ContentObserver;)V"
  :ret :void
  :args ((uri :jobject) (observer :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/ContentResolver;" "notifyChange"
      "(Landroid/net/Uri;Landroid/database/ContentObserver;I)V"
      uri
      observer
      0)))
(defjava "Landroid/content/ContentResolver;" "notifyChange"
  "(Landroid/net/Uri;Landroid/database/ContentObserver;Z)V"
  :ret :void
  :args ((uri :jobject) (observer :jobject) (sync-to-network :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/ContentResolver;" "notifyChange"
      "(Landroid/net/Uri;Landroid/database/ContentObserver;I)V"
      uri
      observer
      0)))
(defjava "Landroid/content/ContentResolver;" "notifyChange"
  "(Landroid/net/Uri;Landroid/database/ContentObserver;I)V"
  :ret :void
  :args ((uri :jobject) (observer :jobject) (flags :jint))
  :access (:public)
  (block method
    (let
      ((to (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (let
        ((u (dex-invoke-virtual uri "Landroid/net/Uri;" "toString" "()Ljava/lang/String;")))
        (let
          ((%monitor-2 (dex-sget-object "Landroid/content/ContentResolver;" "observers" "Ljava/util/ArrayList;")))
          (dex-monitor-enter %monitor-2)
          (unwind-protect
            (let
              ((%iterator-7 (dex-invoke-virtual (dex-sget-object "Landroid/content/ContentResolver;" "observers" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
                (o 0))
              (block break-3
                (loop
                  (unless
                    (dex-if-nez (dex-invoke-interface %iterator-7 "Ljava/util/Iterator;" "hasNext" "()Z"))
                    (return-from break-3))
                  (setq o
                    (dex-invoke-interface %iterator-7 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                  (block continue-4
                    (let
                      ((r (dex-invoke-virtual (dex-aget-object o 0) "Ljava/lang/Object;" "toString" "()Ljava/lang/String;")))
                      (let
                        ((match (b2i (or (or (dex-if-nez (dex-invoke-virtual u "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z" r)) (and (dex-if-nez (dex-check-cast "Ljava/lang/Boolean;" (dex-aget-object o 1))) (dex-if-nez (dex-invoke-virtual u "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" (if (dex-if-nez (dex-invoke-virtual r "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z" (dex-const-string "/"))) r (let ((%builder-5 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-5 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" r) (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "/")) (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))) (and (dex-if-eqz (dex-and-int flags (dex-sget "Landroid/content/ContentResolver;" "NOTIFY_SKIP_NOTIFY_FOR_DESCENDANTS" "I"))) (dex-if-nez (dex-invoke-virtual r "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" (if (dex-if-nez (dex-invoke-virtual u "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z" (dex-const-string "/"))) u (let ((%builder-6 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-6 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" u) (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "/")) (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))))))
                        (when
                          (and (dex-if-nez match) (dex-if-ne (dex-aget-object o 2) observer))
                          (dex-invoke-virtual to "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
                            (dex-check-cast "Landroid/database/ContentObserver;" (dex-aget-object o 2))))))))))
            (dex-monitor-exit %monitor-2)))
        (let
          ((%iterator-10 (dex-invoke-virtual to "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
            (o-2 0))
          (block break-8
            (loop
              (unless
                (dex-if-nez (dex-invoke-interface %iterator-10 "Ljava/util/Iterator;" "hasNext" "()Z"))
                (return-from break-8))
              (setq o-2
                (dex-invoke-interface %iterator-10 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
              (block continue-9
                (dex-invoke-virtual o-2 "Landroid/database/ContentObserver;" "dispatchChange"
                  "(ZLandroid/net/Uri;)V"
                  0
                  uri)))))))))
(defjava "Landroid/content/ContentResolver;" "notifyChange"
  "(Ljava/util/Collection;Landroid/database/ContentObserver;I)V"
  :ret :void
  :args ((uris :jobject) (observer :jobject) (flags :jint))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-interface uris "Ljava/util/Collection;" "iterator" "()Ljava/util/Iterator;"))
        (u 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq u (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual this "Landroid/content/ContentResolver;" "notifyChange"
              "(Landroid/net/Uri;Landroid/database/ContentObserver;I)V"
              u
              observer
              flags)))))))
(defjava "Landroid/content/ContentResolver;" "requestSync"
  "(Landroid/accounts/Account;Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((account :jobject) (authority :jstring) (extras :jobject))
  :access (:public :static)
  (block method))
(defjava "Landroid/content/ContentResolver;" "getMasterSyncAutomatically" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 1)))
(defjava "Landroid/content/ContentResolver;" "validateSyncExtrasBundle" "(Landroid/os/Bundle;)V" :ret :void
  :args ((extras :jobject))
  :access (:public :static)
  (block method
    (let
      ((%iterator-5 (dex-invoke-interface (dex-invoke-virtual extras "Landroid/os/Bundle;" "keySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
        (key 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq key (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (let
              ((v (dex-invoke-virtual extras "Landroid/os/Bundle;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" key)))
              (when
                (or
                  (or
                    (or
                      (or
                        (or
                          (or
                            (or (dex-if-eqz v) (dex-if-nez (dex-instance-of v "Ljava/lang/Long;")))
                            (dex-if-nez (dex-instance-of v "Ljava/lang/Integer;")))
                          (dex-if-nez (dex-instance-of v "Ljava/lang/Boolean;")))
                        (dex-if-nez (dex-instance-of v "Ljava/lang/Float;")))
                      (dex-if-nez (dex-instance-of v "Ljava/lang/Double;")))
                    (dex-if-nez (dex-instance-of v "Ljava/lang/String;")))
                  (dex-if-nez (dex-instance-of v "Landroid/accounts/Account;")))
                (return-from continue-2))
              (dex-throw
                (let
                  ((%new-4 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
                  (dex-invoke-direct %new-4 "Ljava/lang/IllegalArgumentException;" "<init>"
                    "(Ljava/lang/String;)V"
                    (let
                      ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                      (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                      (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-const-string "unexpected value type: "))
                      (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-invoke-virtual
                          (dex-invoke-virtual v "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")
                          "Ljava/lang/Class;"
                          "getName"
                          "()Ljava/lang/String;"))
                      (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString"
                        "()Ljava/lang/String;")))
                  %new-4)))))))))
(defjava "Landroid/content/ContentResolver;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/content/ContentResolver;" "observers" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/ContentResolver;" "lambda$unregisterContentObserver$0"
  "(Landroid/database/ContentObserver;[Ljava/lang/Object;)Z"
  :ret :jboolean
  :args ((observer :jobject) (o :jarray))
  :access (:private :static :synthetic)
  (block method (return-from method (b2i (dex-if-eq (dex-aget-object o 2) observer)))))
(defjava-class "Landroid/content/ContentUris;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/ContentUris.java")
(defjava "Landroid/content/ContentUris;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/ContentUris;" "parseId" "(Landroid/net/Uri;)J" :ret :jlong :args
  ((content-uri :jobject))
  :access (:public :static)
  (block method
    (let
      ((last (dex-invoke-virtual content-uri "Landroid/net/Uri;" "getLastPathSegment" "()Ljava/lang/String;")))
      (return-from method
        (if
          (dex-if-eqz last)
          (dex-int-to-long -1)
          (dex-invoke-static "Ljava/lang/Long;" "parseLong" "(Ljava/lang/String;)J" last))))))
(defjava "Landroid/content/ContentUris;" "appendId" "(Landroid/net/Uri$Builder;J)Landroid/net/Uri$Builder;"
  :ret :jobject
  :args ((builder :jobject) (id :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual builder "Landroid/net/Uri$Builder;" "appendEncodedPath"
        "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
        (dex-invoke-static "Ljava/lang/String;" "valueOf" "(J)Ljava/lang/String;" id)))))
(defjava "Landroid/content/ContentUris;" "withAppendedId" "(Landroid/net/Uri;J)Landroid/net/Uri;" :ret :jobject
  :args ((content-uri :jobject) (id :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-static "Landroid/content/ContentUris;" "appendId"
          "(Landroid/net/Uri$Builder;J)Landroid/net/Uri$Builder;"
          (dex-invoke-virtual content-uri "Landroid/net/Uri;" "buildUpon" "()Landroid/net/Uri$Builder;")
          id)
        "Landroid/net/Uri$Builder;"
        "build"
        "()Landroid/net/Uri;"))))
(defjava "Landroid/content/ContentUris;" "removeId" "(Landroid/net/Uri;)Landroid/net/Uri;" :ret :jobject :args
  ((content-uri :jobject))
  :access (:public :static)
  (block method
    (let
      ((segments (dex-invoke-virtual content-uri "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;")))
      (let
        ((b (dex-invoke-virtual (dex-invoke-virtual content-uri "Landroid/net/Uri;" "buildUpon" "()Landroid/net/Uri$Builder;") "Landroid/net/Uri$Builder;" "path" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" 0)))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless
                (dex-if-lt i (dex-sub-int (dex-invoke-interface segments "Ljava/util/List;" "size" "()I") 1))
                (return-from break-1))
              (block continue-2
                (dex-invoke-virtual b "Landroid/net/Uri$Builder;" "appendPath"
                  "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                  (dex-check-cast "Ljava/lang/String;"
                    (dex-invoke-interface segments "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" i))))
              (setq i (dex-add-int i 1)))))
        (return-from method (dex-invoke-virtual b "Landroid/net/Uri$Builder;" "build" "()Landroid/net/Uri;"))))))
(defjava-class "Landroid/content/ContentValues;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/content/ContentValues.java")
(defjava-field "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;" :type :jobject :access
  (:private :final))
(defjava "Landroid/content/ContentValues;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "(I)V" 8)
        %new-1))))
(defjava "Landroid/content/ContentValues;" "<init>" "(I)V" :ret :void :args
  ((size :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "(I)V"
          (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" size 1))
        %new-1))))
(defjava "Landroid/content/ContentValues;" "<init>" "(Landroid/content/ContentValues;)V" :ret :void :args
  ((from :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "(Ljava/util/Map;)V"
          (dex-iget-object from "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;"))
        %new-1))))
(defjava "Landroid/content/ContentValues;" "put" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((key :jstring) (value :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/content/ContentValues;" "putAll" "(Landroid/content/ContentValues;)V" :ret :void :args
  ((other :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "putAll"
      "(Ljava/util/Map;)V"
      (dex-iget-object other "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;"))))
(defjava "Landroid/content/ContentValues;" "put" "(Ljava/lang/String;Ljava/lang/Byte;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/content/ContentValues;" "put" "(Ljava/lang/String;Ljava/lang/Short;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/content/ContentValues;" "put" "(Ljava/lang/String;Ljava/lang/Integer;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/content/ContentValues;" "put" "(Ljava/lang/String;Ljava/lang/Long;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/content/ContentValues;" "put" "(Ljava/lang/String;Ljava/lang/Float;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/content/ContentValues;" "put" "(Ljava/lang/String;Ljava/lang/Double;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/content/ContentValues;" "put" "(Ljava/lang/String;Ljava/lang/Boolean;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/content/ContentValues;" "put" "(Ljava/lang/String;[B)V" :ret :void :args
  ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/content/ContentValues;" "putNull" "(Ljava/lang/String;)V" :ret :void :args
  ((key :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      0)))
(defjava "Landroid/content/ContentValues;" "size" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "size"
        "()I"))))
(defjava "Landroid/content/ContentValues;" "isEmpty" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "isEmpty"
        "()Z"))))
(defjava "Landroid/content/ContentValues;" "remove" "(Ljava/lang/String;)V" :ret :void :args
  ((key :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "remove"
      "(Ljava/lang/Object;)Ljava/lang/Object;"
      key)))
(defjava "Landroid/content/ContentValues;" "clear" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "clear"
      "()V")))
(defjava "Landroid/content/ContentValues;" "containsKey" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "containsKey"
        "(Ljava/lang/Object;)Z"
        key))))
(defjava "Landroid/content/ContentValues;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" :ret :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "get"
        "(Ljava/lang/Object;)Ljava/lang/Object;"
        key))))
(defjava "Landroid/content/ContentValues;" "getAsString" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((key :jstring))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" key)))
      (return-from method
        (if (dex-if-nez v) (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;") 0)))))
(defjava "Landroid/content/ContentValues;" "getAsLong" "(Ljava/lang/String;)Ljava/lang/Long;" :ret :jobject
  :args ((key :jstring))
  :access (:public)
  (let
    ((n 0))
    (block method
      (let
        ((v (dex-invoke-virtual (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" key)))
        (dex-try
          (return-from method
            (if
              (let
                ((%object-1 v))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
                  (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
              (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;"
                (dex-invoke-virtual n "Ljava/lang/Number;" "longValue" "()J"))
              (if
                (dex-if-nez v)
                (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(Ljava/lang/String;)Ljava/lang/Long;"
                  (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;"))
                0)))
          (:catch ("Ljava/lang/NumberFormatException;") e (return-from method 0)))))))
(defjava "Landroid/content/ContentValues;" "getAsInteger" "(Ljava/lang/String;)Ljava/lang/Integer;" :ret
  :jobject :args
  ((key :jstring))
  :access (:public)
  (let
    ((n 0))
    (block method
      (let
        ((v (dex-invoke-virtual (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" key)))
        (dex-try
          (return-from method
            (if
              (let
                ((%object-1 v))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
                  (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
              (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
                (dex-invoke-virtual n "Ljava/lang/Number;" "intValue" "()I"))
              (if
                (dex-if-nez v)
                (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(Ljava/lang/String;)Ljava/lang/Integer;"
                  (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;"))
                0)))
          (:catch ("Ljava/lang/NumberFormatException;") e (return-from method 0)))))))
(defjava "Landroid/content/ContentValues;" "getAsShort" "(Ljava/lang/String;)Ljava/lang/Short;" :ret :jobject
  :args ((key :jstring))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-virtual this "Landroid/content/ContentValues;" "getAsInteger" "(Ljava/lang/String;)Ljava/lang/Integer;" key)))
      (return-from method
        (if
          (dex-if-nez i)
          (dex-invoke-static "Ljava/lang/Short;" "valueOf" "(S)Ljava/lang/Short;"
            (dex-invoke-virtual i "Ljava/lang/Integer;" "shortValue" "()S"))
          0)))))
(defjava "Landroid/content/ContentValues;" "getAsByte" "(Ljava/lang/String;)Ljava/lang/Byte;" :ret :jobject
  :args ((key :jstring))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-virtual this "Landroid/content/ContentValues;" "getAsInteger" "(Ljava/lang/String;)Ljava/lang/Integer;" key)))
      (return-from method
        (if
          (dex-if-nez i)
          (dex-invoke-static "Ljava/lang/Byte;" "valueOf" "(B)Ljava/lang/Byte;"
            (dex-invoke-virtual i "Ljava/lang/Integer;" "byteValue" "()B"))
          0)))))
(defjava "Landroid/content/ContentValues;" "getAsDouble" "(Ljava/lang/String;)Ljava/lang/Double;" :ret :jobject
  :args ((key :jstring))
  :access (:public)
  (let
    ((n 0))
    (block method
      (let
        ((v (dex-invoke-virtual (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" key)))
        (dex-try
          (return-from method
            (if
              (let
                ((%object-1 v))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
                  (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
              (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;"
                (dex-invoke-virtual n "Ljava/lang/Number;" "doubleValue" "()D"))
              (if
                (dex-if-nez v)
                (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(Ljava/lang/String;)Ljava/lang/Double;"
                  (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;"))
                0)))
          (:catch ("Ljava/lang/NumberFormatException;") e (return-from method 0)))))))
(defjava "Landroid/content/ContentValues;" "getAsFloat" "(Ljava/lang/String;)Ljava/lang/Float;" :ret :jobject
  :args ((key :jstring))
  :access (:public)
  (block method
    (let
      ((d (dex-invoke-virtual this "Landroid/content/ContentValues;" "getAsDouble" "(Ljava/lang/String;)Ljava/lang/Double;" key)))
      (return-from method
        (if
          (dex-if-nez d)
          (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;"
            (dex-invoke-virtual d "Ljava/lang/Double;" "floatValue" "()F"))
          0)))))
(defjava "Landroid/content/ContentValues;" "getAsBoolean" "(Ljava/lang/String;)Ljava/lang/Boolean;" :ret
  :jobject :args
  ((key :jstring))
  :access (:public)
  (let
    ((b 0) (n 0) (s 0))
    (block method
      (let
        ((v (dex-invoke-virtual (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" key)))
        (when
          (let
            ((%object-1 v))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Boolean;"))
              (progn (setq b (dex-check-cast "Ljava/lang/Boolean;" %object-1)) t)))
          (return-from method b))
        (when
          (let
            ((%object-2 v))
            (and
              (dex-if-nez (dex-instance-of %object-2 "Ljava/lang/Number;"))
              (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-2)) t)))
          (return-from method
            (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;"
              (b2i (dex-if-nez (dex-invoke-virtual n "Ljava/lang/Number;" "intValue" "()I"))))))
        (return-from method
          (if
            (let
              ((%object-3 v))
              (and
                (dex-if-nez (dex-instance-of %object-3 "Ljava/lang/CharSequence;"))
                (progn (setq s (dex-check-cast "Ljava/lang/CharSequence;" %object-3)) t)))
            (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;"
              (b2i
                (or
                  (dex-if-nez
                    (dex-invoke-static "Ljava/lang/Boolean;" "valueOf"
                      "(Ljava/lang/String;)Ljava/lang/Boolean;"
                      (dex-invoke-interface s "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;")))
                  (dex-if-nez
                    (dex-invoke-virtual
                      (dex-const-string "1")
                      "Ljava/lang/String;"
                      "equals"
                      "(Ljava/lang/Object;)Z"
                      (dex-invoke-interface s "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;"))))))
            0))))))
(defjava "Landroid/content/ContentValues;" "getAsByteArray" "(Ljava/lang/String;)[B" :ret :jarray :args
  ((key :jstring))
  :access (:public)
  (let
    ((b 0))
    (block method
      (let
        ((v (dex-invoke-virtual (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" key)))
        (return-from method
          (if
            (let
              ((%object-1 v))
              (and
                (dex-if-nez (dex-instance-of %object-1 "[B"))
                (progn (setq b (dex-check-cast "[B" %object-1)) t)))
            b
            0))))))
(defjava "Landroid/content/ContentValues;" "valueSet" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "entrySet"
        "()Ljava/util/Set;"))))
(defjava "Landroid/content/ContentValues;" "keySet" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "keySet"
        "()Ljava/util/Set;"))))
(defjava "Landroid/content/ContentValues;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((c 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/content/ContentValues;"))
                (progn (setq c (dex-check-cast "Landroid/content/ContentValues;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object c "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
                "Ljava/util/HashMap;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")))))))))
(defjava "Landroid/content/ContentValues;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "hashCode"
        "()I"))))
(defjava "Landroid/content/ContentValues;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContentValues;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "toString"
        "()Ljava/lang/String;"))))
(defjava "Landroid/content/ContentValues;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/ContentValues;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((parcel :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual parcel "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/ContentValues;")))
        (dex-invoke-direct %new-1 "Landroid/content/ContentValues;" "<init>"
          "(Landroid/content/ContentValues;)V"
          this)
        %new-1))))
(defjava-class "Landroid/content/Context;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/content/Context.java")
(defjava-field "Landroid/content/Context;" "MODE_PRIVATE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/Context;" "MODE_WORLD_READABLE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/Context;" "MODE_WORLD_WRITEABLE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/Context;" "MODE_APPEND" "I" :type :jint :access
  (:public :static :final)
  :value 32768)
(defjava-field "Landroid/content/Context;" "MODE_MULTI_PROCESS" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/Context;" "MODE_ENABLE_WRITE_AHEAD_LOGGING" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/content/Context;" "MODE_NO_LOCALIZED_COLLATORS" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/content/Context;" "BIND_AUTO_CREATE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/Context;" "BIND_DEBUG_UNBIND" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/Context;" "BIND_NOT_FOREGROUND" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/Context;" "BIND_ABOVE_CLIENT" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/content/Context;" "BIND_ALLOW_OOM_MANAGEMENT" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/content/Context;" "BIND_WAIVE_PRIORITY" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/content/Context;" "BIND_IMPORTANT" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/content/Context;" "BIND_ADJUST_WITH_ACTIVITY" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/content/Context;" "BIND_NOT_PERCEPTIBLE" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/content/Context;" "BIND_INCLUDE_CAPABILITIES" "I" :type :jint :access
  (:public :static :final)
  :value 4096)
(defjava-field "Landroid/content/Context;" "RECEIVER_VISIBLE_TO_INSTANT_APPS" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/Context;" "RECEIVER_EXPORTED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/Context;" "RECEIVER_NOT_EXPORTED" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/Context;" "CONTEXT_INCLUDE_CODE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/Context;" "CONTEXT_IGNORE_SECURITY" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/Context;" "CONTEXT_RESTRICTED" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/Context;" "ACTIVITY_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "activity"))
(defjava-field "Landroid/content/Context;" "ALARM_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "alarm"))
(defjava-field "Landroid/content/Context;" "APP_OPS_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "appops"))
(defjava-field "Landroid/content/Context;" "AUDIO_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "audio"))
(defjava-field "Landroid/content/Context;" "AUTOFILL_MANAGER_SERVICE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "autofill"))
(defjava-field "Landroid/content/Context;" "ACCESSIBILITY_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "accessibility"))
(defjava-field "Landroid/content/Context;" "CLIPBOARD_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "clipboard"))
(defjava-field "Landroid/content/Context;" "CONNECTIVITY_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "connectivity"))
(defjava-field "Landroid/content/Context;" "CONTENT_CAPTURE_MANAGER_SERVICE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "content_capture"))
(defjava-field "Landroid/content/Context;" "DISPLAY_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "display"))
(defjava-field "Landroid/content/Context;" "DOWNLOAD_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "download"))
(defjava-field "Landroid/content/Context;" "INPUT_METHOD_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "input_method"))
(defjava-field "Landroid/content/Context;" "INPUT_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "input"))
(defjava-field "Landroid/content/Context;" "JOB_SCHEDULER_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "jobscheduler"))
(defjava-field "Landroid/content/Context;" "KEYGUARD_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "keyguard"))
(defjava-field "Landroid/content/Context;" "LAYOUT_INFLATER_SERVICE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "layout_inflater"))
(defjava-field "Landroid/content/Context;" "LOCATION_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "location"))
(defjava-field "Landroid/content/Context;" "NOTIFICATION_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "notification"))
(defjava-field "Landroid/content/Context;" "POWER_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "power"))
(defjava-field "Landroid/content/Context;" "SEARCH_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "search"))
(defjava-field "Landroid/content/Context;" "SENSOR_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "sensor"))
(defjava-field "Landroid/content/Context;" "STORAGE_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "storage"))
(defjava-field "Landroid/content/Context;" "TELEPHONY_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "phone"))
(defjava-field "Landroid/content/Context;" "TEXT_CLASSIFICATION_SERVICE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "textclassification"))
(defjava-field "Landroid/content/Context;" "TEXT_SERVICES_MANAGER_SERVICE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "textservices"))
(defjava-field "Landroid/content/Context;" "UI_MODE_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "uimode"))
(defjava-field "Landroid/content/Context;" "USER_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "user"))
(defjava-field "Landroid/content/Context;" "VIBRATOR_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "vibrator"))
(defjava-field "Landroid/content/Context;" "VIBRATOR_MANAGER_SERVICE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "vibrator_manager"))
(defjava-field "Landroid/content/Context;" "WALLPAPER_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "wallpaper"))
(defjava-field "Landroid/content/Context;" "WIFI_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "wifi"))
(defjava-field "Landroid/content/Context;" "WINDOW_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "window"))
(defjava-field "Landroid/content/Context;" "BATTERY_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "batterymanager"))
(defjava-field "Landroid/content/Context;" "CAMERA_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "camera"))
(defjava-field "Landroid/content/Context;" "DEVICE_POLICY_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "device_policy"))
(defjava-field "Landroid/content/Context;" "LOCALE_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "locale"))
(defjava-field "Landroid/content/Context;" "TRANSLATION_MANAGER_SERVICE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "translation"))
(defjava-field "Landroid/content/Context;" "STATUS_BAR_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "statusbar"))
(defjava-field "Landroid/content/Context;" "CREDENTIAL_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "credential"))
(defjava-field "Landroid/content/Context;" "ROLE_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "role"))
(defjava-field "Landroid/content/Context;" "PRINT_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "print"))
(defjava-field "Landroid/content/Context;" "SHORTCUT_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "shortcut"))
(defjava-field "Landroid/content/Context;" "USAGE_STATS_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "usagestats"))
(defjava-field "Landroid/content/Context;" "MEDIA_SESSION_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "media_session"))
(defjava-field "Landroid/content/Context;" "NETWORK_STATS_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "netstats"))
(defjava-field "Landroid/content/Context;" "PERFORMANCE_HINT_SERVICE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "performance_hint"))
(defjava-field "Landroid/content/Context;" "GAME_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "game"))
(defjava-field "Landroid/content/Context;" "NSD_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "servicediscovery"))
(defjava-field "Landroid/content/Context;" "BIOMETRIC_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "biometric"))
(defjava-field "Landroid/content/Context;" "FINGERPRINT_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "fingerprint"))
(defjava-field "Landroid/content/Context;" "USB_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "usb"))
(defjava-field "Landroid/content/Context;" "CONSUMER_IR_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "consumer_ir"))
(defjava-field "Landroid/content/Context;" "MEDIA_PROJECTION_SERVICE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "media_projection"))
(defjava-field "Landroid/content/Context;" "TV_INPUT_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "tv_input"))
(defjava-field "Landroid/content/Context;" "RESTRICTIONS_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "restrictions"))
(defjava-field "Landroid/content/Context;" "LAUNCHER_APPS_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "launcherapps"))
(defjava-field "Landroid/content/Context;" "DROPBOX_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "dropbox"))
(defjava-field "Landroid/content/Context;" "CAPTIONING_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "captioning"))
(defjava "Landroid/content/Context;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/Context;" "getAssets" "()Landroid/content/res/AssetManager;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getResources" "()Landroid/content/res/Resources;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getPackageManager" "()Landroid/content/pm/PackageManager;" :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getContentResolver" "()Landroid/content/ContentResolver;" :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getMainLooper" "()Landroid/os/Looper;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getApplicationContext" "()Landroid/content/Context;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "setTheme" "(I)V" :ret :void :args
  ((resid :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getTheme" "()Landroid/content/res/Resources$Theme;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getClassLoader" "()Ljava/lang/ClassLoader;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getPackageName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getApplicationInfo" "()Landroid/content/pm/ApplicationInfo;" :ret
  :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getPackageResourcePath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getPackageCodePath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getSharedPreferences"
  "(Ljava/lang/String;I)Landroid/content/SharedPreferences;"
  :ret :jobject
  :args ((name :jstring) (mode :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "moveSharedPreferencesFrom"
  "(Landroid/content/Context;Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((source-context :jobject) (name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "deleteSharedPreferences" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "openFileInput" "(Ljava/lang/String;)Ljava/io/FileInputStream;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "openFileOutput" "(Ljava/lang/String;I)Ljava/io/FileOutputStream;" :ret
  :jobject :args
  ((name :jstring) (mode :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "deleteFile" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getFileStreamPath" "(Ljava/lang/String;)Ljava/io/File;" :ret :jobject
  :args ((name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getDataDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getFilesDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getNoBackupFilesDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getExternalFilesDir" "(Ljava/lang/String;)Ljava/io/File;" :ret :jobject
  :args ((type :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getExternalFilesDirs" "(Ljava/lang/String;)[Ljava/io/File;" :ret :jarray
  :args ((type :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getObbDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getObbDirs" "()[Ljava/io/File;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getCacheDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getCodeCacheDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getExternalCacheDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getExternalCacheDirs" "()[Ljava/io/File;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getExternalMediaDirs" "()[Ljava/io/File;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "fileList" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getDir" "(Ljava/lang/String;I)Ljava/io/File;" :ret :jobject :args
  ((name :jstring) (mode :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "openOrCreateDatabase"
  "(Ljava/lang/String;ILandroid/database/sqlite/SQLiteDatabase$CursorFactory;)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((name :jstring) (mode :jint) (factory :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "openOrCreateDatabase"
  "(Ljava/lang/String;ILandroid/database/sqlite/SQLiteDatabase$CursorFactory;Landroid/database/DatabaseErrorHandler;)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((name :jstring) (mode :jint) (factory :jobject) (error-handler :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "moveDatabaseFrom" "(Landroid/content/Context;Ljava/lang/String;)Z" :ret
  :jboolean :args
  ((source-context :jobject) (name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "deleteDatabase" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getDatabasePath" "(Ljava/lang/String;)Ljava/io/File;" :ret :jobject :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "databaseList" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "startActivity" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "startActivity" "(Landroid/content/Intent;Landroid/os/Bundle;)V" :ret
  :void :args
  ((intent :jobject) (options :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "startActivities" "([Landroid/content/Intent;)V" :ret :void :args
  ((intents :jarray))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "startActivities" "([Landroid/content/Intent;Landroid/os/Bundle;)V" :ret
  :void :args
  ((intents :jarray) (options :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "startIntentSender"
  "(Landroid/content/IntentSender;Landroid/content/Intent;III)V"
  :ret :void
  :args ((intent :jobject)
          (fill-in-intent :jobject)
          (flags-mask :jint)
          (flags-values :jint)
          (extra-flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "sendBroadcast" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "sendBroadcast" "(Landroid/content/Intent;Ljava/lang/String;)V" :ret :void
  :args ((intent :jobject) (receiver-permission :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "sendOrderedBroadcast" "(Landroid/content/Intent;Ljava/lang/String;)V"
  :ret :void
  :args ((intent :jobject) (receiver-permission :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "registerReceiver"
  "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;)Landroid/content/Intent;"
  :ret :jobject
  :args ((receiver :jobject) (filter :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "registerReceiver"
  "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;I)Landroid/content/Intent;"
  :ret :jobject
  :args ((receiver :jobject) (filter :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "registerReceiver"
  "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;Ljava/lang/String;Landroid/os/Handler;)Landroid/content/Intent;"
  :ret :jobject
  :args ((receiver :jobject) (filter :jobject) (broadcast-permission :jstring) (scheduler :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "registerReceiver"
  "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;Ljava/lang/String;Landroid/os/Handler;I)Landroid/content/Intent;"
  :ret :jobject
  :args ((receiver :jobject)
          (filter :jobject)
          (broadcast-permission :jstring)
          (scheduler :jobject)
          (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "unregisterReceiver" "(Landroid/content/BroadcastReceiver;)V" :ret :void
  :args ((receiver :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "startService" "(Landroid/content/Intent;)Landroid/content/ComponentName;"
  :ret :jobject
  :args ((service :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "startForegroundService"
  "(Landroid/content/Intent;)Landroid/content/ComponentName;"
  :ret :jobject
  :args ((service :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "stopService" "(Landroid/content/Intent;)Z" :ret :jboolean :args
  ((service :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "bindService"
  "(Landroid/content/Intent;Landroid/content/ServiceConnection;I)Z"
  :ret :jboolean
  :args ((service :jobject) (conn :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "unbindService" "(Landroid/content/ServiceConnection;)V" :ret :void :args
  ((conn :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getSystemService" "(Ljava/lang/String;)Ljava/lang/Object;" :ret :jobject
  :args ((name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getSystemServiceName" "(Ljava/lang/Class;)Ljava/lang/String;" :ret
  :jstring :args
  ((service-class :jclass))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "checkPermission" "(Ljava/lang/String;II)I" :ret :jint :args
  ((permission :jstring) (pid :jint) (uid :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "checkCallingOrSelfPermission" "(Ljava/lang/String;)I" :ret :jint :args
  ((permission :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "checkSelfPermission" "(Ljava/lang/String;)I" :ret :jint :args
  ((permission :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "checkCallingPermission" "(Ljava/lang/String;)I" :ret :jint :args
  ((permission :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "enforceCallingOrSelfPermission" "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((permission :jstring) (message :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "checkUriPermission" "(Landroid/net/Uri;III)I" :ret :jint :args
  ((uri :jobject) (pid :jint) (uid :jint) (mode-flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "grantUriPermission" "(Ljava/lang/String;Landroid/net/Uri;I)V" :ret :void
  :args ((to-package :jstring) (uri :jobject) (mode-flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "revokeUriPermission" "(Landroid/net/Uri;I)V" :ret :void :args
  ((uri :jobject) (mode-flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "createPackageContext" "(Ljava/lang/String;I)Landroid/content/Context;"
  :ret :jobject
  :args ((package-name :jstring) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "createConfigurationContext"
  "(Landroid/content/res/Configuration;)Landroid/content/Context;"
  :ret :jobject
  :args ((override-configuration :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "createDisplayContext" "(Landroid/view/Display;)Landroid/content/Context;"
  :ret :jobject
  :args ((display :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "createDeviceProtectedStorageContext" "()Landroid/content/Context;" :ret
  :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "isDeviceProtectedStorage" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/Context;" "getMainExecutor" "()Ljava/util/concurrent/Executor;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((h (let ((%new-1 (dex-new-instance "Landroid/os/Handler;"))) (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V" (dex-invoke-virtual this "Landroid/content/Context;" "getMainLooper" "()Landroid/os/Looper;")) %new-1)))
      (return-from method
        (dex-invoke-custom "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
          (:invoke-virtual "Landroid/os/Handler;" "post" "(Ljava/lang/Runnable;)Z")
          h)))))
(defjava "Landroid/content/Context;" "getOpPackageName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/Context;" "getPackageName" "()Ljava/lang/String;"))))
(defjava "Landroid/content/Context;" "getAttributionTag" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/Context;" "getAttributionSource" "()Landroid/content/AttributionSource;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual
            (let
              ((%new-1 (dex-new-instance "Landroid/content/AttributionSource$Builder;")))
              (dex-invoke-direct %new-1 "Landroid/content/AttributionSource$Builder;" "<init>" "(I)V"
                (dex-invoke-static "Landroid/os/Process;" "myUid" "()I"))
              %new-1)
            "Landroid/content/AttributionSource$Builder;"
            "setPackageName"
            "(Ljava/lang/String;)Landroid/content/AttributionSource$Builder;"
            (dex-invoke-virtual this "Landroid/content/Context;" "getOpPackageName" "()Ljava/lang/String;"))
          "Landroid/content/AttributionSource$Builder;"
          "setAttributionTag"
          "(Ljava/lang/String;)Landroid/content/AttributionSource$Builder;"
          (dex-invoke-virtual this "Landroid/content/Context;" "getAttributionTag" "()Ljava/lang/String;"))
        "Landroid/content/AttributionSource$Builder;"
        "build"
        "()Landroid/content/AttributionSource;"))))
(defjava "Landroid/content/Context;" "createAttributionContext" "(Ljava/lang/String;)Landroid/content/Context;"
  :ret :jobject
  :args ((attribution-tag :jstring))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/content/Context;" "createContext" "(Ljava/lang/Object;)Landroid/content/Context;" :ret
  :jobject :args
  ((context-params :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/content/Context;" "createWindowContext" "(ILandroid/os/Bundle;)Landroid/content/Context;"
  :ret :jobject
  :args ((type :jint) (options :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/content/Context;" "createWindowContext"
  "(Landroid/view/Display;ILandroid/os/Bundle;)Landroid/content/Context;"
  :ret :jobject
  :args ((display :jobject) (type :jint) (options :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/content/Context;" "createContextForSplit" "(Ljava/lang/String;)Landroid/content/Context;"
  :ret :jobject
  :args ((split-name :jstring))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/content/Context;" "checkCallingOrSelfUriPermission" "(Landroid/net/Uri;I)I" :ret :jint :args
  ((uri :jobject) (mode-flags :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/Context;" "checkUriPermission" "(Landroid/net/Uri;III)I" uri
        (dex-invoke-static "Landroid/os/Process;" "myPid" "()I")
        (dex-invoke-static "Landroid/os/Process;" "myUid" "()I")
        mode-flags))))
(defjava "Landroid/content/Context;" "sendOrderedBroadcast"
  "(Landroid/content/Intent;Ljava/lang/String;Landroid/content/BroadcastReceiver;Landroid/os/Handler;ILjava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((intent :jobject)
          (receiver-permission :jstring)
          (result-receiver :jobject)
          (scheduler :jobject)
          (initial-code :jint)
          (initial-data :jstring)
          (initial-extras :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/Context;" "sendOrderedBroadcast"
      "(Landroid/content/Intent;Ljava/lang/String;)V"
      intent
      receiver-permission)
    (when (dex-if-eqz result-receiver) (return-from method))
    (let
      ((result (let ((%new-1 (dex-new-instance "Landroid/content/BroadcastReceiver$PendingResult;"))) (dex-invoke-direct %new-1 "Landroid/content/BroadcastReceiver$PendingResult;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual result "Landroid/content/BroadcastReceiver$PendingResult;" "setResult"
        "(ILjava/lang/String;Landroid/os/Bundle;)V"
        initial-code
        initial-data
        initial-extras)
      (let
        ((h (if (dex-if-nez scheduler) scheduler (let ((%new-2 (dex-new-instance "Landroid/os/Handler;"))) (dex-invoke-direct %new-2 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V" (dex-invoke-virtual this "Landroid/content/Context;" "getMainLooper" "()Landroid/os/Looper;")) %new-2))))
        (dex-invoke-virtual h "Landroid/os/Handler;" "post" "(Ljava/lang/Runnable;)Z"
          (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
            (:invoke-direct "Landroid/content/Context;" "lambda$sendOrderedBroadcast$0"
              "(Landroid/content/BroadcastReceiver;Landroid/content/BroadcastReceiver$PendingResult;Landroid/content/Intent;)V")
            this
            result-receiver
            result
            intent))))))
(defjava "Landroid/content/Context;" "isRestricted" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/Context;" "isUiContext" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/Context;" "getDisplay" "()Landroid/view/Display;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget-object "Landroid/view/Display;" "DEFAULT" "Landroid/view/Display;"))))
(defjava "Landroid/content/Context;" "getDisplayId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/Context;" "registerComponentCallbacks" "(Landroid/content/ComponentCallbacks;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((app (dex-invoke-virtual this "Landroid/content/Context;" "getApplicationContext" "()Landroid/content/Context;")))
      (when
        (and (dex-if-nez app) (dex-if-ne app this))
        (dex-invoke-virtual app "Landroid/content/Context;" "registerComponentCallbacks"
          "(Landroid/content/ComponentCallbacks;)V"
          callback)))))
(defjava "Landroid/content/Context;" "unregisterComponentCallbacks" "(Landroid/content/ComponentCallbacks;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((app (dex-invoke-virtual this "Landroid/content/Context;" "getApplicationContext" "()Landroid/content/Context;")))
      (when
        (and (dex-if-nez app) (dex-if-ne app this))
        (dex-invoke-virtual app "Landroid/content/Context;" "unregisterComponentCallbacks"
          "(Landroid/content/ComponentCallbacks;)V"
          callback)))))
(defjava "Landroid/content/Context;" "getText" "(I)Ljava/lang/CharSequence;" :ret :jobject :args
  ((res-id :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/content/Context;" "getResources" "()Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "getText"
        "(I)Ljava/lang/CharSequence;"
        res-id))))
(defjava "Landroid/content/Context;" "getString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((res-id :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/content/Context;" "getResources" "()Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "getString"
        "(I)Ljava/lang/String;"
        res-id))))
(defjava "Landroid/content/Context;" "getString" "(I[Ljava/lang/Object;)Ljava/lang/String;" :ret :jstring :args
  ((res-id :jint) (format-args :jarray))
  :access (:public :final :varargs)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/content/Context;" "getResources" "()Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "getString"
        "(I[Ljava/lang/Object;)Ljava/lang/String;"
        res-id
        format-args))))
(defjava "Landroid/content/Context;" "getColor" "(I)I" :ret :jint :args
  ((id :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/content/Context;" "getResources" "()Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "getColor"
        "(ILandroid/content/res/Resources$Theme;)I"
        id
        (dex-invoke-virtual this "Landroid/content/Context;" "getTheme"
          "()Landroid/content/res/Resources$Theme;")))))
(defjava "Landroid/content/Context;" "getDrawable" "(I)Landroid/graphics/drawable/Drawable;" :ret :jobject
  :args ((id :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/content/Context;" "getResources" "()Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "getDrawable"
        "(ILandroid/content/res/Resources$Theme;)Landroid/graphics/drawable/Drawable;"
        id
        (dex-invoke-virtual this "Landroid/content/Context;" "getTheme"
          "()Landroid/content/res/Resources$Theme;")))))
(defjava "Landroid/content/Context;" "getColorStateList" "(I)Landroid/content/res/ColorStateList;" :ret
  :jobject :args
  ((id :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/content/Context;" "getResources" "()Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "getColorStateList"
        "(ILandroid/content/res/Resources$Theme;)Landroid/content/res/ColorStateList;"
        id
        (dex-invoke-virtual this "Landroid/content/Context;" "getTheme"
          "()Landroid/content/res/Resources$Theme;")))))
(defjava "Landroid/content/Context;" "obtainStyledAttributes" "([I)Landroid/content/res/TypedArray;" :ret
  :jobject :args
  ((attrs :jarray))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/content/Context;" "getTheme"
          "()Landroid/content/res/Resources$Theme;")
        "Landroid/content/res/Resources$Theme;"
        "obtainStyledAttributes"
        "([I)Landroid/content/res/TypedArray;"
        attrs))))
(defjava "Landroid/content/Context;" "obtainStyledAttributes" "(I[I)Landroid/content/res/TypedArray;" :ret
  :jobject :args
  ((resid :jint) (attrs :jarray))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/content/Context;" "getTheme"
          "()Landroid/content/res/Resources$Theme;")
        "Landroid/content/res/Resources$Theme;"
        "obtainStyledAttributes"
        "(I[I)Landroid/content/res/TypedArray;"
        resid
        attrs))))
(defjava "Landroid/content/Context;" "obtainStyledAttributes"
  "(Landroid/util/AttributeSet;[I)Landroid/content/res/TypedArray;"
  :ret :jobject
  :args ((set :jobject) (attrs :jarray))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/content/Context;" "getTheme"
          "()Landroid/content/res/Resources$Theme;")
        "Landroid/content/res/Resources$Theme;"
        "obtainStyledAttributes"
        "(Landroid/util/AttributeSet;[III)Landroid/content/res/TypedArray;"
        set
        attrs
        0
        0))))
(defjava "Landroid/content/Context;" "obtainStyledAttributes"
  "(Landroid/util/AttributeSet;[III)Landroid/content/res/TypedArray;"
  :ret :jobject
  :args ((set :jobject) (attrs :jarray) (def-style-attr :jint) (def-style-res :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/content/Context;" "getTheme"
          "()Landroid/content/res/Resources$Theme;")
        "Landroid/content/res/Resources$Theme;"
        "obtainStyledAttributes"
        "(Landroid/util/AttributeSet;[III)Landroid/content/res/TypedArray;"
        set
        attrs
        def-style-attr
        def-style-res))))
(defjava "Landroid/content/Context;" "getSystemService" "(Ljava/lang/Class;)Ljava/lang/Object;" :ret :jobject
  :args ((service-class :jclass))
  :access (:public :final)
  (block method
    (let
      ((name (dex-invoke-virtual this "Landroid/content/Context;" "getSystemServiceName" "(Ljava/lang/Class;)Ljava/lang/String;" service-class)))
      (return-from method
        (if
          (dex-if-nez name)
          (dex-invoke-virtual this "Landroid/content/Context;" "getSystemService"
            "(Ljava/lang/String;)Ljava/lang/Object;"
            name)
          0)))))
(defjava "Landroid/content/Context;" "sendBroadcastAsUser" "(Landroid/content/Intent;Landroid/os/UserHandle;)V"
  :ret :void
  :args ((intent :jobject) (user :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/Context;" "sendBroadcast" "(Landroid/content/Intent;)V" intent)))
(defjava "Landroid/content/Context;" "bindService"
  "(Landroid/content/Intent;ILjava/util/concurrent/Executor;Landroid/content/ServiceConnection;)Z"
  :ret :jboolean
  :args ((service :jobject) (flags :jint) (executor :jobject) (conn :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/Context;" "bindService"
        "(Landroid/content/Intent;Landroid/content/ServiceConnection;I)Z"
        service
        conn
        flags))))
(defjava "Landroid/content/Context;" "bindIsolatedService"
  "(Landroid/content/Intent;ILjava/lang/String;Ljava/util/concurrent/Executor;Landroid/content/ServiceConnection;)Z"
  :ret :jboolean
  :args ((service :jobject) (flags :jint) (instance-name :jstring) (executor :jobject) (conn :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/Context;" "bindService"
        "(Landroid/content/Intent;Landroid/content/ServiceConnection;I)Z"
        service
        conn
        flags))))
(defjava "Landroid/content/Context;" "updateServiceGroup" "(Landroid/content/ServiceConnection;II)V" :ret :void
  :args ((conn :jobject) (group :jint) (importance :jint))
  :access (:public)
  (block method))
(defjava "Landroid/content/Context;" "lambda$sendOrderedBroadcast$0"
  "(Landroid/content/BroadcastReceiver;Landroid/content/BroadcastReceiver$PendingResult;Landroid/content/Intent;)V"
  :ret :void
  :args ((result-receiver :jobject) (result :jobject) (intent :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-virtual result-receiver "Landroid/content/BroadcastReceiver;" "setPendingResult"
      "(Landroid/content/BroadcastReceiver$PendingResult;)V"
      result)
    (dex-invoke-virtual result-receiver "Landroid/content/BroadcastReceiver;" "onReceive"
      "(Landroid/content/Context;Landroid/content/Intent;)V"
      this
      intent)))
(defjava-class "Landroid/content/ContextWrapper;" :super "Landroid/content/Context;" :access
  (:public)
  :source "android/content/ContextWrapper.java")
(defjava-field "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;" :type :jobject)
(defjava "Landroid/content/ContextWrapper;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((base :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/Context;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;" base)))
(defjava "Landroid/content/ContextWrapper;" "attachBaseContext" "(Landroid/content/Context;)V" :ret :void :args
  ((base :jobject))
  :access (:protected)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Base context already set"))
          %new-1)))
    (dex-iput-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;" base)))
(defjava "Landroid/content/ContextWrapper;" "getBaseContext" "()Landroid/content/Context;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;"))))
(defjava "Landroid/content/ContextWrapper;" "getAssets" "()Landroid/content/res/AssetManager;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getAssets"
        "()Landroid/content/res/AssetManager;"))))
(defjava "Landroid/content/ContextWrapper;" "getResources" "()Landroid/content/res/Resources;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getResources"
        "()Landroid/content/res/Resources;"))))
(defjava "Landroid/content/ContextWrapper;" "getPackageManager" "()Landroid/content/pm/PackageManager;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getPackageManager"
        "()Landroid/content/pm/PackageManager;"))))
(defjava "Landroid/content/ContextWrapper;" "getContentResolver" "()Landroid/content/ContentResolver;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getContentResolver"
        "()Landroid/content/ContentResolver;"))))
(defjava "Landroid/content/ContextWrapper;" "getMainLooper" "()Landroid/os/Looper;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getMainLooper"
        "()Landroid/os/Looper;"))))
(defjava "Landroid/content/ContextWrapper;" "getApplicationContext" "()Landroid/content/Context;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getApplicationContext"
        "()Landroid/content/Context;"))))
(defjava "Landroid/content/ContextWrapper;" "setTheme" "(I)V" :ret :void :args
  ((resid :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "setTheme"
      "(I)V"
      resid)))
(defjava "Landroid/content/ContextWrapper;" "getTheme" "()Landroid/content/res/Resources$Theme;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getTheme"
        "()Landroid/content/res/Resources$Theme;"))))
(defjava "Landroid/content/ContextWrapper;" "getClassLoader" "()Ljava/lang/ClassLoader;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getClassLoader"
        "()Ljava/lang/ClassLoader;"))))
(defjava "Landroid/content/ContextWrapper;" "getPackageName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getPackageName"
        "()Ljava/lang/String;"))))
(defjava "Landroid/content/ContextWrapper;" "getApplicationInfo" "()Landroid/content/pm/ApplicationInfo;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getApplicationInfo"
        "()Landroid/content/pm/ApplicationInfo;"))))
(defjava "Landroid/content/ContextWrapper;" "getPackageResourcePath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getPackageResourcePath"
        "()Ljava/lang/String;"))))
(defjava "Landroid/content/ContextWrapper;" "getPackageCodePath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getPackageCodePath"
        "()Ljava/lang/String;"))))
(defjava "Landroid/content/ContextWrapper;" "getSharedPreferences"
  "(Ljava/lang/String;I)Landroid/content/SharedPreferences;"
  :ret :jobject
  :args ((name :jstring) (mode :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getSharedPreferences"
        "(Ljava/lang/String;I)Landroid/content/SharedPreferences;"
        name
        mode))))
(defjava "Landroid/content/ContextWrapper;" "moveSharedPreferencesFrom"
  "(Landroid/content/Context;Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((source-context :jobject) (name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "moveSharedPreferencesFrom"
        "(Landroid/content/Context;Ljava/lang/String;)Z"
        source-context
        name))))
(defjava "Landroid/content/ContextWrapper;" "deleteSharedPreferences" "(Ljava/lang/String;)Z" :ret :jboolean
  :args ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "deleteSharedPreferences"
        "(Ljava/lang/String;)Z"
        name))))
(defjava "Landroid/content/ContextWrapper;" "openFileInput" "(Ljava/lang/String;)Ljava/io/FileInputStream;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "openFileInput"
        "(Ljava/lang/String;)Ljava/io/FileInputStream;"
        name))))
(defjava "Landroid/content/ContextWrapper;" "openFileOutput" "(Ljava/lang/String;I)Ljava/io/FileOutputStream;"
  :ret :jobject
  :args ((name :jstring) (mode :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "openFileOutput"
        "(Ljava/lang/String;I)Ljava/io/FileOutputStream;"
        name
        mode))))
(defjava "Landroid/content/ContextWrapper;" "deleteFile" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "deleteFile"
        "(Ljava/lang/String;)Z"
        name))))
(defjava "Landroid/content/ContextWrapper;" "getFileStreamPath" "(Ljava/lang/String;)Ljava/io/File;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getFileStreamPath"
        "(Ljava/lang/String;)Ljava/io/File;"
        name))))
(defjava "Landroid/content/ContextWrapper;" "getDataDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getDataDir"
        "()Ljava/io/File;"))))
(defjava "Landroid/content/ContextWrapper;" "getFilesDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getFilesDir"
        "()Ljava/io/File;"))))
(defjava "Landroid/content/ContextWrapper;" "getNoBackupFilesDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getNoBackupFilesDir"
        "()Ljava/io/File;"))))
(defjava "Landroid/content/ContextWrapper;" "getExternalFilesDir" "(Ljava/lang/String;)Ljava/io/File;" :ret
  :jobject :args
  ((type :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getExternalFilesDir"
        "(Ljava/lang/String;)Ljava/io/File;"
        type))))
(defjava "Landroid/content/ContextWrapper;" "getExternalFilesDirs" "(Ljava/lang/String;)[Ljava/io/File;" :ret
  :jarray :args
  ((type :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getExternalFilesDirs"
        "(Ljava/lang/String;)[Ljava/io/File;"
        type))))
(defjava "Landroid/content/ContextWrapper;" "getObbDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getObbDir"
        "()Ljava/io/File;"))))
(defjava "Landroid/content/ContextWrapper;" "getObbDirs" "()[Ljava/io/File;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getObbDirs"
        "()[Ljava/io/File;"))))
(defjava "Landroid/content/ContextWrapper;" "getCacheDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getCacheDir"
        "()Ljava/io/File;"))))
(defjava "Landroid/content/ContextWrapper;" "getCodeCacheDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getCodeCacheDir"
        "()Ljava/io/File;"))))
(defjava "Landroid/content/ContextWrapper;" "getExternalCacheDir" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getExternalCacheDir"
        "()Ljava/io/File;"))))
(defjava "Landroid/content/ContextWrapper;" "getExternalCacheDirs" "()[Ljava/io/File;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getExternalCacheDirs"
        "()[Ljava/io/File;"))))
(defjava "Landroid/content/ContextWrapper;" "getExternalMediaDirs" "()[Ljava/io/File;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getExternalMediaDirs"
        "()[Ljava/io/File;"))))
(defjava "Landroid/content/ContextWrapper;" "fileList" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "fileList"
        "()[Ljava/lang/String;"))))
(defjava "Landroid/content/ContextWrapper;" "getDir" "(Ljava/lang/String;I)Ljava/io/File;" :ret :jobject :args
  ((name :jstring) (mode :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getDir"
        "(Ljava/lang/String;I)Ljava/io/File;"
        name
        mode))))
(defjava "Landroid/content/ContextWrapper;" "openOrCreateDatabase"
  "(Ljava/lang/String;ILandroid/database/sqlite/SQLiteDatabase$CursorFactory;)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((name :jstring) (mode :jint) (factory :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "openOrCreateDatabase"
        "(Ljava/lang/String;ILandroid/database/sqlite/SQLiteDatabase$CursorFactory;)Landroid/database/sqlite/SQLiteDatabase;"
        name
        mode
        factory))))
(defjava "Landroid/content/ContextWrapper;" "openOrCreateDatabase"
  "(Ljava/lang/String;ILandroid/database/sqlite/SQLiteDatabase$CursorFactory;Landroid/database/DatabaseErrorHandler;)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((name :jstring) (mode :jint) (factory :jobject) (error-handler :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "openOrCreateDatabase"
        "(Ljava/lang/String;ILandroid/database/sqlite/SQLiteDatabase$CursorFactory;Landroid/database/DatabaseErrorHandler;)Landroid/database/sqlite/SQLiteDatabase;"
        name
        mode
        factory
        error-handler))))
(defjava "Landroid/content/ContextWrapper;" "moveDatabaseFrom" "(Landroid/content/Context;Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((source-context :jobject) (name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "moveDatabaseFrom"
        "(Landroid/content/Context;Ljava/lang/String;)Z"
        source-context
        name))))
(defjava "Landroid/content/ContextWrapper;" "deleteDatabase" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "deleteDatabase"
        "(Ljava/lang/String;)Z"
        name))))
(defjava "Landroid/content/ContextWrapper;" "getDatabasePath" "(Ljava/lang/String;)Ljava/io/File;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getDatabasePath"
        "(Ljava/lang/String;)Ljava/io/File;"
        name))))
(defjava "Landroid/content/ContextWrapper;" "databaseList" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "databaseList"
        "()[Ljava/lang/String;"))))
(defjava "Landroid/content/ContextWrapper;" "startActivity" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "startActivity"
      "(Landroid/content/Intent;)V"
      intent)))
(defjava "Landroid/content/ContextWrapper;" "startActivity" "(Landroid/content/Intent;Landroid/os/Bundle;)V"
  :ret :void
  :args ((intent :jobject) (options :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "startActivity"
      "(Landroid/content/Intent;Landroid/os/Bundle;)V"
      intent
      options)))
(defjava "Landroid/content/ContextWrapper;" "startActivities" "([Landroid/content/Intent;)V" :ret :void :args
  ((intents :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "startActivities"
      "([Landroid/content/Intent;)V"
      intents)))
(defjava "Landroid/content/ContextWrapper;" "startActivities" "([Landroid/content/Intent;Landroid/os/Bundle;)V"
  :ret :void
  :args ((intents :jarray) (options :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "startActivities"
      "([Landroid/content/Intent;Landroid/os/Bundle;)V"
      intents
      options)))
(defjava "Landroid/content/ContextWrapper;" "startIntentSender"
  "(Landroid/content/IntentSender;Landroid/content/Intent;III)V"
  :ret :void
  :args ((intent :jobject)
          (fill-in-intent :jobject)
          (flags-mask :jint)
          (flags-values :jint)
          (extra-flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "startIntentSender"
      "(Landroid/content/IntentSender;Landroid/content/Intent;III)V"
      intent
      fill-in-intent
      flags-mask
      flags-values
      extra-flags)))
(defjava "Landroid/content/ContextWrapper;" "sendBroadcast" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "sendBroadcast"
      "(Landroid/content/Intent;)V"
      intent)))
(defjava "Landroid/content/ContextWrapper;" "sendBroadcast" "(Landroid/content/Intent;Ljava/lang/String;)V"
  :ret :void
  :args ((intent :jobject) (receiver-permission :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "sendBroadcast"
      "(Landroid/content/Intent;Ljava/lang/String;)V"
      intent
      receiver-permission)))
(defjava "Landroid/content/ContextWrapper;" "sendOrderedBroadcast"
  "(Landroid/content/Intent;Ljava/lang/String;)V"
  :ret :void
  :args ((intent :jobject) (receiver-permission :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "sendOrderedBroadcast"
      "(Landroid/content/Intent;Ljava/lang/String;)V"
      intent
      receiver-permission)))
(defjava "Landroid/content/ContextWrapper;" "sendOrderedBroadcast"
  "(Landroid/content/Intent;Ljava/lang/String;Landroid/content/BroadcastReceiver;Landroid/os/Handler;ILjava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((intent :jobject)
          (receiver-permission :jstring)
          (result-receiver :jobject)
          (scheduler :jobject)
          (initial-code :jint)
          (initial-data :jstring)
          (initial-extras :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "sendOrderedBroadcast"
      "(Landroid/content/Intent;Ljava/lang/String;Landroid/content/BroadcastReceiver;Landroid/os/Handler;ILjava/lang/String;Landroid/os/Bundle;)V"
      intent
      receiver-permission
      result-receiver
      scheduler
      initial-code
      initial-data
      initial-extras)))
(defjava "Landroid/content/ContextWrapper;" "checkCallingOrSelfUriPermission" "(Landroid/net/Uri;I)I" :ret
  :jint :args
  ((uri :jobject) (mode-flags :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "checkCallingOrSelfUriPermission"
        "(Landroid/net/Uri;I)I"
        uri
        mode-flags))))
(defjava "Landroid/content/ContextWrapper;" "createContextForSplit"
  "(Ljava/lang/String;)Landroid/content/Context;"
  :ret :jobject
  :args ((split-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "createContextForSplit"
        "(Ljava/lang/String;)Landroid/content/Context;"
        split-name))))
(defjava "Landroid/content/ContextWrapper;" "createWindowContext"
  "(Landroid/view/Display;ILandroid/os/Bundle;)Landroid/content/Context;"
  :ret :jobject
  :args ((display :jobject) (type :jint) (options :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "createWindowContext"
        "(Landroid/view/Display;ILandroid/os/Bundle;)Landroid/content/Context;"
        display
        type
        options))))
(defjava "Landroid/content/ContextWrapper;" "registerReceiver"
  "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;)Landroid/content/Intent;"
  :ret :jobject
  :args ((receiver :jobject) (filter :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "registerReceiver"
        "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;)Landroid/content/Intent;"
        receiver
        filter))))
(defjava "Landroid/content/ContextWrapper;" "registerReceiver"
  "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;I)Landroid/content/Intent;"
  :ret :jobject
  :args ((receiver :jobject) (filter :jobject) (flags :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "registerReceiver"
        "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;I)Landroid/content/Intent;"
        receiver
        filter
        flags))))
(defjava "Landroid/content/ContextWrapper;" "registerReceiver"
  "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;Ljava/lang/String;Landroid/os/Handler;)Landroid/content/Intent;"
  :ret :jobject
  :args ((receiver :jobject) (filter :jobject) (broadcast-permission :jstring) (scheduler :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "registerReceiver"
        "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;Ljava/lang/String;Landroid/os/Handler;)Landroid/content/Intent;"
        receiver
        filter
        broadcast-permission
        scheduler))))
(defjava "Landroid/content/ContextWrapper;" "registerReceiver"
  "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;Ljava/lang/String;Landroid/os/Handler;I)Landroid/content/Intent;"
  :ret :jobject
  :args ((receiver :jobject)
          (filter :jobject)
          (broadcast-permission :jstring)
          (scheduler :jobject)
          (flags :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "registerReceiver"
        "(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;Ljava/lang/String;Landroid/os/Handler;I)Landroid/content/Intent;"
        receiver
        filter
        broadcast-permission
        scheduler
        flags))))
(defjava "Landroid/content/ContextWrapper;" "unregisterReceiver" "(Landroid/content/BroadcastReceiver;)V" :ret
  :void :args
  ((receiver :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "unregisterReceiver"
      "(Landroid/content/BroadcastReceiver;)V"
      receiver)))
(defjava "Landroid/content/ContextWrapper;" "startService"
  "(Landroid/content/Intent;)Landroid/content/ComponentName;"
  :ret :jobject
  :args ((service :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "startService"
        "(Landroid/content/Intent;)Landroid/content/ComponentName;"
        service))))
(defjava "Landroid/content/ContextWrapper;" "startForegroundService"
  "(Landroid/content/Intent;)Landroid/content/ComponentName;"
  :ret :jobject
  :args ((service :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "startForegroundService"
        "(Landroid/content/Intent;)Landroid/content/ComponentName;"
        service))))
(defjava "Landroid/content/ContextWrapper;" "stopService" "(Landroid/content/Intent;)Z" :ret :jboolean :args
  ((service :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "stopService"
        "(Landroid/content/Intent;)Z"
        service))))
(defjava "Landroid/content/ContextWrapper;" "bindService"
  "(Landroid/content/Intent;Landroid/content/ServiceConnection;I)Z"
  :ret :jboolean
  :args ((service :jobject) (conn :jobject) (flags :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "bindService"
        "(Landroid/content/Intent;Landroid/content/ServiceConnection;I)Z"
        service
        conn
        flags))))
(defjava "Landroid/content/ContextWrapper;" "unbindService" "(Landroid/content/ServiceConnection;)V" :ret :void
  :args ((conn :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "unbindService"
      "(Landroid/content/ServiceConnection;)V"
      conn)))
(defjava "Landroid/content/ContextWrapper;" "getSystemService" "(Ljava/lang/String;)Ljava/lang/Object;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getSystemService"
        "(Ljava/lang/String;)Ljava/lang/Object;"
        name))))
(defjava "Landroid/content/ContextWrapper;" "getSystemServiceName" "(Ljava/lang/Class;)Ljava/lang/String;" :ret
  :jstring :args
  ((service-class :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getSystemServiceName"
        "(Ljava/lang/Class;)Ljava/lang/String;"
        service-class))))
(defjava "Landroid/content/ContextWrapper;" "checkPermission" "(Ljava/lang/String;II)I" :ret :jint :args
  ((permission :jstring) (pid :jint) (uid :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "checkPermission"
        "(Ljava/lang/String;II)I"
        permission
        pid
        uid))))
(defjava "Landroid/content/ContextWrapper;" "checkCallingOrSelfPermission" "(Ljava/lang/String;)I" :ret :jint
  :args ((permission :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "checkCallingOrSelfPermission"
        "(Ljava/lang/String;)I"
        permission))))
(defjava "Landroid/content/ContextWrapper;" "checkSelfPermission" "(Ljava/lang/String;)I" :ret :jint :args
  ((permission :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "checkSelfPermission"
        "(Ljava/lang/String;)I"
        permission))))
(defjava "Landroid/content/ContextWrapper;" "checkCallingPermission" "(Ljava/lang/String;)I" :ret :jint :args
  ((permission :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "checkCallingPermission"
        "(Ljava/lang/String;)I"
        permission))))
(defjava "Landroid/content/ContextWrapper;" "enforceCallingOrSelfPermission"
  "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((permission :jstring) (message :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "enforceCallingOrSelfPermission"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      permission
      message)))
(defjava "Landroid/content/ContextWrapper;" "checkUriPermission" "(Landroid/net/Uri;III)I" :ret :jint :args
  ((uri :jobject) (pid :jint) (uid :jint) (mode-flags :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "checkUriPermission"
        "(Landroid/net/Uri;III)I"
        uri
        pid
        uid
        mode-flags))))
(defjava "Landroid/content/ContextWrapper;" "grantUriPermission" "(Ljava/lang/String;Landroid/net/Uri;I)V" :ret
  :void :args
  ((to-package :jstring) (uri :jobject) (mode-flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "grantUriPermission"
      "(Ljava/lang/String;Landroid/net/Uri;I)V"
      to-package
      uri
      mode-flags)))
(defjava "Landroid/content/ContextWrapper;" "revokeUriPermission" "(Landroid/net/Uri;I)V" :ret :void :args
  ((uri :jobject) (mode-flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "revokeUriPermission"
      "(Landroid/net/Uri;I)V"
      uri
      mode-flags)))
(defjava "Landroid/content/ContextWrapper;" "createPackageContext"
  "(Ljava/lang/String;I)Landroid/content/Context;"
  :ret :jobject
  :args ((package-name :jstring) (flags :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "createPackageContext"
        "(Ljava/lang/String;I)Landroid/content/Context;"
        package-name
        flags))))
(defjava "Landroid/content/ContextWrapper;" "createConfigurationContext"
  "(Landroid/content/res/Configuration;)Landroid/content/Context;"
  :ret :jobject
  :args ((override-configuration :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "createConfigurationContext"
        "(Landroid/content/res/Configuration;)Landroid/content/Context;"
        override-configuration))))
(defjava "Landroid/content/ContextWrapper;" "createDisplayContext"
  "(Landroid/view/Display;)Landroid/content/Context;"
  :ret :jobject
  :args ((display :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "createDisplayContext"
        "(Landroid/view/Display;)Landroid/content/Context;"
        display))))
(defjava "Landroid/content/ContextWrapper;" "createDeviceProtectedStorageContext" "()Landroid/content/Context;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "createDeviceProtectedStorageContext"
        "()Landroid/content/Context;"))))
(defjava "Landroid/content/ContextWrapper;" "isDeviceProtectedStorage" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "isDeviceProtectedStorage"
        "()Z"))))
(defjava "Landroid/content/ContextWrapper;" "getMainExecutor" "()Ljava/util/concurrent/Executor;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getMainExecutor"
        "()Ljava/util/concurrent/Executor;"))))
(defjava "Landroid/content/ContextWrapper;" "getOpPackageName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getOpPackageName"
        "()Ljava/lang/String;"))))
(defjava "Landroid/content/ContextWrapper;" "getAttributionTag" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getAttributionTag"
        "()Ljava/lang/String;"))))
(defjava "Landroid/content/ContextWrapper;" "getAttributionSource" "()Landroid/content/AttributionSource;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getAttributionSource"
        "()Landroid/content/AttributionSource;"))))
(defjava "Landroid/content/ContextWrapper;" "isRestricted" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "isRestricted"
        "()Z"))))
(defjava "Landroid/content/ContextWrapper;" "getDisplay" "()Landroid/view/Display;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getDisplay"
        "()Landroid/view/Display;"))))
(defjava "Landroid/content/ContextWrapper;" "registerComponentCallbacks"
  "(Landroid/content/ComponentCallbacks;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "registerComponentCallbacks"
      "(Landroid/content/ComponentCallbacks;)V"
      callback)))
(defjava "Landroid/content/ContextWrapper;" "unregisterComponentCallbacks"
  "(Landroid/content/ComponentCallbacks;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/ContextWrapper;" "mBase" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "unregisterComponentCallbacks"
      "(Landroid/content/ComponentCallbacks;)V"
      callback)))
(defjava-class "Landroid/content/DialogInterface;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/content/DialogInterface.java")
(defjava-field "Landroid/content/DialogInterface;" "BUTTON_POSITIVE" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/content/DialogInterface;" "BUTTON_NEGATIVE" "I" :type :jint :access
  (:public :static :final)
  :value -2)
(defjava-field "Landroid/content/DialogInterface;" "BUTTON_NEUTRAL" "I" :type :jint :access
  (:public :static :final)
  :value -3)
(defjava "Landroid/content/DialogInterface;" "cancel" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Landroid/content/DialogInterface;" "dismiss" "()V" :ret :void :args () :access (:public :abstract))
(defjava-class "Landroid/content/DialogInterface$OnCancelListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/content/DialogInterface.java"
  :outer "Landroid/content/DialogInterface;")
(defjava "Landroid/content/DialogInterface$OnCancelListener;" "onCancel" "(Landroid/content/DialogInterface;)V"
  :ret :void
  :args ((dialog :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/content/DialogInterface$OnDismissListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/content/DialogInterface.java"
  :outer "Landroid/content/DialogInterface;")
(defjava "Landroid/content/DialogInterface$OnDismissListener;" "onDismiss"
  "(Landroid/content/DialogInterface;)V"
  :ret :void
  :args ((dialog :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/content/DialogInterface$OnShowListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/content/DialogInterface.java"
  :outer "Landroid/content/DialogInterface;")
(defjava "Landroid/content/DialogInterface$OnShowListener;" "onShow" "(Landroid/content/DialogInterface;)V"
  :ret :void
  :args ((dialog :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/content/DialogInterface$OnClickListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/content/DialogInterface.java"
  :outer "Landroid/content/DialogInterface;")
(defjava "Landroid/content/DialogInterface$OnClickListener;" "onClick" "(Landroid/content/DialogInterface;I)V"
  :ret :void
  :args ((dialog :jobject) (which :jint))
  :access (:public :abstract))
(defjava-class "Landroid/content/DialogInterface$OnMultiChoiceClickListener;" :super "Ljava/lang/Object;"
  :access (:public :static :abstract :interface)
  :source "android/content/DialogInterface.java"
  :outer "Landroid/content/DialogInterface;")
(defjava "Landroid/content/DialogInterface$OnMultiChoiceClickListener;" "onClick"
  "(Landroid/content/DialogInterface;IZ)V"
  :ret :void
  :args ((dialog :jobject) (which :jint) (is-checked :jboolean))
  :access (:public :abstract))
(defjava-class "Landroid/content/DialogInterface$OnKeyListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/content/DialogInterface.java"
  :outer "Landroid/content/DialogInterface;")
(defjava "Landroid/content/DialogInterface$OnKeyListener;" "onKey"
  "(Landroid/content/DialogInterface;ILandroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((dialog :jobject) (key-code :jint) (event :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/content/Intent;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;" "Ljava/lang/Cloneable;")
  :access (:public)
  :source "android/content/Intent.java")
(defjava-field "Landroid/content/Intent;" "ACTION_MAIN" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.MAIN"))
(defjava-field "Landroid/content/Intent;" "ACTION_VIEW" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.VIEW"))
(defjava-field "Landroid/content/Intent;" "ACTION_SEND" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.SEND"))
(defjava-field "Landroid/content/Intent;" "ACTION_SENDTO" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.SENDTO"))
(defjava-field "Landroid/content/Intent;" "ACTION_EDIT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.EDIT"))
(defjava-field "Landroid/content/Intent;" "ACTION_PICK" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.PICK"))
(defjava-field "Landroid/content/Intent;" "ACTION_GET_CONTENT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.GET_CONTENT"))
(defjava-field "Landroid/content/Intent;" "ACTION_OPEN_DOCUMENT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.OPEN_DOCUMENT"))
(defjava-field "Landroid/content/Intent;" "ACTION_CREATE_DOCUMENT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.CREATE_DOCUMENT"))
(defjava-field "Landroid/content/Intent;" "ACTION_CHOOSER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.CHOOSER"))
(defjava-field "Landroid/content/Intent;" "ACTION_OPEN_DOCUMENT_TREE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.action.OPEN_DOCUMENT_TREE"))
(defjava-field "Landroid/content/Intent;" "ACTION_BOOT_COMPLETED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.BOOT_COMPLETED"))
(defjava-field "Landroid/content/Intent;" "ACTION_TIME_CHANGED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.TIME_SET"))
(defjava-field "Landroid/content/Intent;" "ACTION_TIMEZONE_CHANGED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.TIMEZONE_CHANGED"))
(defjava-field "Landroid/content/Intent;" "ACTION_LOCALE_CHANGED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.LOCALE_CHANGED"))
(defjava-field "Landroid/content/Intent;" "ACTION_CONFIGURATION_CHANGED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.action.CONFIGURATION_CHANGED"))
(defjava-field "Landroid/content/Intent;" "ACTION_SCREEN_ON" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.SCREEN_ON"))
(defjava-field "Landroid/content/Intent;" "ACTION_SCREEN_OFF" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.SCREEN_OFF"))
(defjava-field "Landroid/content/Intent;" "ACTION_POWER_CONNECTED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.ACTION_POWER_CONNECTED"))
(defjava-field "Landroid/content/Intent;" "ACTION_POWER_DISCONNECTED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.action.ACTION_POWER_DISCONNECTED"))
(defjava-field "Landroid/content/Intent;" "ACTION_BATTERY_CHANGED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.BATTERY_CHANGED"))
(defjava-field "Landroid/content/Intent;" "ACTION_BATTERY_LOW" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.BATTERY_LOW"))
(defjava-field "Landroid/content/Intent;" "ACTION_BATTERY_OKAY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.BATTERY_OKAY"))
(defjava-field "Landroid/content/Intent;" "ACTION_DEVICE_STORAGE_LOW" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.action.DEVICE_STORAGE_LOW"))
(defjava-field "Landroid/content/Intent;" "ACTION_DEVICE_STORAGE_OK" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.action.DEVICE_STORAGE_OK"))
(defjava-field "Landroid/content/Intent;" "ACTION_PACKAGE_REPLACED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.PACKAGE_REPLACED"))
(defjava-field "Landroid/content/Intent;" "ACTION_MY_PACKAGE_REPLACED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.action.MY_PACKAGE_REPLACED"))
(defjava-field "Landroid/content/Intent;" "ACTION_CLOSE_SYSTEM_DIALOGS" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.action.CLOSE_SYSTEM_DIALOGS"))
(defjava-field "Landroid/content/Intent;" "ACTION_DIAL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.DIAL"))
(defjava-field "Landroid/content/Intent;" "ACTION_INSERT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.INSERT"))
(defjava-field "Landroid/content/Intent;" "ACTION_DELETE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.DELETE"))
(defjava-field "Landroid/content/Intent;" "ACTION_APPLICATION_DETAILS_SETTINGS" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.settings.APPLICATION_DETAILS_SETTINGS"))
(defjava-field "Landroid/content/Intent;" "CATEGORY_DEFAULT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.category.DEFAULT"))
(defjava-field "Landroid/content/Intent;" "CATEGORY_LAUNCHER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.category.LAUNCHER"))
(defjava-field "Landroid/content/Intent;" "CATEGORY_BROWSABLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.category.BROWSABLE"))
(defjava-field "Landroid/content/Intent;" "CATEGORY_OPENABLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.category.OPENABLE"))
(defjava-field "Landroid/content/Intent;" "CATEGORY_HOME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.category.HOME"))
(defjava-field "Landroid/content/Intent;" "CATEGORY_LEANBACK_LAUNCHER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.category.LEANBACK_LAUNCHER"))
(defjava-field "Landroid/content/Intent;" "EXTRA_TEXT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.TEXT"))
(defjava-field "Landroid/content/Intent;" "EXTRA_SUBJECT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.SUBJECT"))
(defjava-field "Landroid/content/Intent;" "EXTRA_STREAM" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.STREAM"))
(defjava-field "Landroid/content/Intent;" "EXTRA_TITLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.TITLE"))
(defjava-field "Landroid/content/Intent;" "EXTRA_INTENT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.INTENT"))
(defjava-field "Landroid/content/Intent;" "EXTRA_EMAIL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.EMAIL"))
(defjava-field "Landroid/content/Intent;" "EXTRA_MIME_TYPES" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.MIME_TYPES"))
(defjava-field "Landroid/content/Intent;" "EXTRA_ALLOW_MULTIPLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.ALLOW_MULTIPLE"))
(defjava-field "Landroid/content/Intent;" "EXTRA_LOCAL_ONLY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.LOCAL_ONLY"))
(defjava-field "Landroid/content/Intent;" "EXTRA_HTML_TEXT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.HTML_TEXT"))
(defjava-field "Landroid/content/Intent;" "EXTRA_CHOOSER_TARGETS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.CHOOSER_TARGETS"))
(defjava-field "Landroid/content/Intent;" "EXTRA_INITIAL_INTENTS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.INITIAL_INTENTS"))
(defjava-field "Landroid/content/Intent;" "EXTRA_PACKAGE_NAME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.PACKAGE_NAME"))
(defjava-field "Landroid/content/Intent;" "FLAG_GRANT_READ_URI_PERMISSION" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/Intent;" "FLAG_GRANT_WRITE_URI_PERMISSION" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/Intent;" "FLAG_FROM_BACKGROUND" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/Intent;" "FLAG_DEBUG_LOG_RESOLUTION" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/content/Intent;" "FLAG_EXCLUDE_STOPPED_PACKAGES" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/content/Intent;" "FLAG_INCLUDE_STOPPED_PACKAGES" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/content/Intent;" "FLAG_GRANT_PERSISTABLE_URI_PERMISSION" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/content/Intent;" "FLAG_GRANT_PREFIX_URI_PERMISSION" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_NO_HISTORY" "I" :type :jint :access
  (:public :static :final)
  :value 1073741824)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_SINGLE_TOP" "I" :type :jint :access
  (:public :static :final)
  :value 536870912)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_NEW_TASK" "I" :type :jint :access
  (:public :static :final)
  :value 268435456)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_MULTIPLE_TASK" "I" :type :jint :access
  (:public :static :final)
  :value 134217728)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_CLEAR_TOP" "I" :type :jint :access
  (:public :static :final)
  :value 67108864)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_FORWARD_RESULT" "I" :type :jint :access
  (:public :static :final)
  :value 33554432)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS" "I" :type :jint :access
  (:public :static :final)
  :value 8388608)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_REORDER_TO_FRONT" "I" :type :jint :access
  (:public :static :final)
  :value 131072)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_NO_ANIMATION" "I" :type :jint :access
  (:public :static :final)
  :value 65536)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_CLEAR_TASK" "I" :type :jint :access
  (:public :static :final)
  :value 32768)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_TASK_ON_HOME" "I" :type :jint :access
  (:public :static :final)
  :value 16384)
(defjava-field "Landroid/content/Intent;" "FLAG_ACTIVITY_NEW_DOCUMENT" "I" :type :jint :access
  (:public :static :final)
  :value 524288)
(defjava-field "Landroid/content/Intent;" "FLAG_RECEIVER_REGISTERED_ONLY" "I" :type :jint :access
  (:public :static :final)
  :value 1073741824)
(defjava-field "Landroid/content/Intent;" "FLAG_RECEIVER_FOREGROUND" "I" :type :jint :access
  (:public :static :final)
  :value 268435456)
(defjava-field "Landroid/content/Intent;" "FILL_IN_ACTION" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/Intent;" "FILL_IN_DATA" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/Intent;" "FILL_IN_CATEGORIES" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/Intent;" "FILL_IN_COMPONENT" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/content/Intent;" "FILL_IN_PACKAGE" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/content/Intent;" "URI_INTENT_SCHEME" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/Intent;" "action" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/content/Intent;" "type" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/content/Intent;" "pkg" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/content/Intent;" "identifier" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/content/Intent;" "data" "Landroid/net/Uri;" :type :jobject :access (:private))
(defjava-field "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;" :type :jobject :access
  (:private))
(defjava-field "Landroid/content/Intent;" "flags" "I" :type :jint :access (:private))
(defjava-field "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;" :type :jobject :access
  (:private))
(defjava-field "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;" :type :jobject :access (:private))
(defjava-field "Landroid/content/Intent;" "clipData" "Landroid/content/ClipData;" :type :jobject :access
  (:private))
(defjava-field "Landroid/content/Intent;" "selector" "Landroid/content/Intent;" :type :jobject :access
  (:private))
(defjava-field "Landroid/content/Intent;" "sourceBounds" "Landroid/graphics/Rect;" :type :jobject :access
  (:private))
(defjava-field "Landroid/content/Intent;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/content/Intent;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/Intent;" "<init>" "(Landroid/content/Intent;)V" :ret :void :args
  ((o :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/Intent;" "action" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/Intent;" "type" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/Intent;" "pkg" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/Intent;" "pkg" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;"
      (dex-iget-object o "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))
    (dex-iput-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"
      (dex-iget-object o "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"))
    (dex-iput this "Landroid/content/Intent;" "flags" "I" (dex-iget o "Landroid/content/Intent;" "flags" "I"))
    (dex-iput-object this "Landroid/content/Intent;" "identifier" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/Intent;" "identifier" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/Intent;" "clipData" "Landroid/content/ClipData;"
      (dex-iget-object o "Landroid/content/Intent;" "clipData" "Landroid/content/ClipData;"))
    (when
      (dex-if-nez (dex-iget-object o "Landroid/content/Intent;" "sourceBounds" "Landroid/graphics/Rect;"))
      (dex-iput-object this "Landroid/content/Intent;" "sourceBounds" "Landroid/graphics/Rect;"
        (let
          ((%new-1 (dex-new-instance "Landroid/graphics/Rect;")))
          (dex-invoke-direct %new-1 "Landroid/graphics/Rect;" "<init>" "(Landroid/graphics/Rect;)V"
            (dex-iget-object o "Landroid/content/Intent;" "sourceBounds" "Landroid/graphics/Rect;"))
          %new-1)))
    (when
      (dex-if-nez (dex-iget-object o "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;"))
      (dex-iput-object this "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;"
        (let
          ((%new-2 (dex-new-instance "Ljava/util/TreeSet;")))
          (dex-invoke-direct %new-2 "Ljava/util/TreeSet;" "<init>" "(Ljava/util/SortedSet;)V"
            (dex-iget-object o "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;"))
          %new-2)))
    (when
      (dex-if-nez (dex-iget-object o "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
      (dex-iput-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"
        (let
          ((%new-3 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-3 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V"
            (dex-iget-object o "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
          %new-3)))))
(defjava "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((action :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;" action)))
(defjava "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;Landroid/net/Uri;)V" :ret :void :args
  ((action :jstring) (uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;" action)
    (dex-iput-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;" uri)))
(defjava "Landroid/content/Intent;" "<init>" "(Landroid/content/Context;Ljava/lang/Class;)V" :ret :void :args
  ((package-context :jobject) (cls :jclass))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/ComponentName;")))
        (dex-invoke-direct %new-1 "Landroid/content/ComponentName;" "<init>"
          "(Landroid/content/Context;Ljava/lang/Class;)V"
          package-context
          cls)
        %new-1))))
(defjava "Landroid/content/Intent;" "<init>"
  "(Ljava/lang/String;Landroid/net/Uri;Landroid/content/Context;Ljava/lang/Class;)V"
  :ret :void
  :args ((action :jstring) (uri :jobject) (package-context :jobject) (cls :jclass))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;Landroid/net/Uri;)V" action
      uri)
    (dex-iput-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/ComponentName;")))
        (dex-invoke-direct %new-1 "Landroid/content/ComponentName;" "<init>"
          "(Landroid/content/Context;Ljava/lang/Class;)V"
          package-context
          cls)
        %new-1))))
(defjava "Landroid/content/Intent;" "createChooser"
  "(Landroid/content/Intent;Ljava/lang/CharSequence;)Landroid/content/Intent;"
  :ret :jobject
  :args ((target :jobject) (title :jobject))
  :access (:public :static)
  (block method
    (let
      ((i (let ((%new-1 (dex-new-instance "Landroid/content/Intent;"))) (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;)V" (dex-sget-object "Landroid/content/Intent;" "ACTION_CHOOSER" "Ljava/lang/String;")) %new-1)))
      (dex-invoke-virtual i "Landroid/content/Intent;" "putExtra"
        "(Ljava/lang/String;Landroid/os/Parcelable;)Landroid/content/Intent;"
        (dex-sget-object "Landroid/content/Intent;" "EXTRA_INTENT" "Ljava/lang/String;")
        target)
      (return-from method i))))
(defjava "Landroid/content/Intent;" "createChooser"
  "(Landroid/content/Intent;Ljava/lang/CharSequence;Landroid/content/IntentSender;)Landroid/content/Intent;"
  :ret :jobject
  :args ((target :jobject) (title :jobject) (sender :jobject))
  :access (:public :static)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/Intent;" "createChooser" "(Landroid/content/Intent;Ljava/lang/CharSequence;)Landroid/content/Intent;" target title)))
      (when
        (dex-if-nez title)
        (dex-invoke-virtual i "Landroid/content/Intent;" "putExtra"
          "(Ljava/lang/String;Ljava/lang/CharSequence;)Landroid/content/Intent;"
          (dex-sget-object "Landroid/content/Intent;" "EXTRA_TITLE" "Ljava/lang/String;")
          title))
      (return-from method i))))
(defjava "Landroid/content/Intent;" "makeMainActivity"
  "(Landroid/content/ComponentName;)Landroid/content/Intent;"
  :ret :jobject
  :args ((main-activity :jobject))
  :access (:public :static)
  (block method
    (let
      ((i (let ((%new-1 (dex-new-instance "Landroid/content/Intent;"))) (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;)V" (dex-sget-object "Landroid/content/Intent;" "ACTION_MAIN" "Ljava/lang/String;")) %new-1)))
      (dex-invoke-virtual i "Landroid/content/Intent;" "setComponent"
        "(Landroid/content/ComponentName;)Landroid/content/Intent;"
        main-activity)
      (dex-invoke-virtual i "Landroid/content/Intent;" "addCategory"
        "(Ljava/lang/String;)Landroid/content/Intent;"
        (dex-sget-object "Landroid/content/Intent;" "CATEGORY_LAUNCHER" "Ljava/lang/String;"))
      (return-from method i))))
(defjava "Landroid/content/Intent;" "makeMainSelectorActivity"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;"
  :ret :jobject
  :args ((selector-action :jstring) (selector-category :jstring))
  :access (:public :static)
  (block method
    (let
      ((i (let ((%new-1 (dex-new-instance "Landroid/content/Intent;"))) (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;)V" (dex-sget-object "Landroid/content/Intent;" "ACTION_MAIN" "Ljava/lang/String;")) %new-1)))
      (dex-invoke-virtual i "Landroid/content/Intent;" "addCategory"
        "(Ljava/lang/String;)Landroid/content/Intent;"
        (dex-sget-object "Landroid/content/Intent;" "CATEGORY_LAUNCHER" "Ljava/lang/String;"))
      (let
        ((selector (let ((%new-2 (dex-new-instance "Landroid/content/Intent;"))) (dex-invoke-direct %new-2 "Landroid/content/Intent;" "<init>" "()V") %new-2)))
        (dex-invoke-virtual selector "Landroid/content/Intent;" "setAction"
          "(Ljava/lang/String;)Landroid/content/Intent;"
          selector-action)
        (dex-invoke-virtual selector "Landroid/content/Intent;" "addCategory"
          "(Ljava/lang/String;)Landroid/content/Intent;"
          selector-category)
        (dex-invoke-virtual i "Landroid/content/Intent;" "setSelector" "(Landroid/content/Intent;)V" selector)
        (return-from method i)))))
(defjava "Landroid/content/Intent;" "parseUri" "(Ljava/lang/String;I)Landroid/content/Intent;" :ret :jobject
  :args ((uri :jstring) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/Intent;")))
        (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;Landroid/net/Uri;)V"
          (dex-sget-object "Landroid/content/Intent;" "ACTION_VIEW" "Ljava/lang/String;")
          (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;" uri))
        %new-1))))
(defjava "Landroid/content/Intent;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/Intent;")))
        (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "(Landroid/content/Intent;)V" this)
        %new-1))))
(defjava "Landroid/content/Intent;" "cloneFilter" "()Landroid/content/Intent;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((i (let ((%new-1 (dex-new-instance "Landroid/content/Intent;"))) (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "()V") %new-1)))
      (dex-iput-object i "Landroid/content/Intent;" "action" "Ljava/lang/String;"
        (dex-iget-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;"))
      (dex-iput-object i "Landroid/content/Intent;" "data" "Landroid/net/Uri;"
        (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))
      (dex-iput-object i "Landroid/content/Intent;" "type" "Ljava/lang/String;"
        (dex-iget-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;"))
      (dex-iput-object i "Landroid/content/Intent;" "pkg" "Ljava/lang/String;"
        (dex-iget-object this "Landroid/content/Intent;" "pkg" "Ljava/lang/String;"))
      (dex-iput-object i "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"
        (dex-iget-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"))
      (return-from method i))))
(defjava "Landroid/content/Intent;" "getAction" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;"))))
(defjava "Landroid/content/Intent;" "setAction" "(Ljava/lang/String;)Landroid/content/Intent;" :ret :jobject
  :args ((action :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;" action)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "getData" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))))
(defjava "Landroid/content/Intent;" "getDataString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;")
          "Landroid/net/Uri;"
          "toString"
          "()Ljava/lang/String;")
        0))))
(defjava "Landroid/content/Intent;" "getScheme" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;")
          "Landroid/net/Uri;"
          "getScheme"
          "()Ljava/lang/String;")
        0))))
(defjava "Landroid/content/Intent;" "setData" "(Landroid/net/Uri;)Landroid/content/Intent;" :ret :jobject :args
  ((data :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;" data)
    (dex-iput-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;" 0)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "setDataAndNormalize" "(Landroid/net/Uri;)Landroid/content/Intent;" :ret
  :jobject :args
  ((data :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/Intent;" "setData"
        "(Landroid/net/Uri;)Landroid/content/Intent;"
        data))))
(defjava "Landroid/content/Intent;" "getType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/content/Intent;" "setType" "(Ljava/lang/String;)Landroid/content/Intent;" :ret :jobject
  :args ((type :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;" type)
    (dex-iput-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;" 0)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "setTypeAndNormalize" "(Ljava/lang/String;)Landroid/content/Intent;" :ret
  :jobject :args
  ((type :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/Intent;" "setType"
        "(Ljava/lang/String;)Landroid/content/Intent;"
        type))))
(defjava "Landroid/content/Intent;" "setDataAndType"
  "(Landroid/net/Uri;Ljava/lang/String;)Landroid/content/Intent;"
  :ret :jobject
  :args ((data :jobject) (type :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;" data)
    (dex-iput-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;" type)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "resolveType" "(Landroid/content/Context;)Ljava/lang/String;" :ret :jstring
  :args ((context :jobject))
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/content/Intent;" "resolveType" "(Landroid/content/ContentResolver;)Ljava/lang/String;" :ret
  :jstring :args
  ((resolver :jobject))
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/content/Intent;" "resolveTypeIfNeeded"
  "(Landroid/content/ContentResolver;)Ljava/lang/String;"
  :ret :jstring
  :args ((resolver :jobject))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"))
        (dex-iget-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;")
        (dex-invoke-virtual this "Landroid/content/Intent;" "resolveType"
          "(Landroid/content/ContentResolver;)Ljava/lang/String;"
          resolver)))))
(defjava "Landroid/content/Intent;" "getSourceBounds" "()Landroid/graphics/Rect;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/Intent;" "sourceBounds" "Landroid/graphics/Rect;"))))
(defjava "Landroid/content/Intent;" "setSourceBounds" "(Landroid/graphics/Rect;)V" :ret :void :args
  ((r :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "sourceBounds" "Landroid/graphics/Rect;"
      (if
        (dex-if-nez r)
        (let
          ((%new-1 (dex-new-instance "Landroid/graphics/Rect;")))
          (dex-invoke-direct %new-1 "Landroid/graphics/Rect;" "<init>" "(Landroid/graphics/Rect;)V" r)
          %new-1)
        0))))
(defjava "Landroid/content/Intent;" "getPackage" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/Intent;" "pkg" "Ljava/lang/String;"))))
(defjava "Landroid/content/Intent;" "setPackage" "(Ljava/lang/String;)Landroid/content/Intent;" :ret :jobject
  :args ((package-name :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "pkg" "Ljava/lang/String;" package-name)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "getComponent" "()Landroid/content/ComponentName;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"))))
(defjava "Landroid/content/Intent;" "setComponent" "(Landroid/content/ComponentName;)Landroid/content/Intent;"
  :ret :jobject
  :args ((component :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;" component)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "setClassName"
  "(Landroid/content/Context;Ljava/lang/String;)Landroid/content/Intent;"
  :ret :jobject
  :args ((package-context :jobject) (class-name :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/ComponentName;")))
        (dex-invoke-direct %new-1 "Landroid/content/ComponentName;" "<init>"
          "(Landroid/content/Context;Ljava/lang/String;)V"
          package-context
          class-name)
        %new-1))
    (return-from method this)))
(defjava "Landroid/content/Intent;" "setClassName"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;"
  :ret :jobject
  :args ((package-name :jstring) (class-name :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/ComponentName;")))
        (dex-invoke-direct %new-1 "Landroid/content/ComponentName;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;)V"
          package-name
          class-name)
        %new-1))
    (return-from method this)))
(defjava "Landroid/content/Intent;" "setClass"
  "(Landroid/content/Context;Ljava/lang/Class;)Landroid/content/Intent;"
  :ret :jobject
  :args ((package-context :jobject) (cls :jclass))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/ComponentName;")))
        (dex-invoke-direct %new-1 "Landroid/content/ComponentName;" "<init>"
          "(Landroid/content/Context;Ljava/lang/Class;)V"
          package-context
          cls)
        %new-1))
    (return-from method this)))
(defjava "Landroid/content/Intent;" "resolveActivity"
  "(Landroid/content/pm/PackageManager;)Landroid/content/ComponentName;"
  :ret :jobject
  :args ((pm :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"))))
(defjava "Landroid/content/Intent;" "resolveActivityInfo"
  "(Landroid/content/pm/PackageManager;I)Landroid/content/pm/ActivityInfo;"
  :ret :jobject
  :args ((pm :jobject) (flags :jint))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"))
      (dex-try
        (return-from method
          (dex-invoke-virtual pm "Landroid/content/pm/PackageManager;" "getActivityInfo"
            "(Landroid/content/ComponentName;I)Landroid/content/pm/ActivityInfo;"
            (dex-iget-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;")
            flags))
        (:catch ("Landroid/content/pm/PackageManager$NameNotFoundException;") e (return-from method 0))))
    (let
      ((info (dex-invoke-virtual pm "Landroid/content/pm/PackageManager;" "resolveActivity" "(Landroid/content/Intent;I)Landroid/content/pm/ResolveInfo;" this (dex-or-int flags (dex-sget "Landroid/content/pm/PackageManager;" "MATCH_DEFAULT_ONLY" "I")))))
      (return-from method
        (if
          (dex-if-nez info)
          (dex-iget-object info "Landroid/content/pm/ResolveInfo;" "activityInfo"
            "Landroid/content/pm/ActivityInfo;")
          0)))))
(defjava "Landroid/content/Intent;" "getFlags" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/content/Intent;" "flags" "I"))))
(defjava "Landroid/content/Intent;" "setFlags" "(I)Landroid/content/Intent;" :ret :jobject :args
  ((flags :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/content/Intent;" "flags" "I" flags) (return-from method this)))
(defjava "Landroid/content/Intent;" "addFlags" "(I)Landroid/content/Intent;" :ret :jobject :args
  ((flags :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/content/Intent;" "flags" "I"
      (dex-or-int (dex-iget this "Landroid/content/Intent;" "flags" "I") flags))
    (return-from method this)))
(defjava "Landroid/content/Intent;" "removeFlags" "(I)V" :ret :void :args
  ((flags :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/content/Intent;" "flags" "I"
      (dex-and-int (dex-iget this "Landroid/content/Intent;" "flags" "I") (dex-not-int flags)))))
(defjava "Landroid/content/Intent;" "getIdentifier" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/Intent;" "identifier" "Ljava/lang/String;"))))
(defjava "Landroid/content/Intent;" "setIdentifier" "(Ljava/lang/String;)Landroid/content/Intent;" :ret
  :jobject :args
  ((identifier :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "identifier" "Ljava/lang/String;" identifier)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "hasCategory" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((category :jstring))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;"))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;")
              "Ljava/util/TreeSet;"
              "contains"
              "(Ljava/lang/Object;)Z"
              category)))))))
(defjava "Landroid/content/Intent;" "getCategories" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;"))))
(defjava "Landroid/content/Intent;" "addCategory" "(Ljava/lang/String;)Landroid/content/Intent;" :ret :jobject
  :args ((category :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;"))
      (dex-iput-object this "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;"
        (let
          ((%new-1 (dex-new-instance "Ljava/util/TreeSet;")))
          (dex-invoke-direct %new-1 "Ljava/util/TreeSet;" "<init>" "()V")
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;")
      "Ljava/util/TreeSet;"
      "add"
      "(Ljava/lang/Object;)Z"
      category)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "removeCategory" "(Ljava/lang/String;)V" :ret :void :args
  ((category :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;")
        "Ljava/util/TreeSet;"
        "remove"
        "(Ljava/lang/Object;)Z"
        category))))
(defjava "Landroid/content/Intent;" "getSelector" "()Landroid/content/Intent;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/Intent;" "selector" "Landroid/content/Intent;"))))
(defjava "Landroid/content/Intent;" "setSelector" "(Landroid/content/Intent;)V" :ret :void :args
  ((selector :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "selector" "Landroid/content/Intent;" selector)))
(defjava "Landroid/content/Intent;" "getClipData" "()Landroid/content/ClipData;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/Intent;" "clipData" "Landroid/content/ClipData;"))))
(defjava "Landroid/content/Intent;" "setClipData" "(Landroid/content/ClipData;)V" :ret :void :args
  ((clip :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "clipData" "Landroid/content/ClipData;" clip)))
(defjava "Landroid/content/Intent;" "setExtrasClassLoader" "(Ljava/lang/ClassLoader;)V" :ret :void :args
  ((loader :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "setClassLoader"
        "(Ljava/lang/ClassLoader;)V"
        loader))))
(defjava "Landroid/content/Intent;" "hasExtra" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
              "Landroid/os/Bundle;"
              "containsKey"
              "(Ljava/lang/String;)Z"
              name)))))))
(defjava "Landroid/content/Intent;" "hasFileDescriptors" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/Intent;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V"
            (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
          %new-1)
        0))))
(defjava "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
      (dex-iput-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
          %new-1)))
    (return-from method (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/content/Intent;" "putExtras" "(Landroid/content/Intent;)Landroid/content/Intent;" :ret
  :jobject :args
  ((src :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-object src "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
      (dex-invoke-virtual
        (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "putAll"
        "(Landroid/os/Bundle;)V"
        (dex-iget-object src "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")))
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtras" "(Landroid/os/Bundle;)Landroid/content/Intent;" :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putAll"
      "(Landroid/os/Bundle;)V"
      extras)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "replaceExtras" "(Landroid/content/Intent;)Landroid/content/Intent;" :ret
  :jobject :args
  ((src :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"
      (if
        (dex-if-nez (dex-iget-object src "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V"
            (dex-iget-object src "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
          %new-1)
        0))
    (return-from method this)))
(defjava "Landroid/content/Intent;" "replaceExtras" "(Landroid/os/Bundle;)Landroid/content/Intent;" :ret
  :jobject :args
  ((extras :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"
      (if
        (dex-if-nez extras)
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V" extras)
          %new-1)
        0))
    (return-from method this)))
(defjava "Landroid/content/Intent;" "removeExtra" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "remove"
        "(Ljava/lang/String;)V"
        name))))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;Z)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putBoolean"
      "(Ljava/lang/String;Z)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;B)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jbyte))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putByte"
      "(Ljava/lang/String;B)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;C)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jchar))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putChar"
      "(Ljava/lang/String;C)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;S)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jshort))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putShort"
      "(Ljava/lang/String;S)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;I)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putInt"
      "(Ljava/lang/String;I)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;J)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jlong))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putLong"
      "(Ljava/lang/String;J)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;F)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jfloat))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putFloat"
      "(Ljava/lang/String;F)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;D)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jdouble))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putDouble"
      "(Ljava/lang/String;D)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;"
  :ret :jobject
  :args ((name :jstring) (value :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putString"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra"
  "(Ljava/lang/String;Ljava/lang/CharSequence;)Landroid/content/Intent;"
  :ret :jobject
  :args ((name :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putCharSequence"
      "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra"
  "(Ljava/lang/String;Landroid/os/Parcelable;)Landroid/content/Intent;"
  :ret :jobject
  :args ((name :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putParcelable"
      "(Ljava/lang/String;Landroid/os/Parcelable;)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra"
  "(Ljava/lang/String;[Landroid/os/Parcelable;)Landroid/content/Intent;"
  :ret :jobject
  :args ((name :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putParcelableArray"
      "(Ljava/lang/String;[Landroid/os/Parcelable;)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra"
  "(Ljava/lang/String;Ljava/io/Serializable;)Landroid/content/Intent;"
  :ret :jobject
  :args ((name :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putSerializable"
      "(Ljava/lang/String;Ljava/io/Serializable;)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;[Z)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putBooleanArray"
      "(Ljava/lang/String;[Z)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;[B)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putByteArray"
      "(Ljava/lang/String;[B)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;[I)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putIntArray"
      "(Ljava/lang/String;[I)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;[J)Landroid/content/Intent;" :ret :jobject
  :args ((name :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putLongArray"
      "(Ljava/lang/String;[J)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra"
  "(Ljava/lang/String;[Ljava/lang/String;)Landroid/content/Intent;"
  :ret :jobject
  :args ((name :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putStringArray"
      "(Ljava/lang/String;[Ljava/lang/String;)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putExtra"
  "(Ljava/lang/String;Landroid/os/Bundle;)Landroid/content/Intent;"
  :ret :jobject
  :args ((name :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putBundle"
      "(Ljava/lang/String;Landroid/os/Bundle;)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putParcelableArrayListExtra"
  "(Ljava/lang/String;Ljava/util/ArrayList;)Landroid/content/Intent;"
  :ret :jobject
  :args ((name :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putParcelableArrayList"
      "(Ljava/lang/String;Ljava/util/ArrayList;)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putIntegerArrayListExtra"
  "(Ljava/lang/String;Ljava/util/ArrayList;)Landroid/content/Intent;"
  :ret :jobject
  :args ((name :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putIntegerArrayList"
      "(Ljava/lang/String;Ljava/util/ArrayList;)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "putStringArrayListExtra"
  "(Ljava/lang/String;Ljava/util/ArrayList;)Landroid/content/Intent;"
  :ret :jobject
  :args ((name :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putStringArrayList"
      "(Ljava/lang/String;Ljava/util/ArrayList;)V"
      name
      value)
    (return-from method this)))
(defjava "Landroid/content/Intent;" "getBooleanExtra" "(Ljava/lang/String;Z)Z" :ret :jboolean :args
  ((name :jstring) (def :jboolean))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        def
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getBoolean"
          "(Ljava/lang/String;Z)Z"
          name
          def)))))
(defjava "Landroid/content/Intent;" "getByteExtra" "(Ljava/lang/String;B)B" :ret :jbyte :args
  ((name :jstring) (def :jbyte))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        def
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
            "Landroid/os/Bundle;"
            "getByte"
            "(Ljava/lang/String;B)Ljava/lang/Byte;"
            name
            def)
          "Ljava/lang/Byte;"
          "byteValue"
          "()B")))))
(defjava "Landroid/content/Intent;" "getShortExtra" "(Ljava/lang/String;S)S" :ret :jshort :args
  ((name :jstring) (def :jshort))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        def
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getShort"
          "(Ljava/lang/String;S)S"
          name
          def)))))
(defjava "Landroid/content/Intent;" "getCharExtra" "(Ljava/lang/String;C)C" :ret :jchar :args
  ((name :jstring) (def :jchar))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        def
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getChar"
          "(Ljava/lang/String;C)C"
          name
          def)))))
(defjava "Landroid/content/Intent;" "getIntExtra" "(Ljava/lang/String;I)I" :ret :jint :args
  ((name :jstring) (def :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        def
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getInt"
          "(Ljava/lang/String;I)I"
          name
          def)))))
(defjava "Landroid/content/Intent;" "getLongExtra" "(Ljava/lang/String;J)J" :ret :jlong :args
  ((name :jstring) (def :jlong))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        def
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getLong"
          "(Ljava/lang/String;J)J"
          name
          def)))))
(defjava "Landroid/content/Intent;" "getFloatExtra" "(Ljava/lang/String;F)F" :ret :jfloat :args
  ((name :jstring) (def :jfloat))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        def
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getFloat"
          "(Ljava/lang/String;F)F"
          name
          def)))))
(defjava "Landroid/content/Intent;" "getDoubleExtra" "(Ljava/lang/String;D)D" :ret :jdouble :args
  ((name :jstring) (def :jdouble))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        def
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getDouble"
          "(Ljava/lang/String;D)D"
          name
          def)))))
(defjava "Landroid/content/Intent;" "getStringExtra" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getString"
          "(Ljava/lang/String;)Ljava/lang/String;"
          name)))))
(defjava "Landroid/content/Intent;" "getCharSequenceExtra" "(Ljava/lang/String;)Ljava/lang/CharSequence;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getCharSequence"
          "(Ljava/lang/String;)Ljava/lang/CharSequence;"
          name)))))
(defjava "Landroid/content/Intent;" "getParcelableExtra" "(Ljava/lang/String;)Landroid/os/Parcelable;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getParcelable"
          "(Ljava/lang/String;)Landroid/os/Parcelable;"
          name)))))
(defjava "Landroid/content/Intent;" "getParcelableExtra"
  "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
  :ret :jobject
  :args ((name :jstring) (clazz :jclass))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getParcelable"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          name
          clazz)))))
(defjava "Landroid/content/Intent;" "getParcelableArrayExtra" "(Ljava/lang/String;)[Landroid/os/Parcelable;"
  :ret :jarray
  :args ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getParcelableArray"
          "(Ljava/lang/String;)[Landroid/os/Parcelable;"
          name)))))
(defjava "Landroid/content/Intent;" "getParcelableArrayListExtra" "(Ljava/lang/String;)Ljava/util/ArrayList;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getParcelableArrayList"
          "(Ljava/lang/String;)Ljava/util/ArrayList;"
          name)))))
(defjava "Landroid/content/Intent;" "getSerializableExtra" "(Ljava/lang/String;)Ljava/io/Serializable;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getSerializable"
          "(Ljava/lang/String;)Ljava/io/Serializable;"
          name)))))
(defjava "Landroid/content/Intent;" "getSerializableExtra"
  "(Ljava/lang/String;Ljava/lang/Class;)Ljava/io/Serializable;"
  :ret :jobject
  :args ((name :jstring) (clazz :jclass))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getSerializable"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/io/Serializable;"
          name
          clazz)))))
(defjava "Landroid/content/Intent;" "getIntegerArrayListExtra" "(Ljava/lang/String;)Ljava/util/ArrayList;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getIntegerArrayList"
          "(Ljava/lang/String;)Ljava/util/ArrayList;"
          name)))))
(defjava "Landroid/content/Intent;" "getStringArrayListExtra" "(Ljava/lang/String;)Ljava/util/ArrayList;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getStringArrayList"
          "(Ljava/lang/String;)Ljava/util/ArrayList;"
          name)))))
(defjava "Landroid/content/Intent;" "getBooleanArrayExtra" "(Ljava/lang/String;)[Z" :ret :jarray :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getBooleanArray"
          "(Ljava/lang/String;)[Z"
          name)))))
(defjava "Landroid/content/Intent;" "getByteArrayExtra" "(Ljava/lang/String;)[B" :ret :jarray :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getByteArray"
          "(Ljava/lang/String;)[B"
          name)))))
(defjava "Landroid/content/Intent;" "getIntArrayExtra" "(Ljava/lang/String;)[I" :ret :jarray :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getIntArray"
          "(Ljava/lang/String;)[I"
          name)))))
(defjava "Landroid/content/Intent;" "getLongArrayExtra" "(Ljava/lang/String;)[J" :ret :jarray :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getLongArray"
          "(Ljava/lang/String;)[J"
          name)))))
(defjava "Landroid/content/Intent;" "getStringArrayExtra" "(Ljava/lang/String;)[Ljava/lang/String;" :ret
  :jarray :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getStringArray"
          "(Ljava/lang/String;)[Ljava/lang/String;"
          name)))))
(defjava "Landroid/content/Intent;" "getBundleExtra" "(Ljava/lang/String;)Landroid/os/Bundle;" :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getBundle"
          "(Ljava/lang/String;)Landroid/os/Bundle;"
          name)))))
(defjava "Landroid/content/Intent;" "filterEquals" "(Landroid/content/Intent;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (and
              (and
                (and
                  (and
                    (and
                      (dex-if-nez o)
                      (dex-if-nez
                        (dex-invoke-static "Ljava/util/Objects;" "equals"
                          "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                          (dex-iget-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;")
                          (dex-iget-object o "Landroid/content/Intent;" "action" "Ljava/lang/String;"))))
                    (dex-if-nez
                      (dex-invoke-static "Ljava/util/Objects;" "equals"
                        "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                        (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;")
                        (dex-iget-object o "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))))
                  (dex-if-nez
                    (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                      (dex-iget-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;")
                      (dex-iget-object o "Landroid/content/Intent;" "type" "Ljava/lang/String;"))))
                (dex-if-nez
                  (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                    (dex-iget-object this "Landroid/content/Intent;" "pkg" "Ljava/lang/String;")
                    (dex-iget-object o "Landroid/content/Intent;" "pkg" "Ljava/lang/String;"))))
              (dex-if-nez
                (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                  (dex-iget-object this "Landroid/content/Intent;" "component"
                    "Landroid/content/ComponentName;")
                  (dex-iget-object o "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"))))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                (dex-iget-object this "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;")
                (dex-iget-object o "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;"))))
          (dex-if-nez
            (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
              (dex-iget-object this "Landroid/content/Intent;" "identifier" "Ljava/lang/String;")
              (dex-iget-object o "Landroid/content/Intent;" "identifier" "Ljava/lang/String;"))))))))
(defjava "Landroid/content/Intent;" "filterHashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Objects;" "hash" "([Ljava/lang/Object;)I"
        (let
          ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 7)))
          (dex-aput-object %varargs-1 0
            (dex-iget-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;"))
          (dex-aput-object %varargs-1 1
            (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))
          (dex-aput-object %varargs-1 2
            (dex-iget-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;"))
          (dex-aput-object %varargs-1 3
            (dex-iget-object this "Landroid/content/Intent;" "pkg" "Ljava/lang/String;"))
          (dex-aput-object %varargs-1 4
            (dex-iget-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"))
          (dex-aput-object %varargs-1 5
            (dex-iget-object this "Landroid/content/Intent;" "categories" "Ljava/util/TreeSet;"))
          (dex-aput-object %varargs-1 6
            (dex-iget-object this "Landroid/content/Intent;" "identifier" "Ljava/lang/String;"))
          %varargs-1)))))
(defjava "Landroid/content/Intent;" "fillIn" "(Landroid/content/Intent;I)I" :ret :jint :args
  ((other :jobject) (flags :jint))
  :access (:public)
  (block method
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;"))
      (dex-iput-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;"
        (dex-iget-object other "Landroid/content/Intent;" "action" "Ljava/lang/String;")))
    (when
      (and
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))
        (dex-if-eqz (dex-iget-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;")))
      (progn
        (dex-iput-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;"
          (dex-iget-object other "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))
        (dex-iput-object this "Landroid/content/Intent;" "type" "Ljava/lang/String;"
          (dex-iget-object other "Landroid/content/Intent;" "type" "Ljava/lang/String;"))))
    (when
      (dex-if-eqz
        (dex-iget-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"))
      (dex-iput-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"
        (dex-iget-object other "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;")))
    (when
      (dex-if-nez (dex-iget-object other "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
      (dex-invoke-virtual
        (dex-invoke-direct this "Landroid/content/Intent;" "ex" "()Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "putAll"
        "(Landroid/os/Bundle;)V"
        (dex-iget-object other "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;")))
    (return-from method 0)))
(defjava "Landroid/content/Intent;" "toUri" "(I)Ljava/lang/String;" :ret :jstring :args
  ((flags :jint))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;")
              "Landroid/net/Uri;"
              "toString"
              "()Ljava/lang/String;")
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "#Intent;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;"))
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "action="))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ";"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "end"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/content/Intent;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "Intent { "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;"))
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "act="))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Landroid/content/Intent;" "action" "Ljava/lang/String;"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " "))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))
            (let
              ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "dat="))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Landroid/content/Intent;" "data" "Landroid/net/Uri;"))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " "))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez
              (dex-iget-object this "Landroid/content/Intent;" "component" "Landroid/content/ComponentName;"))
            (let
              ((%builder-4 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-4 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "cmp="))
              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/content/Intent;" "component"
                    "Landroid/content/ComponentName;")
                  "Landroid/content/ComponentName;"
                  "flattenToShortString"
                  "()Ljava/lang/String;"))
              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " "))
              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez (dex-iget-object this "Landroid/content/Intent;" "extras" "Landroid/os/Bundle;"))
            (dex-const-string "(has extras) ")
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/content/Intent;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/Intent;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/Intent;")))
        (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "(Landroid/content/Intent;)V" this)
        %new-1))))
(defjava "Landroid/content/Intent;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/content/Intent;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/Intent$1;")))
        (dex-invoke-direct %new-1 "Landroid/content/Intent$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/content/Intent$ShortcutIconResource;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static)
  :source "android/content/Intent.java"
  :outer "Landroid/content/Intent;")
(defjava-field "Landroid/content/Intent$ShortcutIconResource;" "packageName" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/content/Intent$ShortcutIconResource;" "resourceName" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/content/Intent$ShortcutIconResource;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/content/Intent$ShortcutIconResource;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/Intent$ShortcutIconResource;" "fromContext"
  "(Landroid/content/Context;I)Landroid/content/Intent$ShortcutIconResource;"
  :ret :jobject
  :args ((context :jobject) (resource-id :jint))
  :access (:public :static)
  (block method
    (let
      ((r (let ((%new-1 (dex-new-instance "Landroid/content/Intent$ShortcutIconResource;"))) (dex-invoke-direct %new-1 "Landroid/content/Intent$ShortcutIconResource;" "<init>" "()V") %new-1)))
      (dex-iput-object r "Landroid/content/Intent$ShortcutIconResource;" "packageName" "Ljava/lang/String;"
        (dex-invoke-virtual context "Landroid/content/Context;" "getPackageName" "()Ljava/lang/String;"))
      (dex-iput-object r "Landroid/content/Intent$ShortcutIconResource;" "resourceName" "Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-invoke-virtual context "Landroid/content/Context;" "getResources"
            "()Landroid/content/res/Resources;")
          "Landroid/content/res/Resources;"
          "getResourceName"
          "(I)Ljava/lang/String;"
          resource-id))
      (return-from method r))))
(defjava "Landroid/content/Intent$ShortcutIconResource;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/Intent$ShortcutIconResource;" "resourceName" "Ljava/lang/String;"))))
(defjava "Landroid/content/Intent$ShortcutIconResource;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/Intent$ShortcutIconResource;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/content/Intent$ShortcutIconResource;" "packageName" "Ljava/lang/String;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/content/Intent$ShortcutIconResource;" "resourceName" "Ljava/lang/String;"))))
(defjava "Landroid/content/Intent$ShortcutIconResource;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/content/Intent$ShortcutIconResource;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/Intent$ShortcutIconResource$1;")))
        (dex-invoke-direct %new-1 "Landroid/content/Intent$ShortcutIconResource$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/content/Intent$ShortcutIconResource$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/content/Intent.java")
(defjava "Landroid/content/Intent$ShortcutIconResource$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/Intent$ShortcutIconResource$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/content/Intent$ShortcutIconResource;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (let
      ((r (let ((%new-1 (dex-new-instance "Landroid/content/Intent$ShortcutIconResource;"))) (dex-invoke-direct %new-1 "Landroid/content/Intent$ShortcutIconResource;" "<init>" "()V") %new-1)))
      (dex-iput-object r "Landroid/content/Intent$ShortcutIconResource;" "packageName" "Ljava/lang/String;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))
      (dex-iput-object r "Landroid/content/Intent$ShortcutIconResource;" "resourceName" "Ljava/lang/String;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))
      (return-from method r))))
(defjava "Landroid/content/Intent$ShortcutIconResource$1;" "newArray"
  "(I)[Landroid/content/Intent$ShortcutIconResource;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/content/Intent$ShortcutIconResource;" size))))
(defjava-class "Landroid/content/Intent$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/content/Intent.java")
(defjava "Landroid/content/Intent$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/Intent$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/content/Intent;" :ret
  :jobject :args
  ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/content/Intent;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/content/Intent$1;" "newArray" "(I)[Landroid/content/Intent;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/content/Intent;" size))))
(defjava-class "Landroid/content/IntentFilter;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/content/IntentFilter.java")
(defjava-field "Landroid/content/IntentFilter;" "SYSTEM_HIGH_PRIORITY" "I" :type :jint :access
  (:public :static :final)
  :value 1000)
(defjava-field "Landroid/content/IntentFilter;" "SYSTEM_LOW_PRIORITY" "I" :type :jint :access
  (:public :static :final)
  :value -1000)
(defjava-field "Landroid/content/IntentFilter;" "MATCH_CATEGORY_EMPTY" "I" :type :jint :access
  (:public :static :final)
  :value 1048576)
(defjava-field "Landroid/content/IntentFilter;" "MATCH_ADJUSTMENT_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 32768)
(defjava-field "Landroid/content/IntentFilter;" "NO_MATCH_ACTION" "I" :type :jint :access
  (:public :static :final)
  :value -3)
(defjava-field "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/content/IntentFilter;" "schemes" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/content/IntentFilter;" "types" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/content/IntentFilter;" "priority" "I" :type :jint :access (:private))
(defjava-field "Landroid/content/IntentFilter;" "authorities" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/content/IntentFilter;" "paths" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/content/IntentFilter;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/content/IntentFilter;" "schemes" "Ljava/util/ArrayList;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))
    (dex-iput-object this "Landroid/content/IntentFilter;" "types" "Ljava/util/ArrayList;"
      (let
        ((%new-4 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-4))
    (dex-iput-object this "Landroid/content/IntentFilter;" "authorities" "Ljava/util/ArrayList;"
      (let
        ((%new-5 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-5 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-5))
    (dex-iput-object this "Landroid/content/IntentFilter;" "paths" "Ljava/util/ArrayList;"
      (let
        ((%new-6 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-6 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-6))))
(defjava "Landroid/content/IntentFilter;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((action :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/content/IntentFilter;" "schemes" "Ljava/util/ArrayList;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))
    (dex-iput-object this "Landroid/content/IntentFilter;" "types" "Ljava/util/ArrayList;"
      (let
        ((%new-4 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-4))
    (dex-iput-object this "Landroid/content/IntentFilter;" "authorities" "Ljava/util/ArrayList;"
      (let
        ((%new-5 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-5 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-5))
    (dex-iput-object this "Landroid/content/IntentFilter;" "paths" "Ljava/util/ArrayList;"
      (let
        ((%new-6 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-6 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-6))
    (dex-invoke-virtual this "Landroid/content/IntentFilter;" "addAction" "(Ljava/lang/String;)V" action)))
(defjava "Landroid/content/IntentFilter;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((action :jstring) (data-type :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/content/IntentFilter;" "schemes" "Ljava/util/ArrayList;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))
    (dex-iput-object this "Landroid/content/IntentFilter;" "types" "Ljava/util/ArrayList;"
      (let
        ((%new-4 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-4))
    (dex-iput-object this "Landroid/content/IntentFilter;" "authorities" "Ljava/util/ArrayList;"
      (let
        ((%new-5 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-5 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-5))
    (dex-iput-object this "Landroid/content/IntentFilter;" "paths" "Ljava/util/ArrayList;"
      (let
        ((%new-6 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-6 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-6))
    (dex-invoke-virtual this "Landroid/content/IntentFilter;" "addAction" "(Ljava/lang/String;)V" action)
    (dex-invoke-virtual this "Landroid/content/IntentFilter;" "addDataType" "(Ljava/lang/String;)V" data-type)))
(defjava "Landroid/content/IntentFilter;" "<init>" "(Landroid/content/IntentFilter;)V" :ret :void :args
  ((o :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/content/IntentFilter;" "schemes" "Ljava/util/ArrayList;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))
    (dex-iput-object this "Landroid/content/IntentFilter;" "types" "Ljava/util/ArrayList;"
      (let
        ((%new-4 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-4))
    (dex-iput-object this "Landroid/content/IntentFilter;" "authorities" "Ljava/util/ArrayList;"
      (let
        ((%new-5 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-5 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-5))
    (dex-iput-object this "Landroid/content/IntentFilter;" "paths" "Ljava/util/ArrayList;"
      (let
        ((%new-6 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-6 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-6))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      (dex-iget-object o "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      (dex-iget-object o "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/IntentFilter;" "schemes" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      (dex-iget-object o "Landroid/content/IntentFilter;" "schemes" "Ljava/util/ArrayList;"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/IntentFilter;" "types" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      (dex-iget-object o "Landroid/content/IntentFilter;" "types" "Ljava/util/ArrayList;"))
    (dex-iput this "Landroid/content/IntentFilter;" "priority" "I"
      (dex-iget o "Landroid/content/IntentFilter;" "priority" "I"))))
(defjava "Landroid/content/IntentFilter;" "addAction" "(Ljava/lang/String;)V" :ret :void :args
  ((action :jstring))
  :access (:public :final)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "contains"
            "(Ljava/lang/Object;)Z"
            action)))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        action))))
(defjava "Landroid/content/IntentFilter;" "countActions" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/content/IntentFilter;" "getAction" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "get"
          "(I)Ljava/lang/Object;"
          index)))))
(defjava "Landroid/content/IntentFilter;" "hasAction" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((action :jstring))
  :access (:public :final)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-nez action)
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "contains"
              "(Ljava/lang/Object;)Z"
              action)))))))
(defjava "Landroid/content/IntentFilter;" "matchAction" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((action :jstring))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/IntentFilter;" "hasAction" "(Ljava/lang/String;)Z" action))))
(defjava "Landroid/content/IntentFilter;" "actionsIterator" "()Ljava/util/Iterator;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/IntentFilter;" "actions" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "iterator"
        "()Ljava/util/Iterator;"))))
(defjava "Landroid/content/IntentFilter;" "addCategory" "(Ljava/lang/String;)V" :ret :void :args
  ((category :jstring))
  :access (:public :final)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "contains"
            "(Ljava/lang/Object;)Z"
            category)))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        category))))
(defjava "Landroid/content/IntentFilter;" "countCategories" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/content/IntentFilter;" "getCategory" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "get"
          "(I)Ljava/lang/Object;"
          index)))))
(defjava "Landroid/content/IntentFilter;" "hasCategory" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((category :jstring))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/IntentFilter;" "categories" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "contains"
        "(Ljava/lang/Object;)Z"
        category))))
(defjava "Landroid/content/IntentFilter;" "addDataScheme" "(Ljava/lang/String;)V" :ret :void :args
  ((scheme :jstring))
  :access (:public :final)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/IntentFilter;" "schemes" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      scheme)))
(defjava "Landroid/content/IntentFilter;" "addDataType" "(Ljava/lang/String;)V" :ret :void :args
  ((type :jstring))
  :access (:public :final)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/IntentFilter;" "types" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      type)))
(defjava "Landroid/content/IntentFilter;" "addDataPath" "(Ljava/lang/String;I)V" :ret :void :args
  ((path :jstring) (type :jint))
  :access (:public :final)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/IntentFilter;" "paths" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      path)))
(defjava "Landroid/content/IntentFilter;" "addDataAuthority" "(Ljava/lang/String;Ljava/lang/String;)V" :ret
  :void :args
  ((host :jstring) (port :jstring))
  :access (:public :final)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/IntentFilter;" "authorities" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (if
        (dex-if-nez port)
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            host)
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string ":"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            port)
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
        host))))
(defjava "Landroid/content/IntentFilter;" "countDataAuthorities" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/IntentFilter;" "authorities" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/content/IntentFilter;" "countDataPaths" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/IntentFilter;" "paths" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/content/IntentFilter;" "setPriority" "(I)V" :ret :void :args
  ((priority :jint))
  :access (:public :final)
  (block method (dex-iput this "Landroid/content/IntentFilter;" "priority" "I" priority)))
(defjava "Landroid/content/IntentFilter;" "getPriority" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/content/IntentFilter;" "priority" "I"))))
(defjava "Landroid/content/IntentFilter;" "match"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Landroid/net/Uri;Ljava/util/Set;Ljava/lang/String;)I"
  :ret :jint
  :args ((action :jstring)
          (type :jstring)
          (scheme :jstring)
          (data :jobject)
          (categories :jobject)
          (log-tag :jstring))
  :access (:public :final)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-virtual this "Landroid/content/IntentFilter;" "hasAction" "(Ljava/lang/String;)Z" action))
        (dex-add-int
          (dex-sget "Landroid/content/IntentFilter;" "MATCH_CATEGORY_EMPTY" "I")
          (dex-sget "Landroid/content/IntentFilter;" "MATCH_ADJUSTMENT_NORMAL" "I"))
        (dex-sget "Landroid/content/IntentFilter;" "NO_MATCH_ACTION" "I")))))
(defjava "Landroid/content/IntentFilter;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/IntentFilter;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/content/IntentFilter$MalformedMimeTypeException;" :super
  "Landroid/util/AndroidException;"
  :access (:public :static)
  :source "android/content/IntentFilter.java"
  :outer "Landroid/content/IntentFilter;")
(defjava "Landroid/content/IntentFilter$MalformedMimeTypeException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "()V")))
(defjava "Landroid/content/IntentFilter$MalformedMimeTypeException;" "<init>" "(Ljava/lang/String;)V" :ret
  :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V" name)))
(defjava-class "Landroid/content/IntentSender;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/content/IntentSender.java")
(defjava "Landroid/content/IntentSender;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/IntentSender;" "sendIntent"
  "(Landroid/content/Context;ILandroid/content/Intent;Landroid/content/IntentSender$OnFinished;Landroid/os/Handler;)V"
  :ret :void
  :args ((context :jobject) (code :jint) (intent :jobject) (on-finished :jobject) (handler :jobject))
  :access (:public)
  (block method
    (when (dex-if-eqz on-finished) (return-from method))
    (let
      ((r (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V" (:invoke-direct "Landroid/content/IntentSender;" "lambda$sendIntent$0" "(Landroid/content/IntentSender$OnFinished;Landroid/content/Intent;I)V") this on-finished intent code)))
      (if
        (dex-if-nez handler)
        (dex-invoke-virtual handler "Landroid/os/Handler;" "post" "(Ljava/lang/Runnable;)Z" r)
        (dex-invoke-interface r "Ljava/lang/Runnable;" "run" "()V")))))
(defjava "Landroid/content/IntentSender;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/IntentSender;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/content/IntentSender;" "lambda$sendIntent$0"
  "(Landroid/content/IntentSender$OnFinished;Landroid/content/Intent;I)V"
  :ret :void
  :args ((on-finished :jobject) (intent :jobject) (code :jint))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface on-finished "Landroid/content/IntentSender$OnFinished;" "onSendFinished"
      "(Landroid/content/IntentSender;Landroid/content/Intent;ILjava/lang/String;Landroid/os/Bundle;)V"
      this
      intent
      code
      0
      0)))
(defjava-class "Landroid/content/IntentSender$SendIntentException;" :super "Landroid/util/AndroidException;"
  :access (:public :static)
  :source "android/content/IntentSender.java"
  :outer "Landroid/content/IntentSender;")
(defjava "Landroid/content/IntentSender$SendIntentException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "()V")))
(defjava "Landroid/content/IntentSender$SendIntentException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V" name)))
(defjava "Landroid/content/IntentSender$SendIntentException;" "<init>" "(Ljava/lang/Exception;)V" :ret :void
  :args ((cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/Exception;)V" cause)))
(defjava-class "Landroid/content/IntentSender$OnFinished;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/content/IntentSender.java"
  :outer "Landroid/content/IntentSender;")
(defjava "Landroid/content/IntentSender$OnFinished;" "onSendFinished"
  "(Landroid/content/IntentSender;Landroid/content/Intent;ILjava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((intent-sender :jobject)
          (intent :jobject)
          (result-code :jint)
          (result-data :jstring)
          (result-extras :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/content/LocusId;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/content/LocusId.java")
(defjava-field "Landroid/content/LocusId;" "id" "Ljava/lang/String;" :type :jstring :access (:private :final))
(defjava "Landroid/content/LocusId;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((id :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (or (dex-if-eqz id) (dex-if-nez (dex-invoke-virtual id "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "id cannot be empty"))
          %new-1)))
    (dex-iput-object this "Landroid/content/LocusId;" "id" "Ljava/lang/String;" id)))
(defjava "Landroid/content/LocusId;" "getId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/LocusId;" "id" "Ljava/lang/String;"))))
(defjava "Landroid/content/LocusId;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((l 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/content/LocusId;"))
                (progn (setq l (dex-check-cast "Landroid/content/LocusId;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object l "Landroid/content/LocusId;" "id" "Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object this "Landroid/content/LocusId;" "id" "Ljava/lang/String;")))))))))
(defjava "Landroid/content/LocusId;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/LocusId;" "id" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "hashCode"
        "()I"))))
(defjava "Landroid/content/LocusId;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "LocusId["))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/LocusId;" "id" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "length"
            "()I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "_chars]"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/content/LocusId;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/LocusId;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/content/LocusId;" "id" "Ljava/lang/String;"))))
(defjava-class "Landroid/content/RestrictionsManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/RestrictionsManager.java")
(defjava-field "Landroid/content/RestrictionsManager;" "ACTION_PERMISSION_RESPONSE_RECEIVED"
  "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.content.action.PERMISSION_RESPONSE_RECEIVED"))
(defjava-field "Landroid/content/RestrictionsManager;" "ACTION_REQUEST_PERMISSION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.content.action.REQUEST_PERMISSION"))
(defjava-field "Landroid/content/RestrictionsManager;" "ACTION_REQUEST_LOCAL_APPROVAL" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.content.action.REQUEST_LOCAL_APPROVAL"))
(defjava "Landroid/content/RestrictionsManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/RestrictionsManager;" "getApplicationRestrictions" "()Landroid/os/Bundle;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/RestrictionsManager;" "getApplicationRestrictionsPerAdmin" "()Ljava/util/List;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/RestrictionsManager;" "hasRestrictionsProvider" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/RestrictionsManager;" "requestPermission"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/os/PersistableBundle;)V"
  :ret :void
  :args ((request-type :jstring) (request-id :jstring) (request :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/content/RestrictionsManager;" "createLocalApprovalIntent" "()Landroid/content/Intent;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/RestrictionsManager;" "notifyPermissionResponse"
  "(Ljava/lang/String;Landroid/os/PersistableBundle;)V"
  :ret :void
  :args ((package-name :jstring) (response :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/content/ServiceConnection;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/content/ServiceConnection.java")
(defjava "Landroid/content/ServiceConnection;" "onServiceConnected"
  "(Landroid/content/ComponentName;Landroid/os/IBinder;)V"
  :ret :void
  :args ((name :jobject) (service :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/ServiceConnection;" "onServiceDisconnected" "(Landroid/content/ComponentName;)V"
  :ret :void
  :args ((name :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/ServiceConnection;" "onBindingDied" "(Landroid/content/ComponentName;)V" :ret :void
  :args ((name :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/content/ServiceConnection;" "onNullBinding" "(Landroid/content/ComponentName;)V" :ret :void
  :args ((name :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/content/SharedPreferences;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/content/SharedPreferences.java")
(defjava "Landroid/content/SharedPreferences;" "getAll" "()Ljava/util/Map;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences;" "getString"
  "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((key :jstring) (def-value :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences;" "getStringSet"
  "(Ljava/lang/String;Ljava/util/Set;)Ljava/util/Set;"
  :ret :jobject
  :args ((key :jstring) (def-values :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences;" "getInt" "(Ljava/lang/String;I)I" :ret :jint :args
  ((key :jstring) (def-value :jint))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences;" "getLong" "(Ljava/lang/String;J)J" :ret :jlong :args
  ((key :jstring) (def-value :jlong))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences;" "getFloat" "(Ljava/lang/String;F)F" :ret :jfloat :args
  ((key :jstring) (def-value :jfloat))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences;" "getBoolean" "(Ljava/lang/String;Z)Z" :ret :jboolean :args
  ((key :jstring) (def-value :jboolean))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences;" "contains" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((key :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences;" "edit" "()Landroid/content/SharedPreferences$Editor;" :ret
  :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences;" "registerOnSharedPreferenceChangeListener"
  "(Landroid/content/SharedPreferences$OnSharedPreferenceChangeListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences;" "unregisterOnSharedPreferenceChangeListener"
  "(Landroid/content/SharedPreferences$OnSharedPreferenceChangeListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/content/SharedPreferences$OnSharedPreferenceChangeListener;" :super
  "Ljava/lang/Object;"
  :access (:public :static :abstract :interface)
  :source "android/content/SharedPreferences.java"
  :outer "Landroid/content/SharedPreferences;")
(defjava "Landroid/content/SharedPreferences$OnSharedPreferenceChangeListener;" "onSharedPreferenceChanged"
  "(Landroid/content/SharedPreferences;Ljava/lang/String;)V"
  :ret :void
  :args ((shared-preferences :jobject) (key :jstring))
  :access (:public :abstract))
(defjava-class "Landroid/content/SharedPreferences$Editor;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/content/SharedPreferences.java"
  :outer "Landroid/content/SharedPreferences;")
(defjava "Landroid/content/SharedPreferences$Editor;" "putString"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/SharedPreferences$Editor;"
  :ret :jobject
  :args ((key :jstring) (value :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences$Editor;" "putStringSet"
  "(Ljava/lang/String;Ljava/util/Set;)Landroid/content/SharedPreferences$Editor;"
  :ret :jobject
  :args ((key :jstring) (values :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences$Editor;" "putInt"
  "(Ljava/lang/String;I)Landroid/content/SharedPreferences$Editor;"
  :ret :jobject
  :args ((key :jstring) (value :jint))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences$Editor;" "putLong"
  "(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;"
  :ret :jobject
  :args ((key :jstring) (value :jlong))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences$Editor;" "putFloat"
  "(Ljava/lang/String;F)Landroid/content/SharedPreferences$Editor;"
  :ret :jobject
  :args ((key :jstring) (value :jfloat))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences$Editor;" "putBoolean"
  "(Ljava/lang/String;Z)Landroid/content/SharedPreferences$Editor;"
  :ret :jobject
  :args ((key :jstring) (value :jboolean))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences$Editor;" "remove"
  "(Ljava/lang/String;)Landroid/content/SharedPreferences$Editor;"
  :ret :jobject
  :args ((key :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences$Editor;" "clear" "()Landroid/content/SharedPreferences$Editor;"
  :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences$Editor;" "commit" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/SharedPreferences$Editor;" "apply" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/content/UriMatcher;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/UriMatcher.java")
(defjava-field "Landroid/content/UriMatcher;" "NO_MATCH" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/content/UriMatcher;" "code" "I" :type :jint :access (:private))
(defjava-field "Landroid/content/UriMatcher;" "text" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/content/UriMatcher;" "children" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/content/UriMatcher;" "<init>" "(I)V" :ret :void :args
  ((code :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/UriMatcher;" "<init>" "(ILjava/lang/String;)V" code 0)))
(defjava "Landroid/content/UriMatcher;" "<init>" "(ILjava/lang/String;)V" :ret :void :args
  ((code :jint) (text :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/UriMatcher;" "children" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput this "Landroid/content/UriMatcher;" "code" "I" code)
    (dex-iput-object this "Landroid/content/UriMatcher;" "text" "Ljava/lang/String;" text)))
(defjava "Landroid/content/UriMatcher;" "addURI" "(Ljava/lang/String;Ljava/lang/String;I)V" :ret :void :args
  ((authority :jstring) (path :jstring) (code :jint))
  :access (:public)
  (block method
    (when
      (and
        (dex-if-nez path)
        (dex-if-nez
          (dex-invoke-virtual path "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
            (dex-const-string "/"))))
      (setq path (dex-invoke-virtual path "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 1)))
    (let
      ((tokens (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual tokens "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" authority)
      (when
        (and
          (dex-if-nez path)
          (not (dex-if-nez (dex-invoke-virtual path "Ljava/lang/String;" "isEmpty" "()Z"))))
        (let
          ((%array-4 (dex-invoke-virtual path "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string "/")))
            (%i-5 0)
            (t% 0))
          (block break-2
            (loop
              (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
              (setq t% (dex-aget-object %array-4 %i-5))
              (block continue-3
                (dex-invoke-virtual tokens "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" t%))
              (setq %i-5 (dex-add-int %i-5 1))))))
      (let
        ((node this))
        (let*
          ((i 0))
          (block break-6
            (loop
              (unless
                (dex-if-lt i (dex-invoke-virtual tokens "Ljava/util/ArrayList;" "size" "()I"))
                (return-from break-6))
              (block continue-7
                (let
                  ((token (dex-check-cast "Ljava/lang/String;" (dex-invoke-virtual tokens "Ljava/util/ArrayList;" "get" "(I)Ljava/lang/Object;" i))))
                  (let
                    ((next 0))
                    (let
                      ((%iterator-10 (dex-invoke-virtual (dex-iget-object node "Landroid/content/UriMatcher;" "children" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
                        (c 0))
                      (block break-8
                        (loop
                          (unless
                            (dex-if-nez
                              (dex-invoke-interface %iterator-10 "Ljava/util/Iterator;" "hasNext" "()Z"))
                            (return-from break-8))
                          (setq c
                            (dex-invoke-interface %iterator-10 "Ljava/util/Iterator;" "next"
                              "()Ljava/lang/Object;"))
                          (block continue-9
                            (when
                              (dex-if-nez
                                (dex-invoke-virtual
                                  (dex-iget-object c "Landroid/content/UriMatcher;" "text" "Ljava/lang/String;")
                                  "Ljava/lang/String;"
                                  "equals"
                                  "(Ljava/lang/Object;)Z"
                                  token))
                              (progn (setq next c) (return-from break-8)))))))
                    (when
                      (dex-if-eqz next)
                      (progn
                        (setq next
                          (let
                            ((%new-11 (dex-new-instance "Landroid/content/UriMatcher;")))
                            (dex-invoke-direct %new-11 "Landroid/content/UriMatcher;" "<init>"
                              "(ILjava/lang/String;)V"
                              (dex-sget "Landroid/content/UriMatcher;" "NO_MATCH" "I")
                              token)
                            %new-11))
                        (dex-invoke-virtual
                          (dex-iget-object node "Landroid/content/UriMatcher;" "children"
                            "Ljava/util/ArrayList;")
                          "Ljava/util/ArrayList;"
                          "add"
                          "(Ljava/lang/Object;)Z"
                          next)))
                    (setq node next))))
              (setq i (dex-add-int i 1)))))
        (dex-iput node "Landroid/content/UriMatcher;" "code" "I" code)))))
(defjava "Landroid/content/UriMatcher;" "match" "(Landroid/net/Uri;)I" :ret :jint :args
  ((uri :jobject))
  :access (:public)
  (block method
    (let
      ((segments (dex-invoke-virtual uri "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;")))
      (let
        ((n (dex-invoke-interface segments "Ljava/util/List;" "size" "()I")))
        (when
          (and
            (dex-if-eqz n)
            (dex-if-eqz (dex-invoke-virtual uri "Landroid/net/Uri;" "getAuthority" "()Ljava/lang/String;")))
          (return-from method (dex-iget this "Landroid/content/UriMatcher;" "code" "I")))
        (let
          ((node this))
          (let*
            ((i -1))
            (block break-1
              (loop
                (unless (dex-if-lt i n) (return-from break-1))
                (block continue-2
                  (let
                    ((s (if (dex-if-ltz i) (dex-invoke-virtual uri "Landroid/net/Uri;" "getAuthority" "()Ljava/lang/String;") (dex-check-cast "Ljava/lang/String;" (dex-invoke-interface segments "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" i)))))
                    (when (dex-if-eqz s) (setq s (dex-const-string "")))
                    (let
                      ((exact 0))
                      (let
                        ((number 0))
                        (let
                          ((any 0))
                          (let
                            ((%iterator-5 (dex-invoke-virtual (dex-iget-object node "Landroid/content/UriMatcher;" "children" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
                              (c 0))
                            (block break-3
                              (loop
                                (unless
                                  (dex-if-nez
                                    (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
                                  (return-from break-3))
                                (setq c
                                  (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next"
                                    "()Ljava/lang/Object;"))
                                (block continue-4
                                  (if
                                    (dex-if-nez
                                      (dex-invoke-virtual
                                        (dex-iget-object c "Landroid/content/UriMatcher;" "text"
                                          "Ljava/lang/String;")
                                        "Ljava/lang/String;"
                                        "equals"
                                        "(Ljava/lang/Object;)Z"
                                        s))
                                    (setq exact c)
                                    (if
                                      (and
                                        (dex-if-nez
                                          (dex-invoke-virtual
                                            (dex-iget-object c "Landroid/content/UriMatcher;" "text"
                                              "Ljava/lang/String;")
                                            "Ljava/lang/String;"
                                            "equals"
                                            "(Ljava/lang/Object;)Z"
                                            (dex-const-string "#")))
                                        (dex-if-nez
                                          (dex-invoke-static "Landroid/content/UriMatcher;" "isNumber"
                                            "(Ljava/lang/String;)Z"
                                            s)))
                                      (setq number c)
                                      (when
                                        (dex-if-nez
                                          (dex-invoke-virtual
                                            (dex-iget-object c "Landroid/content/UriMatcher;" "text"
                                              "Ljava/lang/String;")
                                            "Ljava/lang/String;"
                                            "equals"
                                            "(Ljava/lang/Object;)Z"
                                            (dex-const-string "*")))
                                        (setq any c))))))))
                          (setq node (if (dex-if-nez exact) exact (if (dex-if-nez number) number any)))
                          (when
                            (dex-if-eqz node)
                            (return-from method (dex-sget "Landroid/content/UriMatcher;" "NO_MATCH" "I"))))))))
                (setq i (dex-add-int i 1)))))
          (return-from method (dex-iget node "Landroid/content/UriMatcher;" "code" "I")))))))
(defjava "Landroid/content/UriMatcher;" "isNumber" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((s :jstring))
  :access (:private :static)
  (block method
    (when (dex-if-nez (dex-invoke-virtual s "Ljava/lang/String;" "isEmpty" "()Z")) (return-from method 0))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I"))
            (return-from break-1))
          (block continue-2
            (when
              (or
                (dex-if-lt (dex-invoke-virtual s "Ljava/lang/String;" "charAt" "(I)C" i) 48)
                (dex-if-gt (dex-invoke-virtual s "Ljava/lang/String;" "charAt" "(I)C" i) 57))
              (return-from method 0)))
          (setq i (dex-add-int i 1)))))
    (return-from method 1)))
(defjava-class "Landroid/content/pm/ActivityInfo;" :super "Landroid/content/pm/ComponentInfo;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/content/pm/ActivityInfo.java")
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_MCC" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_MNC" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_LOCALE" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_TOUCHSCREEN" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_KEYBOARD" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_KEYBOARD_HIDDEN" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_NAVIGATION" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_ORIENTATION" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_SCREEN_LAYOUT" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_UI_MODE" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_SCREEN_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 1024)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_SMALLEST_SCREEN_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 2048)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_DENSITY" "I" :type :jint :access
  (:public :static :final)
  :value 4096)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_LAYOUT_DIRECTION" "I" :type :jint :access
  (:public :static :final)
  :value 8192)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_COLOR_MODE" "I" :type :jint :access
  (:public :static :final)
  :value 16384)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_GRAMMATICAL_GENDER" "I" :type :jint :access
  (:public :static :final)
  :value 32768)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_FONT_WEIGHT_ADJUSTMENT" "I" :type :jint :access
  (:public :static :final)
  :value 268435456)
(defjava-field "Landroid/content/pm/ActivityInfo;" "CONFIG_FONT_SCALE" "I" :type :jint :access
  (:public :static :final)
  :value 1073741824)
(defjava-field "Landroid/content/pm/ActivityInfo;" "SCREEN_ORIENTATION_UNSPECIFIED" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/content/pm/ActivityInfo;" "SCREEN_ORIENTATION_LANDSCAPE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/pm/ActivityInfo;" "SCREEN_ORIENTATION_PORTRAIT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/ActivityInfo;" "SCREEN_ORIENTATION_USER" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/pm/ActivityInfo;" "SCREEN_ORIENTATION_BEHIND" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/content/pm/ActivityInfo;" "SCREEN_ORIENTATION_SENSOR" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/pm/ActivityInfo;" "SCREEN_ORIENTATION_NOSENSOR" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/content/pm/ActivityInfo;" "SCREEN_ORIENTATION_LOCKED" "I" :type :jint :access
  (:public :static :final)
  :value 14)
(defjava-field "Landroid/content/pm/ActivityInfo;" "LAUNCH_MULTIPLE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/pm/ActivityInfo;" "LAUNCH_SINGLE_TOP" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/ActivityInfo;" "LAUNCH_SINGLE_TASK" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/pm/ActivityInfo;" "LAUNCH_SINGLE_INSTANCE" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/content/pm/ActivityInfo;" "COLOR_MODE_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/pm/ActivityInfo;" "theme" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ActivityInfo;" "launchMode" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ActivityInfo;" "flags" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ActivityInfo;" "screenOrientation" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ActivityInfo;" "configChanges" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ActivityInfo;" "softInputMode" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ActivityInfo;" "uiOptions" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ActivityInfo;" "colorMode" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ActivityInfo;" "taskAffinity" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ActivityInfo;" "targetActivity" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ActivityInfo;" "permission" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ActivityInfo;" "parentActivityName" "Ljava/lang/String;" :type :jstring
  :access (:public))
(defjava "Landroid/content/pm/ActivityInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/pm/ComponentInfo;" "<init>" "()V")
    (dex-iput this "Landroid/content/pm/ActivityInfo;" "screenOrientation" "I"
      (dex-sget "Landroid/content/pm/ActivityInfo;" "SCREEN_ORIENTATION_UNSPECIFIED" "I"))))
(defjava "Landroid/content/pm/ActivityInfo;" "<init>" "(Landroid/content/pm/ActivityInfo;)V" :ret :void :args
  ((o :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/pm/ComponentInfo;" "<init>"
      "(Landroid/content/pm/ComponentInfo;)V"
      o)
    (dex-iput this "Landroid/content/pm/ActivityInfo;" "screenOrientation" "I"
      (dex-sget "Landroid/content/pm/ActivityInfo;" "SCREEN_ORIENTATION_UNSPECIFIED" "I"))
    (dex-iput this "Landroid/content/pm/ActivityInfo;" "theme" "I"
      (dex-iget o "Landroid/content/pm/ActivityInfo;" "theme" "I"))
    (dex-iput this "Landroid/content/pm/ActivityInfo;" "launchMode" "I"
      (dex-iget o "Landroid/content/pm/ActivityInfo;" "launchMode" "I"))
    (dex-iput this "Landroid/content/pm/ActivityInfo;" "flags" "I"
      (dex-iget o "Landroid/content/pm/ActivityInfo;" "flags" "I"))
    (dex-iput this "Landroid/content/pm/ActivityInfo;" "screenOrientation" "I"
      (dex-iget o "Landroid/content/pm/ActivityInfo;" "screenOrientation" "I"))
    (dex-iput this "Landroid/content/pm/ActivityInfo;" "configChanges" "I"
      (dex-iget o "Landroid/content/pm/ActivityInfo;" "configChanges" "I"))
    (dex-iput this "Landroid/content/pm/ActivityInfo;" "softInputMode" "I"
      (dex-iget o "Landroid/content/pm/ActivityInfo;" "softInputMode" "I"))
    (dex-iput-object this "Landroid/content/pm/ActivityInfo;" "taskAffinity" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ActivityInfo;" "taskAffinity" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ActivityInfo;" "targetActivity" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ActivityInfo;" "targetActivity" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ActivityInfo;" "permission" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ActivityInfo;" "permission" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ActivityInfo;" "parentActivityName" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ActivityInfo;" "parentActivityName" "Ljava/lang/String;"))))
(defjava "Landroid/content/pm/ActivityInfo;" "getThemeResource" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-iget this "Landroid/content/pm/ActivityInfo;" "theme" "I"))
        (dex-iget this "Landroid/content/pm/ActivityInfo;" "theme" "I")
        (if
          (dex-if-nez
            (dex-iget-object this "Landroid/content/pm/ComponentInfo;" "applicationInfo"
              "Landroid/content/pm/ApplicationInfo;"))
          (dex-iget
            (dex-iget-object this "Landroid/content/pm/ComponentInfo;" "applicationInfo"
              "Landroid/content/pm/ApplicationInfo;")
            "Landroid/content/pm/ApplicationInfo;"
            "theme"
            "I")
          0)))))
(defjava "Landroid/content/pm/ActivityInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ActivityInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (f :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/content/pm/ApplicationInfo;" :super "Landroid/content/pm/PackageItemInfo;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/content/pm/ApplicationInfo.java")
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_SYSTEM" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_DEBUGGABLE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_HAS_CODE" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_PERSISTENT" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_FACTORY_TEST" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_ALLOW_TASK_REPARENTING" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_ALLOW_CLEAR_USER_DATA" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_UPDATED_SYSTEM_APP" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_TEST_ONLY" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_SUPPORTS_SMALL_SCREENS" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_SUPPORTS_NORMAL_SCREENS" "I" :type :jint :access
  (:public :static :final)
  :value 1024)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_SUPPORTS_LARGE_SCREENS" "I" :type :jint :access
  (:public :static :final)
  :value 2048)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_RESIZEABLE_FOR_SCREENS" "I" :type :jint :access
  (:public :static :final)
  :value 4096)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_SUPPORTS_SCREEN_DENSITIES" "I" :type :jint :access
  (:public :static :final)
  :value 8192)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_VM_SAFE_MODE" "I" :type :jint :access
  (:public :static :final)
  :value 16384)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_ALLOW_BACKUP" "I" :type :jint :access
  (:public :static :final)
  :value 32768)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_KILL_AFTER_RESTORE" "I" :type :jint :access
  (:public :static :final)
  :value 65536)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_RESTORE_ANY_VERSION" "I" :type :jint :access
  (:public :static :final)
  :value 131072)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_EXTERNAL_STORAGE" "I" :type :jint :access
  (:public :static :final)
  :value 262144)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_SUPPORTS_XLARGE_SCREENS" "I" :type :jint :access
  (:public :static :final)
  :value 524288)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_LARGE_HEAP" "I" :type :jint :access
  (:public :static :final)
  :value 1048576)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_STOPPED" "I" :type :jint :access
  (:public :static :final)
  :value 2097152)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_SUPPORTS_RTL" "I" :type :jint :access
  (:public :static :final)
  :value 4194304)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_INSTALLED" "I" :type :jint :access
  (:public :static :final)
  :value 8388608)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_IS_DATA_ONLY" "I" :type :jint :access
  (:public :static :final)
  :value 16777216)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_IS_GAME" "I" :type :jint :access
  (:public :static :final)
  :value 33554432)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_FULL_BACKUP_ONLY" "I" :type :jint :access
  (:public :static :final)
  :value 67108864)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_USES_CLEARTEXT_TRAFFIC" "I" :type :jint :access
  (:public :static :final)
  :value 134217728)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_EXTRACT_NATIVE_LIBS" "I" :type :jint :access
  (:public :static :final)
  :value 268435456)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_HARDWARE_ACCELERATED" "I" :type :jint :access
  (:public :static :final)
  :value 536870912)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_SUSPENDED" "I" :type :jint :access
  (:public :static :final)
  :value 1073741824)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "FLAG_MULTIARCH" "I" :type :jint :access
  (:public :static :final)
  :value -2147483648)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "CATEGORY_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/content/pm/ApplicationInfo;" "taskAffinity" "Ljava/lang/String;" :type :jstring
  :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "permission" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "processName" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "className" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "backupAgentName" "Ljava/lang/String;" :type :jstring
  :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "manageSpaceActivityName" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "sourceDir" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "publicSourceDir" "Ljava/lang/String;" :type :jstring
  :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "nativeLibraryDir" "Ljava/lang/String;" :type :jstring
  :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "dataDir" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "deviceProtectedDataDir" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "appComponentFactory" "Ljava/lang/String;" :type :jstring
  :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "splitNames" "[Ljava/lang/String;" :type :jarray :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "splitSourceDirs" "[Ljava/lang/String;" :type :jarray
  :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "splitPublicSourceDirs" "[Ljava/lang/String;" :type
  :jarray :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "sharedLibraryFiles" "[Ljava/lang/String;" :type :jarray
  :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "theme" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "flags" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "descriptionRes" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "uid" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "minSdkVersion" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "targetSdkVersion" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "compileSdkVersion" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "category" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "requiresSmallestWidthDp" "I" :type :jint :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "compatibleWidthLimitDp" "I" :type :jint :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "largestWidthLimitDp" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "compileSdkVersionCodename" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "enabled" "Z" :type :jboolean :access (:public))
(defjava-field "Landroid/content/pm/ApplicationInfo;" "uiOptions" "I" :type :jint :access (:public))
(defjava "Landroid/content/pm/ApplicationInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/pm/PackageItemInfo;" "<init>" "()V")
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "flags" "I"
      (dex-or-int
        (dex-or-int
          (dex-or-int
            (dex-sget "Landroid/content/pm/ApplicationInfo;" "FLAG_HAS_CODE" "I")
            (dex-sget "Landroid/content/pm/ApplicationInfo;" "FLAG_INSTALLED" "I"))
          (dex-sget "Landroid/content/pm/ApplicationInfo;" "FLAG_SUPPORTS_RTL" "I"))
        (dex-sget "Landroid/content/pm/ApplicationInfo;" "FLAG_HARDWARE_ACCELERATED" "I")))
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "uid" "I"
      (dex-sget "Landroid/os/Process;" "APP_UID" "I"))
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "category" "I"
      (dex-sget "Landroid/content/pm/ApplicationInfo;" "CATEGORY_UNDEFINED" "I"))
    (dex-iput-boolean this "Landroid/content/pm/ApplicationInfo;" "enabled" "Z" 1)))
(defjava "Landroid/content/pm/ApplicationInfo;" "<init>" "(Landroid/content/pm/ApplicationInfo;)V" :ret :void
  :args ((o :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/pm/PackageItemInfo;" "<init>"
      "(Landroid/content/pm/PackageItemInfo;)V"
      o)
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "flags" "I"
      (dex-or-int
        (dex-or-int
          (dex-or-int
            (dex-sget "Landroid/content/pm/ApplicationInfo;" "FLAG_HAS_CODE" "I")
            (dex-sget "Landroid/content/pm/ApplicationInfo;" "FLAG_INSTALLED" "I"))
          (dex-sget "Landroid/content/pm/ApplicationInfo;" "FLAG_SUPPORTS_RTL" "I"))
        (dex-sget "Landroid/content/pm/ApplicationInfo;" "FLAG_HARDWARE_ACCELERATED" "I")))
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "uid" "I"
      (dex-sget "Landroid/os/Process;" "APP_UID" "I"))
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "category" "I"
      (dex-sget "Landroid/content/pm/ApplicationInfo;" "CATEGORY_UNDEFINED" "I"))
    (dex-iput-boolean this "Landroid/content/pm/ApplicationInfo;" "enabled" "Z" 1)
    (dex-iput-object this "Landroid/content/pm/ApplicationInfo;" "taskAffinity" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ApplicationInfo;" "taskAffinity" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ApplicationInfo;" "permission" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ApplicationInfo;" "permission" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ApplicationInfo;" "processName" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ApplicationInfo;" "processName" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ApplicationInfo;" "className" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ApplicationInfo;" "className" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ApplicationInfo;" "sourceDir" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ApplicationInfo;" "sourceDir" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ApplicationInfo;" "publicSourceDir" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ApplicationInfo;" "publicSourceDir" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ApplicationInfo;" "nativeLibraryDir" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ApplicationInfo;" "nativeLibraryDir" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ApplicationInfo;" "dataDir" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ApplicationInfo;" "dataDir" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ApplicationInfo;" "deviceProtectedDataDir" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ApplicationInfo;" "deviceProtectedDataDir" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ApplicationInfo;" "appComponentFactory" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ApplicationInfo;" "appComponentFactory" "Ljava/lang/String;"))
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "theme" "I"
      (dex-iget o "Landroid/content/pm/ApplicationInfo;" "theme" "I"))
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "flags" "I"
      (dex-iget o "Landroid/content/pm/ApplicationInfo;" "flags" "I"))
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "uid" "I"
      (dex-iget o "Landroid/content/pm/ApplicationInfo;" "uid" "I"))
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "minSdkVersion" "I"
      (dex-iget o "Landroid/content/pm/ApplicationInfo;" "minSdkVersion" "I"))
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "targetSdkVersion" "I"
      (dex-iget o "Landroid/content/pm/ApplicationInfo;" "targetSdkVersion" "I"))
    (dex-iput-boolean this "Landroid/content/pm/ApplicationInfo;" "enabled" "Z"
      (dex-iget-boolean o "Landroid/content/pm/ApplicationInfo;" "enabled" "Z"))
    (dex-iput this "Landroid/content/pm/ApplicationInfo;" "category" "I"
      (dex-iget o "Landroid/content/pm/ApplicationInfo;" "category" "I"))))
(defjava "Landroid/content/pm/ApplicationInfo;" "isProfileableByShell" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ApplicationInfo;" "isResourceOverlay" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ApplicationInfo;" "getGwpAsanMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method -1)))
(defjava "Landroid/content/pm/ApplicationInfo;" "getMemtagMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method -1)))
(defjava "Landroid/content/pm/ApplicationInfo;" "areAttributionsUserVisible" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ApplicationInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ApplicationInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (f :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/content/pm/ComponentInfo;" :super "Landroid/content/pm/PackageItemInfo;" :access
  (:public)
  :source "android/content/pm/ComponentInfo.java")
(defjava-field "Landroid/content/pm/ComponentInfo;" "applicationInfo" "Landroid/content/pm/ApplicationInfo;"
  :type :jobject
  :access (:public))
(defjava-field "Landroid/content/pm/ComponentInfo;" "processName" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ComponentInfo;" "splitName" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ComponentInfo;" "attributionTags" "[Ljava/lang/String;" :type :jarray
  :access (:public))
(defjava-field "Landroid/content/pm/ComponentInfo;" "descriptionRes" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ComponentInfo;" "enabled" "Z" :type :jboolean :access (:public))
(defjava-field "Landroid/content/pm/ComponentInfo;" "exported" "Z" :type :jboolean :access (:public))
(defjava-field "Landroid/content/pm/ComponentInfo;" "directBootAware" "Z" :type :jboolean :access (:public))
(defjava "Landroid/content/pm/ComponentInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/pm/PackageItemInfo;" "<init>" "()V")
    (dex-iput-boolean this "Landroid/content/pm/ComponentInfo;" "enabled" "Z" 1)))
(defjava "Landroid/content/pm/ComponentInfo;" "<init>" "(Landroid/content/pm/ComponentInfo;)V" :ret :void :args
  ((o :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/pm/PackageItemInfo;" "<init>"
      "(Landroid/content/pm/PackageItemInfo;)V"
      o)
    (dex-iput-boolean this "Landroid/content/pm/ComponentInfo;" "enabled" "Z" 1)
    (dex-iput-object this "Landroid/content/pm/ComponentInfo;" "applicationInfo"
      "Landroid/content/pm/ApplicationInfo;"
      (dex-iget-object o "Landroid/content/pm/ComponentInfo;" "applicationInfo"
        "Landroid/content/pm/ApplicationInfo;"))
    (dex-iput-object this "Landroid/content/pm/ComponentInfo;" "processName" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ComponentInfo;" "processName" "Ljava/lang/String;"))
    (dex-iput this "Landroid/content/pm/ComponentInfo;" "descriptionRes" "I"
      (dex-iget o "Landroid/content/pm/ComponentInfo;" "descriptionRes" "I"))
    (dex-iput-boolean this "Landroid/content/pm/ComponentInfo;" "enabled" "Z"
      (dex-iget-boolean o "Landroid/content/pm/ComponentInfo;" "enabled" "Z"))
    (dex-iput-boolean this "Landroid/content/pm/ComponentInfo;" "exported" "Z"
      (dex-iget-boolean o "Landroid/content/pm/ComponentInfo;" "exported" "Z"))
    (dex-iput-boolean this "Landroid/content/pm/ComponentInfo;" "directBootAware" "Z"
      (dex-iget-boolean o "Landroid/content/pm/ComponentInfo;" "directBootAware" "Z"))))
(defjava "Landroid/content/pm/ComponentInfo;" "isEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-nez (dex-iget-boolean this "Landroid/content/pm/ComponentInfo;" "enabled" "Z"))
          (or
            (dex-if-eqz
              (dex-iget-object this "Landroid/content/pm/ComponentInfo;" "applicationInfo"
                "Landroid/content/pm/ApplicationInfo;"))
            (dex-if-nez
              (dex-iget-boolean
                (dex-iget-object this "Landroid/content/pm/ComponentInfo;" "applicationInfo"
                  "Landroid/content/pm/ApplicationInfo;")
                "Landroid/content/pm/ApplicationInfo;"
                "enabled"
                "Z"))))))))
(defjava "Landroid/content/pm/ComponentInfo;" "getIconResource" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-iget this "Landroid/content/pm/PackageItemInfo;" "icon" "I"))
        (dex-iget this "Landroid/content/pm/PackageItemInfo;" "icon" "I")
        (if
          (dex-if-nez
            (dex-iget-object this "Landroid/content/pm/ComponentInfo;" "applicationInfo"
              "Landroid/content/pm/ApplicationInfo;"))
          (dex-iget
            (dex-iget-object this "Landroid/content/pm/ComponentInfo;" "applicationInfo"
              "Landroid/content/pm/ApplicationInfo;")
            "Landroid/content/pm/PackageItemInfo;"
            "icon"
            "I")
          0)))))
(defjava-class "Landroid/content/pm/FeatureInfo;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/pm/FeatureInfo.java")
(defjava-field "Landroid/content/pm/FeatureInfo;" "name" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/FeatureInfo;" "reqGlEsVersion" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/FeatureInfo;" "flags" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/FeatureInfo;" "version" "I" :type :jint :access (:public))
(defjava "Landroid/content/pm/FeatureInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/content/pm/InstallSourceInfo;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/pm/InstallSourceInfo.java")
(defjava "Landroid/content/pm/InstallSourceInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/pm/InstallSourceInfo;" "getInstallingPackageName" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/InstallSourceInfo;" "getInitiatingPackageName" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/InstallSourceInfo;" "getOriginatingPackageName" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/content/pm/LauncherApps;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/pm/LauncherApps.java")
(defjava "Landroid/content/pm/LauncherApps;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/pm/LauncherApps;" "getProfiles" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((l (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (dex-invoke-interface l "Ljava/util/List;" "add" "(Ljava/lang/Object;)Z"
        (dex-invoke-static "Landroid/os/Process;" "myUserHandle" "()Landroid/os/UserHandle;"))
      (return-from method l))))
(defjava "Landroid/content/pm/LauncherApps;" "hasShortcutHostPermission" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/LauncherApps;" "isPackageEnabled" "(Ljava/lang/String;Landroid/os/UserHandle;)Z"
  :ret :jboolean
  :args ((package-name :jstring) (user :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/content/pm/ModuleInfo;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/pm/ModuleInfo.java")
(defjava "Landroid/content/pm/ModuleInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/pm/ModuleInfo;" "getInstallingPackageName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ModuleInfo;" "getInitiatingPackageName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ModuleInfo;" "getOriginatingPackageName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/content/pm/PackageInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/content/pm/PackageInfo.java")
(defjava-field "Landroid/content/pm/PackageInfo;" "packageName" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "versionName" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "sharedUserId" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "requestedPermissions" "[Ljava/lang/String;" :type :jarray
  :access (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "splitNames" "[Ljava/lang/String;" :type :jarray :access
  (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "versionCode" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "sharedUserLabel" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "baseRevisionCode" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "requestedPermissionsFlags" "[I" :type :jarray :access
  (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "firstInstallTime" "J" :type :jlong :access (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "lastUpdateTime" "J" :type :jlong :access (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "applicationInfo" "Landroid/content/pm/ApplicationInfo;"
  :type :jobject
  :access (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "activities" "[Landroid/content/pm/ActivityInfo;" :type
  :jarray :access
  (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "receivers" "[Landroid/content/pm/ActivityInfo;" :type
  :jarray :access
  (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "services" "[Landroid/content/pm/ServiceInfo;" :type :jarray
  :access (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "providers" "[Landroid/content/pm/ProviderInfo;" :type
  :jarray :access
  (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "signatures" "[Landroid/content/pm/Signature;" :type :jarray
  :access (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "signingInfo" "Landroid/content/pm/SigningInfo;" :type
  :jobject :access
  (:public))
(defjava-field "Landroid/content/pm/PackageInfo;" "longVersionCode" "J" :type :jlong :access (:private))
(defjava "Landroid/content/pm/PackageInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/pm/PackageInfo;" "getLongVersionCode" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-cmp-long
            (dex-iget-wide this "Landroid/content/pm/PackageInfo;" "longVersionCode" "J")
            (dex-int-to-long 0)))
        (dex-iget-wide this "Landroid/content/pm/PackageInfo;" "longVersionCode" "J")
        (dex-int-to-long (dex-iget this "Landroid/content/pm/PackageInfo;" "versionCode" "I"))))))
(defjava "Landroid/content/pm/PackageInfo;" "setLongVersionCode" "(J)V" :ret :void :args
  ((long-version-code :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/content/pm/PackageInfo;" "longVersionCode" "J" long-version-code)
    (dex-iput this "Landroid/content/pm/PackageInfo;" "versionCode" "I" (dex-long-to-int long-version-code))))
(defjava "Landroid/content/pm/PackageInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (f :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/content/pm/PackageInstaller;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/pm/PackageInstaller.java")
(defjava "Landroid/content/pm/PackageInstaller;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/pm/PackageInstaller;" "getInstallingPackageName" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageInstaller;" "getInitiatingPackageName" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageInstaller;" "getOriginatingPackageName" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageInstaller;" "getAllSessions" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/content/pm/PackageInstaller$SessionInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static)
  :source "android/content/pm/PackageInstaller.java"
  :outer "Landroid/content/pm/PackageInstaller;")
(defjava-field "Landroid/content/pm/PackageInstaller$SessionInfo;" "appPackageName" "Ljava/lang/String;" :type
  :jstring)
(defjava-field "Landroid/content/pm/PackageInstaller$SessionInfo;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/content/pm/PackageInstaller$SessionInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/pm/PackageInstaller$SessionInfo;" "getAppPackageName" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/pm/PackageInstaller$SessionInfo;" "appPackageName"
        "Ljava/lang/String;"))))
(defjava "Landroid/content/pm/PackageInstaller$SessionInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageInstaller$SessionInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret
  :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/content/pm/PackageInstaller$SessionInfo;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/content/pm/PackageInstaller$SessionInfo;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/pm/PackageInstaller$SessionInfo$1;")))
        (dex-invoke-direct %new-1 "Landroid/content/pm/PackageInstaller$SessionInfo$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/content/pm/PackageInstaller$SessionInfo$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/content/pm/PackageInstaller.java")
(defjava "Landroid/content/pm/PackageInstaller$SessionInfo$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/pm/PackageInstaller$SessionInfo$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/content/pm/PackageInstaller$SessionInfo;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/content/pm/PackageInstaller$SessionInfo;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/content/pm/PackageInstaller$SessionInfo$1;" "newArray"
  "(I)[Landroid/content/pm/PackageInstaller$SessionInfo;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/content/pm/PackageInstaller$SessionInfo;" size))))
(defjava-class "Landroid/content/pm/PackageItemInfo;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/pm/PackageItemInfo.java")
(defjava-field "Landroid/content/pm/PackageItemInfo;" "name" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/PackageItemInfo;" "packageName" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/PackageItemInfo;" "labelRes" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/PackageItemInfo;" "icon" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/PackageItemInfo;" "banner" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/PackageItemInfo;" "logo" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/PackageItemInfo;" "nonLocalizedLabel" "Ljava/lang/CharSequence;" :type
  :jobject :access
  (:public))
(defjava-field "Landroid/content/pm/PackageItemInfo;" "metaData" "Landroid/os/Bundle;" :type :jobject :access
  (:public))
(defjava "Landroid/content/pm/PackageItemInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/pm/PackageItemInfo;" "<init>" "(Landroid/content/pm/PackageItemInfo;)V" :ret :void
  :args ((o :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/pm/PackageItemInfo;" "name" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/PackageItemInfo;" "name" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/PackageItemInfo;" "packageName" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/PackageItemInfo;" "packageName" "Ljava/lang/String;"))
    (dex-iput this "Landroid/content/pm/PackageItemInfo;" "labelRes" "I"
      (dex-iget o "Landroid/content/pm/PackageItemInfo;" "labelRes" "I"))
    (dex-iput this "Landroid/content/pm/PackageItemInfo;" "icon" "I"
      (dex-iget o "Landroid/content/pm/PackageItemInfo;" "icon" "I"))
    (dex-iput this "Landroid/content/pm/PackageItemInfo;" "banner" "I"
      (dex-iget o "Landroid/content/pm/PackageItemInfo;" "banner" "I"))
    (dex-iput this "Landroid/content/pm/PackageItemInfo;" "logo" "I"
      (dex-iget o "Landroid/content/pm/PackageItemInfo;" "logo" "I"))
    (dex-iput-object this "Landroid/content/pm/PackageItemInfo;" "nonLocalizedLabel" "Ljava/lang/CharSequence;"
      (dex-iget-object o "Landroid/content/pm/PackageItemInfo;" "nonLocalizedLabel" "Ljava/lang/CharSequence;"))
    (dex-iput-object this "Landroid/content/pm/PackageItemInfo;" "metaData" "Landroid/os/Bundle;"
      (dex-iget-object o "Landroid/content/pm/PackageItemInfo;" "metaData" "Landroid/os/Bundle;"))))
(defjava "Landroid/content/pm/PackageItemInfo;" "loadLabel"
  "(Landroid/content/pm/PackageManager;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((pm :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/content/pm/PackageItemInfo;" "nonLocalizedLabel"
          "Ljava/lang/CharSequence;"))
      (return-from method
        (dex-iget-object this "Landroid/content/pm/PackageItemInfo;" "nonLocalizedLabel"
          "Ljava/lang/CharSequence;")))
    (let
      ((l (if (dex-if-nez (dex-iget this "Landroid/content/pm/PackageItemInfo;" "labelRes" "I")) (dex-invoke-virtual pm "Landroid/content/pm/PackageManager;" "getText" "(Ljava/lang/String;ILandroid/content/pm/ApplicationInfo;)Ljava/lang/CharSequence;" (dex-iget-object this "Landroid/content/pm/PackageItemInfo;" "packageName" "Ljava/lang/String;") (dex-iget this "Landroid/content/pm/PackageItemInfo;" "labelRes" "I") 0) 0)))
      (return-from method
        (if
          (dex-if-nez l)
          l
          (if
            (dex-if-nez
              (dex-iget-object this "Landroid/content/pm/PackageItemInfo;" "name" "Ljava/lang/String;"))
            (dex-iget-object this "Landroid/content/pm/PackageItemInfo;" "name" "Ljava/lang/String;")
            (dex-iget-object this "Landroid/content/pm/PackageItemInfo;" "packageName" "Ljava/lang/String;")))))))
(defjava "Landroid/content/pm/PackageItemInfo;" "loadIcon"
  "(Landroid/content/pm/PackageManager;)Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ((pm :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageItemInfo;" "loadXmlMetaData"
  "(Landroid/content/pm/PackageManager;Ljava/lang/String;)Landroid/content/res/XmlResourceParser;"
  :ret :jobject
  :args ((pm :jobject) (name :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Landroid/content/pm/PackageItemInfo;" "metaData" "Landroid/os/Bundle;"))
      (return-from method 0))
    (let
      ((resid (dex-invoke-virtual (dex-iget-object this "Landroid/content/pm/PackageItemInfo;" "metaData" "Landroid/os/Bundle;") "Landroid/os/Bundle;" "getInt" "(Ljava/lang/String;)I" name)))
      (when (dex-if-eqz resid) (return-from method 0))
      (dex-try
        (return-from method
          (dex-invoke-virtual
            (dex-invoke-virtual pm "Landroid/content/pm/PackageManager;" "getResourcesForApplication"
              "(Ljava/lang/String;)Landroid/content/res/Resources;"
              (dex-iget-object this "Landroid/content/pm/PackageItemInfo;" "packageName" "Ljava/lang/String;"))
            "Landroid/content/res/Resources;"
            "getXml"
            "(I)Landroid/content/res/XmlResourceParser;"
            resid))
        (:catch
          ("Landroid/content/pm/PackageManager$NameNotFoundException;"
            "Landroid/content/res/Resources$NotFoundException;")
          e
          (return-from method 0))))))
(defjava-class "Landroid/content/pm/PackageManager;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/content/pm/PackageManager.java")
(defjava-field "Landroid/content/pm/PackageManager;" "GET_ACTIVITIES" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_RECEIVERS" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_SERVICES" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_PROVIDERS" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_INSTRUMENTATION" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_INTENT_FILTERS" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_SIGNATURES" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_RESOLVED_FILTER" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_META_DATA" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_GIDS" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_DISABLED_COMPONENTS" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/content/pm/PackageManager;" "MATCH_DISABLED_COMPONENTS" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_SHARED_LIBRARY_FILES" "I" :type :jint :access
  (:public :static :final)
  :value 1024)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_URI_PERMISSION_PATTERNS" "I" :type :jint :access
  (:public :static :final)
  :value 2048)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_PERMISSIONS" "I" :type :jint :access
  (:public :static :final)
  :value 4096)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_UNINSTALLED_PACKAGES" "I" :type :jint :access
  (:public :static :final)
  :value 8192)
(defjava-field "Landroid/content/pm/PackageManager;" "MATCH_UNINSTALLED_PACKAGES" "I" :type :jint :access
  (:public :static :final)
  :value 8192)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_CONFIGURATIONS" "I" :type :jint :access
  (:public :static :final)
  :value 16384)
(defjava-field "Landroid/content/pm/PackageManager;" "MATCH_DISABLED_UNTIL_USED_COMPONENTS" "I" :type :jint
  :access (:public :static :final)
  :value 32768)
(defjava-field "Landroid/content/pm/PackageManager;" "MATCH_DEFAULT_ONLY" "I" :type :jint :access
  (:public :static :final)
  :value 65536)
(defjava-field "Landroid/content/pm/PackageManager;" "MATCH_ALL" "I" :type :jint :access
  (:public :static :final)
  :value 131072)
(defjava-field "Landroid/content/pm/PackageManager;" "MATCH_DIRECT_BOOT_UNAWARE" "I" :type :jint :access
  (:public :static :final)
  :value 262144)
(defjava-field "Landroid/content/pm/PackageManager;" "MATCH_DIRECT_BOOT_AWARE" "I" :type :jint :access
  (:public :static :final)
  :value 524288)
(defjava-field "Landroid/content/pm/PackageManager;" "MATCH_SYSTEM_ONLY" "I" :type :jint :access
  (:public :static :final)
  :value 1048576)
(defjava-field "Landroid/content/pm/PackageManager;" "GET_SIGNING_CERTIFICATES" "I" :type :jint :access
  (:public :static :final)
  :value 134217728)
(defjava-field "Landroid/content/pm/PackageManager;" "MATCH_APEX" "I" :type :jint :access
  (:public :static :final)
  :value 1073741824)
(defjava-field "Landroid/content/pm/PackageManager;" "COMPONENT_ENABLED_STATE_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/pm/PackageManager;" "COMPONENT_ENABLED_STATE_ENABLED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/PackageManager;" "COMPONENT_ENABLED_STATE_DISABLED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/pm/PackageManager;" "COMPONENT_ENABLED_STATE_DISABLED_USER" "I" :type :jint
  :access (:public :static :final)
  :value 3)
(defjava-field "Landroid/content/pm/PackageManager;" "COMPONENT_ENABLED_STATE_DISABLED_UNTIL_USED" "I" :type
  :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/pm/PackageManager;" "DONT_KILL_APP" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/PackageManager;" "SYNCHRONOUS" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/pm/PackageManager;" "PERMISSION_GRANTED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/pm/PackageManager;" "PERMISSION_DENIED" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/content/pm/PackageManager;" "SIGNATURE_MATCH" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/pm/PackageManager;" "SIGNATURE_NO_MATCH" "I" :type :jint :access
  (:public :static :final)
  :value -3)
(defjava-field "Landroid/content/pm/PackageManager;" "SIGNATURE_UNKNOWN_PACKAGE" "I" :type :jint :access
  (:public :static :final)
  :value -4)
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_TOUCHSCREEN" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.hardware.touchscreen"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_WIFI" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.hardware.wifi"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_CAMERA" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.hardware.camera"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_TELEPHONY" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.hardware.telephony"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_LEANBACK" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.software.leanback"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_WATCH" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.hardware.type.watch"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_AUTOMOTIVE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.hardware.type.automotive"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_PC" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.hardware.type.pc"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_FAKETOUCH" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.hardware.faketouch"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_SCREEN_PORTRAIT" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.hardware.screen.portrait"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_SCREEN_LANDSCAPE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.hardware.screen.landscape"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_VULKAN_HARDWARE_VERSION" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.hardware.vulkan.version"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_APP_WIDGETS" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.software.app_widgets"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_INPUT_METHODS" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.software.input_methods"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_BACKUP" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.software.backup"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_PRINTING" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.software.print"))
(defjava-field "Landroid/content/pm/PackageManager;" "FEATURE_EMBEDDED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.hardware.type.embedded"))
(defjava-field "Landroid/content/pm/PackageManager;" "CERT_INPUT_RAW_X509" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/pm/PackageManager;" "CERT_INPUT_SHA256" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava "Landroid/content/pm/PackageManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/pm/PackageManager;" "getPackageInfo"
  "(Ljava/lang/String;I)Landroid/content/pm/PackageInfo;"
  :ret :jobject
  :args ((package-name :jstring) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getPackageInfo"
  "(Ljava/lang/String;Landroid/content/pm/PackageManager$PackageInfoFlags;)Landroid/content/pm/PackageInfo;"
  :ret :jobject
  :args ((package-name :jstring) (flags :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "getPackageInfo"
        "(Ljava/lang/String;I)Landroid/content/pm/PackageInfo;"
        package-name
        (dex-long-to-int
          (dex-invoke-virtual flags "Landroid/content/pm/PackageManager$PackageInfoFlags;" "getValue" "()J"))))))
(defjava "Landroid/content/pm/PackageManager;" "getApplicationInfo"
  "(Ljava/lang/String;I)Landroid/content/pm/ApplicationInfo;"
  :ret :jobject
  :args ((package-name :jstring) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getApplicationInfo"
  "(Ljava/lang/String;Landroid/content/pm/PackageManager$ApplicationInfoFlags;)Landroid/content/pm/ApplicationInfo;"
  :ret :jobject
  :args ((package-name :jstring) (flags :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "getApplicationInfo"
        "(Ljava/lang/String;I)Landroid/content/pm/ApplicationInfo;"
        package-name
        (dex-long-to-int
          (dex-invoke-virtual flags "Landroid/content/pm/PackageManager$ApplicationInfoFlags;" "getValue" "()J"))))))
(defjava "Landroid/content/pm/PackageManager;" "getActivityInfo"
  "(Landroid/content/ComponentName;I)Landroid/content/pm/ActivityInfo;"
  :ret :jobject
  :args ((component :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getActivityInfo"
  "(Landroid/content/ComponentName;Landroid/content/pm/PackageManager$ComponentInfoFlags;)Landroid/content/pm/ActivityInfo;"
  :ret :jobject
  :args ((component :jobject) (flags :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "getActivityInfo"
        "(Landroid/content/ComponentName;I)Landroid/content/pm/ActivityInfo;"
        component
        (dex-long-to-int
          (dex-invoke-virtual flags "Landroid/content/pm/PackageManager$ComponentInfoFlags;" "getValue" "()J"))))))
(defjava "Landroid/content/pm/PackageManager;" "getReceiverInfo"
  "(Landroid/content/ComponentName;I)Landroid/content/pm/ActivityInfo;"
  :ret :jobject
  :args ((component :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getServiceInfo"
  "(Landroid/content/ComponentName;I)Landroid/content/pm/ServiceInfo;"
  :ret :jobject
  :args ((component :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getProviderInfo"
  "(Landroid/content/ComponentName;I)Landroid/content/pm/ProviderInfo;"
  :ret :jobject
  :args ((component :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getProviderInfo"
  "(Landroid/content/ComponentName;Landroid/content/pm/PackageManager$ComponentInfoFlags;)Landroid/content/pm/ProviderInfo;"
  :ret :jobject
  :args ((component :jobject) (flags :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "getProviderInfo"
        "(Landroid/content/ComponentName;I)Landroid/content/pm/ProviderInfo;"
        component
        (dex-long-to-int
          (dex-invoke-virtual flags "Landroid/content/pm/PackageManager$ComponentInfoFlags;" "getValue" "()J"))))))
(defjava "Landroid/content/pm/PackageManager;" "resolveContentProvider"
  "(Ljava/lang/String;I)Landroid/content/pm/ProviderInfo;"
  :ret :jobject
  :args ((authority :jstring) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getInstalledPackages" "(I)Ljava/util/List;" :ret :jobject :args
  ((flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getInstalledApplications" "(I)Ljava/util/List;" :ret :jobject
  :args ((flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "queryIntentActivities"
  "(Landroid/content/Intent;I)Ljava/util/List;"
  :ret :jobject
  :args ((intent :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "queryIntentActivities"
  "(Landroid/content/Intent;Landroid/content/pm/PackageManager$ResolveInfoFlags;)Ljava/util/List;"
  :ret :jobject
  :args ((intent :jobject) (flags :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "queryIntentActivities"
        "(Landroid/content/Intent;I)Ljava/util/List;"
        intent
        (dex-long-to-int
          (dex-invoke-virtual flags "Landroid/content/pm/PackageManager$ResolveInfoFlags;" "getValue" "()J"))))))
(defjava "Landroid/content/pm/PackageManager;" "queryIntentServices"
  "(Landroid/content/Intent;I)Ljava/util/List;"
  :ret :jobject
  :args ((intent :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "queryBroadcastReceivers"
  "(Landroid/content/Intent;I)Ljava/util/List;"
  :ret :jobject
  :args ((intent :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "queryIntentContentProviders"
  "(Landroid/content/Intent;I)Ljava/util/List;"
  :ret :jobject
  :args ((intent :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "resolveActivity"
  "(Landroid/content/Intent;I)Landroid/content/pm/ResolveInfo;"
  :ret :jobject
  :args ((intent :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "resolveActivity"
  "(Landroid/content/Intent;Landroid/content/pm/PackageManager$ResolveInfoFlags;)Landroid/content/pm/ResolveInfo;"
  :ret :jobject
  :args ((intent :jobject) (flags :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "resolveActivity"
        "(Landroid/content/Intent;I)Landroid/content/pm/ResolveInfo;"
        intent
        (dex-long-to-int
          (dex-invoke-virtual flags "Landroid/content/pm/PackageManager$ResolveInfoFlags;" "getValue" "()J"))))))
(defjava "Landroid/content/pm/PackageManager;" "resolveService"
  "(Landroid/content/Intent;I)Landroid/content/pm/ResolveInfo;"
  :ret :jobject
  :args ((intent :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getLaunchIntentForPackage"
  "(Ljava/lang/String;)Landroid/content/Intent;"
  :ret :jobject
  :args ((package-name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "checkPermission" "(Ljava/lang/String;Ljava/lang/String;)I" :ret
  :jint :args
  ((perm-name :jstring) (package-name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "hasSystemFeature" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((feature-name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "hasSystemFeature" "(Ljava/lang/String;I)Z" :ret :jboolean :args
  ((feature-name :jstring) (version :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "hasSystemFeature" "(Ljava/lang/String;)Z"
        feature-name))))
(defjava "Landroid/content/pm/PackageManager;" "getSystemAvailableFeatures"
  "()[Landroid/content/pm/FeatureInfo;"
  :ret :jarray
  :args ()
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/content/pm/FeatureInfo;" 0))))
(defjava "Landroid/content/pm/PackageManager;" "setComponentEnabledSetting"
  "(Landroid/content/ComponentName;II)V"
  :ret :void
  :args ((component-name :jobject) (new-state :jint) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getComponentEnabledSetting"
  "(Landroid/content/ComponentName;)I"
  :ret :jint
  :args ((component-name :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "setApplicationEnabledSetting" "(Ljava/lang/String;II)V" :ret
  :void :args
  ((package-name :jstring) (new-state :jint) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getApplicationEnabledSetting" "(Ljava/lang/String;)I" :ret
  :jint :args
  ((package-name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getInstallerPackageName"
  "(Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((package-name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getInstallSourceInfo"
  "(Ljava/lang/String;)Landroid/content/pm/InstallSourceInfo;"
  :ret :jobject
  :args ((package-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/pm/InstallSourceInfo;")))
        (dex-invoke-direct %new-1 "Landroid/content/pm/InstallSourceInfo;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/pm/PackageManager;" "getApplicationLabel"
  "(Landroid/content/pm/ApplicationInfo;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((info :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getApplicationIcon"
  "(Landroid/content/pm/ApplicationInfo;)Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ((info :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getApplicationIcon"
  "(Ljava/lang/String;)Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ((package-name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getText"
  "(Ljava/lang/String;ILandroid/content/pm/ApplicationInfo;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((package-name :jstring) (resid :jint) (app-info :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getResourcesForApplication"
  "(Landroid/content/pm/ApplicationInfo;)Landroid/content/res/Resources;"
  :ret :jobject
  :args ((app :jobject))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getResourcesForApplication"
  "(Ljava/lang/String;)Landroid/content/res/Resources;"
  :ret :jobject
  :args ((package-name :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getPackagesForUid" "(I)[Ljava/lang/String;" :ret :jarray :args
  ((uid :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getNameForUid" "(I)Ljava/lang/String;" :ret :jstring :args
  ((uid :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getPackageUid" "(Ljava/lang/String;I)I" :ret :jint :args
  ((package-name :jstring) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "isSafeMode" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "getPermissionInfo"
  "(Ljava/lang/String;I)Landroid/content/pm/PermissionInfo;"
  :ret :jobject
  :args ((perm-name :jstring) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "checkSignatures" "(Ljava/lang/String;Ljava/lang/String;)I" :ret
  :jint :args
  ((package-name1 :jstring) (package-name2 :jstring))
  :access (:public :abstract))
(defjava "Landroid/content/pm/PackageManager;" "isInstantApp" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageManager;" "isInstantApp" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((package-name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageManager;" "canRequestPackageInstalls" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageManager;" "getPackageInstaller" "()Landroid/content/pm/PackageInstaller;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageManager;" "isPackageSuspended" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageManager;" "isDeviceUpgrading" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageManager;" "getLeanbackLaunchIntentForPackage"
  "(Ljava/lang/String;)Landroid/content/Intent;"
  :ret :jobject
  :args ((package-name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageManager;" "getModuleInfo"
  "(Ljava/lang/String;I)Landroid/content/pm/ModuleInfo;"
  :ret :jobject
  :args ((package-name :jstring) (flags :jint))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Landroid/content/pm/PackageManager$NameNotFoundException;")))
        (dex-invoke-direct %new-1 "Landroid/content/pm/PackageManager$NameNotFoundException;" "<init>"
          "(Ljava/lang/String;)V"
          package-name)
        %new-1))))
(defjava "Landroid/content/pm/PackageManager;" "getDefaultActivityIcon"
  "()Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageManager;" "getActivityIcon"
  "(Landroid/content/ComponentName;)Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ((activity-name :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageManager;" "resolveContentProvider"
  "(Ljava/lang/String;Landroid/content/pm/PackageManager$ComponentInfoFlags;)Landroid/content/pm/ProviderInfo;"
  :ret :jobject
  :args ((authority :jstring) (flags :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "resolveContentProvider"
        "(Ljava/lang/String;I)Landroid/content/pm/ProviderInfo;"
        authority
        (dex-long-to-int
          (dex-invoke-virtual flags "Landroid/content/pm/PackageManager$ComponentInfoFlags;" "getValue" "()J"))))))
(defjava "Landroid/content/pm/PackageManager;" "getDrawable"
  "(Ljava/lang/String;ILandroid/content/pm/ApplicationInfo;)Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ((package-name :jstring) (resid :jint) (app-info :jobject))
  :access (:public)
  (block method
    (when (dex-if-eqz resid) (return-from method 0))
    (dex-try
      (let
        ((r (if (dex-if-nez app-info) (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "getResourcesForApplication" "(Landroid/content/pm/ApplicationInfo;)Landroid/content/res/Resources;" app-info) (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "getResourcesForApplication" "(Ljava/lang/String;)Landroid/content/res/Resources;" package-name))))
        (return-from method
          (dex-invoke-virtual r "Landroid/content/res/Resources;" "getDrawable"
            "(I)Landroid/graphics/drawable/Drawable;"
            resid)))
      (:catch
        ("Landroid/content/pm/PackageManager$NameNotFoundException;" "Ljava/lang/RuntimeException;")
        e
        (return-from method 0)))))
(defjava "Landroid/content/pm/PackageManager;" "hasSigningCertificate" "(Ljava/lang/String;[BI)Z" :ret
  :jboolean :args
  ((package-name :jstring) (certificate :jarray) (type :jint))
  :access (:public)
  (block method
    (dex-try
      (let
        ((info (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "getPackageInfo" "(Ljava/lang/String;I)Landroid/content/pm/PackageInfo;" package-name (dex-sget "Landroid/content/pm/PackageManager;" "GET_SIGNING_CERTIFICATES" "I"))))
        (let
          ((signers (if (dex-if-nez (dex-iget-object info "Landroid/content/pm/PackageInfo;" "signingInfo" "Landroid/content/pm/SigningInfo;")) (dex-invoke-virtual (dex-iget-object info "Landroid/content/pm/PackageInfo;" "signingInfo" "Landroid/content/pm/SigningInfo;") "Landroid/content/pm/SigningInfo;" "getApkContentsSigners" "()[Landroid/content/pm/Signature;") (dex-iget-object info "Landroid/content/pm/PackageInfo;" "signatures" "[Landroid/content/pm/Signature;"))))
          (when (dex-if-eqz signers) (return-from method 0))
          (let
            ((%array-3 signers) (%i-4 0) (s 0))
            (block break-1
              (loop
                (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
                (setq s (dex-aget-object %array-3 %i-4))
                (block continue-2
                  (let
                    ((b (dex-invoke-virtual s "Landroid/content/pm/Signature;" "toByteArray" "()[B")))
                    (when
                      (dex-if-eq type
                        (dex-sget "Landroid/content/pm/PackageManager;" "CERT_INPUT_SHA256" "I"))
                      (setq b
                        (dex-invoke-virtual
                          (dex-invoke-static "Ljava/security/MessageDigest;" "getInstance"
                            "(Ljava/lang/String;)Ljava/security/MessageDigest;"
                            (dex-const-string "SHA-256"))
                          "Ljava/security/MessageDigest;"
                          "digest"
                          "([B)[B"
                          b)))
                    (when
                      (dex-if-nez (dex-invoke-static "Ljava/util/Arrays;" "equals" "([B[B)Z" b certificate))
                      (return-from method 1))))
                (setq %i-4 (dex-add-int %i-4 1)))))))
      (:catch
        ("Landroid/content/pm/PackageManager$NameNotFoundException;" "Ljava/security/NoSuchAlgorithmException;")
        e
        (return-from method 0)))
    (return-from method 0)))
(defjava "Landroid/content/pm/PackageManager;" "isAutoRevokeWhitelisted" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/content/pm/PackageManager;" "isPermissionRevokedByPolicy"
  "(Ljava/lang/String;Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((perm-name :jstring) (package-name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/PackageManager;" "queryIntentActivityOptions"
  "(Landroid/content/ComponentName;[Landroid/content/Intent;Landroid/content/Intent;I)Ljava/util/List;"
  :ret :jobject
  :args ((caller :jobject) (specifics :jarray) (intent :jobject) (flags :jint))
  :access (:public)
  (block method
    (let
      ((out (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (let
        ((seen (let ((%new-2 (dex-new-instance "Ljava/util/HashSet;"))) (dex-invoke-direct %new-2 "Ljava/util/HashSet;" "<init>" "()V") %new-2)))
        (when
          (dex-if-nez specifics)
          (let*
            ((i 0))
            (block break-3
              (loop
                (unless (dex-if-lt i (dex-array-length specifics)) (return-from break-3))
                (block continue-4
                  (progn
                    (when (dex-if-eqz (dex-aget-object specifics i)) (return-from continue-4))
                    (let
                      ((r (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "resolveActivity" "(Landroid/content/Intent;I)Landroid/content/pm/ResolveInfo;" (dex-aget-object specifics i) flags)))
                      (when
                        (or
                          (or
                            (dex-if-eqz r)
                            (dex-if-eqz
                              (dex-iget-object r "Landroid/content/pm/ResolveInfo;" "activityInfo"
                                "Landroid/content/pm/ActivityInfo;")))
                          (not
                            (dex-if-nez
                              (dex-invoke-virtual seen "Ljava/util/HashSet;" "add" "(Ljava/lang/Object;)Z"
                                (let
                                  ((%builder-5 (dex-new-instance "Ljava/lang/StringBuilder;")))
                                  (dex-invoke-direct %builder-5 "Ljava/lang/StringBuilder;" "<init>" "()V")
                                  (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                    (dex-iget-object
                                      (dex-iget-object r "Landroid/content/pm/ResolveInfo;" "activityInfo"
                                        "Landroid/content/pm/ActivityInfo;")
                                      "Landroid/content/pm/PackageItemInfo;"
                                      "packageName"
                                      "Ljava/lang/String;"))
                                  (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                    (dex-const-string "/"))
                                  (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                    (dex-iget-object
                                      (dex-iget-object r "Landroid/content/pm/ResolveInfo;" "activityInfo"
                                        "Landroid/content/pm/ActivityInfo;")
                                      "Landroid/content/pm/PackageItemInfo;"
                                      "name"
                                      "Ljava/lang/String;"))
                                  (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "toString"
                                    "()Ljava/lang/String;"))))))
                        (return-from continue-4))
                      (dex-iput r "Landroid/content/pm/ResolveInfo;" "specificIndex" "I" i)
                      (dex-invoke-virtual out "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" r))))
                (setq i (dex-add-int i 1))))))
        (let
          ((%iterator-10 (dex-invoke-interface (dex-invoke-virtual this "Landroid/content/pm/PackageManager;" "queryIntentActivities" "(Landroid/content/Intent;I)Ljava/util/List;" intent flags) "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
            (r-2 0))
          (block break-7
            (loop
              (unless
                (dex-if-nez (dex-invoke-interface %iterator-10 "Ljava/util/Iterator;" "hasNext" "()Z"))
                (return-from break-7))
              (setq r-2
                (dex-invoke-interface %iterator-10 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
              (block continue-8
                (when
                  (or
                    (dex-if-eqz
                      (dex-iget-object r-2 "Landroid/content/pm/ResolveInfo;" "activityInfo"
                        "Landroid/content/pm/ActivityInfo;"))
                    (dex-if-nez
                      (dex-invoke-virtual seen "Ljava/util/HashSet;" "add" "(Ljava/lang/Object;)Z"
                        (let
                          ((%builder-9 (dex-new-instance "Ljava/lang/StringBuilder;")))
                          (dex-invoke-direct %builder-9 "Ljava/lang/StringBuilder;" "<init>" "()V")
                          (dex-invoke-virtual %builder-9 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-iget-object
                              (dex-iget-object r-2 "Landroid/content/pm/ResolveInfo;" "activityInfo"
                                "Landroid/content/pm/ActivityInfo;")
                              "Landroid/content/pm/PackageItemInfo;"
                              "packageName"
                              "Ljava/lang/String;"))
                          (dex-invoke-virtual %builder-9 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-const-string "/"))
                          (dex-invoke-virtual %builder-9 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-iget-object
                              (dex-iget-object r-2 "Landroid/content/pm/ResolveInfo;" "activityInfo"
                                "Landroid/content/pm/ActivityInfo;")
                              "Landroid/content/pm/PackageItemInfo;"
                              "name"
                              "Ljava/lang/String;"))
                          (dex-invoke-virtual %builder-9 "Ljava/lang/StringBuilder;" "toString"
                            "()Ljava/lang/String;")))))
                  (dex-invoke-virtual out "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" r-2))))))
        (return-from method out)))))
(defjava "Landroid/content/pm/PackageManager;" "getUserBadgedLabel"
  "(Ljava/lang/CharSequence;Landroid/os/UserHandle;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((label :jobject) (user :jobject))
  :access (:public)
  (block method (return-from method label)))
(defjava-class "Landroid/content/pm/PackageManager$NameNotFoundException;" :super
  "Landroid/util/AndroidException;"
  :access (:public :static)
  :source "android/content/pm/PackageManager.java"
  :outer "Landroid/content/pm/PackageManager;")
(defjava "Landroid/content/pm/PackageManager$NameNotFoundException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "()V")))
(defjava "Landroid/content/pm/PackageManager$NameNotFoundException;" "<init>" "(Ljava/lang/String;)V" :ret
  :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V" name)))
(defjava-class "Landroid/content/pm/PackageManager$PackageInfoFlags;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/content/pm/PackageManager.java"
  :outer "Landroid/content/pm/PackageManager;")
(defjava-field "Landroid/content/pm/PackageManager$PackageInfoFlags;" "value" "J" :type :jlong :access
  (:private :final))
(defjava "Landroid/content/pm/PackageManager$PackageInfoFlags;" "<init>" "(J)V" :ret :void :args
  ((value :jlong))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/content/pm/PackageManager$PackageInfoFlags;" "value" "J" value)))
(defjava "Landroid/content/pm/PackageManager$PackageInfoFlags;" "of"
  "(J)Landroid/content/pm/PackageManager$PackageInfoFlags;"
  :ret :jobject
  :args ((value :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/pm/PackageManager$PackageInfoFlags;")))
        (dex-invoke-direct %new-1 "Landroid/content/pm/PackageManager$PackageInfoFlags;" "<init>" "(J)V" value)
        %new-1))))
(defjava "Landroid/content/pm/PackageManager$PackageInfoFlags;" "getValue" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-wide this "Landroid/content/pm/PackageManager$PackageInfoFlags;" "value" "J"))))
(defjava-class "Landroid/content/pm/PackageManager$ApplicationInfoFlags;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/content/pm/PackageManager.java"
  :outer "Landroid/content/pm/PackageManager;")
(defjava-field "Landroid/content/pm/PackageManager$ApplicationInfoFlags;" "value" "J" :type :jlong :access
  (:private :final))
(defjava "Landroid/content/pm/PackageManager$ApplicationInfoFlags;" "<init>" "(J)V" :ret :void :args
  ((value :jlong))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/content/pm/PackageManager$ApplicationInfoFlags;" "value" "J" value)))
(defjava "Landroid/content/pm/PackageManager$ApplicationInfoFlags;" "of"
  "(J)Landroid/content/pm/PackageManager$ApplicationInfoFlags;"
  :ret :jobject
  :args ((value :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/pm/PackageManager$ApplicationInfoFlags;")))
        (dex-invoke-direct %new-1 "Landroid/content/pm/PackageManager$ApplicationInfoFlags;" "<init>" "(J)V"
          value)
        %new-1))))
(defjava "Landroid/content/pm/PackageManager$ApplicationInfoFlags;" "getValue" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-wide this "Landroid/content/pm/PackageManager$ApplicationInfoFlags;" "value" "J"))))
(defjava-class "Landroid/content/pm/PackageManager$ComponentInfoFlags;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/content/pm/PackageManager.java"
  :outer "Landroid/content/pm/PackageManager;")
(defjava-field "Landroid/content/pm/PackageManager$ComponentInfoFlags;" "value" "J" :type :jlong :access
  (:private :final))
(defjava "Landroid/content/pm/PackageManager$ComponentInfoFlags;" "<init>" "(J)V" :ret :void :args
  ((value :jlong))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/content/pm/PackageManager$ComponentInfoFlags;" "value" "J" value)))
(defjava "Landroid/content/pm/PackageManager$ComponentInfoFlags;" "of"
  "(J)Landroid/content/pm/PackageManager$ComponentInfoFlags;"
  :ret :jobject
  :args ((value :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/pm/PackageManager$ComponentInfoFlags;")))
        (dex-invoke-direct %new-1 "Landroid/content/pm/PackageManager$ComponentInfoFlags;" "<init>" "(J)V"
          value)
        %new-1))))
(defjava "Landroid/content/pm/PackageManager$ComponentInfoFlags;" "getValue" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-wide this "Landroid/content/pm/PackageManager$ComponentInfoFlags;" "value" "J"))))
(defjava-class "Landroid/content/pm/PackageManager$ResolveInfoFlags;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/content/pm/PackageManager.java"
  :outer "Landroid/content/pm/PackageManager;")
(defjava-field "Landroid/content/pm/PackageManager$ResolveInfoFlags;" "value" "J" :type :jlong :access
  (:private :final))
(defjava "Landroid/content/pm/PackageManager$ResolveInfoFlags;" "<init>" "(J)V" :ret :void :args
  ((value :jlong))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/content/pm/PackageManager$ResolveInfoFlags;" "value" "J" value)))
(defjava "Landroid/content/pm/PackageManager$ResolveInfoFlags;" "of"
  "(J)Landroid/content/pm/PackageManager$ResolveInfoFlags;"
  :ret :jobject
  :args ((value :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/pm/PackageManager$ResolveInfoFlags;")))
        (dex-invoke-direct %new-1 "Landroid/content/pm/PackageManager$ResolveInfoFlags;" "<init>" "(J)V" value)
        %new-1))))
(defjava "Landroid/content/pm/PackageManager$ResolveInfoFlags;" "getValue" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-wide this "Landroid/content/pm/PackageManager$ResolveInfoFlags;" "value" "J"))))
(defjava-class "Landroid/content/pm/PermissionInfo;" :super "Landroid/content/pm/PackageItemInfo;" :access
  (:public)
  :source "android/content/pm/PermissionInfo.java")
(defjava-field "Landroid/content/pm/PermissionInfo;" "PROTECTION_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/pm/PermissionInfo;" "PROTECTION_DANGEROUS" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/PermissionInfo;" "PROTECTION_SIGNATURE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/pm/PermissionInfo;" "protectionLevel" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/PermissionInfo;" "group" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/PermissionInfo;" "PROTECTION_MASK_BASE" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/content/pm/PermissionInfo;" "PROTECTION_MASK_FLAGS" "I" :type :jint :access
  (:public :static :final)
  :value 65520)
(defjava "Landroid/content/pm/PermissionInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/content/pm/PackageItemInfo;" "<init>" "()V")))
(defjava "Landroid/content/pm/PermissionInfo;" "getProtection" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-and-int
        (dex-iget this "Landroid/content/pm/PermissionInfo;" "protectionLevel" "I")
        (dex-sget "Landroid/content/pm/PermissionInfo;" "PROTECTION_MASK_BASE" "I")))))
(defjava "Landroid/content/pm/PermissionInfo;" "getProtectionFlags" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-and-int
        (dex-iget this "Landroid/content/pm/PermissionInfo;" "protectionLevel" "I")
        (dex-not-int (dex-sget "Landroid/content/pm/PermissionInfo;" "PROTECTION_MASK_BASE" "I"))))))
(defjava-class "Landroid/content/pm/ProviderInfo;" :super "Landroid/content/pm/ComponentInfo;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/content/pm/ProviderInfo.java")
(defjava-field "Landroid/content/pm/ProviderInfo;" "authority" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ProviderInfo;" "readPermission" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ProviderInfo;" "writePermission" "Ljava/lang/String;" :type :jstring
  :access (:public))
(defjava-field "Landroid/content/pm/ProviderInfo;" "grantUriPermissions" "Z" :type :jboolean :access
  (:public))
(defjava-field "Landroid/content/pm/ProviderInfo;" "forceUriPermissions" "Z" :type :jboolean :access
  (:public))
(defjava-field "Landroid/content/pm/ProviderInfo;" "multiprocess" "Z" :type :jboolean :access (:public))
(defjava-field "Landroid/content/pm/ProviderInfo;" "isSyncable" "Z" :type :jboolean :access (:public))
(defjava-field "Landroid/content/pm/ProviderInfo;" "initOrder" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ProviderInfo;" "flags" "I" :type :jint :access (:public))
(defjava "Landroid/content/pm/ProviderInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/content/pm/ComponentInfo;" "<init>" "()V")))
(defjava "Landroid/content/pm/ProviderInfo;" "<init>" "(Landroid/content/pm/ProviderInfo;)V" :ret :void :args
  ((o :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/pm/ComponentInfo;" "<init>"
      "(Landroid/content/pm/ComponentInfo;)V"
      o)
    (dex-iput-object this "Landroid/content/pm/ProviderInfo;" "authority" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ProviderInfo;" "authority" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ProviderInfo;" "readPermission" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ProviderInfo;" "readPermission" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/content/pm/ProviderInfo;" "writePermission" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ProviderInfo;" "writePermission" "Ljava/lang/String;"))
    (dex-iput-boolean this "Landroid/content/pm/ProviderInfo;" "grantUriPermissions" "Z"
      (dex-iget-boolean o "Landroid/content/pm/ProviderInfo;" "grantUriPermissions" "Z"))
    (dex-iput-boolean this "Landroid/content/pm/ProviderInfo;" "multiprocess" "Z"
      (dex-iget-boolean o "Landroid/content/pm/ProviderInfo;" "multiprocess" "Z"))
    (dex-iput this "Landroid/content/pm/ProviderInfo;" "initOrder" "I"
      (dex-iget o "Landroid/content/pm/ProviderInfo;" "initOrder" "I"))
    (dex-iput this "Landroid/content/pm/ProviderInfo;" "flags" "I"
      (dex-iget o "Landroid/content/pm/ProviderInfo;" "flags" "I"))))
(defjava "Landroid/content/pm/ProviderInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ProviderInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (f :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/content/pm/ResolveInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/content/pm/ResolveInfo.java")
(defjava-field "Landroid/content/pm/ResolveInfo;" "activityInfo" "Landroid/content/pm/ActivityInfo;" :type
  :jobject :access
  (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "serviceInfo" "Landroid/content/pm/ServiceInfo;" :type
  :jobject :access
  (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "providerInfo" "Landroid/content/pm/ProviderInfo;" :type
  :jobject :access
  (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "filter" "Landroid/content/IntentFilter;" :type :jobject
  :access (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "priority" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "preferredOrder" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "match" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "specificIndex" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "labelRes" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "icon" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "nonLocalizedLabel" "Ljava/lang/CharSequence;" :type :jobject
  :access (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "resolvePackageName" "Ljava/lang/String;" :type :jstring
  :access (:public))
(defjava-field "Landroid/content/pm/ResolveInfo;" "isDefault" "Z" :type :jboolean :access (:public))
(defjava "Landroid/content/pm/ResolveInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/content/pm/ResolveInfo;" "specificIndex" "I" -1)))
(defjava "Landroid/content/pm/ResolveInfo;" "loadLabel"
  "(Landroid/content/pm/PackageManager;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((pm :jobject))
  :access (:public)
  (block method
    (let
      ((ci (if (dex-if-nez (dex-iget-object this "Landroid/content/pm/ResolveInfo;" "activityInfo" "Landroid/content/pm/ActivityInfo;")) (dex-iget-object this "Landroid/content/pm/ResolveInfo;" "activityInfo" "Landroid/content/pm/ActivityInfo;") (if (dex-if-nez (dex-iget-object this "Landroid/content/pm/ResolveInfo;" "serviceInfo" "Landroid/content/pm/ServiceInfo;")) (dex-iget-object this "Landroid/content/pm/ResolveInfo;" "serviceInfo" "Landroid/content/pm/ServiceInfo;") (dex-iget-object this "Landroid/content/pm/ResolveInfo;" "providerInfo" "Landroid/content/pm/ProviderInfo;")))))
      (return-from method
        (if
          (dex-if-nez ci)
          (dex-invoke-virtual ci "Landroid/content/pm/ComponentInfo;" "loadLabel"
            "(Landroid/content/pm/PackageManager;)Ljava/lang/CharSequence;"
            pm)
          (dex-iget-object this "Landroid/content/pm/ResolveInfo;" "nonLocalizedLabel"
            "Ljava/lang/CharSequence;"))))))
(defjava "Landroid/content/pm/ResolveInfo;" "loadIcon"
  "(Landroid/content/pm/PackageManager;)Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ((pm :jobject))
  :access (:public)
  (block method
    (let
      ((ci (if (dex-if-nez (dex-iget-object this "Landroid/content/pm/ResolveInfo;" "activityInfo" "Landroid/content/pm/ActivityInfo;")) (dex-iget-object this "Landroid/content/pm/ResolveInfo;" "activityInfo" "Landroid/content/pm/ActivityInfo;") (if (dex-if-nez (dex-iget-object this "Landroid/content/pm/ResolveInfo;" "serviceInfo" "Landroid/content/pm/ServiceInfo;")) (dex-iget-object this "Landroid/content/pm/ResolveInfo;" "serviceInfo" "Landroid/content/pm/ServiceInfo;") (dex-iget-object this "Landroid/content/pm/ResolveInfo;" "providerInfo" "Landroid/content/pm/ProviderInfo;")))))
      (when
        (and (dex-if-nez (dex-iget this "Landroid/content/pm/ResolveInfo;" "icon" "I")) (dex-if-nez ci))
        (let
          ((d (dex-invoke-virtual pm "Landroid/content/pm/PackageManager;" "getDrawable" "(Ljava/lang/String;ILandroid/content/pm/ApplicationInfo;)Landroid/graphics/drawable/Drawable;" (dex-iget-object ci "Landroid/content/pm/PackageItemInfo;" "packageName" "Ljava/lang/String;") (dex-iget this "Landroid/content/pm/ResolveInfo;" "icon" "I") (dex-iget-object ci "Landroid/content/pm/ComponentInfo;" "applicationInfo" "Landroid/content/pm/ApplicationInfo;"))))
          (when (dex-if-nez d) (return-from method d))))
      (return-from method
        (if
          (dex-if-nez ci)
          (dex-invoke-virtual ci "Landroid/content/pm/ComponentInfo;" "loadIcon"
            "(Landroid/content/pm/PackageManager;)Landroid/graphics/drawable/Drawable;"
            pm)
          0)))))
(defjava "Landroid/content/pm/ResolveInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ResolveInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (f :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/content/pm/ServiceInfo;" :super "Landroid/content/pm/ComponentInfo;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/content/pm/ServiceInfo.java")
(defjava-field "Landroid/content/pm/ServiceInfo;" "FOREGROUND_SERVICE_TYPE_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/pm/ServiceInfo;" "FOREGROUND_SERVICE_TYPE_DATA_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/ServiceInfo;" "FOREGROUND_SERVICE_TYPE_MANIFEST" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/content/pm/ServiceInfo;" "FOREGROUND_SERVICE_TYPE_SHORT_SERVICE" "I" :type :jint
  :access (:public :static :final)
  :value 2048)
(defjava-field "Landroid/content/pm/ServiceInfo;" "permission" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/content/pm/ServiceInfo;" "flags" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/pm/ServiceInfo;" "foregroundServiceType" "I" :type :jint :access (:public))
(defjava "Landroid/content/pm/ServiceInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/content/pm/ComponentInfo;" "<init>" "()V")))
(defjava "Landroid/content/pm/ServiceInfo;" "<init>" "(Landroid/content/pm/ServiceInfo;)V" :ret :void :args
  ((o :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/pm/ComponentInfo;" "<init>"
      "(Landroid/content/pm/ComponentInfo;)V"
      o)
    (dex-iput-object this "Landroid/content/pm/ServiceInfo;" "permission" "Ljava/lang/String;"
      (dex-iget-object o "Landroid/content/pm/ServiceInfo;" "permission" "Ljava/lang/String;"))
    (dex-iput this "Landroid/content/pm/ServiceInfo;" "flags" "I"
      (dex-iget o "Landroid/content/pm/ServiceInfo;" "flags" "I"))
    (dex-iput this "Landroid/content/pm/ServiceInfo;" "foregroundServiceType" "I"
      (dex-iget o "Landroid/content/pm/ServiceInfo;" "foregroundServiceType" "I"))))
(defjava "Landroid/content/pm/ServiceInfo;" "getForegroundServiceType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/content/pm/ServiceInfo;" "foregroundServiceType" "I"))))
(defjava "Landroid/content/pm/ServiceInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ServiceInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (f :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/content/pm/ShortcutInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/content/pm/ShortcutInfo.java")
(defjava-field "Landroid/content/pm/ShortcutInfo;" "DISABLED_REASON_NOT_DISABLED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "DISABLED_REASON_BY_APP" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/content/pm/ShortcutInfo;" "id" "Ljava/lang/String;" :type :jstring :access (:final))
(defjava-field "Landroid/content/pm/ShortcutInfo;" "packageName" "Ljava/lang/String;" :type :jstring :access
  (:final))
(defjava-field "Landroid/content/pm/ShortcutInfo;" "activity" "Landroid/content/ComponentName;" :type :jobject)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "categories" "Ljava/util/Set;" :type :jobject)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "shortLabel" "Ljava/lang/CharSequence;" :type :jobject)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "longLabel" "Ljava/lang/CharSequence;" :type :jobject)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "disabledMessage" "Ljava/lang/CharSequence;" :type :jobject)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "intents" "[Landroid/content/Intent;" :type :jarray)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "extras" "Landroid/os/PersistableBundle;" :type :jobject)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "locusId" "Landroid/content/LocusId;" :type :jobject)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "icon" "Landroid/graphics/drawable/Icon;" :type :jobject)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "rank" "I" :type :jint)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "dynamic" "Z" :type :jboolean)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "pinned" "Z" :type :jboolean)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "enabled" "Z" :type :jboolean)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "longLived" "Z" :type :jboolean)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "changed" "J" :type :jlong)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "SURFACE_LAUNCHER" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/ShortcutInfo;" "excludedSurfaces" "I" :type :jint :access (:private))
(defjava "Landroid/content/pm/ShortcutInfo;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void
  :args ((id :jstring) (package-name :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-boolean this "Landroid/content/pm/ShortcutInfo;" "dynamic" "Z" 1)
    (dex-iput-boolean this "Landroid/content/pm/ShortcutInfo;" "enabled" "Z" 1)
    (dex-iput-wide this "Landroid/content/pm/ShortcutInfo;" "changed" "J"
      (dex-invoke-static "Ljava/lang/System;" "currentTimeMillis" "()J"))
    (dex-iput-object this "Landroid/content/pm/ShortcutInfo;" "id" "Ljava/lang/String;" id)
    (dex-iput-object this "Landroid/content/pm/ShortcutInfo;" "packageName" "Ljava/lang/String;" package-name)))
(defjava "Landroid/content/pm/ShortcutInfo;" "getId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "id" "Ljava/lang/String;"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getPackage" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "packageName" "Ljava/lang/String;"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getActivity" "()Landroid/content/ComponentName;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "activity" "Landroid/content/ComponentName;"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getCategories" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "categories" "Ljava/util/Set;"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getShortLabel" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "shortLabel" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getLongLabel" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "longLabel" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getDisabledMessage" "()Ljava/lang/CharSequence;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "disabledMessage" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getDisabledReason" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-iget-boolean this "Landroid/content/pm/ShortcutInfo;" "enabled" "Z"))
        (dex-sget "Landroid/content/pm/ShortcutInfo;" "DISABLED_REASON_NOT_DISABLED" "I")
        (dex-sget "Landroid/content/pm/ShortcutInfo;" "DISABLED_REASON_BY_APP" "I")))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getIntent" "()Landroid/content/Intent;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-nez
            (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "intents" "[Landroid/content/Intent;"))
          (dex-if-gtz
            (dex-array-length
              (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "intents" "[Landroid/content/Intent;"))))
        (dex-aget-object
          (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "intents" "[Landroid/content/Intent;")
          (dex-sub-int
            (dex-array-length
              (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "intents" "[Landroid/content/Intent;"))
            1))
        0))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getIntents" "()[Landroid/content/Intent;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "intents" "[Landroid/content/Intent;"))
        (dex-check-cast "[Landroid/content/Intent;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "intents" "[Landroid/content/Intent;")
            "[Landroid/content/Intent;"
            "clone"
            "()Ljava/lang/Object;"))
        0))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getExtras" "()Landroid/os/PersistableBundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "extras" "Landroid/os/PersistableBundle;"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getLocusId" "()Landroid/content/LocusId;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/pm/ShortcutInfo;" "locusId" "Landroid/content/LocusId;"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getRank" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/content/pm/ShortcutInfo;" "rank" "I"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getLastChangedTimestamp" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/content/pm/ShortcutInfo;" "changed" "J"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getUserHandle" "()Landroid/os/UserHandle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-static "Landroid/os/Process;" "myUserHandle" "()Landroid/os/UserHandle;"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "isDynamic" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/content/pm/ShortcutInfo;" "dynamic" "Z"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "isPinned" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/content/pm/ShortcutInfo;" "pinned" "Z"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "isCached" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ShortcutInfo;" "isDeclaredInManifest" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ShortcutInfo;" "isImmutable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ShortcutInfo;" "isEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/content/pm/ShortcutInfo;" "enabled" "Z"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "isExcludedFromSurfaces" "(I)Z" :ret :jboolean :args
  ((surface :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-and-int (dex-iget this "Landroid/content/pm/ShortcutInfo;" "excludedSurfaces" "I") surface))))))
(defjava "Landroid/content/pm/ShortcutInfo;" "getExcludedFromSurfaces" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/content/pm/ShortcutInfo;" "excludedSurfaces" "I"))))
(defjava "Landroid/content/pm/ShortcutInfo;" "hasKeyFieldsOnly" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ShortcutInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ShortcutInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/content/pm/ShortcutInfo;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/content/pm/ShortcutInfo;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/pm/ShortcutInfo$1;")))
        (dex-invoke-direct %new-1 "Landroid/content/pm/ShortcutInfo$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/content/pm/ShortcutInfo$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/content/pm/ShortcutInfo.java")
(defjava "Landroid/content/pm/ShortcutInfo$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/content/pm/ShortcutInfo$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/content/pm/ShortcutInfo;"
  :ret :jobject
  :args ((source :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/content/pm/ShortcutInfo;"
        (dex-invoke-virtual source "Landroid/os/Parcel;" "readValue"
          "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/content/pm/ShortcutInfo$1;" "newArray" "(I)[Landroid/content/pm/ShortcutInfo;" :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/content/pm/ShortcutInfo;" size))))
(defjava-class "Landroid/content/pm/ShortcutInfo$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/content/pm/ShortcutInfo.java"
  :outer "Landroid/content/pm/ShortcutInfo;")
(defjava-field "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "<init>" "(Landroid/content/Context;Ljava/lang/String;)V"
  :ret :void
  :args ((context :jobject) (id :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (or (dex-if-eqz id) (dex-if-nez (dex-invoke-virtual id "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "id cannot be empty"))
          %new-1)))
    (dex-iput-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info"
      "Landroid/content/pm/ShortcutInfo;"
      (let
        ((%new-2 (dex-new-instance "Landroid/content/pm/ShortcutInfo;")))
        (dex-invoke-direct %new-2 "Landroid/content/pm/ShortcutInfo;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;)V"
          id
          (dex-invoke-virtual context "Landroid/content/Context;" "getPackageName" "()Ljava/lang/String;"))
        %new-2))))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setActivity"
  "(Landroid/content/ComponentName;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((activity :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput-object %object-1 "Landroid/content/pm/ShortcutInfo;" "activity"
        "Landroid/content/ComponentName;"
        activity))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setCategories"
  "(Ljava/util/Set;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((categories :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput-object %object-1 "Landroid/content/pm/ShortcutInfo;" "categories" "Ljava/util/Set;" categories))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setShortLabel"
  "(Ljava/lang/CharSequence;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((label :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput-object %object-1 "Landroid/content/pm/ShortcutInfo;" "shortLabel" "Ljava/lang/CharSequence;"
        label))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setLongLabel"
  "(Ljava/lang/CharSequence;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((label :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput-object %object-1 "Landroid/content/pm/ShortcutInfo;" "longLabel" "Ljava/lang/CharSequence;"
        label))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setDisabledMessage"
  "(Ljava/lang/CharSequence;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((message :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput-object %object-1 "Landroid/content/pm/ShortcutInfo;" "disabledMessage"
        "Ljava/lang/CharSequence;"
        message))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setIntent"
  "(Landroid/content/Intent;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((intent :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/pm/ShortcutInfo$Builder;" "setIntents"
        "([Landroid/content/Intent;)Landroid/content/pm/ShortcutInfo$Builder;"
        (let
          ((%array-1 (dex-new-array "[Landroid/content/Intent;" 1)))
          (dex-aput-object %array-1 0 intent)
          %array-1)))))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setIntents"
  "([Landroid/content/Intent;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((intents :jarray))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput-object %object-1 "Landroid/content/pm/ShortcutInfo;" "intents" "[Landroid/content/Intent;"
        (dex-check-cast "[Landroid/content/Intent;"
          (dex-invoke-virtual intents "[Landroid/content/Intent;" "clone" "()Ljava/lang/Object;"))))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setExtras"
  "(Landroid/os/PersistableBundle;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput-object %object-1 "Landroid/content/pm/ShortcutInfo;" "extras" "Landroid/os/PersistableBundle;"
        extras))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setLocusId"
  "(Landroid/content/LocusId;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((locus-id :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput-object %object-1 "Landroid/content/pm/ShortcutInfo;" "locusId" "Landroid/content/LocusId;"
        locus-id))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setIcon"
  "(Landroid/graphics/drawable/Icon;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((icon :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput-object %object-1 "Landroid/content/pm/ShortcutInfo;" "icon" "Landroid/graphics/drawable/Icon;"
        icon))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setRank" "(I)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((rank :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput %object-1 "Landroid/content/pm/ShortcutInfo;" "rank" "I" rank))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setLongLived"
  "(Z)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((long-lived :jboolean))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput-boolean %object-1 "Landroid/content/pm/ShortcutInfo;" "longLived" "Z" long-lived))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setPerson"
  "(Landroid/app/Person;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((person :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setPersons"
  "([Landroid/app/Person;)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((persons :jarray))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "setExcludedFromSurfaces"
  "(I)Landroid/content/pm/ShortcutInfo$Builder;"
  :ret :jobject
  :args ((surfaces :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info" "Landroid/content/pm/ShortcutInfo;")))
      (dex-iput %object-1 "Landroid/content/pm/ShortcutInfo;" "excludedSurfaces" "I" surfaces))
    (return-from method this)))
(defjava "Landroid/content/pm/ShortcutInfo$Builder;" "build" "()Landroid/content/pm/ShortcutInfo;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object
          (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info"
            "Landroid/content/pm/ShortcutInfo;")
          "Landroid/content/pm/ShortcutInfo;"
          "shortLabel"
          "Ljava/lang/CharSequence;"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Shortcut must have a short label"))
          %new-1)))
    (return-from method
      (dex-iget-object this "Landroid/content/pm/ShortcutInfo$Builder;" "info"
        "Landroid/content/pm/ShortcutInfo;"))))
(defjava-class "Landroid/content/pm/ShortcutManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/pm/ShortcutManager.java")
(defjava-field "Landroid/content/pm/ShortcutManager;" "FLAG_MATCH_MANIFEST" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/pm/ShortcutManager;" "FLAG_MATCH_DYNAMIC" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/pm/ShortcutManager;" "FLAG_MATCH_PINNED" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/pm/ShortcutManager;" "FLAG_MATCH_CACHED" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/content/pm/ShortcutManager;" "MAX" "I" :type :jint :access
  (:private :static :final)
  :value 15)
(defjava-field "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/content/pm/ShortcutManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/pm/ShortcutManager;" "setDynamicShortcuts" "(Ljava/util/List;)Z" :ret :jboolean
  :args ((shortcuts :jobject))
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-gt
        (dex-invoke-interface shortcuts "Ljava/util/List;" "size" "()I")
        (dex-sget "Landroid/content/pm/ShortcutManager;" "MAX" "I"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Max number of dynamic shortcuts exceeded"))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      shortcuts)
    (return-from method 1)))
(defjava "Landroid/content/pm/ShortcutManager;" "getDynamicShortcuts" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;"))
        %new-1))))
(defjava "Landroid/content/pm/ShortcutManager;" "getManifestShortcuts" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/pm/ShortcutManager;" "getPinnedShortcuts" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/pm/ShortcutManager;" "getShortcuts" "(I)Ljava/util/List;" :ret :jobject :args
  ((match-flags :jint))
  :access (:public :synchronized)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-and-int match-flags (dex-sget "Landroid/content/pm/ShortcutManager;" "FLAG_MATCH_DYNAMIC" "I")))
        (let
          ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
            (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;"))
          %new-1)
        (let
          ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
          %new-2)))))
(defjava "Landroid/content/pm/ShortcutManager;" "addDynamicShortcuts" "(Ljava/util/List;)Z" :ret :jboolean
  :args ((shortcuts :jobject))
  :access (:public :synchronized)
  (block method
    (let
      ((%iterator-3 (dex-invoke-interface shortcuts "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
        (s 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq s (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (progn
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "removeIf"
                "(Ljava/util/function/Predicate;)Z"
                (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
                  (:invoke-static "Landroid/content/pm/ShortcutManager;" "lambda$addDynamicShortcuts$0"
                    "(Landroid/content/pm/ShortcutInfo;Landroid/content/pm/ShortcutInfo;)Z")
                  s))
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "add"
                "(Ljava/lang/Object;)Z"
                s))))))
    (return-from method 1)))
(defjava "Landroid/content/pm/ShortcutManager;" "pushDynamicShortcut" "(Landroid/content/pm/ShortcutInfo;)V"
  :ret :void
  :args ((shortcut :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "removeIf"
      "(Ljava/util/function/Predicate;)Z"
      (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
        (:invoke-static "Landroid/content/pm/ShortcutManager;" "lambda$pushDynamicShortcut$1"
          "(Landroid/content/pm/ShortcutInfo;Landroid/content/pm/ShortcutInfo;)Z")
        shortcut))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      shortcut)
    (block break-1
      (loop
        (unless
          (dex-if-gt
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "size"
              "()I")
            (dex-sget "Landroid/content/pm/ShortcutManager;" "MAX" "I"))
          (return-from break-1))
        (block continue-2
          (dex-check-cast "Landroid/content/pm/ShortcutInfo;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "remove"
              "(I)Ljava/lang/Object;"
              0)))))))
(defjava "Landroid/content/pm/ShortcutManager;" "removeDynamicShortcuts" "(Ljava/util/List;)V" :ret :void :args
  ((ids :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "removeIf"
      "(Ljava/util/function/Predicate;)Z"
      (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
        (:invoke-static "Landroid/content/pm/ShortcutManager;" "lambda$removeDynamicShortcuts$2"
          "(Ljava/util/List;Landroid/content/pm/ShortcutInfo;)Z")
        ids))))
(defjava "Landroid/content/pm/ShortcutManager;" "removeAllDynamicShortcuts" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")))
(defjava "Landroid/content/pm/ShortcutManager;" "removeLongLivedShortcuts" "(Ljava/util/List;)V" :ret :void
  :args ((ids :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual this "Landroid/content/pm/ShortcutManager;" "removeDynamicShortcuts"
      "(Ljava/util/List;)V"
      ids)))
(defjava "Landroid/content/pm/ShortcutManager;" "updateShortcuts" "(Ljava/util/List;)Z" :ret :jboolean :args
  ((shortcuts :jobject))
  :access (:public :synchronized)
  (block method
    (let
      ((%iterator-6 (dex-invoke-interface shortcuts "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
        (s 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq s (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (let*
              ((i 0))
              (block break-3
                (loop
                  (unless
                    (dex-if-lt i
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic"
                          "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "size"
                        "()I"))
                    (return-from break-3))
                  (block continue-4
                    (when
                      (dex-if-nez
                        (dex-invoke-virtual
                          (dex-iget-object
                            (dex-check-cast "Landroid/content/pm/ShortcutInfo;"
                              (dex-invoke-virtual
                                (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic"
                                  "Ljava/util/ArrayList;")
                                "Ljava/util/ArrayList;"
                                "get"
                                "(I)Ljava/lang/Object;"
                                i))
                            "Landroid/content/pm/ShortcutInfo;"
                            "id"
                            "Ljava/lang/String;")
                          "Ljava/lang/String;"
                          "equals"
                          "(Ljava/lang/Object;)Z"
                          (dex-iget-object s "Landroid/content/pm/ShortcutInfo;" "id" "Ljava/lang/String;")))
                      (dex-check-cast "Landroid/content/pm/ShortcutInfo;"
                        (dex-invoke-virtual
                          (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic"
                            "Ljava/util/ArrayList;")
                          "Ljava/util/ArrayList;"
                          "set"
                          "(ILjava/lang/Object;)Ljava/lang/Object;"
                          i
                          s))))
                  (setq i (dex-add-int i 1)))))))))
    (return-from method 1)))
(defjava "Landroid/content/pm/ShortcutManager;" "disableShortcuts" "(Ljava/util/List;)V" :ret :void :args
  ((ids :jobject))
  :access (:public :synchronized)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (d 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq d (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-interface ids "Ljava/util/List;" "contains" "(Ljava/lang/Object;)Z"
                  (dex-iget-object d "Landroid/content/pm/ShortcutInfo;" "id" "Ljava/lang/String;")))
              (dex-iput-boolean d "Landroid/content/pm/ShortcutInfo;" "enabled" "Z" 0))))))))
(defjava "Landroid/content/pm/ShortcutManager;" "disableShortcuts"
  "(Ljava/util/List;Ljava/lang/CharSequence;)V"
  :ret :void
  :args ((ids :jobject) (disabled-message :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/pm/ShortcutManager;" "disableShortcuts" "(Ljava/util/List;)V"
      ids)))
(defjava "Landroid/content/pm/ShortcutManager;" "enableShortcuts" "(Ljava/util/List;)V" :ret :void :args
  ((ids :jobject))
  :access (:public :synchronized)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/content/pm/ShortcutManager;" "dynamic" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (d 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq d (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-interface ids "Ljava/util/List;" "contains" "(Ljava/lang/Object;)Z"
                  (dex-iget-object d "Landroid/content/pm/ShortcutInfo;" "id" "Ljava/lang/String;")))
              (dex-iput-boolean d "Landroid/content/pm/ShortcutInfo;" "enabled" "Z" 1))))))))
(defjava "Landroid/content/pm/ShortcutManager;" "getMaxShortcutCountPerActivity" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/content/pm/ShortcutManager;" "MAX" "I"))))
(defjava "Landroid/content/pm/ShortcutManager;" "isRateLimitingActive" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ShortcutManager;" "getIconMaxWidth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 192)))
(defjava "Landroid/content/pm/ShortcutManager;" "getIconMaxHeight" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 192)))
(defjava "Landroid/content/pm/ShortcutManager;" "reportShortcutUsed" "(Ljava/lang/String;)V" :ret :void :args
  ((shortcut-id :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/content/pm/ShortcutManager;" "isRequestPinShortcutSupported" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ShortcutManager;" "requestPinShortcut"
  "(Landroid/content/pm/ShortcutInfo;Landroid/content/IntentSender;)Z"
  :ret :jboolean
  :args ((shortcut :jobject) (result-intent :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/ShortcutManager;" "createShortcutResultIntent"
  "(Landroid/content/pm/ShortcutInfo;)Landroid/content/Intent;"
  :ret :jobject
  :args ((shortcut :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/Intent;")))
        (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/pm/ShortcutManager;" "lambda$addDynamicShortcuts$0"
  "(Landroid/content/pm/ShortcutInfo;Landroid/content/pm/ShortcutInfo;)Z"
  :ret :jboolean
  :args ((s :jobject) (d :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object d "Landroid/content/pm/ShortcutInfo;" "id" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "equals"
        "(Ljava/lang/Object;)Z"
        (dex-iget-object s "Landroid/content/pm/ShortcutInfo;" "id" "Ljava/lang/String;")))))
(defjava "Landroid/content/pm/ShortcutManager;" "lambda$pushDynamicShortcut$1"
  "(Landroid/content/pm/ShortcutInfo;Landroid/content/pm/ShortcutInfo;)Z"
  :ret :jboolean
  :args ((shortcut :jobject) (d :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object d "Landroid/content/pm/ShortcutInfo;" "id" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "equals"
        "(Ljava/lang/Object;)Z"
        (dex-iget-object shortcut "Landroid/content/pm/ShortcutInfo;" "id" "Ljava/lang/String;")))))
(defjava "Landroid/content/pm/ShortcutManager;" "lambda$removeDynamicShortcuts$2"
  "(Ljava/util/List;Landroid/content/pm/ShortcutInfo;)Z"
  :ret :jboolean
  :args ((ids :jobject) (d :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-interface ids "Ljava/util/List;" "contains" "(Ljava/lang/Object;)Z"
        (dex-iget-object d "Landroid/content/pm/ShortcutInfo;" "id" "Ljava/lang/String;")))))
(defjava-class "Landroid/content/pm/Signature;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/content/pm/Signature.java")
(defjava-field "Landroid/content/pm/Signature;" "bytes" "[B" :type :jarray :access (:private :final))
(defjava "Landroid/content/pm/Signature;" "<init>" "([B)V" :ret :void :args
  ((signature :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/pm/Signature;" "bytes" "[B"
      (dex-check-cast "[B" (dex-invoke-virtual signature "[B" "clone" "()Ljava/lang/Object;")))))
(defjava "Landroid/content/pm/Signature;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/pm/Signature;" "bytes" "[B"
      (dex-invoke-virtual text "Ljava/lang/String;" "getBytes" "(Ljava/nio/charset/Charset;)[B"
        (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "US_ASCII" "Ljava/nio/charset/Charset;")))))
(defjava "Landroid/content/pm/Signature;" "toByteArray" "()[B" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[B"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/pm/Signature;" "bytes" "[B")
          "[B"
          "clone"
          "()Ljava/lang/Object;")))))
(defjava "Landroid/content/pm/Signature;" "toChars" "()[C" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((c (dex-new-array "[C" (dex-mul-int (dex-array-length (dex-iget-object this "Landroid/content/pm/Signature;" "bytes" "[B")) 2))))
      (let
        ((h (dex-const-string "0123456789abcdef")))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless
                (dex-if-lt i
                  (dex-array-length (dex-iget-object this "Landroid/content/pm/Signature;" "bytes" "[B")))
                (return-from break-1))
              (block continue-2
                (progn
                  (let*
                    ((%array-3 c) (%index-4 (dex-mul-int 2 i)))
                    (dex-aput-char %array-3 %index-4
                      (dex-invoke-virtual h "Ljava/lang/String;" "charAt" "(I)C"
                        (dex-and-int
                          (dex-shr-int
                            (dex-aget-byte
                              (dex-iget-object this "Landroid/content/pm/Signature;" "bytes" "[B")
                              i)
                            4)
                          15))))
                  (let*
                    ((%array-5 c) (%index-6 (dex-add-int (dex-mul-int 2 i) 1)))
                    (dex-aput-char %array-5 %index-6
                      (dex-invoke-virtual h "Ljava/lang/String;" "charAt" "(I)C"
                        (dex-and-int
                          (dex-aget-byte
                            (dex-iget-object this "Landroid/content/pm/Signature;" "bytes" "[B")
                            i)
                          15))))))
              (setq i (dex-add-int i 1)))))
        (return-from method c)))))
(defjava "Landroid/content/pm/Signature;" "toCharsString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/String;")))
        (dex-invoke-direct %new-1 "Ljava/lang/String;" "<init>" "([C)V"
          (dex-invoke-virtual this "Landroid/content/pm/Signature;" "toChars" "()[C"))
        %new-1))))
(defjava "Landroid/content/pm/Signature;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((s 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/content/pm/Signature;"))
                (progn (setq s (dex-check-cast "Landroid/content/pm/Signature;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Arrays;" "equals" "([B[B)Z"
                (dex-iget-object s "Landroid/content/pm/Signature;" "bytes" "[B")
                (dex-iget-object this "Landroid/content/pm/Signature;" "bytes" "[B")))))))))
(defjava "Landroid/content/pm/Signature;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Arrays;" "hashCode" "([B)I"
        (dex-iget-object this "Landroid/content/pm/Signature;" "bytes" "[B")))))
(defjava "Landroid/content/pm/Signature;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/Signature;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (f :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeByteArray" "([B)V"
      (dex-iget-object this "Landroid/content/pm/Signature;" "bytes" "[B"))))
(defjava-class "Landroid/content/pm/SigningInfo;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/content/pm/SigningInfo.java")
(defjava-field "Landroid/content/pm/SigningInfo;" "signers" "[Landroid/content/pm/Signature;" :type :jarray
  :access (:private :final))
(defjava "Landroid/content/pm/SigningInfo;" "<init>" "([Landroid/content/pm/Signature;)V" :ret :void :args
  ((signers :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/pm/SigningInfo;" "signers" "[Landroid/content/pm/Signature;"
      signers)))
(defjava "Landroid/content/pm/SigningInfo;" "hasMultipleSigners" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/SigningInfo;" "hasPastSigningCertificates" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/pm/SigningInfo;" "getSigningCertificateHistory" "()[Landroid/content/pm/Signature;"
  :ret :jarray
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/pm/SigningInfo;" "signers" "[Landroid/content/pm/Signature;"))))
(defjava "Landroid/content/pm/SigningInfo;" "getApkContentsSigners" "()[Landroid/content/pm/Signature;" :ret
  :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/pm/SigningInfo;" "signers" "[Landroid/content/pm/Signature;"))))
(defjava-class "Landroid/content/res/AssetFileDescriptor;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/io/Closeable;")
  :access (:public)
  :source "android/content/res/AssetFileDescriptor.java")
(defjava-field "Landroid/content/res/AssetFileDescriptor;" "UNKNOWN_LENGTH" "J" :type :jlong :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/content/res/AssetFileDescriptor;" "fd" "Landroid/os/ParcelFileDescriptor;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/content/res/AssetFileDescriptor;" "start" "J" :type :jlong :access (:private :final))
(defjava-field "Landroid/content/res/AssetFileDescriptor;" "length" "J" :type :jlong :access
  (:private :final))
(defjava "Landroid/content/res/AssetFileDescriptor;" "<init>" "(Landroid/os/ParcelFileDescriptor;JJ)V" :ret
  :void :args
  ((fd :jobject) (start-offset :jlong) (length :jlong))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/res/AssetFileDescriptor;" "fd" "Landroid/os/ParcelFileDescriptor;"
      fd)
    (dex-iput-wide this "Landroid/content/res/AssetFileDescriptor;" "start" "J" start-offset)
    (dex-iput-wide this "Landroid/content/res/AssetFileDescriptor;" "length" "J" length)))
(defjava "Landroid/content/res/AssetFileDescriptor;" "getParcelFileDescriptor"
  "()Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/res/AssetFileDescriptor;" "fd"
        "Landroid/os/ParcelFileDescriptor;"))))
(defjava "Landroid/content/res/AssetFileDescriptor;" "getFileDescriptor" "()Ljava/io/FileDescriptor;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/res/AssetFileDescriptor;" "fd"
          "Landroid/os/ParcelFileDescriptor;")
        "Landroid/os/ParcelFileDescriptor;"
        "getFileDescriptor"
        "()Ljava/io/FileDescriptor;"))))
(defjava "Landroid/content/res/AssetFileDescriptor;" "getStartOffset" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/content/res/AssetFileDescriptor;" "start" "J"))))
(defjava "Landroid/content/res/AssetFileDescriptor;" "getLength" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-gez
          (dex-cmp-long
            (dex-iget-wide this "Landroid/content/res/AssetFileDescriptor;" "length" "J")
            (dex-int-to-long 0)))
        (dex-iget-wide this "Landroid/content/res/AssetFileDescriptor;" "length" "J")
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/res/AssetFileDescriptor;" "fd"
            "Landroid/os/ParcelFileDescriptor;")
          "Landroid/os/ParcelFileDescriptor;"
          "getStatSize"
          "()J")))))
(defjava "Landroid/content/res/AssetFileDescriptor;" "getDeclaredLength" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/content/res/AssetFileDescriptor;" "length" "J"))))
(defjava "Landroid/content/res/AssetFileDescriptor;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/res/AssetFileDescriptor;" "fd"
        "Landroid/os/ParcelFileDescriptor;")
      "Landroid/os/ParcelFileDescriptor;"
      "close"
      "()V")))
(defjava "Landroid/content/res/AssetFileDescriptor;" "createInputStream" "()Ljava/io/FileInputStream;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((in (let ((%new-1 (dex-new-instance "Landroid/os/ParcelFileDescriptor$AutoCloseInputStream;"))) (dex-invoke-direct %new-1 "Landroid/os/ParcelFileDescriptor$AutoCloseInputStream;" "<init>" "(Landroid/os/ParcelFileDescriptor;)V" (dex-iget-object this "Landroid/content/res/AssetFileDescriptor;" "fd" "Landroid/os/ParcelFileDescriptor;")) %new-1)))
      (dex-invoke-virtual
        (dex-invoke-virtual in "Landroid/os/ParcelFileDescriptor$AutoCloseInputStream;" "getChannel"
          "()Ljava/nio/channels/FileChannel;")
        "Ljava/nio/channels/FileChannel;"
        "position"
        "(J)Ljava/nio/channels/FileChannel;"
        (dex-iget-wide this "Landroid/content/res/AssetFileDescriptor;" "start" "J"))
      (return-from method in))))
(defjava "Landroid/content/res/AssetFileDescriptor;" "createOutputStream" "()Ljava/io/FileOutputStream;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/ParcelFileDescriptor$AutoCloseOutputStream;")))
        (dex-invoke-direct %new-1 "Landroid/os/ParcelFileDescriptor$AutoCloseOutputStream;" "<init>"
          "(Landroid/os/ParcelFileDescriptor;)V"
          (dex-iget-object this "Landroid/content/res/AssetFileDescriptor;" "fd"
            "Landroid/os/ParcelFileDescriptor;"))
        %new-1))))
(defjava-class "Landroid/content/res/AssetManager;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/AutoCloseable;")
  :access (:public :final)
  :source "android/content/res/AssetManager.java")
(defjava-field "Landroid/content/res/AssetManager;" "ACCESS_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/AssetManager;" "ACCESS_RANDOM" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/res/AssetManager;" "ACCESS_STREAMING" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/res/AssetManager;" "ACCESS_BUFFER" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/content/res/AssetManager;" "handle" "J" :type :jlong :access (:private))
(defjava-field "Landroid/content/res/AssetManager;" "FRAMEWORK_THEME" "[I" :type :jarray :access
  (:private :static :final))
(defjava-field "Landroid/content/res/AssetManager;" "FRAMEWORK_COLORS" "[I" :type :jarray :access
  (:private :static :final))
(defjava-field "Landroid/content/res/AssetManager;" "FRAMEWORK_COLOR_NAMES" "[Ljava/lang/String;" :type :jarray
  :access (:private :static :final))
(defjava-field "Landroid/content/res/AssetManager;" "FRAMEWORK_INTEGERS" "[I" :type :jarray :access
  (:private :static :final))
(defjava-field "Landroid/content/res/AssetManager;" "FRAMEWORK_INTEGER_NAMES" "[Ljava/lang/String;" :type
  :jarray :access
  (:private :static :final))
(defjava-field "Landroid/content/res/AssetManager;" "FRAMEWORK_NAMED" "[I" :type :jarray :access
  (:private :static :final))
(defjava-field "Landroid/content/res/AssetManager;" "FRAMEWORK_NAMES" "[Ljava/lang/String;" :type :jarray
  :access (:private :static :final))
(defjava-field "Landroid/content/res/AssetManager;" "FRAMEWORK_STRING_IDS" "[I" :type :jarray :access
  (:private :static :final))
(defjava-field "Landroid/content/res/AssetManager;" "FRAMEWORK_STRINGS" "[Ljava/lang/String;" :type :jarray
  :access (:private :static :final))
(defjava "Landroid/content/res/AssetManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/content/res/AssetManager;" "handle" "J"
      (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeCreate" "()J"))))
(defjava "Landroid/content/res/AssetManager;" "forApk" "()Landroid/content/res/AssetManager;" :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/content/res/AssetManager;"))) (dex-invoke-direct %new-1 "Landroid/content/res/AssetManager;" "<init>" "()V") %new-1)))
      (let
        ((apks (dex-add-int 1 (dex-array-length (dex-invoke-static "Lsnx/android/Apk;" "splitPaths" "()[Ljava/lang/String;")))))
        (let*
          ((i 0))
          (block break-2
            (loop
              (unless (dex-if-lt i apks) (return-from break-2))
              (block continue-3
                (let
                  ((table (dex-invoke-static "Lsnx/android/Apk;" "readFrom" "(ILjava/lang/String;)[B" i (dex-const-string "resources.arsc"))))
                  (when
                    (dex-if-nez table)
                    (let
                      ((%monitor-4 a))
                      (dex-monitor-enter %monitor-4)
                      (unwind-protect
                        (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeAddTable" "(J[B)I"
                          (dex-iget-wide a "Landroid/content/res/AssetManager;" "handle" "J")
                          table)
                        (dex-monitor-exit %monitor-4))))))
              (setq i (dex-add-int i 1)))))
        (return-from method a)))))
(defjava "Landroid/content/res/AssetManager;" "handle" "()J" :ret :jlong :args
  ()
  :access (:synchronized)
  (block method (return-from method (dex-iget-wide this "Landroid/content/res/AssetManager;" "handle" "J"))))
(defjava "Landroid/content/res/AssetManager;" "setConfiguration"
  "(Landroid/content/res/Configuration;Landroid/util/DisplayMetrics;)V"
  :ret :void
  :args ((c :jobject) (m :jobject))
  :access (:public :synchronized)
  (block method
    (let
      ((l (dex-invoke-virtual (dex-invoke-virtual c "Landroid/content/res/Configuration;" "getLocales" "()Landroid/os/LocaleList;") "Landroid/os/LocaleList;" "get" "(I)Ljava/util/Locale;" 0)))
      (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeSetConfiguration"
        "(JLjava/lang/String;Ljava/lang/String;IIIIIIIIIII)V"
        (dex-iget-wide this "Landroid/content/res/AssetManager;" "handle" "J")
        (if (dex-if-nez l) (dex-invoke-virtual l "Ljava/util/Locale;" "getLanguage" "()Ljava/lang/String;") 0)
        (if (dex-if-nez l) (dex-invoke-virtual l "Ljava/util/Locale;" "getCountry" "()Ljava/lang/String;") 0)
        (if
          (dex-if-nez (dex-iget c "Landroid/content/res/Configuration;" "densityDpi" "I"))
          (dex-iget c "Landroid/content/res/Configuration;" "densityDpi" "I")
          (dex-iget m "Landroid/util/DisplayMetrics;" "densityDpi" "I"))
        (dex-sget "Landroid/os/Build$VERSION;" "SDK_INT" "I")
        (dex-iget c "Landroid/content/res/Configuration;" "orientation" "I")
        (dex-iget c "Landroid/content/res/Configuration;" "uiMode" "I")
        (dex-iget c "Landroid/content/res/Configuration;" "screenWidthDp" "I")
        (dex-iget c "Landroid/content/res/Configuration;" "screenHeightDp" "I")
        (dex-iget c "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I")
        (dex-and-int (dex-iget c "Landroid/content/res/Configuration;" "screenLayout" "I") 255)
        (dex-iget c "Landroid/content/res/Configuration;" "touchscreen" "I")
        (dex-iget c "Landroid/content/res/Configuration;" "keyboard" "I")
        (dex-iget c "Landroid/content/res/Configuration;" "navigation" "I")))))
(defjava "Landroid/content/res/AssetManager;" "getResourceValue" "(ILandroid/util/TypedValue;Z)Z" :ret
  :jboolean :args
  ((resid :jint) (out :jobject) (resolve :jboolean))
  :access (:synchronized)
  (block method
    (when
      (dex-if-gez
        (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeGetResourceValue"
          "(JILandroid/util/TypedValue;Z)I"
          (dex-iget-wide this "Landroid/content/res/AssetManager;" "handle" "J")
          resid
          out
          resolve))
      (return-from method 1))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i
              (dex-array-length
                (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_STRING_IDS" "[I")))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-eq
                (dex-aget
                  (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_STRING_IDS" "[I")
                  i)
                resid)
              (progn
                (dex-iput out "Landroid/util/TypedValue;" "type" "I"
                  (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
                (dex-iput out "Landroid/util/TypedValue;" "data" "I" 0)
                (dex-iput out "Landroid/util/TypedValue;" "resourceId" "I" resid)
                (dex-iput out "Landroid/util/TypedValue;" "assetCookie" "I" 0)
                (dex-iput-object out "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;"
                  (dex-aget-object
                    (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_STRINGS"
                      "[Ljava/lang/String;")
                    i))
                (return-from method 1))))
          (setq i (dex-add-int i 1)))))
    (let*
      ((i-2 0))
      (block break-4
        (loop
          (unless
            (dex-if-lt i-2
              (dex-array-length
                (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_INTEGERS" "[I")))
            (return-from break-4))
          (block continue-5
            (when
              (dex-if-eq
                (dex-aget
                  (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_INTEGERS" "[I")
                  i-2)
                resid)
              (progn
                (dex-iput out "Landroid/util/TypedValue;" "type" "I"
                  (dex-sget "Landroid/util/TypedValue;" "TYPE_INT_DEC" "I"))
                (dex-iput out "Landroid/util/TypedValue;" "data" "I"
                  (dex-aget
                    (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_INTEGERS" "[I")
                    (dex-add-int i-2 1)))
                (dex-iput out "Landroid/util/TypedValue;" "resourceId" "I" resid)
                (dex-iput out "Landroid/util/TypedValue;" "assetCookie" "I" 0)
                (dex-iput-object out "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;" 0)
                (return-from method 1))))
          (setq i-2 (dex-add-int i-2 2)))))
    (let*
      ((i-3 0))
      (block break-6
        (loop
          (unless
            (dex-if-lt i-3
              (dex-array-length
                (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_COLORS" "[I")))
            (return-from break-6))
          (block continue-7
            (when
              (dex-if-eq
                (dex-aget (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_COLORS" "[I") i-3)
                resid)
              (progn
                (dex-iput out "Landroid/util/TypedValue;" "type" "I"
                  (dex-sget "Landroid/util/TypedValue;" "TYPE_INT_COLOR_ARGB8" "I"))
                (dex-iput out "Landroid/util/TypedValue;" "data" "I"
                  (dex-aget
                    (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_COLORS" "[I")
                    (dex-add-int i-3 1)))
                (dex-iput out "Landroid/util/TypedValue;" "resourceId" "I" resid)
                (dex-iput out "Landroid/util/TypedValue;" "assetCookie" "I" 0)
                (dex-iput-object out "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;" 0)
                (return-from method 1))))
          (setq i-3 (dex-add-int i-3 2)))))
    (return-from method 0)))
(defjava "Landroid/content/res/AssetManager;" "getPooledString" "(II)Ljava/lang/String;" :ret :jstring :args
  ((cookie :jint) (index :jint))
  :access (:synchronized)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeGetPooledString" "(JII)Ljava/lang/String;"
        (dex-iget-wide this "Landroid/content/res/AssetManager;" "handle" "J")
        cookie
        index))))
(defjava "Landroid/content/res/AssetManager;" "getBag" "(I)[I" :ret :jarray :args
  ((resid :jint))
  :access (:synchronized)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeGetBag" "(JI)[I"
        (dex-iget-wide this "Landroid/content/res/AssetManager;" "handle" "J")
        resid))))
(defjava "Landroid/content/res/AssetManager;" "getResourceName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((resid :jint))
  :access (:synchronized)
  (block method
    (let
      ((name (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeGetResourceName" "(JI)Ljava/lang/String;" (dex-iget-wide this "Landroid/content/res/AssetManager;" "handle" "J") resid)))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless
              (and
                (dex-if-eqz name)
                (dex-if-lt i
                  (dex-array-length
                    (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_NAMED" "[I"))))
              (return-from break-1))
            (block continue-2
              (when
                (dex-if-eq
                  (dex-aget (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_NAMED" "[I") i)
                  resid)
                (setq name
                  (dex-aget-object
                    (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_NAMES"
                      "[Ljava/lang/String;")
                    i))))
            (setq i (dex-add-int i 1)))))
      (let
        ((strings (let ((%array-4 (dex-new-array "[Ljava/lang/String;" 10))) (dex-aput-object %array-4 0 (dex-const-string "cancel")) (dex-aput-object %array-4 1 (dex-const-string "copy")) (dex-aput-object %array-4 2 (dex-const-string "cut")) (dex-aput-object %array-4 3 (dex-const-string "no")) (dex-aput-object %array-4 4 (dex-const-string "ok")) (dex-aput-object %array-4 5 (dex-const-string "paste")) (dex-aput-object %array-4 6 (dex-const-string "selectAll")) (dex-aput-object %array-4 7 (dex-const-string "unknownName")) (dex-aput-object %array-4 8 (dex-const-string "untitled")) (dex-aput-object %array-4 9 (dex-const-string "yes")) %array-4)))
        (let*
          ((i-2 0))
          (block break-5
            (loop
              (unless
                (and
                  (dex-if-eqz name)
                  (dex-if-lt i-2
                    (dex-array-length
                      (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_STRING_IDS" "[I"))))
                (return-from break-5))
              (block continue-6
                (when
                  (dex-if-eq
                    (dex-aget
                      (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_STRING_IDS" "[I")
                      i-2)
                    resid)
                  (setq name
                    (let
                      ((%builder-7 (dex-new-instance "Ljava/lang/StringBuilder;")))
                      (dex-invoke-direct %builder-7 "Ljava/lang/StringBuilder;" "<init>" "()V")
                      (dex-invoke-virtual %builder-7 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-const-string "android:string/"))
                      (dex-invoke-virtual %builder-7 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-aget-object strings i-2))
                      (dex-invoke-virtual %builder-7 "Ljava/lang/StringBuilder;" "toString"
                        "()Ljava/lang/String;")))))
              (setq i-2 (dex-add-int i-2 1)))))
        (let*
          ((i-3 0))
          (block break-9
            (loop
              (unless
                (and
                  (dex-if-eqz name)
                  (dex-if-lt i-3
                    (dex-array-length
                      (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_INTEGERS" "[I"))))
                (return-from break-9))
              (block continue-10
                (when
                  (dex-if-eq
                    (dex-aget
                      (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_INTEGERS" "[I")
                      i-3)
                    resid)
                  (setq name
                    (let
                      ((%builder-11 (dex-new-instance "Ljava/lang/StringBuilder;")))
                      (dex-invoke-direct %builder-11 "Ljava/lang/StringBuilder;" "<init>" "()V")
                      (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-const-string "android:integer/"))
                      (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-aget-object
                          (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_INTEGER_NAMES"
                            "[Ljava/lang/String;")
                          (dex-div-int i-3 2)))
                      (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "toString"
                        "()Ljava/lang/String;")))))
              (setq i-3 (dex-add-int i-3 2)))))
        (let*
          ((i-4 0))
          (block break-12
            (loop
              (unless
                (and
                  (dex-if-eqz name)
                  (dex-if-lt i-4
                    (dex-array-length
                      (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_COLORS" "[I"))))
                (return-from break-12))
              (block continue-13
                (when
                  (dex-if-eq
                    (dex-aget
                      (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_COLORS" "[I")
                      i-4)
                    resid)
                  (setq name
                    (let
                      ((%builder-14 (dex-new-instance "Ljava/lang/StringBuilder;")))
                      (dex-invoke-direct %builder-14 "Ljava/lang/StringBuilder;" "<init>" "()V")
                      (dex-invoke-virtual %builder-14 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-const-string "android:color/"))
                      (dex-invoke-virtual %builder-14 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-aget-object
                          (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_COLOR_NAMES"
                            "[Ljava/lang/String;")
                          (dex-div-int i-4 2)))
                      (dex-invoke-virtual %builder-14 "Ljava/lang/StringBuilder;" "toString"
                        "()Ljava/lang/String;")))))
              (setq i-4 (dex-add-int i-4 2)))))
        (return-from method name)))))
(defjava "Landroid/content/res/AssetManager;" "getResourceIdentifier"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)I"
  :ret :jint
  :args ((name :jstring) (type :jstring) (pkg :jstring))
  :access (:synchronized)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeGetResourceIdentifier"
        "(JLjava/lang/String;Ljava/lang/String;Ljava/lang/String;)I"
        (dex-iget-wide this "Landroid/content/res/AssetManager;" "handle" "J")
        name
        type
        pkg))))
(defjava "Landroid/content/res/AssetManager;" "createTheme" "()J" :ret :jlong :args
  ()
  :access (:synchronized)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeThemeCreate" "(J)J"
        (dex-iget-wide this "Landroid/content/res/AssetManager;" "handle" "J")))))
(defjava "Landroid/content/res/AssetManager;" "destroyTheme" "(J)V" :ret :void :args
  ((theme :jlong))
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeThemeDestroy" "(J)V" theme)
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/content/res/AssetManager;" "applyStyle" "(JIZ)V" :ret :void :args
  ((theme :jlong) (resid :jint) (force :jboolean))
  :access (:synchronized)
  (block method
    (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeThemeApplyStyle" "(JIZ)V" theme resid force)))
(defjava "Landroid/content/res/AssetManager;" "copyTheme" "(JJ)V" :ret :void :args
  ((dst :jlong) (src :jlong))
  :access (:synchronized)
  (block method (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeThemeCopy" "(JJ)V" dst src)))
(defjava "Landroid/content/res/AssetManager;" "clearTheme" "(J)V" :ret :void :args
  ((theme :jlong))
  :access (:synchronized)
  (block method (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeThemeClear" "(J)V" theme)))
(defjava "Landroid/content/res/AssetManager;" "getThemeValue" "(JILandroid/util/TypedValue;Z)Z" :ret :jboolean
  :args ((theme :jlong) (attr :jint) (out :jobject) (resolve :jboolean))
  :access (:synchronized)
  (block method
    (when
      (dex-if-gez
        (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeThemeGetAttributeValue"
          "(JILandroid/util/TypedValue;Z)I"
          theme
          attr
          out
          resolve))
      (return-from method 1))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i
              (dex-array-length (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_THEME" "[I")))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-eq
                (dex-aget (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_THEME" "[I") i)
                attr)
              (progn
                (dex-iput out "Landroid/util/TypedValue;" "type" "I"
                  (dex-sget "Landroid/util/TypedValue;" "TYPE_REFERENCE" "I"))
                (dex-iput out "Landroid/util/TypedValue;" "data" "I"
                  (dex-aget
                    (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_THEME" "[I")
                    (dex-add-int i 1)))
                (dex-iput out "Landroid/util/TypedValue;" "resourceId" "I"
                  (dex-aget
                    (dex-sget-object "Landroid/content/res/AssetManager;" "FRAMEWORK_THEME" "[I")
                    (dex-add-int i 1)))
                (dex-iput out "Landroid/util/TypedValue;" "assetCookie" "I" 0)
                (dex-iput-object out "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;" 0)
                (return-from method 1))))
          (setq i (dex-add-int i 2)))))
    (return-from method 0)))
(defjava "Landroid/content/res/AssetManager;" "getThemeStyles" "(J)[I" :ret :jarray :args
  ((theme :jlong))
  :access (:synchronized)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeThemeGetStyles" "(J)[I" theme))))
(defjava "Landroid/content/res/AssetManager;" "applyStyle" "(JLandroid/content/res/XmlBlock$Parser;II[I[I[I)V"
  :ret :void
  :args ((theme :jlong)
          (xml :jobject)
          (def-style-attr :jint)
          (def-style-res :jint)
          (attrs :jarray)
          (values :jarray)
          (indices :jarray))
  :access (:synchronized)
  (block method
    (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeApplyStyle" "(JJII[I[I[I)V" theme
      (if
        (dex-if-nez xml)
        (dex-invoke-virtual xml "Landroid/content/res/XmlBlock$Parser;" "state" "()J")
        (dex-int-to-long 0))
      def-style-attr
      def-style-res
      attrs
      values
      indices)))
(defjava "Landroid/content/res/AssetManager;" "resolveAttrs" "(JII[I[I[I[I)Z" :ret :jboolean :args
  ((theme :jlong)
    (def-style-attr :jint)
    (def-style-res :jint)
    (in-values :jarray)
    (attrs :jarray)
    (values :jarray)
    (indices :jarray))
  :access (:synchronized)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeResolveAttrs" "(JII[I[I[I[I)Z" theme
        def-style-attr
        def-style-res
        in-values
        attrs
        values
        indices))))
(defjava "Landroid/content/res/AssetManager;" "retrieveAttributes"
  "(Landroid/content/res/XmlBlock$Parser;[I[I[I)Z"
  :ret :jboolean
  :args ((xml :jobject) (attrs :jarray) (values :jarray) (indices :jarray))
  :access (:synchronized)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeRetrieveAttributes" "(JJ[I[I[I)Z"
        (dex-iget-wide this "Landroid/content/res/AssetManager;" "handle" "J")
        (if
          (dex-if-nez xml)
          (dex-invoke-virtual xml "Landroid/content/res/XmlBlock$Parser;" "state" "()J")
          (dex-int-to-long 0))
        attrs
        values
        indices))))
(defjava "Landroid/content/res/AssetManager;" "open" "(Ljava/lang/String;)Ljava/io/InputStream;" :ret :jobject
  :args ((file-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/AssetManager;" "open"
        "(Ljava/lang/String;I)Ljava/io/InputStream;"
        file-name
        (dex-sget "Landroid/content/res/AssetManager;" "ACCESS_STREAMING" "I")))))
(defjava "Landroid/content/res/AssetManager;" "open" "(Ljava/lang/String;I)Ljava/io/InputStream;" :ret :jobject
  :args ((file-name :jstring) (access-mode :jint))
  :access (:public)
  (block method
    (let
      ((data (dex-invoke-static "Lsnx/android/Apk;" "read" "(Ljava/lang/String;)[B" (let ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "assets/")) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" file-name) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
      (when
        (dex-if-eqz data)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/io/FileNotFoundException;")))
            (dex-invoke-direct %new-2 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V"
              file-name)
            %new-2)))
      (return-from method
        (let
          ((%new-3 (dex-new-instance "Ljava/io/ByteArrayInputStream;")))
          (dex-invoke-direct %new-3 "Ljava/io/ByteArrayInputStream;" "<init>" "([B)V" data)
          %new-3)))))
(defjava "Landroid/content/res/AssetManager;" "openNonAsset" "(Ljava/lang/String;)Ljava/io/InputStream;" :ret
  :jobject :args
  ((file-name :jstring))
  :access (:public)
  (block method
    (let
      ((data (dex-invoke-static "Lsnx/android/Apk;" "read" "(Ljava/lang/String;)[B" file-name)))
      (when
        (dex-if-eqz data)
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/io/FileNotFoundException;")))
            (dex-invoke-direct %new-1 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V"
              file-name)
            %new-1)))
      (return-from method
        (let
          ((%new-2 (dex-new-instance "Ljava/io/ByteArrayInputStream;")))
          (dex-invoke-direct %new-2 "Ljava/io/ByteArrayInputStream;" "<init>" "([B)V" data)
          %new-2)))))
(defjava "Landroid/content/res/AssetManager;" "openFd"
  "(Ljava/lang/String;)Landroid/content/res/AssetFileDescriptor;"
  :ret :jobject
  :args ((file-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/AssetManager;" "fdOf"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/res/AssetFileDescriptor;"
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "assets/"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            file-name)
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
        (let
          ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "apk-assets/"))
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            file-name)
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava "Landroid/content/res/AssetManager;" "openNonAssetFd"
  "(Ljava/lang/String;)Landroid/content/res/AssetFileDescriptor;"
  :ret :jobject
  :args ((file-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/AssetManager;" "fdOf"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/res/AssetFileDescriptor;"
        file-name
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "apk-files/"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            file-name)
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava "Landroid/content/res/AssetManager;" "fdOf"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/res/AssetFileDescriptor;"
  :ret :jobject
  :args ((member :jstring) (copy :jstring))
  :access (:private :static)
  (block method
    (let
      ((data (dex-invoke-static "Lsnx/android/Apk;" "read" "(Ljava/lang/String;)[B" member)))
      (when
        (dex-if-eqz data)
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/io/FileNotFoundException;")))
            (dex-invoke-direct %new-1 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V" member)
            %new-1)))
      (when
        (not (dex-if-nez (dex-invoke-static "Lsnx/android/Apk;" "stored" "(Ljava/lang/String;)Z" member)))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/io/FileNotFoundException;")))
            (dex-invoke-direct %new-2 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "This file can not be opened as a file descriptor; it is probably compressed"))
            %new-2)))
      (let
        ((file (let ((%new-3 (dex-new-instance "Ljava/io/File;"))) (dex-invoke-direct %new-3 "Ljava/io/File;" "<init>" "(Ljava/io/File;Ljava/lang/String;)V" (dex-invoke-static "Lsnx/android/Main;" "dataRoot" "()Ljava/io/File;") copy) %new-3)))
        (when
          (or
            (not (dex-if-nez (dex-invoke-virtual file "Ljava/io/File;" "isFile" "()Z")))
            (dex-if-nez
              (dex-cmp-long
                (dex-invoke-virtual file "Ljava/io/File;" "length" "()J")
                (dex-int-to-long (dex-array-length data)))))
          (progn
            (dex-invoke-virtual
              (dex-invoke-virtual file "Ljava/io/File;" "getParentFile" "()Ljava/io/File;")
              "Ljava/io/File;"
              "mkdirs"
              "()Z")
            (dex-invoke-static "Ljava/nio/file/Files;" "write"
              "(Ljava/nio/file/Path;[B[Ljava/nio/file/OpenOption;)Ljava/nio/file/Path;"
              (dex-invoke-virtual file "Ljava/io/File;" "toPath" "()Ljava/nio/file/Path;")
              data
              (let ((%varargs-4 (dex-new-array "[Ljava/nio/file/OpenOption;" 0))) %varargs-4))))
        (return-from method
          (let
            ((%new-5 (dex-new-instance "Landroid/content/res/AssetFileDescriptor;")))
            (dex-invoke-direct %new-5 "Landroid/content/res/AssetFileDescriptor;" "<init>"
              "(Landroid/os/ParcelFileDescriptor;JJ)V"
              (dex-invoke-static "Landroid/os/ParcelFileDescriptor;" "open"
                "(Ljava/io/File;I)Landroid/os/ParcelFileDescriptor;"
                file
                (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_READ_ONLY" "I"))
              (dex-int-to-long 0)
              (dex-int-to-long (dex-array-length data)))
            %new-5))))))
(defjava "Landroid/content/res/AssetManager;" "list" "(Ljava/lang/String;)[Ljava/lang/String;" :ret :jarray
  :args ((path :jstring))
  :access (:public)
  (block method
    (let
      ((prefix (let ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "assets/")) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (if (dex-if-nez (dex-invoke-virtual path "Ljava/lang/String;" "isEmpty" "()Z")) (dex-const-string "") (let ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" path) (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "/")) (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
      (let
        ((names (let ((%new-3 (dex-new-instance "Ljava/util/TreeSet;"))) (dex-invoke-direct %new-3 "Ljava/util/TreeSet;" "<init>" "()V") %new-3)))
        (let
          ((%array-6 (dex-invoke-static "Lsnx/android/Apk;" "list" "()[Ljava/lang/String;")) (%i-7 0) (n 0))
          (block break-4
            (loop
              (unless (dex-if-lt %i-7 (dex-array-length %array-6)) (return-from break-4))
              (setq n (dex-aget-object %array-6 %i-7))
              (block continue-5
                (progn
                  (when
                    (not
                      (dex-if-nez
                        (dex-invoke-virtual n "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" prefix)))
                    (return-from continue-5))
                  (let
                    ((rest (dex-invoke-virtual n "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" (dex-invoke-virtual prefix "Ljava/lang/String;" "length" "()I"))))
                    (let
                      ((slash (dex-invoke-virtual rest "Ljava/lang/String;" "indexOf" "(I)I" 47)))
                      (dex-invoke-virtual names "Ljava/util/TreeSet;" "add" "(Ljava/lang/Object;)Z"
                        (if
                          (dex-if-ltz slash)
                          rest
                          (dex-invoke-virtual rest "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0
                            slash)))))))
              (setq %i-7 (dex-add-int %i-7 1)))))
        (return-from method
          (dex-check-cast "[Ljava/lang/String;"
            (dex-invoke-virtual names "Ljava/util/TreeSet;" "toArray"
              "([Ljava/lang/Object;)[Ljava/lang/Object;"
              (dex-new-array "[Ljava/lang/String;" 0))))))))
(defjava "Landroid/content/res/AssetManager;" "openXmlResourceParser"
  "(Ljava/lang/String;)Landroid/content/res/XmlResourceParser;"
  :ret :jobject
  :args ((file-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/AssetManager;" "openXmlResourceParser"
        "(ILjava/lang/String;)Landroid/content/res/XmlResourceParser;"
        1
        file-name))))
(defjava "Landroid/content/res/AssetManager;" "openXmlResourceParser"
  "(ILjava/lang/String;)Landroid/content/res/XmlResourceParser;"
  :ret :jobject
  :args ((cookie :jint) (file-name :jstring))
  :access (:public)
  (block method
    (let
      ((data (dex-invoke-static "Lsnx/android/Apk;" "read" "(Ljava/lang/String;)[B" file-name)))
      (when
        (dex-if-eqz data)
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/io/FileNotFoundException;")))
            (dex-invoke-direct %new-1 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V"
              file-name)
            %new-1)))
      (return-from method
        (dex-invoke-virtual
          (let
            ((%new-2 (dex-new-instance "Landroid/content/res/XmlBlock;")))
            (dex-invoke-direct %new-2 "Landroid/content/res/XmlBlock;" "<init>" "([B)V" data)
            %new-2)
          "Landroid/content/res/XmlBlock;"
          "newParser"
          "()Landroid/content/res/XmlResourceParser;")))))
(defjava "Landroid/content/res/AssetManager;" "getLocales" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%array-1 (dex-new-array "[Ljava/lang/String;" 1)))
        (dex-aput-object %array-1 0
          (dex-invoke-virtual
            (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;")
            "Ljava/util/Locale;"
            "toLanguageTag"
            "()Ljava/lang/String;"))
        %array-1))))
(defjava "Landroid/content/res/AssetManager;" "close" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-nez
        (dex-cmp-long
          (dex-iget-wide this "Landroid/content/res/AssetManager;" "handle" "J")
          (dex-int-to-long 0)))
      (dex-invoke-static "Landroid/content/res/AssetManager;" "nativeDestroy" "(J)V"
        (dex-iget-wide this "Landroid/content/res/AssetManager;" "handle" "J")))
    (dex-iput-wide this "Landroid/content/res/AssetManager;" "handle" "J" (dex-int-to-long 0))))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeCreate" "()J" :ret :jlong :args
  ()
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeDestroy" "(J)V" :ret :void :args
  ((h :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeAddTable" "(J[B)I" :ret :jint :args
  ((h :jlong) (table :jarray))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeSetConfiguration"
  "(JLjava/lang/String;Ljava/lang/String;IIIIIIIIIII)V"
  :ret :void
  :args ((h :jlong)
          (language :jstring)
          (country :jstring)
          (density :jint)
          (sdk :jint)
          (orientation :jint)
          (ui-mode :jint)
          (width-dp :jint)
          (height-dp :jint)
          (smallest-dp :jint)
          (screen-layout :jint)
          (touchscreen :jint)
          (keyboard :jint)
          (navigation :jint))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeGetResourceValue" "(JILandroid/util/TypedValue;Z)I"
  :ret :jint
  :args ((h :jlong) (resid :jint) (out :jobject) (resolve :jboolean))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeGetPooledString" "(JII)Ljava/lang/String;" :ret
  :jstring :args
  ((h :jlong) (cookie :jint) (index :jint))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeGetBag" "(JI)[I" :ret :jarray :args
  ((h :jlong) (resid :jint))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeGetResourceName" "(JI)Ljava/lang/String;" :ret
  :jstring :args
  ((h :jlong) (resid :jint))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeGetResourceIdentifier"
  "(JLjava/lang/String;Ljava/lang/String;Ljava/lang/String;)I"
  :ret :jint
  :args ((h :jlong) (name :jstring) (type :jstring) (pkg :jstring))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeThemeCreate" "(J)J" :ret :jlong :args
  ((h :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeThemeDestroy" "(J)V" :ret :void :args
  ((theme :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeThemeApplyStyle" "(JIZ)V" :ret :void :args
  ((theme :jlong) (resid :jint) (force :jboolean))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeThemeCopy" "(JJ)V" :ret :void :args
  ((dst :jlong) (src :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeThemeClear" "(J)V" :ret :void :args
  ((theme :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeThemeGetAttributeValue"
  "(JILandroid/util/TypedValue;Z)I"
  :ret :jint
  :args ((theme :jlong) (attr :jint) (out :jobject) (resolve :jboolean))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeThemeGetStyles" "(J)[I" :ret :jarray :args
  ((theme :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeApplyStyle" "(JJII[I[I[I)V" :ret :void :args
  ((theme :jlong)
    (xml :jlong)
    (def-style-attr :jint)
    (def-style-res :jint)
    (attrs :jarray)
    (values :jarray)
    (indices :jarray))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeResolveAttrs" "(JII[I[I[I[I)Z" :ret :jboolean :args
  ((theme :jlong)
    (def-style-attr :jint)
    (def-style-res :jint)
    (in-values :jarray)
    (attrs :jarray)
    (values :jarray)
    (indices :jarray))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/AssetManager;" "nativeRetrieveAttributes" "(JJ[I[I[I)Z" :ret :jboolean
  :args ((h :jlong) (xml :jlong) (attrs :jarray) (values :jarray) (indices :jarray))
  :access (:private :static :native))
(defjava "Landroid/content/res/AssetManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/content/res/AssetManager;" "FRAMEWORK_THEME" "[I"
      (let
        ((%array-1 (dex-new-array "[I" 2)))
        (dex-aput %array-1 0 16843529)
        (dex-aput %array-1 1 33488897)
        %array-1))
    (dex-sput-object "Landroid/content/res/AssetManager;" "FRAMEWORK_COLORS" "[I"
      (let
        ((%array-2 (dex-new-array "[I" 12)))
        (dex-aput %array-2 0 17170432)
        (dex-aput %array-2 1 -5592406)
        (dex-aput %array-2 2 17170443)
        (dex-aput %array-2 3 -1)
        (dex-aput %array-2 4 17170444)
        (dex-aput %array-2 5 -16777216)
        (dex-aput %array-2 6 17170445)
        (dex-aput %array-2 7 0)
        (dex-aput %array-2 8 17170446)
        (dex-aput %array-2 9 -16777216)
        (dex-aput %array-2 10 17170447)
        (dex-aput %array-2 11 -1)
        %array-2))
    (dex-sput-object "Landroid/content/res/AssetManager;" "FRAMEWORK_COLOR_NAMES" "[Ljava/lang/String;"
      (let
        ((%array-3 (dex-new-array "[Ljava/lang/String;" 6)))
        (dex-aput-object %array-3 0 (dex-const-string "darker_gray"))
        (dex-aput-object %array-3 1 (dex-const-string "white"))
        (dex-aput-object %array-3 2 (dex-const-string "black"))
        (dex-aput-object %array-3 3 (dex-const-string "transparent"))
        (dex-aput-object %array-3 4 (dex-const-string "background_dark"))
        (dex-aput-object %array-3 5 (dex-const-string "background_light"))
        %array-3))
    (dex-sput-object "Landroid/content/res/AssetManager;" "FRAMEWORK_INTEGERS" "[I"
      (let
        ((%array-4 (dex-new-array "[I" 6)))
        (dex-aput %array-4 0 17694720)
        (dex-aput %array-4 1 200)
        (dex-aput %array-4 2 17694721)
        (dex-aput %array-4 3 400)
        (dex-aput %array-4 4 17694722)
        (dex-aput %array-4 5 500)
        %array-4))
    (dex-sput-object "Landroid/content/res/AssetManager;" "FRAMEWORK_INTEGER_NAMES" "[Ljava/lang/String;"
      (let
        ((%array-5 (dex-new-array "[Ljava/lang/String;" 3)))
        (dex-aput-object %array-5 0 (dex-const-string "config_shortAnimTime"))
        (dex-aput-object %array-5 1 (dex-const-string "config_mediumAnimTime"))
        (dex-aput-object %array-5 2 (dex-const-string "config_longAnimTime"))
        %array-5))
    (dex-sput-object "Landroid/content/res/AssetManager;" "FRAMEWORK_NAMED" "[I"
      (let ((%array-6 (dex-new-array "[I" 1))) (dex-aput %array-6 0 33488897) %array-6))
    (dex-sput-object "Landroid/content/res/AssetManager;" "FRAMEWORK_NAMES" "[Ljava/lang/String;"
      (let
        ((%array-7 (dex-new-array "[Ljava/lang/String;" 1)))
        (dex-aput-object %array-7 0 (dex-const-string "android:style/Theme.Dialog.Alert"))
        %array-7))
    (dex-sput-object "Landroid/content/res/AssetManager;" "FRAMEWORK_STRING_IDS" "[I"
      (let
        ((%array-8 (dex-new-array "[I" 10)))
        (dex-aput %array-8 0 17039360)
        (dex-aput %array-8 1 17039361)
        (dex-aput %array-8 2 17039363)
        (dex-aput %array-8 3 17039369)
        (dex-aput %array-8 4 17039370)
        (dex-aput %array-8 5 17039371)
        (dex-aput %array-8 6 17039373)
        (dex-aput %array-8 7 17039374)
        (dex-aput %array-8 8 17039375)
        (dex-aput %array-8 9 17039379)
        %array-8))
    (dex-sput-object "Landroid/content/res/AssetManager;" "FRAMEWORK_STRINGS" "[Ljava/lang/String;"
      (let
        ((%array-9 (dex-new-array "[Ljava/lang/String;" 10)))
        (dex-aput-object %array-9 0 (dex-const-string "Cancel"))
        (dex-aput-object %array-9 1 (dex-const-string "Copy"))
        (dex-aput-object %array-9 2 (dex-const-string "Cut"))
        (dex-aput-object %array-9 3 (dex-const-string "No"))
        (dex-aput-object %array-9 4 (dex-const-string "OK"))
        (dex-aput-object %array-9 5 (dex-const-string "Paste"))
        (dex-aput-object %array-9 6 (dex-const-string "Select all"))
        (dex-aput-object %array-9 7 (dex-const-string "Unknown"))
        (dex-aput-object %array-9 8 (dex-const-string "<Untitled>"))
        (dex-aput-object %array-9 9 (dex-const-string "Yes"))
        %array-9))))
(defjava-class "Landroid/content/res/ColorStateList;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/content/res/ColorStateList.java")
(defjava-field "Landroid/content/res/ColorStateList;" "EMPTY" "[[I" :type :jarray :access
  (:private :static :final))
(defjava-field "Landroid/content/res/ColorStateList;" "stateSpecs" "[[I" :type :jarray :access (:private))
(defjava-field "Landroid/content/res/ColorStateList;" "colors" "[I" :type :jarray :access (:private))
(defjava-field "Landroid/content/res/ColorStateList;" "defaultColor" "I" :type :jint :access (:private))
(defjava "Landroid/content/res/ColorStateList;" "<init>" "([[I[I)V" :ret :void :args
  ((states :jarray) (colors :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/res/ColorStateList;" "stateSpecs" "[[I" states)
    (dex-iput-object this "Landroid/content/res/ColorStateList;" "colors" "[I" colors)
    (dex-iput this "Landroid/content/res/ColorStateList;" "defaultColor" "I"
      (if (dex-if-gtz (dex-array-length colors)) (dex-aget colors 0) 0))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless (dex-if-lt i (dex-array-length states)) (return-from break-1))
          (block continue-2
            (when
              (dex-if-eqz (dex-array-length (dex-aget-object states i)))
              (progn
                (dex-iput this "Landroid/content/res/ColorStateList;" "defaultColor" "I" (dex-aget colors i))
                (return-from break-1))))
          (setq i (dex-add-int i 1)))))))
(defjava "Landroid/content/res/ColorStateList;" "valueOf" "(I)Landroid/content/res/ColorStateList;" :ret
  :jobject :args
  ((color :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/content/res/ColorStateList;")))
        (dex-invoke-direct %new-2 "Landroid/content/res/ColorStateList;" "<init>" "([[I[I)V"
          (dex-sget-object "Landroid/content/res/ColorStateList;" "EMPTY" "[[I")
          (let ((%array-1 (dex-new-array "[I" 1))) (dex-aput %array-1 0 color) %array-1))
        %new-2))))
(defjava "Landroid/content/res/ColorStateList;" "createFromXml"
  "(Landroid/content/res/Resources;Lorg/xmlpull/v1/XmlPullParser;Landroid/content/res/Resources$Theme;)Landroid/content/res/ColorStateList;"
  :ret :jobject
  :args ((r :jobject) (parser :jobject) (theme :jobject))
  :access (:public :static)
  (block method
    (let
      ((type 0))
      (block break-1
        (loop
          (unless
            (and
              (dex-if-ne
                (setq type (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "next" "()I"))
                (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
              (dex-if-ne type (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I")))
            (return-from break-1))
          (block continue-2 (progn))))
      (when
        (dex-if-ne type (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
        (dex-throw
          (let
            ((%new-3 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
            (dex-invoke-direct %new-3 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
              "(Ljava/lang/String;)V"
              (dex-const-string "No start tag found"))
            %new-3)))
      (when
        (not
          (dex-if-nez
            (dex-invoke-virtual
              (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "getName" "()Ljava/lang/String;")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              (dex-const-string "selector"))))
        (dex-throw
          (let
            ((%new-5 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
            (dex-invoke-direct %new-5 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
              "(Ljava/lang/String;)V"
              (let
                ((%builder-4 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-4 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "getPositionDescription"
                    "()Ljava/lang/String;"))
                (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string ": invalid color state list tag "))
                (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "getName"
                    "()Ljava/lang/String;"))
                (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-5)))
      (let
        ((states (let ((%new-6 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-6 "Ljava/util/ArrayList;" "<init>" "()V") %new-6)))
        (let
          ((colors (let ((%new-7 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-7 "Ljava/util/ArrayList;" "<init>" "()V") %new-7)))
          (let
            ((depth (dex-add-int (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "getDepth" "()I") 1)))
            (block break-8
              (loop
                (unless
                  (and
                    (dex-if-ne
                      (setq type (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "next" "()I"))
                      (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I"))
                    (or
                      (dex-if-ge
                        (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "getDepth" "()I")
                        depth)
                      (dex-if-ne type (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I"))))
                  (return-from break-8))
                (block continue-9
                  (progn
                    (when
                      (or
                        (or
                          (dex-if-ne type (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
                          (dex-if-gt
                            (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "getDepth" "()I")
                            depth))
                        (not
                          (dex-if-nez
                            (dex-invoke-virtual
                              (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "getName"
                                "()Ljava/lang/String;")
                              "Ljava/lang/String;"
                              "equals"
                              "(Ljava/lang/Object;)Z"
                              (dex-const-string "item")))))
                      (return-from continue-9))
                    (let
                      ((attrs (dex-check-cast "Landroid/util/AttributeSet;" parser)))
                      (let
                        ((color -65536))
                        (let
                          ((alpha (dex-int-to-float 1)))
                          (let
                            ((spec (let ((%new-10 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-10 "Ljava/util/ArrayList;" "<init>" "()V") %new-10)))
                            (let*
                              ((i 0))
                              (block break-11
                                (loop
                                  (unless
                                    (dex-if-lt i
                                      (dex-invoke-interface attrs "Landroid/util/AttributeSet;"
                                        "getAttributeCount"
                                        "()I"))
                                    (return-from break-11))
                                  (block continue-12
                                    (let
                                      ((name (dex-invoke-interface attrs "Landroid/util/AttributeSet;" "getAttributeNameResource" "(I)I" i)))
                                      (let
                                        ((p (dex-check-cast "Landroid/content/res/XmlBlock$Parser;" parser)))
                                        (if
                                          (dex-if-eq name 16843173)
                                          (setq color
                                            (dex-invoke-static "Landroid/content/res/ColorStateList;"
                                              "resolveColor"
                                              "(Landroid/content/res/Resources;Landroid/content/res/Resources$Theme;II)I"
                                              r
                                              theme
                                              (dex-invoke-virtual p "Landroid/content/res/XmlBlock$Parser;"
                                                "getAttributeDataType"
                                                "(I)I"
                                                i)
                                              (dex-invoke-virtual p "Landroid/content/res/XmlBlock$Parser;"
                                                "getAttributeData"
                                                "(I)I"
                                                i)))
                                          (if
                                            (dex-if-eq name 16843551)
                                            (setq alpha
                                              (dex-invoke-interface attrs "Landroid/util/AttributeSet;"
                                                "getAttributeFloatValue"
                                                "(IF)F"
                                                i
                                                (dex-int-to-float 1)))
                                            (when
                                              (and
                                                (dex-if-nez name)
                                                (dex-if-nez
                                                  (dex-invoke-virtual
                                                    (dex-invoke-static "Ljava/lang/String;" "valueOf"
                                                      "(Ljava/lang/Object;)Ljava/lang/String;"
                                                      (dex-invoke-interface attrs "Landroid/util/AttributeSet;"
                                                        "getAttributeName"
                                                        "(I)Ljava/lang/String;"
                                                        i))
                                                    "Ljava/lang/String;"
                                                    "startsWith"
                                                    "(Ljava/lang/String;)Z"
                                                    (dex-const-string "state_"))))
                                              (dex-invoke-virtual spec "Ljava/util/ArrayList;" "add"
                                                "(Ljava/lang/Object;)Z"
                                                (dex-invoke-static "Ljava/lang/Integer;" "valueOf"
                                                  "(I)Ljava/lang/Integer;"
                                                  (if
                                                    (dex-if-nez
                                                      (dex-invoke-interface attrs "Landroid/util/AttributeSet;"
                                                        "getAttributeBooleanValue"
                                                        "(IZ)Z"
                                                        i
                                                        0))
                                                    name
                                                    (dex-neg-int name))))))))))
                                  (setq i (dex-add-int i 1)))))
                            (let
                              ((a (dex-invoke-static "Ljava/lang/Math;" "round" "(F)I" (dex-mul-float (dex-int-to-float (dex-and-int (dex-ushr-int color 24) 255)) alpha))))
                              (dex-invoke-virtual colors "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
                                (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
                                  (dex-or-int
                                    (dex-and-int color 16777215)
                                    (dex-shl-int
                                      (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0
                                        (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" 255 a))
                                      24))))
                              (let
                                ((s (dex-new-array "[I" (dex-invoke-virtual spec "Ljava/util/ArrayList;" "size" "()I"))))
                                (let*
                                  ((i-2 0))
                                  (block break-14
                                    (loop
                                      (unless (dex-if-lt i-2 (dex-array-length s)) (return-from break-14))
                                      (block continue-15
                                        (let*
                                          ((%array-16 s) (%index-17 i-2))
                                          (dex-aput %array-16 %index-17
                                            (dex-invoke-virtual
                                              (dex-check-cast "Ljava/lang/Integer;"
                                                (dex-invoke-virtual spec "Ljava/util/ArrayList;" "get"
                                                  "(I)Ljava/lang/Object;"
                                                  i-2))
                                              "Ljava/lang/Integer;"
                                              "intValue"
                                              "()I"))))
                                      (setq i-2 (dex-add-int i-2 1)))))
                                (dex-invoke-virtual states "Ljava/util/ArrayList;" "add"
                                  "(Ljava/lang/Object;)Z"
                                  s)))))))))))
            (let
              ((c (dex-new-array "[I" (dex-invoke-virtual colors "Ljava/util/ArrayList;" "size" "()I"))))
              (let*
                ((i-3 0))
                (block break-19
                  (loop
                    (unless (dex-if-lt i-3 (dex-array-length c)) (return-from break-19))
                    (block continue-20
                      (let*
                        ((%array-21 c) (%index-22 i-3))
                        (dex-aput %array-21 %index-22
                          (dex-invoke-virtual
                            (dex-check-cast "Ljava/lang/Integer;"
                              (dex-invoke-virtual colors "Ljava/util/ArrayList;" "get" "(I)Ljava/lang/Object;"
                                i-3))
                            "Ljava/lang/Integer;"
                            "intValue"
                            "()I"))))
                    (setq i-3 (dex-add-int i-3 1)))))
              (return-from method
                (let
                  ((%new-24 (dex-new-instance "Landroid/content/res/ColorStateList;")))
                  (dex-invoke-direct %new-24 "Landroid/content/res/ColorStateList;" "<init>" "([[I[I)V"
                    (dex-check-cast "[[I"
                      (dex-invoke-virtual states "Ljava/util/ArrayList;" "toArray"
                        "([Ljava/lang/Object;)[Ljava/lang/Object;"
                        (dex-new-array "[[I" 0)))
                    c)
                  %new-24)))))))))
(defjava "Landroid/content/res/ColorStateList;" "resolveColor"
  "(Landroid/content/res/Resources;Landroid/content/res/Resources$Theme;II)I"
  :ret :jint
  :args ((r :jobject) (theme :jobject) (type :jint) (data :jint))
  :access (:private :static)
  (block method
    (let
      ((v (let ((%new-1 (dex-new-instance "Landroid/util/TypedValue;"))) (dex-invoke-direct %new-1 "Landroid/util/TypedValue;" "<init>" "()V") %new-1)))
      (when
        (and
          (and
            (dex-if-eq type (dex-sget "Landroid/util/TypedValue;" "TYPE_ATTRIBUTE" "I"))
            (dex-if-nez theme))
          (dex-if-nez
            (dex-invoke-virtual theme "Landroid/content/res/Resources$Theme;" "resolveAttribute"
              "(ILandroid/util/TypedValue;Z)Z"
              data
              v
              1)))
        (progn
          (setq type (dex-iget v "Landroid/util/TypedValue;" "type" "I"))
          (setq data (dex-iget v "Landroid/util/TypedValue;" "data" "I"))))
      (when
        (dex-if-eq type (dex-sget "Landroid/util/TypedValue;" "TYPE_REFERENCE" "I"))
        (return-from method
          (dex-invoke-virtual r "Landroid/content/res/Resources;" "getColor"
            "(ILandroid/content/res/Resources$Theme;)I"
            data
            theme)))
      (return-from method data))))
(defjava "Landroid/content/res/ColorStateList;" "withAlpha" "(I)Landroid/content/res/ColorStateList;" :ret
  :jobject :args
  ((alpha :jint))
  :access (:public)
  (block method
    (let
      ((c (dex-check-cast "[I" (dex-invoke-virtual (dex-iget-object this "Landroid/content/res/ColorStateList;" "colors" "[I") "[I" "clone" "()Ljava/lang/Object;"))))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless (dex-if-lt i (dex-array-length c)) (return-from break-1))
            (block continue-2
              (let*
                ((%array-3 c) (%index-4 i))
                (dex-aput %array-3 %index-4
                  (dex-or-int (dex-and-int (dex-aget c i) 16777215) (dex-shl-int alpha 24)))))
            (setq i (dex-add-int i 1)))))
      (return-from method
        (let
          ((%new-6 (dex-new-instance "Landroid/content/res/ColorStateList;")))
          (dex-invoke-direct %new-6 "Landroid/content/res/ColorStateList;" "<init>" "([[I[I)V"
            (dex-iget-object this "Landroid/content/res/ColorStateList;" "stateSpecs" "[[I")
            c)
          %new-6)))))
(defjava "Landroid/content/res/ColorStateList;" "withLStar" "(F)Landroid/content/res/ColorStateList;" :ret
  :jobject :args
  ((l-star :jfloat))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/content/res/ColorStateList;" "isStateful" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-ge
            (dex-array-length
              (dex-iget-object this "Landroid/content/res/ColorStateList;" "stateSpecs" "[[I"))
            1)
          (dex-if-gtz
            (dex-array-length
              (dex-aget-object
                (dex-iget-object this "Landroid/content/res/ColorStateList;" "stateSpecs" "[[I")
                0))))))))
(defjava "Landroid/content/res/ColorStateList;" "isOpaque" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((%array-3 (dex-iget-object this "Landroid/content/res/ColorStateList;" "colors" "[I")) (%i-4 0) (c 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq c (dex-aget %array-3 %i-4))
          (block continue-2 (when (dex-if-ne (dex-ushr-int c 24) 255) (return-from method 0)))
          (setq %i-4 (dex-add-int %i-4 1)))))
    (return-from method 1)))
(defjava "Landroid/content/res/ColorStateList;" "getDefaultColor" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/content/res/ColorStateList;" "defaultColor" "I"))))
(defjava "Landroid/content/res/ColorStateList;" "getChangingConfigurations" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/res/ColorStateList;" "getColorForState" "([II)I" :ret :jint :args
  ((state-set :jarray) (default-color :jint))
  :access (:public)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i
              (dex-array-length
                (dex-iget-object this "Landroid/content/res/ColorStateList;" "stateSpecs" "[[I")))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-static "Landroid/util/StateSet;" "stateSetMatches" "([I[I)Z"
                  (dex-aget-object
                    (dex-iget-object this "Landroid/content/res/ColorStateList;" "stateSpecs" "[[I")
                    i)
                  state-set))
              (return-from method
                (dex-aget (dex-iget-object this "Landroid/content/res/ColorStateList;" "colors" "[I") i))))
          (setq i (dex-add-int i 1)))))
    (return-from method default-color)))
(defjava "Landroid/content/res/ColorStateList;" "getStates" "()[[I" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/res/ColorStateList;" "stateSpecs" "[[I"))))
(defjava "Landroid/content/res/ColorStateList;" "getColors" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/content/res/ColorStateList;" "colors" "[I"))))
(defjava "Landroid/content/res/ColorStateList;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/res/ColorStateList;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/content/res/ColorStateList;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "ColorStateList{colors="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-static "Ljava/util/Arrays;" "toString" "([I)Ljava/lang/String;"
            (dex-iget-object this "Landroid/content/res/ColorStateList;" "colors" "[I")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/content/res/ColorStateList;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/content/res/ColorStateList;" "EMPTY" "[[I"
      (let ((%array-1 (dex-new-array "[[I" 1))) (dex-aput-object %array-1 0 (dex-new-array "[I" 0)) %array-1))))
(defjava-class "Landroid/content/res/Configuration;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Comparable;")
  :access (:public :final)
  :source "android/content/res/Configuration.java")
(defjava-field "Landroid/content/res/Configuration;" "ORIENTATION_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "ORIENTATION_PORTRAIT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/res/Configuration;" "ORIENTATION_LANDSCAPE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_TYPE_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_TYPE_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_TYPE_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_TYPE_DESK" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_TYPE_CAR" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_TYPE_TELEVISION" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_TYPE_APPLIANCE" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_TYPE_WATCH" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_TYPE_VR_HEADSET" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_NIGHT_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 48)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_NIGHT_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_NIGHT_NO" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/content/res/Configuration;" "UI_MODE_NIGHT_YES" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_SIZE_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_SIZE_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_SIZE_SMALL" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_SIZE_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_SIZE_LARGE" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_SIZE_XLARGE" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_LONG_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 48)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_LONG_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_LONG_NO" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_LONG_YES" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_LAYOUTDIR_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 192)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_LAYOUTDIR_SHIFT" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_LAYOUTDIR_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_LAYOUTDIR_LTR" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_LAYOUTDIR_RTL" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_ROUND_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 768)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_ROUND_NO" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_ROUND_YES" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/content/res/Configuration;" "SCREENLAYOUT_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "TOUCHSCREEN_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "TOUCHSCREEN_NOTOUCH" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/res/Configuration;" "TOUCHSCREEN_FINGER" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/content/res/Configuration;" "KEYBOARD_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "KEYBOARD_NOKEYS" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/res/Configuration;" "KEYBOARD_QWERTY" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/res/Configuration;" "KEYBOARD_12KEY" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/content/res/Configuration;" "KEYBOARDHIDDEN_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "KEYBOARDHIDDEN_NO" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/res/Configuration;" "KEYBOARDHIDDEN_YES" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/res/Configuration;" "HARDKEYBOARDHIDDEN_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "HARDKEYBOARDHIDDEN_NO" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/res/Configuration;" "HARDKEYBOARDHIDDEN_YES" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/res/Configuration;" "NAVIGATION_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "NAVIGATION_NONAV" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/res/Configuration;" "NAVIGATION_DPAD" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/res/Configuration;" "NAVIGATION_TRACKBALL" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/content/res/Configuration;" "NAVIGATION_WHEEL" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/content/res/Configuration;" "NAVIGATIONHIDDEN_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "NAVIGATIONHIDDEN_NO" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/content/res/Configuration;" "NAVIGATIONHIDDEN_YES" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/content/res/Configuration;" "COLOR_MODE_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "SCREEN_WIDTH_DP_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "SCREEN_HEIGHT_DP_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "SMALLEST_SCREEN_WIDTH_DP_UNDEFINED" "I" :type :jint
  :access (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "DENSITY_DPI_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "FONT_WEIGHT_ADJUSTMENT_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 2147483647)
(defjava-field "Landroid/content/res/Configuration;" "GRAMMATICAL_GENDER_NOT_SPECIFIED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Configuration;" "fontScale" "F" :type :jfloat :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "mcc" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "mnc" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "locale" "Ljava/util/Locale;" :type :jobject :access
  (:public))
(defjava-field "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;" :type :jobject :access
  (:private))
(defjava-field "Landroid/content/res/Configuration;" "screenLayout" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "touchscreen" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "keyboard" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "keyboardHidden" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "hardKeyboardHidden" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "navigation" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "navigationHidden" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "orientation" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "uiMode" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "screenWidthDp" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "screenHeightDp" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I" :type :jint :access
  (:public))
(defjava-field "Landroid/content/res/Configuration;" "densityDpi" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "colorMode" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "fontWeightAdjustment" "I" :type :jint :access (:public))
(defjava-field "Landroid/content/res/Configuration;" "seq" "I" :type :jint :access (:public))
(defjava "Landroid/content/res/Configuration;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;"
      (dex-invoke-static "Landroid/os/LocaleList;" "getEmptyLocaleList" "()Landroid/os/LocaleList;"))
    (dex-invoke-virtual this "Landroid/content/res/Configuration;" "setToDefaults" "()V")))
(defjava "Landroid/content/res/Configuration;" "<init>" "(Landroid/content/res/Configuration;)V" :ret :void
  :args ((o :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;"
      (dex-invoke-static "Landroid/os/LocaleList;" "getEmptyLocaleList" "()Landroid/os/LocaleList;"))
    (dex-invoke-virtual this "Landroid/content/res/Configuration;" "setTo"
      "(Landroid/content/res/Configuration;)V"
      o)))
(defjava "Landroid/content/res/Configuration;" "setToDefaults" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput this "Landroid/content/res/Configuration;" "fontScale" "F" (dex-int-to-float 1))
    (dex-iput this "Landroid/content/res/Configuration;" "mcc" "I"
      (let ((%value-1 0)) (dex-iput this "Landroid/content/res/Configuration;" "mnc" "I" %value-1) %value-1))
    (dex-iput-object this "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;"
      (dex-invoke-static "Landroid/os/LocaleList;" "getEmptyLocaleList" "()Landroid/os/LocaleList;"))
    (dex-iput-object this "Landroid/content/res/Configuration;" "locale" "Ljava/util/Locale;" 0)
    (dex-iput this "Landroid/content/res/Configuration;" "screenLayout" "I"
      (let
        ((%value-14 (let ((%value-13 (let ((%value-12 (let ((%value-11 (let ((%value-10 (let ((%value-9 (let ((%value-8 (let ((%value-7 (let ((%value-6 (let ((%value-5 (let ((%value-4 (let ((%value-3 (let ((%value-2 0)) (dex-iput this "Landroid/content/res/Configuration;" "colorMode" "I" %value-2) %value-2))) (dex-iput this "Landroid/content/res/Configuration;" "densityDpi" "I" %value-3) %value-3))) (dex-iput this "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I" %value-4) %value-4))) (dex-iput this "Landroid/content/res/Configuration;" "screenHeightDp" "I" %value-5) %value-5))) (dex-iput this "Landroid/content/res/Configuration;" "screenWidthDp" "I" %value-6) %value-6))) (dex-iput this "Landroid/content/res/Configuration;" "uiMode" "I" %value-7) %value-7))) (dex-iput this "Landroid/content/res/Configuration;" "orientation" "I" %value-8) %value-8))) (dex-iput this "Landroid/content/res/Configuration;" "navigationHidden" "I" %value-9) %value-9))) (dex-iput this "Landroid/content/res/Configuration;" "navigation" "I" %value-10) %value-10))) (dex-iput this "Landroid/content/res/Configuration;" "hardKeyboardHidden" "I" %value-11) %value-11))) (dex-iput this "Landroid/content/res/Configuration;" "keyboardHidden" "I" %value-12) %value-12))) (dex-iput this "Landroid/content/res/Configuration;" "keyboard" "I" %value-13) %value-13)))
        (dex-iput this "Landroid/content/res/Configuration;" "touchscreen" "I" %value-14)
        %value-14))
    (dex-iput this "Landroid/content/res/Configuration;" "fontWeightAdjustment" "I"
      (dex-sget "Landroid/content/res/Configuration;" "FONT_WEIGHT_ADJUSTMENT_UNDEFINED" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "seq" "I" 0)))
(defjava "Landroid/content/res/Configuration;" "unset" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/res/Configuration;" "setToDefaults" "()V")
    (dex-iput this "Landroid/content/res/Configuration;" "fontScale" "F" (dex-int-to-float 0))))
(defjava "Landroid/content/res/Configuration;" "setTo" "(Landroid/content/res/Configuration;)V" :ret :void
  :args ((o :jobject))
  :access (:public)
  (block method
    (dex-iput this "Landroid/content/res/Configuration;" "fontScale" "F"
      (dex-iget o "Landroid/content/res/Configuration;" "fontScale" "F"))
    (dex-iput this "Landroid/content/res/Configuration;" "mcc" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "mcc" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "mnc" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "mnc" "I"))
    (dex-iput-object this "Landroid/content/res/Configuration;" "locale" "Ljava/util/Locale;"
      (dex-iget-object o "Landroid/content/res/Configuration;" "locale" "Ljava/util/Locale;"))
    (dex-iput-object this "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;"
      (dex-iget-object o "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;"))
    (dex-iput this "Landroid/content/res/Configuration;" "screenLayout" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "screenLayout" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "touchscreen" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "touchscreen" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "keyboard" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "keyboard" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "keyboardHidden" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "keyboardHidden" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "hardKeyboardHidden" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "hardKeyboardHidden" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "navigation" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "navigation" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "navigationHidden" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "navigationHidden" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "orientation" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "orientation" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "uiMode" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "uiMode" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "screenWidthDp" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "screenWidthDp" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "screenHeightDp" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "screenHeightDp" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "densityDpi" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "densityDpi" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "colorMode" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "colorMode" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "fontWeightAdjustment" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "fontWeightAdjustment" "I"))
    (dex-iput this "Landroid/content/res/Configuration;" "seq" "I"
      (dex-iget o "Landroid/content/res/Configuration;" "seq" "I"))))
(defjava "Landroid/content/res/Configuration;" "getLocales" "()Landroid/os/LocaleList;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;"))))
(defjava "Landroid/content/res/Configuration;" "setLocales" "(Landroid/os/LocaleList;)V" :ret :void :args
  ((l :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;"
      (if
        (dex-if-eqz l)
        (dex-invoke-static "Landroid/os/LocaleList;" "getEmptyLocaleList" "()Landroid/os/LocaleList;")
        l))
    (dex-iput-object this "Landroid/content/res/Configuration;" "locale" "Ljava/util/Locale;"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;")
        "Landroid/os/LocaleList;"
        "get"
        "(I)Ljava/util/Locale;"
        0))))
(defjava "Landroid/content/res/Configuration;" "setLocale" "(Ljava/util/Locale;)V" :ret :void :args
  ((l :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/res/Configuration;" "setLocales" "(Landroid/os/LocaleList;)V"
      (if
        (dex-if-eqz l)
        0
        (let
          ((%new-2 (dex-new-instance "Landroid/os/LocaleList;")))
          (dex-invoke-direct %new-2 "Landroid/os/LocaleList;" "<init>" "([Ljava/util/Locale;)V"
            (let
              ((%varargs-1 (dex-new-array "[Ljava/util/Locale;" 1)))
              (dex-aput-object %varargs-1 0 l)
              %varargs-1))
          %new-2)))))
(defjava "Landroid/content/res/Configuration;" "getLayoutDirection" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eq
          (dex-and-int
            (dex-iget this "Landroid/content/res/Configuration;" "screenLayout" "I")
            (dex-sget "Landroid/content/res/Configuration;" "SCREENLAYOUT_LAYOUTDIR_MASK" "I"))
          (dex-sget "Landroid/content/res/Configuration;" "SCREENLAYOUT_LAYOUTDIR_RTL" "I"))
        1
        0))))
(defjava "Landroid/content/res/Configuration;" "setLayoutDirection" "(Ljava/util/Locale;)V" :ret :void :args
  ((l :jobject))
  :access (:public)
  (block method
    (let
      ((dir (if (and (dex-if-nez l) (dex-if-eq (dex-invoke-static "Landroid/text/TextUtils;" "getLayoutDirectionFromLocale" "(Ljava/util/Locale;)I" l) 1)) (dex-sget "Landroid/content/res/Configuration;" "SCREENLAYOUT_LAYOUTDIR_RTL" "I") (dex-sget "Landroid/content/res/Configuration;" "SCREENLAYOUT_LAYOUTDIR_LTR" "I"))))
      (dex-iput this "Landroid/content/res/Configuration;" "screenLayout" "I"
        (dex-or-int
          (dex-and-int
            (dex-iget this "Landroid/content/res/Configuration;" "screenLayout" "I")
            (dex-not-int (dex-sget "Landroid/content/res/Configuration;" "SCREENLAYOUT_LAYOUTDIR_MASK" "I")))
          dir)))))
(defjava "Landroid/content/res/Configuration;" "isNightModeActive" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-eq
          (dex-and-int
            (dex-iget this "Landroid/content/res/Configuration;" "uiMode" "I")
            (dex-sget "Landroid/content/res/Configuration;" "UI_MODE_NIGHT_MASK" "I"))
          (dex-sget "Landroid/content/res/Configuration;" "UI_MODE_NIGHT_YES" "I"))))))
(defjava "Landroid/content/res/Configuration;" "isLayoutSizeAtLeast" "(I)Z" :ret :jboolean :args
  ((size :jint))
  :access (:public)
  (block method
    (let
      ((cur (dex-and-int (dex-iget this "Landroid/content/res/Configuration;" "screenLayout" "I") (dex-sget "Landroid/content/res/Configuration;" "SCREENLAYOUT_SIZE_MASK" "I"))))
      (return-from method
        (b2i
          (and
            (dex-if-ne cur (dex-sget "Landroid/content/res/Configuration;" "SCREENLAYOUT_SIZE_UNDEFINED" "I"))
            (dex-if-ge cur size)))))))
(defjava "Landroid/content/res/Configuration;" "isScreenRound" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-eq
          (dex-and-int
            (dex-iget this "Landroid/content/res/Configuration;" "screenLayout" "I")
            (dex-sget "Landroid/content/res/Configuration;" "SCREENLAYOUT_ROUND_MASK" "I"))
          (dex-sget "Landroid/content/res/Configuration;" "SCREENLAYOUT_ROUND_YES" "I"))))))
(defjava "Landroid/content/res/Configuration;" "isScreenWideColorGamut" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/res/Configuration;" "isScreenHdr" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/res/Configuration;" "getGrammaticalGender" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget "Landroid/content/res/Configuration;" "GRAMMATICAL_GENDER_NOT_SPECIFIED" "I"))))
(defjava "Landroid/content/res/Configuration;" "diff" "(Landroid/content/res/Configuration;)I" :ret :jint :args
  ((o :jobject))
  :access (:public)
  (block method
    (let
      ((d 0))
      (when
        (and
          (dex-if-gtz
            (dex-cmpl-float
              (dex-iget o "Landroid/content/res/Configuration;" "fontScale" "F")
              (dex-int-to-float 0)))
          (dex-if-nez
            (dex-cmpl-float
              (dex-iget this "Landroid/content/res/Configuration;" "fontScale" "F")
              (dex-iget o "Landroid/content/res/Configuration;" "fontScale" "F"))))
        (setq d (dex-or-int d 1073741824)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "mcc" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "mcc" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "mcc" "I")))
        (setq d (dex-or-int d 1)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "mnc" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "mnc" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "mnc" "I")))
        (setq d (dex-or-int d 2)))
      (when
        (and
          (not
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object o "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;")
                "Landroid/os/LocaleList;"
                "isEmpty"
                "()Z")))
          (not
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;")
                "Landroid/os/LocaleList;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object o "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;")))))
        (setq d (dex-or-int d (dex-or-int 4 8192))))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "touchscreen" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "touchscreen" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "touchscreen" "I")))
        (setq d (dex-or-int d 8)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "keyboard" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "keyboard" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "keyboard" "I")))
        (setq d (dex-or-int d 16)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "keyboardHidden" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "keyboardHidden" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "keyboardHidden" "I")))
        (setq d (dex-or-int d 32)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "navigation" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "navigation" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "navigation" "I")))
        (setq d (dex-or-int d 64)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "orientation" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "orientation" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "orientation" "I")))
        (setq d (dex-or-int d 128)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "screenLayout" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "screenLayout" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "screenLayout" "I")))
        (setq d (dex-or-int d 256)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "uiMode" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "uiMode" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "uiMode" "I")))
        (setq d (dex-or-int d 512)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "screenWidthDp" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "screenWidthDp" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "screenWidthDp" "I")))
        (setq d (dex-or-int d 1024)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "screenHeightDp" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "screenHeightDp" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "screenHeightDp" "I")))
        (setq d (dex-or-int d 1024)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I")))
        (setq d (dex-or-int d 2048)))
      (when
        (and
          (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "densityDpi" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "densityDpi" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "densityDpi" "I")))
        (setq d (dex-or-int d 4096)))
      (when
        (and
          (dex-if-ne
            (dex-iget o "Landroid/content/res/Configuration;" "fontWeightAdjustment" "I")
            (dex-sget "Landroid/content/res/Configuration;" "FONT_WEIGHT_ADJUSTMENT_UNDEFINED" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/content/res/Configuration;" "fontWeightAdjustment" "I")
            (dex-iget o "Landroid/content/res/Configuration;" "fontWeightAdjustment" "I")))
        (setq d (dex-or-int d 268435456)))
      (return-from method d))))
(defjava "Landroid/content/res/Configuration;" "updateFrom" "(Landroid/content/res/Configuration;)I" :ret :jint
  :args ((o :jobject))
  :access (:public)
  (block method
    (let
      ((changed (dex-invoke-virtual this "Landroid/content/res/Configuration;" "diff" "(Landroid/content/res/Configuration;)I" o)))
      (when
        (dex-if-gtz
          (dex-cmpl-float
            (dex-iget o "Landroid/content/res/Configuration;" "fontScale" "F")
            (dex-int-to-float 0)))
        (dex-iput this "Landroid/content/res/Configuration;" "fontScale" "F"
          (dex-iget o "Landroid/content/res/Configuration;" "fontScale" "F")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "mcc" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "mcc" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "mcc" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "mnc" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "mnc" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "mnc" "I")))
      (when
        (not
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object o "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;")
              "Landroid/os/LocaleList;"
              "isEmpty"
              "()Z")))
        (dex-invoke-virtual this "Landroid/content/res/Configuration;" "setLocales"
          "(Landroid/os/LocaleList;)V"
          (dex-iget-object o "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "touchscreen" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "touchscreen" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "touchscreen" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "keyboard" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "keyboard" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "keyboard" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "keyboardHidden" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "keyboardHidden" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "keyboardHidden" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "hardKeyboardHidden" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "hardKeyboardHidden" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "hardKeyboardHidden" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "navigation" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "navigation" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "navigation" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "navigationHidden" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "navigationHidden" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "navigationHidden" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "orientation" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "orientation" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "orientation" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "screenLayout" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "screenLayout" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "screenLayout" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "uiMode" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "uiMode" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "uiMode" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "screenWidthDp" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "screenWidthDp" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "screenWidthDp" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "screenHeightDp" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "screenHeightDp" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "screenHeightDp" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "densityDpi" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "densityDpi" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "densityDpi" "I")))
      (when
        (dex-if-nez (dex-iget o "Landroid/content/res/Configuration;" "colorMode" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "colorMode" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "colorMode" "I")))
      (when
        (dex-if-ne
          (dex-iget o "Landroid/content/res/Configuration;" "fontWeightAdjustment" "I")
          (dex-sget "Landroid/content/res/Configuration;" "FONT_WEIGHT_ADJUSTMENT_UNDEFINED" "I"))
        (dex-iput this "Landroid/content/res/Configuration;" "fontWeightAdjustment" "I"
          (dex-iget o "Landroid/content/res/Configuration;" "fontWeightAdjustment" "I")))
      (when
        (dex-if-nez changed)
        (dex-iput this "Landroid/content/res/Configuration;" "seq" "I"
          (dex-add-int (dex-iget this "Landroid/content/res/Configuration;" "seq" "I") 1)))
      (return-from method changed))))
(defjava "Landroid/content/res/Configuration;" "needNewResources" "(II)Z" :ret :jboolean :args
  ((config-changes :jint) (interesting-changes :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i (dex-if-nez (dex-and-int config-changes (dex-or-int interesting-changes 1073741824)))))))
(defjava "Landroid/content/res/Configuration;" "compareTo" "(Landroid/content/res/Configuration;)I" :ret :jint
  :args ((that :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Integer;" "compare" "(II)I"
        (dex-invoke-virtual this "Landroid/content/res/Configuration;" "hashCode" "()I")
        (dex-invoke-virtual that "Landroid/content/res/Configuration;" "hashCode" "()I")))))
(defjava "Landroid/content/res/Configuration;" "equals" "(Landroid/content/res/Configuration;)Z" :ret :jboolean
  :args ((that :jobject))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-nez that)
          (or
            (dex-if-eq that this)
            (and
              (dex-if-eqz
                (dex-invoke-virtual this "Landroid/content/res/Configuration;" "diff"
                  "(Landroid/content/res/Configuration;)I"
                  that))
              (dex-if-eqz
                (dex-invoke-virtual that "Landroid/content/res/Configuration;" "diff"
                  "(Landroid/content/res/Configuration;)I"
                  this)))))))))
(defjava "Landroid/content/res/Configuration;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((that :jobject))
  :access (:public)
  (let
    ((c 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 that))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/content/res/Configuration;"))
                (progn (setq c (dex-check-cast "Landroid/content/res/Configuration;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual this "Landroid/content/res/Configuration;" "equals"
                "(Landroid/content/res/Configuration;)Z"
                c))))))))
(defjava "Landroid/content/res/Configuration;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-add-int
          (dex-add-int
            (dex-add-int
              (dex-add-int
                (dex-add-int
                  (dex-mul-int
                    (dex-float-to-int
                      (dex-mul-float
                        (dex-iget this "Landroid/content/res/Configuration;" "fontScale" "F")
                        (dex-int-to-float 100)))
                    31)
                  (dex-mul-int
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/content/res/Configuration;" "locales"
                        "Landroid/os/LocaleList;")
                      "Landroid/os/LocaleList;"
                      "hashCode"
                      "()I")
                    17))
                (dex-mul-int (dex-iget this "Landroid/content/res/Configuration;" "uiMode" "I") 13))
              (dex-mul-int (dex-iget this "Landroid/content/res/Configuration;" "screenWidthDp" "I") 7))
            (dex-mul-int (dex-iget this "Landroid/content/res/Configuration;" "screenHeightDp" "I") 5))
          (dex-mul-int (dex-iget this "Landroid/content/res/Configuration;" "densityDpi" "I") 3))
        (dex-iget this "Landroid/content/res/Configuration;" "orientation" "I")))))
(defjava "Landroid/content/res/Configuration;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "{"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(F)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/content/res/Configuration;" "fontScale" "F"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/content/res/Configuration;" "locales" "Landroid/os/LocaleList;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/content/res/Configuration;" "screenWidthDp" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "x"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/content/res/Configuration;" "screenHeightDp" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "dp "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/content/res/Configuration;" "densityDpi" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "dpi uiMode=0x"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
            (dex-iget this "Landroid/content/res/Configuration;" "uiMode" "I")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " orientation="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/content/res/Configuration;" "orientation" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/content/res/Resources;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/content/res/Resources.java")
(defjava-field "Landroid/content/res/Resources;" "ID_NULL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/content/res/Resources;" "system" "Landroid/content/res/Resources;" :type :jobject
  :access (:private :static))
(defjava-field "Landroid/content/res/Resources;" "CLEANER" "Ljava/lang/ref/Cleaner;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/content/res/Resources;" "assets" "Landroid/content/res/AssetManager;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/content/res/Resources;" "metrics" "Landroid/util/DisplayMetrics;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/content/res/Resources;" "configuration" "Landroid/content/res/Configuration;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/content/res/Resources;" "classLoader" "Ljava/lang/ClassLoader;" :type :jobject :access
  (:private))
(defjava-field "Landroid/content/res/Resources;" "ALL" "Ljava/util/WeakHashMap;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/content/res/Resources;" "ATTR_NAME" "I" :type :jint :access
  (:private :static :final)
  :value 16842755)
(defjava-field "Landroid/content/res/Resources;" "ATTR_VALUE" "I" :type :jint :access
  (:private :static :final)
  :value 16842788)
(defjava "Landroid/content/res/Resources;" "getSystem" "()Landroid/content/res/Resources;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (let
      ((%monitor-1 (dex-const-class "Landroid/content/res/Resources;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (when
            (dex-if-eqz
              (dex-sget-object "Landroid/content/res/Resources;" "system" "Landroid/content/res/Resources;"))
            (dex-sput-object "Landroid/content/res/Resources;" "system" "Landroid/content/res/Resources;"
              (let
                ((%new-2 (dex-new-instance "Landroid/content/res/Resources;")))
                (dex-invoke-direct %new-2 "Landroid/content/res/Resources;" "<init>"
                  "(Landroid/content/res/AssetManager;Landroid/util/DisplayMetrics;Landroid/content/res/Configuration;)V"
                  (dex-invoke-static "Landroid/content/res/AssetManager;" "forApk"
                    "()Landroid/content/res/AssetManager;")
                  (dex-invoke-static "Lsnx/android/Device;" "metrics" "()Landroid/util/DisplayMetrics;")
                  (dex-invoke-static "Lsnx/android/Device;" "configuration"
                    "()Landroid/content/res/Configuration;"))
                %new-2)))
          (return-from method
            (dex-sget-object "Landroid/content/res/Resources;" "system" "Landroid/content/res/Resources;")))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/content/res/Resources;" "<init>"
  "(Landroid/content/res/AssetManager;Landroid/util/DisplayMetrics;Landroid/content/res/Configuration;)V"
  :ret :void
  :args ((assets :jobject) (metrics :jobject) (config :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/res/Resources;" "metrics" "Landroid/util/DisplayMetrics;"
      (let
        ((%new-1 (dex-new-instance "Landroid/util/DisplayMetrics;")))
        (dex-invoke-direct %new-1 "Landroid/util/DisplayMetrics;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/content/res/Resources;" "configuration"
      "Landroid/content/res/Configuration;"
      (let
        ((%new-2 (dex-new-instance "Landroid/content/res/Configuration;")))
        (dex-invoke-direct %new-2 "Landroid/content/res/Configuration;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/content/res/Resources;" "assets" "Landroid/content/res/AssetManager;"
      assets)
    (dex-invoke-virtual this "Landroid/content/res/Resources;" "updateConfiguration"
      "(Landroid/content/res/Configuration;Landroid/util/DisplayMetrics;)V"
      config
      metrics)
    (let
      ((%monitor-3 (dex-sget-object "Landroid/content/res/Resources;" "ALL" "Ljava/util/WeakHashMap;")))
      (dex-monitor-enter %monitor-3)
      (unwind-protect
        (dex-check-cast "Ljava/lang/Boolean;"
          (dex-invoke-virtual
            (dex-sget-object "Landroid/content/res/Resources;" "ALL" "Ljava/util/WeakHashMap;")
            "Ljava/util/WeakHashMap;"
            "put"
            "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
            this
            (dex-sget-object "Ljava/lang/Boolean;" "TRUE" "Ljava/lang/Boolean;")))
        (dex-monitor-exit %monitor-3)))))
(defjava "Landroid/content/res/Resources;" "deviceChanged"
  "(Landroid/content/res/Configuration;Landroid/util/DisplayMetrics;)V"
  :ret :void
  :args ((device :jobject) (m :jobject))
  :access (:public :static)
  (block method
    (let
      ((all 0))
      (let
        ((%monitor-1 (dex-sget-object "Landroid/content/res/Resources;" "ALL" "Ljava/util/WeakHashMap;")))
        (dex-monitor-enter %monitor-1)
        (unwind-protect
          (setq all
            (dex-check-cast "[Landroid/content/res/Resources;"
              (dex-invoke-interface
                (dex-invoke-virtual
                  (dex-sget-object "Landroid/content/res/Resources;" "ALL" "Ljava/util/WeakHashMap;")
                  "Ljava/util/WeakHashMap;"
                  "keySet"
                  "()Ljava/util/Set;")
                "Ljava/util/Set;"
                "toArray"
                "([Ljava/lang/Object;)[Ljava/lang/Object;"
                (dex-new-array "[Landroid/content/res/Resources;" 0))))
          (dex-monitor-exit %monitor-1)))
      (let
        ((%array-7 all) (%i-8 0) (r 0))
        (block break-2
          (loop
            (unless (dex-if-lt %i-8 (dex-array-length %array-7)) (return-from break-2))
            (setq r (dex-aget-object %array-7 %i-8))
            (block continue-3
              (let
                ((%monitor-4 r))
                (dex-monitor-enter %monitor-4)
                (unwind-protect
                  (let
                    ((c (let ((%new-5 (dex-new-instance "Landroid/content/res/Configuration;"))) (dex-invoke-direct %new-5 "Landroid/content/res/Configuration;" "<init>" "(Landroid/content/res/Configuration;)V" (dex-iget-object r "Landroid/content/res/Resources;" "configuration" "Landroid/content/res/Configuration;")) %new-5)))
                    (dex-iput c "Landroid/content/res/Configuration;" "orientation" "I"
                      (dex-iget device "Landroid/content/res/Configuration;" "orientation" "I"))
                    (dex-iput c "Landroid/content/res/Configuration;" "screenWidthDp" "I"
                      (dex-iget device "Landroid/content/res/Configuration;" "screenWidthDp" "I"))
                    (dex-iput c "Landroid/content/res/Configuration;" "screenHeightDp" "I"
                      (dex-iget device "Landroid/content/res/Configuration;" "screenHeightDp" "I"))
                    (dex-iput c "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I"
                      (dex-iget device "Landroid/content/res/Configuration;" "smallestScreenWidthDp" "I"))
                    (dex-iput c "Landroid/content/res/Configuration;" "screenLayout" "I"
                      (dex-iget device "Landroid/content/res/Configuration;" "screenLayout" "I"))
                    (let
                      ((dm (let ((%new-6 (dex-new-instance "Landroid/util/DisplayMetrics;"))) (dex-invoke-direct %new-6 "Landroid/util/DisplayMetrics;" "<init>" "()V") %new-6)))
                      (dex-invoke-virtual dm "Landroid/util/DisplayMetrics;" "setTo"
                        "(Landroid/util/DisplayMetrics;)V"
                        (dex-iget-object r "Landroid/content/res/Resources;" "metrics"
                          "Landroid/util/DisplayMetrics;"))
                      (dex-iput dm "Landroid/util/DisplayMetrics;" "widthPixels" "I"
                        (dex-iget m "Landroid/util/DisplayMetrics;" "widthPixels" "I"))
                      (dex-iput dm "Landroid/util/DisplayMetrics;" "heightPixels" "I"
                        (dex-iget m "Landroid/util/DisplayMetrics;" "heightPixels" "I"))
                      (dex-invoke-virtual r "Landroid/content/res/Resources;" "updateConfiguration"
                        "(Landroid/content/res/Configuration;Landroid/util/DisplayMetrics;)V"
                        c
                        dm)))
                  (dex-monitor-exit %monitor-4))))
            (setq %i-8 (dex-add-int %i-8 1))))))))
(defjava "Landroid/content/res/Resources;" "<init>" "(Ljava/lang/ClassLoader;)V" :ret :void :args
  ((class-loader :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/res/Resources;" "<init>"
      "(Landroid/content/res/AssetManager;Landroid/util/DisplayMetrics;Landroid/content/res/Configuration;)V"
      (dex-invoke-static "Landroid/content/res/AssetManager;" "forApk" "()Landroid/content/res/AssetManager;")
      (dex-invoke-static "Lsnx/android/Device;" "metrics" "()Landroid/util/DisplayMetrics;")
      (dex-invoke-static "Lsnx/android/Device;" "configuration" "()Landroid/content/res/Configuration;"))
    (dex-iput-object this "Landroid/content/res/Resources;" "classLoader" "Ljava/lang/ClassLoader;"
      class-loader)))
(defjava "Landroid/content/res/Resources;" "getAssets" "()Landroid/content/res/AssetManager;" :ret :jobject
  :args ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/res/Resources;" "assets" "Landroid/content/res/AssetManager;"))))
(defjava "Landroid/content/res/Resources;" "getClassLoader" "()Ljava/lang/ClassLoader;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/content/res/Resources;" "classLoader" "Ljava/lang/ClassLoader;"))
        (dex-iget-object this "Landroid/content/res/Resources;" "classLoader" "Ljava/lang/ClassLoader;")
        (dex-invoke-virtual
          (dex-invoke-virtual this "Landroid/content/res/Resources;" "getClass" "()Ljava/lang/Class;")
          "Ljava/lang/Class;"
          "getClassLoader"
          "()Ljava/lang/ClassLoader;")))))
(defjava "Landroid/content/res/Resources;" "getConfiguration" "()Landroid/content/res/Configuration;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/res/Resources;" "configuration"
        "Landroid/content/res/Configuration;"))))
(defjava "Landroid/content/res/Resources;" "getDisplayMetrics" "()Landroid/util/DisplayMetrics;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/res/Resources;" "metrics" "Landroid/util/DisplayMetrics;"))))
(defjava "Landroid/content/res/Resources;" "updateConfiguration"
  "(Landroid/content/res/Configuration;Landroid/util/DisplayMetrics;)V"
  :ret :void
  :args ((config :jobject) (m :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (when
            (dex-if-nez config)
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/res/Resources;" "configuration"
                "Landroid/content/res/Configuration;")
              "Landroid/content/res/Configuration;"
              "setTo"
              "(Landroid/content/res/Configuration;)V"
              config))
          (when
            (dex-if-nez m)
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/res/Resources;" "metrics" "Landroid/util/DisplayMetrics;")
              "Landroid/util/DisplayMetrics;"
              "setTo"
              "(Landroid/util/DisplayMetrics;)V"
              m))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/res/Resources;" "assets"
              "Landroid/content/res/AssetManager;")
            "Landroid/content/res/AssetManager;"
            "setConfiguration"
            "(Landroid/content/res/Configuration;Landroid/util/DisplayMetrics;)V"
            (dex-iget-object this "Landroid/content/res/Resources;" "configuration"
              "Landroid/content/res/Configuration;")
            (dex-iget-object this "Landroid/content/res/Resources;" "metrics" "Landroid/util/DisplayMetrics;")))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/content/res/Resources;" "notFound" "(I)Landroid/content/res/Resources$NotFoundException;"
  :ret :jobject
  :args ((id :jint))
  :access (:private :static)
  (block method
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
        (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
          "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "Resource ID #0x"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/content/res/Resources;" "getValue" "(ILandroid/util/TypedValue;Z)V" :ret :void :args
  ((id :jint) (out-value :jobject) (resolve-refs :jboolean))
  :access (:public)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/res/Resources;" "assets"
              "Landroid/content/res/AssetManager;")
            "Landroid/content/res/AssetManager;"
            "getResourceValue"
            "(ILandroid/util/TypedValue;Z)Z"
            id
            out-value
            resolve-refs)))
      (dex-throw
        (dex-invoke-static "Landroid/content/res/Resources;" "notFound"
          "(I)Landroid/content/res/Resources$NotFoundException;"
          id)))))
(defjava "Landroid/content/res/Resources;" "getValue" "(Ljava/lang/String;Landroid/util/TypedValue;Z)V" :ret
  :void :args
  ((name :jstring) (out-value :jobject) (resolve-refs :jboolean))
  :access (:public)
  (block method
    (let
      ((id (dex-invoke-virtual this "Landroid/content/res/Resources;" "getIdentifier" "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)I" name (dex-const-string "string") 0)))
      (when
        (dex-if-eqz id)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
            (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
              "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "String resource name "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  name)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (dex-invoke-virtual this "Landroid/content/res/Resources;" "getValue" "(ILandroid/util/TypedValue;Z)V" id
        out-value
        resolve-refs))))
(defjava "Landroid/content/res/Resources;" "getValueForDensity" "(IILandroid/util/TypedValue;Z)V" :ret :void
  :args ((id :jint) (density :jint) (out-value :jobject) (resolve-refs :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/res/Resources;" "getValue" "(ILandroid/util/TypedValue;Z)V" id
      out-value
      resolve-refs)))
(defjava "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" :ret :jobject :args
  ((id :jint))
  (block method
    (let
      ((v (let ((%new-1 (dex-new-instance "Landroid/util/TypedValue;"))) (dex-invoke-direct %new-1 "Landroid/util/TypedValue;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual this "Landroid/content/res/Resources;" "getValue" "(ILandroid/util/TypedValue;Z)V" id
        v
        1)
      (return-from method v))))
(defjava "Landroid/content/res/Resources;" "getText" "(I)Ljava/lang/CharSequence;" :ret :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" id)))
      (when
        (and
          (dex-if-eq
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
          (dex-if-nez (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;")))
        (return-from method
          (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
          (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
            "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "String resource ID #0x"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/content/res/Resources;" "getText" "(ILjava/lang/CharSequence;)Ljava/lang/CharSequence;" :ret
  :jobject :args
  ((id :jint) (def :jobject))
  :access (:public)
  (block method
    (let
      ((v (let ((%new-1 (dex-new-instance "Landroid/util/TypedValue;"))) (dex-invoke-direct %new-1 "Landroid/util/TypedValue;" "<init>" "()V") %new-1)))
      (return-from method
        (if
          (and
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/content/res/Resources;" "assets"
                  "Landroid/content/res/AssetManager;")
                "Landroid/content/res/AssetManager;"
                "getResourceValue"
                "(ILandroid/util/TypedValue;Z)Z"
                id
                v
                1))
            (dex-if-eq
              (dex-iget v "Landroid/util/TypedValue;" "type" "I")
              (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I")))
          (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;")
          def)))))
(defjava "Landroid/content/res/Resources;" "getString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-invoke-virtual this "Landroid/content/res/Resources;" "getText" "(I)Ljava/lang/CharSequence;" id)
        "Ljava/lang/CharSequence;"
        "toString"
        "()Ljava/lang/String;"))))
(defjava "Landroid/content/res/Resources;" "getString" "(I[Ljava/lang/Object;)Ljava/lang/String;" :ret :jstring
  :args ((id :jint) (format-args :jarray))
  :access (:public :varargs)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/String;" "format"
        "(Ljava/util/Locale;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
        (if
          (dex-if-nez
            (dex-invoke-virtual
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/content/res/Resources;" "configuration"
                  "Landroid/content/res/Configuration;")
                "Landroid/content/res/Configuration;"
                "getLocales"
                "()Landroid/os/LocaleList;")
              "Landroid/os/LocaleList;"
              "get"
              "(I)Ljava/util/Locale;"
              0))
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/res/Resources;" "configuration"
                "Landroid/content/res/Configuration;")
              "Landroid/content/res/Configuration;"
              "getLocales"
              "()Landroid/os/LocaleList;")
            "Landroid/os/LocaleList;"
            "get"
            "(I)Ljava/util/Locale;"
            0)
          (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;"))
        (dex-invoke-virtual this "Landroid/content/res/Resources;" "getString" "(I)Ljava/lang/String;" id)
        format-args))))
(defjava "Landroid/content/res/Resources;" "getQuantityText" "(II)Ljava/lang/CharSequence;" :ret :jobject :args
  ((id :jint) (quantity :jint))
  :access (:public)
  (block method
    (let
      ((locale (dex-invoke-virtual (dex-invoke-virtual (dex-iget-object this "Landroid/content/res/Resources;" "configuration" "Landroid/content/res/Configuration;") "Landroid/content/res/Configuration;" "getLocales" "()Landroid/os/LocaleList;") "Landroid/os/LocaleList;" "get" "(I)Ljava/util/Locale;" 0)))
      (when
        (dex-if-eqz locale)
        (setq locale (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;")))
      (let
        ((item (dex-invoke-virtual (dex-invoke-static "Landroid/icu/text/PluralRules;" "forLocale" "(Ljava/util/Locale;)Landroid/icu/text/PluralRules;" locale) "Landroid/icu/text/PluralRules;" "select" "(D)Ljava/lang/String;" (dex-int-to-double quantity))))
        (let
          ((bag (dex-invoke-virtual this "Landroid/content/res/Resources;" "bag" "(I)[I" id)))
          (let
            ((at (dex-invoke-static "Landroid/content/res/Resources;" "quantityEntry" "([ILjava/lang/String;)I" bag item)))
            (when
              (dex-if-gez at)
              (return-from method
                (dex-invoke-direct this "Landroid/content/res/Resources;" "bagString"
                  "([II)Ljava/lang/CharSequence;"
                  bag
                  at)))
            (dex-throw
              (let
                ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
                (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
                  "(Ljava/lang/String;)V"
                  (let
                    ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "Plural resource ID #0x"))
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string " quantity="))
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(I)Ljava/lang/StringBuilder;"
                      quantity)
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string " item="))
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      item)
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;")))
                %new-2))))))))
(defjava "Landroid/content/res/Resources;" "quantityEntry" "([ILjava/lang/String;)I" :ret :jint :args
  ((bag :jarray) (keyword :jstring))
  :access (:static)
  (block method
    (let
      ((want (block switch-1 (let ((%switch-2 keyword)) (tagbody (dex-string-switch %switch-2 (("zero") case-3) (("one") case-4) (("two") case-5) (("few") case-6) (("many") case-7) (:default case-8)) case-3 (return-from switch-1 16777221) case-4 (return-from switch-1 16777222) case-5 (return-from switch-1 16777223) case-6 (return-from switch-1 16777224) case-7 (return-from switch-1 16777225) case-8 (return-from switch-1 16777220))))))
      (let
        ((other -1))
        (let*
          ((i 0))
          (block break-9
            (loop
              (unless (dex-if-lt i (dex-array-length bag)) (return-from break-9))
              (block continue-10
                (progn
                  (when (dex-if-eq (dex-aget bag i) want) (return-from method i))
                  (when (dex-if-eq (dex-aget bag i) 16777220) (setq other i))))
              (setq i (dex-add-int i 8)))))
        (return-from method other)))))
(defjava "Landroid/content/res/Resources;" "getQuantityString" "(II)Ljava/lang/String;" :ret :jstring :args
  ((id :jint) (quantity :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-invoke-virtual this "Landroid/content/res/Resources;" "getQuantityText"
          "(II)Ljava/lang/CharSequence;"
          id
          quantity)
        "Ljava/lang/CharSequence;"
        "toString"
        "()Ljava/lang/String;"))))
(defjava "Landroid/content/res/Resources;" "getQuantityString" "(II[Ljava/lang/Object;)Ljava/lang/String;" :ret
  :jstring :args
  ((id :jint) (quantity :jint) (format-args :jarray))
  :access (:public :varargs)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/String;" "format"
        "(Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
        (dex-invoke-virtual this "Landroid/content/res/Resources;" "getQuantityString" "(II)Ljava/lang/String;"
          id
          quantity)
        format-args))))
(defjava "Landroid/content/res/Resources;" "bag" "(I)[I" :ret :jarray :args
  ((id :jint))
  (block method
    (let
      ((bag (dex-invoke-virtual (dex-iget-object this "Landroid/content/res/Resources;" "assets" "Landroid/content/res/AssetManager;") "Landroid/content/res/AssetManager;" "getBag" "(I)[I" id)))
      (when
        (dex-if-eqz bag)
        (dex-throw
          (dex-invoke-static "Landroid/content/res/Resources;" "notFound"
            "(I)Landroid/content/res/Resources$NotFoundException;"
            id)))
      (return-from method bag))))
(defjava "Landroid/content/res/Resources;" "bagString" "([II)Ljava/lang/CharSequence;" :ret :jobject :args
  ((bag :jarray) (i :jint))
  :access (:private)
  (block method
    (return-from method
      (if
        (dex-if-eq (dex-aget bag (dex-add-int i 1)) (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/res/Resources;" "assets" "Landroid/content/res/AssetManager;")
          "Landroid/content/res/AssetManager;"
          "getPooledString"
          "(II)Ljava/lang/String;"
          (dex-aget bag (dex-add-int i 3))
          (dex-aget bag (dex-add-int i 2)))
        0))))
(defjava "Landroid/content/res/Resources;" "getTextArray" "(I)[Ljava/lang/CharSequence;" :ret :jarray :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((bag (dex-invoke-virtual this "Landroid/content/res/Resources;" "bag" "(I)[I" id)))
      (let
        ((out (dex-new-array "[Ljava/lang/CharSequence;" (dex-div-int (dex-array-length bag) 8))))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i (dex-array-length out)) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 out) (%index-4 i))
                  (dex-aput-object %array-3 %index-4
                    (dex-invoke-direct this "Landroid/content/res/Resources;" "bagString"
                      "([II)Ljava/lang/CharSequence;"
                      bag
                      (dex-mul-int i 8)))))
              (setq i (dex-add-int i 1)))))
        (return-from method out)))))
(defjava "Landroid/content/res/Resources;" "getStringArray" "(I)[Ljava/lang/String;" :ret :jarray :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((bag (dex-invoke-virtual this "Landroid/content/res/Resources;" "bag" "(I)[I" id)))
      (let
        ((out (dex-new-array "[Ljava/lang/String;" (dex-div-int (dex-array-length bag) 8))))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i (dex-array-length out)) (return-from break-1))
              (block continue-2
                (let
                  ((s (dex-invoke-direct this "Landroid/content/res/Resources;" "bagString" "([II)Ljava/lang/CharSequence;" bag (dex-mul-int i 8))))
                  (let*
                    ((%array-3 out) (%index-4 i))
                    (dex-aput-object %array-3 %index-4
                      (if
                        (dex-if-nez s)
                        (dex-invoke-interface s "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;")
                        0)))))
              (setq i (dex-add-int i 1)))))
        (return-from method out)))))
(defjava "Landroid/content/res/Resources;" "getIntArray" "(I)[I" :ret :jarray :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((bag (dex-invoke-virtual this "Landroid/content/res/Resources;" "bag" "(I)[I" id)))
      (let
        ((out (dex-new-array "[I" (dex-div-int (dex-array-length bag) 8))))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i (dex-array-length out)) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 out) (%index-4 i))
                  (dex-aput %array-3 %index-4 (dex-aget bag (dex-add-int (dex-mul-int i 8) 2)))))
              (setq i (dex-add-int i 1)))))
        (return-from method out)))))
(defjava "Landroid/content/res/Resources;" "obtainTypedArray" "(I)Landroid/content/res/TypedArray;" :ret
  :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((bag (dex-invoke-virtual this "Landroid/content/res/Resources;" "bag" "(I)[I" id)))
      (let
        ((n (dex-div-int (dex-array-length bag) 8)))
        (let
          ((a (dex-invoke-static "Landroid/content/res/TypedArray;" "obtain" "(Landroid/content/res/Resources;I)Landroid/content/res/TypedArray;" this n)))
          (let*
            ((i 0))
            (block break-1
              (loop
                (unless (dex-if-lt i n) (return-from break-1))
                (block continue-2
                  (progn
                    (dex-invoke-static "Ljava/lang/System;" "arraycopy"
                      "(Ljava/lang/Object;ILjava/lang/Object;II)V"
                      bag
                      (dex-add-int (dex-mul-int i 8) 1)
                      (dex-iget-object a "Landroid/content/res/TypedArray;" "data" "[I")
                      (dex-mul-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_NUM_ENTRIES" "I"))
                      (dex-sget "Landroid/content/res/TypedArray;" "STYLE_NUM_ENTRIES" "I"))
                    (when
                      (dex-if-ne
                        (dex-aget
                          (dex-iget-object a "Landroid/content/res/TypedArray;" "data" "[I")
                          (dex-mul-int i
                            (dex-sget "Landroid/content/res/TypedArray;" "STYLE_NUM_ENTRIES" "I")))
                        (dex-sget "Landroid/util/TypedValue;" "TYPE_NULL" "I"))
                      (let*
                        ((%array-3 (dex-iget-object a "Landroid/content/res/TypedArray;" "indices" "[I"))
                          (%index-4
                            (let*
                              ((%array-5 (dex-iget-object a "Landroid/content/res/TypedArray;" "indices" "[I"))
                                (%index-6 0))
                              (let*
                                ((%old-7 (dex-aget %array-5 %index-6)) (%new-8 (dex-add-int %old-7 1)))
                                (dex-aput %array-5 %index-6 %new-8)
                                %new-8))))
                        (dex-aput %array-3 %index-4 i)))))
                (setq i (dex-add-int i 1)))))
          (return-from method a))))))
(defjava "Landroid/content/res/Resources;" "getInteger" "(I)I" :ret :jint :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" id)))
      (when
        (and
          (dex-if-ge
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_INT" "I"))
          (dex-if-le
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_INT" "I")))
        (return-from method (dex-iget v "Landroid/util/TypedValue;" "data" "I")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
          (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
            "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Resource ID #0x"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " type #0x"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
                  (dex-iget v "Landroid/util/TypedValue;" "type" "I")))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " is not valid"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/content/res/Resources;" "getBoolean" "(I)Z" :ret :jboolean :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i (dex-if-nez (dex-invoke-virtual this "Landroid/content/res/Resources;" "getInteger" "(I)I" id))))))
(defjava "Landroid/content/res/Resources;" "getFloat" "(I)F" :ret :jfloat :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" id)))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_FLOAT" "I"))
        (return-from method (dex-invoke-virtual v "Landroid/util/TypedValue;" "getFloat" "()F")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
          (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
            "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Resource ID #0x"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " is not a float"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/content/res/Resources;" "getFraction" "(III)F" :ret :jfloat :args
  ((id :jint) (base :jint) (pbase :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/TypedValue;" "complexToFraction" "(IFF)F"
        (dex-iget
          (dex-invoke-virtual this "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" id)
          "Landroid/util/TypedValue;"
          "data"
          "I")
        (dex-int-to-float base)
        (dex-int-to-float pbase)))))
(defjava "Landroid/content/res/Resources;" "getDimension" "(I)F" :ret :jfloat :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" id)))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_DIMENSION" "I"))
        (return-from method
          (dex-invoke-static "Landroid/util/TypedValue;" "complexToDimension"
            "(ILandroid/util/DisplayMetrics;)F"
            (dex-iget v "Landroid/util/TypedValue;" "data" "I")
            (dex-iget-object this "Landroid/content/res/Resources;" "metrics" "Landroid/util/DisplayMetrics;"))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
          (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
            "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Resource ID #0x"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " is not a dimension"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/content/res/Resources;" "getDimensionPixelOffset" "(I)I" :ret :jint :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" id)))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_DIMENSION" "I"))
        (return-from method
          (dex-invoke-static "Landroid/util/TypedValue;" "complexToDimensionPixelOffset"
            "(ILandroid/util/DisplayMetrics;)I"
            (dex-iget v "Landroid/util/TypedValue;" "data" "I")
            (dex-iget-object this "Landroid/content/res/Resources;" "metrics" "Landroid/util/DisplayMetrics;"))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
          (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
            "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Resource ID #0x"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " is not a dimension"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/content/res/Resources;" "getDimensionPixelSize" "(I)I" :ret :jint :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" id)))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_DIMENSION" "I"))
        (return-from method
          (dex-invoke-static "Landroid/util/TypedValue;" "complexToDimensionPixelSize"
            "(ILandroid/util/DisplayMetrics;)I"
            (dex-iget v "Landroid/util/TypedValue;" "data" "I")
            (dex-iget-object this "Landroid/content/res/Resources;" "metrics" "Landroid/util/DisplayMetrics;"))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
          (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
            "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Resource ID #0x"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " is not a dimension"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/content/res/Resources;" "getColor" "(I)I" :ret :jint :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/Resources;" "getColor"
        "(ILandroid/content/res/Resources$Theme;)I"
        id
        0))))
(defjava "Landroid/content/res/Resources;" "getColor" "(ILandroid/content/res/Resources$Theme;)I" :ret :jint
  :args ((id :jint) (theme :jobject))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" id)))
      (when
        (and
          (dex-if-ge
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_INT" "I"))
          (dex-if-le
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_INT" "I")))
        (return-from method (dex-iget v "Landroid/util/TypedValue;" "data" "I")))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
        (return-from method
          (dex-invoke-virtual
            (dex-invoke-virtual this "Landroid/content/res/Resources;" "loadColorStateList"
              "(Landroid/util/TypedValue;ILandroid/content/res/Resources$Theme;)Landroid/content/res/ColorStateList;"
              v
              id
              theme)
            "Landroid/content/res/ColorStateList;"
            "getDefaultColor"
            "()I")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
          (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
            "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Resource ID #0x"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " type #0x"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
                  (dex-iget v "Landroid/util/TypedValue;" "type" "I")))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " is not valid"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/content/res/Resources;" "getColorStateList" "(I)Landroid/content/res/ColorStateList;" :ret
  :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/Resources;" "getColorStateList"
        "(ILandroid/content/res/Resources$Theme;)Landroid/content/res/ColorStateList;"
        id
        0))))
(defjava "Landroid/content/res/Resources;" "getColorStateList"
  "(ILandroid/content/res/Resources$Theme;)Landroid/content/res/ColorStateList;"
  :ret :jobject
  :args ((id :jint) (theme :jobject))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" id)))
      (return-from method
        (dex-invoke-virtual this "Landroid/content/res/Resources;" "loadColorStateList"
          "(Landroid/util/TypedValue;ILandroid/content/res/Resources$Theme;)Landroid/content/res/ColorStateList;"
          v
          id
          theme)))))
(defjava "Landroid/content/res/Resources;" "loadColorStateList"
  "(Landroid/util/TypedValue;ILandroid/content/res/Resources$Theme;)Landroid/content/res/ColorStateList;"
  :ret :jobject
  :args ((v :jobject) (id :jint) (theme :jobject))
  (block method
    (when
      (and
        (dex-if-ge
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_COLOR_INT" "I"))
        (dex-if-le
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_COLOR_INT" "I")))
      (return-from method
        (dex-invoke-static "Landroid/content/res/ColorStateList;" "valueOf"
          "(I)Landroid/content/res/ColorStateList;"
          (dex-iget v "Landroid/util/TypedValue;" "data" "I"))))
    (when
      (and
        (and
          (dex-if-eq
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
          (dex-if-nez (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;")))
        (dex-if-nez
          (dex-invoke-virtual
            (dex-invoke-interface
              (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;")
              "Ljava/lang/CharSequence;"
              "toString"
              "()Ljava/lang/String;")
            "Ljava/lang/String;"
            "endsWith"
            "(Ljava/lang/String;)Z"
            (dex-const-string ".xml"))))
      (dex-try-with
        ((p (dex-invoke-virtual this "Landroid/content/res/Resources;" "getXmlFile" "(Ljava/lang/String;)Landroid/content/res/XmlResourceParser;" (dex-invoke-interface (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;") "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;"))))
        (return-from method
          (dex-invoke-static "Landroid/content/res/ColorStateList;" "createFromXml"
            "(Landroid/content/res/Resources;Lorg/xmlpull/v1/XmlPullParser;Landroid/content/res/Resources$Theme;)Landroid/content/res/ColorStateList;"
            this
            p
            theme))
        (:catch
          ("Ljava/lang/Exception;")
          e
          (dex-throw
            (let
              ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
              (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
                "(Ljava/lang/String;Ljava/lang/Exception;)V"
                (let
                  ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "File "))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;"
                    (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;"))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string " from color state list resource ID #0x"))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
                e)
              %new-2)))))
    (dex-throw
      (dex-invoke-static "Landroid/content/res/Resources;" "notFound"
        "(I)Landroid/content/res/Resources$NotFoundException;"
        id))))
(defjava "Landroid/content/res/Resources;" "getDrawable" "(I)Landroid/graphics/drawable/Drawable;" :ret
  :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/Resources;" "getDrawable"
        "(ILandroid/content/res/Resources$Theme;)Landroid/graphics/drawable/Drawable;"
        id
        0))))
(defjava "Landroid/content/res/Resources;" "getDrawable"
  "(ILandroid/content/res/Resources$Theme;)Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ((id :jint) (theme :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/graphics/drawable/Drawable;" "load"
        "(Landroid/content/res/Resources;ILandroid/content/res/Resources$Theme;)Landroid/graphics/drawable/Drawable;"
        this
        id
        theme))))
(defjava "Landroid/content/res/Resources;" "getDrawableForDensity" "(II)Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ((id :jint) (density :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/Resources;" "getDrawableForDensity"
        "(IILandroid/content/res/Resources$Theme;)Landroid/graphics/drawable/Drawable;"
        id
        density
        0))))
(defjava "Landroid/content/res/Resources;" "getMovie" "(I)Landroid/graphics/Movie;" :ret :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((is (dex-invoke-virtual this "Landroid/content/res/Resources;" "openRawResource" "(I)Ljava/io/InputStream;" id)))
      (let
        ((movie (dex-invoke-static "Landroid/graphics/Movie;" "decodeStream" "(Ljava/io/InputStream;)Landroid/graphics/Movie;" is)))
        (dex-try
          (dex-invoke-virtual is "Ljava/io/InputStream;" "close" "()V")
          (:catch ("Ljava/io/IOException;") e))
        (return-from method movie)))))
(defjava "Landroid/content/res/Resources;" "parseBundleExtra"
  "(Ljava/lang/String;Landroid/util/AttributeSet;Landroid/os/Bundle;)V"
  :ret :void
  :args ((tag-name :jstring) (attrs :jobject) (out-bundle :jobject))
  :access (:public)
  (block method
    (let
      ((sa (dex-invoke-virtual this "Landroid/content/res/Resources;" "obtainAttributes" "(Landroid/util/AttributeSet;[I)Landroid/content/res/TypedArray;" attrs (let ((%array-1 (dex-new-array "[I" 2))) (dex-aput %array-1 0 (dex-sget "Landroid/content/res/Resources;" "ATTR_NAME" "I")) (dex-aput %array-1 1 (dex-sget "Landroid/content/res/Resources;" "ATTR_VALUE" "I")) %array-1))))
      (let
        ((name (dex-invoke-virtual sa "Landroid/content/res/TypedArray;" "getString" "(I)Ljava/lang/String;" 0)))
        (when
          (dex-if-eqz name)
          (progn
            (dex-invoke-virtual sa "Landroid/content/res/TypedArray;" "recycle" "()V")
            (dex-throw
              (let
                ((%new-3 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
                (dex-invoke-direct %new-3 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
                  "(Ljava/lang/String;)V"
                  (let
                    ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "<"))
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      tag-name)
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "> requires an android:name attribute at "))
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-invoke-interface attrs "Landroid/util/AttributeSet;" "getPositionDescription"
                        "()Ljava/lang/String;"))
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;")))
                %new-3))))
        (let
          ((v (dex-invoke-virtual sa "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" 1)))
          (when
            (dex-if-eqz v)
            (progn
              (dex-invoke-virtual sa "Landroid/content/res/TypedArray;" "recycle" "()V")
              (dex-throw
                (let
                  ((%new-5 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
                  (dex-invoke-direct %new-5 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
                    "(Ljava/lang/String;)V"
                    (let
                      ((%builder-4 (dex-new-instance "Ljava/lang/StringBuilder;")))
                      (dex-invoke-direct %builder-4 "Ljava/lang/StringBuilder;" "<init>" "()V")
                      (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-const-string "<"))
                      (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        tag-name)
                      (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-const-string "> requires an android:value or android:resource attribute at "))
                      (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-invoke-interface attrs "Landroid/util/AttributeSet;" "getPositionDescription"
                          "()Ljava/lang/String;"))
                      (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "toString"
                        "()Ljava/lang/String;")))
                  %new-5))))
          (if
            (dex-if-eq
              (dex-iget v "Landroid/util/TypedValue;" "type" "I")
              (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
            (dex-invoke-virtual out-bundle "Landroid/os/Bundle;" "putCharSequence"
              "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
              name
              (dex-invoke-virtual v "Landroid/util/TypedValue;" "coerceToString" "()Ljava/lang/CharSequence;"))
            (if
              (dex-if-eq
                (dex-iget v "Landroid/util/TypedValue;" "type" "I")
                (dex-sget "Landroid/util/TypedValue;" "TYPE_INT_BOOLEAN" "I"))
              (dex-invoke-virtual out-bundle "Landroid/os/Bundle;" "putBoolean" "(Ljava/lang/String;Z)V" name
                (b2i (dex-if-nez (dex-iget v "Landroid/util/TypedValue;" "data" "I"))))
              (if
                (and
                  (dex-if-ge
                    (dex-iget v "Landroid/util/TypedValue;" "type" "I")
                    (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_INT" "I"))
                  (dex-if-le
                    (dex-iget v "Landroid/util/TypedValue;" "type" "I")
                    (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_INT" "I")))
                (dex-invoke-virtual out-bundle "Landroid/os/Bundle;" "putInt" "(Ljava/lang/String;I)V" name
                  (dex-iget v "Landroid/util/TypedValue;" "data" "I"))
                (if
                  (dex-if-eq
                    (dex-iget v "Landroid/util/TypedValue;" "type" "I")
                    (dex-sget "Landroid/util/TypedValue;" "TYPE_FLOAT" "I"))
                  (dex-invoke-virtual out-bundle "Landroid/os/Bundle;" "putFloat" "(Ljava/lang/String;F)V" name
                    (dex-invoke-virtual v "Landroid/util/TypedValue;" "getFloat" "()F"))
                  (progn
                    (dex-invoke-virtual sa "Landroid/content/res/TypedArray;" "recycle" "()V")
                    (dex-throw
                      (let
                        ((%new-7 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
                        (dex-invoke-direct %new-7 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
                          "(Ljava/lang/String;)V"
                          (let
                            ((%builder-6 (dex-new-instance "Ljava/lang/StringBuilder;")))
                            (dex-invoke-direct %builder-6 "Ljava/lang/StringBuilder;" "<init>" "()V")
                            (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                              (dex-const-string "<"))
                            (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                              tag-name)
                            (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                              (dex-const-string
                                "> only supports string, integer, float, color, and boolean at "))
                            (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                              (dex-invoke-interface attrs "Landroid/util/AttributeSet;"
                                "getPositionDescription"
                                "()Ljava/lang/String;"))
                            (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "toString"
                              "()Ljava/lang/String;")))
                        %new-7)))))))
          (dex-invoke-virtual sa "Landroid/content/res/TypedArray;" "recycle" "()V"))))))
(defjava "Landroid/content/res/Resources;" "parseBundleExtras"
  "(Landroid/content/res/XmlResourceParser;Landroid/os/Bundle;)V"
  :ret :void
  :args ((parser :jobject) (out-bundle :jobject))
  :access (:public)
  (block method
    (let
      ((outer-depth (dex-invoke-interface parser "Landroid/content/res/XmlResourceParser;" "getDepth" "()I")))
      (let
        ((type 0))
        (block break-1
          (loop
            (unless
              (and
                (dex-if-ne
                  (setq type
                    (dex-invoke-interface parser "Landroid/content/res/XmlResourceParser;" "next" "()I"))
                  (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I"))
                (or
                  (dex-if-ne type (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I"))
                  (dex-if-gt
                    (dex-invoke-interface parser "Landroid/content/res/XmlResourceParser;" "getDepth" "()I")
                    outer-depth)))
              (return-from break-1))
            (block continue-2
              (progn
                (when
                  (dex-if-ne type (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
                  (return-from continue-2))
                (when
                  (dex-if-nez
                    (dex-invoke-virtual
                      (dex-invoke-interface parser "Landroid/content/res/XmlResourceParser;" "getName"
                        "()Ljava/lang/String;")
                      "Ljava/lang/String;"
                      "equals"
                      "(Ljava/lang/Object;)Z"
                      (dex-const-string "extra")))
                  (dex-invoke-virtual this "Landroid/content/res/Resources;" "parseBundleExtra"
                    "(Ljava/lang/String;Landroid/util/AttributeSet;Landroid/os/Bundle;)V"
                    (dex-const-string "extra")
                    parser
                    out-bundle))
                (let
                  ((depth (dex-invoke-interface parser "Landroid/content/res/XmlResourceParser;" "getDepth" "()I")))
                  (block break-3
                    (loop
                      (unless
                        (and
                          (dex-if-ne
                            (setq type
                              (dex-invoke-interface parser "Landroid/content/res/XmlResourceParser;" "next"
                                "()I"))
                            (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I"))
                          (or
                            (dex-if-ne type (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I"))
                            (dex-if-gt
                              (dex-invoke-interface parser "Landroid/content/res/XmlResourceParser;" "getDepth"
                                "()I")
                              depth)))
                        (return-from break-3))
                      (block continue-4 (progn)))))))))))))
(defjava "Landroid/content/res/Resources;" "getDrawableForDensity"
  "(IILandroid/content/res/Resources$Theme;)Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ((id :jint) (density :jint) (theme :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/Resources;" "getDrawable"
        "(ILandroid/content/res/Resources$Theme;)Landroid/graphics/drawable/Drawable;"
        id
        theme))))
(defjava "Landroid/content/res/Resources;" "getFont" "(I)Landroid/graphics/Typeface;" :ret :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Landroid/graphics/Typeface;" "DEFAULT" "Landroid/graphics/Typeface;"))))
(defjava "Landroid/content/res/Resources;" "getXmlFile"
  "(Ljava/lang/String;)Landroid/content/res/XmlResourceParser;"
  :ret :jobject
  :args ((path :jstring))
  (block method
    (let
      ((data (dex-invoke-static "Lsnx/android/Apk;" "read" "(Ljava/lang/String;)[B" path)))
      (when
        (dex-if-eqz data)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
            (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
              "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "File "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  path)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-invoke-virtual
          (let
            ((%new-3 (dex-new-instance "Landroid/content/res/XmlBlock;")))
            (dex-invoke-direct %new-3 "Landroid/content/res/XmlBlock;" "<init>" "([B)V" data)
            %new-3)
          "Landroid/content/res/XmlBlock;"
          "newParser"
          "()Landroid/content/res/XmlResourceParser;")))))
(defjava "Landroid/content/res/Resources;" "getXml" "(I)Landroid/content/res/XmlResourceParser;" :ret :jobject
  :args ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/Resources;" "loadXml"
        "(ILjava/lang/String;)Landroid/content/res/XmlResourceParser;"
        id
        (dex-const-string "xml")))))
(defjava "Landroid/content/res/Resources;" "getLayout" "(I)Landroid/content/res/XmlResourceParser;" :ret
  :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/Resources;" "loadXml"
        "(ILjava/lang/String;)Landroid/content/res/XmlResourceParser;"
        id
        (dex-const-string "layout")))))
(defjava "Landroid/content/res/Resources;" "getAnimation" "(I)Landroid/content/res/XmlResourceParser;" :ret
  :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/Resources;" "loadXml"
        "(ILjava/lang/String;)Landroid/content/res/XmlResourceParser;"
        id
        (dex-const-string "anim")))))
(defjava "Landroid/content/res/Resources;" "loadXml"
  "(ILjava/lang/String;)Landroid/content/res/XmlResourceParser;"
  :ret :jobject
  :args ((id :jint) (kind :jstring))
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" id)))
      (when
        (and
          (dex-if-eq
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
          (dex-if-nez (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;")))
        (return-from method
          (dex-invoke-virtual this "Landroid/content/res/Resources;" "getXmlFile"
            "(Ljava/lang/String;)Landroid/content/res/XmlResourceParser;"
            (dex-invoke-interface
              (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;")
              "Ljava/lang/CharSequence;"
              "toString"
              "()Ljava/lang/String;"))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
          (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
            "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Resource ID #0x"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " ("))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                kind)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ") is not an XML file"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/content/res/Resources;" "openRawResource" "(I)Ljava/io/InputStream;" :ret :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/Resources;" "value" "(I)Landroid/util/TypedValue;" id)))
      (let
        ((data (if (and (dex-if-eq (dex-iget v "Landroid/util/TypedValue;" "type" "I") (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I")) (dex-if-nez (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;"))) (dex-invoke-static "Lsnx/android/Apk;" "read" "(Ljava/lang/String;)[B" (dex-invoke-interface (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;") "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;")) 0)))
        (when
          (dex-if-eqz data)
          (dex-throw
            (dex-invoke-static "Landroid/content/res/Resources;" "notFound"
              "(I)Landroid/content/res/Resources$NotFoundException;"
              id)))
        (return-from method
          (let
            ((%new-1 (dex-new-instance "Ljava/io/ByteArrayInputStream;")))
            (dex-invoke-direct %new-1 "Ljava/io/ByteArrayInputStream;" "<init>" "([B)V" data)
            %new-1))))))
(defjava "Landroid/content/res/Resources;" "openRawResource"
  "(ILandroid/util/TypedValue;)Ljava/io/InputStream;"
  :ret :jobject
  :args ((id :jint) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/res/Resources;" "getValue" "(ILandroid/util/TypedValue;Z)V" id
      value
      1)
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/Resources;" "openRawResource" "(I)Ljava/io/InputStream;"
        id))))
(defjava "Landroid/content/res/Resources;" "openRawResourceFd" "(I)Landroid/content/res/AssetFileDescriptor;"
  :ret :jobject
  :args ((id :jint))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
        (dex-invoke-direct %new-1 "Landroid/content/res/Resources$NotFoundException;" "<init>"
          "(Ljava/lang/String;)V"
          (dex-const-string "snx: openRawResourceFd of a resource"))
        %new-1))))
(defjava "Landroid/content/res/Resources;" "getIdentifier"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)I"
  :ret :jint
  :args ((name :jstring) (def-type :jstring) (def-package :jstring))
  :access (:public)
  (block method
    (when (dex-if-eqz name) (return-from method 0))
    (dex-try
      (return-from method (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I" name))
      (:catch ("Ljava/lang/NumberFormatException;") ignored))
    (let
      ((pkg def-package))
      (let
        ((type def-type))
        (let
          ((entry name))
          (when
            (dex-if-nez
              (dex-invoke-virtual entry "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                (dex-const-string "@")))
            (setq entry (dex-invoke-virtual entry "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 1)))
          (let
            ((colon (dex-invoke-virtual entry "Ljava/lang/String;" "indexOf" "(I)I" 58)))
            (when
              (dex-if-gez colon)
              (progn
                (setq pkg
                  (dex-invoke-virtual entry "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 colon))
                (setq entry
                  (dex-invoke-virtual entry "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                    (dex-add-int colon 1)))))
            (let
              ((slash (dex-invoke-virtual entry "Ljava/lang/String;" "indexOf" "(I)I" 47)))
              (when
                (dex-if-gez slash)
                (progn
                  (setq type
                    (dex-invoke-virtual entry "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 slash))
                  (setq entry
                    (dex-invoke-virtual entry "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                      (dex-add-int slash 1)))))
              (return-from method
                (if
                  (dex-if-eqz type)
                  0
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/content/res/Resources;" "assets"
                      "Landroid/content/res/AssetManager;")
                    "Landroid/content/res/AssetManager;"
                    "getResourceIdentifier"
                    "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)I"
                    entry
                    type
                    pkg))))))))))
(defjava "Landroid/content/res/Resources;" "getResourceName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((name (dex-invoke-virtual (dex-iget-object this "Landroid/content/res/Resources;" "assets" "Landroid/content/res/AssetManager;") "Landroid/content/res/AssetManager;" "getResourceName" "(I)Ljava/lang/String;" id)))
      (when
        (dex-if-eqz name)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
            (dex-invoke-direct %new-2 "Landroid/content/res/Resources$NotFoundException;" "<init>"
              "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Unable to find resource ID #0x"))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method name))))
(defjava "Landroid/content/res/Resources;" "getResourcePackageName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/content/res/Resources;" "getResourceName" "(I)Ljava/lang/String;" id)))
      (return-from method
        (dex-invoke-virtual n "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0
          (dex-invoke-virtual n "Ljava/lang/String;" "indexOf" "(I)I" 58))))))
(defjava "Landroid/content/res/Resources;" "getResourceTypeName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/content/res/Resources;" "getResourceName" "(I)Ljava/lang/String;" id)))
      (return-from method
        (dex-invoke-virtual n "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;"
          (dex-add-int (dex-invoke-virtual n "Ljava/lang/String;" "indexOf" "(I)I" 58) 1)
          (dex-invoke-virtual n "Ljava/lang/String;" "indexOf" "(I)I" 47))))))
(defjava "Landroid/content/res/Resources;" "getResourceEntryName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/content/res/Resources;" "getResourceName" "(I)Ljava/lang/String;" id)))
      (return-from method
        (dex-invoke-virtual n "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
          (dex-add-int (dex-invoke-virtual n "Ljava/lang/String;" "indexOf" "(I)I" 47) 1))))))
(defjava "Landroid/content/res/Resources;" "newTheme" "()Landroid/content/res/Resources$Theme;" :ret :jobject
  :args ()
  :access (:public :final)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/res/Resources$Theme;")))
        (dex-invoke-direct %new-1 "Landroid/content/res/Resources$Theme;" "<init>"
          "(Landroid/content/res/Resources;Landroid/content/res/Resources;)V"
          this
          this)
        %new-1))))
(defjava "Landroid/content/res/Resources;" "obtainAttributes"
  "(Landroid/util/AttributeSet;[I)Landroid/content/res/TypedArray;"
  :ret :jobject
  :args ((set :jobject) (attrs :jarray))
  :access (:public)
  (let
    ((p 0))
    (block method
      (let
        ((a (dex-invoke-static "Landroid/content/res/TypedArray;" "obtain" "(Landroid/content/res/Resources;I)Landroid/content/res/TypedArray;" this (dex-array-length attrs))))
        (let
          ((parser (if (let ((%object-1 set)) (and (dex-if-nez (dex-instance-of %object-1 "Landroid/content/res/XmlBlock$Parser;")) (progn (setq p (dex-check-cast "Landroid/content/res/XmlBlock$Parser;" %object-1)) t))) p 0)))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/res/Resources;" "assets"
              "Landroid/content/res/AssetManager;")
            "Landroid/content/res/AssetManager;"
            "retrieveAttributes"
            "(Landroid/content/res/XmlBlock$Parser;[I[I[I)Z"
            parser
            attrs
            (dex-iget-object a "Landroid/content/res/TypedArray;" "data" "[I")
            (dex-iget-object a "Landroid/content/res/TypedArray;" "indices" "[I"))
          (dex-iput-object a "Landroid/content/res/TypedArray;" "xml" "Landroid/content/res/XmlBlock$Parser;"
            parser)
          (return-from method a))))))
(defjava "Landroid/content/res/Resources;" "flushLayoutCache" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/content/res/Resources;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/content/res/Resources;" "CLEANER" "Ljava/lang/ref/Cleaner;"
      (dex-invoke-static "Ljava/lang/ref/Cleaner;" "create" "()Ljava/lang/ref/Cleaner;"))
    (dex-sput-object "Landroid/content/res/Resources;" "ALL" "Ljava/util/WeakHashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/WeakHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/WeakHashMap;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/content/res/Resources$NotFoundException;" :super "Ljava/lang/RuntimeException;"
  :access (:public :static)
  :source "android/content/res/Resources.java"
  :outer "Landroid/content/res/Resources;")
(defjava "Landroid/content/res/Resources$NotFoundException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "()V")))
(defjava "Landroid/content/res/Resources$NotFoundException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V" name)))
(defjava "Landroid/content/res/Resources$NotFoundException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Exception;)V"
  :ret :void
  :args ((name :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      name
      cause)))
(defjava-class "Landroid/content/res/Resources$Theme;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/content/res/Resources.java"
  :outer "Landroid/content/res/Resources;")
(defjava-field "Landroid/content/res/Resources$Theme;" "this$0" "Landroid/content/res/Resources;" :type
  :jobject :access
  (:final :synthetic))
(defjava-field "Landroid/content/res/Resources$Theme;" "handle" "J" :type :jlong :access (:private :final))
(defjava "Landroid/content/res/Resources$Theme;" "<init>"
  "(Landroid/content/res/Resources;Landroid/content/res/Resources;)V"
  :ret :void
  :args ((%outer :jobject) (owner :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/content/res/Resources$Theme;" "this$0" "Landroid/content/res/Resources;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/content/res/Resources$Theme;" "handle" "J"
      (dex-invoke-virtual
        (dex-iget-object
          (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0"
            "Landroid/content/res/Resources;")
          "Landroid/content/res/Resources;"
          "assets"
          "Landroid/content/res/AssetManager;")
        "Landroid/content/res/AssetManager;"
        "createTheme"
        "()J"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/content/res/Resources;" "CLEANER" "Ljava/lang/ref/Cleaner;")
      "Ljava/lang/ref/Cleaner;"
      "register"
      "(Ljava/lang/Object;Ljava/lang/Runnable;)Ljava/lang/ref/Cleaner$Cleanable;"
      this
      (let
        ((%new-1 (dex-new-instance "Landroid/content/res/Resources$Theme$Release;")))
        (dex-invoke-direct %new-1 "Landroid/content/res/Resources$Theme$Release;" "<init>"
          "(Landroid/content/res/AssetManager;J)V"
          (dex-iget-object
            (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0"
              "Landroid/content/res/Resources;")
            "Landroid/content/res/Resources;"
            "assets"
            "Landroid/content/res/AssetManager;")
          (dex-iget-wide this "Landroid/content/res/Resources$Theme;" "handle" "J"))
        %new-1))))
(defjava "Landroid/content/res/Resources$Theme;" "handle" "()J" :ret :jlong :args
  ()
  (block method
    (return-from method (dex-iget-wide this "Landroid/content/res/Resources$Theme;" "handle" "J"))))
(defjava "Landroid/content/res/Resources$Theme;" "applyStyle" "(IZ)V" :ret :void :args
  ((res-id :jint) (force :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0"
          "Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "assets"
        "Landroid/content/res/AssetManager;")
      "Landroid/content/res/AssetManager;"
      "applyStyle"
      "(JIZ)V"
      (dex-iget-wide this "Landroid/content/res/Resources$Theme;" "handle" "J")
      res-id
      force)))
(defjava "Landroid/content/res/Resources$Theme;" "setTo" "(Landroid/content/res/Resources$Theme;)V" :ret :void
  :args ((other :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0"
          "Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "assets"
        "Landroid/content/res/AssetManager;")
      "Landroid/content/res/AssetManager;"
      "copyTheme"
      "(JJ)V"
      (dex-iget-wide this "Landroid/content/res/Resources$Theme;" "handle" "J")
      (dex-iget-wide other "Landroid/content/res/Resources$Theme;" "handle" "J"))))
(defjava "Landroid/content/res/Resources$Theme;" "getResources" "()Landroid/content/res/Resources;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0" "Landroid/content/res/Resources;"))))
(defjava "Landroid/content/res/Resources$Theme;" "rebase" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((styles (dex-invoke-virtual (dex-iget-object (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0" "Landroid/content/res/Resources;") "Landroid/content/res/Resources;" "assets" "Landroid/content/res/AssetManager;") "Landroid/content/res/AssetManager;" "getThemeStyles" "(J)[I" (dex-iget-wide this "Landroid/content/res/Resources$Theme;" "handle" "J"))))
      (dex-invoke-virtual
        (dex-iget-object
          (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0"
            "Landroid/content/res/Resources;")
          "Landroid/content/res/Resources;"
          "assets"
          "Landroid/content/res/AssetManager;")
        "Landroid/content/res/AssetManager;"
        "clearTheme"
        "(J)V"
        (dex-iget-wide this "Landroid/content/res/Resources$Theme;" "handle" "J"))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless (and (dex-if-nez styles) (dex-if-lt i (dex-array-length styles))) (return-from break-1))
            (block continue-2
              (dex-invoke-virtual
                (dex-iget-object
                  (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0"
                    "Landroid/content/res/Resources;")
                  "Landroid/content/res/Resources;"
                  "assets"
                  "Landroid/content/res/AssetManager;")
                "Landroid/content/res/AssetManager;"
                "applyStyle"
                "(JIZ)V"
                (dex-iget-wide this "Landroid/content/res/Resources$Theme;" "handle" "J")
                (dex-aget styles i)
                (b2i (dex-if-nez (dex-aget styles (dex-add-int i 1))))))
            (setq i (dex-add-int i 2))))))))
(defjava "Landroid/content/res/Resources$Theme;" "rebase" "(Landroid/content/res/Resources$Theme;)V" :ret :void
  :args ((other :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/content/res/Resources$Theme;" "setTo"
      "(Landroid/content/res/Resources$Theme;)V"
      other)))
(defjava "Landroid/content/res/Resources$Theme;" "resolveAttribute" "(ILandroid/util/TypedValue;Z)Z" :ret
  :jboolean :args
  ((resid :jint) (out-value :jobject) (resolve-refs :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object
          (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0"
            "Landroid/content/res/Resources;")
          "Landroid/content/res/Resources;"
          "assets"
          "Landroid/content/res/AssetManager;")
        "Landroid/content/res/AssetManager;"
        "getThemeValue"
        "(JILandroid/util/TypedValue;Z)Z"
        (dex-iget-wide this "Landroid/content/res/Resources$Theme;" "handle" "J")
        resid
        out-value
        resolve-refs))))
(defjava "Landroid/content/res/Resources$Theme;" "obtainStyledAttributes"
  "([I)Landroid/content/res/TypedArray;"
  :ret :jobject
  :args ((attrs :jarray))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/Resources$Theme;" "obtainStyledAttributes"
        "(Landroid/util/AttributeSet;[III)Landroid/content/res/TypedArray;"
        0
        attrs
        0
        0))))
(defjava "Landroid/content/res/Resources$Theme;" "obtainStyledAttributes"
  "(I[I)Landroid/content/res/TypedArray;"
  :ret :jobject
  :args ((res-id :jint) (attrs :jarray))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/Resources$Theme;" "obtainStyledAttributes"
        "(Landroid/util/AttributeSet;[III)Landroid/content/res/TypedArray;"
        0
        attrs
        0
        res-id))))
(defjava "Landroid/content/res/Resources$Theme;" "obtainStyledAttributes"
  "(Landroid/util/AttributeSet;[III)Landroid/content/res/TypedArray;"
  :ret :jobject
  :args ((set :jobject) (attrs :jarray) (def-style-attr :jint) (def-style-res :jint))
  :access (:public)
  (let
    ((p 0))
    (block method
      (let
        ((a (dex-invoke-static "Landroid/content/res/TypedArray;" "obtain" "(Landroid/content/res/Resources;I)Landroid/content/res/TypedArray;" (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0" "Landroid/content/res/Resources;") (dex-array-length attrs))))
        (let
          ((parser (if (let ((%object-1 set)) (and (dex-if-nez (dex-instance-of %object-1 "Landroid/content/res/XmlBlock$Parser;")) (progn (setq p (dex-check-cast "Landroid/content/res/XmlBlock$Parser;" %object-1)) t))) p 0)))
          (dex-invoke-virtual
            (dex-iget-object
              (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0"
                "Landroid/content/res/Resources;")
              "Landroid/content/res/Resources;"
              "assets"
              "Landroid/content/res/AssetManager;")
            "Landroid/content/res/AssetManager;"
            "applyStyle"
            "(JLandroid/content/res/XmlBlock$Parser;II[I[I[I)V"
            (dex-iget-wide this "Landroid/content/res/Resources$Theme;" "handle" "J")
            parser
            def-style-attr
            def-style-res
            attrs
            (dex-iget-object a "Landroid/content/res/TypedArray;" "data" "[I")
            (dex-iget-object a "Landroid/content/res/TypedArray;" "indices" "[I"))
          (dex-iput-object a "Landroid/content/res/TypedArray;" "theme" "Landroid/content/res/Resources$Theme;"
            this)
          (dex-iput-object a "Landroid/content/res/TypedArray;" "xml" "Landroid/content/res/XmlBlock$Parser;"
            parser)
          (return-from method a))))))
(defjava "Landroid/content/res/Resources$Theme;" "resolveAttributes" "([I[I)Landroid/content/res/TypedArray;"
  :ret :jobject
  :args ((values :jarray) (attrs :jarray))
  :access (:public)
  (block method
    (let
      ((a (dex-invoke-static "Landroid/content/res/TypedArray;" "obtain" "(Landroid/content/res/Resources;I)Landroid/content/res/TypedArray;" (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0" "Landroid/content/res/Resources;") (dex-array-length attrs))))
      (dex-invoke-virtual
        (dex-iget-object
          (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0"
            "Landroid/content/res/Resources;")
          "Landroid/content/res/Resources;"
          "assets"
          "Landroid/content/res/AssetManager;")
        "Landroid/content/res/AssetManager;"
        "resolveAttrs"
        "(JII[I[I[I[I)Z"
        (dex-iget-wide this "Landroid/content/res/Resources$Theme;" "handle" "J")
        0
        0
        values
        attrs
        (dex-iget-object a "Landroid/content/res/TypedArray;" "data" "[I")
        (dex-iget-object a "Landroid/content/res/TypedArray;" "indices" "[I"))
      (dex-iput-object a "Landroid/content/res/TypedArray;" "theme" "Landroid/content/res/Resources$Theme;"
        this)
      (return-from method a))))
(defjava "Landroid/content/res/Resources$Theme;" "getDrawable" "(I)Landroid/graphics/drawable/Drawable;" :ret
  :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0"
          "Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "getDrawable"
        "(ILandroid/content/res/Resources$Theme;)Landroid/graphics/drawable/Drawable;"
        id
        this))))
(defjava "Landroid/content/res/Resources$Theme;" "getChangingConfigurations" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/res/Resources$Theme;" "getExplicitStyle" "(Landroid/util/AttributeSet;)I" :ret :jint
  :args ((set :jobject))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez set)
        (dex-invoke-interface set "Landroid/util/AttributeSet;" "getStyleAttribute" "()I")
        0))))
(defjava "Landroid/content/res/Resources$Theme;" "getAttributeResolutionStack" "(III)[I" :ret :jarray :args
  ((def-style-attr :jint) (def-style-res :jint) (explicit-style-res :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[I" 0))))
(defjava "Landroid/content/res/Resources$Theme;" "dump" "(ILjava/lang/String;Ljava/lang/String;)V" :ret :void
  :args ((priority :jint) (tag :jstring) (prefix :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/content/res/Resources$Theme;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((styles (dex-invoke-virtual (dex-iget-object (dex-iget-object this "Landroid/content/res/Resources$Theme;" "this$0" "Landroid/content/res/Resources;") "Landroid/content/res/Resources;" "assets" "Landroid/content/res/AssetManager;") "Landroid/content/res/AssetManager;" "getThemeStyles" "(J)[I" (dex-iget-wide this "Landroid/content/res/Resources$Theme;" "handle" "J"))))
      (let
        ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "(Ljava/lang/String;)V" (dex-const-string "Theme{")) %new-1)))
        (let*
          ((i 0))
          (block break-2
            (loop
              (unless (and (dex-if-nez styles) (dex-if-lt i (dex-array-length styles))) (return-from break-2))
              (block continue-3
                (dex-invoke-virtual
                  (dex-invoke-virtual
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (if (dex-if-gtz i) (dex-const-string ", ") (dex-const-string "")))
                    "Ljava/lang/StringBuilder;"
                    "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "0x"))
                  "Ljava/lang/StringBuilder;"
                  "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
                    (dex-aget styles i))))
              (setq i (dex-add-int i 2)))))
        (return-from method
          (dex-invoke-virtual
            (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 125)
            "Ljava/lang/StringBuilder;"
            "toString"
            "()Ljava/lang/String;"))))))
(defjava-class "Landroid/content/res/Resources$Theme$Release;" :super "Ljava/lang/Record;" :interfaces
  ("Ljava/lang/Runnable;")
  :access (:private :static :final)
  :source "android/content/res/Resources.java"
  :outer "Landroid/content/res/Resources$Theme;")
(defjava-field "Landroid/content/res/Resources$Theme$Release;" "assets" "Landroid/content/res/AssetManager;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/content/res/Resources$Theme$Release;" "handle" "J" :type :jlong :access
  (:private :final))
(defjava "Landroid/content/res/Resources$Theme$Release;" "<init>" "(Landroid/content/res/AssetManager;J)V" :ret
  :void :args
  ((assets :jobject) (handle :jlong))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Record;" "<init>" "()V")))
(defjava "Landroid/content/res/Resources$Theme$Release;" "run" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/content/res/Resources$Theme$Release;" "assets"
        "Landroid/content/res/AssetManager;")
      "Landroid/content/res/AssetManager;"
      "destroyTheme"
      "(J)V"
      (dex-iget-wide this "Landroid/content/res/Resources$Theme$Release;" "handle" "J"))))
(defjava-class "Landroid/content/res/TypedArray;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/AutoCloseable;")
  :access (:public)
  :source "android/content/res/TypedArray.java")
(defjava-field "Landroid/content/res/TypedArray;" "STYLE_NUM_ENTRIES" "I" :type :jint :access
  (:static :final)
  :value 7)
(defjava-field "Landroid/content/res/TypedArray;" "STYLE_TYPE" "I" :type :jint :access
  (:static :final)
  :value 0)
(defjava-field "Landroid/content/res/TypedArray;" "STYLE_DATA" "I" :type :jint :access
  (:static :final)
  :value 1)
(defjava-field "Landroid/content/res/TypedArray;" "STYLE_ASSET_COOKIE" "I" :type :jint :access
  (:static :final)
  :value 2)
(defjava-field "Landroid/content/res/TypedArray;" "STYLE_RESOURCE_ID" "I" :type :jint :access
  (:static :final)
  :value 3)
(defjava-field "Landroid/content/res/TypedArray;" "STYLE_CHANGING_CONFIGURATIONS" "I" :type :jint :access
  (:static :final)
  :value 4)
(defjava-field "Landroid/content/res/TypedArray;" "STYLE_DENSITY" "I" :type :jint :access
  (:static :final)
  :value 5)
(defjava-field "Landroid/content/res/TypedArray;" "STYLE_SOURCE_RESOURCE_ID" "I" :type :jint :access
  (:static :final)
  :value 6)
(defjava-field "Landroid/content/res/TypedArray;" "resources" "Landroid/content/res/Resources;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/content/res/TypedArray;" "data" "[I" :type :jarray :access (:final))
(defjava-field "Landroid/content/res/TypedArray;" "indices" "[I" :type :jarray :access (:final))
(defjava-field "Landroid/content/res/TypedArray;" "length" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/content/res/TypedArray;" "theme" "Landroid/content/res/Resources$Theme;" :type
  :jobject)
(defjava-field "Landroid/content/res/TypedArray;" "xml" "Landroid/content/res/XmlBlock$Parser;" :type :jobject)
(defjava-field "Landroid/content/res/TypedArray;" "recycled" "Z" :type :jboolean :access (:private))
(defjava "Landroid/content/res/TypedArray;" "<init>" "(Landroid/content/res/Resources;I)V" :ret :void :args
  ((resources :jobject) (length :jint))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/content/res/TypedArray;" "resources" "Landroid/content/res/Resources;"
      resources)
    (dex-iput this "Landroid/content/res/TypedArray;" "length" "I" length)
    (dex-iput-object this "Landroid/content/res/TypedArray;" "data" "[I"
      (dex-new-array "[I"
        (dex-mul-int length (dex-sget "Landroid/content/res/TypedArray;" "STYLE_NUM_ENTRIES" "I"))))
    (dex-iput-object this "Landroid/content/res/TypedArray;" "indices" "[I"
      (dex-new-array "[I" (dex-add-int length 1)))))
(defjava "Landroid/content/res/TypedArray;" "obtain"
  "(Landroid/content/res/Resources;I)Landroid/content/res/TypedArray;"
  :ret :jobject
  :args ((res :jobject) (length :jint))
  :access (:static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/res/TypedArray;")))
        (dex-invoke-direct %new-1 "Landroid/content/res/TypedArray;" "<init>"
          "(Landroid/content/res/Resources;I)V"
          res
          length)
        %new-1))))
(defjava "Landroid/content/res/TypedArray;" "at" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:private)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/content/res/TypedArray;" "recycled" "Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/RuntimeException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Cannot make calls to a recycled instance!"))
          %new-1)))
    (return-from method
      (dex-mul-int index (dex-sget "Landroid/content/res/TypedArray;" "STYLE_NUM_ENTRIES" "I")))))
(defjava "Landroid/content/res/TypedArray;" "length" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/content/res/TypedArray;" "length" "I"))))
(defjava "Landroid/content/res/TypedArray;" "getIndexCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-aget (dex-iget-object this "Landroid/content/res/TypedArray;" "indices" "[I") 0))))
(defjava "Landroid/content/res/TypedArray;" "getIndex" "(I)I" :ret :jint :args
  ((at :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget (dex-iget-object this "Landroid/content/res/TypedArray;" "indices" "[I") (dex-add-int 1 at)))))
(defjava "Landroid/content/res/TypedArray;" "getResources" "()Landroid/content/res/Resources;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/res/TypedArray;" "resources" "Landroid/content/res/Resources;"))))
(defjava "Landroid/content/res/TypedArray;" "getType" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget
        (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
        (dex-add-int
          (dex-invoke-direct this "Landroid/content/res/TypedArray;" "at" "(I)I" index)
          (dex-sget "Landroid/content/res/TypedArray;" "STYLE_TYPE" "I"))))))
(defjava "Landroid/content/res/TypedArray;" "hasValue" "(I)Z" :ret :jboolean :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-ne
          (dex-aget
            (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
            (dex-add-int
              (dex-invoke-direct this "Landroid/content/res/TypedArray;" "at" "(I)I" index)
              (dex-sget "Landroid/content/res/TypedArray;" "STYLE_TYPE" "I")))
          (dex-sget "Landroid/util/TypedValue;" "TYPE_NULL" "I"))))))
(defjava "Landroid/content/res/TypedArray;" "hasValueOrEmpty" "(I)Z" :ret :jboolean :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-direct this "Landroid/content/res/TypedArray;" "at" "(I)I" index)))
      (return-from method
        (b2i
          (or
            (dex-if-ne
              (dex-aget
                (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
                (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_TYPE" "I")))
              (dex-sget "Landroid/util/TypedValue;" "TYPE_NULL" "I"))
            (dex-if-eq
              (dex-aget
                (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
                (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_DATA" "I")))
              (dex-sget "Landroid/util/TypedValue;" "DATA_NULL_EMPTY" "I"))))))))
(defjava "Landroid/content/res/TypedArray;" "getChangingConfigurations" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (let
      ((c 0))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless
              (dex-if-lt i (dex-iget this "Landroid/content/res/TypedArray;" "length" "I"))
              (return-from break-1))
            (block continue-2
              (setq c
                (dex-or-int c
                  (dex-aget
                    (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
                    (dex-add-int
                      (dex-mul-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_NUM_ENTRIES" "I"))
                      (dex-sget "Landroid/content/res/TypedArray;" "STYLE_CHANGING_CONFIGURATIONS" "I"))))))
            (setq i (dex-add-int i 1)))))
      (return-from method c))))
(defjava "Landroid/content/res/TypedArray;" "getSourceResourceId" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (let
      ((r (dex-aget (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I") (dex-add-int (dex-invoke-direct this "Landroid/content/res/TypedArray;" "at" "(I)I" index) (dex-sget "Landroid/content/res/TypedArray;" "STYLE_SOURCE_RESOURCE_ID" "I")))))
      (return-from method (if (dex-if-nez r) r def)))))
(defjava "Landroid/content/res/TypedArray;" "value" "(ILandroid/util/TypedValue;)Z" :ret :jboolean :args
  ((index :jint) (out :jobject))
  :access (:private)
  (block method
    (let
      ((i (dex-invoke-direct this "Landroid/content/res/TypedArray;" "at" "(I)I" index)))
      (let
        ((type (dex-aget (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I") (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_TYPE" "I")))))
        (when (dex-if-eq type (dex-sget "Landroid/util/TypedValue;" "TYPE_NULL" "I")) (return-from method 0))
        (dex-iput out "Landroid/util/TypedValue;" "type" "I" type)
        (dex-iput out "Landroid/util/TypedValue;" "data" "I"
          (dex-aget
            (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
            (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_DATA" "I"))))
        (dex-iput out "Landroid/util/TypedValue;" "assetCookie" "I"
          (dex-aget
            (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
            (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_ASSET_COOKIE" "I"))))
        (dex-iput out "Landroid/util/TypedValue;" "resourceId" "I"
          (dex-aget
            (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
            (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_RESOURCE_ID" "I"))))
        (dex-iput out "Landroid/util/TypedValue;" "changingConfigurations" "I"
          (dex-aget
            (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
            (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_CHANGING_CONFIGURATIONS" "I"))))
        (dex-iput out "Landroid/util/TypedValue;" "density" "I"
          (dex-aget
            (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
            (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_DENSITY" "I"))))
        (dex-iput out "Landroid/util/TypedValue;" "sourceResourceId" "I"
          (dex-aget
            (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
            (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_SOURCE_RESOURCE_ID" "I"))))
        (dex-iput-object out "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;"
          (if
            (dex-if-eq type (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
            (dex-invoke-direct this "Landroid/content/res/TypedArray;" "string" "(II)Ljava/lang/CharSequence;"
              (dex-iget out "Landroid/util/TypedValue;" "assetCookie" "I")
              (dex-iget out "Landroid/util/TypedValue;" "data" "I"))
            0))
        (when
          (and
            (dex-if-eq type (dex-sget "Landroid/util/TypedValue;" "TYPE_REFERENCE" "I"))
            (dex-if-nez (dex-iget out "Landroid/util/TypedValue;" "data" "I")))
          (dex-try
            (let
              ((r (let ((%new-1 (dex-new-instance "Landroid/util/TypedValue;"))) (dex-invoke-direct %new-1 "Landroid/util/TypedValue;" "<init>" "()V") %new-1)))
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/content/res/TypedArray;" "resources"
                  "Landroid/content/res/Resources;")
                "Landroid/content/res/Resources;"
                "getValue"
                "(ILandroid/util/TypedValue;Z)V"
                (dex-iget out "Landroid/util/TypedValue;" "data" "I")
                r
                1)
              (dex-iput out "Landroid/util/TypedValue;" "type" "I"
                (dex-iget r "Landroid/util/TypedValue;" "type" "I"))
              (dex-iput out "Landroid/util/TypedValue;" "data" "I"
                (dex-iget r "Landroid/util/TypedValue;" "data" "I"))
              (dex-iput-object out "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;"
                (dex-iget-object r "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;"))
              (dex-iput out "Landroid/util/TypedValue;" "assetCookie" "I"
                (dex-iget r "Landroid/util/TypedValue;" "assetCookie" "I"))
              (dex-iput out "Landroid/util/TypedValue;" "density" "I"
                (dex-iget r "Landroid/util/TypedValue;" "density" "I")))
            (:catch ("Landroid/content/res/Resources$NotFoundException;") e)))
        (return-from method 1)))))
(defjava "Landroid/content/res/TypedArray;" "string" "(II)Ljava/lang/CharSequence;" :ret :jobject :args
  ((cookie :jint) (index :jint))
  :access (:private)
  (block method
    (when
      (dex-if-ltz cookie)
      (return-from method
        (if
          (dex-if-nez
            (dex-iget-object this "Landroid/content/res/TypedArray;" "xml"
              "Landroid/content/res/XmlBlock$Parser;"))
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/res/TypedArray;" "xml"
                "Landroid/content/res/XmlBlock$Parser;")
              "Landroid/content/res/XmlBlock$Parser;"
              "block"
              "()Landroid/content/res/XmlBlock;")
            "Landroid/content/res/XmlBlock;"
            "string"
            "(I)Ljava/lang/String;"
            index)
          0)))
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/res/TypedArray;" "resources"
            "Landroid/content/res/Resources;")
          "Landroid/content/res/Resources;"
          "getAssets"
          "()Landroid/content/res/AssetManager;")
        "Landroid/content/res/AssetManager;"
        "getPooledString"
        "(II)Ljava/lang/String;"
        cookie
        index))))
(defjava "Landroid/content/res/TypedArray;" "getValue" "(ILandroid/util/TypedValue;)Z" :ret :jboolean :args
  ((index :jint) (out :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/content/res/TypedArray;" "value" "(ILandroid/util/TypedValue;)Z" index
        out))))
(defjava "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((v (let ((%new-1 (dex-new-instance "Landroid/util/TypedValue;"))) (dex-invoke-direct %new-1 "Landroid/util/TypedValue;" "<init>" "()V") %new-1)))
      (return-from method
        (if
          (dex-if-nez
            (dex-invoke-direct this "Landroid/content/res/TypedArray;" "value" "(ILandroid/util/TypedValue;)Z"
              index
              v))
          v
          0)))))
(defjava "Landroid/content/res/TypedArray;" "getText" "(I)Ljava/lang/CharSequence;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (when (dex-if-eqz v) (return-from method 0))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
        (return-from method
          (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;")))
      (return-from method
        (dex-invoke-virtual v "Landroid/util/TypedValue;" "coerceToString" "()Ljava/lang/CharSequence;")))))
(defjava "Landroid/content/res/TypedArray;" "getString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((s (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "getText" "(I)Ljava/lang/CharSequence;" index)))
      (return-from method
        (if
          (dex-if-nez s)
          (dex-invoke-interface s "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;")
          0)))))
(defjava "Landroid/content/res/TypedArray;" "getNonResourceString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-direct this "Landroid/content/res/TypedArray;" "at" "(I)I" index)))
      (return-from method
        (if
          (and
            (dex-if-eq
              (dex-aget
                (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
                (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_TYPE" "I")))
              (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
            (dex-if-ltz
              (dex-aget
                (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
                (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_ASSET_COOKIE" "I")))))
          (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "getString" "(I)Ljava/lang/String;" index)
          0)))))
(defjava "Landroid/content/res/TypedArray;" "getNonConfigurationString" "(II)Ljava/lang/String;" :ret :jstring
  :args ((index :jint) (allowed-changing-configs :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "getString" "(I)Ljava/lang/String;" index))))
(defjava "Landroid/content/res/TypedArray;" "getBoolean" "(IZ)Z" :ret :jboolean :args
  ((index :jint) (def :jboolean))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (when (dex-if-eqz v) (return-from method def))
      (when
        (and
          (dex-if-ge
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_INT" "I"))
          (dex-if-le
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_INT" "I")))
        (return-from method (b2i (dex-if-nez (dex-iget v "Landroid/util/TypedValue;" "data" "I")))))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
        (return-from method
          (dex-invoke-static "Ljava/lang/Boolean;" "parseBoolean" "(Ljava/lang/String;)Z"
            (dex-invoke-static "Ljava/lang/String;" "valueOf" "(Ljava/lang/Object;)Ljava/lang/String;"
              (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;")))))
      (return-from method def))))
(defjava "Landroid/content/res/TypedArray;" "getInt" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (when (dex-if-eqz v) (return-from method def))
      (when
        (and
          (dex-if-ge
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_INT" "I"))
          (dex-if-le
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_INT" "I")))
        (return-from method (dex-iget v "Landroid/util/TypedValue;" "data" "I")))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
        (dex-try
          (return-from method
            (dex-invoke-virtual
              (dex-invoke-static "Ljava/lang/Integer;" "decode" "(Ljava/lang/String;)Ljava/lang/Integer;"
                (dex-invoke-static "Ljava/lang/String;" "valueOf" "(Ljava/lang/Object;)Ljava/lang/String;"
                  (dex-iget-object v "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;")))
              "Ljava/lang/Integer;"
              "intValue"
              "()I"))
          (:catch ("Ljava/lang/NumberFormatException;") e (return-from method def))))
      (return-from method def))))
(defjava "Landroid/content/res/TypedArray;" "getInteger" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "getInt" "(II)I" index def))))
(defjava "Landroid/content/res/TypedArray;" "getFloat" "(IF)F" :ret :jfloat :args
  ((index :jint) (def :jfloat))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (when (dex-if-eqz v) (return-from method def))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_FLOAT" "I"))
        (return-from method (dex-invoke-virtual v "Landroid/util/TypedValue;" "getFloat" "()F")))
      (when
        (and
          (dex-if-ge
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_INT" "I"))
          (dex-if-le
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_INT" "I")))
        (return-from method (dex-int-to-float (dex-iget v "Landroid/util/TypedValue;" "data" "I"))))
      (return-from method def))))
(defjava "Landroid/content/res/TypedArray;" "getColor" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (when (dex-if-eqz v) (return-from method def))
      (when
        (and
          (dex-if-ge
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_INT" "I"))
          (dex-if-le
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_INT" "I")))
        (return-from method (dex-iget v "Landroid/util/TypedValue;" "data" "I")))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
        (return-from method
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/content/res/TypedArray;" "resources"
                "Landroid/content/res/Resources;")
              "Landroid/content/res/Resources;"
              "loadColorStateList"
              "(Landroid/util/TypedValue;ILandroid/content/res/Resources$Theme;)Landroid/content/res/ColorStateList;"
              v
              (dex-iget v "Landroid/util/TypedValue;" "resourceId" "I")
              (dex-iget-object this "Landroid/content/res/TypedArray;" "theme"
                "Landroid/content/res/Resources$Theme;"))
            "Landroid/content/res/ColorStateList;"
            "getDefaultColor"
            "()I")))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_ATTRIBUTE" "I"))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/UnsupportedOperationException;" "<init>"
              "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Failed to resolve attribute at index "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  index)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string ": "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  v)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method def))))
(defjava "Landroid/content/res/TypedArray;" "getColorStateList" "(I)Landroid/content/res/ColorStateList;" :ret
  :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (when (dex-if-eqz v) (return-from method 0))
      (return-from method
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/res/TypedArray;" "resources"
            "Landroid/content/res/Resources;")
          "Landroid/content/res/Resources;"
          "loadColorStateList"
          "(Landroid/util/TypedValue;ILandroid/content/res/Resources$Theme;)Landroid/content/res/ColorStateList;"
          v
          (dex-iget v "Landroid/util/TypedValue;" "resourceId" "I")
          (dex-iget-object this "Landroid/content/res/TypedArray;" "theme"
            "Landroid/content/res/Resources$Theme;"))))))
(defjava "Landroid/content/res/TypedArray;" "getDimension" "(IF)F" :ret :jfloat :args
  ((index :jint) (def :jfloat))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (when (dex-if-eqz v) (return-from method def))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_DIMENSION" "I"))
        (return-from method
          (dex-invoke-static "Landroid/util/TypedValue;" "complexToDimension"
            "(ILandroid/util/DisplayMetrics;)F"
            (dex-iget v "Landroid/util/TypedValue;" "data" "I")
            (dex-invoke-direct this "Landroid/content/res/TypedArray;" "metrics"
              "()Landroid/util/DisplayMetrics;"))))
      (return-from method def))))
(defjava "Landroid/content/res/TypedArray;" "getDimensionPixelOffset" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (when (dex-if-eqz v) (return-from method def))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_DIMENSION" "I"))
        (return-from method
          (dex-invoke-static "Landroid/util/TypedValue;" "complexToDimensionPixelOffset"
            "(ILandroid/util/DisplayMetrics;)I"
            (dex-iget v "Landroid/util/TypedValue;" "data" "I")
            (dex-invoke-direct this "Landroid/content/res/TypedArray;" "metrics"
              "()Landroid/util/DisplayMetrics;"))))
      (return-from method def))))
(defjava "Landroid/content/res/TypedArray;" "getDimensionPixelSize" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (when (dex-if-eqz v) (return-from method def))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_DIMENSION" "I"))
        (return-from method
          (dex-invoke-static "Landroid/util/TypedValue;" "complexToDimensionPixelSize"
            "(ILandroid/util/DisplayMetrics;)I"
            (dex-iget v "Landroid/util/TypedValue;" "data" "I")
            (dex-invoke-direct this "Landroid/content/res/TypedArray;" "metrics"
              "()Landroid/util/DisplayMetrics;"))))
      (return-from method def))))
(defjava "Landroid/content/res/TypedArray;" "getLayoutDimension" "(ILjava/lang/String;)I" :ret :jint :args
  ((index :jint) (name :jstring))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (when
        (dex-if-eqz v)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/UnsupportedOperationException;" "<init>"
              "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "getPositionDescription"
                    "()Ljava/lang/String;"))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string ": You must supply a "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  name)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string " attribute."))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "getLayoutDimension" "(II)I" index 0)))))
(defjava "Landroid/content/res/TypedArray;" "getLayoutDimension" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (when (dex-if-eqz v) (return-from method def))
      (when
        (and
          (dex-if-ge
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_INT" "I"))
          (dex-if-le
            (dex-iget v "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_INT" "I")))
        (return-from method (dex-iget v "Landroid/util/TypedValue;" "data" "I")))
      (when
        (dex-if-eq
          (dex-iget v "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_DIMENSION" "I"))
        (return-from method
          (dex-invoke-static "Landroid/util/TypedValue;" "complexToDimensionPixelSize"
            "(ILandroid/util/DisplayMetrics;)I"
            (dex-iget v "Landroid/util/TypedValue;" "data" "I")
            (dex-invoke-direct this "Landroid/content/res/TypedArray;" "metrics"
              "()Landroid/util/DisplayMetrics;"))))
      (return-from method def))))
(defjava "Landroid/content/res/TypedArray;" "getFraction" "(IIIF)F" :ret :jfloat :args
  ((index :jint) (base :jint) (pbase :jint) (def :jfloat))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
      (return-from method
        (if
          (and
            (dex-if-nez v)
            (dex-if-eq
              (dex-iget v "Landroid/util/TypedValue;" "type" "I")
              (dex-sget "Landroid/util/TypedValue;" "TYPE_FRACTION" "I")))
          (dex-invoke-static "Landroid/util/TypedValue;" "complexToFraction" "(IFF)F"
            (dex-iget v "Landroid/util/TypedValue;" "data" "I")
            (dex-int-to-float base)
            (dex-int-to-float pbase))
          def)))))
(defjava "Landroid/content/res/TypedArray;" "getResourceId" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-direct this "Landroid/content/res/TypedArray;" "at" "(I)I" index)))
      (when
        (dex-if-eq
          (dex-aget
            (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
            (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_TYPE" "I")))
          (dex-sget "Landroid/util/TypedValue;" "TYPE_NULL" "I"))
        (return-from method def))
      (let
        ((r (dex-aget (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I") (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_RESOURCE_ID" "I")))))
        (when (dex-if-nez r) (return-from method r))
        (return-from method
          (if
            (dex-if-eq
              (dex-aget
                (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
                (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_TYPE" "I")))
              (dex-sget "Landroid/util/TypedValue;" "TYPE_REFERENCE" "I"))
            (dex-aget
              (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
              (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_DATA" "I")))
            def))))))
(defjava "Landroid/content/res/TypedArray;" "getThemeAttributeId" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-direct this "Landroid/content/res/TypedArray;" "at" "(I)I" index)))
      (return-from method
        (if
          (dex-if-eq
            (dex-aget
              (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
              (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_TYPE" "I")))
            (dex-sget "Landroid/util/TypedValue;" "TYPE_ATTRIBUTE" "I"))
          (dex-aget
            (dex-iget-object this "Landroid/content/res/TypedArray;" "data" "[I")
            (dex-add-int i (dex-sget "Landroid/content/res/TypedArray;" "STYLE_DATA" "I")))
          def)))))
(defjava "Landroid/content/res/TypedArray;" "getDrawable" "(I)Landroid/graphics/drawable/Drawable;" :ret
  :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((id (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "getResourceId" "(II)I" index 0)))
      (when
        (dex-if-nez id)
        (return-from method
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/res/TypedArray;" "resources"
              "Landroid/content/res/Resources;")
            "Landroid/content/res/Resources;"
            "getDrawable"
            "(ILandroid/content/res/Resources$Theme;)Landroid/graphics/drawable/Drawable;"
            id
            (dex-iget-object this "Landroid/content/res/TypedArray;" "theme"
              "Landroid/content/res/Resources$Theme;"))))
      (let
        ((v (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "peekValue" "(I)Landroid/util/TypedValue;" index)))
        (when
          (and
            (and
              (dex-if-nez v)
              (dex-if-ge
                (dex-iget v "Landroid/util/TypedValue;" "type" "I")
                (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_COLOR_INT" "I")))
            (dex-if-le
              (dex-iget v "Landroid/util/TypedValue;" "type" "I")
              (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_COLOR_INT" "I")))
          (return-from method
            (let
              ((%new-1 (dex-new-instance "Landroid/graphics/drawable/ColorDrawable;")))
              (dex-invoke-direct %new-1 "Landroid/graphics/drawable/ColorDrawable;" "<init>" "(I)V"
                (dex-iget v "Landroid/util/TypedValue;" "data" "I"))
              %new-1)))
        (return-from method 0)))))
(defjava "Landroid/content/res/TypedArray;" "getFont" "(I)Landroid/graphics/Typeface;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "hasValue" "(I)Z" index))
        (dex-sget-object "Landroid/graphics/Typeface;" "DEFAULT" "Landroid/graphics/Typeface;")
        0))))
(defjava "Landroid/content/res/TypedArray;" "getTextArray" "(I)[Ljava/lang/CharSequence;" :ret :jarray :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((id (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "getResourceId" "(II)I" index 0)))
      (return-from method
        (if
          (dex-if-nez id)
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/content/res/TypedArray;" "resources"
              "Landroid/content/res/Resources;")
            "Landroid/content/res/Resources;"
            "getTextArray"
            "(I)[Ljava/lang/CharSequence;"
            id)
          0)))))
(defjava "Landroid/content/res/TypedArray;" "metrics" "()Landroid/util/DisplayMetrics;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/res/TypedArray;" "resources" "Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "getDisplayMetrics"
        "()Landroid/util/DisplayMetrics;"))))
(defjava "Landroid/content/res/TypedArray;" "getPositionDescription" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/content/res/TypedArray;" "xml"
            "Landroid/content/res/XmlBlock$Parser;"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/content/res/TypedArray;" "xml"
            "Landroid/content/res/XmlBlock$Parser;")
          "Landroid/content/res/XmlBlock$Parser;"
          "getPositionDescription"
          "()Ljava/lang/String;")
        (dex-const-string "<internal>")))))
(defjava "Landroid/content/res/TypedArray;" "recycle" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/content/res/TypedArray;" "recycled" "Z" 1)))
(defjava "Landroid/content/res/TypedArray;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/content/res/TypedArray;" "recycle" "()V")))
(defjava "Landroid/content/res/TypedArray;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "TypedArray{length="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/content/res/TypedArray;" "length" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " values="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-aget (dex-iget-object this "Landroid/content/res/TypedArray;" "indices" "[I") 0))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/content/res/XmlBlock;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/AutoCloseable;")
  :access (:public :final)
  :source "android/content/res/XmlBlock.java")
(defjava-field "Landroid/content/res/XmlBlock;" "handle" "J" :type :jlong :access (:private))
(defjava-field "Landroid/content/res/XmlBlock;" "strings" "[Ljava/lang/String;" :type :jarray :access
  (:private :final))
(defjava "Landroid/content/res/XmlBlock;" "<init>" "([B)V" :ret :void :args
  ((data :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/content/res/XmlBlock;" "handle" "J"
      (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeCreate" "([B)J" data))
    (when
      (dex-if-eqz
        (dex-cmp-long (dex-iget-wide this "Landroid/content/res/XmlBlock;" "handle" "J") (dex-int-to-long 0)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "not compiled XML"))
          %new-1)))
    (dex-iput-object this "Landroid/content/res/XmlBlock;" "strings" "[Ljava/lang/String;"
      (dex-new-array "[Ljava/lang/String;"
        (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeStringCount" "(J)I"
          (dex-iget-wide this "Landroid/content/res/XmlBlock;" "handle" "J"))))))
(defjava "Landroid/content/res/XmlBlock;" "string" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-ltz index)
        (dex-if-ge index
          (dex-array-length
            (dex-iget-object this "Landroid/content/res/XmlBlock;" "strings" "[Ljava/lang/String;"))))
      (return-from method 0))
    (let
      ((s (dex-aget-object (dex-iget-object this "Landroid/content/res/XmlBlock;" "strings" "[Ljava/lang/String;") index)))
      (when
        (dex-if-eqz s)
        (let*
          ((%array-1 (dex-iget-object this "Landroid/content/res/XmlBlock;" "strings" "[Ljava/lang/String;"))
            (%index-2 index))
          (dex-aput-object %array-1 %index-2
            (setq s
              (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetString" "(JI)Ljava/lang/String;"
                (dex-iget-wide this "Landroid/content/res/XmlBlock;" "handle" "J")
                index)))))
      (return-from method s))))
(defjava "Landroid/content/res/XmlBlock;" "newParser" "()Landroid/content/res/XmlResourceParser;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/res/XmlBlock$Parser;")))
        (dex-invoke-direct %new-1 "Landroid/content/res/XmlBlock$Parser;" "<init>"
          "(Landroid/content/res/XmlBlock;Landroid/content/res/XmlBlock;)V"
          this
          this)
        %new-1))))
(defjava "Landroid/content/res/XmlBlock;" "close" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-nez
        (dex-cmp-long (dex-iget-wide this "Landroid/content/res/XmlBlock;" "handle" "J") (dex-int-to-long 0)))
      (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeDestroy" "(J)V"
        (dex-iget-wide this "Landroid/content/res/XmlBlock;" "handle" "J")))
    (dex-iput-wide this "Landroid/content/res/XmlBlock;" "handle" "J" (dex-int-to-long 0))))
(defjava "Landroid/content/res/XmlBlock;" "coerce" "(II)Ljava/lang/String;" :ret :jstring :args
  ((type :jint) (data :jint))
  :access (:static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/TypedValue;" "coerceToString" "(II)Ljava/lang/String;" type data))))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeCreate" "([B)J" :ret :jlong :args
  ((data :jarray))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeStringCount" "(J)I" :ret :jint :args
  ((block :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetString" "(JI)Ljava/lang/String;" :ret :jstring :args
  ((block :jlong) (index :jint))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeDestroy" "(J)V" :ret :void :args
  ((block :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeCreateParseState" "(J)J" :ret :jlong :args
  ((block :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeDestroyParseState" "(J)V" :ret :void :args
  ((state :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeNext" "(J)I" :ret :jint :args
  ((state :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetDepth" "(J)I" :ret :jint :args
  ((state :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetLineNumber" "(J)I" :ret :jint :args
  ((state :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetNamespace" "(J)I" :ret :jint :args
  ((state :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetName" "(J)I" :ret :jint :args
  ((state :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetText" "(J)I" :ret :jint :args
  ((state :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetAttributeCount" "(J)I" :ret :jint :args
  ((state :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetAttributeNamespace" "(JI)I" :ret :jint :args
  ((state :jlong) (index :jint))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetAttributeName" "(JI)I" :ret :jint :args
  ((state :jlong) (index :jint))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetAttributeResource" "(JI)I" :ret :jint :args
  ((state :jlong) (index :jint))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetAttributeDataType" "(JI)I" :ret :jint :args
  ((state :jlong) (index :jint))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetAttributeData" "(JI)I" :ret :jint :args
  ((state :jlong) (index :jint))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetAttributeStringValue" "(JI)I" :ret :jint :args
  ((state :jlong) (index :jint))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetAttributeIndex"
  "(JLjava/lang/String;Ljava/lang/String;)I"
  :ret :jint
  :args ((state :jlong) (namespace :jstring) (name :jstring))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetIdAttribute" "(J)I" :ret :jint :args
  ((state :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetClassAttribute" "(J)I" :ret :jint :args
  ((state :jlong))
  :access (:private :static :native))
(defjava-todo "Landroid/content/res/XmlBlock;" "nativeGetStyleAttribute" "(J)I" :ret :jint :args
  ((state :jlong))
  :access (:private :static :native))
(defjava-class "Landroid/content/res/XmlBlock$Parser;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/content/res/XmlResourceParser;")
  :access (:public :final)
  :source "android/content/res/XmlBlock.java"
  :outer "Landroid/content/res/XmlBlock;")
(defjava-field "Landroid/content/res/XmlBlock$Parser;" "this$0" "Landroid/content/res/XmlBlock;" :type :jobject
  :access (:final :synthetic))
(defjava-field "Landroid/content/res/XmlBlock$Parser;" "block" "Landroid/content/res/XmlBlock;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/content/res/XmlBlock$Parser;" "state" "J" :type :jlong :access (:private))
(defjava-field "Landroid/content/res/XmlBlock$Parser;" "event" "I" :type :jint :access (:private))
(defjava "Landroid/content/res/XmlBlock$Parser;" "state" "()J" :ret :jlong :args
  ()
  (block method (return-from method (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J"))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "block" "()Landroid/content/res/XmlBlock;" :ret :jobject :args
  ()
  (block method
    (return-from method
      (dex-iget-object this "Landroid/content/res/XmlBlock$Parser;" "block" "Landroid/content/res/XmlBlock;"))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "<init>"
  "(Landroid/content/res/XmlBlock;Landroid/content/res/XmlBlock;)V"
  :ret :void
  :args ((%outer :jobject) (block :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/content/res/XmlBlock$Parser;" "this$0" "Landroid/content/res/XmlBlock;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/content/res/XmlBlock$Parser;" "event" "I"
      (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_DOCUMENT" "I"))
    (dex-iput-object this "Landroid/content/res/XmlBlock$Parser;" "block" "Landroid/content/res/XmlBlock;"
      block)
    (dex-iput-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J"
      (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeCreateParseState" "(J)J"
        (dex-iget-wide block "Landroid/content/res/XmlBlock;" "handle" "J")))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "setFeature" "(Ljava/lang/String;Z)V" :ret :void :args
  ((name :jstring) (value :jboolean))
  :access (:public)
  (block method
    (when
      (and
        (dex-if-nez
          (dex-invoke-virtual
            (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_PROCESS_NAMESPACES" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "equals"
            "(Ljava/lang/Object;)Z"
            name))
        (dex-if-nez value))
      (return-from method))
    (when
      (and
        (dex-if-nez
          (dex-invoke-virtual
            (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_REPORT_NAMESPACE_ATTRIBUTES"
              "Ljava/lang/String;")
            "Ljava/lang/String;"
            "equals"
            "(Ljava/lang/Object;)Z"
            name))
        (dex-if-nez value))
      (return-from method))
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
        (dex-invoke-direct %new-2 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "unsupported feature: "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              name)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getFeature" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (or
          (dex-if-nez
            (dex-invoke-virtual
              (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_PROCESS_NAMESPACES"
                "Ljava/lang/String;")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              name))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_REPORT_NAMESPACE_ATTRIBUTES"
                "Ljava/lang/String;")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              name)))))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "setProperty" "(Ljava/lang/String;Ljava/lang/Object;)V" :ret
  :void :args
  ((name :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
        (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "setProperty() not supported"))
        %new-1))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getProperty" "(Ljava/lang/String;)Ljava/lang/Object;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/res/XmlBlock$Parser;" "setInput" "(Ljava/io/Reader;)V" :ret :void :args
  ((in :jobject))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
        (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "setInput() not supported"))
        %new-1))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "setInput" "(Ljava/io/InputStream;Ljava/lang/String;)V" :ret
  :void :args
  ((in :jobject) (encoding :jstring))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
        (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "setInput() not supported"))
        %new-1))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "defineEntityReplacementText"
  "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((name :jstring) (text :jstring))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
        (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "defineEntityReplacementText() not supported"))
        %new-1))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getNamespacePrefix" "(I)Ljava/lang/String;" :ret :jstring
  :args ((pos :jint))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getInputEncoding" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getNamespace" "(Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((prefix :jstring))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getNamespaceCount" "(I)I" :ret :jint :args
  ((depth :jint))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getPositionDescription" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "Binary XML file line #"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getLineNumber" "()I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getNamespaceUri" "(I)Ljava/lang/String;" :ret :jstring :args
  ((pos :jint))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getColumnNumber" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method -1)))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getDepth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetDepth" "(J)I"
        (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getText" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/res/XmlBlock$Parser;" "block" "Landroid/content/res/XmlBlock;")
        "Landroid/content/res/XmlBlock;"
        "string"
        "(I)Ljava/lang/String;"
        (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetText" "(J)I"
          (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J"))))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getLineNumber" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetLineNumber" "(J)I"
        (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getEventType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/content/res/XmlBlock$Parser;" "event" "I"))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "isWhitespace" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((text (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getText" "()Ljava/lang/String;")))
      (return-from method
        (b2i
          (or (dex-if-eqz text) (dex-if-nez (dex-invoke-virtual text "Ljava/lang/String;" "isBlank" "()Z"))))))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getPrefix" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getTextCharacters" "([I)[C" :ret :jarray :args
  ((holder :jarray))
  :access (:public)
  (block method
    (let
      ((text (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getText" "()Ljava/lang/String;")))
      (when (dex-if-eqz text) (return-from method 0))
      (let* ((%array-1 holder) (%index-2 0)) (dex-aput %array-1 %index-2 0))
      (let*
        ((%array-3 holder) (%index-4 1))
        (dex-aput %array-3 %index-4 (dex-invoke-virtual text "Ljava/lang/String;" "length" "()I")))
      (return-from method (dex-invoke-virtual text "Ljava/lang/String;" "toCharArray" "()[C")))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getNamespace" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((ns (dex-invoke-virtual (dex-iget-object this "Landroid/content/res/XmlBlock$Parser;" "block" "Landroid/content/res/XmlBlock;") "Landroid/content/res/XmlBlock;" "string" "(I)Ljava/lang/String;" (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetNamespace" "(J)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")))))
      (return-from method (if (dex-if-nez ns) ns (dex-const-string ""))))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/res/XmlBlock$Parser;" "block" "Landroid/content/res/XmlBlock;")
        "Landroid/content/res/XmlBlock;"
        "string"
        "(I)Ljava/lang/String;"
        (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetName" "(J)I"
          (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J"))))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeNamespace" "(I)Ljava/lang/String;" :ret :jstring
  :args ((index :jint))
  :access (:public)
  (block method
    (let
      ((ns (dex-invoke-virtual (dex-iget-object this "Landroid/content/res/XmlBlock$Parser;" "block" "Landroid/content/res/XmlBlock;") "Landroid/content/res/XmlBlock;" "string" "(I)Ljava/lang/String;" (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeNamespace" "(JI)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") index))))
      (return-from method (if (dex-if-nez ns) ns (dex-const-string ""))))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/content/res/XmlBlock$Parser;" "block" "Landroid/content/res/XmlBlock;")
        "Landroid/content/res/XmlBlock;"
        "string"
        "(I)Ljava/lang/String;"
        (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeName" "(JI)I"
          (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
          index)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributePrefix" "(I)Ljava/lang/String;" :ret :jstring
  :args ((index :jint))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "isEmptyElementTag" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eq
          (dex-iget this "Landroid/content/res/XmlBlock$Parser;" "event" "I")
          (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
        (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeCount" "(J)I"
          (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J"))
        -1))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeValue" "(I)Ljava/lang/String;" :ret :jstring
  :args ((index :jint))
  :access (:public)
  (block method
    (let
      ((raw (dex-invoke-virtual (dex-iget-object this "Landroid/content/res/XmlBlock$Parser;" "block" "Landroid/content/res/XmlBlock;") "Landroid/content/res/XmlBlock;" "string" "(I)Ljava/lang/String;" (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeStringValue" "(JI)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") index))))
      (when (dex-if-nez raw) (return-from method raw))
      (return-from method
        (dex-invoke-static "Landroid/content/res/XmlBlock;" "coerce" "(II)Ljava/lang/String;"
          (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeDataType" "(JI)I"
            (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
            index)
          (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeData" "(JI)I"
            (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
            index))))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeType" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method (return-from method (dex-const-string "CDATA"))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "isAttributeDefault" "(I)Z" :ret :jboolean :args
  ((index :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/content/res/XmlBlock$Parser;" "nextToken" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "next" "()I"))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeValue"
  "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((namespace :jstring) (name :jstring))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeIndex" "(JLjava/lang/String;Ljava/lang/String;)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") namespace name)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeValue"
            "(I)Ljava/lang/String;"
            i)
          0)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "next" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-eqz
        (dex-cmp-long
          (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
          (dex-int-to-long 0)))
      (return-from method (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I")))
    (dex-iput this "Landroid/content/res/XmlBlock$Parser;" "event" "I"
      (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeNext" "(J)I"
        (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")))
    (return-from method (dex-iget this "Landroid/content/res/XmlBlock$Parser;" "event" "I"))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "require" "(ILjava/lang/String;Ljava/lang/String;)V" :ret
  :void :args
  ((type :jint) (namespace :jstring) (name :jstring))
  :access (:public)
  (block method
    (when
      (or
        (or
          (dex-if-ne type (dex-iget this "Landroid/content/res/XmlBlock$Parser;" "event" "I"))
          (and
            (dex-if-nez namespace)
            (not
              (dex-if-nez
                (dex-invoke-virtual namespace "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                  (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getNamespace"
                    "()Ljava/lang/String;"))))))
        (and
          (dex-if-nez name)
          (not
            (dex-if-nez
              (dex-invoke-virtual name "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getName"
                  "()Ljava/lang/String;"))))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
          (dex-invoke-direct %new-2 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "expected "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-aget-object
                  (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "TYPES" "[Ljava/lang/String;")
                  type))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getPositionDescription"
                  "()Ljava/lang/String;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "nextText" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/content/res/XmlBlock$Parser;" "event" "I")
        (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
          (dex-invoke-direct %new-2 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getPositionDescription"
                  "()Ljava/lang/String;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ": parser must be on START_TAG"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (let
      ((e (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "next" "()I")))
      (when
        (dex-if-eq e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "TEXT" "I"))
        (let
          ((result (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getText" "()Ljava/lang/String;")))
          (when
            (dex-if-ne
              (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "next" "()I")
              (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I"))
            (dex-throw
              (let
                ((%new-4 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
                (dex-invoke-direct %new-4 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
                  "(Ljava/lang/String;)V"
                  (let
                    ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getPositionDescription"
                        "()Ljava/lang/String;"))
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string ": text must be followed by END_TAG"))
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;")))
                %new-4)))
          (return-from method result)))
      (when
        (dex-if-eq e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I"))
        (return-from method (dex-const-string "")))
      (dex-throw
        (let
          ((%new-6 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
          (dex-invoke-direct %new-6 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-5 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-5 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getPositionDescription"
                  "()Ljava/lang/String;"))
              (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ": parser must be on START_TAG or TEXT"))
              (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-6)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "nextTag" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (let
      ((e (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "next" "()I")))
      (when
        (and
          (dex-if-eq e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "TEXT" "I"))
          (dex-if-nez (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "isWhitespace" "()Z")))
        (setq e (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "next" "()I")))
      (when
        (and
          (dex-if-ne e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
          (dex-if-ne e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I")))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
            (dex-invoke-direct %new-2 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
              "(Ljava/lang/String;Lorg/xmlpull/v1/XmlPullParser;Ljava/lang/Throwable;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getPositionDescription"
                    "()Ljava/lang/String;"))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string ": expected start or end tag"))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
              this
              0)
            %new-2)))
      (return-from method e))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeNameResource" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeResource" "(JI)I"
        (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
        index))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeListValue"
  "(Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;I)I"
  :ret :jint
  :args ((namespace :jstring) (attribute :jstring) (options :jarray) (def :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeIndex" "(JLjava/lang/String;Ljava/lang/String;)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") namespace attribute)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeListValue"
            "(I[Ljava/lang/String;I)I"
            i
            options
            def)
          def)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeBooleanValue"
  "(Ljava/lang/String;Ljava/lang/String;Z)Z"
  :ret :jboolean
  :args ((namespace :jstring) (attribute :jstring) (def :jboolean))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeIndex" "(JLjava/lang/String;Ljava/lang/String;)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") namespace attribute)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeBooleanValue" "(IZ)Z" i
            def)
          def)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeResourceValue"
  "(Ljava/lang/String;Ljava/lang/String;I)I"
  :ret :jint
  :args ((namespace :jstring) (attribute :jstring) (def :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeIndex" "(JLjava/lang/String;Ljava/lang/String;)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") namespace attribute)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeResourceValue" "(II)I"
            i
            def)
          def)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeIntValue"
  "(Ljava/lang/String;Ljava/lang/String;I)I"
  :ret :jint
  :args ((namespace :jstring) (attribute :jstring) (def :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeIndex" "(JLjava/lang/String;Ljava/lang/String;)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") namespace attribute)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeIntValue" "(II)I" i def)
          def)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeUnsignedIntValue"
  "(Ljava/lang/String;Ljava/lang/String;I)I"
  :ret :jint
  :args ((namespace :jstring) (attribute :jstring) (def :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeIndex" "(JLjava/lang/String;Ljava/lang/String;)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") namespace attribute)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeUnsignedIntValue"
            "(II)I"
            i
            def)
          def)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeFloatValue"
  "(Ljava/lang/String;Ljava/lang/String;F)F"
  :ret :jfloat
  :args ((namespace :jstring) (attribute :jstring) (def :jfloat))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeIndex" "(JLjava/lang/String;Ljava/lang/String;)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") namespace attribute)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeFloatValue" "(IF)F" i
            def)
          def)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeListValue" "(I[Ljava/lang/String;I)I" :ret :jint
  :args ((index :jint) (options :jarray) (def :jint))
  :access (:public)
  (block method
    (let
      ((type (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeDataType" "(JI)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") index)))
      (let
        ((data (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeData" "(JI)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") index)))
        (when
          (dex-if-eq type 3)
          (let
            ((value (dex-invoke-virtual (dex-iget-object this "Landroid/content/res/XmlBlock$Parser;" "block" "Landroid/content/res/XmlBlock;") "Landroid/content/res/XmlBlock;" "string" "(I)Ljava/lang/String;" (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeStringValue" "(JI)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") index))))
            (let*
              ((i 0))
              (block break-1
                (loop
                  (unless
                    (and (dex-if-nez options) (dex-if-lt i (dex-array-length options)))
                    (return-from break-1))
                  (block continue-2
                    (when
                      (dex-if-nez
                        (dex-invoke-virtual
                          (dex-aget-object options i)
                          "Ljava/lang/String;"
                          "equals"
                          "(Ljava/lang/Object;)Z"
                          value))
                      (return-from method i)))
                  (setq i (dex-add-int i 1)))))
            (return-from method def)))
        (return-from method (if (and (dex-if-ge type 16) (dex-if-le type 31)) data def))))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeBooleanValue" "(IZ)Z" :ret :jboolean :args
  ((index :jint) (def :jboolean))
  :access (:public)
  (block method
    (let
      ((type (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeDataType" "(JI)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") index)))
      (return-from method
        (if
          (and (dex-if-ge type 16) (dex-if-le type 31))
          (b2i
            (dex-if-nez
              (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeData" "(JI)I"
                (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
                index)))
          def)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeResourceValue" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (let
      ((type (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeDataType" "(JI)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") index)))
      (return-from method
        (if
          (dex-if-eq type 1)
          (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeData" "(JI)I"
            (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
            index)
          def)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeIntValue" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (let
      ((type (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeDataType" "(JI)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") index)))
      (return-from method
        (if
          (and (dex-if-ge type 16) (dex-if-le type 31))
          (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeData" "(JI)I"
            (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
            index)
          def)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeUnsignedIntValue" "(II)I" :ret :jint :args
  ((index :jint) (def :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeIntValue" "(II)I" index def))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeFloatValue" "(IF)F" :ret :jfloat :args
  ((index :jint) (def :jfloat))
  :access (:public)
  (block method
    (let
      ((type (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeDataType" "(JI)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J") index)))
      (return-from method
        (if
          (dex-if-eq type 4)
          (dex-invoke-static "Ljava/lang/Float;" "intBitsToFloat" "(I)F"
            (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeData" "(JI)I"
              (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
              index))
          def)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getIdAttribute" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetIdAttribute" "(J)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J"))))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeValue"
            "(I)Ljava/lang/String;"
            i)
          0)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getClassAttribute" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetClassAttribute" "(J)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J"))))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeValue"
            "(I)Ljava/lang/String;"
            i)
          0)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getIdAttributeResourceValue" "(I)I" :ret :jint :args
  ((def :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetIdAttribute" "(J)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J"))))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeResourceValue" "(II)I"
            i
            def)
          def)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getStyleAttribute" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetStyleAttribute" "(J)I" (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J"))))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-invoke-virtual this "Landroid/content/res/XmlBlock$Parser;" "getAttributeResourceValue" "(II)I"
            i
            0)
          0)))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeDataType" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeDataType" "(JI)I"
        (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
        index))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "getAttributeData" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeGetAttributeData" "(JI)I"
        (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
        index))))
(defjava "Landroid/content/res/XmlBlock$Parser;" "close" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-nez
        (dex-cmp-long
          (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")
          (dex-int-to-long 0)))
      (dex-invoke-static "Landroid/content/res/XmlBlock;" "nativeDestroyParseState" "(J)V"
        (dex-iget-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J")))
    (dex-iput-wide this "Landroid/content/res/XmlBlock$Parser;" "state" "J" (dex-int-to-long 0))))
(defjava-class "Landroid/content/res/XmlResourceParser;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/xmlpull/v1/XmlPullParser;" "Landroid/util/AttributeSet;" "Ljava/lang/AutoCloseable;")
  :access (:public :abstract :interface)
  :source "android/content/res/XmlResourceParser.java")
(defjava "Landroid/content/res/XmlResourceParser;" "getAttributeNamespace" "(I)Ljava/lang/String;" :ret
  :jstring :args
  ((index :jint))
  :access (:public :abstract))
(defjava "Landroid/content/res/XmlResourceParser;" "close" "()V" :ret :void :args
  ()
  :access (:public :abstract))
