;;;; android-credentials.lisp - Java classes of android-credentials, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/credentials/ClearCredentialStateException;" :super "Ljava/lang/Exception;" :access
  (:public)
  :source "android/credentials/ClearCredentialStateException.java")
(defjava-field "Landroid/credentials/ClearCredentialStateException;" "TYPE_UNKNOWN" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.credentials.ClearCredentialStateException.TYPE_UNKNOWN"))
(defjava-field "Landroid/credentials/ClearCredentialStateException;" "type" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava "Landroid/credentials/ClearCredentialStateException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((type :jstring) (message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/credentials/ClearCredentialStateException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
      type
      message
      0)))
(defjava "Landroid/credentials/ClearCredentialStateException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((type :jstring) (message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      message
      cause)
    (dex-iput-object this "Landroid/credentials/ClearCredentialStateException;" "type" "Ljava/lang/String;"
      type)))
(defjava "Landroid/credentials/ClearCredentialStateException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((type :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/credentials/ClearCredentialStateException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
      type
      0
      cause)))
(defjava "Landroid/credentials/ClearCredentialStateException;" "<init>" "(Ljava/lang/String;)V" :ret :void
  :args ((type :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/credentials/ClearCredentialStateException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
      type
      0
      0)))
(defjava "Landroid/credentials/ClearCredentialStateException;" "getType" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/ClearCredentialStateException;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/credentials/ClearCredentialStateException;" "getMessage" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-super this "Ljava/lang/Exception;" "getMessage" "()Ljava/lang/String;"))))
(defjava-class "Landroid/credentials/ClearCredentialStateRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/credentials/ClearCredentialStateRequest.java")
(defjava-field "Landroid/credentials/ClearCredentialStateRequest;" "data" "Landroid/os/Bundle;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/credentials/ClearCredentialStateRequest;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/credentials/ClearCredentialStateRequest;" "<init>" "(Landroid/os/Bundle;)V" :ret :void :args
  ((data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/credentials/ClearCredentialStateRequest;" "data" "Landroid/os/Bundle;" data)))
(defjava "Landroid/credentials/ClearCredentialStateRequest;" "getData" "()Landroid/os/Bundle;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/ClearCredentialStateRequest;" "data" "Landroid/os/Bundle;"))))
(defjava "Landroid/credentials/ClearCredentialStateRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/credentials/ClearCredentialStateRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret
  :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/credentials/ClearCredentialStateRequest;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/credentials/ClearCredentialStateRequest;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/ClearCredentialStateRequest$1;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/ClearCredentialStateRequest$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/credentials/ClearCredentialStateRequest$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/credentials/ClearCredentialStateRequest.java")
(defjava "Landroid/credentials/ClearCredentialStateRequest$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/credentials/ClearCredentialStateRequest$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/credentials/ClearCredentialStateRequest;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/credentials/ClearCredentialStateRequest;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/credentials/ClearCredentialStateRequest$1;" "newArray"
  "(I)[Landroid/credentials/ClearCredentialStateRequest;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/credentials/ClearCredentialStateRequest;" size))))
(defjava-class "Landroid/credentials/CreateCredentialException;" :super "Ljava/lang/Exception;" :access
  (:public)
  :source "android/credentials/CreateCredentialException.java")
(defjava-field "Landroid/credentials/CreateCredentialException;" "TYPE_UNKNOWN" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.credentials.CreateCredentialException.TYPE_UNKNOWN"))
(defjava-field "Landroid/credentials/CreateCredentialException;" "TYPE_NO_CREATE_OPTIONS" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.credentials.CreateCredentialException.TYPE_NO_CREATE_OPTIONS"))
(defjava-field "Landroid/credentials/CreateCredentialException;" "TYPE_USER_CANCELED" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.credentials.CreateCredentialException.TYPE_USER_CANCELED"))
(defjava-field "Landroid/credentials/CreateCredentialException;" "TYPE_INTERRUPTED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.credentials.CreateCredentialException.TYPE_INTERRUPTED"))
(defjava-field "Landroid/credentials/CreateCredentialException;" "type" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava "Landroid/credentials/CreateCredentialException;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((type :jstring) (message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/credentials/CreateCredentialException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
      type
      message
      0)))
(defjava "Landroid/credentials/CreateCredentialException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((type :jstring) (message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      message
      cause)
    (dex-iput-object this "Landroid/credentials/CreateCredentialException;" "type" "Ljava/lang/String;" type)))
(defjava "Landroid/credentials/CreateCredentialException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((type :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/credentials/CreateCredentialException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
      type
      0
      cause)))
(defjava "Landroid/credentials/CreateCredentialException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((type :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/credentials/CreateCredentialException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
      type
      0
      0)))
(defjava "Landroid/credentials/CreateCredentialException;" "getType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/CreateCredentialException;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/credentials/CreateCredentialException;" "getMessage" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-super this "Ljava/lang/Exception;" "getMessage" "()Ljava/lang/String;"))))
(defjava-class "Landroid/credentials/CreateCredentialRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/credentials/CreateCredentialRequest.java")
(defjava-field "Landroid/credentials/CreateCredentialRequest;" "type" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/credentials/CreateCredentialRequest;" "origin" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/credentials/CreateCredentialRequest;" "credentialData" "Landroid/os/Bundle;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/credentials/CreateCredentialRequest;" "candidateQueryData" "Landroid/os/Bundle;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/credentials/CreateCredentialRequest;" "systemProviderRequired" "Z" :type :jboolean
  :access (:private :final))
(defjava-field "Landroid/credentials/CreateCredentialRequest;" "alwaysSendAppInfo" "Z" :type :jboolean :access
  (:private :final))
(defjava-field "Landroid/credentials/CreateCredentialRequest;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/credentials/CreateCredentialRequest;" "<init>"
  "(Landroid/credentials/CreateCredentialRequest$Builder;)V"
  :ret :void
  :args ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/credentials/CreateCredentialRequest;" "type" "Ljava/lang/String;"
      (dex-iget-object b "Landroid/credentials/CreateCredentialRequest$Builder;" "type" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/credentials/CreateCredentialRequest;" "origin" "Ljava/lang/String;"
      (dex-iget-object b "Landroid/credentials/CreateCredentialRequest$Builder;" "origin" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/credentials/CreateCredentialRequest;" "credentialData"
      "Landroid/os/Bundle;"
      (dex-iget-object b "Landroid/credentials/CreateCredentialRequest$Builder;" "credentialData"
        "Landroid/os/Bundle;"))
    (dex-iput-object this "Landroid/credentials/CreateCredentialRequest;" "candidateQueryData"
      "Landroid/os/Bundle;"
      (dex-iget-object b "Landroid/credentials/CreateCredentialRequest$Builder;" "candidateQueryData"
        "Landroid/os/Bundle;"))
    (dex-iput-boolean this "Landroid/credentials/CreateCredentialRequest;" "systemProviderRequired" "Z"
      (dex-iget-boolean b "Landroid/credentials/CreateCredentialRequest$Builder;" "systemProviderRequired" "Z"))
    (dex-iput-boolean this "Landroid/credentials/CreateCredentialRequest;" "alwaysSendAppInfo" "Z"
      (dex-iget-boolean b "Landroid/credentials/CreateCredentialRequest$Builder;" "alwaysSendAppInfo" "Z"))))
(defjava "Landroid/credentials/CreateCredentialRequest;" "getType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/CreateCredentialRequest;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/credentials/CreateCredentialRequest;" "getCredentialData" "()Landroid/os/Bundle;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/CreateCredentialRequest;" "credentialData"
        "Landroid/os/Bundle;"))))
(defjava "Landroid/credentials/CreateCredentialRequest;" "getCandidateQueryData" "()Landroid/os/Bundle;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/CreateCredentialRequest;" "candidateQueryData"
        "Landroid/os/Bundle;"))))
(defjava "Landroid/credentials/CreateCredentialRequest;" "isSystemProviderRequired" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/credentials/CreateCredentialRequest;" "systemProviderRequired" "Z"))))
(defjava "Landroid/credentials/CreateCredentialRequest;" "alwaysSendAppInfoToProvider" "()Z" :ret :jboolean
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/credentials/CreateCredentialRequest;" "alwaysSendAppInfo" "Z"))))
(defjava "Landroid/credentials/CreateCredentialRequest;" "getOrigin" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/CreateCredentialRequest;" "origin" "Ljava/lang/String;"))))
(defjava "Landroid/credentials/CreateCredentialRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/credentials/CreateCredentialRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/credentials/CreateCredentialRequest;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/credentials/CreateCredentialRequest;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/CreateCredentialRequest$1;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/CreateCredentialRequest$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/credentials/CreateCredentialRequest$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/credentials/CreateCredentialRequest.java")
(defjava "Landroid/credentials/CreateCredentialRequest$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/credentials/CreateCredentialRequest$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/credentials/CreateCredentialRequest;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/credentials/CreateCredentialRequest;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/credentials/CreateCredentialRequest$1;" "newArray"
  "(I)[Landroid/credentials/CreateCredentialRequest;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/credentials/CreateCredentialRequest;" size))))
(defjava-class "Landroid/credentials/CreateCredentialRequest$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/credentials/CreateCredentialRequest.java"
  :outer "Landroid/credentials/CreateCredentialRequest;")
(defjava-field "Landroid/credentials/CreateCredentialRequest$Builder;" "type" "Ljava/lang/String;" :type
  :jstring :access
  (:private :final))
(defjava-field "Landroid/credentials/CreateCredentialRequest$Builder;" "credentialData" "Landroid/os/Bundle;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/credentials/CreateCredentialRequest$Builder;" "candidateQueryData"
  "Landroid/os/Bundle;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/credentials/CreateCredentialRequest$Builder;" "origin" "Ljava/lang/String;" :type
  :jstring :access
  (:private))
(defjava-field "Landroid/credentials/CreateCredentialRequest$Builder;" "systemProviderRequired" "Z" :type
  :jboolean :access
  (:private))
(defjava-field "Landroid/credentials/CreateCredentialRequest$Builder;" "alwaysSendAppInfo" "Z" :type :jboolean
  :access (:private))
(defjava "Landroid/credentials/CreateCredentialRequest$Builder;" "<init>"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/os/Bundle;)V"
  :ret :void
  :args ((type :jstring) (credential-data :jobject) (candidate-query-data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/credentials/CreateCredentialRequest$Builder;" "type" "Ljava/lang/String;"
      type)
    (dex-iput-object this "Landroid/credentials/CreateCredentialRequest$Builder;" "credentialData"
      "Landroid/os/Bundle;"
      credential-data)
    (dex-iput-object this "Landroid/credentials/CreateCredentialRequest$Builder;" "candidateQueryData"
      "Landroid/os/Bundle;"
      candidate-query-data)))
(defjava "Landroid/credentials/CreateCredentialRequest$Builder;" "setAlwaysSendAppInfoToProvider"
  "(Z)Landroid/credentials/CreateCredentialRequest$Builder;"
  :ret :jobject
  :args ((value :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/credentials/CreateCredentialRequest$Builder;" "alwaysSendAppInfo" "Z"
      value)
    (return-from method this)))
(defjava "Landroid/credentials/CreateCredentialRequest$Builder;" "setIsSystemProviderRequired"
  "(Z)Landroid/credentials/CreateCredentialRequest$Builder;"
  :ret :jobject
  :args ((value :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/credentials/CreateCredentialRequest$Builder;" "systemProviderRequired" "Z"
      value)
    (return-from method this)))
(defjava "Landroid/credentials/CreateCredentialRequest$Builder;" "setOrigin"
  "(Ljava/lang/String;)Landroid/credentials/CreateCredentialRequest$Builder;"
  :ret :jobject
  :args ((origin :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/credentials/CreateCredentialRequest$Builder;" "origin" "Ljava/lang/String;"
      origin)
    (return-from method this)))
(defjava "Landroid/credentials/CreateCredentialRequest$Builder;" "build"
  "()Landroid/credentials/CreateCredentialRequest;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/CreateCredentialRequest;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/CreateCredentialRequest;" "<init>"
          "(Landroid/credentials/CreateCredentialRequest$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/credentials/CreateCredentialResponse;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/credentials/CreateCredentialResponse.java")
(defjava-field "Landroid/credentials/CreateCredentialResponse;" "data" "Landroid/os/Bundle;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/credentials/CreateCredentialResponse;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/credentials/CreateCredentialResponse;" "<init>" "(Landroid/os/Bundle;)V" :ret :void :args
  ((data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/credentials/CreateCredentialResponse;" "data" "Landroid/os/Bundle;" data)))
(defjava "Landroid/credentials/CreateCredentialResponse;" "getData" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/CreateCredentialResponse;" "data" "Landroid/os/Bundle;"))))
(defjava "Landroid/credentials/CreateCredentialResponse;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/credentials/CreateCredentialResponse;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/credentials/CreateCredentialResponse;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/credentials/CreateCredentialResponse;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/CreateCredentialResponse$1;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/CreateCredentialResponse$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/credentials/CreateCredentialResponse$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/credentials/CreateCredentialResponse.java")
(defjava "Landroid/credentials/CreateCredentialResponse$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/credentials/CreateCredentialResponse$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/credentials/CreateCredentialResponse;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/credentials/CreateCredentialResponse;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/credentials/CreateCredentialResponse$1;" "newArray"
  "(I)[Landroid/credentials/CreateCredentialResponse;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/credentials/CreateCredentialResponse;" size))))
(defjava-class "Landroid/credentials/Credential;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/credentials/Credential.java")
(defjava-field "Landroid/credentials/Credential;" "TYPE_PASSWORD_CREDENTIAL" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.credentials.TYPE_PASSWORD_CREDENTIAL"))
(defjava-field "Landroid/credentials/Credential;" "type" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/credentials/Credential;" "data" "Landroid/os/Bundle;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/credentials/Credential;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/credentials/Credential;" "<init>" "(Ljava/lang/String;Landroid/os/Bundle;)V" :ret :void
  :args ((type :jstring) (data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/credentials/Credential;" "type" "Ljava/lang/String;" type)
    (dex-iput-object this "Landroid/credentials/Credential;" "data" "Landroid/os/Bundle;" data)))
(defjava "Landroid/credentials/Credential;" "getType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/credentials/Credential;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/credentials/Credential;" "getData" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/Credential;" "data" "Landroid/os/Bundle;"))))
(defjava "Landroid/credentials/Credential;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/credentials/Credential;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/credentials/Credential;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/credentials/Credential;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/Credential$1;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/Credential$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/credentials/Credential$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/credentials/Credential.java")
(defjava "Landroid/credentials/Credential$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/credentials/Credential$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/credentials/Credential;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/credentials/Credential;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/credentials/Credential$1;" "newArray" "(I)[Landroid/credentials/Credential;" :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/credentials/Credential;" size))))
(defjava-class "Landroid/credentials/CredentialManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/credentials/CredentialManager.java")
(defjava "Landroid/credentials/CredentialManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/credentials/CredentialManager;" "getCredential"
  "(Landroid/content/Context;Landroid/credentials/GetCredentialRequest;Landroid/os/CancellationSignal;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((context :jobject)
          (request :jobject)
          (cancellation-signal :jobject)
          (executor :jobject)
          (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/credentials/CredentialManager;" "noCredential"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      callback)))
(defjava "Landroid/credentials/CredentialManager;" "getCredential"
  "(Landroid/content/Context;Landroid/credentials/PrepareGetCredentialResponse$PendingGetCredentialHandle;Landroid/os/CancellationSignal;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((context :jobject)
          (pending-get-credential-handle :jobject)
          (cancellation-signal :jobject)
          (executor :jobject)
          (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/credentials/CredentialManager;" "noCredential"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      callback)))
(defjava "Landroid/credentials/CredentialManager;" "prepareGetCredential"
  "(Landroid/credentials/GetCredentialRequest;Landroid/os/CancellationSignal;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((request :jobject) (cancellation-signal :jobject) (executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/credentials/CredentialManager;" "lambda$prepareGetCredential$0"
          "(Landroid/os/OutcomeReceiver;)V")
        callback))))
(defjava "Landroid/credentials/CredentialManager;" "createCredential"
  "(Landroid/content/Context;Landroid/credentials/CreateCredentialRequest;Landroid/os/CancellationSignal;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((context :jobject)
          (request :jobject)
          (cancellation-signal :jobject)
          (executor :jobject)
          (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/credentials/CredentialManager;" "lambda$createCredential$1"
          "(Landroid/os/OutcomeReceiver;)V")
        callback))))
(defjava "Landroid/credentials/CredentialManager;" "clearCredentialState"
  "(Landroid/credentials/ClearCredentialStateRequest;Landroid/os/CancellationSignal;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((request :jobject) (cancellation-signal :jobject) (executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/credentials/CredentialManager;" "lambda$clearCredentialState$2"
          "(Landroid/os/OutcomeReceiver;)V")
        callback))))
(defjava "Landroid/credentials/CredentialManager;" "noCredential"
  "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((executor :jobject) (callback :jobject))
  :access (:private :static)
  (block method
    (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/credentials/CredentialManager;" "lambda$noCredential$3"
          "(Landroid/os/OutcomeReceiver;)V")
        callback))))
(defjava "Landroid/credentials/CredentialManager;" "lambda$prepareGetCredential$0"
  "(Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface callback "Landroid/os/OutcomeReceiver;" "onResult" "(Ljava/lang/Object;)V"
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/PrepareGetCredentialResponse;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/PrepareGetCredentialResponse;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/credentials/CredentialManager;" "lambda$createCredential$1"
  "(Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface callback "Landroid/os/OutcomeReceiver;" "onError" "(Ljava/lang/Throwable;)V"
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/CreateCredentialException;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/CreateCredentialException;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;)V"
          (dex-sget-object "Landroid/credentials/CreateCredentialException;" "TYPE_NO_CREATE_OPTIONS"
            "Ljava/lang/String;")
          (dex-const-string "No credential provider"))
        %new-1))))
(defjava "Landroid/credentials/CredentialManager;" "lambda$clearCredentialState$2"
  "(Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface callback "Landroid/os/OutcomeReceiver;" "onResult" "(Ljava/lang/Object;)V" 0)))
(defjava "Landroid/credentials/CredentialManager;" "lambda$noCredential$3" "(Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface callback "Landroid/os/OutcomeReceiver;" "onError" "(Ljava/lang/Throwable;)V"
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/GetCredentialException;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/GetCredentialException;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;)V"
          (dex-sget-object "Landroid/credentials/GetCredentialException;" "TYPE_NO_CREDENTIAL"
            "Ljava/lang/String;")
          (dex-const-string "No credentials available"))
        %new-1))))
(defjava-class "Landroid/credentials/CredentialOption;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/credentials/CredentialOption.java")
(defjava-field "Landroid/credentials/CredentialOption;" "FLATTENED_REQUEST" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.credentials.GetCredentialOption.FLATTENED_REQUEST_STRING"))
(defjava-field "Landroid/credentials/CredentialOption;" "type" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/credentials/CredentialOption;" "retrievalData" "Landroid/os/Bundle;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/credentials/CredentialOption;" "queryData" "Landroid/os/Bundle;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/credentials/CredentialOption;" "systemProviderRequired" "Z" :type :jboolean :access
  (:private :final))
(defjava-field "Landroid/credentials/CredentialOption;" "allowedProviders" "Ljava/util/Set;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/credentials/CredentialOption;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/credentials/CredentialOption;" "<init>" "(Landroid/credentials/CredentialOption$Builder;)V"
  :ret :void
  :args ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/credentials/CredentialOption;" "type" "Ljava/lang/String;"
      (dex-iget-object b "Landroid/credentials/CredentialOption$Builder;" "type" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/credentials/CredentialOption;" "retrievalData" "Landroid/os/Bundle;"
      (dex-iget-object b "Landroid/credentials/CredentialOption$Builder;" "retrievalData" "Landroid/os/Bundle;"))
    (dex-iput-object this "Landroid/credentials/CredentialOption;" "queryData" "Landroid/os/Bundle;"
      (dex-iget-object b "Landroid/credentials/CredentialOption$Builder;" "queryData" "Landroid/os/Bundle;"))
    (dex-iput-boolean this "Landroid/credentials/CredentialOption;" "systemProviderRequired" "Z"
      (dex-iget-boolean b "Landroid/credentials/CredentialOption$Builder;" "systemProviderRequired" "Z"))
    (dex-iput-object this "Landroid/credentials/CredentialOption;" "allowedProviders" "Ljava/util/Set;"
      (dex-invoke-static "Ljava/util/Set;" "copyOf" "(Ljava/util/Collection;)Ljava/util/Set;"
        (dex-iget-object b "Landroid/credentials/CredentialOption$Builder;" "allowedProviders"
          "Ljava/util/Set;")))))
(defjava "Landroid/credentials/CredentialOption;" "getType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/CredentialOption;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/credentials/CredentialOption;" "getCredentialRetrievalData" "()Landroid/os/Bundle;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/CredentialOption;" "retrievalData" "Landroid/os/Bundle;"))))
(defjava "Landroid/credentials/CredentialOption;" "getCandidateQueryData" "()Landroid/os/Bundle;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/CredentialOption;" "queryData" "Landroid/os/Bundle;"))))
(defjava "Landroid/credentials/CredentialOption;" "isSystemProviderRequired" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/credentials/CredentialOption;" "systemProviderRequired" "Z"))))
(defjava "Landroid/credentials/CredentialOption;" "getAllowedProviders" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/CredentialOption;" "allowedProviders" "Ljava/util/Set;"))))
(defjava "Landroid/credentials/CredentialOption;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/credentials/CredentialOption;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/credentials/CredentialOption;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/credentials/CredentialOption;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/CredentialOption$1;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/CredentialOption$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/credentials/CredentialOption$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/credentials/CredentialOption.java")
(defjava "Landroid/credentials/CredentialOption$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/credentials/CredentialOption$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/credentials/CredentialOption;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/credentials/CredentialOption;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/credentials/CredentialOption$1;" "newArray" "(I)[Landroid/credentials/CredentialOption;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/credentials/CredentialOption;" size))))
(defjava-class "Landroid/credentials/CredentialOption$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/credentials/CredentialOption.java"
  :outer "Landroid/credentials/CredentialOption;")
(defjava-field "Landroid/credentials/CredentialOption$Builder;" "type" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/credentials/CredentialOption$Builder;" "retrievalData" "Landroid/os/Bundle;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/credentials/CredentialOption$Builder;" "queryData" "Landroid/os/Bundle;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/credentials/CredentialOption$Builder;" "systemProviderRequired" "Z" :type :jboolean
  :access (:private))
(defjava-field "Landroid/credentials/CredentialOption$Builder;" "allowedProviders" "Ljava/util/Set;" :type
  :jobject :access
  (:private))
(defjava "Landroid/credentials/CredentialOption$Builder;" "<init>"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/os/Bundle;)V"
  :ret :void
  :args ((type :jstring) (credential-retrieval-data :jobject) (candidate-query-data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/credentials/CredentialOption$Builder;" "allowedProviders" "Ljava/util/Set;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashSet;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashSet;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/credentials/CredentialOption$Builder;" "type" "Ljava/lang/String;" type)
    (dex-iput-object this "Landroid/credentials/CredentialOption$Builder;" "retrievalData"
      "Landroid/os/Bundle;"
      credential-retrieval-data)
    (dex-iput-object this "Landroid/credentials/CredentialOption$Builder;" "queryData" "Landroid/os/Bundle;"
      candidate-query-data)))
(defjava "Landroid/credentials/CredentialOption$Builder;" "setIsSystemProviderRequired"
  "(Z)Landroid/credentials/CredentialOption$Builder;"
  :ret :jobject
  :args ((value :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/credentials/CredentialOption$Builder;" "systemProviderRequired" "Z" value)
    (return-from method this)))
(defjava "Landroid/credentials/CredentialOption$Builder;" "addAllowedProvider"
  "(Landroid/content/ComponentName;)Landroid/credentials/CredentialOption$Builder;"
  :ret :jobject
  :args ((allowed-provider :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/credentials/CredentialOption$Builder;" "allowedProviders"
        "Ljava/util/Set;")
      "Ljava/util/Set;"
      "add"
      "(Ljava/lang/Object;)Z"
      allowed-provider)
    (return-from method this)))
(defjava "Landroid/credentials/CredentialOption$Builder;" "setAllowedProviders"
  "(Ljava/util/Set;)Landroid/credentials/CredentialOption$Builder;"
  :ret :jobject
  :args ((providers :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/credentials/CredentialOption$Builder;" "allowedProviders" "Ljava/util/Set;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashSet;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashSet;" "<init>" "(Ljava/util/Collection;)V" providers)
        %new-1))
    (return-from method this)))
(defjava "Landroid/credentials/CredentialOption$Builder;" "build" "()Landroid/credentials/CredentialOption;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/CredentialOption;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/CredentialOption;" "<init>"
          "(Landroid/credentials/CredentialOption$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/credentials/GetCredentialException;" :super "Ljava/lang/Exception;" :access
  (:public)
  :source "android/credentials/GetCredentialException.java")
(defjava-field "Landroid/credentials/GetCredentialException;" "TYPE_UNKNOWN" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.credentials.GetCredentialException.TYPE_UNKNOWN"))
(defjava-field "Landroid/credentials/GetCredentialException;" "TYPE_NO_CREDENTIAL" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.credentials.GetCredentialException.TYPE_NO_CREDENTIAL"))
(defjava-field "Landroid/credentials/GetCredentialException;" "TYPE_USER_CANCELED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.credentials.GetCredentialException.TYPE_USER_CANCELED"))
(defjava-field "Landroid/credentials/GetCredentialException;" "TYPE_INTERRUPTED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.credentials.GetCredentialException.TYPE_INTERRUPTED"))
(defjava-field "Landroid/credentials/GetCredentialException;" "type" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava "Landroid/credentials/GetCredentialException;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" :ret
  :void :args
  ((type :jstring) (message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/credentials/GetCredentialException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
      type
      message
      0)))
(defjava "Landroid/credentials/GetCredentialException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((type :jstring) (message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      message
      cause)
    (dex-iput-object this "Landroid/credentials/GetCredentialException;" "type" "Ljava/lang/String;" type)))
(defjava "Landroid/credentials/GetCredentialException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((type :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/credentials/GetCredentialException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
      type
      0
      cause)))
(defjava "Landroid/credentials/GetCredentialException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((type :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/credentials/GetCredentialException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)V"
      type
      0
      0)))
(defjava "Landroid/credentials/GetCredentialException;" "getType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/GetCredentialException;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/credentials/GetCredentialException;" "getMessage" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-super this "Ljava/lang/Exception;" "getMessage" "()Ljava/lang/String;"))))
(defjava-class "Landroid/credentials/GetCredentialRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/credentials/GetCredentialRequest.java")
(defjava-field "Landroid/credentials/GetCredentialRequest;" "options" "Ljava/util/List;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/credentials/GetCredentialRequest;" "data" "Landroid/os/Bundle;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/credentials/GetCredentialRequest;" "origin" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/credentials/GetCredentialRequest;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/credentials/GetCredentialRequest;" "<init>"
  "(Ljava/util/List;Landroid/os/Bundle;Ljava/lang/String;)V"
  :ret :void
  :args ((options :jobject) (data :jobject) (origin :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/credentials/GetCredentialRequest;" "options" "Ljava/util/List;" options)
    (dex-iput-object this "Landroid/credentials/GetCredentialRequest;" "data" "Landroid/os/Bundle;" data)
    (dex-iput-object this "Landroid/credentials/GetCredentialRequest;" "origin" "Ljava/lang/String;" origin)))
(defjava "Landroid/credentials/GetCredentialRequest;" "getCredentialOptions" "()Ljava/util/List;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/GetCredentialRequest;" "options" "Ljava/util/List;"))))
(defjava "Landroid/credentials/GetCredentialRequest;" "getData" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/GetCredentialRequest;" "data" "Landroid/os/Bundle;"))))
(defjava "Landroid/credentials/GetCredentialRequest;" "getOrigin" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/GetCredentialRequest;" "origin" "Ljava/lang/String;"))))
(defjava "Landroid/credentials/GetCredentialRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/credentials/GetCredentialRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/credentials/GetCredentialRequest;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/credentials/GetCredentialRequest;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/GetCredentialRequest$1;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/GetCredentialRequest$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/credentials/GetCredentialRequest$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/credentials/GetCredentialRequest.java")
(defjava "Landroid/credentials/GetCredentialRequest$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/credentials/GetCredentialRequest$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/credentials/GetCredentialRequest;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/credentials/GetCredentialRequest;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/credentials/GetCredentialRequest$1;" "newArray"
  "(I)[Landroid/credentials/GetCredentialRequest;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/credentials/GetCredentialRequest;" size))))
(defjava-class "Landroid/credentials/GetCredentialRequest$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/credentials/GetCredentialRequest.java"
  :outer "Landroid/credentials/GetCredentialRequest;")
(defjava-field "Landroid/credentials/GetCredentialRequest$Builder;" "data" "Landroid/os/Bundle;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/credentials/GetCredentialRequest$Builder;" "options" "Ljava/util/List;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/credentials/GetCredentialRequest$Builder;" "origin" "Ljava/lang/String;" :type
  :jstring :access
  (:private))
(defjava "Landroid/credentials/GetCredentialRequest$Builder;" "<init>" "(Landroid/os/Bundle;)V" :ret :void
  :args ((data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/credentials/GetCredentialRequest$Builder;" "options" "Ljava/util/List;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/credentials/GetCredentialRequest$Builder;" "data" "Landroid/os/Bundle;"
      data)))
(defjava "Landroid/credentials/GetCredentialRequest$Builder;" "addCredentialOption"
  "(Landroid/credentials/CredentialOption;)Landroid/credentials/GetCredentialRequest$Builder;"
  :ret :jobject
  :args ((credential-option :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/credentials/GetCredentialRequest$Builder;" "options" "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      credential-option)
    (return-from method this)))
(defjava "Landroid/credentials/GetCredentialRequest$Builder;" "setCredentialOptions"
  "(Ljava/util/List;)Landroid/credentials/GetCredentialRequest$Builder;"
  :ret :jobject
  :args ((credential-options :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/credentials/GetCredentialRequest$Builder;" "options" "Ljava/util/List;")
      "Ljava/util/List;"
      "clear"
      "()V")
    (dex-invoke-interface
      (dex-iget-object this "Landroid/credentials/GetCredentialRequest$Builder;" "options" "Ljava/util/List;")
      "Ljava/util/List;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      credential-options)
    (return-from method this)))
(defjava "Landroid/credentials/GetCredentialRequest$Builder;" "setOrigin"
  "(Ljava/lang/String;)Landroid/credentials/GetCredentialRequest$Builder;"
  :ret :jobject
  :args ((origin :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/credentials/GetCredentialRequest$Builder;" "origin" "Ljava/lang/String;"
      origin)
    (return-from method this)))
(defjava "Landroid/credentials/GetCredentialRequest$Builder;" "build"
  "()Landroid/credentials/GetCredentialRequest;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/GetCredentialRequest;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/GetCredentialRequest;" "<init>"
          "(Ljava/util/List;Landroid/os/Bundle;Ljava/lang/String;)V"
          (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
            (dex-iget-object this "Landroid/credentials/GetCredentialRequest$Builder;" "options"
              "Ljava/util/List;"))
          (dex-iget-object this "Landroid/credentials/GetCredentialRequest$Builder;" "data"
            "Landroid/os/Bundle;")
          (dex-iget-object this "Landroid/credentials/GetCredentialRequest$Builder;" "origin"
            "Ljava/lang/String;"))
        %new-1))))
(defjava-class "Landroid/credentials/GetCredentialResponse;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/credentials/GetCredentialResponse.java")
(defjava-field "Landroid/credentials/GetCredentialResponse;" "credential" "Landroid/credentials/Credential;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/credentials/GetCredentialResponse;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/credentials/GetCredentialResponse;" "<init>" "(Landroid/credentials/Credential;)V" :ret
  :void :args
  ((credential :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/credentials/GetCredentialResponse;" "credential"
      "Landroid/credentials/Credential;"
      credential)))
(defjava "Landroid/credentials/GetCredentialResponse;" "getCredential" "()Landroid/credentials/Credential;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/GetCredentialResponse;" "credential"
        "Landroid/credentials/Credential;"))))
(defjava "Landroid/credentials/GetCredentialResponse;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/credentials/GetCredentialResponse;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/credentials/GetCredentialResponse;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/credentials/GetCredentialResponse;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/GetCredentialResponse$1;")))
        (dex-invoke-direct %new-1 "Landroid/credentials/GetCredentialResponse$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/credentials/GetCredentialResponse$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/credentials/GetCredentialResponse.java")
(defjava "Landroid/credentials/GetCredentialResponse$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/credentials/GetCredentialResponse$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/credentials/GetCredentialResponse;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/credentials/GetCredentialResponse;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/credentials/GetCredentialResponse$1;" "newArray"
  "(I)[Landroid/credentials/GetCredentialResponse;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/credentials/GetCredentialResponse;" size))))
(defjava-class "Landroid/credentials/PrepareGetCredentialResponse;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/credentials/PrepareGetCredentialResponse.java")
(defjava-field "Landroid/credentials/PrepareGetCredentialResponse;" "handle"
  "Landroid/credentials/PrepareGetCredentialResponse$PendingGetCredentialHandle;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/credentials/PrepareGetCredentialResponse;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/credentials/PrepareGetCredentialResponse;" "handle"
      "Landroid/credentials/PrepareGetCredentialResponse$PendingGetCredentialHandle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/credentials/PrepareGetCredentialResponse$PendingGetCredentialHandle;")))
        (dex-invoke-direct %new-1
          "Landroid/credentials/PrepareGetCredentialResponse$PendingGetCredentialHandle;"
          "<init>"
          "()V")
        %new-1))))
(defjava "Landroid/credentials/PrepareGetCredentialResponse;" "hasCredentialResults" "(Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((credential-type :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/credentials/PrepareGetCredentialResponse;" "hasAuthenticationResults" "()Z" :ret :jboolean
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/credentials/PrepareGetCredentialResponse;" "hasRemoteResults" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/credentials/PrepareGetCredentialResponse;" "getPendingGetCredentialHandle"
  "()Landroid/credentials/PrepareGetCredentialResponse$PendingGetCredentialHandle;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/credentials/PrepareGetCredentialResponse;" "handle"
        "Landroid/credentials/PrepareGetCredentialResponse$PendingGetCredentialHandle;"))))
(defjava-class "Landroid/credentials/PrepareGetCredentialResponse$PendingGetCredentialHandle;" :super
  "Ljava/lang/Object;"
  :access (:public :static :final)
  :source "android/credentials/PrepareGetCredentialResponse.java"
  :outer "Landroid/credentials/PrepareGetCredentialResponse;")
(defjava "Landroid/credentials/PrepareGetCredentialResponse$PendingGetCredentialHandle;" "<init>" "()V" :ret
  :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
