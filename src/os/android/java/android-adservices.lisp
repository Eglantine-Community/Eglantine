;;;; android-adservices.lisp - Java classes of android-adservices, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/adservices/adid/AdId;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/adservices/adid/AdId.java")
(defjava-field "Landroid/adservices/adid/AdId;" "ZERO_OUT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "00000000-0000-0000-0000-000000000000"))
(defjava-field "Landroid/adservices/adid/AdId;" "adId" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/adservices/adid/AdId;" "limitAdTracking" "Z" :type :jboolean :access
  (:private :final))
(defjava "Landroid/adservices/adid/AdId;" "<init>" "(Ljava/lang/String;Z)V" :ret :void :args
  ((ad-id :jstring) (is-limit-ad-tracking-enabled :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/adid/AdId;" "adId" "Ljava/lang/String;" ad-id)
    (dex-iput-boolean this "Landroid/adservices/adid/AdId;" "limitAdTracking" "Z" is-limit-ad-tracking-enabled)))
(defjava "Landroid/adservices/adid/AdId;" "getAdId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/adservices/adid/AdId;" "adId" "Ljava/lang/String;"))))
(defjava "Landroid/adservices/adid/AdId;" "isLimitAdTrackingEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/adservices/adid/AdId;" "limitAdTracking" "Z"))))
(defjava "Landroid/adservices/adid/AdId;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/adservices/adid/AdId;"))
                  (progn (setq a (dex-check-cast "Landroid/adservices/adid/AdId;" %object-1)) t)))
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/adservices/adid/AdId;" "adId" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  (dex-iget-object a "Landroid/adservices/adid/AdId;" "adId" "Ljava/lang/String;"))))
            (dex-if-eq
              (dex-iget-boolean this "Landroid/adservices/adid/AdId;" "limitAdTracking" "Z")
              (dex-iget-boolean a "Landroid/adservices/adid/AdId;" "limitAdTracking" "Z"))))))))
(defjava "Landroid/adservices/adid/AdId;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-mul-int
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/adservices/adid/AdId;" "adId" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "hashCode"
            "()I")
          2)
        (if (dex-if-nez (dex-iget-boolean this "Landroid/adservices/adid/AdId;" "limitAdTracking" "Z")) 1 0)))))
(defjava-class "Landroid/adservices/adid/AdIdManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/adservices/adid/AdIdManager.java")
(defjava "Landroid/adservices/adid/AdIdManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/adid/AdIdManager;" "get"
  "(Landroid/content/Context;)Landroid/adservices/adid/AdIdManager;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/adid/AdIdManager;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/adid/AdIdManager;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/adservices/adid/AdIdManager;" "getAdId"
  "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/adid/AdIdManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      callback)))
(defjava "Landroid/adservices/adid/AdIdManager;" "unavailable"
  "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((executor :jobject) (receiver :jobject))
  :access (:private :static)
  (block method
    (when (dex-if-eqz receiver) (return-from method))
    (let
      ((r (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V" (:invoke-static "Landroid/adservices/adid/AdIdManager;" "lambda$unavailable$0" "(Landroid/os/OutcomeReceiver;)V") receiver)))
      (if
        (dex-if-nez executor)
        (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V" r)
        (dex-invoke-interface r "Ljava/lang/Runnable;" "run" "()V")))))
(defjava "Landroid/adservices/adid/AdIdManager;" "lambda$unavailable$0" "(Landroid/os/OutcomeReceiver;)V" :ret
  :void :args
  ((receiver :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface receiver "Landroid/os/OutcomeReceiver;" "onError" "(Ljava/lang/Throwable;)V"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "AdServices is not available"))
        %new-1))))
(defjava-class "Landroid/adservices/adselection/AdSelectionConfig;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/adservices/adselection/AdSelectionConfig.java")
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig;" "seller"
  "Landroid/adservices/common/AdTechIdentifier;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig;" "decisionLogicUri" "Landroid/net/Uri;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig;" "trustedScoringSignalsUri"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig;" "buyers" "Ljava/util/List;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig;" "adSelectionSignals"
  "Landroid/adservices/common/AdSelectionSignals;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig;" "sellerSignals"
  "Landroid/adservices/common/AdSelectionSignals;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig;" "perBuyerSignals" "Ljava/util/Map;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/adservices/adselection/AdSelectionConfig;" "<init>"
  "(Landroid/adservices/adselection/AdSelectionConfig$Builder;)V"
  :ret :void
  :args ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig;" "seller"
      "Landroid/adservices/common/AdTechIdentifier;"
      (dex-iget-object b "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "seller"
        "Landroid/adservices/common/AdTechIdentifier;"))
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig;" "decisionLogicUri"
      "Landroid/net/Uri;"
      (dex-iget-object b "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "decisionLogicUri"
        "Landroid/net/Uri;"))
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig;" "trustedScoringSignalsUri"
      "Landroid/net/Uri;"
      (dex-iget-object b "Landroid/adservices/adselection/AdSelectionConfig$Builder;"
        "trustedScoringSignalsUri"
        "Landroid/net/Uri;"))
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig;" "buyers" "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
        (dex-iget-object b "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "buyers"
          "Ljava/util/List;")))
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig;" "adSelectionSignals"
      "Landroid/adservices/common/AdSelectionSignals;"
      (dex-iget-object b "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "adSelectionSignals"
        "Landroid/adservices/common/AdSelectionSignals;"))
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig;" "sellerSignals"
      "Landroid/adservices/common/AdSelectionSignals;"
      (dex-iget-object b "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "sellerSignals"
        "Landroid/adservices/common/AdSelectionSignals;"))
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig;" "perBuyerSignals"
      "Ljava/util/Map;"
      (dex-invoke-static "Ljava/util/Map;" "copyOf" "(Ljava/util/Map;)Ljava/util/Map;"
        (dex-iget-object b "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "perBuyerSignals"
          "Ljava/util/Map;")))))
(defjava "Landroid/adservices/adselection/AdSelectionConfig;" "getSeller"
  "()Landroid/adservices/common/AdTechIdentifier;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/adselection/AdSelectionConfig;" "seller"
        "Landroid/adservices/common/AdTechIdentifier;"))))
(defjava "Landroid/adservices/adselection/AdSelectionConfig;" "getDecisionLogicUri" "()Landroid/net/Uri;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/adselection/AdSelectionConfig;" "decisionLogicUri"
        "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/adselection/AdSelectionConfig;" "getCustomAudienceBuyers" "()Ljava/util/List;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/adselection/AdSelectionConfig;" "buyers" "Ljava/util/List;"))))
(defjava "Landroid/adservices/adselection/AdSelectionConfig;" "getAdSelectionSignals"
  "()Landroid/adservices/common/AdSelectionSignals;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/adselection/AdSelectionConfig;" "adSelectionSignals"
        "Landroid/adservices/common/AdSelectionSignals;"))))
(defjava "Landroid/adservices/adselection/AdSelectionConfig;" "getSellerSignals"
  "()Landroid/adservices/common/AdSelectionSignals;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/adselection/AdSelectionConfig;" "sellerSignals"
        "Landroid/adservices/common/AdSelectionSignals;"))))
(defjava "Landroid/adservices/adselection/AdSelectionConfig;" "getPerBuyerSignals" "()Ljava/util/Map;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/adselection/AdSelectionConfig;" "perBuyerSignals"
        "Ljava/util/Map;"))))
(defjava "Landroid/adservices/adselection/AdSelectionConfig;" "getTrustedScoringSignalsUri"
  "()Landroid/net/Uri;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/adselection/AdSelectionConfig;" "trustedScoringSignalsUri"
        "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/adselection/AdSelectionConfig;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/adservices/adselection/AdSelectionConfig;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret
  :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/adservices/adselection/AdSelectionConfig;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/adservices/adselection/AdSelectionConfig;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/adselection/AdSelectionConfig$1;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/adselection/AdSelectionConfig$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/adservices/adselection/AdSelectionConfig$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/adservices/adselection/AdSelectionConfig.java")
(defjava "Landroid/adservices/adselection/AdSelectionConfig$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/adselection/AdSelectionConfig$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/adservices/adselection/AdSelectionConfig;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/adservices/adselection/AdSelectionConfig;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/adservices/adselection/AdSelectionConfig$1;" "newArray"
  "(I)[Landroid/adservices/adselection/AdSelectionConfig;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/adservices/adselection/AdSelectionConfig;" size))))
(defjava-class "Landroid/adservices/adselection/AdSelectionConfig$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/adservices/adselection/AdSelectionConfig.java"
  :outer "Landroid/adservices/adselection/AdSelectionConfig;")
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "seller"
  "Landroid/adservices/common/AdTechIdentifier;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "decisionLogicUri"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "trustedScoringSignalsUri"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "buyers" "Ljava/util/List;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "adSelectionSignals"
  "Landroid/adservices/common/AdSelectionSignals;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "sellerSignals"
  "Landroid/adservices/common/AdSelectionSignals;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "perBuyerSignals" "Ljava/util/Map;"
  :type :jobject
  :access (:private))
(defjava "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "buyers"
      "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;"))
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "adSelectionSignals"
      "Landroid/adservices/common/AdSelectionSignals;"
      (dex-sget-object "Landroid/adservices/common/AdSelectionSignals;" "EMPTY"
        "Landroid/adservices/common/AdSelectionSignals;"))
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "sellerSignals"
      "Landroid/adservices/common/AdSelectionSignals;"
      (dex-sget-object "Landroid/adservices/common/AdSelectionSignals;" "EMPTY"
        "Landroid/adservices/common/AdSelectionSignals;"))
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "perBuyerSignals"
      "Ljava/util/Map;"
      (dex-invoke-static "Ljava/util/Map;" "of" "()Ljava/util/Map;"))))
(defjava "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "setSeller"
  "(Landroid/adservices/common/AdTechIdentifier;)Landroid/adservices/adselection/AdSelectionConfig$Builder;"
  :ret :jobject
  :args ((seller :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "seller"
      "Landroid/adservices/common/AdTechIdentifier;"
      seller)
    (return-from method this)))
(defjava "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "setDecisionLogicUri"
  "(Landroid/net/Uri;)Landroid/adservices/adselection/AdSelectionConfig$Builder;"
  :ret :jobject
  :args ((uri :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "decisionLogicUri"
      "Landroid/net/Uri;"
      uri)
    (return-from method this)))
(defjava "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "setCustomAudienceBuyers"
  "(Ljava/util/List;)Landroid/adservices/adselection/AdSelectionConfig$Builder;"
  :ret :jobject
  :args ((custom-audience-buyers :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "buyers"
      "Ljava/util/List;"
      custom-audience-buyers)
    (return-from method this)))
(defjava "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "setAdSelectionSignals"
  "(Landroid/adservices/common/AdSelectionSignals;)Landroid/adservices/adselection/AdSelectionConfig$Builder;"
  :ret :jobject
  :args ((signals :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "adSelectionSignals"
      "Landroid/adservices/common/AdSelectionSignals;"
      signals)
    (return-from method this)))
(defjava "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "setSellerSignals"
  "(Landroid/adservices/common/AdSelectionSignals;)Landroid/adservices/adselection/AdSelectionConfig$Builder;"
  :ret :jobject
  :args ((signals :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "sellerSignals"
      "Landroid/adservices/common/AdSelectionSignals;"
      signals)
    (return-from method this)))
(defjava "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "setPerBuyerSignals"
  "(Ljava/util/Map;)Landroid/adservices/adselection/AdSelectionConfig$Builder;"
  :ret :jobject
  :args ((signals :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "perBuyerSignals"
      "Ljava/util/Map;"
      signals)
    (return-from method this)))
(defjava "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "setTrustedScoringSignalsUri"
  "(Landroid/net/Uri;)Landroid/adservices/adselection/AdSelectionConfig$Builder;"
  :ret :jobject
  :args ((uri :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionConfig$Builder;"
      "trustedScoringSignalsUri"
      "Landroid/net/Uri;"
      uri)
    (return-from method this)))
(defjava "Landroid/adservices/adselection/AdSelectionConfig$Builder;" "build"
  "()Landroid/adservices/adselection/AdSelectionConfig;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/adselection/AdSelectionConfig;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/adselection/AdSelectionConfig;" "<init>"
          "(Landroid/adservices/adselection/AdSelectionConfig$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/adservices/adselection/AdSelectionManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/adservices/adselection/AdSelectionManager.java")
(defjava "Landroid/adservices/adselection/AdSelectionManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/adselection/AdSelectionManager;" "get"
  "(Landroid/content/Context;)Landroid/adservices/adselection/AdSelectionManager;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/adselection/AdSelectionManager;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/adselection/AdSelectionManager;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/adservices/adselection/AdSelectionManager;" "selectAds"
  "(Landroid/adservices/adselection/AdSelectionConfig;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((ad-selection-config :jobject) (executor :jobject) (receiver :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/adselection/AdSelectionManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      receiver)))
(defjava "Landroid/adservices/adselection/AdSelectionManager;" "reportImpression"
  "(Landroid/adservices/adselection/ReportImpressionRequest;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((request :jobject) (executor :jobject) (receiver :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/adselection/AdSelectionManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      receiver)))
(defjava "Landroid/adservices/adselection/AdSelectionManager;" "unavailable"
  "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((executor :jobject) (receiver :jobject))
  :access (:private :static)
  (block method
    (when (dex-if-eqz receiver) (return-from method))
    (let
      ((r (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V" (:invoke-static "Landroid/adservices/adselection/AdSelectionManager;" "lambda$unavailable$0" "(Landroid/os/OutcomeReceiver;)V") receiver)))
      (if
        (dex-if-nez executor)
        (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V" r)
        (dex-invoke-interface r "Ljava/lang/Runnable;" "run" "()V")))))
(defjava "Landroid/adservices/adselection/AdSelectionManager;" "lambda$unavailable$0"
  "(Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((receiver :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface receiver "Landroid/os/OutcomeReceiver;" "onError" "(Ljava/lang/Throwable;)V"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "AdServices is not available"))
        %new-1))))
(defjava-class "Landroid/adservices/adselection/AdSelectionOutcome;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/adservices/adselection/AdSelectionOutcome.java")
(defjava-field "Landroid/adservices/adselection/AdSelectionOutcome;" "id" "J" :type :jlong :access
  (:private :final))
(defjava-field "Landroid/adservices/adselection/AdSelectionOutcome;" "renderUri" "Landroid/net/Uri;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/adservices/adselection/AdSelectionOutcome;" "<init>" "(JLandroid/net/Uri;)V" :ret :void
  :args ((id :jlong) (render-uri :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/adservices/adselection/AdSelectionOutcome;" "id" "J" id)
    (dex-iput-object this "Landroid/adservices/adselection/AdSelectionOutcome;" "renderUri" "Landroid/net/Uri;"
      render-uri)))
(defjava "Landroid/adservices/adselection/AdSelectionOutcome;" "getAdSelectionId" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/adservices/adselection/AdSelectionOutcome;" "id" "J"))))
(defjava "Landroid/adservices/adselection/AdSelectionOutcome;" "getRenderUri" "()Landroid/net/Uri;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/adselection/AdSelectionOutcome;" "renderUri"
        "Landroid/net/Uri;"))))
(defjava-class "Landroid/adservices/adselection/ReportImpressionRequest;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/adservices/adselection/ReportImpressionRequest.java")
(defjava-field "Landroid/adservices/adselection/ReportImpressionRequest;" "adSelectionId" "J" :type :jlong
  :access (:private :final))
(defjava-field "Landroid/adservices/adselection/ReportImpressionRequest;" "config"
  "Landroid/adservices/adselection/AdSelectionConfig;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/adservices/adselection/ReportImpressionRequest;" "<init>"
  "(JLandroid/adservices/adselection/AdSelectionConfig;)V"
  :ret :void
  :args ((ad-selection-id :jlong) (ad-selection-config :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/adservices/adselection/ReportImpressionRequest;" "adSelectionId" "J"
      ad-selection-id)
    (dex-iput-object this "Landroid/adservices/adselection/ReportImpressionRequest;" "config"
      "Landroid/adservices/adselection/AdSelectionConfig;"
      ad-selection-config)))
(defjava "Landroid/adservices/adselection/ReportImpressionRequest;" "getAdSelectionId" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-wide this "Landroid/adservices/adselection/ReportImpressionRequest;" "adSelectionId" "J"))))
(defjava "Landroid/adservices/adselection/ReportImpressionRequest;" "getAdSelectionConfig"
  "()Landroid/adservices/adselection/AdSelectionConfig;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/adselection/ReportImpressionRequest;" "config"
        "Landroid/adservices/adselection/AdSelectionConfig;"))))
(defjava-class "Landroid/adservices/appsetid/AppSetId;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/adservices/appsetid/AppSetId.java")
(defjava-field "Landroid/adservices/appsetid/AppSetId;" "SCOPE_APP" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/adservices/appsetid/AppSetId;" "SCOPE_DEVELOPER" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/adservices/appsetid/AppSetId;" "id" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/adservices/appsetid/AppSetId;" "scope" "I" :type :jint :access (:private :final))
(defjava "Landroid/adservices/appsetid/AppSetId;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((app-set-id :jstring) (app-set-id-scope :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/appsetid/AppSetId;" "id" "Ljava/lang/String;" app-set-id)
    (dex-iput this "Landroid/adservices/appsetid/AppSetId;" "scope" "I" app-set-id-scope)))
(defjava "Landroid/adservices/appsetid/AppSetId;" "getId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/appsetid/AppSetId;" "id" "Ljava/lang/String;"))))
(defjava "Landroid/adservices/appsetid/AppSetId;" "getScope" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/adservices/appsetid/AppSetId;" "scope" "I"))))
(defjava "Landroid/adservices/appsetid/AppSetId;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/adservices/appsetid/AppSetId;"))
                  (progn (setq a (dex-check-cast "Landroid/adservices/appsetid/AppSetId;" %object-1)) t)))
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/adservices/appsetid/AppSetId;" "id" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  (dex-iget-object a "Landroid/adservices/appsetid/AppSetId;" "id" "Ljava/lang/String;"))))
            (dex-if-eq
              (dex-iget this "Landroid/adservices/appsetid/AppSetId;" "scope" "I")
              (dex-iget a "Landroid/adservices/appsetid/AppSetId;" "scope" "I"))))))))
(defjava "Landroid/adservices/appsetid/AppSetId;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-mul-int
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/adservices/appsetid/AppSetId;" "id" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "hashCode"
            "()I")
          31)
        (dex-iget this "Landroid/adservices/appsetid/AppSetId;" "scope" "I")))))
(defjava-class "Landroid/adservices/appsetid/AppSetIdManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/adservices/appsetid/AppSetIdManager.java")
(defjava "Landroid/adservices/appsetid/AppSetIdManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/appsetid/AppSetIdManager;" "get"
  "(Landroid/content/Context;)Landroid/adservices/appsetid/AppSetIdManager;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/appsetid/AppSetIdManager;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/appsetid/AppSetIdManager;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/adservices/appsetid/AppSetIdManager;" "getAppSetId"
  "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/appsetid/AppSetIdManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      callback)))
(defjava "Landroid/adservices/appsetid/AppSetIdManager;" "unavailable"
  "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((executor :jobject) (receiver :jobject))
  :access (:private :static)
  (block method
    (when (dex-if-eqz receiver) (return-from method))
    (let
      ((r (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V" (:invoke-static "Landroid/adservices/appsetid/AppSetIdManager;" "lambda$unavailable$0" "(Landroid/os/OutcomeReceiver;)V") receiver)))
      (if
        (dex-if-nez executor)
        (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V" r)
        (dex-invoke-interface r "Ljava/lang/Runnable;" "run" "()V")))))
(defjava "Landroid/adservices/appsetid/AppSetIdManager;" "lambda$unavailable$0"
  "(Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((receiver :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface receiver "Landroid/os/OutcomeReceiver;" "onError" "(Ljava/lang/Throwable;)V"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "AdServices is not available"))
        %new-1))))
(defjava-class "Landroid/adservices/common/AdData;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/adservices/common/AdData.java")
(defjava-field "Landroid/adservices/common/AdData;" "renderUri" "Landroid/net/Uri;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/adservices/common/AdData;" "metadata" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/adservices/common/AdData;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/adservices/common/AdData;" "<init>" "(Landroid/net/Uri;Ljava/lang/String;)V" :ret :void
  :args ((render-uri :jobject) (metadata :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/common/AdData;" "renderUri" "Landroid/net/Uri;" render-uri)
    (dex-iput-object this "Landroid/adservices/common/AdData;" "metadata" "Ljava/lang/String;" metadata)))
(defjava "Landroid/adservices/common/AdData;" "getRenderUri" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/common/AdData;" "renderUri" "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/common/AdData;" "getMetadata" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/common/AdData;" "metadata" "Ljava/lang/String;"))))
(defjava "Landroid/adservices/common/AdData;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/adservices/common/AdData;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/adservices/common/AdData;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/adservices/common/AdData;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/common/AdData$1;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/common/AdData$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/adservices/common/AdData$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/adservices/common/AdData.java")
(defjava "Landroid/adservices/common/AdData$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/common/AdData$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/adservices/common/AdData;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/adservices/common/AdData;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/adservices/common/AdData$1;" "newArray" "(I)[Landroid/adservices/common/AdData;" :ret
  :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/adservices/common/AdData;" size))))
(defjava-class "Landroid/adservices/common/AdData$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/adservices/common/AdData.java"
  :outer "Landroid/adservices/common/AdData;")
(defjava-field "Landroid/adservices/common/AdData$Builder;" "renderUri" "Landroid/net/Uri;" :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/common/AdData$Builder;" "metadata" "Ljava/lang/String;" :type :jstring
  :access (:private))
(defjava "Landroid/adservices/common/AdData$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/common/AdData$Builder;" "setRenderUri"
  "(Landroid/net/Uri;)Landroid/adservices/common/AdData$Builder;"
  :ret :jobject
  :args ((render-uri :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/common/AdData$Builder;" "renderUri" "Landroid/net/Uri;"
      render-uri)
    (return-from method this)))
(defjava "Landroid/adservices/common/AdData$Builder;" "setMetadata"
  "(Ljava/lang/String;)Landroid/adservices/common/AdData$Builder;"
  :ret :jobject
  :args ((metadata :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/common/AdData$Builder;" "metadata" "Ljava/lang/String;" metadata)
    (return-from method this)))
(defjava "Landroid/adservices/common/AdData$Builder;" "build" "()Landroid/adservices/common/AdData;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/common/AdData;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/common/AdData;" "<init>"
          "(Landroid/net/Uri;Ljava/lang/String;)V"
          (dex-iget-object this "Landroid/adservices/common/AdData$Builder;" "renderUri" "Landroid/net/Uri;")
          (dex-iget-object this "Landroid/adservices/common/AdData$Builder;" "metadata" "Ljava/lang/String;"))
        %new-1))))
(defjava-class "Landroid/adservices/common/AdSelectionSignals;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/adservices/common/AdSelectionSignals.java")
(defjava-field "Landroid/adservices/common/AdSelectionSignals;" "EMPTY"
  "Landroid/adservices/common/AdSelectionSignals;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/adservices/common/AdSelectionSignals;" "signals" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/adservices/common/AdSelectionSignals;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/adservices/common/AdSelectionSignals;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((signals :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/common/AdSelectionSignals;" "signals" "Ljava/lang/String;"
      signals)))
(defjava "Landroid/adservices/common/AdSelectionSignals;" "fromString"
  "(Ljava/lang/String;)Landroid/adservices/common/AdSelectionSignals;"
  :ret :jobject
  :args ((source :jstring))
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz source)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "source"))
          %new-1)))
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/adservices/common/AdSelectionSignals;")))
        (dex-invoke-direct %new-2 "Landroid/adservices/common/AdSelectionSignals;" "<init>"
          "(Ljava/lang/String;)V"
          source)
        %new-2))))
(defjava "Landroid/adservices/common/AdSelectionSignals;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/common/AdSelectionSignals;" "signals" "Ljava/lang/String;"))))
(defjava "Landroid/adservices/common/AdSelectionSignals;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                (dex-if-nez (dex-instance-of %object-1 "Landroid/adservices/common/AdSelectionSignals;"))
                (progn (setq s (dex-check-cast "Landroid/adservices/common/AdSelectionSignals;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/adservices/common/AdSelectionSignals;" "signals"
                  "Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object s "Landroid/adservices/common/AdSelectionSignals;" "signals"
                  "Ljava/lang/String;")))))))))
(defjava "Landroid/adservices/common/AdSelectionSignals;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/adservices/common/AdSelectionSignals;" "signals" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "hashCode"
        "()I"))))
(defjava "Landroid/adservices/common/AdSelectionSignals;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/adservices/common/AdSelectionSignals;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/adservices/common/AdSelectionSignals;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/adservices/common/AdSelectionSignals;" "EMPTY"
      "Landroid/adservices/common/AdSelectionSignals;"
      (dex-invoke-static "Landroid/adservices/common/AdSelectionSignals;" "fromString"
        "(Ljava/lang/String;)Landroid/adservices/common/AdSelectionSignals;"
        (dex-const-string "{}")))
    (dex-sput-object "Landroid/adservices/common/AdSelectionSignals;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/common/AdSelectionSignals$1;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/common/AdSelectionSignals$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/adservices/common/AdSelectionSignals$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/adservices/common/AdSelectionSignals.java")
(defjava "Landroid/adservices/common/AdSelectionSignals$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/common/AdSelectionSignals$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/adservices/common/AdSelectionSignals;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/adservices/common/AdSelectionSignals;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/adservices/common/AdSelectionSignals$1;" "newArray"
  "(I)[Landroid/adservices/common/AdSelectionSignals;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/adservices/common/AdSelectionSignals;" size))))
(defjava-class "Landroid/adservices/common/AdTechIdentifier;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/adservices/common/AdTechIdentifier.java")
(defjava-field "Landroid/adservices/common/AdTechIdentifier;" "id" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/adservices/common/AdTechIdentifier;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/adservices/common/AdTechIdentifier;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((id :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/common/AdTechIdentifier;" "id" "Ljava/lang/String;" id)))
(defjava "Landroid/adservices/common/AdTechIdentifier;" "fromString"
  "(Ljava/lang/String;)Landroid/adservices/common/AdTechIdentifier;"
  :ret :jobject
  :args ((source :jstring))
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz source)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "source"))
          %new-1)))
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/adservices/common/AdTechIdentifier;")))
        (dex-invoke-direct %new-2 "Landroid/adservices/common/AdTechIdentifier;" "<init>"
          "(Ljava/lang/String;)V"
          source)
        %new-2))))
(defjava "Landroid/adservices/common/AdTechIdentifier;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/common/AdTechIdentifier;" "id" "Ljava/lang/String;"))))
(defjava "Landroid/adservices/common/AdTechIdentifier;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((t% 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/adservices/common/AdTechIdentifier;"))
                (progn (setq t% (dex-check-cast "Landroid/adservices/common/AdTechIdentifier;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/adservices/common/AdTechIdentifier;" "id" "Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object t% "Landroid/adservices/common/AdTechIdentifier;" "id" "Ljava/lang/String;")))))))))
(defjava "Landroid/adservices/common/AdTechIdentifier;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/adservices/common/AdTechIdentifier;" "id" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "hashCode"
        "()I"))))
(defjava "Landroid/adservices/common/AdTechIdentifier;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/adservices/common/AdTechIdentifier;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/adservices/common/AdTechIdentifier;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/adservices/common/AdTechIdentifier;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/common/AdTechIdentifier$1;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/common/AdTechIdentifier$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/adservices/common/AdTechIdentifier$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/adservices/common/AdTechIdentifier.java")
(defjava "Landroid/adservices/common/AdTechIdentifier$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/common/AdTechIdentifier$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/adservices/common/AdTechIdentifier;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/adservices/common/AdTechIdentifier;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/adservices/common/AdTechIdentifier$1;" "newArray"
  "(I)[Landroid/adservices/common/AdTechIdentifier;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/adservices/common/AdTechIdentifier;" size))))
(defjava-class "Landroid/adservices/customaudience/CustomAudience;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/adservices/customaudience/CustomAudience.java")
(defjava-field "Landroid/adservices/customaudience/CustomAudience;" "buyer"
  "Landroid/adservices/common/AdTechIdentifier;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/customaudience/CustomAudience;" "name" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/adservices/customaudience/CustomAudience;" "activationTime" "Ljava/time/Instant;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/customaudience/CustomAudience;" "expirationTime" "Ljava/time/Instant;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/customaudience/CustomAudience;" "dailyUpdateUri" "Landroid/net/Uri;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/adservices/customaudience/CustomAudience;" "biddingLogicUri" "Landroid/net/Uri;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/adservices/customaudience/CustomAudience;" "userBiddingSignals"
  "Landroid/adservices/common/AdSelectionSignals;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/customaudience/CustomAudience;" "trustedBiddingData"
  "Landroid/adservices/customaudience/TrustedBiddingData;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/customaudience/CustomAudience;" "ads" "Ljava/util/List;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/customaudience/CustomAudience;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "<init>"
  "(Landroid/adservices/customaudience/CustomAudience$Builder;)V"
  :ret :void
  :args ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience;" "buyer"
      "Landroid/adservices/common/AdTechIdentifier;"
      (dex-iget-object b "Landroid/adservices/customaudience/CustomAudience$Builder;" "buyer"
        "Landroid/adservices/common/AdTechIdentifier;"))
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience;" "name" "Ljava/lang/String;"
      (dex-iget-object b "Landroid/adservices/customaudience/CustomAudience$Builder;" "name"
        "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience;" "activationTime"
      "Ljava/time/Instant;"
      (dex-iget-object b "Landroid/adservices/customaudience/CustomAudience$Builder;" "activationTime"
        "Ljava/time/Instant;"))
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience;" "expirationTime"
      "Ljava/time/Instant;"
      (dex-iget-object b "Landroid/adservices/customaudience/CustomAudience$Builder;" "expirationTime"
        "Ljava/time/Instant;"))
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience;" "dailyUpdateUri"
      "Landroid/net/Uri;"
      (dex-iget-object b "Landroid/adservices/customaudience/CustomAudience$Builder;" "dailyUpdateUri"
        "Landroid/net/Uri;"))
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience;" "biddingLogicUri"
      "Landroid/net/Uri;"
      (dex-iget-object b "Landroid/adservices/customaudience/CustomAudience$Builder;" "biddingLogicUri"
        "Landroid/net/Uri;"))
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience;" "userBiddingSignals"
      "Landroid/adservices/common/AdSelectionSignals;"
      (dex-iget-object b "Landroid/adservices/customaudience/CustomAudience$Builder;" "userBiddingSignals"
        "Landroid/adservices/common/AdSelectionSignals;"))
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience;" "trustedBiddingData"
      "Landroid/adservices/customaudience/TrustedBiddingData;"
      (dex-iget-object b "Landroid/adservices/customaudience/CustomAudience$Builder;" "trustedBiddingData"
        "Landroid/adservices/customaudience/TrustedBiddingData;"))
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience;" "ads" "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
        (dex-iget-object b "Landroid/adservices/customaudience/CustomAudience$Builder;" "ads"
          "Ljava/util/List;")))))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "getBuyer"
  "()Landroid/adservices/common/AdTechIdentifier;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/CustomAudience;" "buyer"
        "Landroid/adservices/common/AdTechIdentifier;"))))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "getName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/CustomAudience;" "name" "Ljava/lang/String;"))))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "getActivationTime" "()Ljava/time/Instant;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/CustomAudience;" "activationTime"
        "Ljava/time/Instant;"))))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "getExpirationTime" "()Ljava/time/Instant;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/CustomAudience;" "expirationTime"
        "Ljava/time/Instant;"))))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "getDailyUpdateUri" "()Landroid/net/Uri;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/CustomAudience;" "dailyUpdateUri"
        "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "getBiddingLogicUri" "()Landroid/net/Uri;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/CustomAudience;" "biddingLogicUri"
        "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "getUserBiddingSignals"
  "()Landroid/adservices/common/AdSelectionSignals;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/CustomAudience;" "userBiddingSignals"
        "Landroid/adservices/common/AdSelectionSignals;"))))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "getTrustedBiddingData"
  "()Landroid/adservices/customaudience/TrustedBiddingData;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/CustomAudience;" "trustedBiddingData"
        "Landroid/adservices/customaudience/TrustedBiddingData;"))))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "getAds" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/CustomAudience;" "ads" "Ljava/util/List;"))))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret
  :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/adservices/customaudience/CustomAudience;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/adservices/customaudience/CustomAudience;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/customaudience/CustomAudience$1;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/customaudience/CustomAudience$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/adservices/customaudience/CustomAudience$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/adservices/customaudience/CustomAudience.java")
(defjava "Landroid/adservices/customaudience/CustomAudience$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/customaudience/CustomAudience$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/adservices/customaudience/CustomAudience;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/adservices/customaudience/CustomAudience;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/adservices/customaudience/CustomAudience$1;" "newArray"
  "(I)[Landroid/adservices/customaudience/CustomAudience;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/adservices/customaudience/CustomAudience;" size))))
(defjava-class "Landroid/adservices/customaudience/CustomAudience$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/adservices/customaudience/CustomAudience.java"
  :outer "Landroid/adservices/customaudience/CustomAudience;")
(defjava-field "Landroid/adservices/customaudience/CustomAudience$Builder;" "buyer"
  "Landroid/adservices/common/AdTechIdentifier;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/customaudience/CustomAudience$Builder;" "name" "Ljava/lang/String;" :type
  :jstring :access
  (:private))
(defjava-field "Landroid/adservices/customaudience/CustomAudience$Builder;" "activationTime"
  "Ljava/time/Instant;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/customaudience/CustomAudience$Builder;" "expirationTime"
  "Ljava/time/Instant;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/customaudience/CustomAudience$Builder;" "dailyUpdateUri"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/customaudience/CustomAudience$Builder;" "biddingLogicUri"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/customaudience/CustomAudience$Builder;" "userBiddingSignals"
  "Landroid/adservices/common/AdSelectionSignals;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/customaudience/CustomAudience$Builder;" "trustedBiddingData"
  "Landroid/adservices/customaudience/TrustedBiddingData;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/customaudience/CustomAudience$Builder;" "ads" "Ljava/util/List;" :type
  :jobject :access
  (:private))
(defjava "Landroid/adservices/customaudience/CustomAudience$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience$Builder;" "ads" "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;"))))
(defjava "Landroid/adservices/customaudience/CustomAudience$Builder;" "setBuyer"
  "(Landroid/adservices/common/AdTechIdentifier;)Landroid/adservices/customaudience/CustomAudience$Builder;"
  :ret :jobject
  :args ((buyer :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience$Builder;" "buyer"
      "Landroid/adservices/common/AdTechIdentifier;"
      buyer)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/CustomAudience$Builder;" "setName"
  "(Ljava/lang/String;)Landroid/adservices/customaudience/CustomAudience$Builder;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience$Builder;" "name"
      "Ljava/lang/String;"
      name)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/CustomAudience$Builder;" "setActivationTime"
  "(Ljava/time/Instant;)Landroid/adservices/customaudience/CustomAudience$Builder;"
  :ret :jobject
  :args ((activation-time :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience$Builder;" "activationTime"
      "Ljava/time/Instant;"
      activation-time)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/CustomAudience$Builder;" "setExpirationTime"
  "(Ljava/time/Instant;)Landroid/adservices/customaudience/CustomAudience$Builder;"
  :ret :jobject
  :args ((expiration-time :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience$Builder;" "expirationTime"
      "Ljava/time/Instant;"
      expiration-time)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/CustomAudience$Builder;" "setDailyUpdateUri"
  "(Landroid/net/Uri;)Landroid/adservices/customaudience/CustomAudience$Builder;"
  :ret :jobject
  :args ((daily-update-uri :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience$Builder;" "dailyUpdateUri"
      "Landroid/net/Uri;"
      daily-update-uri)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/CustomAudience$Builder;" "setBiddingLogicUri"
  "(Landroid/net/Uri;)Landroid/adservices/customaudience/CustomAudience$Builder;"
  :ret :jobject
  :args ((bidding-logic-uri :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience$Builder;" "biddingLogicUri"
      "Landroid/net/Uri;"
      bidding-logic-uri)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/CustomAudience$Builder;" "setUserBiddingSignals"
  "(Landroid/adservices/common/AdSelectionSignals;)Landroid/adservices/customaudience/CustomAudience$Builder;"
  :ret :jobject
  :args ((signals :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience$Builder;" "userBiddingSignals"
      "Landroid/adservices/common/AdSelectionSignals;"
      signals)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/CustomAudience$Builder;" "setTrustedBiddingData"
  "(Landroid/adservices/customaudience/TrustedBiddingData;)Landroid/adservices/customaudience/CustomAudience$Builder;"
  :ret :jobject
  :args ((data :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience$Builder;" "trustedBiddingData"
      "Landroid/adservices/customaudience/TrustedBiddingData;"
      data)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/CustomAudience$Builder;" "setAds"
  "(Ljava/util/List;)Landroid/adservices/customaudience/CustomAudience$Builder;"
  :ret :jobject
  :args ((ads :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/CustomAudience$Builder;" "ads" "Ljava/util/List;"
      (if (dex-if-nez ads) ads (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;")))
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/CustomAudience$Builder;" "build"
  "()Landroid/adservices/customaudience/CustomAudience;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/customaudience/CustomAudience;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/customaudience/CustomAudience;" "<init>"
          "(Landroid/adservices/customaudience/CustomAudience$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/adservices/customaudience/CustomAudienceManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/adservices/customaudience/CustomAudienceManager.java")
(defjava "Landroid/adservices/customaudience/CustomAudienceManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/customaudience/CustomAudienceManager;" "get"
  "(Landroid/content/Context;)Landroid/adservices/customaudience/CustomAudienceManager;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/customaudience/CustomAudienceManager;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/customaudience/CustomAudienceManager;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/adservices/customaudience/CustomAudienceManager;" "joinCustomAudience"
  "(Landroid/adservices/customaudience/JoinCustomAudienceRequest;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((join-custom-audience-request :jobject) (executor :jobject) (receiver :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/customaudience/CustomAudienceManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      receiver)))
(defjava "Landroid/adservices/customaudience/CustomAudienceManager;" "leaveCustomAudience"
  "(Landroid/adservices/customaudience/LeaveCustomAudienceRequest;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((leave-custom-audience-request :jobject) (executor :jobject) (receiver :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/customaudience/CustomAudienceManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      receiver)))
(defjava "Landroid/adservices/customaudience/CustomAudienceManager;" "unavailable"
  "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((executor :jobject) (receiver :jobject))
  :access (:private :static)
  (block method
    (when (dex-if-eqz receiver) (return-from method))
    (let
      ((r (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V" (:invoke-static "Landroid/adservices/customaudience/CustomAudienceManager;" "lambda$unavailable$0" "(Landroid/os/OutcomeReceiver;)V") receiver)))
      (if
        (dex-if-nez executor)
        (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V" r)
        (dex-invoke-interface r "Ljava/lang/Runnable;" "run" "()V")))))
(defjava "Landroid/adservices/customaudience/CustomAudienceManager;" "lambda$unavailable$0"
  "(Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((receiver :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface receiver "Landroid/os/OutcomeReceiver;" "onError" "(Ljava/lang/Throwable;)V"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "AdServices is not available"))
        %new-1))))
(defjava-class "Landroid/adservices/customaudience/JoinCustomAudienceRequest;" :super "Ljava/lang/Object;"
  :access (:public)
  :source "android/adservices/customaudience/JoinCustomAudienceRequest.java")
(defjava-field "Landroid/adservices/customaudience/JoinCustomAudienceRequest;" "audience"
  "Landroid/adservices/customaudience/CustomAudience;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/adservices/customaudience/JoinCustomAudienceRequest;" "<init>"
  "(Landroid/adservices/customaudience/CustomAudience;)V"
  :ret :void
  :args ((audience :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/customaudience/JoinCustomAudienceRequest;" "audience"
      "Landroid/adservices/customaudience/CustomAudience;"
      audience)))
(defjava "Landroid/adservices/customaudience/JoinCustomAudienceRequest;" "getCustomAudience"
  "()Landroid/adservices/customaudience/CustomAudience;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/JoinCustomAudienceRequest;" "audience"
        "Landroid/adservices/customaudience/CustomAudience;"))))
(defjava-class "Landroid/adservices/customaudience/JoinCustomAudienceRequest$Builder;" :super
  "Ljava/lang/Object;"
  :access (:public :static :final)
  :source "android/adservices/customaudience/JoinCustomAudienceRequest.java"
  :outer "Landroid/adservices/customaudience/JoinCustomAudienceRequest;")
(defjava-field "Landroid/adservices/customaudience/JoinCustomAudienceRequest$Builder;" "audience"
  "Landroid/adservices/customaudience/CustomAudience;"
  :type :jobject
  :access (:private))
(defjava "Landroid/adservices/customaudience/JoinCustomAudienceRequest$Builder;" "<init>" "()V" :ret :void
  :args ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/customaudience/JoinCustomAudienceRequest$Builder;" "setCustomAudience"
  "(Landroid/adservices/customaudience/CustomAudience;)Landroid/adservices/customaudience/JoinCustomAudienceRequest$Builder;"
  :ret :jobject
  :args ((custom-audience :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/JoinCustomAudienceRequest$Builder;" "audience"
      "Landroid/adservices/customaudience/CustomAudience;"
      custom-audience)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/JoinCustomAudienceRequest$Builder;" "build"
  "()Landroid/adservices/customaudience/JoinCustomAudienceRequest;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/customaudience/JoinCustomAudienceRequest;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/customaudience/JoinCustomAudienceRequest;" "<init>"
          "(Landroid/adservices/customaudience/CustomAudience;)V"
          (dex-iget-object this "Landroid/adservices/customaudience/JoinCustomAudienceRequest$Builder;"
            "audience"
            "Landroid/adservices/customaudience/CustomAudience;"))
        %new-1))))
(defjava-class "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;" :super "Ljava/lang/Object;"
  :access (:public)
  :source "android/adservices/customaudience/LeaveCustomAudienceRequest.java")
(defjava-field "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;" "buyer"
  "Landroid/adservices/common/AdTechIdentifier;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;" "name" "Ljava/lang/String;"
  :type :jstring
  :access (:private :final))
(defjava "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;" "<init>"
  "(Landroid/adservices/common/AdTechIdentifier;Ljava/lang/String;)V"
  :ret :void
  :args ((buyer :jobject) (name :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;" "buyer"
      "Landroid/adservices/common/AdTechIdentifier;"
      buyer)
    (dex-iput-object this "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;" "name"
      "Ljava/lang/String;"
      name)))
(defjava "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;" "getBuyer"
  "()Landroid/adservices/common/AdTechIdentifier;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;" "buyer"
        "Landroid/adservices/common/AdTechIdentifier;"))))
(defjava "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;" "getName" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;" "name"
        "Ljava/lang/String;"))))
(defjava-class "Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;" :super
  "Ljava/lang/Object;"
  :access (:public :static :final)
  :source "android/adservices/customaudience/LeaveCustomAudienceRequest.java"
  :outer "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;")
(defjava-field "Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;" "buyer"
  "Landroid/adservices/common/AdTechIdentifier;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;" "name"
  "Ljava/lang/String;"
  :type :jstring
  :access (:private))
(defjava "Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;" "<init>" "()V" :ret :void
  :args ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;" "setBuyer"
  "(Landroid/adservices/common/AdTechIdentifier;)Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;"
  :ret :jobject
  :args ((buyer :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;" "buyer"
      "Landroid/adservices/common/AdTechIdentifier;"
      buyer)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;" "setName"
  "(Ljava/lang/String;)Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;" "name"
      "Ljava/lang/String;"
      name)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;" "build"
  "()Landroid/adservices/customaudience/LeaveCustomAudienceRequest;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/customaudience/LeaveCustomAudienceRequest;" "<init>"
          "(Landroid/adservices/common/AdTechIdentifier;Ljava/lang/String;)V"
          (dex-iget-object this "Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;"
            "buyer"
            "Landroid/adservices/common/AdTechIdentifier;")
          (dex-iget-object this "Landroid/adservices/customaudience/LeaveCustomAudienceRequest$Builder;" "name"
            "Ljava/lang/String;"))
        %new-1))))
(defjava-class "Landroid/adservices/customaudience/TrustedBiddingData;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/adservices/customaudience/TrustedBiddingData.java")
(defjava-field "Landroid/adservices/customaudience/TrustedBiddingData;" "uri" "Landroid/net/Uri;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/adservices/customaudience/TrustedBiddingData;" "keys" "Ljava/util/List;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/adservices/customaudience/TrustedBiddingData;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData;" "<init>"
  "(Landroid/net/Uri;Ljava/util/List;)V"
  :ret :void
  :args ((uri :jobject) (keys :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/customaudience/TrustedBiddingData;" "uri" "Landroid/net/Uri;"
      uri)
    (dex-iput-object this "Landroid/adservices/customaudience/TrustedBiddingData;" "keys" "Ljava/util/List;"
      keys)))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData;" "getTrustedBiddingUri" "()Landroid/net/Uri;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/TrustedBiddingData;" "uri" "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData;" "getTrustedBiddingKeys" "()Ljava/util/List;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/customaudience/TrustedBiddingData;" "keys" "Ljava/util/List;"))))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData;" "writeToParcel" "(Landroid/os/Parcel;I)V"
  :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/adservices/customaudience/TrustedBiddingData;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/customaudience/TrustedBiddingData$1;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/customaudience/TrustedBiddingData$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/adservices/customaudience/TrustedBiddingData$1;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable$Creator;")
  :source "android/adservices/customaudience/TrustedBiddingData.java")
(defjava "Landroid/adservices/customaudience/TrustedBiddingData$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/adservices/customaudience/TrustedBiddingData;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/adservices/customaudience/TrustedBiddingData;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData$1;" "newArray"
  "(I)[Landroid/adservices/customaudience/TrustedBiddingData;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/adservices/customaudience/TrustedBiddingData;" size))))
(defjava-class "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" :super "Ljava/lang/Object;"
  :access (:public :static :final)
  :source "android/adservices/customaudience/TrustedBiddingData.java"
  :outer "Landroid/adservices/customaudience/TrustedBiddingData;")
(defjava-field "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" "uri" "Landroid/net/Uri;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" "keys" "Ljava/util/List;" :type
  :jobject :access
  (:private))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" "keys"
      "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;"))))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" "setTrustedBiddingUri"
  "(Landroid/net/Uri;)Landroid/adservices/customaudience/TrustedBiddingData$Builder;"
  :ret :jobject
  :args ((trusted-bidding-uri :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" "uri"
      "Landroid/net/Uri;"
      trusted-bidding-uri)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" "setTrustedBiddingKeys"
  "(Ljava/util/List;)Landroid/adservices/customaudience/TrustedBiddingData$Builder;"
  :ret :jobject
  :args ((trusted-bidding-keys :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" "keys"
      "Ljava/util/List;"
      trusted-bidding-keys)
    (return-from method this)))
(defjava "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" "build"
  "()Landroid/adservices/customaudience/TrustedBiddingData;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/customaudience/TrustedBiddingData;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/customaudience/TrustedBiddingData;" "<init>"
          "(Landroid/net/Uri;Ljava/util/List;)V"
          (dex-iget-object this "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" "uri"
            "Landroid/net/Uri;")
          (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
            (dex-iget-object this "Landroid/adservices/customaudience/TrustedBiddingData$Builder;" "keys"
              "Ljava/util/List;")))
        %new-1))))
(defjava-class "Landroid/adservices/measurement/DeletionRequest;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/adservices/measurement/DeletionRequest.java")
(defjava-field "Landroid/adservices/measurement/DeletionRequest;" "DELETION_MODE_ALL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/adservices/measurement/DeletionRequest;" "DELETION_MODE_EXCLUDE_INTERNAL_DATA" "I"
  :type :jint
  :access (:public :static :final)
  :value 1)
(defjava-field "Landroid/adservices/measurement/DeletionRequest;" "MATCH_BEHAVIOR_DELETE" "I" :type :jint
  :access (:public :static :final)
  :value 0)
(defjava-field "Landroid/adservices/measurement/DeletionRequest;" "MATCH_BEHAVIOR_PRESERVE" "I" :type :jint
  :access (:public :static :final)
  :value 1)
(defjava-field "Landroid/adservices/measurement/DeletionRequest;" "deletionMode" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/adservices/measurement/DeletionRequest;" "matchBehavior" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/adservices/measurement/DeletionRequest;" "start" "Ljava/time/Instant;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/DeletionRequest;" "end" "Ljava/time/Instant;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/DeletionRequest;" "originUris" "Ljava/util/List;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/adservices/measurement/DeletionRequest;" "domainUris" "Ljava/util/List;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/adservices/measurement/DeletionRequest;" "<init>"
  "(Landroid/adservices/measurement/DeletionRequest$Builder;)V"
  :ret :void
  :args ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/adservices/measurement/DeletionRequest;" "deletionMode" "I"
      (dex-iget b "Landroid/adservices/measurement/DeletionRequest$Builder;" "deletionMode" "I"))
    (dex-iput this "Landroid/adservices/measurement/DeletionRequest;" "matchBehavior" "I"
      (dex-iget b "Landroid/adservices/measurement/DeletionRequest$Builder;" "matchBehavior" "I"))
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest;" "start" "Ljava/time/Instant;"
      (dex-iget-object b "Landroid/adservices/measurement/DeletionRequest$Builder;" "start"
        "Ljava/time/Instant;"))
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest;" "end" "Ljava/time/Instant;"
      (dex-iget-object b "Landroid/adservices/measurement/DeletionRequest$Builder;" "end" "Ljava/time/Instant;"))
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest;" "originUris" "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
        (dex-iget-object b "Landroid/adservices/measurement/DeletionRequest$Builder;" "originUris"
          "Ljava/util/List;")))
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest;" "domainUris" "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
        (dex-iget-object b "Landroid/adservices/measurement/DeletionRequest$Builder;" "domainUris"
          "Ljava/util/List;")))))
(defjava "Landroid/adservices/measurement/DeletionRequest;" "getDeletionMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/adservices/measurement/DeletionRequest;" "deletionMode" "I"))))
(defjava "Landroid/adservices/measurement/DeletionRequest;" "getMatchBehavior" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget this "Landroid/adservices/measurement/DeletionRequest;" "matchBehavior" "I"))))
(defjava "Landroid/adservices/measurement/DeletionRequest;" "getStart" "()Ljava/time/Instant;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/DeletionRequest;" "start" "Ljava/time/Instant;"))))
(defjava "Landroid/adservices/measurement/DeletionRequest;" "getEnd" "()Ljava/time/Instant;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/DeletionRequest;" "end" "Ljava/time/Instant;"))))
(defjava "Landroid/adservices/measurement/DeletionRequest;" "getOriginUris" "()Ljava/util/List;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/DeletionRequest;" "originUris" "Ljava/util/List;"))))
(defjava "Landroid/adservices/measurement/DeletionRequest;" "getDomainUris" "()Ljava/util/List;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/DeletionRequest;" "domainUris" "Ljava/util/List;"))))
(defjava-class "Landroid/adservices/measurement/DeletionRequest$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/adservices/measurement/DeletionRequest.java"
  :outer "Landroid/adservices/measurement/DeletionRequest;")
(defjava-field "Landroid/adservices/measurement/DeletionRequest$Builder;" "deletionMode" "I" :type :jint
  :access (:private))
(defjava-field "Landroid/adservices/measurement/DeletionRequest$Builder;" "matchBehavior" "I" :type :jint
  :access (:private))
(defjava-field "Landroid/adservices/measurement/DeletionRequest$Builder;" "start" "Ljava/time/Instant;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/adservices/measurement/DeletionRequest$Builder;" "end" "Ljava/time/Instant;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/adservices/measurement/DeletionRequest$Builder;" "originUris" "Ljava/util/List;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/adservices/measurement/DeletionRequest$Builder;" "domainUris" "Ljava/util/List;" :type
  :jobject :access
  (:private))
(defjava "Landroid/adservices/measurement/DeletionRequest$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/adservices/measurement/DeletionRequest$Builder;" "deletionMode" "I"
      (dex-sget "Landroid/adservices/measurement/DeletionRequest;" "DELETION_MODE_ALL" "I"))
    (dex-iput this "Landroid/adservices/measurement/DeletionRequest$Builder;" "matchBehavior" "I"
      (dex-sget "Landroid/adservices/measurement/DeletionRequest;" "MATCH_BEHAVIOR_DELETE" "I"))
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest$Builder;" "start"
      "Ljava/time/Instant;"
      (dex-sget-object "Ljava/time/Instant;" "MIN" "Ljava/time/Instant;"))
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest$Builder;" "end"
      "Ljava/time/Instant;"
      (dex-sget-object "Ljava/time/Instant;" "MAX" "Ljava/time/Instant;"))
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest$Builder;" "originUris"
      "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;"))
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest$Builder;" "domainUris"
      "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;"))))
(defjava "Landroid/adservices/measurement/DeletionRequest$Builder;" "setDeletionMode"
  "(I)Landroid/adservices/measurement/DeletionRequest$Builder;"
  :ret :jobject
  :args ((deletion-mode :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/adservices/measurement/DeletionRequest$Builder;" "deletionMode" "I" deletion-mode)
    (return-from method this)))
(defjava "Landroid/adservices/measurement/DeletionRequest$Builder;" "setMatchBehavior"
  "(I)Landroid/adservices/measurement/DeletionRequest$Builder;"
  :ret :jobject
  :args ((match-behavior :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/adservices/measurement/DeletionRequest$Builder;" "matchBehavior" "I"
      match-behavior)
    (return-from method this)))
(defjava "Landroid/adservices/measurement/DeletionRequest$Builder;" "setStart"
  "(Ljava/time/Instant;)Landroid/adservices/measurement/DeletionRequest$Builder;"
  :ret :jobject
  :args ((start :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest$Builder;" "start"
      "Ljava/time/Instant;"
      start)
    (return-from method this)))
(defjava "Landroid/adservices/measurement/DeletionRequest$Builder;" "setEnd"
  "(Ljava/time/Instant;)Landroid/adservices/measurement/DeletionRequest$Builder;"
  :ret :jobject
  :args ((end :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest$Builder;" "end"
      "Ljava/time/Instant;"
      end)
    (return-from method this)))
(defjava "Landroid/adservices/measurement/DeletionRequest$Builder;" "setOriginUris"
  "(Ljava/util/List;)Landroid/adservices/measurement/DeletionRequest$Builder;"
  :ret :jobject
  :args ((origin-uris :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest$Builder;" "originUris"
      "Ljava/util/List;"
      (if
        (dex-if-nez origin-uris)
        origin-uris
        (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;")))
    (return-from method this)))
(defjava "Landroid/adservices/measurement/DeletionRequest$Builder;" "setDomainUris"
  "(Ljava/util/List;)Landroid/adservices/measurement/DeletionRequest$Builder;"
  :ret :jobject
  :args ((domain-uris :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/measurement/DeletionRequest$Builder;" "domainUris"
      "Ljava/util/List;"
      (if
        (dex-if-nez domain-uris)
        domain-uris
        (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;")))
    (return-from method this)))
(defjava "Landroid/adservices/measurement/DeletionRequest$Builder;" "build"
  "()Landroid/adservices/measurement/DeletionRequest;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/measurement/DeletionRequest;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/measurement/DeletionRequest;" "<init>"
          "(Landroid/adservices/measurement/DeletionRequest$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/adservices/measurement/MeasurementManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/adservices/measurement/MeasurementManager.java")
(defjava-field "Landroid/adservices/measurement/MeasurementManager;" "MEASUREMENT_API_STATE_DISABLED" "I" :type
  :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/adservices/measurement/MeasurementManager;" "MEASUREMENT_API_STATE_ENABLED" "I" :type
  :jint :access
  (:public :static :final)
  :value 1)
(defjava "Landroid/adservices/measurement/MeasurementManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/measurement/MeasurementManager;" "get"
  "(Landroid/content/Context;)Landroid/adservices/measurement/MeasurementManager;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/measurement/MeasurementManager;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/measurement/MeasurementManager;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/adservices/measurement/MeasurementManager;" "registerSource"
  "(Landroid/net/Uri;Landroid/view/InputEvent;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((attribution-source :jobject) (input-event :jobject) (executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/measurement/MeasurementManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      callback)))
(defjava "Landroid/adservices/measurement/MeasurementManager;" "registerTrigger"
  "(Landroid/net/Uri;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((trigger :jobject) (executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/measurement/MeasurementManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      callback)))
(defjava "Landroid/adservices/measurement/MeasurementManager;" "registerWebSource"
  "(Landroid/adservices/measurement/WebSourceRegistrationRequest;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((request :jobject) (executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/measurement/MeasurementManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      callback)))
(defjava "Landroid/adservices/measurement/MeasurementManager;" "registerWebTrigger"
  "(Landroid/adservices/measurement/WebTriggerRegistrationRequest;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((request :jobject) (executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/measurement/MeasurementManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      callback)))
(defjava "Landroid/adservices/measurement/MeasurementManager;" "deleteRegistrations"
  "(Landroid/adservices/measurement/DeletionRequest;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((deletion-request :jobject) (executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/measurement/MeasurementManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      callback)))
(defjava "Landroid/adservices/measurement/MeasurementManager;" "getMeasurementApiStatus"
  "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/adservices/measurement/MeasurementManager;"
          "lambda$getMeasurementApiStatus$0"
          "(Landroid/os/OutcomeReceiver;)V")
        callback))))
(defjava "Landroid/adservices/measurement/MeasurementManager;" "unavailable"
  "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((executor :jobject) (receiver :jobject))
  :access (:private :static)
  (block method
    (when (dex-if-eqz receiver) (return-from method))
    (let
      ((r (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V" (:invoke-static "Landroid/adservices/measurement/MeasurementManager;" "lambda$unavailable$1" "(Landroid/os/OutcomeReceiver;)V") receiver)))
      (if
        (dex-if-nez executor)
        (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V" r)
        (dex-invoke-interface r "Ljava/lang/Runnable;" "run" "()V")))))
(defjava "Landroid/adservices/measurement/MeasurementManager;" "lambda$getMeasurementApiStatus$0"
  "(Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface callback "Landroid/os/OutcomeReceiver;" "onResult" "(Ljava/lang/Object;)V"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
        (dex-sget "Landroid/adservices/measurement/MeasurementManager;" "MEASUREMENT_API_STATE_DISABLED" "I")))))
(defjava "Landroid/adservices/measurement/MeasurementManager;" "lambda$unavailable$1"
  "(Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((receiver :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface receiver "Landroid/os/OutcomeReceiver;" "onError" "(Ljava/lang/Throwable;)V"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "AdServices is not available"))
        %new-1))))
(defjava-class "Landroid/adservices/measurement/WebSourceParams;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/adservices/measurement/WebSourceParams.java")
(defjava-field "Landroid/adservices/measurement/WebSourceParams;" "registrationUri" "Landroid/net/Uri;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/adservices/measurement/WebSourceParams;" "debugKeyAllowed" "Z" :type :jboolean :access
  (:private :final))
(defjava-field "Landroid/adservices/measurement/WebSourceParams;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/adservices/measurement/WebSourceParams;" "<init>" "(Landroid/net/Uri;Z)V" :ret :void :args
  ((uri :jobject) (debug-key-allowed :jboolean))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceParams;" "registrationUri"
      "Landroid/net/Uri;"
      uri)
    (dex-iput-boolean this "Landroid/adservices/measurement/WebSourceParams;" "debugKeyAllowed" "Z"
      debug-key-allowed)))
(defjava "Landroid/adservices/measurement/WebSourceParams;" "getRegistrationUri" "()Landroid/net/Uri;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/WebSourceParams;" "registrationUri"
        "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/measurement/WebSourceParams;" "isDebugKeyAllowed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/adservices/measurement/WebSourceParams;" "debugKeyAllowed" "Z"))))
(defjava "Landroid/adservices/measurement/WebSourceParams;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/adservices/measurement/WebSourceParams;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret
  :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/adservices/measurement/WebSourceParams;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/adservices/measurement/WebSourceParams;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/measurement/WebSourceParams$1;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/measurement/WebSourceParams$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/adservices/measurement/WebSourceParams$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/adservices/measurement/WebSourceParams.java")
(defjava "Landroid/adservices/measurement/WebSourceParams$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/measurement/WebSourceParams$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/adservices/measurement/WebSourceParams;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/adservices/measurement/WebSourceParams;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/adservices/measurement/WebSourceParams$1;" "newArray"
  "(I)[Landroid/adservices/measurement/WebSourceParams;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/adservices/measurement/WebSourceParams;" size))))
(defjava-class "Landroid/adservices/measurement/WebSourceParams$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/adservices/measurement/WebSourceParams.java"
  :outer "Landroid/adservices/measurement/WebSourceParams;")
(defjava-field "Landroid/adservices/measurement/WebSourceParams$Builder;" "registrationUri" "Landroid/net/Uri;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebSourceParams$Builder;" "debugKeyAllowed" "Z" :type :jboolean
  :access (:private))
(defjava "Landroid/adservices/measurement/WebSourceParams$Builder;" "<init>" "(Landroid/net/Uri;)V" :ret :void
  :args ((registration-uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceParams$Builder;" "registrationUri"
      "Landroid/net/Uri;"
      registration-uri)))
(defjava "Landroid/adservices/measurement/WebSourceParams$Builder;" "setDebugKeyAllowed"
  "(Z)Landroid/adservices/measurement/WebSourceParams$Builder;"
  :ret :jobject
  :args ((debug-key-allowed :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/adservices/measurement/WebSourceParams$Builder;" "debugKeyAllowed" "Z"
      debug-key-allowed)
    (return-from method this)))
(defjava "Landroid/adservices/measurement/WebSourceParams$Builder;" "build"
  "()Landroid/adservices/measurement/WebSourceParams;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/measurement/WebSourceParams;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/measurement/WebSourceParams;" "<init>"
          "(Landroid/net/Uri;Z)V"
          (dex-iget-object this "Landroid/adservices/measurement/WebSourceParams$Builder;" "registrationUri"
            "Landroid/net/Uri;")
          (dex-iget-boolean this "Landroid/adservices/measurement/WebSourceParams$Builder;" "debugKeyAllowed"
            "Z"))
        %new-1))))
(defjava-class "Landroid/adservices/measurement/WebSourceRegistrationRequest;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/adservices/measurement/WebSourceRegistrationRequest.java")
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "params" "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "topOriginUri"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "verifiedDestination"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "appDestination"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "webDestination"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "inputEvent"
  "Landroid/view/InputEvent;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "<init>"
  "(Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;)V"
  :ret :void
  :args ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "params"
      "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
        (dex-iget-object b "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "params"
          "Ljava/util/List;")))
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "topOriginUri"
      "Landroid/net/Uri;"
      (dex-iget-object b "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "topOriginUri"
        "Landroid/net/Uri;"))
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "verifiedDestination"
      "Landroid/net/Uri;"
      (dex-iget-object b "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;"
        "verifiedDestination"
        "Landroid/net/Uri;"))
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "appDestination"
      "Landroid/net/Uri;"
      (dex-iget-object b "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;"
        "appDestination"
        "Landroid/net/Uri;"))
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "webDestination"
      "Landroid/net/Uri;"
      (dex-iget-object b "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;"
        "webDestination"
        "Landroid/net/Uri;"))
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "inputEvent"
      "Landroid/view/InputEvent;"
      (dex-iget-object b "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "inputEvent"
        "Landroid/view/InputEvent;"))))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "getSourceParams" "()Ljava/util/List;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "params"
        "Ljava/util/List;"))))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "getTopOriginUri"
  "()Landroid/net/Uri;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "topOriginUri"
        "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "getInputEvent"
  "()Landroid/view/InputEvent;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "inputEvent"
        "Landroid/view/InputEvent;"))))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "getVerifiedDestination"
  "()Landroid/net/Uri;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;"
        "verifiedDestination"
        "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "getAppDestination"
  "()Landroid/net/Uri;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "appDestination"
        "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "getWebDestination"
  "()Landroid/net/Uri;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "webDestination"
        "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "describeContents" "()I" :ret :jint
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "writeToParcel"
  "(Landroid/os/Parcel;I)V"
  :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/measurement/WebSourceRegistrationRequest$1;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/measurement/WebSourceRegistrationRequest$1;" "<init>"
          "()V")
        %new-1))))
(defjava-class "Landroid/adservices/measurement/WebSourceRegistrationRequest$1;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable$Creator;")
  :source "android/adservices/measurement/WebSourceRegistrationRequest.java")
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/adservices/measurement/WebSourceRegistrationRequest;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/adservices/measurement/WebSourceRegistrationRequest;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest$1;" "newArray"
  "(I)[Landroid/adservices/measurement/WebSourceRegistrationRequest;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/adservices/measurement/WebSourceRegistrationRequest;" size))))
(defjava-class "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" :super
  "Ljava/lang/Object;"
  :access (:public :static :final)
  :source "android/adservices/measurement/WebSourceRegistrationRequest.java"
  :outer "Landroid/adservices/measurement/WebSourceRegistrationRequest;")
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "params"
  "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "topOriginUri"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "verifiedDestination"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "appDestination"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "webDestination"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "inputEvent"
  "Landroid/view/InputEvent;"
  :type :jobject
  :access (:private))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "<init>"
  "(Ljava/util/List;Landroid/net/Uri;)V"
  :ret :void
  :args ((web-source-params :jobject) (top-origin-uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "params"
      "Ljava/util/List;"
      web-source-params)
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;"
      "topOriginUri"
      "Landroid/net/Uri;"
      top-origin-uri)))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "setInputEvent"
  "(Landroid/view/InputEvent;)Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;"
  :ret :jobject
  :args ((input-event :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "inputEvent"
      "Landroid/view/InputEvent;"
      input-event)
    (return-from method this)))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "setVerifiedDestination"
  "(Landroid/net/Uri;)Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;"
  :ret :jobject
  :args ((verified-destination :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;"
      "verifiedDestination"
      "Landroid/net/Uri;"
      verified-destination)
    (return-from method this)))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "setAppDestination"
  "(Landroid/net/Uri;)Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;"
  :ret :jobject
  :args ((app-destination :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;"
      "appDestination"
      "Landroid/net/Uri;"
      app-destination)
    (return-from method this)))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "setWebDestination"
  "(Landroid/net/Uri;)Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;"
  :ret :jobject
  :args ((web-destination :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;"
      "webDestination"
      "Landroid/net/Uri;"
      web-destination)
    (return-from method this)))
(defjava "Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;" "build"
  "()Landroid/adservices/measurement/WebSourceRegistrationRequest;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/measurement/WebSourceRegistrationRequest;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/measurement/WebSourceRegistrationRequest;" "<init>"
          "(Landroid/adservices/measurement/WebSourceRegistrationRequest$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/adservices/measurement/WebTriggerParams;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/adservices/measurement/WebTriggerParams.java")
(defjava-field "Landroid/adservices/measurement/WebTriggerParams;" "registrationUri" "Landroid/net/Uri;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/adservices/measurement/WebTriggerParams;" "debugKeyAllowed" "Z" :type :jboolean
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebTriggerParams;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/adservices/measurement/WebTriggerParams;" "<init>" "(Landroid/net/Uri;Z)V" :ret :void :args
  ((uri :jobject) (debug-key-allowed :jboolean))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/measurement/WebTriggerParams;" "registrationUri"
      "Landroid/net/Uri;"
      uri)
    (dex-iput-boolean this "Landroid/adservices/measurement/WebTriggerParams;" "debugKeyAllowed" "Z"
      debug-key-allowed)))
(defjava "Landroid/adservices/measurement/WebTriggerParams;" "getRegistrationUri" "()Landroid/net/Uri;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/WebTriggerParams;" "registrationUri"
        "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/measurement/WebTriggerParams;" "isDebugKeyAllowed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/adservices/measurement/WebTriggerParams;" "debugKeyAllowed" "Z"))))
(defjava "Landroid/adservices/measurement/WebTriggerParams;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/adservices/measurement/WebTriggerParams;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret
  :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/adservices/measurement/WebTriggerParams;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/adservices/measurement/WebTriggerParams;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/measurement/WebTriggerParams$1;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/measurement/WebTriggerParams$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/adservices/measurement/WebTriggerParams$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/adservices/measurement/WebTriggerParams.java")
(defjava "Landroid/adservices/measurement/WebTriggerParams$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/measurement/WebTriggerParams$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/adservices/measurement/WebTriggerParams;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/adservices/measurement/WebTriggerParams;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/adservices/measurement/WebTriggerParams$1;" "newArray"
  "(I)[Landroid/adservices/measurement/WebTriggerParams;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/adservices/measurement/WebTriggerParams;" size))))
(defjava-class "Landroid/adservices/measurement/WebTriggerParams$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/adservices/measurement/WebTriggerParams.java"
  :outer "Landroid/adservices/measurement/WebTriggerParams;")
(defjava-field "Landroid/adservices/measurement/WebTriggerParams$Builder;" "registrationUri"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebTriggerParams$Builder;" "debugKeyAllowed" "Z" :type
  :jboolean :access
  (:private))
(defjava "Landroid/adservices/measurement/WebTriggerParams$Builder;" "<init>" "(Landroid/net/Uri;)V" :ret :void
  :args ((registration-uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/measurement/WebTriggerParams$Builder;" "registrationUri"
      "Landroid/net/Uri;"
      registration-uri)))
(defjava "Landroid/adservices/measurement/WebTriggerParams$Builder;" "setDebugKeyAllowed"
  "(Z)Landroid/adservices/measurement/WebTriggerParams$Builder;"
  :ret :jobject
  :args ((debug-key-allowed :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/adservices/measurement/WebTriggerParams$Builder;" "debugKeyAllowed" "Z"
      debug-key-allowed)
    (return-from method this)))
(defjava "Landroid/adservices/measurement/WebTriggerParams$Builder;" "build"
  "()Landroid/adservices/measurement/WebTriggerParams;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/measurement/WebTriggerParams;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/measurement/WebTriggerParams;" "<init>"
          "(Landroid/net/Uri;Z)V"
          (dex-iget-object this "Landroid/adservices/measurement/WebTriggerParams$Builder;" "registrationUri"
            "Landroid/net/Uri;")
          (dex-iget-boolean this "Landroid/adservices/measurement/WebTriggerParams$Builder;" "debugKeyAllowed"
            "Z"))
        %new-1))))
(defjava-class "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/adservices/measurement/WebTriggerRegistrationRequest.java")
(defjava-field "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "params" "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "destination"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "<init>"
  "(Ljava/util/List;Landroid/net/Uri;)V"
  :ret :void
  :args ((params :jobject) (destination :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "params"
      "Ljava/util/List;"
      params)
    (dex-iput-object this "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "destination"
      "Landroid/net/Uri;"
      destination)))
(defjava "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "getTriggerParams"
  "()Ljava/util/List;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "params"
        "Ljava/util/List;"))))
(defjava "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "getDestination"
  "()Landroid/net/Uri;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "destination"
        "Landroid/net/Uri;"))))
(defjava "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "describeContents" "()I" :ret :jint
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "writeToParcel"
  "(Landroid/os/Parcel;I)V"
  :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/measurement/WebTriggerRegistrationRequest$1;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/measurement/WebTriggerRegistrationRequest$1;" "<init>"
          "()V")
        %new-1))))
(defjava-class "Landroid/adservices/measurement/WebTriggerRegistrationRequest$1;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/os/Parcelable$Creator;")
  :source "android/adservices/measurement/WebTriggerRegistrationRequest.java")
(defjava "Landroid/adservices/measurement/WebTriggerRegistrationRequest$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/measurement/WebTriggerRegistrationRequest$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/adservices/measurement/WebTriggerRegistrationRequest;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/adservices/measurement/WebTriggerRegistrationRequest;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/adservices/measurement/WebTriggerRegistrationRequest$1;" "newArray"
  "(I)[Landroid/adservices/measurement/WebTriggerRegistrationRequest;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-new-array "[Landroid/adservices/measurement/WebTriggerRegistrationRequest;" size))))
(defjava-class "Landroid/adservices/measurement/WebTriggerRegistrationRequest$Builder;" :super
  "Ljava/lang/Object;"
  :access (:public :static :final)
  :source "android/adservices/measurement/WebTriggerRegistrationRequest.java"
  :outer "Landroid/adservices/measurement/WebTriggerRegistrationRequest;")
(defjava-field "Landroid/adservices/measurement/WebTriggerRegistrationRequest$Builder;" "params"
  "Ljava/util/List;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/adservices/measurement/WebTriggerRegistrationRequest$Builder;" "destination"
  "Landroid/net/Uri;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/adservices/measurement/WebTriggerRegistrationRequest$Builder;" "<init>"
  "(Ljava/util/List;Landroid/net/Uri;)V"
  :ret :void
  :args ((web-trigger-params :jobject) (destination :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/measurement/WebTriggerRegistrationRequest$Builder;" "params"
      "Ljava/util/List;"
      web-trigger-params)
    (dex-iput-object this "Landroid/adservices/measurement/WebTriggerRegistrationRequest$Builder;"
      "destination"
      "Landroid/net/Uri;"
      destination)))
(defjava "Landroid/adservices/measurement/WebTriggerRegistrationRequest$Builder;" "build"
  "()Landroid/adservices/measurement/WebTriggerRegistrationRequest;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/measurement/WebTriggerRegistrationRequest;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/measurement/WebTriggerRegistrationRequest;" "<init>"
          "(Ljava/util/List;Landroid/net/Uri;)V"
          (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
            (dex-iget-object this "Landroid/adservices/measurement/WebTriggerRegistrationRequest$Builder;"
              "params"
              "Ljava/util/List;"))
          (dex-iget-object this "Landroid/adservices/measurement/WebTriggerRegistrationRequest$Builder;"
            "destination"
            "Landroid/net/Uri;"))
        %new-1))))
(defjava-class "Landroid/adservices/topics/GetTopicsRequest;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/adservices/topics/GetTopicsRequest.java")
(defjava-field "Landroid/adservices/topics/GetTopicsRequest;" "adsSdkName" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Landroid/adservices/topics/GetTopicsRequest;" "recordObservation" "Z" :type :jboolean :access
  (:private :final))
(defjava "Landroid/adservices/topics/GetTopicsRequest;" "<init>" "(Ljava/lang/String;Z)V" :ret :void :args
  ((ads-sdk-name :jstring) (record-observation :jboolean))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/topics/GetTopicsRequest;" "adsSdkName" "Ljava/lang/String;"
      ads-sdk-name)
    (dex-iput-boolean this "Landroid/adservices/topics/GetTopicsRequest;" "recordObservation" "Z"
      record-observation)))
(defjava "Landroid/adservices/topics/GetTopicsRequest;" "getAdsSdkName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/topics/GetTopicsRequest;" "adsSdkName" "Ljava/lang/String;"))))
(defjava "Landroid/adservices/topics/GetTopicsRequest;" "shouldRecordObservation" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/adservices/topics/GetTopicsRequest;" "recordObservation" "Z"))))
(defjava-class "Landroid/adservices/topics/GetTopicsRequest$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/adservices/topics/GetTopicsRequest.java"
  :outer "Landroid/adservices/topics/GetTopicsRequest;")
(defjava-field "Landroid/adservices/topics/GetTopicsRequest$Builder;" "adsSdkName" "Ljava/lang/String;" :type
  :jstring :access
  (:private))
(defjava-field "Landroid/adservices/topics/GetTopicsRequest$Builder;" "recordObservation" "Z" :type :jboolean
  :access (:private))
(defjava "Landroid/adservices/topics/GetTopicsRequest$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/topics/GetTopicsRequest$Builder;" "adsSdkName"
      "Ljava/lang/String;"
      (dex-const-string ""))
    (dex-iput-boolean this "Landroid/adservices/topics/GetTopicsRequest$Builder;" "recordObservation" "Z" 1)))
(defjava "Landroid/adservices/topics/GetTopicsRequest$Builder;" "setAdsSdkName"
  "(Ljava/lang/String;)Landroid/adservices/topics/GetTopicsRequest$Builder;"
  :ret :jobject
  :args ((ads-sdk-name :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/adservices/topics/GetTopicsRequest$Builder;" "adsSdkName"
      "Ljava/lang/String;"
      ads-sdk-name)
    (return-from method this)))
(defjava "Landroid/adservices/topics/GetTopicsRequest$Builder;" "setShouldRecordObservation"
  "(Z)Landroid/adservices/topics/GetTopicsRequest$Builder;"
  :ret :jobject
  :args ((record-observation :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/adservices/topics/GetTopicsRequest$Builder;" "recordObservation" "Z"
      record-observation)
    (return-from method this)))
(defjava "Landroid/adservices/topics/GetTopicsRequest$Builder;" "build"
  "()Landroid/adservices/topics/GetTopicsRequest;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/topics/GetTopicsRequest;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/topics/GetTopicsRequest;" "<init>"
          "(Ljava/lang/String;Z)V"
          (dex-iget-object this "Landroid/adservices/topics/GetTopicsRequest$Builder;" "adsSdkName"
            "Ljava/lang/String;")
          (dex-iget-boolean this "Landroid/adservices/topics/GetTopicsRequest$Builder;" "recordObservation" "Z"))
        %new-1))))
(defjava-class "Landroid/adservices/topics/GetTopicsResponse;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/adservices/topics/GetTopicsResponse.java")
(defjava-field "Landroid/adservices/topics/GetTopicsResponse;" "topics" "Ljava/util/List;" :type :jobject
  :access (:private :final))
(defjava "Landroid/adservices/topics/GetTopicsResponse;" "<init>" "(Ljava/util/List;)V" :ret :void :args
  ((topics :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/topics/GetTopicsResponse;" "topics" "Ljava/util/List;" topics)))
(defjava "Landroid/adservices/topics/GetTopicsResponse;" "getTopics" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/adservices/topics/GetTopicsResponse;" "topics" "Ljava/util/List;"))))
(defjava-class "Landroid/adservices/topics/GetTopicsResponse$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/adservices/topics/GetTopicsResponse.java"
  :outer "Landroid/adservices/topics/GetTopicsResponse;")
(defjava-field "Landroid/adservices/topics/GetTopicsResponse$Builder;" "topics" "Ljava/util/List;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/adservices/topics/GetTopicsResponse$Builder;" "<init>" "(Ljava/util/List;)V" :ret :void
  :args ((topics :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/adservices/topics/GetTopicsResponse$Builder;" "topics" "Ljava/util/List;"
      topics)))
(defjava "Landroid/adservices/topics/GetTopicsResponse$Builder;" "build"
  "()Landroid/adservices/topics/GetTopicsResponse;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/topics/GetTopicsResponse;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/topics/GetTopicsResponse;" "<init>"
          "(Ljava/util/List;)V"
          (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
            (dex-iget-object this "Landroid/adservices/topics/GetTopicsResponse$Builder;" "topics"
              "Ljava/util/List;")))
        %new-1))))
(defjava-class "Landroid/adservices/topics/Topic;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/adservices/topics/Topic.java")
(defjava-field "Landroid/adservices/topics/Topic;" "taxonomyVersion" "J" :type :jlong :access
  (:private :final))
(defjava-field "Landroid/adservices/topics/Topic;" "modelVersion" "J" :type :jlong :access (:private :final))
(defjava-field "Landroid/adservices/topics/Topic;" "topicId" "I" :type :jint :access (:private :final))
(defjava "Landroid/adservices/topics/Topic;" "<init>" "(JJI)V" :ret :void :args
  ((taxonomy-version :jlong) (model-version :jlong) (topic-id :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/adservices/topics/Topic;" "taxonomyVersion" "J" taxonomy-version)
    (dex-iput-wide this "Landroid/adservices/topics/Topic;" "modelVersion" "J" model-version)
    (dex-iput this "Landroid/adservices/topics/Topic;" "topicId" "I" topic-id)))
(defjava "Landroid/adservices/topics/Topic;" "getTaxonomyVersion" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/adservices/topics/Topic;" "taxonomyVersion" "J"))))
(defjava "Landroid/adservices/topics/Topic;" "getModelVersion" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/adservices/topics/Topic;" "modelVersion" "J"))))
(defjava "Landroid/adservices/topics/Topic;" "getTopicId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/adservices/topics/Topic;" "topicId" "I"))))
(defjava "Landroid/adservices/topics/Topic;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((t% 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (and
                (let
                  ((%object-1 o))
                  (and
                    (dex-if-nez (dex-instance-of %object-1 "Landroid/adservices/topics/Topic;"))
                    (progn (setq t% (dex-check-cast "Landroid/adservices/topics/Topic;" %object-1)) t)))
                (dex-if-eqz
                  (dex-cmp-long
                    (dex-iget-wide t% "Landroid/adservices/topics/Topic;" "taxonomyVersion" "J")
                    (dex-iget-wide this "Landroid/adservices/topics/Topic;" "taxonomyVersion" "J"))))
              (dex-if-eqz
                (dex-cmp-long
                  (dex-iget-wide t% "Landroid/adservices/topics/Topic;" "modelVersion" "J")
                  (dex-iget-wide this "Landroid/adservices/topics/Topic;" "modelVersion" "J"))))
            (dex-if-eq
              (dex-iget t% "Landroid/adservices/topics/Topic;" "topicId" "I")
              (dex-iget this "Landroid/adservices/topics/Topic;" "topicId" "I"))))))))
(defjava "Landroid/adservices/topics/Topic;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Objects;" "hash" "([Ljava/lang/Object;)I"
        (let
          ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 3)))
          (dex-aput-object %varargs-1 0
            (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;"
              (dex-iget-wide this "Landroid/adservices/topics/Topic;" "taxonomyVersion" "J")))
          (dex-aput-object %varargs-1 1
            (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;"
              (dex-iget-wide this "Landroid/adservices/topics/Topic;" "modelVersion" "J")))
          (dex-aput-object %varargs-1 2
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/adservices/topics/Topic;" "topicId" "I")))
          %varargs-1)))))
(defjava-class "Landroid/adservices/topics/TopicsManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/adservices/topics/TopicsManager.java")
(defjava "Landroid/adservices/topics/TopicsManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/adservices/topics/TopicsManager;" "get"
  "(Landroid/content/Context;)Landroid/adservices/topics/TopicsManager;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/adservices/topics/TopicsManager;")))
        (dex-invoke-direct %new-1 "Landroid/adservices/topics/TopicsManager;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/adservices/topics/TopicsManager;" "getTopics"
  "(Landroid/adservices/topics/GetTopicsRequest;Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((get-topics-request :jobject) (executor :jobject) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/adservices/topics/TopicsManager;" "unavailable"
      "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
      executor
      callback)))
(defjava "Landroid/adservices/topics/TopicsManager;" "unavailable"
  "(Ljava/util/concurrent/Executor;Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((executor :jobject) (receiver :jobject))
  :access (:private :static)
  (block method
    (when (dex-if-eqz receiver) (return-from method))
    (let
      ((r (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V" (:invoke-static "Landroid/adservices/topics/TopicsManager;" "lambda$unavailable$0" "(Landroid/os/OutcomeReceiver;)V") receiver)))
      (if
        (dex-if-nez executor)
        (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V" r)
        (dex-invoke-interface r "Ljava/lang/Runnable;" "run" "()V")))))
(defjava "Landroid/adservices/topics/TopicsManager;" "lambda$unavailable$0" "(Landroid/os/OutcomeReceiver;)V"
  :ret :void
  :args ((receiver :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface receiver "Landroid/os/OutcomeReceiver;" "onError" "(Ljava/lang/Throwable;)V"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "AdServices is not available"))
        %new-1))))
