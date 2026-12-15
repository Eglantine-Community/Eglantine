;;;; android-speech.lisp - Java classes of android-speech, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/speech/RecognitionListener;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/speech/RecognitionListener.java")
(defjava "Landroid/speech/RecognitionListener;" "onReadyForSpeech" "(Landroid/os/Bundle;)V" :ret :void :args
  ((params :jobject))
  :access (:public :abstract))
(defjava "Landroid/speech/RecognitionListener;" "onBeginningOfSpeech" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Landroid/speech/RecognitionListener;" "onRmsChanged" "(F)V" :ret :void :args
  ((rmsd-b :jfloat))
  :access (:public :abstract))
(defjava "Landroid/speech/RecognitionListener;" "onBufferReceived" "([B)V" :ret :void :args
  ((buffer :jarray))
  :access (:public :abstract))
(defjava "Landroid/speech/RecognitionListener;" "onEndOfSpeech" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Landroid/speech/RecognitionListener;" "onError" "(I)V" :ret :void :args
  ((error :jint))
  :access (:public :abstract))
(defjava "Landroid/speech/RecognitionListener;" "onResults" "(Landroid/os/Bundle;)V" :ret :void :args
  ((results :jobject))
  :access (:public :abstract))
(defjava "Landroid/speech/RecognitionListener;" "onPartialResults" "(Landroid/os/Bundle;)V" :ret :void :args
  ((partial-results :jobject))
  :access (:public :abstract))
(defjava "Landroid/speech/RecognitionListener;" "onEvent" "(ILandroid/os/Bundle;)V" :ret :void :args
  ((event-type :jint) (params :jobject))
  :access (:public :abstract))
(defjava "Landroid/speech/RecognitionListener;" "onSegmentResults" "(Landroid/os/Bundle;)V" :ret :void :args
  ((segment-results :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/speech/RecognitionListener;" "onEndOfSegmentedSession" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/speech/RecognitionListener;" "onLanguageDetection" "(Landroid/os/Bundle;)V" :ret :void :args
  ((results :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/speech/RecognitionSupport;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/speech/RecognitionSupport.java")
(defjava-field "Landroid/speech/RecognitionSupport;" "installed" "Ljava/util/List;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/speech/RecognitionSupport;" "pending" "Ljava/util/List;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/speech/RecognitionSupport;" "supported" "Ljava/util/List;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/speech/RecognitionSupport;" "online" "Ljava/util/List;" :type :jobject :access
  (:private :final))
(defjava "Landroid/speech/RecognitionSupport;" "<init>"
  "(Ljava/util/List;Ljava/util/List;Ljava/util/List;Ljava/util/List;)V"
  :ret :void
  :args ((installed :jobject) (pending :jobject) (supported :jobject) (online :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/speech/RecognitionSupport;" "installed" "Ljava/util/List;" installed)
    (dex-iput-object this "Landroid/speech/RecognitionSupport;" "pending" "Ljava/util/List;" pending)
    (dex-iput-object this "Landroid/speech/RecognitionSupport;" "supported" "Ljava/util/List;" supported)
    (dex-iput-object this "Landroid/speech/RecognitionSupport;" "online" "Ljava/util/List;" online)))
(defjava "Landroid/speech/RecognitionSupport;" "getInstalledOnDeviceLanguages" "()Ljava/util/List;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/speech/RecognitionSupport;" "installed" "Ljava/util/List;"))))
(defjava "Landroid/speech/RecognitionSupport;" "getPendingOnDeviceLanguages" "()Ljava/util/List;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/speech/RecognitionSupport;" "pending" "Ljava/util/List;"))))
(defjava "Landroid/speech/RecognitionSupport;" "getSupportedOnDeviceLanguages" "()Ljava/util/List;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/speech/RecognitionSupport;" "supported" "Ljava/util/List;"))))
(defjava "Landroid/speech/RecognitionSupport;" "getOnlineLanguages" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/speech/RecognitionSupport;" "online" "Ljava/util/List;"))))
(defjava "Landroid/speech/RecognitionSupport;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/speech/RecognitionSupport;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/speech/RecognitionSupportCallback;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/speech/RecognitionSupportCallback.java")
(defjava "Landroid/speech/RecognitionSupportCallback;" "onSupportResult"
  "(Landroid/speech/RecognitionSupport;)V"
  :ret :void
  :args ((recognition-support :jobject))
  :access (:public :abstract))
(defjava "Landroid/speech/RecognitionSupportCallback;" "onError" "(I)V" :ret :void :args
  ((error :jint))
  :access (:public :abstract))
(defjava-class "Landroid/speech/SpeechRecognizer;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/speech/SpeechRecognizer.java")
(defjava-field "Landroid/speech/SpeechRecognizer;" "RESULTS_RECOGNITION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "results_recognition"))
(defjava-field "Landroid/speech/SpeechRecognizer;" "CONFIDENCE_SCORES" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "confidence_scores"))
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_NETWORK_TIMEOUT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_NETWORK" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_AUDIO" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_SERVER" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_CLIENT" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_SPEECH_TIMEOUT" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_NO_MATCH" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_RECOGNIZER_BUSY" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_INSUFFICIENT_PERMISSIONS" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_TOO_MANY_REQUESTS" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_SERVER_DISCONNECTED" "I" :type :jint :access
  (:public :static :final)
  :value 11)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_LANGUAGE_NOT_SUPPORTED" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_LANGUAGE_UNAVAILABLE" "I" :type :jint :access
  (:public :static :final)
  :value 13)
(defjava-field "Landroid/speech/SpeechRecognizer;" "ERROR_CANNOT_CHECK_SUPPORT" "I" :type :jint :access
  (:public :static :final)
  :value 14)
(defjava-field "Landroid/speech/SpeechRecognizer;" "main" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/speech/SpeechRecognizer;" "listener" "Landroid/speech/RecognitionListener;" :type
  :jobject :access
  (:private))
(defjava "Landroid/speech/SpeechRecognizer;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/speech/SpeechRecognizer;" "main" "Landroid/os/Handler;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
          (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
        %new-1))))
(defjava "Landroid/speech/SpeechRecognizer;" "isRecognitionAvailable" "(Landroid/content/Context;)Z" :ret
  :jboolean :args
  ((context :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/speech/SpeechRecognizer;" "isOnDeviceRecognitionAvailable" "(Landroid/content/Context;)Z"
  :ret :jboolean
  :args ((context :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/speech/SpeechRecognizer;" "createSpeechRecognizer"
  "(Landroid/content/Context;)Landroid/speech/SpeechRecognizer;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/speech/SpeechRecognizer;")))
        (dex-invoke-direct %new-1 "Landroid/speech/SpeechRecognizer;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/speech/SpeechRecognizer;" "createSpeechRecognizer"
  "(Landroid/content/Context;Landroid/content/ComponentName;)Landroid/speech/SpeechRecognizer;"
  :ret :jobject
  :args ((context :jobject) (service-component :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/speech/SpeechRecognizer;")))
        (dex-invoke-direct %new-1 "Landroid/speech/SpeechRecognizer;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/speech/SpeechRecognizer;" "createOnDeviceSpeechRecognizer"
  "(Landroid/content/Context;)Landroid/speech/SpeechRecognizer;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/speech/SpeechRecognizer;")))
        (dex-invoke-direct %new-1 "Landroid/speech/SpeechRecognizer;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/speech/SpeechRecognizer;" "setRecognitionListener" "(Landroid/speech/RecognitionListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/speech/SpeechRecognizer;" "listener" "Landroid/speech/RecognitionListener;"
      listener)))
(defjava "Landroid/speech/SpeechRecognizer;" "startListening" "(Landroid/content/Intent;)V" :ret :void :args
  ((recognizer-intent :jobject))
  :access (:public)
  (block method
    (let
      ((l (dex-iget-object this "Landroid/speech/SpeechRecognizer;" "listener" "Landroid/speech/RecognitionListener;")))
      (when
        (dex-if-nez l)
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/speech/SpeechRecognizer;" "main" "Landroid/os/Handler;")
          "Landroid/os/Handler;"
          "post"
          "(Ljava/lang/Runnable;)Z"
          (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
            (:invoke-static "Landroid/speech/SpeechRecognizer;" "lambda$startListening$0"
              "(Landroid/speech/RecognitionListener;)V")
            l))))))
(defjava "Landroid/speech/SpeechRecognizer;" "stopListening" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/speech/SpeechRecognizer;" "cancel" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/speech/SpeechRecognizer;" "destroy" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/speech/SpeechRecognizer;" "listener" "Landroid/speech/RecognitionListener;"
      0)))
(defjava "Landroid/speech/SpeechRecognizer;" "checkRecognitionSupport"
  "(Landroid/content/Intent;Ljava/util/concurrent/Executor;Landroid/speech/RecognitionSupportCallback;)V"
  :ret :void
  :args ((recognizer-intent :jobject) (executor :jobject) (support-listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/speech/SpeechRecognizer;" "lambda$checkRecognitionSupport$1"
          "(Landroid/speech/RecognitionSupportCallback;)V")
        support-listener))))
(defjava "Landroid/speech/SpeechRecognizer;" "triggerModelDownload" "(Landroid/content/Intent;)V" :ret :void
  :args ((recognizer-intent :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/speech/SpeechRecognizer;" "lambda$startListening$0"
  "(Landroid/speech/RecognitionListener;)V"
  :ret :void
  :args ((l :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface l "Landroid/speech/RecognitionListener;" "onError" "(I)V"
      (dex-sget "Landroid/speech/SpeechRecognizer;" "ERROR_CLIENT" "I"))))
(defjava "Landroid/speech/SpeechRecognizer;" "lambda$checkRecognitionSupport$1"
  "(Landroid/speech/RecognitionSupportCallback;)V"
  :ret :void
  :args ((support-listener :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface support-listener "Landroid/speech/RecognitionSupportCallback;" "onError" "(I)V"
      (dex-sget "Landroid/speech/SpeechRecognizer;" "ERROR_CANNOT_CHECK_SUPPORT" "I"))))
