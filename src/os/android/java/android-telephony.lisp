;;;; android-telephony.lisp - Java classes of android-telephony, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/telephony/PhoneStateListener;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/telephony/PhoneStateListener.java")
(defjava-field "Landroid/telephony/PhoneStateListener;" "LISTEN_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/telephony/PhoneStateListener;" "LISTEN_SERVICE_STATE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/telephony/PhoneStateListener;" "LISTEN_SIGNAL_STRENGTH" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/telephony/PhoneStateListener;" "LISTEN_CALL_STATE" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/telephony/PhoneStateListener;" "LISTEN_DATA_CONNECTION_STATE" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/telephony/PhoneStateListener;" "LISTEN_DATA_ACTIVITY" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/telephony/PhoneStateListener;" "LISTEN_SIGNAL_STRENGTHS" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/telephony/PhoneStateListener;" "LISTEN_CELL_INFO" "I" :type :jint :access
  (:public :static :final)
  :value 1024)
(defjava "Landroid/telephony/PhoneStateListener;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/telephony/PhoneStateListener;" "<init>" "(Ljava/util/concurrent/Executor;)V" :ret :void
  :args ((executor :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/telephony/PhoneStateListener;" "onCallStateChanged" "(ILjava/lang/String;)V" :ret :void
  :args ((state :jint) (phone-number :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/telephony/PhoneStateListener;" "onSignalStrengthsChanged"
  "(Landroid/telephony/SignalStrength;)V"
  :ret :void
  :args ((signal-strength :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/telephony/PhoneStateListener;" "onDataConnectionStateChanged" "(I)V" :ret :void :args
  ((state :jint))
  :access (:public)
  (block method))
(defjava "Landroid/telephony/PhoneStateListener;" "onDataActivity" "(I)V" :ret :void :args
  ((direction :jint))
  :access (:public)
  (block method))
(defjava "Landroid/telephony/PhoneStateListener;" "onServiceStateChanged" "(Ljava/lang/Object;)V" :ret :void
  :args ((service-state :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/telephony/SignalStrength;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/telephony/SignalStrength.java")
(defjava-field "Landroid/telephony/SignalStrength;" "SIGNAL_STRENGTH_NONE_OR_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava "Landroid/telephony/SignalStrength;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/telephony/SignalStrength;" "getLevel" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/telephony/SignalStrength;" "SIGNAL_STRENGTH_NONE_OR_UNKNOWN" "I"))))
(defjava "Landroid/telephony/SignalStrength;" "isGsm" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/telephony/SubscriptionManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/telephony/SubscriptionManager.java")
(defjava-field "Landroid/telephony/SubscriptionManager;" "INVALID_SUBSCRIPTION_ID" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/telephony/SubscriptionManager;" "INVALID_SIM_SLOT_INDEX" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/telephony/SubscriptionManager;" "DEFAULT_SUBSCRIPTION_ID" "I" :type :jint :access
  (:public :static :final)
  :value 2147483647)
(defjava "Landroid/telephony/SubscriptionManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/telephony/SubscriptionManager;" "getSlotIndex" "(I)I" :ret :jint :args
  ((subscription-id :jint))
  :access (:public :static)
  (block method
    (return-from method (dex-sget "Landroid/telephony/SubscriptionManager;" "INVALID_SIM_SLOT_INDEX" "I"))))
(defjava "Landroid/telephony/SubscriptionManager;" "getDefaultSubscriptionId" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method
    (return-from method (dex-sget "Landroid/telephony/SubscriptionManager;" "INVALID_SUBSCRIPTION_ID" "I"))))
(defjava "Landroid/telephony/SubscriptionManager;" "getDefaultDataSubscriptionId" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method
    (return-from method (dex-sget "Landroid/telephony/SubscriptionManager;" "INVALID_SUBSCRIPTION_ID" "I"))))
(defjava "Landroid/telephony/SubscriptionManager;" "isValidSubscriptionId" "(I)Z" :ret :jboolean :args
  ((subscription-id :jint))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/telephony/SubscriptionManager;" "getActiveSubscriptionInfoList" "()Ljava/util/List;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/telephony/SubscriptionManager;" "getActiveSubscriptionInfoCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/telephony/TelephonyManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/telephony/TelephonyManager.java")
(defjava-field "Landroid/telephony/TelephonyManager;" "PHONE_TYPE_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/telephony/TelephonyManager;" "PHONE_TYPE_GSM" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/telephony/TelephonyManager;" "PHONE_TYPE_CDMA" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/telephony/TelephonyManager;" "PHONE_TYPE_SIP" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/telephony/TelephonyManager;" "SIM_STATE_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/telephony/TelephonyManager;" "SIM_STATE_ABSENT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/telephony/TelephonyManager;" "SIM_STATE_READY" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/telephony/TelephonyManager;" "NETWORK_TYPE_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/telephony/TelephonyManager;" "DATA_ACTIVITY_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/telephony/TelephonyManager;" "DATA_DISCONNECTED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/telephony/TelephonyManager;" "CALL_STATE_IDLE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava "Landroid/telephony/TelephonyManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/telephony/TelephonyManager;" "noPermission" "()Ljava/lang/SecurityException;" :ret :jobject
  :args ()
  :access (:private :static)
  (block method
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/SecurityException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/SecurityException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "getDeviceId: The user "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              (dex-invoke-static "Landroid/os/Process;" "myUid" "()I"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " does not meet the requirements to access device identifiers."))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/telephony/TelephonyManager;" "getDeviceId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (dex-invoke-static "Landroid/telephony/TelephonyManager;" "noPermission"
        "()Ljava/lang/SecurityException;"))))
(defjava "Landroid/telephony/TelephonyManager;" "getDeviceId" "(I)Ljava/lang/String;" :ret :jstring :args
  ((slot-index :jint))
  :access (:public)
  (block method
    (dex-throw
      (dex-invoke-static "Landroid/telephony/TelephonyManager;" "noPermission"
        "()Ljava/lang/SecurityException;"))))
(defjava "Landroid/telephony/TelephonyManager;" "getImei" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (dex-invoke-static "Landroid/telephony/TelephonyManager;" "noPermission"
        "()Ljava/lang/SecurityException;"))))
(defjava "Landroid/telephony/TelephonyManager;" "getImei" "(I)Ljava/lang/String;" :ret :jstring :args
  ((slot-index :jint))
  :access (:public)
  (block method
    (dex-throw
      (dex-invoke-static "Landroid/telephony/TelephonyManager;" "noPermission"
        "()Ljava/lang/SecurityException;"))))
(defjava "Landroid/telephony/TelephonyManager;" "getSubscriberId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (dex-invoke-static "Landroid/telephony/TelephonyManager;" "noPermission"
        "()Ljava/lang/SecurityException;"))))
(defjava "Landroid/telephony/TelephonyManager;" "getLine1Number" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/telephony/TelephonyManager;" "getPhoneType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/telephony/TelephonyManager;" "PHONE_TYPE_NONE" "I"))))
(defjava "Landroid/telephony/TelephonyManager;" "getSimState" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/telephony/TelephonyManager;" "SIM_STATE_ABSENT" "I"))))
(defjava "Landroid/telephony/TelephonyManager;" "getSimState" "(I)I" :ret :jint :args
  ((slot-index :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/telephony/TelephonyManager;" "SIM_STATE_ABSENT" "I"))))
(defjava "Landroid/telephony/TelephonyManager;" "getSimOperator" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string ""))))
(defjava "Landroid/telephony/TelephonyManager;" "getSimOperatorName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string ""))))
(defjava "Landroid/telephony/TelephonyManager;" "getSimCountryIso" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string ""))))
(defjava "Landroid/telephony/TelephonyManager;" "getNetworkOperator" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string ""))))
(defjava "Landroid/telephony/TelephonyManager;" "getNetworkOperatorName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method (return-from method (dex-const-string ""))))
(defjava "Landroid/telephony/TelephonyManager;" "getNetworkCountryIso" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method (return-from method (dex-const-string ""))))
(defjava "Landroid/telephony/TelephonyManager;" "getNetworkType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/telephony/TelephonyManager;" "NETWORK_TYPE_UNKNOWN" "I"))))
(defjava "Landroid/telephony/TelephonyManager;" "getDataNetworkType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/telephony/TelephonyManager;" "NETWORK_TYPE_UNKNOWN" "I"))))
(defjava "Landroid/telephony/TelephonyManager;" "getDataActivity" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/telephony/TelephonyManager;" "DATA_ACTIVITY_NONE" "I"))))
(defjava "Landroid/telephony/TelephonyManager;" "getDataState" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/telephony/TelephonyManager;" "DATA_DISCONNECTED" "I"))))
(defjava "Landroid/telephony/TelephonyManager;" "getCallState" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/telephony/TelephonyManager;" "CALL_STATE_IDLE" "I"))))
(defjava "Landroid/telephony/TelephonyManager;" "getSubscriptionId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/telephony/SubscriptionManager;" "INVALID_SUBSCRIPTION_ID" "I"))))
(defjava "Landroid/telephony/TelephonyManager;" "getPhoneCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/telephony/TelephonyManager;" "isNetworkRoaming" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/telephony/TelephonyManager;" "hasIccCard" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/telephony/TelephonyManager;" "isVoiceCapable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/telephony/TelephonyManager;" "isSmsCapable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/telephony/TelephonyManager;" "getSignalStrength" "()Landroid/telephony/SignalStrength;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/telephony/TelephonyManager;" "createForSubscriptionId"
  "(I)Landroid/telephony/TelephonyManager;"
  :ret :jobject
  :args ((sub-id :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/telephony/TelephonyManager;" "listen" "(Landroid/telephony/PhoneStateListener;I)V" :ret
  :void :args
  ((listener :jobject) (events :jint))
  :access (:public)
  (block method))
(defjava "Landroid/telephony/TelephonyManager;" "requestCellInfoUpdate"
  "(Ljava/util/concurrent/Executor;Landroid/telephony/TelephonyManager$CellInfoCallback;)V"
  :ret :void
  :args ((executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/telephony/TelephonyManager;" "lambda$requestCellInfoUpdate$0"
          "(Landroid/telephony/TelephonyManager$CellInfoCallback;)V")
        callback))))
(defjava "Landroid/telephony/TelephonyManager;" "lambda$requestCellInfoUpdate$0"
  "(Landroid/telephony/TelephonyManager$CellInfoCallback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual callback "Landroid/telephony/TelephonyManager$CellInfoCallback;" "onCellInfo"
      "(Ljava/util/List;)V"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/telephony/TelephonyManager$CellInfoCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/telephony/TelephonyManager.java"
  :outer "Landroid/telephony/TelephonyManager;")
(defjava-field "Landroid/telephony/TelephonyManager$CellInfoCallback;" "ERROR_TIMEOUT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/telephony/TelephonyManager$CellInfoCallback;" "ERROR_MODEM_ERROR" "I" :type :jint
  :access (:public :static :final)
  :value 2)
(defjava "Landroid/telephony/TelephonyManager$CellInfoCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/telephony/TelephonyManager$CellInfoCallback;" "onCellInfo" "(Ljava/util/List;)V" :ret :void
  :args ((cell-info :jobject))
  :access (:public :abstract))
(defjava "Landroid/telephony/TelephonyManager$CellInfoCallback;" "onError" "(ILjava/lang/Throwable;)V" :ret
  :void :args
  ((error-code :jint) (detail :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/telephony/cdma/CdmaCellLocation;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/telephony/cdma/CdmaCellLocation.java")
(defjava "Landroid/telephony/cdma/CdmaCellLocation;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/telephony/cdma/CdmaCellLocation;" "convertQuartSecToDecDegrees" "(I)D" :ret :jdouble :args
  ((quart-sec :jint))
  :access (:public :static)
  (block method
    (when
      (or
        (or
          (dex-if-nez (dex-invoke-static "Ljava/lang/Double;" "isNaN" "(D)Z" (dex-int-to-double quart-sec)))
          (dex-if-lt quart-sec -2592000))
        (dex-if-gt quart-sec 2592000))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Invalid coordiante value:"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                quart-sec)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (return-from method
      (dex-div-double (dex-int-to-double quart-sec) (dex-int-to-double (dex-mul-int 3600 4))))))
(defjava-class "Landroid/telephony/mbms/ServiceInfo;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/telephony/mbms/ServiceInfo.java")
(defjava-field "Landroid/telephony/mbms/ServiceInfo;" "names" "Ljava/util/Map;" :type :jobject :access
  (:private :final))
(defjava "Landroid/telephony/mbms/ServiceInfo;" "<init>" "(Ljava/util/Map;)V" :ret :void :args
  ((names :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/telephony/mbms/ServiceInfo;" "names" "Ljava/util/Map;"
      (dex-invoke-static "Ljava/util/Map;" "copyOf" "(Ljava/util/Map;)Ljava/util/Map;" names))))
(defjava "Landroid/telephony/mbms/ServiceInfo;" "getNamedContentLocales" "()Ljava/util/Set;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/telephony/mbms/ServiceInfo;" "names" "Ljava/util/Map;")
        "Ljava/util/Map;"
        "keySet"
        "()Ljava/util/Set;"))))
(defjava "Landroid/telephony/mbms/ServiceInfo;" "getNameForLocale"
  "(Ljava/util/Locale;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((locale :jobject))
  :access (:public)
  (block method
    (let
      ((name (dex-check-cast "Ljava/lang/String;" (dex-invoke-interface (dex-iget-object this "Landroid/telephony/mbms/ServiceInfo;" "names" "Ljava/util/Map;") "Ljava/util/Map;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" locale))))
      (when
        (dex-if-eqz name)
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/util/NoSuchElementException;")))
            (dex-invoke-direct %new-1 "Ljava/util/NoSuchElementException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "Locale not supported"))
            %new-1)))
      (return-from method name))))
