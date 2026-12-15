;;;; android-nfc.lisp - Java classes of android-nfc, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/nfc/NfcAdapter;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/nfc/NfcAdapter.java")
(defjava-field "Landroid/nfc/NfcAdapter;" "ACTION_NDEF_DISCOVERED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.nfc.action.NDEF_DISCOVERED"))
(defjava-field "Landroid/nfc/NfcAdapter;" "ACTION_TECH_DISCOVERED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.nfc.action.TECH_DISCOVERED"))
(defjava-field "Landroid/nfc/NfcAdapter;" "ACTION_TAG_DISCOVERED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.nfc.action.TAG_DISCOVERED"))
(defjava-field "Landroid/nfc/NfcAdapter;" "ACTION_ADAPTER_STATE_CHANGED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.nfc.action.ADAPTER_STATE_CHANGED"))
(defjava-field "Landroid/nfc/NfcAdapter;" "EXTRA_TAG" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.nfc.extra.TAG"))
(defjava-field "Landroid/nfc/NfcAdapter;" "EXTRA_NDEF_MESSAGES" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.nfc.extra.NDEF_MESSAGES"))
(defjava-field "Landroid/nfc/NfcAdapter;" "EXTRA_ID" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.nfc.extra.ID"))
(defjava-field "Landroid/nfc/NfcAdapter;" "EXTRA_ADAPTER_STATE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.nfc.extra.ADAPTER_STATE"))
(defjava-field "Landroid/nfc/NfcAdapter;" "STATE_OFF" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/nfc/NfcAdapter;" "STATE_TURNING_ON" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/nfc/NfcAdapter;" "STATE_ON" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/nfc/NfcAdapter;" "STATE_TURNING_OFF" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/nfc/NfcAdapter;" "FLAG_READER_NFC_A" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/nfc/NfcAdapter;" "FLAG_READER_NFC_B" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/nfc/NfcAdapter;" "FLAG_READER_NFC_F" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/nfc/NfcAdapter;" "FLAG_READER_NFC_V" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/nfc/NfcAdapter;" "FLAG_READER_NFC_BARCODE" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/nfc/NfcAdapter;" "FLAG_READER_SKIP_NDEF_CHECK" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/nfc/NfcAdapter;" "FLAG_READER_NO_PLATFORM_SOUNDS" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava "Landroid/nfc/NfcAdapter;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/nfc/NfcAdapter;" "getDefaultAdapter" "(Landroid/content/Context;)Landroid/nfc/NfcAdapter;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/nfc/NfcAdapter;" "isEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/nfc/NfcAdapter;" "enableForegroundDispatch"
  "(Landroid/app/Activity;Landroid/app/PendingIntent;[Landroid/content/IntentFilter;[[Ljava/lang/String;)V"
  :ret :void
  :args ((activity :jobject) (intent :jobject) (filters :jarray) (tech-lists :jarray))
  :access (:public)
  (block method))
(defjava "Landroid/nfc/NfcAdapter;" "disableForegroundDispatch" "(Landroid/app/Activity;)V" :ret :void :args
  ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/nfc/NfcAdapter;" "enableReaderMode"
  "(Landroid/app/Activity;Landroid/nfc/NfcAdapter$ReaderCallback;ILandroid/os/Bundle;)V"
  :ret :void
  :args ((activity :jobject) (callback :jobject) (flags :jint) (extras :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/nfc/NfcAdapter;" "disableReaderMode" "(Landroid/app/Activity;)V" :ret :void :args
  ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/nfc/NfcAdapter;" "ignore"
  "(Landroid/nfc/Tag;ILandroid/nfc/NfcAdapter$OnTagRemovedListener;Landroid/os/Handler;)Z"
  :ret :jboolean
  :args ((tag :jobject) (debounce-ms :jint) (tag-removed-listener :jobject) (handler :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/nfc/NfcAdapter$ReaderCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/nfc/NfcAdapter.java"
  :outer "Landroid/nfc/NfcAdapter;")
(defjava "Landroid/nfc/NfcAdapter$ReaderCallback;" "onTagDiscovered" "(Landroid/nfc/Tag;)V" :ret :void :args
  ((tag :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/nfc/NfcAdapter$OnTagRemovedListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/nfc/NfcAdapter.java"
  :outer "Landroid/nfc/NfcAdapter;")
(defjava "Landroid/nfc/NfcAdapter$OnTagRemovedListener;" "onTagRemoved" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/nfc/NfcManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/nfc/NfcManager.java")
(defjava "Landroid/nfc/NfcManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/nfc/NfcManager;" "getDefaultAdapter" "()Landroid/nfc/NfcAdapter;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/nfc/Tag;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/nfc/Tag.java")
(defjava-field "Landroid/nfc/Tag;" "id" "[B" :type :jarray :access (:private :final))
(defjava-field "Landroid/nfc/Tag;" "techList" "[Ljava/lang/String;" :type :jarray :access (:private :final))
(defjava-field "Landroid/nfc/Tag;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/nfc/Tag;" "<init>" "([B[Ljava/lang/String;)V" :ret :void :args
  ((id :jarray) (tech-list :jarray))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/nfc/Tag;" "id" "[B" id)
    (dex-iput-object this "Landroid/nfc/Tag;" "techList" "[Ljava/lang/String;" tech-list)))
(defjava "Landroid/nfc/Tag;" "getId" "()[B" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[B"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/nfc/Tag;" "id" "[B")
          "[B"
          "clone"
          "()Ljava/lang/Object;")))))
(defjava "Landroid/nfc/Tag;" "getTechList" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/nfc/Tag;" "techList" "[Ljava/lang/String;")
          "[Ljava/lang/String;"
          "clone"
          "()Ljava/lang/Object;")))))
(defjava "Landroid/nfc/Tag;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/nfc/Tag;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/nfc/Tag;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/nfc/Tag;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/nfc/Tag$1;")))
        (dex-invoke-direct %new-1 "Landroid/nfc/Tag$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/nfc/Tag$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/nfc/Tag.java")
(defjava "Landroid/nfc/Tag$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/nfc/Tag$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/nfc/Tag;" :ret :jobject :args
  ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/nfc/Tag;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/nfc/Tag$1;" "newArray" "(I)[Landroid/nfc/Tag;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/nfc/Tag;" size))))
(defjava-class "Landroid/nfc/tech/NfcA;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/io/Closeable;")
  :access (:public :final)
  :source "android/nfc/tech/NfcA.java")
(defjava-field "Landroid/nfc/tech/NfcA;" "tag" "Landroid/nfc/Tag;" :type :jobject :access (:private :final))
(defjava-field "Landroid/nfc/tech/NfcA;" "connected" "Z" :type :jboolean :access (:private))
(defjava "Landroid/nfc/tech/NfcA;" "<init>" "(Landroid/nfc/Tag;)V" :ret :void :args
  ((tag :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/nfc/tech/NfcA;" "tag" "Landroid/nfc/Tag;" tag)))
(defjava "Landroid/nfc/tech/NfcA;" "get" "(Landroid/nfc/Tag;)Landroid/nfc/tech/NfcA;" :ret :jobject :args
  ((tag :jobject))
  :access (:public :static)
  (block method
    (when (dex-if-eqz tag) (return-from method 0))
    (let
      ((%array-4 (dex-invoke-virtual tag "Landroid/nfc/Tag;" "getTechList" "()[Ljava/lang/String;"))
        (%i-5 0)
        (t% 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-1))
          (setq t% (dex-aget-object %array-4 %i-5))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-invoke-virtual
                    (dex-const-class "Landroid/nfc/tech/NfcA;")
                    "Ljava/lang/Class;"
                    "getName"
                    "()Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  t%))
              (return-from method
                (let
                  ((%new-3 (dex-new-instance "Landroid/nfc/tech/NfcA;")))
                  (dex-invoke-direct %new-3 "Landroid/nfc/tech/NfcA;" "<init>" "(Landroid/nfc/Tag;)V" tag)
                  %new-3))))
          (setq %i-5 (dex-add-int %i-5 1)))))
    (return-from method 0)))
(defjava "Landroid/nfc/tech/NfcA;" "getTag" "()Landroid/nfc/Tag;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/nfc/tech/NfcA;" "tag" "Landroid/nfc/Tag;"))))
(defjava "Landroid/nfc/tech/NfcA;" "connect" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/io/IOException;")))
        (dex-invoke-direct %new-1 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "NFC is not available"))
        %new-1))))
(defjava "Landroid/nfc/tech/NfcA;" "isConnected" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/nfc/tech/NfcA;" "connected" "Z"))))
(defjava "Landroid/nfc/tech/NfcA;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/nfc/tech/NfcA;" "connected" "Z" 0)))
(defjava "Landroid/nfc/tech/NfcA;" "getMaxTransceiveLength" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 253)))
(defjava "Landroid/nfc/tech/NfcA;" "transceive" "([B)[B" :ret :jarray :args
  ((data :jarray))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/io/IOException;")))
        (dex-invoke-direct %new-1 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Tag is not connected"))
        %new-1))))
(defjava "Landroid/nfc/tech/NfcA;" "getAtqa" "()[B" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method (dex-new-array "[B" 2))))
(defjava "Landroid/nfc/tech/NfcA;" "getSak" "()S" :ret :jshort :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/nfc/tech/NfcA;" "setTimeout" "(I)V" :ret :void :args
  ((timeout :jint))
  :access (:public)
  (block method))
(defjava "Landroid/nfc/tech/NfcA;" "getTimeout" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
