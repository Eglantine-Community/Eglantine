;;;; android-accounts.lisp - Java classes of android-accounts, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/accounts/Account;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/accounts/Account.java")
(defjava-field "Landroid/accounts/Account;" "name" "Ljava/lang/String;" :type :jstring :access
  (:public :final))
(defjava-field "Landroid/accounts/Account;" "type" "Ljava/lang/String;" :type :jstring :access
  (:public :final))
(defjava-field "Landroid/accounts/Account;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/accounts/Account;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((name :jstring) (type :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/accounts/Account;" "name" "Ljava/lang/String;" name)
    (dex-iput-object this "Landroid/accounts/Account;" "type" "Ljava/lang/String;" type)))
(defjava "Landroid/accounts/Account;" "<init>" "(Landroid/os/Parcel;)V" :ret :void :args
  ((in :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/accounts/Account;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;")
      (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))))
(defjava "Landroid/accounts/Account;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((a 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (let
                ((%object-1 o))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/accounts/Account;"))
                  (progn (setq a (dex-check-cast "Landroid/accounts/Account;" %object-1)) t)))
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/accounts/Account;" "name" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  (dex-iget-object a "Landroid/accounts/Account;" "name" "Ljava/lang/String;"))))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/accounts/Account;" "type" "Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object a "Landroid/accounts/Account;" "type" "Ljava/lang/String;")))))))))
(defjava "Landroid/accounts/Account;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-mul-int 31
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/accounts/Account;" "name" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "hashCode"
            "()I"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/accounts/Account;" "type" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "hashCode"
          "()I")))))
(defjava "Landroid/accounts/Account;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "Account {name="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/accounts/Account;" "name" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", type="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/accounts/Account;" "type" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/accounts/Account;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/accounts/Account;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/accounts/Account;" "name" "Ljava/lang/String;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/accounts/Account;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/accounts/Account;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/accounts/Account;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/accounts/Account$1;")))
        (dex-invoke-direct %new-1 "Landroid/accounts/Account$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/accounts/Account$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/accounts/Account.java")
(defjava "Landroid/accounts/Account$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/accounts/Account$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/accounts/Account;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/accounts/Account;")))
        (dex-invoke-direct %new-1 "Landroid/accounts/Account;" "<init>" "(Landroid/os/Parcel;)V" in)
        %new-1))))
(defjava "Landroid/accounts/Account$1;" "newArray" "(I)[Landroid/accounts/Account;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/accounts/Account;" size))))
(defjava-class "Landroid/accounts/AccountManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/accounts/AccountManager.java")
(defjava-field "Landroid/accounts/AccountManager;" "KEY_ACCOUNT_NAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "authAccount"))
(defjava-field "Landroid/accounts/AccountManager;" "KEY_ACCOUNT_TYPE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "accountType"))
(defjava-field "Landroid/accounts/AccountManager;" "KEY_AUTHTOKEN" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "authtoken"))
(defjava-field "Landroid/accounts/AccountManager;" "KEY_INTENT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "intent"))
(defjava-field "Landroid/accounts/AccountManager;" "KEY_ERROR_CODE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "errorCode"))
(defjava-field "Landroid/accounts/AccountManager;" "KEY_ERROR_MESSAGE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "errorMessage"))
(defjava-field "Landroid/accounts/AccountManager;" "INSTANCE" "Landroid/accounts/AccountManager;" :type
  :jobject :access
  (:private :static :final))
(defjava "Landroid/accounts/AccountManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/accounts/AccountManager;" "get"
  "(Landroid/content/Context;)Landroid/accounts/AccountManager;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/accounts/AccountManager;" "INSTANCE" "Landroid/accounts/AccountManager;"))))
(defjava "Landroid/accounts/AccountManager;" "getAccounts" "()[Landroid/accounts/Account;" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/accounts/Account;" 0))))
(defjava "Landroid/accounts/AccountManager;" "getAccountsByType"
  "(Ljava/lang/String;)[Landroid/accounts/Account;"
  :ret :jarray
  :args ((type :jstring))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/accounts/Account;" 0))))
(defjava "Landroid/accounts/AccountManager;" "getAccountsByTypeAndFeatures"
  "(Ljava/lang/String;[Ljava/lang/String;Landroid/accounts/AccountManagerCallback;Landroid/os/Handler;)Landroid/accounts/AccountManagerFuture;"
  :ret :jobject
  :args ((type :jstring) (features :jarray) (callback :jobject) (handler :jobject))
  :access (:public)
  (block method
    (let
      ((future (let ((%new-1 (dex-new-instance "Landroid/accounts/AccountManager$Done;"))) (dex-invoke-direct %new-1 "Landroid/accounts/AccountManager$Done;" "<init>" "(Ljava/lang/Object;)V" (dex-new-array "[Landroid/accounts/Account;" 0)) %new-1)))
      (when
        (dex-if-nez callback)
        (dex-invoke-virtual
          (let
            ((%new-2 (dex-new-instance "Landroid/os/Handler;")))
            (dex-invoke-direct %new-2 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
              (if
                (dex-if-nez handler)
                (dex-invoke-virtual handler "Landroid/os/Handler;" "getLooper" "()Landroid/os/Looper;")
                (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;")))
            %new-2)
          "Landroid/os/Handler;"
          "post"
          "(Ljava/lang/Runnable;)Z"
          (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
            (:invoke-static "Landroid/accounts/AccountManager;" "lambda$getAccountsByTypeAndFeatures$0"
              "(Landroid/accounts/AccountManagerCallback;Landroid/accounts/AccountManagerFuture;)V")
            callback
            future)))
      (return-from method future))))
(defjava "Landroid/accounts/AccountManager;" "invalidateAuthToken" "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((account-type :jstring) (auth-token :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/accounts/AccountManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/accounts/AccountManager;" "INSTANCE" "Landroid/accounts/AccountManager;"
      (let
        ((%new-1 (dex-new-instance "Landroid/accounts/AccountManager;")))
        (dex-invoke-direct %new-1 "Landroid/accounts/AccountManager;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/accounts/AccountManager;" "lambda$getAccountsByTypeAndFeatures$0"
  "(Landroid/accounts/AccountManagerCallback;Landroid/accounts/AccountManagerFuture;)V"
  :ret :void
  :args ((callback :jobject) (future :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface callback "Landroid/accounts/AccountManagerCallback;" "run"
      "(Landroid/accounts/AccountManagerFuture;)V"
      future)))
(defjava-class "Landroid/accounts/AccountManager$Done;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/accounts/AccountManagerFuture;")
  :access (:private :static :final)
  :source "android/accounts/AccountManager.java"
  :outer "Landroid/accounts/AccountManager;")
(defjava-field "Landroid/accounts/AccountManager$Done;" "result" "Ljava/lang/Object;" :type :jobject :access
  (:private :final))
(defjava "Landroid/accounts/AccountManager$Done;" "<init>" "(Ljava/lang/Object;)V" :ret :void :args
  ((result :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/accounts/AccountManager$Done;" "result" "Ljava/lang/Object;" result)))
(defjava "Landroid/accounts/AccountManager$Done;" "cancel" "(Z)Z" :ret :jboolean :args
  ((may-interrupt-if-running :jboolean))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/accounts/AccountManager$Done;" "isCancelled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/accounts/AccountManager$Done;" "isDone" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/accounts/AccountManager$Done;" "getResult" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/accounts/AccountManager$Done;" "result" "Ljava/lang/Object;"))))
(defjava "Landroid/accounts/AccountManager$Done;" "getResult"
  "(JLjava/util/concurrent/TimeUnit;)Ljava/lang/Object;"
  :ret :jobject
  :args ((timeout :jlong) (unit :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/accounts/AccountManager$Done;" "result" "Ljava/lang/Object;"))))
(defjava-class "Landroid/accounts/AccountManagerCallback;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/accounts/AccountManagerCallback.java")
(defjava "Landroid/accounts/AccountManagerCallback;" "run" "(Landroid/accounts/AccountManagerFuture;)V" :ret
  :void :args
  ((future :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/accounts/AccountManagerFuture;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/accounts/AccountManagerFuture.java")
(defjava "Landroid/accounts/AccountManagerFuture;" "cancel" "(Z)Z" :ret :jboolean :args
  ((may-interrupt-if-running :jboolean))
  :access (:public :abstract))
(defjava "Landroid/accounts/AccountManagerFuture;" "isCancelled" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/accounts/AccountManagerFuture;" "isDone" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/accounts/AccountManagerFuture;" "getResult" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/accounts/AccountManagerFuture;" "getResult"
  "(JLjava/util/concurrent/TimeUnit;)Ljava/lang/Object;"
  :ret :jobject
  :args ((timeout :jlong) (unit :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/accounts/AuthenticatorException;" :super "Landroid/util/AndroidException;" :access
  (:public)
  :source "android/accounts/AuthenticatorException.java")
(defjava "Landroid/accounts/AuthenticatorException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "()V")))
(defjava "Landroid/accounts/AuthenticatorException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava "Landroid/accounts/AuthenticatorException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret
  :void :args
  ((message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V" message)
    (dex-invoke-virtual this "Landroid/accounts/AuthenticatorException;" "initCause"
      "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
      cause)))
(defjava "Landroid/accounts/AuthenticatorException;" "<init>" "(Ljava/lang/Exception;)V" :ret :void :args
  ((cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V"
      (if
        (dex-if-nez cause)
        (dex-invoke-virtual cause "Ljava/lang/Exception;" "toString" "()Ljava/lang/String;")
        0))
    (dex-invoke-virtual this "Landroid/accounts/AuthenticatorException;" "initCause"
      "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
      cause)))
(defjava-class "Landroid/accounts/OperationCanceledException;" :super "Landroid/util/AndroidException;" :access
  (:public)
  :source "android/accounts/OperationCanceledException.java")
(defjava "Landroid/accounts/OperationCanceledException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "()V")))
(defjava "Landroid/accounts/OperationCanceledException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava "Landroid/accounts/OperationCanceledException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V" message)
    (dex-invoke-virtual this "Landroid/accounts/OperationCanceledException;" "initCause"
      "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
      cause)))
(defjava "Landroid/accounts/OperationCanceledException;" "<init>" "(Ljava/lang/Exception;)V" :ret :void :args
  ((cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V"
      (if
        (dex-if-nez cause)
        (dex-invoke-virtual cause "Ljava/lang/Exception;" "toString" "()Ljava/lang/String;")
        0))
    (dex-invoke-virtual this "Landroid/accounts/OperationCanceledException;" "initCause"
      "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
      cause)))
