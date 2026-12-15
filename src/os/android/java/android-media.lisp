;;;; android-media.lisp - Java classes of android-media, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/media/AudioAttributes;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/media/AudioAttributes.java")
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_MEDIA" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_VOICE_COMMUNICATION" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_VOICE_COMMUNICATION_SIGNALLING" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_ALARM" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_NOTIFICATION" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_NOTIFICATION_RINGTONE" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_NOTIFICATION_COMMUNICATION_REQUEST" "I" :type :jint
  :access (:public :static :final)
  :value 7)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_NOTIFICATION_COMMUNICATION_INSTANT" "I" :type :jint
  :access (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_NOTIFICATION_COMMUNICATION_DELAYED" "I" :type :jint
  :access (:public :static :final)
  :value 9)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_NOTIFICATION_EVENT" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_ASSISTANCE_ACCESSIBILITY" "I" :type :jint :access
  (:public :static :final)
  :value 11)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_ASSISTANCE_NAVIGATION_GUIDANCE" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_ASSISTANCE_SONIFICATION" "I" :type :jint :access
  (:public :static :final)
  :value 13)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_GAME" "I" :type :jint :access
  (:public :static :final)
  :value 14)
(defjava-field "Landroid/media/AudioAttributes;" "USAGE_ASSISTANT" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/media/AudioAttributes;" "CONTENT_TYPE_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioAttributes;" "CONTENT_TYPE_SPEECH" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioAttributes;" "CONTENT_TYPE_MUSIC" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioAttributes;" "CONTENT_TYPE_MOVIE" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioAttributes;" "CONTENT_TYPE_SONIFICATION" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioAttributes;" "FLAG_AUDIBILITY_ENFORCED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioAttributes;" "FLAG_HW_AV_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/media/AudioAttributes;" "FLAG_LOW_LATENCY" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/media/AudioAttributes;" "ALLOW_CAPTURE_BY_ALL" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioAttributes;" "ALLOW_CAPTURE_BY_SYSTEM" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioAttributes;" "ALLOW_CAPTURE_BY_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioAttributes;" "usage" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioAttributes;" "contentType" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioAttributes;" "flags" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioAttributes;" "legacyStream" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioAttributes;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/media/AudioAttributes;" "<init>" "(IIII)V" :ret :void :args
  ((usage :jint) (content-type :jint) (flags :jint) (legacy-stream :jint))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/AudioAttributes;" "usage" "I" usage)
    (dex-iput this "Landroid/media/AudioAttributes;" "contentType" "I" content-type)
    (dex-iput this "Landroid/media/AudioAttributes;" "flags" "I" flags)
    (dex-iput this "Landroid/media/AudioAttributes;" "legacyStream" "I" legacy-stream)))
(defjava "Landroid/media/AudioAttributes;" "getUsage" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioAttributes;" "usage" "I"))))
(defjava "Landroid/media/AudioAttributes;" "getContentType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioAttributes;" "contentType" "I"))))
(defjava "Landroid/media/AudioAttributes;" "getFlags" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioAttributes;" "flags" "I"))))
(defjava "Landroid/media/AudioAttributes;" "getVolumeControlStream" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/media/AudioAttributes;" "legacyStream" "I")
        (dex-sget "Landroid/media/AudioManager;" "USE_DEFAULT_STREAM_TYPE" "I"))
      (return-from method (dex-iget this "Landroid/media/AudioAttributes;" "legacyStream" "I")))
    (return-from method
      (block switch-1
        (let
          ((%switch-2 (dex-iget this "Landroid/media/AudioAttributes;" "usage" "I")))
          (tagbody
            (dex-sparse-switch %switch-2
              ((2) case-3)
              ((3) case-4)
              ((4) case-5)
              ((6) case-6)
              ((5 7 8 9 10) case-7)
              ((11) case-8)
              ((13) case-9)
              (:default case-10))
            case-3
            (return-from switch-1 (dex-sget "Landroid/media/AudioManager;" "STREAM_VOICE_CALL" "I"))
            case-4
            (return-from switch-1 (dex-sget "Landroid/media/AudioManager;" "STREAM_DTMF" "I"))
            case-5
            (return-from switch-1 (dex-sget "Landroid/media/AudioManager;" "STREAM_ALARM" "I"))
            case-6
            (return-from switch-1 (dex-sget "Landroid/media/AudioManager;" "STREAM_RING" "I"))
            case-7
            (return-from switch-1 (dex-sget "Landroid/media/AudioManager;" "STREAM_NOTIFICATION" "I"))
            case-8
            (return-from switch-1 (dex-sget "Landroid/media/AudioManager;" "STREAM_ACCESSIBILITY" "I"))
            case-9
            (return-from switch-1 (dex-sget "Landroid/media/AudioManager;" "STREAM_SYSTEM" "I"))
            case-10
            (return-from switch-1 (dex-sget "Landroid/media/AudioManager;" "STREAM_MUSIC" "I"))))))))
(defjava "Landroid/media/AudioAttributes;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                    (dex-if-nez (dex-instance-of %object-1 "Landroid/media/AudioAttributes;"))
                    (progn (setq a (dex-check-cast "Landroid/media/AudioAttributes;" %object-1)) t)))
                (dex-if-eq
                  (dex-iget a "Landroid/media/AudioAttributes;" "usage" "I")
                  (dex-iget this "Landroid/media/AudioAttributes;" "usage" "I")))
              (dex-if-eq
                (dex-iget a "Landroid/media/AudioAttributes;" "contentType" "I")
                (dex-iget this "Landroid/media/AudioAttributes;" "contentType" "I")))
            (dex-if-eq
              (dex-iget a "Landroid/media/AudioAttributes;" "flags" "I")
              (dex-iget this "Landroid/media/AudioAttributes;" "flags" "I"))))))))
(defjava "Landroid/media/AudioAttributes;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Objects;" "hash" "([Ljava/lang/Object;)I"
        (let
          ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 3)))
          (dex-aput-object %varargs-1 0
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/media/AudioAttributes;" "usage" "I")))
          (dex-aput-object %varargs-1 1
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/media/AudioAttributes;" "contentType" "I")))
          (dex-aput-object %varargs-1 2
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/media/AudioAttributes;" "flags" "I")))
          %varargs-1)))))
(defjava "Landroid/media/AudioAttributes;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "AudioAttributes: usage="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/media/AudioAttributes;" "usage" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " content="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/media/AudioAttributes;" "contentType" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " flags=0x"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
            (dex-iget this "Landroid/media/AudioAttributes;" "flags" "I")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/media/AudioAttributes;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioAttributes;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (f :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/media/AudioAttributes;" "usage" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/media/AudioAttributes;" "contentType" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/media/AudioAttributes;" "flags" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/media/AudioAttributes;" "legacyStream" "I"))))
(defjava "Landroid/media/AudioAttributes;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/AudioAttributes;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/AudioAttributes$1;")))
        (dex-invoke-direct %new-1 "Landroid/media/AudioAttributes$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/AudioAttributes$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/media/AudioAttributes.java")
(defjava "Landroid/media/AudioAttributes$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/AudioAttributes$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/media/AudioAttributes;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/AudioAttributes;")))
        (dex-invoke-direct %new-1 "Landroid/media/AudioAttributes;" "<init>" "(IIII)V"
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I"))
        %new-1))))
(defjava "Landroid/media/AudioAttributes$1;" "newArray" "(I)[Landroid/media/AudioAttributes;" :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/media/AudioAttributes;" size))))
(defjava-class "Landroid/media/AudioAttributes$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/media/AudioAttributes.java"
  :outer "Landroid/media/AudioAttributes;")
(defjava-field "Landroid/media/AudioAttributes$Builder;" "usage" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/AudioAttributes$Builder;" "contentType" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/AudioAttributes$Builder;" "flags" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/AudioAttributes$Builder;" "legacyStream" "I" :type :jint :access (:private))
(defjava "Landroid/media/AudioAttributes$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
      (dex-sget "Landroid/media/AudioAttributes;" "USAGE_UNKNOWN" "I"))
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
      (dex-sget "Landroid/media/AudioAttributes;" "CONTENT_TYPE_UNKNOWN" "I"))
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "legacyStream" "I"
      (dex-sget "Landroid/media/AudioManager;" "USE_DEFAULT_STREAM_TYPE" "I"))))
(defjava "Landroid/media/AudioAttributes$Builder;" "<init>" "(Landroid/media/AudioAttributes;)V" :ret :void
  :args ((aa :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
      (dex-sget "Landroid/media/AudioAttributes;" "USAGE_UNKNOWN" "I"))
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
      (dex-sget "Landroid/media/AudioAttributes;" "CONTENT_TYPE_UNKNOWN" "I"))
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "legacyStream" "I"
      (dex-sget "Landroid/media/AudioManager;" "USE_DEFAULT_STREAM_TYPE" "I"))
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
      (dex-iget aa "Landroid/media/AudioAttributes;" "usage" "I"))
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
      (dex-iget aa "Landroid/media/AudioAttributes;" "contentType" "I"))
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "flags" "I"
      (dex-iget aa "Landroid/media/AudioAttributes;" "flags" "I"))
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "legacyStream" "I"
      (dex-iget aa "Landroid/media/AudioAttributes;" "legacyStream" "I"))))
(defjava "Landroid/media/AudioAttributes$Builder;" "build" "()Landroid/media/AudioAttributes;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/AudioAttributes;")))
        (dex-invoke-direct %new-1 "Landroid/media/AudioAttributes;" "<init>" "(IIII)V"
          (dex-iget this "Landroid/media/AudioAttributes$Builder;" "usage" "I")
          (dex-iget this "Landroid/media/AudioAttributes$Builder;" "contentType" "I")
          (dex-iget this "Landroid/media/AudioAttributes$Builder;" "flags" "I")
          (dex-iget this "Landroid/media/AudioAttributes$Builder;" "legacyStream" "I"))
        %new-1))))
(defjava "Landroid/media/AudioAttributes$Builder;" "setUsage" "(I)Landroid/media/AudioAttributes$Builder;" :ret
  :jobject :args
  ((usage :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I" usage)
    (return-from method this)))
(defjava "Landroid/media/AudioAttributes$Builder;" "setContentType"
  "(I)Landroid/media/AudioAttributes$Builder;"
  :ret :jobject
  :args ((content-type :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I" content-type)
    (return-from method this)))
(defjava "Landroid/media/AudioAttributes$Builder;" "setFlags" "(I)Landroid/media/AudioAttributes$Builder;" :ret
  :jobject :args
  ((flags :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "flags" "I"
      (dex-or-int
        (dex-iget this "Landroid/media/AudioAttributes$Builder;" "flags" "I")
        (dex-and-int flags 1023)))
    (return-from method this)))
(defjava "Landroid/media/AudioAttributes$Builder;" "setAllowedCapturePolicy"
  "(I)Landroid/media/AudioAttributes$Builder;"
  :ret :jobject
  :args ((capture-policy :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/media/AudioAttributes$Builder;" "setHapticChannelsMuted"
  "(Z)Landroid/media/AudioAttributes$Builder;"
  :ret :jobject
  :args ((muted :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/media/AudioAttributes$Builder;" "setLegacyStreamType"
  "(I)Landroid/media/AudioAttributes$Builder;"
  :ret :jobject
  :args ((stream-type :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/AudioAttributes$Builder;" "legacyStream" "I" stream-type)
    (block break-1
      (let
        ((%switch-2 stream-type))
        (tagbody
          (dex-sparse-switch %switch-2
            ((0) case-3)
            ((1) case-4)
            ((2) case-5)
            ((3) case-6)
            ((4) case-7)
            ((5) case-8)
            ((8) case-9)
            ((10) case-10)
            (:default case-11))
          case-3
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "CONTENT_TYPE_SPEECH" "I"))
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "USAGE_VOICE_COMMUNICATION" "I"))
          (return-from break-1)
          case-4
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "CONTENT_TYPE_SONIFICATION" "I"))
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "USAGE_ASSISTANCE_SONIFICATION" "I"))
          (return-from break-1)
          case-5
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "CONTENT_TYPE_SONIFICATION" "I"))
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "USAGE_NOTIFICATION_RINGTONE" "I"))
          (return-from break-1)
          case-6
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "CONTENT_TYPE_MUSIC" "I"))
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "USAGE_MEDIA" "I"))
          (return-from break-1)
          case-7
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "CONTENT_TYPE_SONIFICATION" "I"))
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "USAGE_ALARM" "I"))
          (return-from break-1)
          case-8
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "CONTENT_TYPE_SONIFICATION" "I"))
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "USAGE_NOTIFICATION" "I"))
          (return-from break-1)
          case-9
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "CONTENT_TYPE_SONIFICATION" "I"))
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "USAGE_VOICE_COMMUNICATION_SIGNALLING" "I"))
          (return-from break-1)
          case-10
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "CONTENT_TYPE_SPEECH" "I"))
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "USAGE_ASSISTANCE_ACCESSIBILITY" "I"))
          (return-from break-1)
          case-11
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "contentType" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "CONTENT_TYPE_UNKNOWN" "I"))
          (dex-iput this "Landroid/media/AudioAttributes$Builder;" "usage" "I"
            (dex-sget "Landroid/media/AudioAttributes;" "USAGE_UNKNOWN" "I"))
          (return-from break-1))))
    (return-from method this)))
(defjava-class "Landroid/media/AudioDeviceCallback;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/media/AudioDeviceCallback.java")
(defjava "Landroid/media/AudioDeviceCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/AudioDeviceCallback;" "onAudioDevicesAdded" "([Landroid/media/AudioDeviceInfo;)V" :ret
  :void :args
  ((added-devices :jarray))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioDeviceCallback;" "onAudioDevicesRemoved" "([Landroid/media/AudioDeviceInfo;)V"
  :ret :void
  :args ((removed-devices :jarray))
  :access (:public)
  (block method))
(defjava-class "Landroid/media/AudioDeviceInfo;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/AudioDeviceInfo.java")
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_BUILTIN_EARPIECE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_BUILTIN_SPEAKER" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_WIRED_HEADSET" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_WIRED_HEADPHONES" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_LINE_ANALOG" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_LINE_DIGITAL" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_BLUETOOTH_SCO" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_BLUETOOTH_A2DP" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_HDMI" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_HDMI_ARC" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_USB_DEVICE" "I" :type :jint :access
  (:public :static :final)
  :value 11)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_USB_ACCESSORY" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_DOCK" "I" :type :jint :access
  (:public :static :final)
  :value 13)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_FM" "I" :type :jint :access
  (:public :static :final)
  :value 14)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_BUILTIN_MIC" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_FM_TUNER" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_TV_TUNER" "I" :type :jint :access
  (:public :static :final)
  :value 17)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_TELEPHONY" "I" :type :jint :access
  (:public :static :final)
  :value 18)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_AUX_LINE" "I" :type :jint :access
  (:public :static :final)
  :value 19)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_IP" "I" :type :jint :access
  (:public :static :final)
  :value 20)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_BUS" "I" :type :jint :access
  (:public :static :final)
  :value 21)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_USB_HEADSET" "I" :type :jint :access
  (:public :static :final)
  :value 22)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_HEARING_AID" "I" :type :jint :access
  (:public :static :final)
  :value 23)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_BUILTIN_SPEAKER_SAFE" "I" :type :jint :access
  (:public :static :final)
  :value 24)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_REMOTE_SUBMIX" "I" :type :jint :access
  (:public :static :final)
  :value 25)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_BLE_HEADSET" "I" :type :jint :access
  (:public :static :final)
  :value 26)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_BLE_SPEAKER" "I" :type :jint :access
  (:public :static :final)
  :value 27)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_HDMI_EARC" "I" :type :jint :access
  (:public :static :final)
  :value 29)
(defjava-field "Landroid/media/AudioDeviceInfo;" "TYPE_BLE_BROADCAST" "I" :type :jint :access
  (:public :static :final)
  :value 30)
(defjava-field "Landroid/media/AudioDeviceInfo;" "id" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioDeviceInfo;" "type" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioDeviceInfo;" "sink" "Z" :type :jboolean :access (:private :final))
(defjava "Landroid/media/AudioDeviceInfo;" "<init>" "(IIZ)V" :ret :void :args
  ((id :jint) (type :jint) (sink :jboolean))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/AudioDeviceInfo;" "id" "I" id)
    (dex-iput this "Landroid/media/AudioDeviceInfo;" "type" "I" type)
    (dex-iput-boolean this "Landroid/media/AudioDeviceInfo;" "sink" "Z" sink)))
(defjava "Landroid/media/AudioDeviceInfo;" "getId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioDeviceInfo;" "id" "I"))))
(defjava "Landroid/media/AudioDeviceInfo;" "getType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioDeviceInfo;" "type" "I"))))
(defjava "Landroid/media/AudioDeviceInfo;" "isSink" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/media/AudioDeviceInfo;" "sink" "Z"))))
(defjava "Landroid/media/AudioDeviceInfo;" "isSource" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i (not (dex-if-nez (dex-iget-boolean this "Landroid/media/AudioDeviceInfo;" "sink" "Z")))))))
(defjava "Landroid/media/AudioDeviceInfo;" "getProductName" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string "ScarletNX"))))
(defjava "Landroid/media/AudioDeviceInfo;" "getAddress" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string ""))))
(defjava "Landroid/media/AudioDeviceInfo;" "getSampleRates" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%array-1 (dex-new-array "[I" 1)))
        (dex-aput %array-1 0 (dex-sget "Landroid/media/AudioTrack;" "NATIVE_RATE" "I"))
        %array-1))))
(defjava "Landroid/media/AudioDeviceInfo;" "getChannelCounts" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let ((%array-1 (dex-new-array "[I" 2))) (dex-aput %array-1 0 1) (dex-aput %array-1 1 2) %array-1))))
(defjava "Landroid/media/AudioDeviceInfo;" "getEncodings" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let ((%array-1 (dex-new-array "[I" 2))) (dex-aput %array-1 0 2) (dex-aput %array-1 1 4) %array-1))))
(defjava-class "Landroid/media/AudioFocusRequest;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/AudioFocusRequest.java")
(defjava-field "Landroid/media/AudioFocusRequest;" "focusGain" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioFocusRequest;" "attributes" "Landroid/media/AudioAttributes;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/media/AudioFocusRequest;" "listener"
  "Landroid/media/AudioManager$OnAudioFocusChangeListener;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/media/AudioFocusRequest;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/AudioFocusRequest;" "delayed" "Z" :type :jboolean :access (:private :final))
(defjava-field "Landroid/media/AudioFocusRequest;" "pauses" "Z" :type :jboolean :access (:private :final))
(defjava-field "Landroid/media/AudioFocusRequest;" "locks" "Z" :type :jboolean :access (:private :final))
(defjava "Landroid/media/AudioFocusRequest;" "<init>" "(Landroid/media/AudioFocusRequest$Builder;)V" :ret :void
  :args ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/AudioFocusRequest;" "focusGain" "I"
      (dex-iget b "Landroid/media/AudioFocusRequest$Builder;" "focusGain" "I"))
    (dex-iput-object this "Landroid/media/AudioFocusRequest;" "attributes" "Landroid/media/AudioAttributes;"
      (dex-iget-object b "Landroid/media/AudioFocusRequest$Builder;" "attributes"
        "Landroid/media/AudioAttributes;"))
    (dex-iput-object this "Landroid/media/AudioFocusRequest;" "listener"
      "Landroid/media/AudioManager$OnAudioFocusChangeListener;"
      (dex-iget-object b "Landroid/media/AudioFocusRequest$Builder;" "listener"
        "Landroid/media/AudioManager$OnAudioFocusChangeListener;"))
    (dex-iput-object this "Landroid/media/AudioFocusRequest;" "handler" "Landroid/os/Handler;"
      (dex-iget-object b "Landroid/media/AudioFocusRequest$Builder;" "handler" "Landroid/os/Handler;"))
    (dex-iput-boolean this "Landroid/media/AudioFocusRequest;" "delayed" "Z"
      (dex-iget-boolean b "Landroid/media/AudioFocusRequest$Builder;" "delayed" "Z"))
    (dex-iput-boolean this "Landroid/media/AudioFocusRequest;" "pauses" "Z"
      (dex-iget-boolean b "Landroid/media/AudioFocusRequest$Builder;" "pauses" "Z"))
    (dex-iput-boolean this "Landroid/media/AudioFocusRequest;" "locks" "Z"
      (dex-iget-boolean b "Landroid/media/AudioFocusRequest$Builder;" "locks" "Z"))))
(defjava "Landroid/media/AudioFocusRequest;" "getFocusGain" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioFocusRequest;" "focusGain" "I"))))
(defjava "Landroid/media/AudioFocusRequest;" "getAudioAttributes" "()Landroid/media/AudioAttributes;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/AudioFocusRequest;" "attributes" "Landroid/media/AudioAttributes;"))))
(defjava "Landroid/media/AudioFocusRequest;" "acceptsDelayedFocusGain" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/media/AudioFocusRequest;" "delayed" "Z"))))
(defjava "Landroid/media/AudioFocusRequest;" "willPauseWhenDucked" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/media/AudioFocusRequest;" "pauses" "Z"))))
(defjava "Landroid/media/AudioFocusRequest;" "locksFocus" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/media/AudioFocusRequest;" "locks" "Z"))))
(defjava-class "Landroid/media/AudioFocusRequest$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/media/AudioFocusRequest.java"
  :outer "Landroid/media/AudioFocusRequest;")
(defjava-field "Landroid/media/AudioFocusRequest$Builder;" "focusGain" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/AudioFocusRequest$Builder;" "attributes" "Landroid/media/AudioAttributes;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/media/AudioFocusRequest$Builder;" "listener"
  "Landroid/media/AudioManager$OnAudioFocusChangeListener;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/media/AudioFocusRequest$Builder;" "handler" "Landroid/os/Handler;" :type :jobject
  :access (:private))
(defjava-field "Landroid/media/AudioFocusRequest$Builder;" "delayed" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/media/AudioFocusRequest$Builder;" "pauses" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/media/AudioFocusRequest$Builder;" "locks" "Z" :type :jboolean :access (:private))
(defjava "Landroid/media/AudioFocusRequest$Builder;" "<init>" "(I)V" :ret :void :args
  ((focus-gain :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/AudioFocusRequest$Builder;" "attributes"
      "Landroid/media/AudioAttributes;"
      (dex-invoke-virtual
        (let
          ((%new-1 (dex-new-instance "Landroid/media/AudioAttributes$Builder;")))
          (dex-invoke-direct %new-1 "Landroid/media/AudioAttributes$Builder;" "<init>" "()V")
          %new-1)
        "Landroid/media/AudioAttributes$Builder;"
        "build"
        "()Landroid/media/AudioAttributes;"))
    (dex-invoke-virtual this "Landroid/media/AudioFocusRequest$Builder;" "setFocusGain"
      "(I)Landroid/media/AudioFocusRequest$Builder;"
      focus-gain)))
(defjava "Landroid/media/AudioFocusRequest$Builder;" "<init>" "(Landroid/media/AudioFocusRequest;)V" :ret :void
  :args ((request :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/AudioFocusRequest$Builder;" "attributes"
      "Landroid/media/AudioAttributes;"
      (dex-invoke-virtual
        (let
          ((%new-1 (dex-new-instance "Landroid/media/AudioAttributes$Builder;")))
          (dex-invoke-direct %new-1 "Landroid/media/AudioAttributes$Builder;" "<init>" "()V")
          %new-1)
        "Landroid/media/AudioAttributes$Builder;"
        "build"
        "()Landroid/media/AudioAttributes;"))
    (dex-iput this "Landroid/media/AudioFocusRequest$Builder;" "focusGain" "I"
      (dex-iget request "Landroid/media/AudioFocusRequest;" "focusGain" "I"))
    (dex-iput-object this "Landroid/media/AudioFocusRequest$Builder;" "attributes"
      "Landroid/media/AudioAttributes;"
      (dex-iget-object request "Landroid/media/AudioFocusRequest;" "attributes"
        "Landroid/media/AudioAttributes;"))
    (dex-iput-object this "Landroid/media/AudioFocusRequest$Builder;" "listener"
      "Landroid/media/AudioManager$OnAudioFocusChangeListener;"
      (dex-iget-object request "Landroid/media/AudioFocusRequest;" "listener"
        "Landroid/media/AudioManager$OnAudioFocusChangeListener;"))
    (dex-iput-object this "Landroid/media/AudioFocusRequest$Builder;" "handler" "Landroid/os/Handler;"
      (dex-iget-object request "Landroid/media/AudioFocusRequest;" "handler" "Landroid/os/Handler;"))
    (dex-iput-boolean this "Landroid/media/AudioFocusRequest$Builder;" "delayed" "Z"
      (dex-iget-boolean request "Landroid/media/AudioFocusRequest;" "delayed" "Z"))
    (dex-iput-boolean this "Landroid/media/AudioFocusRequest$Builder;" "pauses" "Z"
      (dex-iget-boolean request "Landroid/media/AudioFocusRequest;" "pauses" "Z"))
    (dex-iput-boolean this "Landroid/media/AudioFocusRequest$Builder;" "locks" "Z"
      (dex-iget-boolean request "Landroid/media/AudioFocusRequest;" "locks" "Z"))))
(defjava "Landroid/media/AudioFocusRequest$Builder;" "setFocusGain"
  "(I)Landroid/media/AudioFocusRequest$Builder;"
  :ret :jobject
  :args ((focus-gain :jint))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-lt focus-gain (dex-sget "Landroid/media/AudioManager;" "AUDIOFOCUS_GAIN" "I"))
        (dex-if-gt focus-gain
          (dex-sget "Landroid/media/AudioManager;" "AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE" "I")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Illegal audio focus gain type "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                focus-gain)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput this "Landroid/media/AudioFocusRequest$Builder;" "focusGain" "I" focus-gain)
    (return-from method this)))
(defjava "Landroid/media/AudioFocusRequest$Builder;" "setOnAudioFocusChangeListener"
  "(Landroid/media/AudioManager$OnAudioFocusChangeListener;)Landroid/media/AudioFocusRequest$Builder;"
  :ret :jobject
  :args ((listener :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz listener)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Illegal null focus listener"))
          %new-1)))
    (dex-iput-object this "Landroid/media/AudioFocusRequest$Builder;" "listener"
      "Landroid/media/AudioManager$OnAudioFocusChangeListener;"
      listener)
    (dex-iput-object this "Landroid/media/AudioFocusRequest$Builder;" "handler" "Landroid/os/Handler;" 0)
    (return-from method this)))
(defjava "Landroid/media/AudioFocusRequest$Builder;" "setOnAudioFocusChangeListener"
  "(Landroid/media/AudioManager$OnAudioFocusChangeListener;Landroid/os/Handler;)Landroid/media/AudioFocusRequest$Builder;"
  :ret :jobject
  :args ((listener :jobject) (handler :jobject))
  :access (:public)
  (block method
    (when
      (or (dex-if-eqz listener) (dex-if-eqz handler))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Illegal null focus listener or handler"))
          %new-1)))
    (dex-iput-object this "Landroid/media/AudioFocusRequest$Builder;" "listener"
      "Landroid/media/AudioManager$OnAudioFocusChangeListener;"
      listener)
    (dex-iput-object this "Landroid/media/AudioFocusRequest$Builder;" "handler" "Landroid/os/Handler;" handler)
    (return-from method this)))
(defjava "Landroid/media/AudioFocusRequest$Builder;" "setAudioAttributes"
  "(Landroid/media/AudioAttributes;)Landroid/media/AudioFocusRequest$Builder;"
  :ret :jobject
  :args ((attributes :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz attributes)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Illegal null AudioAttributes"))
          %new-1)))
    (dex-iput-object this "Landroid/media/AudioFocusRequest$Builder;" "attributes"
      "Landroid/media/AudioAttributes;"
      attributes)
    (return-from method this)))
(defjava "Landroid/media/AudioFocusRequest$Builder;" "setWillPauseWhenDucked"
  "(Z)Landroid/media/AudioFocusRequest$Builder;"
  :ret :jobject
  :args ((pause-on-duck :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/media/AudioFocusRequest$Builder;" "pauses" "Z" pause-on-duck)
    (return-from method this)))
(defjava "Landroid/media/AudioFocusRequest$Builder;" "setAcceptsDelayedFocusGain"
  "(Z)Landroid/media/AudioFocusRequest$Builder;"
  :ret :jobject
  :args ((accepts-delayed-focus-gain :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/media/AudioFocusRequest$Builder;" "delayed" "Z" accepts-delayed-focus-gain)
    (return-from method this)))
(defjava "Landroid/media/AudioFocusRequest$Builder;" "setForceDucking"
  "(Z)Landroid/media/AudioFocusRequest$Builder;"
  :ret :jobject
  :args ((force-ducking :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/media/AudioFocusRequest$Builder;" "build" "()Landroid/media/AudioFocusRequest;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (and
        (or
          (dex-if-nez (dex-iget-boolean this "Landroid/media/AudioFocusRequest$Builder;" "delayed" "Z"))
          (dex-if-nez (dex-iget-boolean this "Landroid/media/AudioFocusRequest$Builder;" "pauses" "Z")))
        (dex-if-eqz
          (dex-iget-object this "Landroid/media/AudioFocusRequest$Builder;" "listener"
            "Landroid/media/AudioManager$OnAudioFocusChangeListener;")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Can't use delayed focus or pause on duck without a listener"))
          %new-1)))
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/media/AudioFocusRequest;")))
        (dex-invoke-direct %new-2 "Landroid/media/AudioFocusRequest;" "<init>"
          "(Landroid/media/AudioFocusRequest$Builder;)V"
          this)
        %new-2))))
(defjava-class "Landroid/media/AudioFormat;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/media/AudioFormat.java")
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_INVALID" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_PCM_16BIT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_PCM_8BIT" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_PCM_FLOAT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_AC3" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_E_AC3" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_DTS" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_DTS_HD" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_MP3" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_AAC_LC" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_AAC_HE_V1" "I" :type :jint :access
  (:public :static :final)
  :value 11)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_AAC_HE_V2" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_IEC61937" "I" :type :jint :access
  (:public :static :final)
  :value 13)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_DOLBY_TRUEHD" "I" :type :jint :access
  (:public :static :final)
  :value 14)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_AAC_ELD" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_AAC_XHE" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_AC4" "I" :type :jint :access
  (:public :static :final)
  :value 17)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_E_AC3_JOC" "I" :type :jint :access
  (:public :static :final)
  :value 18)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_DOLBY_MAT" "I" :type :jint :access
  (:public :static :final)
  :value 19)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_OPUS" "I" :type :jint :access
  (:public :static :final)
  :value 20)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_PCM_24BIT_PACKED" "I" :type :jint :access
  (:public :static :final)
  :value 21)
(defjava-field "Landroid/media/AudioFormat;" "ENCODING_PCM_32BIT" "I" :type :jint :access
  (:public :static :final)
  :value 22)
(defjava-field "Landroid/media/AudioFormat;" "SAMPLE_RATE_UNSPECIFIED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_INVALID" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_OUT_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_OUT_FRONT_LEFT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_OUT_FRONT_RIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_OUT_FRONT_CENTER" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_OUT_LOW_FREQUENCY" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_OUT_BACK_LEFT" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_OUT_BACK_RIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_OUT_MONO" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_OUT_STEREO" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_OUT_QUAD" "I" :type :jint :access
  (:public :static :final)
  :value 204)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_OUT_5POINT1" "I" :type :jint :access
  (:public :static :final)
  :value 252)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_IN_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_IN_LEFT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_IN_RIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_IN_FRONT" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_IN_BACK" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_IN_MONO" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/media/AudioFormat;" "CHANNEL_IN_STEREO" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/media/AudioFormat;" "encoding" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioFormat;" "sampleRate" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioFormat;" "channelMask" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioFormat;" "channelIndexMask" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioFormat;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/media/AudioFormat;" "<init>" "(IIII)V" :ret :void :args
  ((encoding :jint) (sample-rate :jint) (channel-mask :jint) (channel-index-mask :jint))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/AudioFormat;" "encoding" "I" encoding)
    (dex-iput this "Landroid/media/AudioFormat;" "sampleRate" "I" sample-rate)
    (dex-iput this "Landroid/media/AudioFormat;" "channelMask" "I" channel-mask)
    (dex-iput this "Landroid/media/AudioFormat;" "channelIndexMask" "I" channel-index-mask)))
(defjava "Landroid/media/AudioFormat;" "getEncoding" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioFormat;" "encoding" "I"))))
(defjava "Landroid/media/AudioFormat;" "getSampleRate" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioFormat;" "sampleRate" "I"))))
(defjava "Landroid/media/AudioFormat;" "getChannelMask" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioFormat;" "channelMask" "I"))))
(defjava "Landroid/media/AudioFormat;" "getChannelIndexMask" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioFormat;" "channelIndexMask" "I"))))
(defjava "Landroid/media/AudioFormat;" "getChannelCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-static "Ljava/lang/Integer;" "bitCount" "(I)I" (dex-iget this "Landroid/media/AudioFormat;" "channelIndexMask" "I"))))
      (return-from method
        (if
          (dex-if-nez n)
          n
          (dex-invoke-static "Ljava/lang/Integer;" "bitCount" "(I)I"
            (dex-iget this "Landroid/media/AudioFormat;" "channelMask" "I")))))))
(defjava "Landroid/media/AudioFormat;" "getFrameSizeInBytes" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (let
      ((sample (block switch-1 (let ((%switch-2 (dex-iget this "Landroid/media/AudioFormat;" "encoding" "I"))) (tagbody (dex-sparse-switch %switch-2 ((3) case-3) ((2 1) case-4) ((21) case-5) ((4 22) case-6) (:default case-7)) case-3 (return-from switch-1 1) case-4 (return-from switch-1 2) case-5 (return-from switch-1 3) case-6 (return-from switch-1 4) case-7 (return-from switch-1 0))))))
      (return-from method
        (if
          (dex-if-nez sample)
          (dex-mul-int sample
            (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 1
              (dex-invoke-virtual this "Landroid/media/AudioFormat;" "getChannelCount" "()I")))
          1)))))
(defjava "Landroid/media/AudioFormat;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((f 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (and
                (and
                  (let
                    ((%object-1 o))
                    (and
                      (dex-if-nez (dex-instance-of %object-1 "Landroid/media/AudioFormat;"))
                      (progn (setq f (dex-check-cast "Landroid/media/AudioFormat;" %object-1)) t)))
                  (dex-if-eq
                    (dex-iget f "Landroid/media/AudioFormat;" "encoding" "I")
                    (dex-iget this "Landroid/media/AudioFormat;" "encoding" "I")))
                (dex-if-eq
                  (dex-iget f "Landroid/media/AudioFormat;" "sampleRate" "I")
                  (dex-iget this "Landroid/media/AudioFormat;" "sampleRate" "I")))
              (dex-if-eq
                (dex-iget f "Landroid/media/AudioFormat;" "channelMask" "I")
                (dex-iget this "Landroid/media/AudioFormat;" "channelMask" "I")))
            (dex-if-eq
              (dex-iget f "Landroid/media/AudioFormat;" "channelIndexMask" "I")
              (dex-iget this "Landroid/media/AudioFormat;" "channelIndexMask" "I"))))))))
(defjava "Landroid/media/AudioFormat;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Objects;" "hash" "([Ljava/lang/Object;)I"
        (let
          ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 4)))
          (dex-aput-object %varargs-1 0
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/media/AudioFormat;" "encoding" "I")))
          (dex-aput-object %varargs-1 1
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/media/AudioFormat;" "sampleRate" "I")))
          (dex-aput-object %varargs-1 2
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/media/AudioFormat;" "channelMask" "I")))
          (dex-aput-object %varargs-1 3
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/media/AudioFormat;" "channelIndexMask" "I")))
          %varargs-1)))))
(defjava "Landroid/media/AudioFormat;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "AudioFormat: props=0, enc="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/media/AudioFormat;" "encoding" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", chan=0x"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
            (dex-iget this "Landroid/media/AudioFormat;" "channelMask" "I")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", chan_index=0x"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
            (dex-iget this "Landroid/media/AudioFormat;" "channelIndexMask" "I")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", rate="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/media/AudioFormat;" "sampleRate" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/media/AudioFormat;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioFormat;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/media/AudioFormat;" "encoding" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/media/AudioFormat;" "sampleRate" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/media/AudioFormat;" "channelMask" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/media/AudioFormat;" "channelIndexMask" "I"))))
(defjava "Landroid/media/AudioFormat;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/AudioFormat;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/AudioFormat$1;")))
        (dex-invoke-direct %new-1 "Landroid/media/AudioFormat$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/AudioFormat$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/media/AudioFormat.java")
(defjava "Landroid/media/AudioFormat$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/AudioFormat$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/media/AudioFormat;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/AudioFormat;")))
        (dex-invoke-direct %new-1 "Landroid/media/AudioFormat;" "<init>" "(IIII)V"
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I"))
        %new-1))))
(defjava "Landroid/media/AudioFormat$1;" "newArray" "(I)[Landroid/media/AudioFormat;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/media/AudioFormat;" size))))
(defjava-class "Landroid/media/AudioFormat$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/media/AudioFormat.java"
  :outer "Landroid/media/AudioFormat;")
(defjava-field "Landroid/media/AudioFormat$Builder;" "encoding" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/AudioFormat$Builder;" "sampleRate" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/AudioFormat$Builder;" "channelMask" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/AudioFormat$Builder;" "channelIndexMask" "I" :type :jint :access (:private))
(defjava "Landroid/media/AudioFormat$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "encoding" "I"
      (dex-sget "Landroid/media/AudioFormat;" "ENCODING_INVALID" "I"))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "sampleRate" "I"
      (dex-sget "Landroid/media/AudioFormat;" "SAMPLE_RATE_UNSPECIFIED" "I"))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "channelMask" "I"
      (dex-sget "Landroid/media/AudioFormat;" "CHANNEL_INVALID" "I"))))
(defjava "Landroid/media/AudioFormat$Builder;" "<init>" "(Landroid/media/AudioFormat;)V" :ret :void :args
  ((af :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "encoding" "I"
      (dex-sget "Landroid/media/AudioFormat;" "ENCODING_INVALID" "I"))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "sampleRate" "I"
      (dex-sget "Landroid/media/AudioFormat;" "SAMPLE_RATE_UNSPECIFIED" "I"))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "channelMask" "I"
      (dex-sget "Landroid/media/AudioFormat;" "CHANNEL_INVALID" "I"))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "encoding" "I"
      (dex-iget af "Landroid/media/AudioFormat;" "encoding" "I"))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "sampleRate" "I"
      (dex-iget af "Landroid/media/AudioFormat;" "sampleRate" "I"))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "channelMask" "I"
      (dex-iget af "Landroid/media/AudioFormat;" "channelMask" "I"))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "channelIndexMask" "I"
      (dex-iget af "Landroid/media/AudioFormat;" "channelIndexMask" "I"))))
(defjava "Landroid/media/AudioFormat$Builder;" "setEncoding" "(I)Landroid/media/AudioFormat$Builder;" :ret
  :jobject :args
  ((encoding :jint))
  :access (:public)
  (block method
    (when
      (dex-if-eq encoding (dex-sget "Landroid/media/AudioFormat;" "ENCODING_DEFAULT" "I"))
      (setq encoding (dex-sget "Landroid/media/AudioFormat;" "ENCODING_PCM_16BIT" "I")))
    (when
      (or
        (dex-if-lt encoding (dex-sget "Landroid/media/AudioFormat;" "ENCODING_PCM_16BIT" "I"))
        (dex-if-gt encoding (dex-sget "Landroid/media/AudioFormat;" "ENCODING_PCM_32BIT" "I")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Invalid encoding "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                encoding)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "encoding" "I" encoding)
    (return-from method this)))
(defjava "Landroid/media/AudioFormat$Builder;" "setSampleRate" "(I)Landroid/media/AudioFormat$Builder;" :ret
  :jobject :args
  ((sample-rate :jint))
  :access (:public)
  (block method
    (when
      (and
        (or (dex-if-lt sample-rate 4000) (dex-if-gt sample-rate 192000))
        (dex-if-ne sample-rate (dex-sget "Landroid/media/AudioFormat;" "SAMPLE_RATE_UNSPECIFIED" "I")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Invalid sample rate "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                sample-rate)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "sampleRate" "I" sample-rate)
    (return-from method this)))
(defjava "Landroid/media/AudioFormat$Builder;" "setChannelMask" "(I)Landroid/media/AudioFormat$Builder;" :ret
  :jobject :args
  ((channel-mask :jint))
  :access (:public)
  (block method
    (when
      (dex-if-eq channel-mask (dex-sget "Landroid/media/AudioFormat;" "CHANNEL_INVALID" "I"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Invalid zero channel mask"))
          %new-1)))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "channelMask" "I" channel-mask)
    (return-from method this)))
(defjava "Landroid/media/AudioFormat$Builder;" "setChannelIndexMask" "(I)Landroid/media/AudioFormat$Builder;"
  :ret :jobject
  :args ((channel-index-mask :jint))
  :access (:public)
  (block method
    (when
      (dex-if-eqz channel-index-mask)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Invalid zero channel index mask"))
          %new-1)))
    (dex-iput this "Landroid/media/AudioFormat$Builder;" "channelIndexMask" "I" channel-index-mask)
    (return-from method this)))
(defjava "Landroid/media/AudioFormat$Builder;" "build" "()Landroid/media/AudioFormat;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/AudioFormat;")))
        (dex-invoke-direct %new-1 "Landroid/media/AudioFormat;" "<init>" "(IIII)V"
          (dex-iget this "Landroid/media/AudioFormat$Builder;" "encoding" "I")
          (dex-iget this "Landroid/media/AudioFormat$Builder;" "sampleRate" "I")
          (dex-iget this "Landroid/media/AudioFormat$Builder;" "channelMask" "I")
          (dex-iget this "Landroid/media/AudioFormat$Builder;" "channelIndexMask" "I"))
        %new-1))))
(defjava-class "Landroid/media/AudioManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/media/AudioManager.java")
(defjava-field "Landroid/media/AudioManager;" "STREAM_VOICE_CALL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioManager;" "STREAM_SYSTEM" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioManager;" "STREAM_RING" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioManager;" "STREAM_MUSIC" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioManager;" "STREAM_ALARM" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioManager;" "STREAM_NOTIFICATION" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/media/AudioManager;" "STREAM_DTMF" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/AudioManager;" "STREAM_ACCESSIBILITY" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/media/AudioManager;" "USE_DEFAULT_STREAM_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value -2147483648)
(defjava-field "Landroid/media/AudioManager;" "ADJUST_RAISE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioManager;" "ADJUST_LOWER" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/media/AudioManager;" "ADJUST_SAME" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioManager;" "ADJUST_MUTE" "I" :type :jint :access
  (:public :static :final)
  :value -100)
(defjava-field "Landroid/media/AudioManager;" "ADJUST_UNMUTE" "I" :type :jint :access
  (:public :static :final)
  :value 100)
(defjava-field "Landroid/media/AudioManager;" "ADJUST_TOGGLE_MUTE" "I" :type :jint :access
  (:public :static :final)
  :value 101)
(defjava-field "Landroid/media/AudioManager;" "FLAG_SHOW_UI" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioManager;" "FLAG_ALLOW_RINGER_MODES" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioManager;" "FLAG_PLAY_SOUND" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioManager;" "FLAG_REMOVE_SOUND_AND_VIBRATE" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/AudioManager;" "FLAG_VIBRATE" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/media/AudioManager;" "RINGER_MODE_SILENT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioManager;" "RINGER_MODE_VIBRATE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioManager;" "RINGER_MODE_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioManager;" "MODE_INVALID" "I" :type :jint :access
  (:public :static :final)
  :value -2)
(defjava-field "Landroid/media/AudioManager;" "MODE_CURRENT" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/media/AudioManager;" "MODE_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioManager;" "MODE_RINGTONE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioManager;" "MODE_IN_CALL" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioManager;" "MODE_IN_COMMUNICATION" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioManager;" "MODE_CALL_SCREENING" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioManager;" "AUDIOFOCUS_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioManager;" "AUDIOFOCUS_GAIN" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioManager;" "AUDIOFOCUS_GAIN_TRANSIENT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioManager;" "AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioManager;" "AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioManager;" "AUDIOFOCUS_LOSS" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/media/AudioManager;" "AUDIOFOCUS_LOSS_TRANSIENT" "I" :type :jint :access
  (:public :static :final)
  :value -2)
(defjava-field "Landroid/media/AudioManager;" "AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK" "I" :type :jint :access
  (:public :static :final)
  :value -3)
(defjava-field "Landroid/media/AudioManager;" "AUDIOFOCUS_REQUEST_FAILED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioManager;" "AUDIOFOCUS_REQUEST_GRANTED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioManager;" "AUDIOFOCUS_REQUEST_DELAYED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioManager;" "GET_DEVICES_INPUTS" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioManager;" "GET_DEVICES_OUTPUTS" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioManager;" "GET_DEVICES_ALL" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioManager;" "FX_KEY_CLICK" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioManager;" "FX_FOCUS_NAVIGATION_UP" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioManager;" "FX_FOCUS_NAVIGATION_DOWN" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioManager;" "FX_FOCUS_NAVIGATION_LEFT" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioManager;" "FX_FOCUS_NAVIGATION_RIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/AudioManager;" "FX_KEYPRESS_STANDARD" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/media/AudioManager;" "FX_KEYPRESS_SPACEBAR" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/media/AudioManager;" "FX_KEYPRESS_DELETE" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/media/AudioManager;" "FX_KEYPRESS_RETURN" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/AudioManager;" "FX_KEYPRESS_INVALID" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/media/AudioManager;" "ERROR" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/media/AudioManager;" "ERROR_DEAD_OBJECT" "I" :type :jint :access
  (:public :static :final)
  :value -6)
(defjava-field "Landroid/media/AudioManager;" "AUDIO_SESSION_ID_GENERATE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioManager;" "ACTION_AUDIO_BECOMING_NOISY" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.AUDIO_BECOMING_NOISY"))
(defjava-field "Landroid/media/AudioManager;" "ACTION_HEADSET_PLUG" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.HEADSET_PLUG"))
(defjava-field "Landroid/media/AudioManager;" "ACTION_SCO_AUDIO_STATE_UPDATED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.ACTION_SCO_AUDIO_STATE_UPDATED"))
(defjava-field "Landroid/media/AudioManager;" "RINGER_MODE_CHANGED_ACTION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.RINGER_MODE_CHANGED"))
(defjava-field "Landroid/media/AudioManager;" "EXTRA_SCO_AUDIO_STATE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.extra.SCO_AUDIO_STATE"))
(defjava-field "Landroid/media/AudioManager;" "PROPERTY_OUTPUT_SAMPLE_RATE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.property.OUTPUT_SAMPLE_RATE"))
(defjava-field "Landroid/media/AudioManager;" "PROPERTY_OUTPUT_FRAMES_PER_BUFFER" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.property.OUTPUT_FRAMES_PER_BUFFER"))
(defjava-field "Landroid/media/AudioManager;" "PROPERTY_SUPPORT_MIC_NEAR_ULTRASOUND" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.property.SUPPORT_MIC_NEAR_ULTRASOUND"))
(defjava-field "Landroid/media/AudioManager;" "PROPERTY_SUPPORT_SPEAKER_NEAR_ULTRASOUND" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.property.SUPPORT_SPEAKER_NEAR_ULTRASOUND"))
(defjava-field "Landroid/media/AudioManager;" "MAX" "[I" :type :jarray :access (:private :static :final))
(defjava-field "Landroid/media/AudioManager;" "volume" "[I" :type :jarray :access (:private :static :final))
(defjava-field "Landroid/media/AudioManager;" "muted" "[Z" :type :jarray :access (:private :static :final))
(defjava-field "Landroid/media/AudioManager;" "mode" "I" :type :jint :access (:private :static))
(defjava-field "Landroid/media/AudioManager;" "micMute" "Z" :type :jboolean :access (:private :static))
(defjava-field "Landroid/media/AudioManager;" "speakerphone" "Z" :type :jboolean :access (:private :static))
(defjava-field "Landroid/media/AudioManager;" "SPEAKER" "Landroid/media/AudioDeviceInfo;" :type :jobject
  :access (:private :static :final))
(defjava "Landroid/media/AudioManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/AudioManager;" "stream" "(I)I" :ret :jint :args
  ((stream-type :jint))
  :access (:private :static)
  (block method
    (when
      (or
        (dex-if-ltz stream-type)
        (dex-if-ge stream-type (dex-array-length (dex-sget-object "Landroid/media/AudioManager;" "MAX" "[I"))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Bad stream type "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                stream-type)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (return-from method stream-type)))
(defjava "Landroid/media/AudioManager;" "getStreamMaxVolume" "(I)I" :ret :jint :args
  ((stream-type :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget
        (dex-sget-object "Landroid/media/AudioManager;" "MAX" "[I")
        (dex-invoke-static "Landroid/media/AudioManager;" "stream" "(I)I" stream-type)))))
(defjava "Landroid/media/AudioManager;" "getStreamMinVolume" "(I)I" :ret :jint :args
  ((stream-type :jint))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/media/AudioManager;" "stream" "(I)I" stream-type)
    (return-from method
      (if (dex-if-eq stream-type (dex-sget "Landroid/media/AudioManager;" "STREAM_VOICE_CALL" "I")) 1 0))))
(defjava "Landroid/media/AudioManager;" "getStreamVolume" "(I)I" :ret :jint :args
  ((stream-type :jint))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/media/AudioManager;" "volume" "[I")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (if
            (dex-if-nez
              (dex-aget-boolean
                (dex-sget-object "Landroid/media/AudioManager;" "muted" "[Z")
                (dex-invoke-static "Landroid/media/AudioManager;" "stream" "(I)I" stream-type)))
            0
            (dex-aget (dex-sget-object "Landroid/media/AudioManager;" "volume" "[I") stream-type)))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/media/AudioManager;" "isStreamMute" "(I)Z" :ret :jboolean :args
  ((stream-type :jint))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/media/AudioManager;" "volume" "[I")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (dex-aget-boolean
            (dex-sget-object "Landroid/media/AudioManager;" "muted" "[Z")
            (dex-invoke-static "Landroid/media/AudioManager;" "stream" "(I)I" stream-type)))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/media/AudioManager;" "setStreamVolume" "(III)V" :ret :void :args
  ((stream-type :jint) (index :jint) (flags :jint))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/media/AudioManager;" "volume" "[I")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let*
          ((%array-2 (dex-sget-object "Landroid/media/AudioManager;" "volume" "[I"))
            (%index-3 (dex-invoke-static "Landroid/media/AudioManager;" "stream" "(I)I" stream-type)))
          (dex-aput %array-2 %index-3
            (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0
              (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" index
                (dex-aget (dex-sget-object "Landroid/media/AudioManager;" "MAX" "[I") stream-type)))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/media/AudioManager;" "adjustStreamVolume" "(III)V" :ret :void :args
  ((stream-type :jint) (direction :jint) (flags :jint))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/media/AudioManager;" "volume" "[I")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let
          ((s (dex-invoke-static "Landroid/media/AudioManager;" "stream" "(I)I" stream-type)))
          (block break-2
            (let
              ((%switch-3 direction))
              (tagbody
                (dex-sparse-switch %switch-3
                  ((1 -1) case-4)
                  ((-100) case-9)
                  ((100) case-12)
                  ((101) case-15)
                  ((0) case-18)
                  (:default case-19))
                case-4
                (let*
                  ((%array-5 (dex-sget-object "Landroid/media/AudioManager;" "muted" "[Z")) (%index-6 s))
                  (dex-aput-boolean %array-5 %index-6 0))
                (let*
                  ((%array-7 (dex-sget-object "Landroid/media/AudioManager;" "volume" "[I")) (%index-8 s))
                  (dex-aput %array-7 %index-8
                    (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0
                      (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I"
                        (dex-add-int
                          (dex-aget (dex-sget-object "Landroid/media/AudioManager;" "volume" "[I") s)
                          direction)
                        (dex-aget (dex-sget-object "Landroid/media/AudioManager;" "MAX" "[I") s)))))
                (return-from break-2)
                case-9
                (let*
                  ((%array-10 (dex-sget-object "Landroid/media/AudioManager;" "muted" "[Z")) (%index-11 s))
                  (dex-aput-boolean %array-10 %index-11 1))
                (return-from break-2)
                case-12
                (let*
                  ((%array-13 (dex-sget-object "Landroid/media/AudioManager;" "muted" "[Z")) (%index-14 s))
                  (dex-aput-boolean %array-13 %index-14 0))
                (return-from break-2)
                case-15
                (let*
                  ((%array-16 (dex-sget-object "Landroid/media/AudioManager;" "muted" "[Z")) (%index-17 s))
                  (dex-aput-boolean %array-16 %index-17
                    (b2i
                      (not
                        (dex-if-nez
                          (dex-aget-boolean (dex-sget-object "Landroid/media/AudioManager;" "muted" "[Z") s))))))
                (return-from break-2)
                case-18
                (return-from break-2)
                case-19
                (dex-throw
                  (let
                    ((%new-21 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
                    (dex-invoke-direct %new-21 "Ljava/lang/IllegalArgumentException;" "<init>"
                      "(Ljava/lang/String;)V"
                      (let
                        ((%builder-20 (dex-new-instance "Ljava/lang/StringBuilder;")))
                        (dex-invoke-direct %builder-20 "Ljava/lang/StringBuilder;" "<init>" "()V")
                        (dex-invoke-virtual %builder-20 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-const-string "Bad direction "))
                        (dex-invoke-virtual %builder-20 "Ljava/lang/StringBuilder;" "append"
                          "(I)Ljava/lang/StringBuilder;"
                          direction)
                        (dex-invoke-virtual %builder-20 "Ljava/lang/StringBuilder;" "toString"
                          "()Ljava/lang/String;")))
                    %new-21))
                (return-from break-2)))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/media/AudioManager;" "adjustVolume" "(II)V" :ret :void :args
  ((direction :jint) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/media/AudioManager;" "adjustStreamVolume" "(III)V"
      (dex-sget "Landroid/media/AudioManager;" "STREAM_MUSIC" "I")
      direction
      flags)))
(defjava "Landroid/media/AudioManager;" "adjustSuggestedStreamVolume" "(III)V" :ret :void :args
  ((direction :jint) (suggested-stream-type :jint) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/media/AudioManager;" "adjustStreamVolume" "(III)V"
      (if
        (dex-if-eq suggested-stream-type
          (dex-sget "Landroid/media/AudioManager;" "USE_DEFAULT_STREAM_TYPE" "I"))
        (dex-sget "Landroid/media/AudioManager;" "STREAM_MUSIC" "I")
        suggested-stream-type)
      direction
      flags)))
(defjava "Landroid/media/AudioManager;" "getRingerMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/AudioManager;" "RINGER_MODE_NORMAL" "I"))))
(defjava "Landroid/media/AudioManager;" "setRingerMode" "(I)V" :ret :void :args
  ((ringer-mode :jint))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "getMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/AudioManager;" "mode" "I"))))
(defjava "Landroid/media/AudioManager;" "setMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public)
  (block method (dex-sput "Landroid/media/AudioManager;" "mode" "I" mode)))
(defjava "Landroid/media/AudioManager;" "isMusicActive" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioManager;" "isVolumeFixed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioManager;" "getDevices" "(I)[Landroid/media/AudioDeviceInfo;" :ret :jarray :args
  ((flags :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-and-int flags (dex-sget "Landroid/media/AudioManager;" "GET_DEVICES_OUTPUTS" "I")))
        (let
          ((%array-1 (dex-new-array "[Landroid/media/AudioDeviceInfo;" 1)))
          (dex-aput-object %array-1 0
            (dex-sget-object "Landroid/media/AudioManager;" "SPEAKER" "Landroid/media/AudioDeviceInfo;"))
          %array-1)
        (dex-new-array "[Landroid/media/AudioDeviceInfo;" 0)))))
(defjava "Landroid/media/AudioManager;" "registerAudioDeviceCallback"
  "(Landroid/media/AudioDeviceCallback;Landroid/os/Handler;)V"
  :ret :void
  :args ((callback :jobject) (handler :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz callback)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Illegal null AudioDeviceCallback argument"))
          %new-1)))
    (let
      ((h (if (dex-if-nez handler) handler (let ((%new-2 (dex-new-instance "Landroid/os/Handler;"))) (dex-invoke-direct %new-2 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V" (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;")) %new-2))))
      (let
        ((devices (dex-invoke-virtual this "Landroid/media/AudioManager;" "getDevices" "(I)[Landroid/media/AudioDeviceInfo;" (dex-sget "Landroid/media/AudioManager;" "GET_DEVICES_ALL" "I"))))
        (dex-invoke-virtual h "Landroid/os/Handler;" "post" "(Ljava/lang/Runnable;)Z"
          (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
            (:invoke-static "Landroid/media/AudioManager;" "lambda$registerAudioDeviceCallback$0"
              "(Landroid/media/AudioDeviceCallback;[Landroid/media/AudioDeviceInfo;)V")
            callback
            devices))))))
(defjava "Landroid/media/AudioManager;" "unregisterAudioDeviceCallback"
  "(Landroid/media/AudioDeviceCallback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "getParameters" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((keys :jstring))
  :access (:public)
  (block method (return-from method (dex-const-string ""))))
(defjava "Landroid/media/AudioManager;" "setParameters" "(Ljava/lang/String;)V" :ret :void :args
  ((key-value-pairs :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "getProperty" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (block switch-1
        (let
          ((%switch-2 key))
          (tagbody
            (dex-string-switch %switch-2
              (("android.media.property.OUTPUT_SAMPLE_RATE") case-3)
              (("android.media.property.OUTPUT_FRAMES_PER_BUFFER") case-4)
              (("android.media.property.SUPPORT_MIC_NEAR_ULTRASOUND" "android.media.property.SUPPORT_SPEAKER_NEAR_ULTRASOUND")
                case-5)
              (:default case-6))
            case-3
            (return-from switch-1
              (dex-invoke-static "Ljava/lang/Integer;" "toString" "(I)Ljava/lang/String;"
                (dex-sget "Landroid/media/AudioTrack;" "NATIVE_RATE" "I")))
            case-4
            (return-from switch-1 (dex-const-string "256"))
            case-5
            (return-from switch-1 (dex-const-string "false"))
            case-6
            (return-from switch-1 0)))))))
(defjava "Landroid/media/AudioManager;" "generateAudioSessionId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-invoke-static "Landroid/media/AudioTrack;" "newSessionId" "()I"))))
(defjava "Landroid/media/AudioManager;" "isMicrophoneMute" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget-boolean "Landroid/media/AudioManager;" "micMute" "Z"))))
(defjava "Landroid/media/AudioManager;" "setMicrophoneMute" "(Z)V" :ret :void :args
  ((on :jboolean))
  :access (:public)
  (block method (dex-sput-boolean "Landroid/media/AudioManager;" "micMute" "Z" on)))
(defjava "Landroid/media/AudioManager;" "isSpeakerphoneOn" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget-boolean "Landroid/media/AudioManager;" "speakerphone" "Z"))))
(defjava "Landroid/media/AudioManager;" "setSpeakerphoneOn" "(Z)V" :ret :void :args
  ((on :jboolean))
  :access (:public)
  (block method (dex-sput-boolean "Landroid/media/AudioManager;" "speakerphone" "Z" on)))
(defjava "Landroid/media/AudioManager;" "isWiredHeadsetOn" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioManager;" "setWiredHeadsetOn" "(Z)V" :ret :void :args
  ((on :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "isBluetoothA2dpOn" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioManager;" "isBluetoothScoOn" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioManager;" "isBluetoothScoAvailableOffCall" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioManager;" "setBluetoothScoOn" "(Z)V" :ret :void :args
  ((on :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "startBluetoothSco" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "stopBluetoothSco" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "playSoundEffect" "(I)V" :ret :void :args
  ((effect-type :jint))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "playSoundEffect" "(IF)V" :ret :void :args
  ((effect-type :jint) (volume :jfloat))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "loadSoundEffects" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "unloadSoundEffects" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "requestAudioFocus"
  "(Landroid/media/AudioManager$OnAudioFocusChangeListener;II)I"
  :ret :jint
  :args ((l :jobject) (stream-type :jint) (duration-hint :jint))
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/media/AudioManager;" "AUDIOFOCUS_REQUEST_GRANTED" "I"))))
(defjava "Landroid/media/AudioManager;" "abandonAudioFocus"
  "(Landroid/media/AudioManager$OnAudioFocusChangeListener;)I"
  :ret :jint
  :args ((l :jobject))
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/media/AudioManager;" "AUDIOFOCUS_REQUEST_GRANTED" "I"))))
(defjava "Landroid/media/AudioManager;" "requestAudioFocus" "(Landroid/media/AudioFocusRequest;)I" :ret :jint
  :args ((focus-request :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz focus-request)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Illegal null AudioFocusRequest"))
          %new-1)))
    (return-from method (dex-sget "Landroid/media/AudioManager;" "AUDIOFOCUS_REQUEST_GRANTED" "I"))))
(defjava "Landroid/media/AudioManager;" "abandonAudioFocusRequest" "(Landroid/media/AudioFocusRequest;)I" :ret
  :jint :args
  ((focus-request :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz focus-request)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Illegal null AudioFocusRequest"))
          %new-1)))
    (return-from method (dex-sget "Landroid/media/AudioManager;" "AUDIOFOCUS_REQUEST_GRANTED" "I"))))
(defjava "Landroid/media/AudioManager;" "setCommunicationDevice" "(Landroid/media/AudioDeviceInfo;)Z" :ret
  :jboolean :args
  ((device :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz device)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Illegal null AudioDeviceInfo"))
          %new-1)))
    (return-from method 0)))
(defjava "Landroid/media/AudioManager;" "getCommunicationDevice" "()Landroid/media/AudioDeviceInfo;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioManager;" "clearCommunicationDevice" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "registerMediaButtonEventReceiver" "(Landroid/content/ComponentName;)V"
  :ret :void
  :args ((event-receiver :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "registerMediaButtonEventReceiver" "(Landroid/app/PendingIntent;)V"
  :ret :void
  :args ((event-receiver :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "unregisterMediaButtonEventReceiver"
  "(Landroid/content/ComponentName;)V"
  :ret :void
  :args ((event-receiver :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "unregisterMediaButtonEventReceiver" "(Landroid/app/PendingIntent;)V"
  :ret :void
  :args ((event-receiver :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "registerRemoteControlClient" "(Landroid/media/RemoteControlClient;)V"
  :ret :void
  :args ((rc-client :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "unregisterRemoteControlClient"
  "(Landroid/media/RemoteControlClient;)V"
  :ret :void
  :args ((rc-client :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/AudioManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/AudioManager;" "MAX" "[I"
      (let
        ((%array-1 (dex-new-array "[I" 11)))
        (dex-aput %array-1 0 5)
        (dex-aput %array-1 1 7)
        (dex-aput %array-1 2 7)
        (dex-aput %array-1 3 15)
        (dex-aput %array-1 4 7)
        (dex-aput %array-1 5 7)
        (dex-aput %array-1 6 15)
        (dex-aput %array-1 7 7)
        (dex-aput %array-1 8 15)
        (dex-aput %array-1 9 15)
        (dex-aput %array-1 10 15)
        %array-1))
    (dex-sput-object "Landroid/media/AudioManager;" "volume" "[I"
      (dex-check-cast "[I"
        (dex-invoke-virtual
          (dex-sget-object "Landroid/media/AudioManager;" "MAX" "[I")
          "[I"
          "clone"
          "()Ljava/lang/Object;")))
    (dex-sput-object "Landroid/media/AudioManager;" "muted" "[Z"
      (dex-new-array "[Z" (dex-array-length (dex-sget-object "Landroid/media/AudioManager;" "MAX" "[I"))))
    (dex-sput "Landroid/media/AudioManager;" "mode" "I"
      (dex-sget "Landroid/media/AudioManager;" "MODE_NORMAL" "I"))
    (dex-sput-object "Landroid/media/AudioManager;" "SPEAKER" "Landroid/media/AudioDeviceInfo;"
      (let
        ((%new-2 (dex-new-instance "Landroid/media/AudioDeviceInfo;")))
        (dex-invoke-direct %new-2 "Landroid/media/AudioDeviceInfo;" "<init>" "(IIZ)V" 1
          (dex-sget "Landroid/media/AudioDeviceInfo;" "TYPE_BUILTIN_SPEAKER" "I")
          1)
        %new-2))))
(defjava "Landroid/media/AudioManager;" "lambda$registerAudioDeviceCallback$0"
  "(Landroid/media/AudioDeviceCallback;[Landroid/media/AudioDeviceInfo;)V"
  :ret :void
  :args ((callback :jobject) (devices :jarray))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual callback "Landroid/media/AudioDeviceCallback;" "onAudioDevicesAdded"
      "([Landroid/media/AudioDeviceInfo;)V"
      devices)))
(defjava-class "Landroid/media/AudioManager$OnAudioFocusChangeListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/media/AudioManager.java"
  :outer "Landroid/media/AudioManager;")
(defjava "Landroid/media/AudioManager$OnAudioFocusChangeListener;" "onAudioFocusChange" "(I)V" :ret :void :args
  ((focus-change :jint))
  :access (:public :abstract))
(defjava-class "Landroid/media/AudioRecord;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/media/AudioRecord.java")
(defjava-field "Landroid/media/AudioRecord;" "STATE_UNINITIALIZED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioRecord;" "STATE_INITIALIZED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioRecord;" "RECORDSTATE_STOPPED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioRecord;" "RECORDSTATE_RECORDING" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioRecord;" "SUCCESS" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioRecord;" "ERROR" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/media/AudioRecord;" "ERROR_BAD_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value -2)
(defjava-field "Landroid/media/AudioRecord;" "ERROR_INVALID_OPERATION" "I" :type :jint :access
  (:public :static :final)
  :value -3)
(defjava-field "Landroid/media/AudioRecord;" "ERROR_DEAD_OBJECT" "I" :type :jint :access
  (:public :static :final)
  :value -6)
(defjava-field "Landroid/media/AudioRecord;" "READ_BLOCKING" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioRecord;" "READ_NON_BLOCKING" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioRecord;" "sampleRate" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioRecord;" "channelConfig" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioRecord;" "audioFormat" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioRecord;" "audioSource" "I" :type :jint :access (:private :final))
(defjava "Landroid/media/AudioRecord;" "<init>" "(IIIII)V" :ret :void :args
  ((audio-source :jint)
    (sample-rate-in-hz :jint)
    (channel-config :jint)
    (audio-format :jint)
    (buffer-size-in-bytes :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (or (dex-if-lt sample-rate-in-hz 4000) (dex-if-gt sample-rate-in-hz 192000))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                sample-rate-in-hz)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Hz is not a supported sample rate."))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (when
      (dex-if-lez buffer-size-in-bytes)
      (dex-throw
        (let
          ((%new-4 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-4 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Invalid audio buffer size "))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                buffer-size-in-bytes)
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-4)))
    (dex-iput this "Landroid/media/AudioRecord;" "audioSource" "I" audio-source)
    (dex-iput this "Landroid/media/AudioRecord;" "sampleRate" "I" sample-rate-in-hz)
    (dex-iput this "Landroid/media/AudioRecord;" "channelConfig" "I" channel-config)
    (dex-iput this "Landroid/media/AudioRecord;" "audioFormat" "I" audio-format)))
(defjava "Landroid/media/AudioRecord;" "getMinBufferSize" "(III)I" :ret :jint :args
  ((sample-rate-in-hz :jint) (channel-config :jint) (audio-format :jint))
  :access (:public :static)
  (block method (return-from method (dex-sget "Landroid/media/AudioRecord;" "ERROR" "I"))))
(defjava "Landroid/media/AudioRecord;" "getState" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/AudioRecord;" "STATE_UNINITIALIZED" "I"))))
(defjava "Landroid/media/AudioRecord;" "getRecordingState" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/AudioRecord;" "RECORDSTATE_STOPPED" "I"))))
(defjava "Landroid/media/AudioRecord;" "getSampleRate" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioRecord;" "sampleRate" "I"))))
(defjava "Landroid/media/AudioRecord;" "getAudioSource" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioRecord;" "audioSource" "I"))))
(defjava "Landroid/media/AudioRecord;" "getAudioFormat" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioRecord;" "audioFormat" "I"))))
(defjava "Landroid/media/AudioRecord;" "getChannelConfiguration" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioRecord;" "channelConfig" "I"))))
(defjava "Landroid/media/AudioRecord;" "getAudioSessionId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioRecord;" "startRecording" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "startRecording() called on an uninitialized AudioRecord."))
        %new-1))))
(defjava "Landroid/media/AudioRecord;" "stop" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "stop() called on an uninitialized AudioRecord."))
        %new-1))))
(defjava "Landroid/media/AudioRecord;" "release" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/media/AudioRecord;" "read" "([BII)I" :ret :jint :args
  ((audio-data :jarray) (offset-in-bytes :jint) (size-in-bytes :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/AudioRecord;" "ERROR_INVALID_OPERATION" "I"))))
(defjava "Landroid/media/AudioRecord;" "read" "([SII)I" :ret :jint :args
  ((audio-data :jarray) (offset-in-shorts :jint) (size-in-shorts :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/AudioRecord;" "ERROR_INVALID_OPERATION" "I"))))
(defjava "Landroid/media/AudioRecord;" "read" "(Ljava/nio/ByteBuffer;I)I" :ret :jint :args
  ((audio-buffer :jobject) (size-in-bytes :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/AudioRecord;" "ERROR_INVALID_OPERATION" "I"))))
(defjava "Landroid/media/AudioRecord;" "read" "([BIII)I" :ret :jint :args
  ((audio-data :jarray) (offset-in-bytes :jint) (size-in-bytes :jint) (read-mode :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/AudioRecord;" "ERROR_INVALID_OPERATION" "I"))))
(defjava "Landroid/media/AudioRecord;" "read" "([SIII)I" :ret :jint :args
  ((audio-data :jarray) (offset-in-shorts :jint) (size-in-shorts :jint) (read-mode :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/AudioRecord;" "ERROR_INVALID_OPERATION" "I"))))
(defjava "Landroid/media/AudioRecord;" "read" "([FIII)I" :ret :jint :args
  ((audio-data :jarray) (offset-in-floats :jint) (size-in-floats :jint) (read-mode :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/AudioRecord;" "ERROR_INVALID_OPERATION" "I"))))
(defjava "Landroid/media/AudioRecord;" "read" "(Ljava/nio/ByteBuffer;II)I" :ret :jint :args
  ((audio-buffer :jobject) (size-in-bytes :jint) (read-mode :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/AudioRecord;" "ERROR_INVALID_OPERATION" "I"))))
(defjava "Landroid/media/AudioRecord;" "getFormat" "()Landroid/media/AudioFormat;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((b (dex-invoke-virtual (dex-invoke-virtual (let ((%new-1 (dex-new-instance "Landroid/media/AudioFormat$Builder;"))) (dex-invoke-direct %new-1 "Landroid/media/AudioFormat$Builder;" "<init>" "()V") %new-1) "Landroid/media/AudioFormat$Builder;" "setEncoding" "(I)Landroid/media/AudioFormat$Builder;" (dex-iget this "Landroid/media/AudioRecord;" "audioFormat" "I")) "Landroid/media/AudioFormat$Builder;" "setSampleRate" "(I)Landroid/media/AudioFormat$Builder;" (dex-iget this "Landroid/media/AudioRecord;" "sampleRate" "I"))))
      (when
        (dex-if-nez (dex-iget this "Landroid/media/AudioRecord;" "channelConfig" "I"))
        (dex-invoke-virtual b "Landroid/media/AudioFormat$Builder;" "setChannelMask"
          "(I)Landroid/media/AudioFormat$Builder;"
          (dex-iget this "Landroid/media/AudioRecord;" "channelConfig" "I")))
      (return-from method
        (dex-invoke-virtual b "Landroid/media/AudioFormat$Builder;" "build" "()Landroid/media/AudioFormat;")))))
(defjava "Landroid/media/AudioRecord;" "setPreferredDevice" "(Landroid/media/AudioDeviceInfo;)Z" :ret :jboolean
  :args ((device-info :jobject))
  :access (:public)
  (block method (return-from method (b2i (dex-if-eqz device-info)))))
(defjava "Landroid/media/AudioRecord;" "getPreferredDevice" "()Landroid/media/AudioDeviceInfo;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioRecord;" "setPreferredMicrophoneDirection" "(I)Z" :ret :jboolean :args
  ((direction :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/AudioRecord;" "setPreferredMicrophoneFieldDimension" "(F)Z" :ret :jboolean :args
  ((zoom :jfloat))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-ltz (dex-cmpg-float zoom (dex-int-to-float -1)))
        (dex-if-gtz (dex-cmpl-float zoom (dex-int-to-float 1))))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Argument must fall between -1 & 1 (inclusive)"))
          %new-1)))
    (return-from method 0)))
(defjava-class "Landroid/media/AudioTrack;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/media/AudioTrack.java")
(defjava-field "Landroid/media/AudioTrack;" "MODE_STATIC" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioTrack;" "MODE_STREAM" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioTrack;" "STATE_UNINITIALIZED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioTrack;" "STATE_INITIALIZED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioTrack;" "STATE_NO_STATIC_DATA" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioTrack;" "PLAYSTATE_STOPPED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioTrack;" "PLAYSTATE_PAUSED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/AudioTrack;" "PLAYSTATE_PLAYING" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/AudioTrack;" "SUCCESS" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioTrack;" "ERROR" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/media/AudioTrack;" "ERROR_BAD_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value -2)
(defjava-field "Landroid/media/AudioTrack;" "ERROR_INVALID_OPERATION" "I" :type :jint :access
  (:public :static :final)
  :value -3)
(defjava-field "Landroid/media/AudioTrack;" "ERROR_DEAD_OBJECT" "I" :type :jint :access
  (:public :static :final)
  :value -6)
(defjava-field "Landroid/media/AudioTrack;" "WRITE_BLOCKING" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/AudioTrack;" "WRITE_NON_BLOCKING" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/AudioTrack;" "NATIVE_RATE" "I" :type :jint :access
  (:static :final)
  :value 48000)
(defjava-field "Landroid/media/AudioTrack;" "sessions" "Ljava/util/concurrent/atomic/AtomicInteger;" :type
  :jobject :access
  (:private :static :final))
(defjava-field "Landroid/media/AudioTrack;" "streamType" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioTrack;" "sampleRate" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioTrack;" "channelConfig" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioTrack;" "audioFormat" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioTrack;" "mode" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioTrack;" "frameSize" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioTrack;" "bufferFrames" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioTrack;" "sessionId" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/AudioTrack;" "state" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/AudioTrack;" "playState" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/AudioTrack;" "written" "J" :type :jlong :access (:private))
(defjava-field "Landroid/media/AudioTrack;" "headBase" "J" :type :jlong :access (:private))
(defjava-field "Landroid/media/AudioTrack;" "playStart" "J" :type :jlong :access (:private))
(defjava-field "Landroid/media/AudioTrack;" "volume" "F" :type :jfloat :access (:private))
(defjava "Landroid/media/AudioTrack;" "newSessionId" "()I" :ret :jint :args
  ()
  :access (:static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/AudioTrack;" "sessions" "Ljava/util/concurrent/atomic/AtomicInteger;")
        "Ljava/util/concurrent/atomic/AtomicInteger;"
        "getAndIncrement"
        "()I"))))
(defjava "Landroid/media/AudioTrack;" "channels" "(I)I" :ret :jint :args
  ((config :jint))
  :access (:private :static)
  (block method
    (when (dex-if-eq config 2) (return-from method 1))
    (when (dex-if-eq config 3) (return-from method 2))
    (let
      ((n (dex-invoke-static "Ljava/lang/Integer;" "bitCount" "(I)I" config)))
      (return-from method (if (dex-if-gtz n) n 0)))))
(defjava "Landroid/media/AudioTrack;" "bytesPerSample" "(I)I" :ret :jint :args
  ((format :jint))
  :access (:private :static)
  (block method
    (return-from method
      (block switch-1
        (let
          ((%switch-2 format))
          (tagbody
            (dex-sparse-switch %switch-2 ((1 2) case-3) ((3) case-4) ((4) case-5) (:default case-6))
            case-3
            (return-from switch-1 2)
            case-4
            (return-from switch-1 1)
            case-5
            (return-from switch-1 4)
            case-6
            (return-from switch-1 0)))))))
(defjava "Landroid/media/AudioTrack;" "<init>" "(IIIIII)V" :ret :void :args
  ((stream-type :jint)
    (sample-rate-in-hz :jint)
    (channel-config :jint)
    (audio-format :jint)
    (buffer-size-in-bytes :jint)
    (mode :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/media/AudioTrack;" "<init>" "(IIIIIII)V" stream-type sample-rate-in-hz
      channel-config
      audio-format
      buffer-size-in-bytes
      mode
      0)))
(defjava "Landroid/media/AudioTrack;" "<init>" "(IIIIIII)V" :ret :void :args
  ((stream-type :jint)
    (sample-rate-in-hz :jint)
    (channel-config :jint)
    (audio-format :jint)
    (buffer-size-in-bytes :jint)
    (mode :jint)
    (session-id :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/AudioTrack;" "playState" "I"
      (dex-sget "Landroid/media/AudioTrack;" "PLAYSTATE_STOPPED" "I"))
    (dex-iput this "Landroid/media/AudioTrack;" "volume" "F" (dex-const-float #x3F800000))
    (when
      (or (dex-if-lt sample-rate-in-hz 4000) (dex-if-gt sample-rate-in-hz 192000))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                sample-rate-in-hz)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Hz is not a supported sample rate."))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (let
      ((ch (dex-invoke-static "Landroid/media/AudioTrack;" "channels" "(I)I" channel-config)))
      (let
        ((bps (dex-invoke-static "Landroid/media/AudioTrack;" "bytesPerSample" "(I)I" audio-format)))
        (when
          (dex-if-eqz ch)
          (dex-throw
            (let
              ((%new-3 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
              (dex-invoke-direct %new-3 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
                (dex-const-string "Unsupported channel mask"))
              %new-3)))
        (when
          (dex-if-eqz bps)
          (dex-throw
            (let
              ((%new-4 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
              (dex-invoke-direct %new-4 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
                (dex-const-string "Unsupported audio encoding."))
              %new-4)))
        (when
          (and
            (dex-if-ne mode (dex-sget "Landroid/media/AudioTrack;" "MODE_STATIC" "I"))
            (dex-if-ne mode (dex-sget "Landroid/media/AudioTrack;" "MODE_STREAM" "I")))
          (dex-throw
            (let
              ((%new-5 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
              (dex-invoke-direct %new-5 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
                (dex-const-string "Invalid mode."))
              %new-5)))
        (when
          (or
            (dex-if-lez buffer-size-in-bytes)
            (dex-if-nez (dex-rem-int buffer-size-in-bytes (dex-mul-int ch bps))))
          (dex-throw
            (let
              ((%new-6 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
              (dex-invoke-direct %new-6 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
                (dex-const-string "Invalid audio buffer size."))
              %new-6)))
        (dex-iput this "Landroid/media/AudioTrack;" "streamType" "I" stream-type)
        (dex-iput this "Landroid/media/AudioTrack;" "sampleRate" "I" sample-rate-in-hz)
        (dex-iput this "Landroid/media/AudioTrack;" "channelConfig" "I" channel-config)
        (dex-iput this "Landroid/media/AudioTrack;" "audioFormat" "I" audio-format)
        (dex-iput this "Landroid/media/AudioTrack;" "mode" "I" mode)
        (dex-iput this "Landroid/media/AudioTrack;" "frameSize" "I" (dex-mul-int ch bps))
        (dex-iput this "Landroid/media/AudioTrack;" "bufferFrames" "I"
          (dex-div-int buffer-size-in-bytes (dex-iget this "Landroid/media/AudioTrack;" "frameSize" "I")))
        (dex-iput this "Landroid/media/AudioTrack;" "sessionId" "I"
          (if
            (dex-if-nez session-id)
            session-id
            (dex-invoke-static "Landroid/media/AudioTrack;" "newSessionId" "()I")))
        (dex-iput this "Landroid/media/AudioTrack;" "state" "I"
          (if
            (dex-if-eq mode (dex-sget "Landroid/media/AudioTrack;" "MODE_STATIC" "I"))
            (dex-sget "Landroid/media/AudioTrack;" "STATE_NO_STATIC_DATA" "I")
            (dex-sget "Landroid/media/AudioTrack;" "STATE_INITIALIZED" "I")))))))
(defjava "Landroid/media/AudioTrack;" "getMinBufferSize" "(III)I" :ret :jint :args
  ((sample-rate-in-hz :jint) (channel-config :jint) (audio-format :jint))
  :access (:public :static)
  (block method
    (let
      ((ch (dex-invoke-static "Landroid/media/AudioTrack;" "channels" "(I)I" channel-config)))
      (let
        ((bps (dex-invoke-static "Landroid/media/AudioTrack;" "bytesPerSample" "(I)I" audio-format)))
        (when
          (or
            (or (or (dex-if-eqz ch) (dex-if-eqz bps)) (dex-if-lt sample-rate-in-hz 4000))
            (dex-if-gt sample-rate-in-hz 192000))
          (return-from method (dex-sget "Landroid/media/AudioTrack;" "ERROR_BAD_VALUE" "I")))
        (return-from method (dex-mul-int (dex-mul-int (dex-div-int sample-rate-in-hz 50) ch) bps))))))
(defjava "Landroid/media/AudioTrack;" "getMinVolume" "()F" :ret :jfloat :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-const-float #x0))))
(defjava "Landroid/media/AudioTrack;" "getMaxVolume" "()F" :ret :jfloat :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-const-float #x3F800000))))
(defjava "Landroid/media/AudioTrack;" "getNativeOutputSampleRate" "(I)I" :ret :jint :args
  ((stream-type :jint))
  :access (:public :static)
  (block method (return-from method (dex-sget "Landroid/media/AudioTrack;" "NATIVE_RATE" "I"))))
(defjava "Landroid/media/AudioTrack;" "getState" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioTrack;" "state" "I"))))
(defjava "Landroid/media/AudioTrack;" "getStreamType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioTrack;" "streamType" "I"))))
(defjava "Landroid/media/AudioTrack;" "getSampleRate" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioTrack;" "sampleRate" "I"))))
(defjava "Landroid/media/AudioTrack;" "getPlaybackRate" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioTrack;" "sampleRate" "I"))))
(defjava "Landroid/media/AudioTrack;" "getAudioFormat" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioTrack;" "audioFormat" "I"))))
(defjava "Landroid/media/AudioTrack;" "getChannelConfiguration" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioTrack;" "channelConfig" "I"))))
(defjava "Landroid/media/AudioTrack;" "getChannelCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-div-int
        (dex-iget this "Landroid/media/AudioTrack;" "frameSize" "I")
        (dex-invoke-static "Landroid/media/AudioTrack;" "bytesPerSample" "(I)I"
          (dex-iget this "Landroid/media/AudioTrack;" "audioFormat" "I"))))))
(defjava "Landroid/media/AudioTrack;" "getAudioSessionId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioTrack;" "sessionId" "I"))))
(defjava "Landroid/media/AudioTrack;" "getBufferSizeInFrames" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioTrack;" "bufferFrames" "I"))))
(defjava "Landroid/media/AudioTrack;" "getBufferCapacityInFrames" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/AudioTrack;" "bufferFrames" "I"))))
(defjava "Landroid/media/AudioTrack;" "getPlayState" "()I" :ret :jint :args
  ()
  :access (:public :synchronized)
  (block method (return-from method (dex-iget this "Landroid/media/AudioTrack;" "playState" "I"))))
(defjava "Landroid/media/AudioTrack;" "head" "()J" :ret :jlong :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/media/AudioTrack;" "playState" "I")
        (dex-sget "Landroid/media/AudioTrack;" "PLAYSTATE_PLAYING" "I"))
      (return-from method (dex-iget-wide this "Landroid/media/AudioTrack;" "headBase" "J")))
    (let
      ((played (dex-div-long (dex-mul-long (dex-sub-long (dex-invoke-static "Landroid/os/SystemClock;" "elapsedRealtimeNanos" "()J") (dex-iget-wide this "Landroid/media/AudioTrack;" "playStart" "J")) (dex-int-to-long (dex-iget this "Landroid/media/AudioTrack;" "sampleRate" "I"))) 1000000000)))
      (return-from method
        (dex-invoke-static "Ljava/lang/Math;" "min" "(JJ)J"
          (dex-iget-wide this "Landroid/media/AudioTrack;" "written" "J")
          (dex-add-long (dex-iget-wide this "Landroid/media/AudioTrack;" "headBase" "J") played))))))
(defjava "Landroid/media/AudioTrack;" "getPlaybackHeadPosition" "()I" :ret :jint :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method (dex-long-to-int (dex-invoke-direct this "Landroid/media/AudioTrack;" "head" "()J")))))
(defjava "Landroid/media/AudioTrack;" "check" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-eq
        (dex-iget this "Landroid/media/AudioTrack;" "state" "I")
        (dex-sget "Landroid/media/AudioTrack;" "STATE_UNINITIALIZED" "I"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "play() called on uninitialized AudioTrack."))
          %new-1)))))
(defjava "Landroid/media/AudioTrack;" "play" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-direct this "Landroid/media/AudioTrack;" "check" "()V")
    (when
      (dex-if-eq
        (dex-iget this "Landroid/media/AudioTrack;" "playState" "I")
        (dex-sget "Landroid/media/AudioTrack;" "PLAYSTATE_PLAYING" "I"))
      (return-from method))
    (dex-iput this "Landroid/media/AudioTrack;" "playState" "I"
      (dex-sget "Landroid/media/AudioTrack;" "PLAYSTATE_PLAYING" "I"))
    (dex-iput-wide this "Landroid/media/AudioTrack;" "playStart" "J"
      (dex-invoke-static "Landroid/os/SystemClock;" "elapsedRealtimeNanos" "()J"))
    (dex-invoke-virtual this "Landroid/media/AudioTrack;" "notifyAll" "()V")))
(defjava "Landroid/media/AudioTrack;" "pause" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-direct this "Landroid/media/AudioTrack;" "check" "()V")
    (dex-iput-wide this "Landroid/media/AudioTrack;" "headBase" "J"
      (dex-invoke-direct this "Landroid/media/AudioTrack;" "head" "()J"))
    (dex-iput this "Landroid/media/AudioTrack;" "playState" "I"
      (dex-sget "Landroid/media/AudioTrack;" "PLAYSTATE_PAUSED" "I"))))
(defjava "Landroid/media/AudioTrack;" "stop" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-direct this "Landroid/media/AudioTrack;" "check" "()V")
    (dex-iput-wide this "Landroid/media/AudioTrack;" "headBase" "J"
      (if
        (dex-if-eq
          (dex-iget this "Landroid/media/AudioTrack;" "mode" "I")
          (dex-sget "Landroid/media/AudioTrack;" "MODE_STREAM" "I"))
        (dex-invoke-direct this "Landroid/media/AudioTrack;" "head" "()J")
        (dex-int-to-long 0)))
    (when
      (dex-if-eq
        (dex-iget this "Landroid/media/AudioTrack;" "mode" "I")
        (dex-sget "Landroid/media/AudioTrack;" "MODE_STREAM" "I"))
      (dex-iput-wide this "Landroid/media/AudioTrack;" "written" "J"
        (dex-iget-wide this "Landroid/media/AudioTrack;" "headBase" "J")))
    (dex-iput this "Landroid/media/AudioTrack;" "playState" "I"
      (dex-sget "Landroid/media/AudioTrack;" "PLAYSTATE_STOPPED" "I"))
    (dex-invoke-virtual this "Landroid/media/AudioTrack;" "notifyAll" "()V")))
(defjava "Landroid/media/AudioTrack;" "flush" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (when
      (and
        (dex-if-eq
          (dex-iget this "Landroid/media/AudioTrack;" "mode" "I")
          (dex-sget "Landroid/media/AudioTrack;" "MODE_STREAM" "I"))
        (dex-if-ne
          (dex-iget this "Landroid/media/AudioTrack;" "playState" "I")
          (dex-sget "Landroid/media/AudioTrack;" "PLAYSTATE_PLAYING" "I")))
      (dex-iput-wide this "Landroid/media/AudioTrack;" "written" "J"
        (dex-iget-wide this "Landroid/media/AudioTrack;" "headBase" "J")))))
(defjava "Landroid/media/AudioTrack;" "release" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (when
            (and
              (dex-if-ne
                (dex-iget this "Landroid/media/AudioTrack;" "state" "I")
                (dex-sget "Landroid/media/AudioTrack;" "STATE_UNINITIALIZED" "I"))
              (dex-if-ne
                (dex-iget this "Landroid/media/AudioTrack;" "playState" "I")
                (dex-sget "Landroid/media/AudioTrack;" "PLAYSTATE_STOPPED" "I")))
            (dex-invoke-virtual this "Landroid/media/AudioTrack;" "stop" "()V"))
          (dex-iput this "Landroid/media/AudioTrack;" "state" "I"
            (dex-sget "Landroid/media/AudioTrack;" "STATE_UNINITIALIZED" "I"))
          (dex-invoke-virtual this "Landroid/media/AudioTrack;" "notifyAll" "()V"))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/media/AudioTrack;" "setVolume" "(F)I" :ret :jint :args
  ((gain :jfloat))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/AudioTrack;" "volume" "F"
      (dex-invoke-static "Ljava/lang/Math;" "max" "(FF)F"
        (dex-const-float #x0)
        (dex-invoke-static "Ljava/lang/Math;" "min" "(FF)F" gain (dex-const-float #x3F800000))))
    (return-from method (dex-sget "Landroid/media/AudioTrack;" "SUCCESS" "I"))))
(defjava "Landroid/media/AudioTrack;" "setStereoVolume" "(FF)I" :ret :jint :args
  ((left-gain :jfloat) (right-gain :jfloat))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/media/AudioTrack;" "setVolume" "(F)I"
        (dex-invoke-static "Ljava/lang/Math;" "max" "(FF)F" left-gain right-gain)))))
(defjava "Landroid/media/AudioTrack;" "take" "(IZ)I" :ret :jint :args
  ((size-in-bytes :jint) (blocking :jboolean))
  :access (:private)
  (block method
    (when
      (dex-if-eq
        (dex-iget this "Landroid/media/AudioTrack;" "state" "I")
        (dex-sget "Landroid/media/AudioTrack;" "STATE_UNINITIALIZED" "I"))
      (return-from method (dex-sget "Landroid/media/AudioTrack;" "ERROR_INVALID_OPERATION" "I")))
    (when
      (dex-if-ltz size-in-bytes)
      (return-from method (dex-sget "Landroid/media/AudioTrack;" "ERROR_BAD_VALUE" "I")))
    (let
      ((frames (dex-int-to-long (dex-div-int size-in-bytes (dex-iget this "Landroid/media/AudioTrack;" "frameSize" "I")))))
      (let
        ((%monitor-1 this))
        (dex-monitor-enter %monitor-1)
        (unwind-protect
          (progn
            (when
              (dex-if-eq
                (dex-iget this "Landroid/media/AudioTrack;" "mode" "I")
                (dex-sget "Landroid/media/AudioTrack;" "MODE_STATIC" "I"))
              (progn
                (dex-iput-wide this "Landroid/media/AudioTrack;" "written" "J"
                  (dex-add-long (dex-iget-wide this "Landroid/media/AudioTrack;" "written" "J") frames))
                (dex-iput this "Landroid/media/AudioTrack;" "state" "I"
                  (dex-sget "Landroid/media/AudioTrack;" "STATE_INITIALIZED" "I"))
                (return-from method
                  (dex-long-to-int
                    (dex-mul-long frames
                      (dex-int-to-long (dex-iget this "Landroid/media/AudioTrack;" "frameSize" "I")))))))
            (let
              ((done (dex-int-to-long 0)))
              (block break-2
                (loop
                  (unless
                    (and
                      (dex-if-ltz (dex-cmp-long done frames))
                      (dex-if-ne
                        (dex-iget this "Landroid/media/AudioTrack;" "state" "I")
                        (dex-sget "Landroid/media/AudioTrack;" "STATE_UNINITIALIZED" "I")))
                    (return-from break-2))
                  (block continue-3
                    (let
                      ((room (dex-sub-long (dex-int-to-long (dex-iget this "Landroid/media/AudioTrack;" "bufferFrames" "I")) (dex-sub-long (dex-iget-wide this "Landroid/media/AudioTrack;" "written" "J") (dex-invoke-direct this "Landroid/media/AudioTrack;" "head" "()J")))))
                      (when
                        (dex-if-gtz (dex-cmp-long room (dex-int-to-long 0)))
                        (let
                          ((n (dex-invoke-static "Ljava/lang/Math;" "min" "(JJ)J" room (dex-sub-long frames done))))
                          (dex-iput-wide this "Landroid/media/AudioTrack;" "written" "J"
                            (dex-add-long (dex-iget-wide this "Landroid/media/AudioTrack;" "written" "J") n))
                          (setq done (dex-add-long done n))
                          (return-from continue-3)))
                      (when
                        (or
                          (not (dex-if-nez blocking))
                          (dex-if-ne
                            (dex-iget this "Landroid/media/AudioTrack;" "playState" "I")
                            (dex-sget "Landroid/media/AudioTrack;" "PLAYSTATE_PLAYING" "I")))
                        (return-from break-2))
                      (let
                        ((wait-ms (dex-invoke-static "Ljava/lang/Math;" "max" "(JJ)J" (dex-int-to-long 1) (dex-div-long (dex-mul-long (dex-sub-long (dex-sub-long (dex-iget-wide this "Landroid/media/AudioTrack;" "written" "J") (dex-invoke-direct this "Landroid/media/AudioTrack;" "head" "()J")) (dex-int-to-long (dex-div-int (dex-iget this "Landroid/media/AudioTrack;" "bufferFrames" "I") 2))) (dex-int-to-long 1000)) (dex-int-to-long (dex-iget this "Landroid/media/AudioTrack;" "sampleRate" "I"))))))
                        (dex-try
                          (dex-invoke-virtual this "Landroid/media/AudioTrack;" "wait" "(J)V" wait-ms)
                          (:catch ("Ljava/lang/InterruptedException;") e (return-from break-2))))))))
              (return-from method
                (dex-long-to-int
                  (dex-mul-long done
                    (dex-int-to-long (dex-iget this "Landroid/media/AudioTrack;" "frameSize" "I")))))))
          (dex-monitor-exit %monitor-1))))))
(defjava "Landroid/media/AudioTrack;" "write" "([BII)I" :ret :jint :args
  ((audio-data :jarray) (offset-in-bytes :jint) (size-in-bytes :jint))
  :access (:public)
  (block method
    (when
      (or
        (or (or (dex-if-eqz audio-data) (dex-if-ltz offset-in-bytes)) (dex-if-ltz size-in-bytes))
        (dex-if-gt (dex-add-int offset-in-bytes size-in-bytes) (dex-array-length audio-data)))
      (return-from method (dex-sget "Landroid/media/AudioTrack;" "ERROR_BAD_VALUE" "I")))
    (return-from method (dex-invoke-direct this "Landroid/media/AudioTrack;" "take" "(IZ)I" size-in-bytes 1))))
(defjava "Landroid/media/AudioTrack;" "write" "([BIII)I" :ret :jint :args
  ((audio-data :jarray) (offset-in-bytes :jint) (size-in-bytes :jint) (write-mode :jint))
  :access (:public)
  (block method
    (when
      (or
        (or (or (dex-if-eqz audio-data) (dex-if-ltz offset-in-bytes)) (dex-if-ltz size-in-bytes))
        (dex-if-gt (dex-add-int offset-in-bytes size-in-bytes) (dex-array-length audio-data)))
      (return-from method (dex-sget "Landroid/media/AudioTrack;" "ERROR_BAD_VALUE" "I")))
    (return-from method
      (dex-invoke-direct this "Landroid/media/AudioTrack;" "take" "(IZ)I" size-in-bytes
        (b2i (dex-if-eq write-mode (dex-sget "Landroid/media/AudioTrack;" "WRITE_BLOCKING" "I")))))))
(defjava "Landroid/media/AudioTrack;" "write" "([SII)I" :ret :jint :args
  ((audio-data :jarray) (offset-in-shorts :jint) (size-in-shorts :jint))
  :access (:public)
  (block method
    (when
      (or
        (or (or (dex-if-eqz audio-data) (dex-if-ltz offset-in-shorts)) (dex-if-ltz size-in-shorts))
        (dex-if-gt (dex-add-int offset-in-shorts size-in-shorts) (dex-array-length audio-data)))
      (return-from method (dex-sget "Landroid/media/AudioTrack;" "ERROR_BAD_VALUE" "I")))
    (let
      ((r (dex-invoke-direct this "Landroid/media/AudioTrack;" "take" "(IZ)I" (dex-mul-int size-in-shorts 2) 1)))
      (return-from method (if (dex-if-gtz r) (dex-div-int r 2) r)))))
(defjava "Landroid/media/AudioTrack;" "write" "([FIII)I" :ret :jint :args
  ((audio-data :jarray) (offset-in-floats :jint) (size-in-floats :jint) (write-mode :jint))
  :access (:public)
  (block method
    (when
      (or
        (or (or (dex-if-eqz audio-data) (dex-if-ltz offset-in-floats)) (dex-if-ltz size-in-floats))
        (dex-if-gt (dex-add-int offset-in-floats size-in-floats) (dex-array-length audio-data)))
      (return-from method (dex-sget "Landroid/media/AudioTrack;" "ERROR_BAD_VALUE" "I")))
    (let
      ((r (dex-invoke-direct this "Landroid/media/AudioTrack;" "take" "(IZ)I" (dex-mul-int size-in-floats 4) (b2i (dex-if-eq write-mode (dex-sget "Landroid/media/AudioTrack;" "WRITE_BLOCKING" "I"))))))
      (return-from method (if (dex-if-gtz r) (dex-div-int r 4) r)))))
(defjava "Landroid/media/AudioTrack;" "write" "(Ljava/nio/ByteBuffer;II)I" :ret :jint :args
  ((audio-data :jobject) (size-in-bytes :jint) (write-mode :jint))
  :access (:public)
  (block method
    (when
      (or
        (or (dex-if-eqz audio-data) (dex-if-ltz size-in-bytes))
        (dex-if-gt size-in-bytes (dex-invoke-virtual audio-data "Ljava/nio/ByteBuffer;" "remaining" "()I")))
      (return-from method (dex-sget "Landroid/media/AudioTrack;" "ERROR_BAD_VALUE" "I")))
    (let
      ((r (dex-invoke-direct this "Landroid/media/AudioTrack;" "take" "(IZ)I" size-in-bytes (b2i (dex-if-eq write-mode (dex-sget "Landroid/media/AudioTrack;" "WRITE_BLOCKING" "I"))))))
      (when
        (dex-if-gtz r)
        (dex-invoke-virtual audio-data "Ljava/nio/ByteBuffer;" "position" "(I)Ljava/nio/ByteBuffer;"
          (dex-add-int (dex-invoke-virtual audio-data "Ljava/nio/ByteBuffer;" "position" "()I") r)))
      (return-from method r))))
(defjava "Landroid/media/AudioTrack;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/AudioTrack;" "sessions" "Ljava/util/concurrent/atomic/AtomicInteger;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/concurrent/atomic/AtomicInteger;")))
        (dex-invoke-direct %new-1 "Ljava/util/concurrent/atomic/AtomicInteger;" "<init>" "(I)V" 1)
        %new-1))))
(defjava-class "Landroid/media/ExifInterface;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/media/ExifInterface.java")
(defjava-field "Landroid/media/ExifInterface;" "TAG_ORIENTATION" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Orientation"))
(defjava-field "Landroid/media/ExifInterface;" "TAG_IMAGE_WIDTH" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "ImageWidth"))
(defjava-field "Landroid/media/ExifInterface;" "TAG_IMAGE_LENGTH" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "ImageLength"))
(defjava-field "Landroid/media/ExifInterface;" "TAG_MAKE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Make"))
(defjava-field "Landroid/media/ExifInterface;" "TAG_MODEL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Model"))
(defjava-field "Landroid/media/ExifInterface;" "TAG_DATETIME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "DateTime"))
(defjava-field "Landroid/media/ExifInterface;" "TAG_DATETIME_ORIGINAL" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "DateTimeOriginal"))
(defjava-field "Landroid/media/ExifInterface;" "TAG_PIXEL_X_DIMENSION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "PixelXDimension"))
(defjava-field "Landroid/media/ExifInterface;" "TAG_PIXEL_Y_DIMENSION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "PixelYDimension"))
(defjava-field "Landroid/media/ExifInterface;" "TAG_SOFTWARE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Software"))
(defjava-field "Landroid/media/ExifInterface;" "TAG_FLASH" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Flash"))
(defjava-field "Landroid/media/ExifInterface;" "TAG_WHITE_BALANCE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "WhiteBalance"))
(defjava-field "Landroid/media/ExifInterface;" "ORIENTATION_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/ExifInterface;" "ORIENTATION_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/ExifInterface;" "ORIENTATION_FLIP_HORIZONTAL" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/ExifInterface;" "ORIENTATION_ROTATE_180" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/ExifInterface;" "ORIENTATION_FLIP_VERTICAL" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/ExifInterface;" "ORIENTATION_TRANSPOSE" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/media/ExifInterface;" "ORIENTATION_ROTATE_90" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/media/ExifInterface;" "ORIENTATION_TRANSVERSE" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/media/ExifInterface;" "ORIENTATION_ROTATE_270" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/media/ExifInterface;" "attributes" "Ljava/util/HashMap;" :type :jobject :access
  (:private :final))
(defjava "Landroid/media/ExifInterface;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((filename :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/ExifInterface;" "attributes" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (when
      (dex-if-eqz filename)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "filename cannot be null"))
          %new-2)))
    (dex-try-with
      ((in (let ((%new-3 (dex-new-instance "Ljava/io/FileInputStream;"))) (dex-invoke-direct %new-3 "Ljava/io/FileInputStream;" "<init>" "(Ljava/lang/String;)V" filename) %new-3)))
      (dex-invoke-direct this "Landroid/media/ExifInterface;" "load" "(Ljava/io/InputStream;)V" in))))
(defjava "Landroid/media/ExifInterface;" "<init>" "(Ljava/io/File;)V" :ret :void :args
  ((file :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/ExifInterface;" "attributes" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (when
      (dex-if-eqz file)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "file cannot be null"))
          %new-2)))
    (dex-try-with
      ((in (let ((%new-3 (dex-new-instance "Ljava/io/FileInputStream;"))) (dex-invoke-direct %new-3 "Ljava/io/FileInputStream;" "<init>" "(Ljava/io/File;)V" file) %new-3)))
      (dex-invoke-direct this "Landroid/media/ExifInterface;" "load" "(Ljava/io/InputStream;)V" in))))
(defjava "Landroid/media/ExifInterface;" "<init>" "(Ljava/io/FileDescriptor;)V" :ret :void :args
  ((file-descriptor :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/ExifInterface;" "attributes" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-invoke-direct this "Landroid/media/ExifInterface;" "load" "(Ljava/io/InputStream;)V"
      (let
        ((%new-2 (dex-new-instance "Ljava/io/FileInputStream;")))
        (dex-invoke-direct %new-2 "Ljava/io/FileInputStream;" "<init>" "(Ljava/io/FileDescriptor;)V"
          file-descriptor)
        %new-2))))
(defjava "Landroid/media/ExifInterface;" "<init>" "(Ljava/io/InputStream;)V" :ret :void :args
  ((input-stream :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/ExifInterface;" "attributes" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (when
      (dex-if-eqz input-stream)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "inputStream cannot be null"))
          %new-2)))
    (dex-invoke-direct this "Landroid/media/ExifInterface;" "load" "(Ljava/io/InputStream;)V" input-stream)))
(defjava "Landroid/media/ExifInterface;" "getAttribute" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((tag :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/media/ExifInterface;" "attributes" "Ljava/util/HashMap;")
          "Ljava/util/HashMap;"
          "get"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          tag)))))
(defjava "Landroid/media/ExifInterface;" "hasAttribute" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((tag :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/ExifInterface;" "attributes" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "containsKey"
        "(Ljava/lang/Object;)Z"
        tag))))
(defjava "Landroid/media/ExifInterface;" "getAttributeInt" "(Ljava/lang/String;I)I" :ret :jint :args
  ((tag :jstring) (default-value :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-check-cast "Ljava/lang/String;" (dex-invoke-virtual (dex-iget-object this "Landroid/media/ExifInterface;" "attributes" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" tag))))
      (when (dex-if-eqz v) (return-from method default-value))
      (dex-try
        (return-from method (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I" v))
        (:catch ("Ljava/lang/NumberFormatException;") e (return-from method default-value))))))
(defjava "Landroid/media/ExifInterface;" "getAttributeDouble" "(Ljava/lang/String;D)D" :ret :jdouble :args
  ((tag :jstring) (default-value :jdouble))
  :access (:public)
  (block method
    (let
      ((v (dex-check-cast "Ljava/lang/String;" (dex-invoke-virtual (dex-iget-object this "Landroid/media/ExifInterface;" "attributes" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" tag))))
      (when (dex-if-eqz v) (return-from method default-value))
      (dex-try
        (return-from method (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D" v))
        (:catch ("Ljava/lang/NumberFormatException;") e (return-from method default-value))))))
(defjava "Landroid/media/ExifInterface;" "load" "(Ljava/io/InputStream;)V" :ret :void :args
  ((in :jobject))
  :access (:private)
  (block method
    (let
      ((head (dex-invoke-virtual in "Ljava/io/InputStream;" "readNBytes" "(I)[B" 2)))
      (when
        (or
          (or (dex-if-lt (dex-array-length head) 2) (dex-if-ne (dex-and-int (dex-aget-byte head 0) 255) 255))
          (dex-if-ne (dex-and-int (dex-aget-byte head 1) 255) 216))
        (return-from method))
      (block break-1
        (loop
          (unless t (return-from break-1))
          (block continue-2
            (let
              ((marker (dex-invoke-virtual in "Ljava/io/InputStream;" "read" "()I")))
              (when (dex-if-ne marker 255) (return-from method))
              (let
                ((type (dex-invoke-virtual in "Ljava/io/InputStream;" "read" "()I")))
                (when
                  (or (or (dex-if-eq type 217) (dex-if-eq type 218)) (dex-if-ltz type))
                  (return-from method))
                (let
                  ((len-bytes (dex-invoke-virtual in "Ljava/io/InputStream;" "readNBytes" "(I)[B" 2)))
                  (when (dex-if-lt (dex-array-length len-bytes) 2) (return-from method))
                  (let
                    ((len (dex-sub-int (dex-or-int (dex-shl-int (dex-and-int (dex-aget-byte len-bytes 0) 255) 8) (dex-and-int (dex-aget-byte len-bytes 1) 255)) 2)))
                    (when (dex-if-ltz len) (return-from method))
                    (let
                      ((segment (dex-invoke-virtual in "Ljava/io/InputStream;" "readNBytes" "(I)[B" len)))
                      (when (dex-if-lt (dex-array-length segment) len) (return-from method))
                      (when
                        (and
                          (and
                            (and
                              (and
                                (and (dex-if-eq type 225) (dex-if-gt len 14))
                                (dex-if-eq (dex-aget-byte segment 0) 69))
                              (dex-if-eq (dex-aget-byte segment 1) 120))
                            (dex-if-eq (dex-aget-byte segment 2) 105))
                          (dex-if-eq (dex-aget-byte segment 3) 102))
                        (progn
                          (dex-invoke-direct this "Landroid/media/ExifInterface;" "parseTiff"
                            "(Ljava/nio/ByteBuffer;)V"
                            (dex-invoke-virtual
                              (dex-invoke-static "Ljava/nio/ByteBuffer;" "wrap" "([BII)Ljava/nio/ByteBuffer;"
                                segment
                                6
                                (dex-sub-int len 6))
                              "Ljava/nio/ByteBuffer;"
                              "slice"
                              "()Ljava/nio/ByteBuffer;"))
                          (return-from method))))))))))))))
(defjava "Landroid/media/ExifInterface;" "parseTiff" "(Ljava/nio/ByteBuffer;)V" :ret :void :args
  ((b :jobject))
  :access (:private)
  (block method
    (when (dex-if-lt (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "remaining" "()I") 8) (return-from method))
    (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "order" "(Ljava/nio/ByteOrder;)Ljava/nio/ByteBuffer;"
      (if
        (dex-if-eq (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "get" "(I)B" 0) 73)
        (dex-sget-object "Ljava/nio/ByteOrder;" "LITTLE_ENDIAN" "Ljava/nio/ByteOrder;")
        (dex-sget-object "Ljava/nio/ByteOrder;" "BIG_ENDIAN" "Ljava/nio/ByteOrder;")))
    (let
      ((exif-ifd (dex-invoke-direct this "Landroid/media/ExifInterface;" "parseIfd" "(Ljava/nio/ByteBuffer;I)I" b (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "getInt" "(I)I" 4))))
      (when
        (dex-if-gtz exif-ifd)
        (dex-invoke-direct this "Landroid/media/ExifInterface;" "parseIfd" "(Ljava/nio/ByteBuffer;I)I" b
          exif-ifd)))))
(defjava "Landroid/media/ExifInterface;" "parseIfd" "(Ljava/nio/ByteBuffer;I)I" :ret :jint :args
  ((b :jobject) (offset :jint))
  :access (:private)
  (block method
    (when
      (or
        (dex-if-ltz offset)
        (dex-if-gt (dex-add-int offset 2) (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "limit" "()I")))
      (return-from method 0))
    (let
      ((count (dex-and-int (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "getShort" "(I)S" offset) 65535)))
      (let
        ((exif 0))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i count) (return-from break-1))
              (block continue-2
                (let
                  ((e (dex-add-int (dex-add-int offset 2) (dex-mul-int 12 i))))
                  (when
                    (dex-if-gt
                      (dex-add-int e 12)
                      (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "limit" "()I"))
                    (return-from break-1))
                  (let
                    ((tag (dex-and-int (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "getShort" "(I)S" e) 65535)))
                    (let
                      ((format (dex-and-int (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "getShort" "(I)S" (dex-add-int e 2)) 65535)))
                      (let
                        ((n (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "getInt" "(I)I" (dex-add-int e 4))))
                        (when
                          (dex-if-eq tag 34665)
                          (progn
                            (setq exif
                              (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "getInt" "(I)I" (dex-add-int e 8)))
                            (return-from continue-2)))
                        (let
                          ((name (dex-check-cast "Ljava/lang/String;" (dex-invoke-virtual (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" tag)))))
                          (when (or (dex-if-eqz name) (dex-if-lez n)) (return-from continue-2))
                          (block break-3
                            (let
                              ((%switch-4 format))
                              (tagbody
                                (dex-sparse-switch %switch-4
                                  ((3) case-5)
                                  ((4) case-6)
                                  ((2) case-7)
                                  (:default case-12))
                                case-5
                                (dex-check-cast "Ljava/lang/String;"
                                  (dex-invoke-virtual
                                    (dex-iget-object this "Landroid/media/ExifInterface;" "attributes"
                                      "Ljava/util/HashMap;")
                                    "Ljava/util/HashMap;"
                                    "put"
                                    "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                                    name
                                    (dex-invoke-static "Ljava/lang/Integer;" "toString" "(I)Ljava/lang/String;"
                                      (dex-and-int
                                        (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "getShort" "(I)S"
                                          (dex-add-int e 8))
                                        65535))))
                                (return-from break-3)
                                case-6
                                (dex-check-cast "Ljava/lang/String;"
                                  (dex-invoke-virtual
                                    (dex-iget-object this "Landroid/media/ExifInterface;" "attributes"
                                      "Ljava/util/HashMap;")
                                    "Ljava/util/HashMap;"
                                    "put"
                                    "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                                    name
                                    (dex-invoke-static "Ljava/lang/Long;" "toString" "(J)Ljava/lang/String;"
                                      (dex-and-long
                                        (dex-int-to-long
                                          (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "getInt" "(I)I"
                                            (dex-add-int e 8)))
                                        4294967295))))
                                (return-from break-3)
                                case-7
                                (let
                                  ((at (if (dex-if-le n 4) (dex-add-int e 8) (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "getInt" "(I)I" (dex-add-int e 8)))))
                                  (when
                                    (or
                                      (dex-if-ltz at)
                                      (dex-if-gt
                                        (dex-add-int at n)
                                        (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "limit" "()I")))
                                    (return-from break-3))
                                  (let
                                    ((s (let ((%new-8 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-8 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-8)))
                                    (let*
                                      ((k 0))
                                      (block break-9
                                        (loop
                                          (unless
                                            (and
                                              (dex-if-lt k n)
                                              (dex-if-nez
                                                (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "get" "(I)B"
                                                  (dex-add-int at k))))
                                            (return-from break-9))
                                          (block continue-10
                                            (dex-invoke-virtual s "Ljava/lang/StringBuilder;" "append"
                                              "(C)Ljava/lang/StringBuilder;"
                                              (dex-int-to-char
                                                (dex-and-int
                                                  (dex-invoke-virtual b "Ljava/nio/ByteBuffer;" "get" "(I)B"
                                                    (dex-add-int at k))
                                                  255))))
                                          (setq k (dex-add-int k 1)))))
                                    (dex-check-cast "Ljava/lang/String;"
                                      (dex-invoke-virtual
                                        (dex-iget-object this "Landroid/media/ExifInterface;" "attributes"
                                          "Ljava/util/HashMap;")
                                        "Ljava/util/HashMap;"
                                        "put"
                                        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                                        name
                                        (dex-invoke-virtual s "Ljava/lang/StringBuilder;" "toString"
                                          "()Ljava/lang/String;")))))
                                (return-from break-3)
                                case-12
                                (return-from break-3))))))))))
              (setq i (dex-add-int i 1)))))
        (return-from method exif)))))
(defjava "Landroid/media/ExifInterface;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 256)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_IMAGE_WIDTH" "Ljava/lang/String;")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 257)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_IMAGE_LENGTH" "Ljava/lang/String;")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 271)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_MAKE" "Ljava/lang/String;")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 272)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_MODEL" "Ljava/lang/String;")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 274)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_ORIENTATION" "Ljava/lang/String;")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 305)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_SOFTWARE" "Ljava/lang/String;")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 306)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_DATETIME" "Ljava/lang/String;")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 36867)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_DATETIME_ORIGINAL" "Ljava/lang/String;")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 37385)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_FLASH" "Ljava/lang/String;")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 40962)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_PIXEL_X_DIMENSION" "Ljava/lang/String;")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 40963)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_PIXEL_Y_DIMENSION" "Ljava/lang/String;")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/media/ExifInterface;" "NAMES" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 41987)
        (dex-sget-object "Landroid/media/ExifInterface;" "TAG_WHITE_BALANCE" "Ljava/lang/String;")))))
(defjava-class "Landroid/media/Image;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/AutoCloseable;")
  :access (:public :abstract)
  :source "android/media/Image.java")
(defjava "Landroid/media/Image;" "<init>" "()V" :ret :void :args
  ()
  :access (:protected :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/Image;" "getFormat" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/media/Image;" "getWidth" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/media/Image;" "getHeight" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/media/Image;" "getTimestamp" "()J" :ret :jlong :args () :access (:public :abstract))
(defjava "Landroid/media/Image;" "setTimestamp" "(J)V" :ret :void :args
  ((timestamp :jlong))
  :access (:public)
  (block method))
(defjava "Landroid/media/Image;" "getCropRect" "()Landroid/graphics/Rect;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/graphics/Rect;")))
        (dex-invoke-direct %new-1 "Landroid/graphics/Rect;" "<init>" "(IIII)V" 0 0
          (dex-invoke-virtual this "Landroid/media/Image;" "getWidth" "()I")
          (dex-invoke-virtual this "Landroid/media/Image;" "getHeight" "()I"))
        %new-1))))
(defjava "Landroid/media/Image;" "setCropRect" "(Landroid/graphics/Rect;)V" :ret :void :args
  ((crop-rect :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/Image;" "getPlanes" "()[Landroid/media/Image$Plane;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Landroid/media/Image;" "close" "()V" :ret :void :args () :access (:public :abstract))
(defjava-class "Landroid/media/Image$Plane;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/media/Image.java"
  :outer "Landroid/media/Image;")
(defjava "Landroid/media/Image$Plane;" "<init>" "()V" :ret :void :args
  ()
  :access (:protected :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/Image$Plane;" "getRowStride" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/media/Image$Plane;" "getPixelStride" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/media/Image$Plane;" "getBuffer" "()Ljava/nio/ByteBuffer;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/media/MediaCodec;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/MediaCodec.java")
(defjava-field "Landroid/media/MediaCodec;" "BUFFER_FLAG_KEY_FRAME" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaCodec;" "BUFFER_FLAG_CODEC_CONFIG" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/MediaCodec;" "BUFFER_FLAG_END_OF_STREAM" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/MediaCodec;" "BUFFER_FLAG_PARTIAL_FRAME" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/MediaCodec;" "CONFIGURE_FLAG_ENCODE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaCodec;" "INFO_TRY_AGAIN_LATER" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/media/MediaCodec;" "INFO_OUTPUT_FORMAT_CHANGED" "I" :type :jint :access
  (:public :static :final)
  :value -2)
(defjava-field "Landroid/media/MediaCodec;" "INFO_OUTPUT_BUFFERS_CHANGED" "I" :type :jint :access
  (:public :static :final)
  :value -3)
(defjava-field "Landroid/media/MediaCodec;" "CRYPTO_MODE_UNENCRYPTED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/MediaCodec;" "CRYPTO_MODE_AES_CTR" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaCodec;" "CRYPTO_MODE_AES_CBC" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava "Landroid/media/MediaCodec;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/MediaCodec;" "createDecoderByType" "(Ljava/lang/String;)Landroid/media/MediaCodec;"
  :ret :jobject
  :args ((type :jstring))
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz type)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "type"))
          %new-1)))
    (dex-throw
      (let
        ((%new-3 (dex-new-instance "Ljava/io/IOException;")))
        (dex-invoke-direct %new-3 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "snx: no decoder for "))
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              type)
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-3))))
(defjava "Landroid/media/MediaCodec;" "createEncoderByType" "(Ljava/lang/String;)Landroid/media/MediaCodec;"
  :ret :jobject
  :args ((type :jstring))
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz type)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "type"))
          %new-1)))
    (dex-throw
      (let
        ((%new-3 (dex-new-instance "Ljava/io/IOException;")))
        (dex-invoke-direct %new-3 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "snx: no encoder for "))
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              type)
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-3))))
(defjava "Landroid/media/MediaCodec;" "createByCodecName" "(Ljava/lang/String;)Landroid/media/MediaCodec;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "name"))
          %new-1)))
    (dex-throw
      (let
        ((%new-3 (dex-new-instance "Ljava/io/IOException;")))
        (dex-invoke-direct %new-3 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "snx: no codec "))
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              name)
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-3))))
(defjava "Landroid/media/MediaCodec;" "configure"
  "(Landroid/media/MediaFormat;Landroid/view/Surface;Landroid/media/MediaCrypto;I)V"
  :ret :void
  :args ((format :jobject) (surface :jobject) (crypto :jobject) (flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaCodec;" "start" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/media/MediaCodec;" "stop" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/media/MediaCodec;" "flush" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/media/MediaCodec;" "release" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/media/MediaCodec;" "reset" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/media/MediaCodec;" "dequeueInputBuffer" "(J)I" :ret :jint :args
  ((timeout-us :jlong))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/MediaCodec;" "INFO_TRY_AGAIN_LATER" "I"))))
(defjava "Landroid/media/MediaCodec;" "dequeueOutputBuffer" "(Landroid/media/MediaCodec$BufferInfo;J)I" :ret
  :jint :args
  ((info :jobject) (timeout-us :jlong))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/media/MediaCodec;" "INFO_TRY_AGAIN_LATER" "I"))))
(defjava "Landroid/media/MediaCodec;" "queueInputBuffer" "(IIIJI)V" :ret :void :args
  ((index :jint) (offset :jint) (size :jint) (presentation-time-us :jlong) (flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaCodec;" "releaseOutputBuffer" "(IZ)V" :ret :void :args
  ((index :jint) (render :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaCodec;" "getInputBuffer" "(I)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaCodec;" "getOutputBuffer" "(I)Ljava/nio/ByteBuffer;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaCodec;" "getInputBuffers" "()[Ljava/nio/ByteBuffer;" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method (dex-new-array "[Ljava/nio/ByteBuffer;" 0))))
(defjava "Landroid/media/MediaCodec;" "getOutputBuffers" "()[Ljava/nio/ByteBuffer;" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method (dex-new-array "[Ljava/nio/ByteBuffer;" 0))))
(defjava "Landroid/media/MediaCodec;" "getOutputFormat" "()Landroid/media/MediaFormat;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/MediaFormat;")))
        (dex-invoke-direct %new-1 "Landroid/media/MediaFormat;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/MediaCodec$BufferInfo;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/media/MediaCodec.java"
  :outer "Landroid/media/MediaCodec;")
(defjava-field "Landroid/media/MediaCodec$BufferInfo;" "offset" "I" :type :jint :access (:public))
(defjava-field "Landroid/media/MediaCodec$BufferInfo;" "size" "I" :type :jint :access (:public))
(defjava-field "Landroid/media/MediaCodec$BufferInfo;" "flags" "I" :type :jint :access (:public))
(defjava-field "Landroid/media/MediaCodec$BufferInfo;" "presentationTimeUs" "J" :type :jlong :access
  (:public))
(defjava "Landroid/media/MediaCodec$BufferInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/MediaCodec$BufferInfo;" "set" "(IIJI)V" :ret :void :args
  ((new-offset :jint) (new-size :jint) (new-time-us :jlong) (new-flags :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/MediaCodec$BufferInfo;" "offset" "I" new-offset)
    (dex-iput this "Landroid/media/MediaCodec$BufferInfo;" "size" "I" new-size)
    (dex-iput-wide this "Landroid/media/MediaCodec$BufferInfo;" "presentationTimeUs" "J" new-time-us)
    (dex-iput this "Landroid/media/MediaCodec$BufferInfo;" "flags" "I" new-flags)))
(defjava-class "Landroid/media/MediaCodec$CryptoInfo;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/media/MediaCodec.java"
  :outer "Landroid/media/MediaCodec;")
(defjava-field "Landroid/media/MediaCodec$CryptoInfo;" "numSubSamples" "I" :type :jint :access (:public))
(defjava-field "Landroid/media/MediaCodec$CryptoInfo;" "mode" "I" :type :jint :access (:public))
(defjava-field "Landroid/media/MediaCodec$CryptoInfo;" "numBytesOfClearData" "[I" :type :jarray :access
  (:public))
(defjava-field "Landroid/media/MediaCodec$CryptoInfo;" "numBytesOfEncryptedData" "[I" :type :jarray :access
  (:public))
(defjava-field "Landroid/media/MediaCodec$CryptoInfo;" "key" "[B" :type :jarray :access (:public))
(defjava-field "Landroid/media/MediaCodec$CryptoInfo;" "iv" "[B" :type :jarray :access (:public))
(defjava-field "Landroid/media/MediaCodec$CryptoInfo;" "pattern"
  "Landroid/media/MediaCodec$CryptoInfo$Pattern;"
  :type :jobject
  :access (:private))
(defjava "Landroid/media/MediaCodec$CryptoInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/MediaCodec$CryptoInfo;" "pattern"
      "Landroid/media/MediaCodec$CryptoInfo$Pattern;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/MediaCodec$CryptoInfo$Pattern;")))
        (dex-invoke-direct %new-1 "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "<init>" "(II)V" 0 0)
        %new-1))))
(defjava "Landroid/media/MediaCodec$CryptoInfo;" "set" "(I[I[I[B[BI)V" :ret :void :args
  ((new-num-sub-samples :jint)
    (new-num-bytes-of-clear-data :jarray)
    (new-num-bytes-of-encrypted-data :jarray)
    (new-key :jarray)
    (new-iv :jarray)
    (new-mode :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/MediaCodec$CryptoInfo;" "numSubSamples" "I" new-num-sub-samples)
    (dex-iput-object this "Landroid/media/MediaCodec$CryptoInfo;" "numBytesOfClearData" "[I"
      new-num-bytes-of-clear-data)
    (dex-iput-object this "Landroid/media/MediaCodec$CryptoInfo;" "numBytesOfEncryptedData" "[I"
      new-num-bytes-of-encrypted-data)
    (dex-iput-object this "Landroid/media/MediaCodec$CryptoInfo;" "key" "[B" new-key)
    (dex-iput-object this "Landroid/media/MediaCodec$CryptoInfo;" "iv" "[B" new-iv)
    (dex-iput this "Landroid/media/MediaCodec$CryptoInfo;" "mode" "I" new-mode)
    (dex-iput-object this "Landroid/media/MediaCodec$CryptoInfo;" "pattern"
      "Landroid/media/MediaCodec$CryptoInfo$Pattern;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/MediaCodec$CryptoInfo$Pattern;")))
        (dex-invoke-direct %new-1 "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "<init>" "(II)V" 0 0)
        %new-1))))
(defjava "Landroid/media/MediaCodec$CryptoInfo;" "setPattern"
  "(Landroid/media/MediaCodec$CryptoInfo$Pattern;)V"
  :ret :void
  :args ((new-pattern :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaCodec$CryptoInfo;" "pattern"
      "Landroid/media/MediaCodec$CryptoInfo$Pattern;"
      (if
        (dex-if-nez new-pattern)
        new-pattern
        (let
          ((%new-1 (dex-new-instance "Landroid/media/MediaCodec$CryptoInfo$Pattern;")))
          (dex-invoke-direct %new-1 "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "<init>" "(II)V" 0 0)
          %new-1)))))
(defjava "Landroid/media/MediaCodec$CryptoInfo;" "getPattern" "()Landroid/media/MediaCodec$CryptoInfo$Pattern;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/MediaCodec$CryptoInfo$Pattern;")))
        (dex-invoke-direct %new-1 "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "<init>" "(II)V"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/media/MediaCodec$CryptoInfo;" "pattern"
              "Landroid/media/MediaCodec$CryptoInfo$Pattern;")
            "Landroid/media/MediaCodec$CryptoInfo$Pattern;"
            "getEncryptBlocks"
            "()I")
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/media/MediaCodec$CryptoInfo;" "pattern"
              "Landroid/media/MediaCodec$CryptoInfo$Pattern;")
            "Landroid/media/MediaCodec$CryptoInfo$Pattern;"
            "getSkipBlocks"
            "()I"))
        %new-1))))
(defjava-class "Landroid/media/MediaCodec$CryptoInfo$Pattern;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/media/MediaCodec.java"
  :outer "Landroid/media/MediaCodec$CryptoInfo;")
(defjava-field "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "encrypt" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "skip" "I" :type :jint :access (:private))
(defjava "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "<init>" "(II)V" :ret :void :args
  ((blocks-to-encrypt :jint) (blocks-to-skip :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-invoke-virtual this "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "set" "(II)V" blocks-to-encrypt
      blocks-to-skip)))
(defjava "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "set" "(II)V" :ret :void :args
  ((blocks-to-encrypt :jint) (blocks-to-skip :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "encrypt" "I" blocks-to-encrypt)
    (dex-iput this "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "skip" "I" blocks-to-skip)))
(defjava "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "getSkipBlocks" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "skip" "I"))))
(defjava "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "getEncryptBlocks" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/media/MediaCodec$CryptoInfo$Pattern;" "encrypt" "I"))))
(defjava-class "Landroid/media/MediaCrypto;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/MediaCrypto.java")
(defjava "Landroid/media/MediaCrypto;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/MediaCrypto;" "isCryptoSchemeSupported" "(Ljava/util/UUID;)Z" :ret :jboolean :args
  ((uuid :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaCrypto;" "requiresSecureDecoderComponent" "(Ljava/lang/String;)Z" :ret :jboolean
  :args ((mime :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaCrypto;" "setMediaDrmSession" "([B)V" :ret :void :args
  ((session-id :jarray))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaCrypto;" "release" "()V" :ret :void :args () :access (:public) (block method))
(defjava-class "Landroid/media/MediaDescription;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/media/MediaDescription.java")
(defjava-field "Landroid/media/MediaDescription;" "BT_FOLDER_TYPE_MIXED" "J" :type :jlong :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/MediaDescription;" "BT_FOLDER_TYPE_TITLES" "J" :type :jlong :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaDescription;" "BT_FOLDER_TYPE_ALBUMS" "J" :type :jlong :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/MediaDescription;" "BT_FOLDER_TYPE_ARTISTS" "J" :type :jlong :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/MediaDescription;" "BT_FOLDER_TYPE_GENRES" "J" :type :jlong :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/MediaDescription;" "BT_FOLDER_TYPE_PLAYLISTS" "J" :type :jlong :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/media/MediaDescription;" "BT_FOLDER_TYPE_YEARS" "J" :type :jlong :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/media/MediaDescription;" "EXTRA_BT_FOLDER_TYPE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.extra.BT_FOLDER_TYPE"))
(defjava-field "Landroid/media/MediaDescription;" "mediaId" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/media/MediaDescription;" "title" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/MediaDescription;" "subtitle" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/MediaDescription;" "description" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/media/MediaDescription;" "icon" "Landroid/graphics/Bitmap;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/MediaDescription;" "iconUri" "Landroid/net/Uri;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/MediaDescription;" "mediaUri" "Landroid/net/Uri;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/MediaDescription;" "extras" "Landroid/os/Bundle;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/MediaDescription;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/media/MediaDescription;" "<init>"
  "(Ljava/lang/String;Ljava/lang/CharSequence;Ljava/lang/CharSequence;Ljava/lang/CharSequence;Landroid/graphics/Bitmap;Landroid/net/Uri;Landroid/os/Bundle;Landroid/net/Uri;)V"
  :ret :void
  :args ((media-id :jstring)
          (title :jobject)
          (subtitle :jobject)
          (description :jobject)
          (icon :jobject)
          (icon-uri :jobject)
          (extras :jobject)
          (media-uri :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/MediaDescription;" "mediaId" "Ljava/lang/String;" media-id)
    (dex-iput-object this "Landroid/media/MediaDescription;" "title" "Ljava/lang/CharSequence;" title)
    (dex-iput-object this "Landroid/media/MediaDescription;" "subtitle" "Ljava/lang/CharSequence;" subtitle)
    (dex-iput-object this "Landroid/media/MediaDescription;" "description" "Ljava/lang/CharSequence;"
      description)
    (dex-iput-object this "Landroid/media/MediaDescription;" "icon" "Landroid/graphics/Bitmap;" icon)
    (dex-iput-object this "Landroid/media/MediaDescription;" "iconUri" "Landroid/net/Uri;" icon-uri)
    (dex-iput-object this "Landroid/media/MediaDescription;" "extras" "Landroid/os/Bundle;" extras)
    (dex-iput-object this "Landroid/media/MediaDescription;" "mediaUri" "Landroid/net/Uri;" media-uri)))
(defjava "Landroid/media/MediaDescription;" "getMediaId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/MediaDescription;" "mediaId" "Ljava/lang/String;"))))
(defjava "Landroid/media/MediaDescription;" "getTitle" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/MediaDescription;" "title" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/media/MediaDescription;" "getSubtitle" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/MediaDescription;" "subtitle" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/media/MediaDescription;" "getDescription" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/MediaDescription;" "description" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/media/MediaDescription;" "getIconBitmap" "()Landroid/graphics/Bitmap;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/MediaDescription;" "icon" "Landroid/graphics/Bitmap;"))))
(defjava "Landroid/media/MediaDescription;" "getIconUri" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/MediaDescription;" "iconUri" "Landroid/net/Uri;"))))
(defjava "Landroid/media/MediaDescription;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/MediaDescription;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/media/MediaDescription;" "getMediaUri" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/MediaDescription;" "mediaUri" "Landroid/net/Uri;"))))
(defjava "Landroid/media/MediaDescription;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/media/MediaDescription;" "title" "Ljava/lang/CharSequence;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/media/MediaDescription;" "subtitle" "Ljava/lang/CharSequence;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/media/MediaDescription;" "description" "Ljava/lang/CharSequence;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/media/MediaDescription;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaDescription;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/media/MediaDescription;" "mediaId" "Ljava/lang/String;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeCharSequence" "(Ljava/lang/CharSequence;)V"
      (dex-iget-object this "Landroid/media/MediaDescription;" "title" "Ljava/lang/CharSequence;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeCharSequence" "(Ljava/lang/CharSequence;)V"
      (dex-iget-object this "Landroid/media/MediaDescription;" "subtitle" "Ljava/lang/CharSequence;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeCharSequence" "(Ljava/lang/CharSequence;)V"
      (dex-iget-object this "Landroid/media/MediaDescription;" "description" "Ljava/lang/CharSequence;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V"
      (dex-iget-object this "Landroid/media/MediaDescription;" "icon" "Landroid/graphics/Bitmap;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V"
      (dex-iget-object this "Landroid/media/MediaDescription;" "iconUri" "Landroid/net/Uri;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeBundle" "(Landroid/os/Bundle;)V"
      (dex-iget-object this "Landroid/media/MediaDescription;" "extras" "Landroid/os/Bundle;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V"
      (dex-iget-object this "Landroid/media/MediaDescription;" "mediaUri" "Landroid/net/Uri;"))))
(defjava "Landroid/media/MediaDescription;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/MediaDescription;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/MediaDescription$1;")))
        (dex-invoke-direct %new-1 "Landroid/media/MediaDescription$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/MediaDescription$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/media/MediaDescription.java")
(defjava "Landroid/media/MediaDescription$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/MediaDescription$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/media/MediaDescription;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/MediaDescription;")))
        (dex-invoke-direct %new-1 "Landroid/media/MediaDescription;" "<init>"
          "(Ljava/lang/String;Ljava/lang/CharSequence;Ljava/lang/CharSequence;Ljava/lang/CharSequence;Landroid/graphics/Bitmap;Landroid/net/Uri;Landroid/os/Bundle;Landroid/net/Uri;)V"
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readCharSequence" "()Ljava/lang/CharSequence;")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readCharSequence" "()Ljava/lang/CharSequence;")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readCharSequence" "()Ljava/lang/CharSequence;")
          (dex-check-cast "Landroid/graphics/Bitmap;"
            (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue"
              "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
              0))
          (dex-check-cast "Landroid/net/Uri;"
            (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue"
              "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
              0))
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readBundle" "()Landroid/os/Bundle;")
          (dex-check-cast "Landroid/net/Uri;"
            (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue"
              "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
              0)))
        %new-1))))
(defjava "Landroid/media/MediaDescription$1;" "newArray" "(I)[Landroid/media/MediaDescription;" :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/media/MediaDescription;" size))))
(defjava-class "Landroid/media/MediaDescription$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/media/MediaDescription.java"
  :outer "Landroid/media/MediaDescription;")
(defjava-field "Landroid/media/MediaDescription$Builder;" "mediaId" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/media/MediaDescription$Builder;" "title" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private))
(defjava-field "Landroid/media/MediaDescription$Builder;" "subtitle" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private))
(defjava-field "Landroid/media/MediaDescription$Builder;" "description" "Ljava/lang/CharSequence;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/media/MediaDescription$Builder;" "icon" "Landroid/graphics/Bitmap;" :type :jobject
  :access (:private))
(defjava-field "Landroid/media/MediaDescription$Builder;" "iconUri" "Landroid/net/Uri;" :type :jobject :access
  (:private))
(defjava-field "Landroid/media/MediaDescription$Builder;" "mediaUri" "Landroid/net/Uri;" :type :jobject :access
  (:private))
(defjava-field "Landroid/media/MediaDescription$Builder;" "extras" "Landroid/os/Bundle;" :type :jobject :access
  (:private))
(defjava "Landroid/media/MediaDescription$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/MediaDescription$Builder;" "setMediaId"
  "(Ljava/lang/String;)Landroid/media/MediaDescription$Builder;"
  :ret :jobject
  :args ((media-id :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaDescription$Builder;" "mediaId" "Ljava/lang/String;" media-id)
    (return-from method this)))
(defjava "Landroid/media/MediaDescription$Builder;" "setTitle"
  "(Ljava/lang/CharSequence;)Landroid/media/MediaDescription$Builder;"
  :ret :jobject
  :args ((title :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaDescription$Builder;" "title" "Ljava/lang/CharSequence;" title)
    (return-from method this)))
(defjava "Landroid/media/MediaDescription$Builder;" "setSubtitle"
  "(Ljava/lang/CharSequence;)Landroid/media/MediaDescription$Builder;"
  :ret :jobject
  :args ((subtitle :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaDescription$Builder;" "subtitle" "Ljava/lang/CharSequence;"
      subtitle)
    (return-from method this)))
(defjava "Landroid/media/MediaDescription$Builder;" "setDescription"
  "(Ljava/lang/CharSequence;)Landroid/media/MediaDescription$Builder;"
  :ret :jobject
  :args ((description :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaDescription$Builder;" "description" "Ljava/lang/CharSequence;"
      description)
    (return-from method this)))
(defjava "Landroid/media/MediaDescription$Builder;" "setIconBitmap"
  "(Landroid/graphics/Bitmap;)Landroid/media/MediaDescription$Builder;"
  :ret :jobject
  :args ((icon :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaDescription$Builder;" "icon" "Landroid/graphics/Bitmap;" icon)
    (return-from method this)))
(defjava "Landroid/media/MediaDescription$Builder;" "setIconUri"
  "(Landroid/net/Uri;)Landroid/media/MediaDescription$Builder;"
  :ret :jobject
  :args ((icon-uri :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaDescription$Builder;" "iconUri" "Landroid/net/Uri;" icon-uri)
    (return-from method this)))
(defjava "Landroid/media/MediaDescription$Builder;" "setExtras"
  "(Landroid/os/Bundle;)Landroid/media/MediaDescription$Builder;"
  :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaDescription$Builder;" "extras" "Landroid/os/Bundle;" extras)
    (return-from method this)))
(defjava "Landroid/media/MediaDescription$Builder;" "setMediaUri"
  "(Landroid/net/Uri;)Landroid/media/MediaDescription$Builder;"
  :ret :jobject
  :args ((media-uri :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaDescription$Builder;" "mediaUri" "Landroid/net/Uri;" media-uri)
    (return-from method this)))
(defjava "Landroid/media/MediaDescription$Builder;" "build" "()Landroid/media/MediaDescription;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/MediaDescription;")))
        (dex-invoke-direct %new-1 "Landroid/media/MediaDescription;" "<init>"
          "(Ljava/lang/String;Ljava/lang/CharSequence;Ljava/lang/CharSequence;Ljava/lang/CharSequence;Landroid/graphics/Bitmap;Landroid/net/Uri;Landroid/os/Bundle;Landroid/net/Uri;)V"
          (dex-iget-object this "Landroid/media/MediaDescription$Builder;" "mediaId" "Ljava/lang/String;")
          (dex-iget-object this "Landroid/media/MediaDescription$Builder;" "title" "Ljava/lang/CharSequence;")
          (dex-iget-object this "Landroid/media/MediaDescription$Builder;" "subtitle"
            "Ljava/lang/CharSequence;")
          (dex-iget-object this "Landroid/media/MediaDescription$Builder;" "description"
            "Ljava/lang/CharSequence;")
          (dex-iget-object this "Landroid/media/MediaDescription$Builder;" "icon" "Landroid/graphics/Bitmap;")
          (dex-iget-object this "Landroid/media/MediaDescription$Builder;" "iconUri" "Landroid/net/Uri;")
          (dex-iget-object this "Landroid/media/MediaDescription$Builder;" "extras" "Landroid/os/Bundle;")
          (dex-iget-object this "Landroid/media/MediaDescription$Builder;" "mediaUri" "Landroid/net/Uri;"))
        %new-1))))
(defjava-class "Landroid/media/MediaDrm;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/AutoCloseable;")
  :access (:public :final)
  :source "android/media/MediaDrm.java")
(defjava "Landroid/media/MediaDrm;" "isCryptoSchemeSupported" "(Ljava/util/UUID;)Z" :ret :jboolean :args
  ((uuid :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaDrm;" "<init>" "(Ljava/util/UUID;)V" :ret :void :args
  ((uuid :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Landroid/media/MediaDrm$UnsupportedSchemeException;")))
        (dex-invoke-direct %new-1 "Landroid/media/MediaDrm$UnsupportedSchemeException;" "<init>"
          "(Ljava/lang/String;)V"
          (dex-const-string "snx: no DRM"))
        %new-1))))
(defjava "Landroid/media/MediaDrm;" "close" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/media/MediaDrm;" "release" "()V" :ret :void :args () :access (:public) (block method))
(defjava-class "Landroid/media/MediaDrm$UnsupportedSchemeException;" :super "Ljava/lang/Exception;" :access
  (:public :static :final)
  :source "android/media/MediaDrm.java"
  :outer "Landroid/media/MediaDrm;")
(defjava "Landroid/media/MediaDrm$UnsupportedSchemeException;" "<init>" "(Ljava/lang/String;)V" :ret :void
  :args ((detail-message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;)V" detail-message)))
(defjava-class "Landroid/media/MediaExtractor;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/MediaExtractor.java")
(defjava-field "Landroid/media/MediaExtractor;" "SEEK_TO_PREVIOUS_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/MediaExtractor;" "SEEK_TO_NEXT_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaExtractor;" "SEEK_TO_CLOSEST_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/MediaExtractor;" "SAMPLE_FLAG_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaExtractor;" "SAMPLE_FLAG_ENCRYPTED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/MediaExtractor;" "SAMPLE_FLAG_PARTIAL_FRAME" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava "Landroid/media/MediaExtractor;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/MediaExtractor;" "setDataSource" "(Ljava/lang/String;)V" :ret :void :args
  ((path :jstring))
  :access (:public)
  (block method
    (when
      (and
        (dex-if-nez
          (dex-invoke-virtual path "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
            (dex-const-string "://")))
        (not
          (dex-if-nez
            (dex-invoke-virtual path "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "file://")))))
      (return-from method))
    (let
      ((f (let ((%new-1 (dex-new-instance "Ljava/io/File;"))) (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" (if (dex-if-nez (dex-invoke-virtual path "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" (dex-const-string "file://"))) (dex-invoke-virtual path "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 7) path)) %new-1)))
      (when
        (not (dex-if-nez (dex-invoke-virtual f "Ljava/io/File;" "canRead" "()Z")))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/io/IOException;")))
            (dex-invoke-direct %new-2 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "Failed to instantiate extractor."))
            %new-2))))))
(defjava "Landroid/media/MediaExtractor;" "setDataSource" "(Ljava/lang/String;Ljava/util/Map;)V" :ret :void
  :args ((path :jstring) (headers :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/media/MediaExtractor;" "setDataSource" "(Ljava/lang/String;)V" path)))
(defjava "Landroid/media/MediaExtractor;" "setDataSource"
  "(Landroid/content/Context;Landroid/net/Uri;Ljava/util/Map;)V"
  :ret :void
  :args ((context :jobject) (uri :jobject) (headers :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaExtractor;" "setDataSource" "(Ljava/io/FileDescriptor;)V" :ret :void :args
  ((fd :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaExtractor;" "setDataSource" "(Ljava/io/FileDescriptor;JJ)V" :ret :void :args
  ((fd :jobject) (offset :jlong) (length :jlong))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaExtractor;" "setDataSource" "(Landroid/content/res/AssetFileDescriptor;)V" :ret
  :void :args
  ((afd :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaExtractor;" "getTrackCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaExtractor;" "getTrackFormat" "(I)Landroid/media/MediaFormat;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "track "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              index)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " does not exist"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/media/MediaExtractor;" "selectTrack" "(I)V" :ret :void :args
  ((index :jint))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "track "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              index)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " does not exist"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/media/MediaExtractor;" "unselectTrack" "(I)V" :ret :void :args
  ((index :jint))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "track "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              index)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " does not exist"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/media/MediaExtractor;" "seekTo" "(JI)V" :ret :void :args
  ((time-us :jlong) (mode :jint))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaExtractor;" "advance" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaExtractor;" "readSampleData" "(Ljava/nio/ByteBuffer;I)I" :ret :jint :args
  ((byte-buf :jobject) (offset :jint))
  :access (:public)
  (block method (return-from method -1)))
(defjava "Landroid/media/MediaExtractor;" "getSampleTrackIndex" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method -1)))
(defjava "Landroid/media/MediaExtractor;" "getSampleTime" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long -1))))
(defjava "Landroid/media/MediaExtractor;" "getSampleSize" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long -1))))
(defjava "Landroid/media/MediaExtractor;" "getSampleFlags" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method -1)))
(defjava "Landroid/media/MediaExtractor;" "getCachedDuration" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long -1))))
(defjava "Landroid/media/MediaExtractor;" "hasCacheReachedEndOfStream" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/media/MediaExtractor;" "release" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/media/MediaFormat;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/MediaFormat.java")
(defjava-field "Landroid/media/MediaFormat;" "KEY_MIME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "mime"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_LANGUAGE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "language"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_SAMPLE_RATE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "sample-rate"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_CHANNEL_COUNT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "channel-count"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_WIDTH" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "width"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_HEIGHT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "height"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_MAX_WIDTH" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "max-width"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_MAX_HEIGHT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "max-height"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_MAX_INPUT_SIZE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "max-input-size"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_BIT_RATE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "bitrate"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_COLOR_FORMAT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "color-format"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_FRAME_RATE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "frame-rate"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_I_FRAME_INTERVAL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "i-frame-interval"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_DURATION" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "durationUs"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_IS_ADTS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "is-adts"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_AAC_PROFILE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "aac-profile"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_PROFILE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "profile"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_LEVEL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "level"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_ROTATION" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "rotation-degrees"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_PCM_ENCODING" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "pcm-encoding"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_CHANNEL_MASK" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "channel-mask"))
(defjava-field "Landroid/media/MediaFormat;" "KEY_TRACK_ID" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "track-id"))
(defjava-field "Landroid/media/MediaFormat;" "MIMETYPE_VIDEO_AVC" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "video/avc"))
(defjava-field "Landroid/media/MediaFormat;" "MIMETYPE_VIDEO_HEVC" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "video/hevc"))
(defjava-field "Landroid/media/MediaFormat;" "MIMETYPE_VIDEO_VP8" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "video/x-vnd.on2.vp8"))
(defjava-field "Landroid/media/MediaFormat;" "MIMETYPE_VIDEO_VP9" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "video/x-vnd.on2.vp9"))
(defjava-field "Landroid/media/MediaFormat;" "MIMETYPE_VIDEO_AV1" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "video/av01"))
(defjava-field "Landroid/media/MediaFormat;" "MIMETYPE_AUDIO_AAC" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "audio/mp4a-latm"))
(defjava-field "Landroid/media/MediaFormat;" "MIMETYPE_AUDIO_MPEG" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "audio/mpeg"))
(defjava-field "Landroid/media/MediaFormat;" "MIMETYPE_AUDIO_OPUS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "audio/opus"))
(defjava-field "Landroid/media/MediaFormat;" "MIMETYPE_AUDIO_VORBIS" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "audio/vorbis"))
(defjava-field "Landroid/media/MediaFormat;" "MIMETYPE_AUDIO_RAW" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "audio/raw"))
(defjava-field "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;" :type :jobject :access
  (:private :final))
(defjava "Landroid/media/MediaFormat;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/media/MediaFormat;" "<init>" "(Landroid/media/MediaFormat;)V" :ret :void :args
  ((other :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "putAll"
      "(Ljava/util/Map;)V"
      (dex-iget-object other "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;"))))
(defjava "Landroid/media/MediaFormat;" "createAudioFormat" "(Ljava/lang/String;II)Landroid/media/MediaFormat;"
  :ret :jobject
  :args ((mime :jstring) (sample-rate :jint) (channel-count :jint))
  :access (:public :static)
  (block method
    (let
      ((f (let ((%new-1 (dex-new-instance "Landroid/media/MediaFormat;"))) (dex-invoke-direct %new-1 "Landroid/media/MediaFormat;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual f "Landroid/media/MediaFormat;" "setString" "(Ljava/lang/String;Ljava/lang/String;)V"
        (dex-sget-object "Landroid/media/MediaFormat;" "KEY_MIME" "Ljava/lang/String;")
        mime)
      (dex-invoke-virtual f "Landroid/media/MediaFormat;" "setInteger" "(Ljava/lang/String;I)V"
        (dex-sget-object "Landroid/media/MediaFormat;" "KEY_SAMPLE_RATE" "Ljava/lang/String;")
        sample-rate)
      (dex-invoke-virtual f "Landroid/media/MediaFormat;" "setInteger" "(Ljava/lang/String;I)V"
        (dex-sget-object "Landroid/media/MediaFormat;" "KEY_CHANNEL_COUNT" "Ljava/lang/String;")
        channel-count)
      (return-from method f))))
(defjava "Landroid/media/MediaFormat;" "createVideoFormat" "(Ljava/lang/String;II)Landroid/media/MediaFormat;"
  :ret :jobject
  :args ((mime :jstring) (width :jint) (height :jint))
  :access (:public :static)
  (block method
    (let
      ((f (let ((%new-1 (dex-new-instance "Landroid/media/MediaFormat;"))) (dex-invoke-direct %new-1 "Landroid/media/MediaFormat;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual f "Landroid/media/MediaFormat;" "setString" "(Ljava/lang/String;Ljava/lang/String;)V"
        (dex-sget-object "Landroid/media/MediaFormat;" "KEY_MIME" "Ljava/lang/String;")
        mime)
      (dex-invoke-virtual f "Landroid/media/MediaFormat;" "setInteger" "(Ljava/lang/String;I)V"
        (dex-sget-object "Landroid/media/MediaFormat;" "KEY_WIDTH" "Ljava/lang/String;")
        width)
      (dex-invoke-virtual f "Landroid/media/MediaFormat;" "setInteger" "(Ljava/lang/String;I)V"
        (dex-sget-object "Landroid/media/MediaFormat;" "KEY_HEIGHT" "Ljava/lang/String;")
        height)
      (return-from method f))))
(defjava "Landroid/media/MediaFormat;" "containsKey" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "containsKey"
        "(Ljava/lang/Object;)Z"
        name))))
(defjava "Landroid/media/MediaFormat;" "getKeys" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "keySet"
        "()Ljava/util/Set;"))))
(defjava "Landroid/media/MediaFormat;" "removeKey" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "remove"
      "(Ljava/lang/Object;)Ljava/lang/Object;"
      name)))
(defjava "Landroid/media/MediaFormat;" "getInteger" "(Ljava/lang/String;)I" :ret :jint :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Integer;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
            "Ljava/util/HashMap;"
            "get"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            name))
        "Ljava/lang/Integer;"
        "intValue"
        "()I"))))
(defjava "Landroid/media/MediaFormat;" "getInteger" "(Ljava/lang/String;I)I" :ret :jint :args
  ((name :jstring) (default-value :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" name)))
      (return-from method
        (if
          (dex-if-nez v)
          (dex-invoke-virtual (dex-check-cast "Ljava/lang/Integer;" v) "Ljava/lang/Integer;" "intValue" "()I")
          default-value)))))
(defjava "Landroid/media/MediaFormat;" "getLong" "(Ljava/lang/String;)J" :ret :jlong :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Long;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
            "Ljava/util/HashMap;"
            "get"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            name))
        "Ljava/lang/Long;"
        "longValue"
        "()J"))))
(defjava "Landroid/media/MediaFormat;" "getLong" "(Ljava/lang/String;J)J" :ret :jlong :args
  ((name :jstring) (default-value :jlong))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" name)))
      (return-from method
        (if
          (dex-if-nez v)
          (dex-invoke-virtual (dex-check-cast "Ljava/lang/Long;" v) "Ljava/lang/Long;" "longValue" "()J")
          default-value)))))
(defjava "Landroid/media/MediaFormat;" "getFloat" "(Ljava/lang/String;)F" :ret :jfloat :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Float;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
            "Ljava/util/HashMap;"
            "get"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            name))
        "Ljava/lang/Float;"
        "floatValue"
        "()F"))))
(defjava "Landroid/media/MediaFormat;" "getFloat" "(Ljava/lang/String;F)F" :ret :jfloat :args
  ((name :jstring) (default-value :jfloat))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" name)))
      (return-from method
        (if
          (dex-if-nez v)
          (dex-invoke-virtual (dex-check-cast "Ljava/lang/Float;" v) "Ljava/lang/Float;" "floatValue" "()F")
          default-value)))))
(defjava "Landroid/media/MediaFormat;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
          "Ljava/util/HashMap;"
          "get"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          name)))))
(defjava "Landroid/media/MediaFormat;" "getString" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((name :jstring) (default-value :jstring))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" name)))
      (return-from method (if (dex-if-nez v) (dex-check-cast "Ljava/lang/String;" v) default-value)))))
(defjava "Landroid/media/MediaFormat;" "getByteBuffer" "(Ljava/lang/String;)Ljava/nio/ByteBuffer;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/nio/ByteBuffer;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
          "Ljava/util/HashMap;"
          "get"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          name)))))
(defjava "Landroid/media/MediaFormat;" "setInteger" "(Ljava/lang/String;I)V" :ret :void :args
  ((name :jstring) (value :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      name
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" value))))
(defjava "Landroid/media/MediaFormat;" "setLong" "(Ljava/lang/String;J)V" :ret :void :args
  ((name :jstring) (value :jlong))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      name
      (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" value))))
(defjava "Landroid/media/MediaFormat;" "setFloat" "(Ljava/lang/String;F)V" :ret :void :args
  ((name :jstring) (value :jfloat))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      name
      (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;" value))))
(defjava "Landroid/media/MediaFormat;" "setString" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((name :jstring) (value :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      name
      value)))
(defjava "Landroid/media/MediaFormat;" "setByteBuffer" "(Ljava/lang/String;Ljava/nio/ByteBuffer;)V" :ret :void
  :args ((name :jstring) (bytes :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      name
      bytes)))
(defjava "Landroid/media/MediaFormat;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/MediaFormat;" "map" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "toString"
        "()Ljava/lang/String;"))))
(defjava-class "Landroid/media/MediaMetadata;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/media/MediaMetadata.java")
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_TITLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.metadata.TITLE"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_ARTIST" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.ARTIST"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_DURATION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.DURATION"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_ALBUM" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.metadata.ALBUM"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_AUTHOR" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.AUTHOR"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_WRITER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.WRITER"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_COMPOSER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.COMPOSER"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_COMPILATION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.COMPILATION"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_DATE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.metadata.DATE"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_YEAR" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.metadata.YEAR"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_GENRE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.metadata.GENRE"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_TRACK_NUMBER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.TRACK_NUMBER"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_NUM_TRACKS" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.NUM_TRACKS"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_DISC_NUMBER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.DISC_NUMBER"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_ALBUM_ARTIST" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.ALBUM_ARTIST"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_ART" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.metadata.ART"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_ART_URI" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.ART_URI"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_ALBUM_ART" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.ALBUM_ART"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_ALBUM_ART_URI" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.ALBUM_ART_URI"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_USER_RATING" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.USER_RATING"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_RATING" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.RATING"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_DISPLAY_TITLE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.DISPLAY_TITLE"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_DISPLAY_SUBTITLE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.metadata.DISPLAY_SUBTITLE"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_DISPLAY_DESCRIPTION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.metadata.DISPLAY_DESCRIPTION"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_DISPLAY_ICON" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.DISPLAY_ICON"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_DISPLAY_ICON_URI" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.metadata.DISPLAY_ICON_URI"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_MEDIA_ID" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.MEDIA_ID"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_MEDIA_URI" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.metadata.MEDIA_URI"))
(defjava-field "Landroid/media/MediaMetadata;" "METADATA_KEY_BT_FOLDER_TYPE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.metadata.BT_FOLDER_TYPE"))
(defjava-field "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/MediaMetadata;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/media/MediaMetadata;" "<init>" "(Landroid/os/Bundle;)V" :ret :void :args
  ((bundle :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V" bundle)
        %new-1))))
(defjava "Landroid/media/MediaMetadata;" "containsKey" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "containsKey"
        "(Ljava/lang/String;)Z"
        key))))
(defjava "Landroid/media/MediaMetadata;" "getText" "(Ljava/lang/String;)Ljava/lang/CharSequence;" :ret :jobject
  :args ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "getCharSequence"
        "(Ljava/lang/String;)Ljava/lang/CharSequence;"
        key))))
(defjava "Landroid/media/MediaMetadata;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((key :jstring))
  :access (:public)
  (block method
    (let
      ((t% (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getText" "(Ljava/lang/String;)Ljava/lang/CharSequence;" key)))
      (return-from method
        (if
          (dex-if-nez t%)
          (dex-invoke-interface t% "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;")
          0)))))
(defjava "Landroid/media/MediaMetadata;" "getLong" "(Ljava/lang/String;)J" :ret :jlong :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "getLong"
        "(Ljava/lang/String;J)J"
        key
        (dex-int-to-long 0)))))
(defjava "Landroid/media/MediaMetadata;" "getRating" "(Ljava/lang/String;)Landroid/media/Rating;" :ret :jobject
  :args ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/media/Rating;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getParcelable"
          "(Ljava/lang/String;)Landroid/os/Parcelable;"
          key)))))
(defjava "Landroid/media/MediaMetadata;" "getBitmap" "(Ljava/lang/String;)Landroid/graphics/Bitmap;" :ret
  :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/graphics/Bitmap;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "getParcelable"
          "(Ljava/lang/String;)Landroid/os/Parcelable;"
          key)))))
(defjava "Landroid/media/MediaMetadata;" "size" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "size"
        "()I"))))
(defjava "Landroid/media/MediaMetadata;" "keySet" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "keySet"
        "()Ljava/util/Set;"))))
(defjava "Landroid/media/MediaMetadata;" "getDescription" "()Landroid/media/MediaDescription;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (let
      ((b (dex-invoke-virtual (let ((%new-1 (dex-new-instance "Landroid/media/MediaDescription$Builder;"))) (dex-invoke-direct %new-1 "Landroid/media/MediaDescription$Builder;" "<init>" "()V") %new-1) "Landroid/media/MediaDescription$Builder;" "setMediaId" "(Ljava/lang/String;)Landroid/media/MediaDescription$Builder;" (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_MEDIA_ID" "Ljava/lang/String;")))))
      (let
        ((title (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getText" "(Ljava/lang/String;)Ljava/lang/CharSequence;" (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_DISPLAY_TITLE" "Ljava/lang/String;"))))
        (if
          (dex-if-nez title)
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-invoke-virtual b "Landroid/media/MediaDescription$Builder;" "setTitle"
                "(Ljava/lang/CharSequence;)Landroid/media/MediaDescription$Builder;"
                title)
              "Landroid/media/MediaDescription$Builder;"
              "setSubtitle"
              "(Ljava/lang/CharSequence;)Landroid/media/MediaDescription$Builder;"
              (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getText"
                "(Ljava/lang/String;)Ljava/lang/CharSequence;"
                (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_DISPLAY_SUBTITLE"
                  "Ljava/lang/String;")))
            "Landroid/media/MediaDescription$Builder;"
            "setDescription"
            "(Ljava/lang/CharSequence;)Landroid/media/MediaDescription$Builder;"
            (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getText"
              "(Ljava/lang/String;)Ljava/lang/CharSequence;"
              (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_DISPLAY_DESCRIPTION"
                "Ljava/lang/String;")))
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-invoke-virtual b "Landroid/media/MediaDescription$Builder;" "setTitle"
                "(Ljava/lang/CharSequence;)Landroid/media/MediaDescription$Builder;"
                (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getText"
                  "(Ljava/lang/String;)Ljava/lang/CharSequence;"
                  (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_TITLE" "Ljava/lang/String;")))
              "Landroid/media/MediaDescription$Builder;"
              "setSubtitle"
              "(Ljava/lang/CharSequence;)Landroid/media/MediaDescription$Builder;"
              (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getText"
                "(Ljava/lang/String;)Ljava/lang/CharSequence;"
                (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_ARTIST" "Ljava/lang/String;")))
            "Landroid/media/MediaDescription$Builder;"
            "setDescription"
            "(Ljava/lang/CharSequence;)Landroid/media/MediaDescription$Builder;"
            (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getText"
              "(Ljava/lang/String;)Ljava/lang/CharSequence;"
              (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_ALBUM" "Ljava/lang/String;"))))
        (let
          ((icon (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getBitmap" "(Ljava/lang/String;)Landroid/graphics/Bitmap;" (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_DISPLAY_ICON" "Ljava/lang/String;"))))
          (when
            (dex-if-eqz icon)
            (setq icon
              (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getBitmap"
                "(Ljava/lang/String;)Landroid/graphics/Bitmap;"
                (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_ART" "Ljava/lang/String;"))))
          (when
            (dex-if-eqz icon)
            (setq icon
              (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getBitmap"
                "(Ljava/lang/String;)Landroid/graphics/Bitmap;"
                (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_ALBUM_ART" "Ljava/lang/String;"))))
          (let
            ((icon-uri (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_DISPLAY_ICON_URI" "Ljava/lang/String;"))))
            (when
              (dex-if-eqz icon-uri)
              (setq icon-uri
                (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getString"
                  "(Ljava/lang/String;)Ljava/lang/String;"
                  (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_ART_URI" "Ljava/lang/String;"))))
            (when
              (dex-if-eqz icon-uri)
              (setq icon-uri
                (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getString"
                  "(Ljava/lang/String;)Ljava/lang/String;"
                  (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_ALBUM_ART_URI"
                    "Ljava/lang/String;"))))
            (let
              ((media-uri (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/media/MediaMetadata;" "METADATA_KEY_MEDIA_URI" "Ljava/lang/String;"))))
              (return-from method
                (dex-invoke-virtual
                  (dex-invoke-virtual
                    (dex-invoke-virtual
                      (dex-invoke-virtual b "Landroid/media/MediaDescription$Builder;" "setIconBitmap"
                        "(Landroid/graphics/Bitmap;)Landroid/media/MediaDescription$Builder;"
                        icon)
                      "Landroid/media/MediaDescription$Builder;"
                      "setIconUri"
                      "(Landroid/net/Uri;)Landroid/media/MediaDescription$Builder;"
                      (if
                        (dex-if-nez icon-uri)
                        (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
                          icon-uri)
                        0))
                    "Landroid/media/MediaDescription$Builder;"
                    "setMediaUri"
                    "(Landroid/net/Uri;)Landroid/media/MediaDescription$Builder;"
                    (if
                      (dex-if-nez media-uri)
                      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
                        media-uri)
                      0))
                  "Landroid/media/MediaDescription$Builder;"
                  "build"
                  "()Landroid/media/MediaDescription;")))))))))
(defjava "Landroid/media/MediaMetadata;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((m 0))
    (block method
      (when
        (or
          (not
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/media/MediaMetadata;"))
                (progn (setq m (dex-check-cast "Landroid/media/MediaMetadata;" %object-1)) t))))
          (dex-if-ne
            (dex-invoke-virtual m "Landroid/media/MediaMetadata;" "size" "()I")
            (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "size" "()I")))
        (return-from method 0))
      (let
        ((%iterator-4 (dex-invoke-interface (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "keySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
          (k 0))
        (block break-2
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-2))
            (setq k (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-3
              (when
                (not
                  (dex-if-nez
                    (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;")
                        "Landroid/os/Bundle;"
                        "get"
                        "(Ljava/lang/String;)Ljava/lang/Object;"
                        k)
                      (dex-invoke-virtual
                        (dex-iget-object m "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;")
                        "Landroid/os/Bundle;"
                        "get"
                        "(Ljava/lang/String;)Ljava/lang/Object;"
                        k))))
                (return-from method 0))))))
      (return-from method 1))))
(defjava "Landroid/media/MediaMetadata;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-invoke-virtual this "Landroid/media/MediaMetadata;" "keySet" "()Ljava/util/Set;")
        "Ljava/util/Set;"
        "hashCode"
        "()I"))))
(defjava "Landroid/media/MediaMetadata;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaMetadata;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeBundle" "(Landroid/os/Bundle;)V"
      (dex-iget-object this "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;"))))
(defjava "Landroid/media/MediaMetadata;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/MediaMetadata;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/MediaMetadata$1;")))
        (dex-invoke-direct %new-1 "Landroid/media/MediaMetadata$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/MediaMetadata$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/media/MediaMetadata.java")
(defjava "Landroid/media/MediaMetadata$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/MediaMetadata$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/media/MediaMetadata;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/MediaMetadata;")))
        (dex-invoke-direct %new-1 "Landroid/media/MediaMetadata;" "<init>" "(Landroid/os/Bundle;)V"
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readBundle" "()Landroid/os/Bundle;"))
        %new-1))))
(defjava "Landroid/media/MediaMetadata$1;" "newArray" "(I)[Landroid/media/MediaMetadata;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/media/MediaMetadata;" size))))
(defjava-class "Landroid/media/MediaMetadata$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/media/MediaMetadata.java"
  :outer "Landroid/media/MediaMetadata;")
(defjava-field "Landroid/media/MediaMetadata$Builder;" "bundle" "Landroid/os/Bundle;" :type :jobject :access
  (:private :final))
(defjava "Landroid/media/MediaMetadata$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/MediaMetadata$Builder;" "bundle" "Landroid/os/Bundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/media/MediaMetadata$Builder;" "<init>" "(Landroid/media/MediaMetadata;)V" :ret :void :args
  ((source :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/MediaMetadata$Builder;" "bundle" "Landroid/os/Bundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V"
          (dex-iget-object source "Landroid/media/MediaMetadata;" "bundle" "Landroid/os/Bundle;"))
        %new-1))))
(defjava "Landroid/media/MediaMetadata$Builder;" "putText"
  "(Ljava/lang/String;Ljava/lang/CharSequence;)Landroid/media/MediaMetadata$Builder;"
  :ret :jobject
  :args ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadata$Builder;" "bundle" "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putCharSequence"
      "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
      key
      value)
    (return-from method this)))
(defjava "Landroid/media/MediaMetadata$Builder;" "putString"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/media/MediaMetadata$Builder;"
  :ret :jobject
  :args ((key :jstring) (value :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadata$Builder;" "bundle" "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putCharSequence"
      "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
      key
      value)
    (return-from method this)))
(defjava "Landroid/media/MediaMetadata$Builder;" "putLong"
  "(Ljava/lang/String;J)Landroid/media/MediaMetadata$Builder;"
  :ret :jobject
  :args ((key :jstring) (value :jlong))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadata$Builder;" "bundle" "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putLong"
      "(Ljava/lang/String;J)V"
      key
      value)
    (return-from method this)))
(defjava "Landroid/media/MediaMetadata$Builder;" "putRating"
  "(Ljava/lang/String;Landroid/media/Rating;)Landroid/media/MediaMetadata$Builder;"
  :ret :jobject
  :args ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadata$Builder;" "bundle" "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putParcelable"
      "(Ljava/lang/String;Landroid/os/Parcelable;)V"
      key
      value)
    (return-from method this)))
(defjava "Landroid/media/MediaMetadata$Builder;" "putBitmap"
  "(Ljava/lang/String;Landroid/graphics/Bitmap;)Landroid/media/MediaMetadata$Builder;"
  :ret :jobject
  :args ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadata$Builder;" "bundle" "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putParcelable"
      "(Ljava/lang/String;Landroid/os/Parcelable;)V"
      key
      value)
    (return-from method this)))
(defjava "Landroid/media/MediaMetadata$Builder;" "build" "()Landroid/media/MediaMetadata;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/MediaMetadata;")))
        (dex-invoke-direct %new-1 "Landroid/media/MediaMetadata;" "<init>" "(Landroid/os/Bundle;)V"
          (dex-iget-object this "Landroid/media/MediaMetadata$Builder;" "bundle" "Landroid/os/Bundle;"))
        %new-1))))
(defjava-class "Landroid/media/MediaMetadataEditor;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/media/MediaMetadataEditor.java")
(defjava-field "Landroid/media/MediaMetadataEditor;" "BITMAP_KEY_ARTWORK" "I" :type :jint :access
  (:public :static :final)
  :value 100)
(defjava-field "Landroid/media/MediaMetadataEditor;" "RATING_KEY_BY_OTHERS" "I" :type :jint :access
  (:public :static :final)
  :value 101)
(defjava-field "Landroid/media/MediaMetadataEditor;" "RATING_KEY_BY_USER" "I" :type :jint :access
  (:public :static :final)
  :value 268435457)
(defjava-field "Landroid/media/MediaMetadataEditor;" "mApplied" "Z" :type :jboolean :access (:protected))
(defjava-field "Landroid/media/MediaMetadataEditor;" "values" "Ljava/util/HashMap;" :type :jobject :access
  (:protected :final))
(defjava-field "Landroid/media/MediaMetadataEditor;" "editable" "Ljava/util/HashSet;" :type :jobject :access
  (:private :final))
(defjava "Landroid/media/MediaMetadataEditor;" "<init>" "()V" :ret :void :args
  ()
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/MediaMetadataEditor;" "values" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/media/MediaMetadataEditor;" "editable" "Ljava/util/HashSet;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/HashSet;")))
        (dex-invoke-direct %new-2 "Ljava/util/HashSet;" "<init>" "()V")
        %new-2))))
(defjava "Landroid/media/MediaMetadataEditor;" "check" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/media/MediaMetadataEditor;" "mApplied" "Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Can't edit a previously applied MediaMetadataEditor"))
          %new-1)))))
(defjava "Landroid/media/MediaMetadataEditor;" "clear" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-direct this "Landroid/media/MediaMetadataEditor;" "check" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "clear"
      "()V")))
(defjava "Landroid/media/MediaMetadataEditor;" "addEditableKey" "(I)V" :ret :void :args
  ((key :jint))
  :access (:public :synchronized)
  (block method
    (dex-invoke-direct this "Landroid/media/MediaMetadataEditor;" "check" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "editable" "Ljava/util/HashSet;")
      "Ljava/util/HashSet;"
      "add"
      "(Ljava/lang/Object;)Z"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" key))))
(defjava "Landroid/media/MediaMetadataEditor;" "removeEditableKeys" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-direct this "Landroid/media/MediaMetadataEditor;" "check" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "editable" "Ljava/util/HashSet;")
      "Ljava/util/HashSet;"
      "clear"
      "()V")))
(defjava "Landroid/media/MediaMetadataEditor;" "getEditableKeys" "()[I" :ret :jarray :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "editable" "Ljava/util/HashSet;")
            "Ljava/util/HashSet;"
            "isEmpty"
            "()Z"))
        0
        (dex-invoke-interface
          (dex-invoke-interface
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "editable" "Ljava/util/HashSet;")
              "Ljava/util/HashSet;"
              "stream"
              "()Ljava/util/stream/Stream;")
            "Ljava/util/stream/Stream;"
            "mapToInt"
            "(Ljava/util/function/ToIntFunction;)Ljava/util/stream/IntStream;"
            (dex-invoke-custom "Ljava/util/function/ToIntFunction;" "applyAsInt" "(Ljava/lang/Object;)I"
              (:invoke-virtual "Ljava/lang/Integer;" "intValue" "()I")))
          "Ljava/util/stream/IntStream;"
          "toArray"
          "()[I")))))
(defjava "Landroid/media/MediaMetadataEditor;" "putString"
  "(ILjava/lang/String;)Landroid/media/MediaMetadataEditor;"
  :ret :jobject
  :args ((key :jint) (value :jstring))
  :access (:public :synchronized)
  (block method
    (dex-invoke-direct this "Landroid/media/MediaMetadataEditor;" "check" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" key)
      value)
    (return-from method this)))
(defjava "Landroid/media/MediaMetadataEditor;" "putLong" "(IJ)Landroid/media/MediaMetadataEditor;" :ret
  :jobject :args
  ((key :jint) (value :jlong))
  :access (:public :synchronized)
  (block method
    (dex-invoke-direct this "Landroid/media/MediaMetadataEditor;" "check" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" key)
      (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" value))
    (return-from method this)))
(defjava "Landroid/media/MediaMetadataEditor;" "putBitmap"
  "(ILandroid/graphics/Bitmap;)Landroid/media/MediaMetadataEditor;"
  :ret :jobject
  :args ((key :jint) (bitmap :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-direct this "Landroid/media/MediaMetadataEditor;" "check" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" key)
      bitmap)
    (return-from method this)))
(defjava "Landroid/media/MediaMetadataEditor;" "putObject"
  "(ILjava/lang/Object;)Landroid/media/MediaMetadataEditor;"
  :ret :jobject
  :args ((key :jint) (value :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-direct this "Landroid/media/MediaMetadataEditor;" "check" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" key)
      value)
    (return-from method this)))
(defjava "Landroid/media/MediaMetadataEditor;" "getLong" "(IJ)J" :ret :jlong :args
  ((key :jint) (default-value :jlong))
  :access (:public :synchronized)
  (let
    ((l 0))
    (block method
      (let
        ((v (dex-invoke-virtual (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "values" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" key))))
        (return-from method
          (if
            (let
              ((%object-1 v))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Long;"))
                (progn (setq l (dex-check-cast "Ljava/lang/Long;" %object-1)) t)))
            (dex-invoke-virtual l "Ljava/lang/Long;" "longValue" "()J")
            default-value))))))
(defjava "Landroid/media/MediaMetadataEditor;" "getString" "(ILjava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((key :jint) (default-value :jstring))
  :access (:public :synchronized)
  (let
    ((s 0))
    (block method
      (let
        ((v (dex-invoke-virtual (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "values" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" key))))
        (return-from method
          (if
            (let
              ((%object-1 v))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/String;"))
                (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-1)) t)))
            s
            default-value))))))
(defjava "Landroid/media/MediaMetadataEditor;" "getBitmap"
  "(ILandroid/graphics/Bitmap;)Landroid/graphics/Bitmap;"
  :ret :jobject
  :args ((key :jint) (default-value :jobject))
  :access (:public :synchronized)
  (let
    ((b 0))
    (block method
      (let
        ((v (dex-invoke-virtual (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "values" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" key))))
        (return-from method
          (if
            (let
              ((%object-1 v))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/graphics/Bitmap;"))
                (progn (setq b (dex-check-cast "Landroid/graphics/Bitmap;" %object-1)) t)))
            b
            default-value))))))
(defjava "Landroid/media/MediaMetadataEditor;" "getObject" "(ILjava/lang/Object;)Ljava/lang/Object;" :ret
  :jobject :args
  ((key :jint) (default-value :jobject))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/MediaMetadataEditor;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "getOrDefault"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" key)
        default-value))))
(defjava "Landroid/media/MediaMetadataEditor;" "apply" "()V" :ret :void :args () :access (:public :abstract))
(defjava-class "Landroid/media/MediaMetadataRetriever;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/AutoCloseable;")
  :access (:public)
  :source "android/media/MediaMetadataRetriever.java")
(defjava-field "Landroid/media/MediaMetadataRetriever;" "METADATA_KEY_DURATION" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/media/MediaMetadataRetriever;" "METADATA_KEY_MIMETYPE" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/media/MediaMetadataRetriever;" "METADATA_KEY_VIDEO_WIDTH" "I" :type :jint :access
  (:public :static :final)
  :value 18)
(defjava-field "Landroid/media/MediaMetadataRetriever;" "METADATA_KEY_VIDEO_HEIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 19)
(defjava-field "Landroid/media/MediaMetadataRetriever;" "OPTION_PREVIOUS_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/MediaMetadataRetriever;" "OPTION_NEXT_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaMetadataRetriever;" "OPTION_CLOSEST_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/MediaMetadataRetriever;" "OPTION_CLOSEST" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava "Landroid/media/MediaMetadataRetriever;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/MediaMetadataRetriever;" "setDataSource" "(Ljava/lang/String;)V" :ret :void :args
  ((path :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaMetadataRetriever;" "setDataSource"
  "(Landroid/content/Context;Landroid/net/Uri;)V"
  :ret :void
  :args ((context :jobject) (uri :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaMetadataRetriever;" "setDataSource" "(Ljava/io/FileDescriptor;)V" :ret :void
  :args ((fd :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaMetadataRetriever;" "extractMetadata" "(I)Ljava/lang/String;" :ret :jstring :args
  ((key-code :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaMetadataRetriever;" "getFrameAtTime" "(J)Landroid/graphics/Bitmap;" :ret :jobject
  :args ((time-us :jlong))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaMetadataRetriever;" "getFrameAtTime" "(JI)Landroid/graphics/Bitmap;" :ret
  :jobject :args
  ((time-us :jlong) (option :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaMetadataRetriever;" "getFrameAtTime" "()Landroid/graphics/Bitmap;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaMetadataRetriever;" "getScaledFrameAtTime" "(JIII)Landroid/graphics/Bitmap;" :ret
  :jobject :args
  ((time-us :jlong) (option :jint) (dst-width :jint) (dst-height :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaMetadataRetriever;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaMetadataRetriever;" "release" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/media/MediaPlayer;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/media/MediaPlayer.java")
(defjava-field "Landroid/media/MediaPlayer;" "MEDIA_ERROR_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaPlayer;" "MEDIA_ERROR_SERVER_DIED" "I" :type :jint :access
  (:public :static :final)
  :value 100)
(defjava-field "Landroid/media/MediaPlayer;" "MEDIA_ERROR_IO" "I" :type :jint :access
  (:public :static :final)
  :value -1004)
(defjava-field "Landroid/media/MediaPlayer;" "MEDIA_ERROR_MALFORMED" "I" :type :jint :access
  (:public :static :final)
  :value -1007)
(defjava-field "Landroid/media/MediaPlayer;" "MEDIA_ERROR_UNSUPPORTED" "I" :type :jint :access
  (:public :static :final)
  :value -1010)
(defjava-field "Landroid/media/MediaPlayer;" "MEDIA_ERROR_TIMED_OUT" "I" :type :jint :access
  (:public :static :final)
  :value -110)
(defjava-field "Landroid/media/MediaPlayer;" "MEDIA_INFO_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaPlayer;" "MEDIA_INFO_VIDEO_RENDERING_START" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/MediaPlayer;" "MEDIA_INFO_BUFFERING_START" "I" :type :jint :access
  (:public :static :final)
  :value 701)
(defjava-field "Landroid/media/MediaPlayer;" "MEDIA_INFO_BUFFERING_END" "I" :type :jint :access
  (:public :static :final)
  :value 702)
(defjava-field "Landroid/media/MediaPlayer;" "SEEK_PREVIOUS_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/MediaPlayer;" "SEEK_NEXT_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaPlayer;" "SEEK_CLOSEST_SYNC" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/MediaPlayer;" "SEEK_CLOSEST" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/MediaPlayer;" "IDLE" "I" :type :jint :access
  (:private :static :final)
  :value 0)
(defjava-field "Landroid/media/MediaPlayer;" "INITIALIZED" "I" :type :jint :access
  (:private :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaPlayer;" "PREPARING" "I" :type :jint :access
  (:private :static :final)
  :value 2)
(defjava-field "Landroid/media/MediaPlayer;" "PREPARED" "I" :type :jint :access
  (:private :static :final)
  :value 3)
(defjava-field "Landroid/media/MediaPlayer;" "STARTED" "I" :type :jint :access
  (:private :static :final)
  :value 4)
(defjava-field "Landroid/media/MediaPlayer;" "PAUSED" "I" :type :jint :access
  (:private :static :final)
  :value 5)
(defjava-field "Landroid/media/MediaPlayer;" "COMPLETED" "I" :type :jint :access
  (:private :static :final)
  :value 6)
(defjava-field "Landroid/media/MediaPlayer;" "STOPPED" "I" :type :jint :access
  (:private :static :final)
  :value 7)
(defjava-field "Landroid/media/MediaPlayer;" "END" "I" :type :jint :access (:private :static :final) :value 8)
(defjava-field "Landroid/media/MediaPlayer;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/MediaPlayer;" "state" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "sessionId" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "looping" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "left" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "right" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "source" "Landroid/media/MediaPlayer$Source;" :type :jobject
  :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "voice" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "duration" "J" :type :jlong :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "onPrepared" "Landroid/media/MediaPlayer$OnPreparedListener;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "onCompletion" "Landroid/media/MediaPlayer$OnCompletionListener;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "onBuffering"
  "Landroid/media/MediaPlayer$OnBufferingUpdateListener;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "onSeek" "Landroid/media/MediaPlayer$OnSeekCompleteListener;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "onVideoSize"
  "Landroid/media/MediaPlayer$OnVideoSizeChangedListener;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/media/MediaPlayer;" "onError" "Landroid/media/MediaPlayer$OnErrorListener;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/media/MediaPlayer;" "onInfo" "Landroid/media/MediaPlayer$OnInfoListener;" :type
  :jobject :access
  (:private))
(defjava "Landroid/media/MediaPlayer;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
      (dex-sget "Landroid/media/MediaPlayer;" "IDLE" "I"))
    (dex-iput this "Landroid/media/MediaPlayer;" "sessionId" "I"
      (dex-invoke-static "Landroid/media/AudioTrack;" "newSessionId" "()I"))
    (dex-iput this "Landroid/media/MediaPlayer;" "left" "F" (dex-int-to-float 1))
    (dex-iput this "Landroid/media/MediaPlayer;" "right" "F" (dex-int-to-float 1))
    (let
      ((looper (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;")))
      (dex-iput-object this "Landroid/media/MediaPlayer;" "handler" "Landroid/os/Handler;"
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Handler;")))
          (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
            (if
              (dex-if-nez looper)
              looper
              (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;")))
          %new-1)))))
(defjava "Landroid/media/MediaPlayer;" "create"
  "(Landroid/content/Context;Landroid/net/Uri;)Landroid/media/MediaPlayer;"
  :ret :jobject
  :args ((context :jobject) (uri :jobject))
  :access (:public :static)
  (block method
    (let
      ((mp (let ((%new-1 (dex-new-instance "Landroid/media/MediaPlayer;"))) (dex-invoke-direct %new-1 "Landroid/media/MediaPlayer;" "<init>" "()V") %new-1)))
      (dex-try
        (progn
          (dex-invoke-virtual mp "Landroid/media/MediaPlayer;" "setDataSource"
            "(Landroid/content/Context;Landroid/net/Uri;)V"
            context
            uri)
          (dex-invoke-virtual mp "Landroid/media/MediaPlayer;" "prepare" "()V")
          (return-from method mp))
        (:catch ("Ljava/io/IOException;") e (return-from method 0))))))
(defjava "Landroid/media/MediaPlayer;" "create" "(Landroid/content/Context;I)Landroid/media/MediaPlayer;" :ret
  :jobject :args
  ((context :jobject) (resid :jint))
  :access (:public :static)
  (block method
    (let
      ((mp (let ((%new-1 (dex-new-instance "Landroid/media/MediaPlayer;"))) (dex-invoke-direct %new-1 "Landroid/media/MediaPlayer;" "<init>" "()V") %new-1)))
      (dex-invoke-direct mp "Landroid/media/MediaPlayer;" "source" "(Landroid/media/MediaPlayer$Source;)V"
        (dex-invoke-custom "Landroid/media/MediaPlayer$Source;" "read" "()[B"
          (:invoke-static "Landroid/media/MediaPlayer;" "lambda$create$0" "(Landroid/content/Context;I)[B")
          context
          resid))
      (dex-try
        (progn (dex-invoke-virtual mp "Landroid/media/MediaPlayer;" "prepare" "()V") (return-from method mp))
        (:catch ("Ljava/io/IOException;") e (return-from method 0))))))
(defjava "Landroid/media/MediaPlayer;" "source" "(Landroid/media/MediaPlayer$Source;)V" :ret :void :args
  ((s :jobject))
  :access (:private)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
        (dex-sget "Landroid/media/MediaPlayer;" "IDLE" "I"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "setDataSource called in state "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-iget this "Landroid/media/MediaPlayer;" "state" "I"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput-object this "Landroid/media/MediaPlayer;" "source" "Landroid/media/MediaPlayer$Source;" s)
    (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
      (dex-sget "Landroid/media/MediaPlayer;" "INITIALIZED" "I"))))
(defjava "Landroid/media/MediaPlayer;" "setDataSource" "(Landroid/content/Context;Landroid/net/Uri;)V" :ret
  :void :args
  ((context :jobject) (uri :jobject))
  :access (:public)
  (block method
    (let
      ((scheme (dex-invoke-virtual uri "Landroid/net/Uri;" "getScheme" "()Ljava/lang/String;")))
      (if
        (dex-if-nez
          (dex-invoke-virtual
            (dex-const-string "file")
            "Ljava/lang/String;"
            "equals"
            "(Ljava/lang/Object;)Z"
            scheme))
        (dex-invoke-virtual this "Landroid/media/MediaPlayer;" "setDataSource" "(Ljava/lang/String;)V"
          (dex-invoke-virtual uri "Landroid/net/Uri;" "getPath" "()Ljava/lang/String;"))
        (if
          (or
            (or
              (dex-if-eqz scheme)
              (dex-if-nez
                (dex-invoke-virtual scheme "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                  (dex-const-string "android.resource"))))
            (dex-if-nez
              (dex-invoke-virtual scheme "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                (dex-const-string "content"))))
          (dex-invoke-direct this "Landroid/media/MediaPlayer;" "source"
            "(Landroid/media/MediaPlayer$Source;)V"
            (dex-invoke-custom "Landroid/media/MediaPlayer$Source;" "read" "()[B"
              (:invoke-static "Landroid/media/MediaPlayer;" "lambda$setDataSource$1"
                "(Landroid/content/Context;Landroid/net/Uri;)[B")
              context
              uri))
          (dex-invoke-direct this "Landroid/media/MediaPlayer;" "source"
            "(Landroid/media/MediaPlayer$Source;)V"
            (dex-invoke-custom "Landroid/media/MediaPlayer$Source;" "read" "()[B"
              (:invoke-static "Landroid/media/MediaPlayer;" "lambda$setDataSource$2" "()[B"))))))))
(defjava "Landroid/media/MediaPlayer;" "setDataSource" "(Ljava/lang/String;)V" :ret :void :args
  ((path :jstring))
  :access (:public)
  (block method
    (let
      ((scheme (dex-invoke-virtual (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;" path) "Landroid/net/Uri;" "getScheme" "()Ljava/lang/String;")))
      (let
        ((drive (b2i (and (and (and (and (dex-if-gt (dex-invoke-virtual path "Ljava/lang/String;" "length" "()I") 2) (dex-if-ge (dex-or-int (dex-invoke-virtual path "Ljava/lang/String;" "charAt" "(I)C" 0) 32) 97)) (dex-if-le (dex-or-int (dex-invoke-virtual path "Ljava/lang/String;" "charAt" "(I)C" 0) 32) 122)) (dex-if-eq (dex-invoke-virtual path "Ljava/lang/String;" "charAt" "(I)C" 1) 58)) (or (dex-if-eq (dex-invoke-virtual path "Ljava/lang/String;" "charAt" "(I)C" 2) 92) (dex-if-eq (dex-invoke-virtual path "Ljava/lang/String;" "charAt" "(I)C" 2) 47))))))
        (if
          (or
            (or (dex-if-eqz scheme) (dex-if-nez drive))
            (dex-if-nez
              (dex-invoke-virtual scheme "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                (dex-const-string "file"))))
          (let
            ((file (if (or (dex-if-eqz scheme) (dex-if-nez drive)) path (dex-invoke-virtual (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;" path) "Landroid/net/Uri;" "getPath" "()Ljava/lang/String;"))))
            (dex-try-with
              ((in (let ((%new-1 (dex-new-instance "Ljava/io/FileInputStream;"))) (dex-invoke-direct %new-1 "Ljava/io/FileInputStream;" "<init>" "(Ljava/lang/String;)V" file) %new-1)))
              (dex-invoke-direct this "Landroid/media/MediaPlayer;" "source"
                "(Landroid/media/MediaPlayer$Source;)V"
                (dex-invoke-custom "Landroid/media/MediaPlayer$Source;" "read" "()[B"
                  (:invoke-static "Landroid/media/MediaPlayer;" "lambda$setDataSource$3"
                    "(Ljava/lang/String;)[B")
                  file))))
          (dex-invoke-direct this "Landroid/media/MediaPlayer;" "source"
            "(Landroid/media/MediaPlayer$Source;)V"
            (dex-invoke-custom "Landroid/media/MediaPlayer$Source;" "read" "()[B"
              (:invoke-static "Landroid/media/MediaPlayer;" "lambda$setDataSource$4" "()[B"))))))))
(defjava "Landroid/media/MediaPlayer;" "setDataSource" "(Ljava/io/FileDescriptor;)V" :ret :void :args
  ((fd :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/media/MediaPlayer;" "setDataSource" "(Ljava/io/FileDescriptor;JJ)V" fd
      (dex-int-to-long 0)
      (dex-int-to-long -1))))
(defjava "Landroid/media/MediaPlayer;" "setDataSource" "(Ljava/io/FileDescriptor;JJ)V" :ret :void :args
  ((fd :jobject) (offset :jlong) (length :jlong))
  :access (:public)
  (block method
    (let
      ((data (dex-invoke-static "Lsnx/android/media/Audio;" "read" "(Ljava/io/FileDescriptor;JJ)[B" fd offset length)))
      (dex-invoke-direct this "Landroid/media/MediaPlayer;" "source" "(Landroid/media/MediaPlayer$Source;)V"
        (dex-invoke-custom "Landroid/media/MediaPlayer$Source;" "read" "()[B"
          (:invoke-static "Landroid/media/MediaPlayer;" "lambda$setDataSource$5" "([B)[B")
          data)))))
(defjava "Landroid/media/MediaPlayer;" "setDataSource" "(Landroid/content/res/AssetFileDescriptor;)V" :ret
  :void :args
  ((afd :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/media/MediaPlayer;" "setDataSource" "(Ljava/io/FileDescriptor;JJ)V"
      (dex-invoke-virtual afd "Landroid/content/res/AssetFileDescriptor;" "getFileDescriptor"
        "()Ljava/io/FileDescriptor;")
      (dex-invoke-virtual afd "Landroid/content/res/AssetFileDescriptor;" "getStartOffset" "()J")
      (dex-invoke-virtual afd "Landroid/content/res/AssetFileDescriptor;" "getLength" "()J"))))
(defjava "Landroid/media/MediaPlayer;" "open" "()Z" :ret :jboolean :args
  ()
  :access (:private)
  (block method
    (dex-invoke-direct this "Landroid/media/MediaPlayer;" "close" "()V")
    (let
      ((data 0))
      (dex-try
        (setq data
          (if
            (dex-if-nez
              (dex-iget-object this "Landroid/media/MediaPlayer;" "source" "Landroid/media/MediaPlayer$Source;"))
            (dex-invoke-interface
              (dex-iget-object this "Landroid/media/MediaPlayer;" "source" "Landroid/media/MediaPlayer$Source;")
              "Landroid/media/MediaPlayer$Source;"
              "read"
              "()[B")
            (dex-new-array "[B" 0)))
        (:catch
          ("Ljava/io/IOException;")
          e
          (dex-invoke-static "Landroid/util/Log;" "w" "(Ljava/lang/String;Ljava/lang/String;)I"
            (dex-const-string "MediaPlayer")
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "cannot read the source: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                e)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          (return-from method 0)))
      (let
        ((length (let ((%array-2 (dex-new-array "[J" 1))) (dex-aput-wide %array-2 0 (dex-int-to-long -1)) %array-2)))
        (dex-iput this "Landroid/media/MediaPlayer;" "voice" "I"
          (if
            (dex-if-gtz (dex-array-length data))
            (dex-invoke-static "Lsnx/android/media/Audio;" "nativeOpen" "([B[J)I" data length)
            0))
        (dex-iput-wide this "Landroid/media/MediaPlayer;" "duration" "J"
          (if
            (dex-if-nez (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I"))
            (dex-aget-wide length 0)
            (dex-int-to-long 0)))
        (when
          (dex-if-nez (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I"))
          (progn
            (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(IIDD)V"
              (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")
              (dex-sget "Lsnx/android/media/Audio;" "VOLUME" "I")
              (dex-float-to-double (dex-iget this "Landroid/media/MediaPlayer;" "left" "F"))
              (dex-float-to-double (dex-iget this "Landroid/media/MediaPlayer;" "right" "F")))
            (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(IIDD)V"
              (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")
              (dex-sget "Lsnx/android/media/Audio;" "LOOPS" "I")
              (dex-int-to-double
                (if (dex-if-nez (dex-iget-boolean this "Landroid/media/MediaPlayer;" "looping" "Z")) -1 0))
              (dex-int-to-double 0))
            (let
              ((v (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")))
              (dex-invoke-static "Lsnx/android/media/Audio;" "watch" "(ILjava/lang/Runnable;)V" v
                (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
                  (:invoke-direct "Landroid/media/MediaPlayer;" "lambda$open$6" "(I)V")
                  this
                  v)))))
        (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
          (dex-sget "Landroid/media/MediaPlayer;" "PREPARED" "I"))
        (when
          (dex-if-nez
            (dex-iget-object this "Landroid/media/MediaPlayer;" "onVideoSize"
              "Landroid/media/MediaPlayer$OnVideoSizeChangedListener;"))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/media/MediaPlayer;" "handler" "Landroid/os/Handler;")
            "Landroid/os/Handler;"
            "post"
            "(Ljava/lang/Runnable;)Z"
            (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
              (:invoke-direct "Landroid/media/MediaPlayer;" "lambda$open$8" "()V")
              this)))
        (return-from method 1)))))
(defjava "Landroid/media/MediaPlayer;" "close" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when (dex-if-eqz (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")) (return-from method))
    (dex-invoke-static "Lsnx/android/media/Audio;" "unwatch" "(I)V"
      (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I"))
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(II)V"
      (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")
      (dex-sget "Lsnx/android/media/Audio;" "STOP" "I"))
    (dex-iput this "Landroid/media/MediaPlayer;" "voice" "I" 0)))
(defjava "Landroid/media/MediaPlayer;" "prepare" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (and
        (dex-if-ne
          (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
          (dex-sget "Landroid/media/MediaPlayer;" "INITIALIZED" "I"))
        (dex-if-ne
          (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
          (dex-sget "Landroid/media/MediaPlayer;" "STOPPED" "I")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "prepare called in state "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-iget this "Landroid/media/MediaPlayer;" "state" "I"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (when
      (not (dex-if-nez (dex-invoke-direct this "Landroid/media/MediaPlayer;" "open" "()Z")))
      (dex-throw
        (let
          ((%new-3 (dex-new-instance "Ljava/io/IOException;")))
          (dex-invoke-direct %new-3 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Prepare failed.: status=0x1"))
          %new-3)))))
(defjava "Landroid/media/MediaPlayer;" "prepareAsync" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (and
        (dex-if-ne
          (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
          (dex-sget "Landroid/media/MediaPlayer;" "INITIALIZED" "I"))
        (dex-if-ne
          (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
          (dex-sget "Landroid/media/MediaPlayer;" "STOPPED" "I")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "prepareAsync called in state "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-iget this "Landroid/media/MediaPlayer;" "state" "I"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
      (dex-sget "Landroid/media/MediaPlayer;" "PREPARING" "I"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaPlayer;" "handler" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "post"
      "(Ljava/lang/Runnable;)Z"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-direct "Landroid/media/MediaPlayer;" "lambda$prepareAsync$9" "()V")
        this))))
(defjava "Landroid/media/MediaPlayer;" "completed" "(I)V" :ret :void :args
  ((v :jint))
  :access (:private)
  (block method
    (when
      (or
        (or
          (dex-if-ne v (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
            (dex-sget "Landroid/media/MediaPlayer;" "STARTED" "I")))
        (dex-if-nez (dex-iget-boolean this "Landroid/media/MediaPlayer;" "looping" "Z")))
      (return-from method))
    (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
      (dex-sget "Landroid/media/MediaPlayer;" "COMPLETED" "I"))
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/media/MediaPlayer;" "onCompletion"
          "Landroid/media/MediaPlayer$OnCompletionListener;"))
      (dex-invoke-interface
        (dex-iget-object this "Landroid/media/MediaPlayer;" "onCompletion"
          "Landroid/media/MediaPlayer$OnCompletionListener;")
        "Landroid/media/MediaPlayer$OnCompletionListener;"
        "onCompletion"
        "(Landroid/media/MediaPlayer;)V"
        this))))
(defjava "Landroid/media/MediaPlayer;" "start" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (and
        (and
          (and
            (dex-if-ne
              (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
              (dex-sget "Landroid/media/MediaPlayer;" "PREPARED" "I"))
            (dex-if-ne
              (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
              (dex-sget "Landroid/media/MediaPlayer;" "STARTED" "I")))
          (dex-if-ne
            (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
            (dex-sget "Landroid/media/MediaPlayer;" "PAUSED" "I")))
        (dex-if-ne
          (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
          (dex-sget "Landroid/media/MediaPlayer;" "COMPLETED" "I")))
      (progn
        (dex-invoke-direct this "Landroid/media/MediaPlayer;" "error" "(II)V"
          (dex-sget "Landroid/media/MediaPlayer;" "MEDIA_ERROR_UNKNOWN" "I")
          -38)
        (return-from method)))
    (when
      (dex-if-eq
        (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
        (dex-sget "Landroid/media/MediaPlayer;" "COMPLETED" "I"))
      (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(IIDD)V"
        (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")
        (dex-sget "Lsnx/android/media/Audio;" "SEEK" "I")
        (dex-int-to-double 0)
        (dex-int-to-double 0)))
    (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
      (dex-sget "Landroid/media/MediaPlayer;" "STARTED" "I"))
    (if
      (dex-if-nez (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I"))
      (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(II)V"
        (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")
        (dex-sget "Lsnx/android/media/Audio;" "RESUME" "I"))
      (when
        (not (dex-if-nez (dex-iget-boolean this "Landroid/media/MediaPlayer;" "looping" "Z")))
        (let
          ((v (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/media/MediaPlayer;" "handler" "Landroid/os/Handler;")
            "Landroid/os/Handler;"
            "post"
            "(Ljava/lang/Runnable;)Z"
            (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
              (:invoke-direct "Landroid/media/MediaPlayer;" "lambda$start$10" "(I)V")
              this
              v)))))))
(defjava "Landroid/media/MediaPlayer;" "error" "(II)V" :ret :void :args
  ((what :jint) (extra :jint))
  :access (:private)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaPlayer;" "handler" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "post"
      "(Ljava/lang/Runnable;)Z"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-direct "Landroid/media/MediaPlayer;" "lambda$error$11" "(II)V")
        this
        what
        extra))))
(defjava "Landroid/media/MediaPlayer;" "pause" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
        (dex-sget "Landroid/media/MediaPlayer;" "STARTED" "I"))
      (return-from method))
    (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
      (dex-sget "Landroid/media/MediaPlayer;" "PAUSED" "I"))
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(II)V"
      (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")
      (dex-sget "Lsnx/android/media/Audio;" "PAUSE" "I"))))
(defjava "Landroid/media/MediaPlayer;" "stop" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (or
        (dex-if-lt
          (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
          (dex-sget "Landroid/media/MediaPlayer;" "PREPARED" "I"))
        (dex-if-gt
          (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
          (dex-sget "Landroid/media/MediaPlayer;" "STOPPED" "I")))
      (return-from method))
    (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
      (dex-sget "Landroid/media/MediaPlayer;" "STOPPED" "I"))
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(II)V"
      (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")
      (dex-sget "Lsnx/android/media/Audio;" "PAUSE" "I"))
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(IIDD)V"
      (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")
      (dex-sget "Lsnx/android/media/Audio;" "SEEK" "I")
      (dex-int-to-double 0)
      (dex-int-to-double 0))))
(defjava "Landroid/media/MediaPlayer;" "reset" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/media/MediaPlayer;" "close" "()V")
    (dex-iput-object this "Landroid/media/MediaPlayer;" "source" "Landroid/media/MediaPlayer$Source;" 0)
    (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
      (dex-sget "Landroid/media/MediaPlayer;" "IDLE" "I"))))
(defjava "Landroid/media/MediaPlayer;" "release" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/media/MediaPlayer;" "close" "()V")
    (dex-iput-object this "Landroid/media/MediaPlayer;" "source" "Landroid/media/MediaPlayer$Source;" 0)
    (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
      (dex-sget "Landroid/media/MediaPlayer;" "END" "I"))))
(defjava "Landroid/media/MediaPlayer;" "seekTo" "(I)V" :ret :void :args
  ((msec :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/media/MediaPlayer;" "seekTo" "(JI)V"
      (dex-int-to-long msec)
      (dex-sget "Landroid/media/MediaPlayer;" "SEEK_PREVIOUS_SYNC" "I"))))
(defjava "Landroid/media/MediaPlayer;" "seekTo" "(JI)V" :ret :void :args
  ((msec :jlong) (mode :jint))
  :access (:public)
  (block method
    (when
      (or
        (or
          (dex-if-lt
            (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
            (dex-sget "Landroid/media/MediaPlayer;" "PREPARED" "I"))
          (dex-if-eq
            (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
            (dex-sget "Landroid/media/MediaPlayer;" "STOPPED" "I")))
        (dex-if-eq
          (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
          (dex-sget "Landroid/media/MediaPlayer;" "END" "I")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "seekTo called in state "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-iget this "Landroid/media/MediaPlayer;" "state" "I"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(IIDD)V"
      (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")
      (dex-sget "Lsnx/android/media/Audio;" "SEEK" "I")
      (dex-long-to-double (dex-invoke-static "Ljava/lang/Math;" "max" "(JJ)J" (dex-int-to-long 0) msec))
      (dex-int-to-double 0))
    (when
      (dex-if-eq
        (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
        (dex-sget "Landroid/media/MediaPlayer;" "COMPLETED" "I"))
      (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
        (dex-sget "Landroid/media/MediaPlayer;" "PAUSED" "I")))
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/media/MediaPlayer;" "onSeek"
          "Landroid/media/MediaPlayer$OnSeekCompleteListener;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/MediaPlayer;" "handler" "Landroid/os/Handler;")
        "Landroid/os/Handler;"
        "post"
        "(Ljava/lang/Runnable;)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-direct "Landroid/media/MediaPlayer;" "lambda$seekTo$12" "()V")
          this)))))
(defjava "Landroid/media/MediaPlayer;" "isPlaying" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-eq
          (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
          (dex-sget "Landroid/media/MediaPlayer;" "STARTED" "I"))))))
(defjava "Landroid/media/MediaPlayer;" "getCurrentPosition" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (when
      (or
        (or
          (dex-if-eqz (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I"))
          (dex-if-lt
            (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
            (dex-sget "Landroid/media/MediaPlayer;" "PREPARED" "I")))
        (dex-if-eq
          (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
          (dex-sget "Landroid/media/MediaPlayer;" "END" "I")))
      (return-from method 0))
    (let
      ((ms (dex-invoke-static "Lsnx/android/media/Audio;" "nativePosition" "(I[Z)J" (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I") 0)))
      (return-from method
        (if
          (dex-if-ltz (dex-cmp-long ms (dex-int-to-long 0)))
          0
          (if
            (and
              (dex-if-gtz
                (dex-cmp-long
                  (dex-iget-wide this "Landroid/media/MediaPlayer;" "duration" "J")
                  (dex-int-to-long 0)))
              (dex-if-gtz (dex-cmp-long ms (dex-iget-wide this "Landroid/media/MediaPlayer;" "duration" "J"))))
            (dex-long-to-int (dex-iget-wide this "Landroid/media/MediaPlayer;" "duration" "J"))
            (dex-long-to-int ms)))))))
(defjava "Landroid/media/MediaPlayer;" "getDuration" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-ge
            (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
            (dex-sget "Landroid/media/MediaPlayer;" "PREPARED" "I"))
          (dex-if-le
            (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
            (dex-sget "Landroid/media/MediaPlayer;" "COMPLETED" "I")))
        (dex-long-to-int (dex-iget-wide this "Landroid/media/MediaPlayer;" "duration" "J"))
        -1))))
(defjava "Landroid/media/MediaPlayer;" "getVideoWidth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaPlayer;" "getVideoHeight" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/MediaPlayer;" "getAudioSessionId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/MediaPlayer;" "sessionId" "I"))))
(defjava "Landroid/media/MediaPlayer;" "setAudioSessionId" "(I)V" :ret :void :args
  ((session-id :jint))
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
        (dex-sget "Landroid/media/MediaPlayer;" "IDLE" "I"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "setAudioSessionId called in state "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-iget this "Landroid/media/MediaPlayer;" "state" "I"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput this "Landroid/media/MediaPlayer;" "sessionId" "I" session-id)))
(defjava "Landroid/media/MediaPlayer;" "isLooping" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/media/MediaPlayer;" "looping" "Z"))))
(defjava "Landroid/media/MediaPlayer;" "setLooping" "(Z)V" :ret :void :args
  ((looping :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/media/MediaPlayer;" "looping" "Z" looping)
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(IIDD)V"
      (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")
      (dex-sget "Lsnx/android/media/Audio;" "LOOPS" "I")
      (dex-int-to-double (if (dex-if-nez looping) -1 0))
      (dex-int-to-double 0))))
(defjava "Landroid/media/MediaPlayer;" "setVolume" "(FF)V" :ret :void :args
  ((left-volume :jfloat) (right-volume :jfloat))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/MediaPlayer;" "left" "F"
      (dex-invoke-static "Lsnx/android/media/Audio;" "volume" "(F)F" left-volume))
    (dex-iput this "Landroid/media/MediaPlayer;" "right" "F"
      (dex-invoke-static "Lsnx/android/media/Audio;" "volume" "(F)F" right-volume))
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(IIDD)V"
      (dex-iget this "Landroid/media/MediaPlayer;" "voice" "I")
      (dex-sget "Lsnx/android/media/Audio;" "VOLUME" "I")
      (dex-float-to-double (dex-iget this "Landroid/media/MediaPlayer;" "left" "F"))
      (dex-float-to-double (dex-iget this "Landroid/media/MediaPlayer;" "right" "F")))))
(defjava "Landroid/media/MediaPlayer;" "setAudioStreamType" "(I)V" :ret :void :args
  ((streamtype :jint))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaPlayer;" "setAudioAttributes" "(Landroid/media/AudioAttributes;)V" :ret :void
  :args ((attributes :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz attributes)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Cannot set AudioAttributes to null"))
          %new-1)))))
(defjava "Landroid/media/MediaPlayer;" "setDisplay" "(Landroid/view/SurfaceHolder;)V" :ret :void :args
  ((sh :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaPlayer;" "setSurface" "(Landroid/view/Surface;)V" :ret :void :args
  ((surface :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaPlayer;" "setScreenOnWhilePlaying" "(Z)V" :ret :void :args
  ((screen-on :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaPlayer;" "setWakeMode" "(Landroid/content/Context;I)V" :ret :void :args
  ((context :jobject) (mode :jint))
  :access (:public)
  (block method))
(defjava "Landroid/media/MediaPlayer;" "setOnPreparedListener"
  "(Landroid/media/MediaPlayer$OnPreparedListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaPlayer;" "onPrepared"
      "Landroid/media/MediaPlayer$OnPreparedListener;"
      listener)))
(defjava "Landroid/media/MediaPlayer;" "setOnCompletionListener"
  "(Landroid/media/MediaPlayer$OnCompletionListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaPlayer;" "onCompletion"
      "Landroid/media/MediaPlayer$OnCompletionListener;"
      listener)))
(defjava "Landroid/media/MediaPlayer;" "setOnBufferingUpdateListener"
  "(Landroid/media/MediaPlayer$OnBufferingUpdateListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaPlayer;" "onBuffering"
      "Landroid/media/MediaPlayer$OnBufferingUpdateListener;"
      listener)))
(defjava "Landroid/media/MediaPlayer;" "setOnSeekCompleteListener"
  "(Landroid/media/MediaPlayer$OnSeekCompleteListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaPlayer;" "onSeek"
      "Landroid/media/MediaPlayer$OnSeekCompleteListener;"
      listener)))
(defjava "Landroid/media/MediaPlayer;" "setOnVideoSizeChangedListener"
  "(Landroid/media/MediaPlayer$OnVideoSizeChangedListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaPlayer;" "onVideoSize"
      "Landroid/media/MediaPlayer$OnVideoSizeChangedListener;"
      listener)))
(defjava "Landroid/media/MediaPlayer;" "setOnErrorListener" "(Landroid/media/MediaPlayer$OnErrorListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaPlayer;" "onError" "Landroid/media/MediaPlayer$OnErrorListener;"
      listener)))
(defjava "Landroid/media/MediaPlayer;" "setOnInfoListener" "(Landroid/media/MediaPlayer$OnInfoListener;)V" :ret
  :void :args
  ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/MediaPlayer;" "onInfo" "Landroid/media/MediaPlayer$OnInfoListener;"
      listener)))
(defjava "Landroid/media/MediaPlayer;" "lambda$create$0" "(Landroid/content/Context;I)[B" :ret :jarray :args
  ((context :jobject) (resid :jint))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-static "Lsnx/android/media/Audio;" "read" "(Landroid/content/Context;I)[B" context resid))))
(defjava "Landroid/media/MediaPlayer;" "lambda$setDataSource$1"
  "(Landroid/content/Context;Landroid/net/Uri;)[B"
  :ret :jarray
  :args ((context :jobject) (uri :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-static "Lsnx/android/media/Audio;" "read" "(Landroid/content/Context;Landroid/net/Uri;)[B"
        context
        uri))))
(defjava "Landroid/media/MediaPlayer;" "lambda$setDataSource$2" "()[B" :ret :jarray :args
  ()
  :access (:private :static :synthetic)
  (block method (return-from method (dex-new-array "[B" 0))))
(defjava "Landroid/media/MediaPlayer;" "lambda$setDataSource$3" "(Ljava/lang/String;)[B" :ret :jarray :args
  ((file :jstring))
  :access (:private :static :synthetic)
  (block method
    (return-from method (dex-invoke-static "Lsnx/android/media/Audio;" "read" "(Ljava/lang/String;)[B" file))))
(defjava "Landroid/media/MediaPlayer;" "lambda$setDataSource$4" "()[B" :ret :jarray :args
  ()
  :access (:private :static :synthetic)
  (block method (return-from method (dex-new-array "[B" 0))))
(defjava "Landroid/media/MediaPlayer;" "lambda$setDataSource$5" "([B)[B" :ret :jarray :args
  ((data :jarray))
  :access (:private :static :synthetic)
  (block method (return-from method data)))
(defjava "Landroid/media/MediaPlayer;" "lambda$static$7" "(I)V" :ret :void :args
  ((v :jint))
  :access (:private :synthetic)
  (block method (dex-invoke-direct this "Landroid/media/MediaPlayer;" "completed" "(I)V" v)))
(defjava "Landroid/media/MediaPlayer;" "lambda$open$6" "(I)V" :ret :void :args
  ((v :jint))
  :access (:private :synthetic)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/MediaPlayer;" "handler" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "post"
      "(Ljava/lang/Runnable;)Z"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-direct "Landroid/media/MediaPlayer;" "lambda$static$7" "(I)V")
        this
        v))))
(defjava "Landroid/media/MediaPlayer;" "lambda$open$8" "()V" :ret :void :args
  ()
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/media/MediaPlayer;" "onVideoSize"
        "Landroid/media/MediaPlayer$OnVideoSizeChangedListener;")
      "Landroid/media/MediaPlayer$OnVideoSizeChangedListener;"
      "onVideoSizeChanged"
      "(Landroid/media/MediaPlayer;II)V"
      this
      0
      0)))
(defjava "Landroid/media/MediaPlayer;" "lambda$prepareAsync$9" "()V" :ret :void :args
  ()
  :access (:private :synthetic)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/media/MediaPlayer;" "state" "I")
        (dex-sget "Landroid/media/MediaPlayer;" "PREPARING" "I"))
      (return-from method))
    (when
      (not (dex-if-nez (dex-invoke-direct this "Landroid/media/MediaPlayer;" "open" "()Z")))
      (progn
        (dex-iput this "Landroid/media/MediaPlayer;" "state" "I"
          (dex-sget "Landroid/media/MediaPlayer;" "IDLE" "I"))
        (dex-invoke-direct this "Landroid/media/MediaPlayer;" "error" "(II)V"
          (dex-sget "Landroid/media/MediaPlayer;" "MEDIA_ERROR_UNKNOWN" "I")
          (dex-sget "Landroid/media/MediaPlayer;" "MEDIA_ERROR_IO" "I"))
        (return-from method)))
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/media/MediaPlayer;" "onBuffering"
          "Landroid/media/MediaPlayer$OnBufferingUpdateListener;"))
      (dex-invoke-interface
        (dex-iget-object this "Landroid/media/MediaPlayer;" "onBuffering"
          "Landroid/media/MediaPlayer$OnBufferingUpdateListener;")
        "Landroid/media/MediaPlayer$OnBufferingUpdateListener;"
        "onBufferingUpdate"
        "(Landroid/media/MediaPlayer;I)V"
        this
        100))
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/media/MediaPlayer;" "onPrepared"
          "Landroid/media/MediaPlayer$OnPreparedListener;"))
      (dex-invoke-interface
        (dex-iget-object this "Landroid/media/MediaPlayer;" "onPrepared"
          "Landroid/media/MediaPlayer$OnPreparedListener;")
        "Landroid/media/MediaPlayer$OnPreparedListener;"
        "onPrepared"
        "(Landroid/media/MediaPlayer;)V"
        this))))
(defjava "Landroid/media/MediaPlayer;" "lambda$start$10" "(I)V" :ret :void :args
  ((v :jint))
  :access (:private :synthetic)
  (block method (dex-invoke-direct this "Landroid/media/MediaPlayer;" "completed" "(I)V" v)))
(defjava "Landroid/media/MediaPlayer;" "lambda$error$11" "(II)V" :ret :void :args
  ((what :jint) (extra :jint))
  :access (:private :synthetic)
  (block method
    (let
      ((handled (b2i (and (dex-if-nez (dex-iget-object this "Landroid/media/MediaPlayer;" "onError" "Landroid/media/MediaPlayer$OnErrorListener;")) (dex-if-nez (dex-invoke-interface (dex-iget-object this "Landroid/media/MediaPlayer;" "onError" "Landroid/media/MediaPlayer$OnErrorListener;") "Landroid/media/MediaPlayer$OnErrorListener;" "onError" "(Landroid/media/MediaPlayer;II)Z" this what extra))))))
      (when
        (and
          (not (dex-if-nez handled))
          (dex-if-nez
            (dex-iget-object this "Landroid/media/MediaPlayer;" "onCompletion"
              "Landroid/media/MediaPlayer$OnCompletionListener;")))
        (dex-invoke-interface
          (dex-iget-object this "Landroid/media/MediaPlayer;" "onCompletion"
            "Landroid/media/MediaPlayer$OnCompletionListener;")
          "Landroid/media/MediaPlayer$OnCompletionListener;"
          "onCompletion"
          "(Landroid/media/MediaPlayer;)V"
          this)))))
(defjava "Landroid/media/MediaPlayer;" "lambda$seekTo$12" "()V" :ret :void :args
  ()
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/media/MediaPlayer;" "onSeek"
        "Landroid/media/MediaPlayer$OnSeekCompleteListener;")
      "Landroid/media/MediaPlayer$OnSeekCompleteListener;"
      "onSeekComplete"
      "(Landroid/media/MediaPlayer;)V"
      this)))
(defjava-class "Landroid/media/MediaPlayer$OnPreparedListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/media/MediaPlayer.java"
  :outer "Landroid/media/MediaPlayer;")
(defjava "Landroid/media/MediaPlayer$OnPreparedListener;" "onPrepared" "(Landroid/media/MediaPlayer;)V" :ret
  :void :args
  ((mp :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/media/MediaPlayer$OnCompletionListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/media/MediaPlayer.java"
  :outer "Landroid/media/MediaPlayer;")
(defjava "Landroid/media/MediaPlayer$OnCompletionListener;" "onCompletion" "(Landroid/media/MediaPlayer;)V"
  :ret :void
  :args ((mp :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/media/MediaPlayer$OnBufferingUpdateListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/media/MediaPlayer.java"
  :outer "Landroid/media/MediaPlayer;")
(defjava "Landroid/media/MediaPlayer$OnBufferingUpdateListener;" "onBufferingUpdate"
  "(Landroid/media/MediaPlayer;I)V"
  :ret :void
  :args ((mp :jobject) (percent :jint))
  :access (:public :abstract))
(defjava-class "Landroid/media/MediaPlayer$OnSeekCompleteListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/media/MediaPlayer.java"
  :outer "Landroid/media/MediaPlayer;")
(defjava "Landroid/media/MediaPlayer$OnSeekCompleteListener;" "onSeekComplete" "(Landroid/media/MediaPlayer;)V"
  :ret :void
  :args ((mp :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/media/MediaPlayer$OnVideoSizeChangedListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/media/MediaPlayer.java"
  :outer "Landroid/media/MediaPlayer;")
(defjava "Landroid/media/MediaPlayer$OnVideoSizeChangedListener;" "onVideoSizeChanged"
  "(Landroid/media/MediaPlayer;II)V"
  :ret :void
  :args ((mp :jobject) (width :jint) (height :jint))
  :access (:public :abstract))
(defjava-class "Landroid/media/MediaPlayer$OnErrorListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/media/MediaPlayer.java"
  :outer "Landroid/media/MediaPlayer;")
(defjava "Landroid/media/MediaPlayer$OnErrorListener;" "onError" "(Landroid/media/MediaPlayer;II)Z" :ret
  :jboolean :args
  ((mp :jobject) (what :jint) (extra :jint))
  :access (:public :abstract))
(defjava-class "Landroid/media/MediaPlayer$OnInfoListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/media/MediaPlayer.java"
  :outer "Landroid/media/MediaPlayer;")
(defjava "Landroid/media/MediaPlayer$OnInfoListener;" "onInfo" "(Landroid/media/MediaPlayer;II)Z" :ret
  :jboolean :args
  ((mp :jobject) (what :jint) (extra :jint))
  :access (:public :abstract))
(defjava-class "Landroid/media/MediaPlayer$Source;" :super "Ljava/lang/Object;" :access
  (:private :static :abstract :interface)
  :source "android/media/MediaPlayer.java"
  :outer "Landroid/media/MediaPlayer;")
(defjava "Landroid/media/MediaPlayer$Source;" "read" "()[B" :ret :jarray :args () :access (:public :abstract))
(defjava-class "Landroid/media/MediaRouter;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/media/MediaRouter.java")
(defjava-field "Landroid/media/MediaRouter;" "ROUTE_TYPE_LIVE_AUDIO" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaRouter;" "ROUTE_TYPE_LIVE_VIDEO" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/MediaRouter;" "ROUTE_TYPE_USER" "I" :type :jint :access
  (:public :static :final)
  :value 8388608)
(defjava-field "Landroid/media/MediaRouter;" "CALLBACK_FLAG_PERFORM_ACTIVE_SCAN" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/MediaRouter;" "CALLBACK_FLAG_UNFILTERED_EVENTS" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava "Landroid/media/MediaRouter;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/media/Rating;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/media/Rating.java")
(defjava-field "Landroid/media/Rating;" "RATING_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/Rating;" "RATING_HEART" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/Rating;" "RATING_THUMB_UP_DOWN" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/Rating;" "RATING_3_STARS" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/Rating;" "RATING_4_STARS" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/Rating;" "RATING_5_STARS" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/media/Rating;" "RATING_PERCENTAGE" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/media/Rating;" "RATING_NOT_RATED" "F" :type :jfloat :access
  (:private :static :final)
  :value (dex-const-float #xBF800000))
(defjava-field "Landroid/media/Rating;" "style" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/Rating;" "value" "F" :type :jfloat :access (:private :final))
(defjava-field "Landroid/media/Rating;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/media/Rating;" "<init>" "(IF)V" :ret :void :args
  ((style :jint) (value :jfloat))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/Rating;" "style" "I" style)
    (dex-iput this "Landroid/media/Rating;" "value" "F" value)))
(defjava "Landroid/media/Rating;" "newUnratedRating" "(I)Landroid/media/Rating;" :ret :jobject :args
  ((rating-style :jint))
  :access (:public :static)
  (block method
    (return-from method
      (if
        (and
          (dex-if-ge rating-style (dex-sget "Landroid/media/Rating;" "RATING_HEART" "I"))
          (dex-if-le rating-style (dex-sget "Landroid/media/Rating;" "RATING_PERCENTAGE" "I")))
        (let
          ((%new-1 (dex-new-instance "Landroid/media/Rating;")))
          (dex-invoke-direct %new-1 "Landroid/media/Rating;" "<init>" "(IF)V" rating-style
            (dex-sget "Landroid/media/Rating;" "RATING_NOT_RATED" "F"))
          %new-1)
        0))))
(defjava "Landroid/media/Rating;" "newHeartRating" "(Z)Landroid/media/Rating;" :ret :jobject :args
  ((has-heart :jboolean))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/Rating;")))
        (dex-invoke-direct %new-1 "Landroid/media/Rating;" "<init>" "(IF)V"
          (dex-sget "Landroid/media/Rating;" "RATING_HEART" "I")
          (if (dex-if-nez has-heart) (dex-const-float #x3F800000) (dex-const-float #x0)))
        %new-1))))
(defjava "Landroid/media/Rating;" "newThumbRating" "(Z)Landroid/media/Rating;" :ret :jobject :args
  ((thumb-is-up :jboolean))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/Rating;")))
        (dex-invoke-direct %new-1 "Landroid/media/Rating;" "<init>" "(IF)V"
          (dex-sget "Landroid/media/Rating;" "RATING_THUMB_UP_DOWN" "I")
          (if (dex-if-nez thumb-is-up) (dex-const-float #x3F800000) (dex-const-float #x0)))
        %new-1))))
(defjava "Landroid/media/Rating;" "newStarRating" "(IF)Landroid/media/Rating;" :ret :jobject :args
  ((star-rating-style :jint) (star-rating :jfloat))
  :access (:public :static)
  (block method
    (let
      ((max (block switch-1 (let ((%switch-2 star-rating-style)) (tagbody (dex-sparse-switch %switch-2 ((3) case-3) ((4) case-4) ((5) case-5) (:default case-6)) case-3 (return-from switch-1 (dex-const-float #x40400000)) case-4 (return-from switch-1 (dex-const-float #x40800000)) case-5 (return-from switch-1 (dex-const-float #x40A00000)) case-6 (return-from switch-1 (dex-neg-float (dex-const-float #x3F800000))))))))
      (when
        (or
          (or
            (dex-if-ltz (dex-cmpg-float max (dex-int-to-float 0)))
            (dex-if-ltz (dex-cmpg-float star-rating (dex-int-to-float 0))))
          (dex-if-gtz (dex-cmpl-float star-rating max)))
        (return-from method 0))
      (return-from method
        (let
          ((%new-7 (dex-new-instance "Landroid/media/Rating;")))
          (dex-invoke-direct %new-7 "Landroid/media/Rating;" "<init>" "(IF)V" star-rating-style star-rating)
          %new-7)))))
(defjava "Landroid/media/Rating;" "newPercentageRating" "(F)Landroid/media/Rating;" :ret :jobject :args
  ((percent :jfloat))
  :access (:public :static)
  (block method
    (return-from method
      (if
        (or
          (dex-if-ltz (dex-cmpg-float percent (dex-const-float #x0)))
          (dex-if-gtz (dex-cmpl-float percent (dex-const-float #x42C80000))))
        0
        (let
          ((%new-1 (dex-new-instance "Landroid/media/Rating;")))
          (dex-invoke-direct %new-1 "Landroid/media/Rating;" "<init>" "(IF)V"
            (dex-sget "Landroid/media/Rating;" "RATING_PERCENTAGE" "I")
            percent)
          %new-1)))))
(defjava "Landroid/media/Rating;" "isRated" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-gez
          (dex-cmpl-float (dex-iget this "Landroid/media/Rating;" "value" "F") (dex-const-float #x0)))))))
(defjava "Landroid/media/Rating;" "getRatingStyle" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/Rating;" "style" "I"))))
(defjava "Landroid/media/Rating;" "hasHeart" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-eq
            (dex-iget this "Landroid/media/Rating;" "style" "I")
            (dex-sget "Landroid/media/Rating;" "RATING_HEART" "I"))
          (dex-if-eqz
            (dex-cmpl-float (dex-iget this "Landroid/media/Rating;" "value" "F") (dex-const-float #x3F800000))))))))
(defjava "Landroid/media/Rating;" "isThumbUp" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-eq
            (dex-iget this "Landroid/media/Rating;" "style" "I")
            (dex-sget "Landroid/media/Rating;" "RATING_THUMB_UP_DOWN" "I"))
          (dex-if-eqz
            (dex-cmpl-float (dex-iget this "Landroid/media/Rating;" "value" "F") (dex-const-float #x3F800000))))))))
(defjava "Landroid/media/Rating;" "getStarRating" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (or
            (or
              (dex-if-eq
                (dex-iget this "Landroid/media/Rating;" "style" "I")
                (dex-sget "Landroid/media/Rating;" "RATING_3_STARS" "I"))
              (dex-if-eq
                (dex-iget this "Landroid/media/Rating;" "style" "I")
                (dex-sget "Landroid/media/Rating;" "RATING_4_STARS" "I")))
            (dex-if-eq
              (dex-iget this "Landroid/media/Rating;" "style" "I")
              (dex-sget "Landroid/media/Rating;" "RATING_5_STARS" "I")))
          (dex-if-nez (dex-invoke-virtual this "Landroid/media/Rating;" "isRated" "()Z")))
        (dex-iget this "Landroid/media/Rating;" "value" "F")
        (dex-neg-float (dex-const-float #x3F800000))))))
(defjava "Landroid/media/Rating;" "getPercentRating" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-eq
            (dex-iget this "Landroid/media/Rating;" "style" "I")
            (dex-sget "Landroid/media/Rating;" "RATING_PERCENTAGE" "I"))
          (dex-if-nez (dex-invoke-virtual this "Landroid/media/Rating;" "isRated" "()Z")))
        (dex-iget this "Landroid/media/Rating;" "value" "F")
        (dex-neg-float (dex-const-float #x3F800000))))))
(defjava "Landroid/media/Rating;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "Rating:style="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/media/Rating;" "style" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " rating="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-ltz
              (dex-cmpg-float (dex-iget this "Landroid/media/Rating;" "value" "F") (dex-const-float #x0)))
            (dex-const-string "unrated")
            (dex-invoke-static "Ljava/lang/String;" "valueOf" "(F)Ljava/lang/String;"
              (dex-iget this "Landroid/media/Rating;" "value" "F"))))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/media/Rating;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/Rating;" "style" "I"))))
(defjava "Landroid/media/Rating;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/media/Rating;" "style" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeFloat" "(F)V"
      (dex-iget this "Landroid/media/Rating;" "value" "F"))))
(defjava "Landroid/media/Rating;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/Rating;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/Rating$1;")))
        (dex-invoke-direct %new-1 "Landroid/media/Rating$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/Rating$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/media/Rating.java")
(defjava "Landroid/media/Rating$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/Rating$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/media/Rating;" :ret
  :jobject :args
  ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/Rating;")))
        (dex-invoke-direct %new-1 "Landroid/media/Rating;" "<init>" "(IF)V"
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I")
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readFloat" "()F"))
        %new-1))))
(defjava "Landroid/media/Rating$1;" "newArray" "(I)[Landroid/media/Rating;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/media/Rating;" size))))
(defjava-class "Landroid/media/RemoteControlClient;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/media/RemoteControlClient.java")
(defjava-field "Landroid/media/RemoteControlClient;" "PLAYSTATE_STOPPED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/RemoteControlClient;" "PLAYSTATE_PAUSED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/RemoteControlClient;" "PLAYSTATE_PLAYING" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/RemoteControlClient;" "PLAYSTATE_FAST_FORWARDING" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/RemoteControlClient;" "PLAYSTATE_REWINDING" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/media/RemoteControlClient;" "PLAYSTATE_SKIPPING_FORWARDS" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/media/RemoteControlClient;" "PLAYSTATE_SKIPPING_BACKWARDS" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/media/RemoteControlClient;" "PLAYSTATE_BUFFERING" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/RemoteControlClient;" "PLAYSTATE_ERROR" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/media/RemoteControlClient;" "FLAG_KEY_MEDIA_PREVIOUS" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/RemoteControlClient;" "FLAG_KEY_MEDIA_REWIND" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/RemoteControlClient;" "FLAG_KEY_MEDIA_PLAY" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/RemoteControlClient;" "FLAG_KEY_MEDIA_PLAY_PAUSE" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/RemoteControlClient;" "FLAG_KEY_MEDIA_PAUSE" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/media/RemoteControlClient;" "FLAG_KEY_MEDIA_STOP" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/media/RemoteControlClient;" "FLAG_KEY_MEDIA_FAST_FORWARD" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/media/RemoteControlClient;" "FLAG_KEY_MEDIA_NEXT" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/media/RemoteControlClient;" "FLAG_KEY_MEDIA_POSITION_UPDATE" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/media/RemoteControlClient;" "FLAG_KEY_MEDIA_RATING" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/media/RemoteControlClient;" "mediaButtonIntent" "Landroid/app/PendingIntent;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/media/RemoteControlClient;" "playbackState" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/RemoteControlClient;" "transportControlFlags" "I" :type :jint :access
  (:private))
(defjava-field "Landroid/media/RemoteControlClient;" "playbackPosition" "J" :type :jlong :access (:private))
(defjava-field "Landroid/media/RemoteControlClient;" "playbackSpeed" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/media/RemoteControlClient;" "metadataListener"
  "Landroid/media/RemoteControlClient$OnMetadataUpdateListener;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/media/RemoteControlClient;" "positionListener"
  "Landroid/media/RemoteControlClient$OnPlaybackPositionUpdateListener;"
  :type :jobject
  :access (:private))
(defjava "Landroid/media/RemoteControlClient;" "<init>" "(Landroid/app/PendingIntent;)V" :ret :void :args
  ((media-button-intent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/RemoteControlClient;" "playbackState" "I"
      (dex-sget "Landroid/media/RemoteControlClient;" "PLAYSTATE_STOPPED" "I"))
    (dex-iput this "Landroid/media/RemoteControlClient;" "playbackSpeed" "F" (dex-const-float #x3F800000))
    (dex-iput-object this "Landroid/media/RemoteControlClient;" "mediaButtonIntent"
      "Landroid/app/PendingIntent;"
      media-button-intent)))
(defjava "Landroid/media/RemoteControlClient;" "<init>" "(Landroid/app/PendingIntent;Landroid/os/Looper;)V"
  :ret :void
  :args ((media-button-intent :jobject) (looper :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/media/RemoteControlClient;" "<init>" "(Landroid/app/PendingIntent;)V"
      media-button-intent)))
(defjava "Landroid/media/RemoteControlClient;" "getMediaButtonIntent" "()Landroid/app/PendingIntent;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/RemoteControlClient;" "mediaButtonIntent"
        "Landroid/app/PendingIntent;"))))
(defjava "Landroid/media/RemoteControlClient;" "editMetadata"
  "(Z)Landroid/media/RemoteControlClient$MetadataEditor;"
  :ret :jobject
  :args ((start-empty :jboolean))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/RemoteControlClient$MetadataEditor;")))
        (dex-invoke-direct %new-1 "Landroid/media/RemoteControlClient$MetadataEditor;" "<init>"
          "(Landroid/media/RemoteControlClient;)V"
          this)
        %new-1))))
(defjava "Landroid/media/RemoteControlClient;" "setPlaybackState" "(I)V" :ret :void :args
  ((state :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/media/RemoteControlClient;" "setPlaybackState" "(IJF)V" state
      (dex-int-to-long -1)
      (dex-const-float #x3F800000))))
(defjava "Landroid/media/RemoteControlClient;" "setPlaybackState" "(IJF)V" :ret :void :args
  ((state :jint) (time-in-ms :jlong) (playback-speed :jfloat))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/RemoteControlClient;" "playbackState" "I" state)
    (dex-iput-wide this "Landroid/media/RemoteControlClient;" "playbackPosition" "J" time-in-ms)
    (dex-iput this "Landroid/media/RemoteControlClient;" "playbackSpeed" "F" playback-speed)))
(defjava "Landroid/media/RemoteControlClient;" "setTransportControlFlags" "(I)V" :ret :void :args
  ((transport-control-flags :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/RemoteControlClient;" "transportControlFlags" "I" transport-control-flags)))
(defjava "Landroid/media/RemoteControlClient;" "setMetadataUpdateListener"
  "(Landroid/media/RemoteControlClient$OnMetadataUpdateListener;)V"
  :ret :void
  :args ((l :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/RemoteControlClient;" "metadataListener"
      "Landroid/media/RemoteControlClient$OnMetadataUpdateListener;"
      l)))
(defjava "Landroid/media/RemoteControlClient;" "setPlaybackPositionUpdateListener"
  "(Landroid/media/RemoteControlClient$OnPlaybackPositionUpdateListener;)V"
  :ret :void
  :args ((l :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/RemoteControlClient;" "positionListener"
      "Landroid/media/RemoteControlClient$OnPlaybackPositionUpdateListener;"
      l)))
(defjava "Landroid/media/RemoteControlClient;" "setOnGetPlaybackPositionListener"
  "(Landroid/media/RemoteControlClient$OnGetPlaybackPositionListener;)V"
  :ret :void
  :args ((l :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/media/RemoteControlClient$OnMetadataUpdateListener;" :super "Ljava/lang/Object;"
  :access (:public :static :abstract :interface)
  :source "android/media/RemoteControlClient.java"
  :outer "Landroid/media/RemoteControlClient;")
(defjava "Landroid/media/RemoteControlClient$OnMetadataUpdateListener;" "onMetadataUpdate"
  "(ILjava/lang/Object;)V"
  :ret :void
  :args ((key :jint) (new-value :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/media/RemoteControlClient$OnPlaybackPositionUpdateListener;" :super
  "Ljava/lang/Object;"
  :access (:public :static :abstract :interface)
  :source "android/media/RemoteControlClient.java"
  :outer "Landroid/media/RemoteControlClient;")
(defjava "Landroid/media/RemoteControlClient$OnPlaybackPositionUpdateListener;" "onPlaybackPositionUpdate"
  "(J)V"
  :ret :void
  :args ((new-position-ms :jlong))
  :access (:public :abstract))
(defjava-class "Landroid/media/RemoteControlClient$OnGetPlaybackPositionListener;" :super "Ljava/lang/Object;"
  :access (:public :static :abstract :interface)
  :source "android/media/RemoteControlClient.java"
  :outer "Landroid/media/RemoteControlClient;")
(defjava "Landroid/media/RemoteControlClient$OnGetPlaybackPositionListener;" "onGetPlaybackPosition" "()J" :ret
  :jlong :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/media/RemoteControlClient$MetadataEditor;" :super
  "Landroid/media/MediaMetadataEditor;"
  :access (:public)
  :source "android/media/RemoteControlClient.java"
  :outer "Landroid/media/RemoteControlClient;")
(defjava-field "Landroid/media/RemoteControlClient$MetadataEditor;" "this$0"
  "Landroid/media/RemoteControlClient;"
  :type :jobject
  :access (:final :synthetic))
(defjava-field "Landroid/media/RemoteControlClient$MetadataEditor;" "BITMAP_KEY_ARTWORK" "I" :type :jint
  :access (:public :static :final)
  :value 100)
(defjava "Landroid/media/RemoteControlClient$MetadataEditor;" "<init>" "(Landroid/media/RemoteControlClient;)V"
  :ret :void
  :args ((%outer :jobject))
  :access (:private :constructor)
  (block method
    (dex-iput-object this "Landroid/media/RemoteControlClient$MetadataEditor;" "this$0"
      "Landroid/media/RemoteControlClient;"
      %outer)
    (dex-invoke-direct this "Landroid/media/MediaMetadataEditor;" "<init>" "()V")))
(defjava "Landroid/media/RemoteControlClient$MetadataEditor;" "putString"
  "(ILjava/lang/String;)Landroid/media/RemoteControlClient$MetadataEditor;"
  :ret :jobject
  :args ((key :jint) (value :jstring))
  :access (:public :synchronized)
  (block method
    (dex-invoke-super this "Landroid/media/MediaMetadataEditor;" "putString"
      "(ILjava/lang/String;)Landroid/media/MediaMetadataEditor;"
      key
      value)
    (return-from method this)))
(defjava "Landroid/media/RemoteControlClient$MetadataEditor;" "putLong"
  "(IJ)Landroid/media/RemoteControlClient$MetadataEditor;"
  :ret :jobject
  :args ((key :jint) (value :jlong))
  :access (:public :synchronized)
  (block method
    (dex-invoke-super this "Landroid/media/MediaMetadataEditor;" "putLong"
      "(IJ)Landroid/media/MediaMetadataEditor;"
      key
      value)
    (return-from method this)))
(defjava "Landroid/media/RemoteControlClient$MetadataEditor;" "putBitmap"
  "(ILandroid/graphics/Bitmap;)Landroid/media/RemoteControlClient$MetadataEditor;"
  :ret :jobject
  :args ((key :jint) (bitmap :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-super this "Landroid/media/MediaMetadataEditor;" "putBitmap"
      "(ILandroid/graphics/Bitmap;)Landroid/media/MediaMetadataEditor;"
      key
      bitmap)
    (return-from method this)))
(defjava "Landroid/media/RemoteControlClient$MetadataEditor;" "putObject"
  "(ILjava/lang/Object;)Landroid/media/RemoteControlClient$MetadataEditor;"
  :ret :jobject
  :args ((key :jint) (object :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-super this "Landroid/media/MediaMetadataEditor;" "putObject"
      "(ILjava/lang/Object;)Landroid/media/MediaMetadataEditor;"
      key
      object)
    (return-from method this)))
(defjava "Landroid/media/RemoteControlClient$MetadataEditor;" "clear" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method (dex-invoke-super this "Landroid/media/MediaMetadataEditor;" "clear" "()V")))
(defjava "Landroid/media/RemoteControlClient$MetadataEditor;" "apply" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method (dex-iput-boolean this "Landroid/media/MediaMetadataEditor;" "mApplied" "Z" 1)))
(defjava-class "Landroid/media/RingtoneManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/media/RingtoneManager.java")
(defjava-field "Landroid/media/RingtoneManager;" "TYPE_RINGTONE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/RingtoneManager;" "TYPE_NOTIFICATION" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/RingtoneManager;" "TYPE_ALARM" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/RingtoneManager;" "TYPE_ALL" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/media/RingtoneManager;" "ACTION_RINGTONE_PICKER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.action.RINGTONE_PICKER"))
(defjava-field "Landroid/media/RingtoneManager;" "EXTRA_RINGTONE_TYPE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.extra.ringtone.TYPE"))
(defjava-field "Landroid/media/RingtoneManager;" "EXTRA_RINGTONE_PICKED_URI" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.extra.ringtone.PICKED_URI"))
(defjava "Landroid/media/RingtoneManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/RingtoneManager;" "getDefaultUri" "(I)Landroid/net/Uri;" :ret :jobject :args
  ((type :jint))
  :access (:public :static)
  (block method
    (return-from method
      (block switch-1
        (let
          ((%switch-2 (dex-and-int type (dex-sget "Landroid/media/RingtoneManager;" "TYPE_ALL" "I"))))
          (tagbody
            (dex-sparse-switch %switch-2 ((1) case-3) ((2) case-4) ((4) case-5) (:default case-6))
            case-3
            (return-from switch-1
              (dex-sget-object "Landroid/provider/Settings$System;" "DEFAULT_RINGTONE_URI" "Landroid/net/Uri;"))
            case-4
            (return-from switch-1
              (dex-sget-object "Landroid/provider/Settings$System;" "DEFAULT_NOTIFICATION_URI"
                "Landroid/net/Uri;"))
            case-5
            (return-from switch-1
              (dex-sget-object "Landroid/provider/Settings$System;" "DEFAULT_ALARM_ALERT_URI"
                "Landroid/net/Uri;"))
            case-6
            (return-from switch-1 0)))))))
(defjava "Landroid/media/RingtoneManager;" "getDefaultType" "(Landroid/net/Uri;)I" :ret :jint :args
  ((default-ringtone-uri :jobject))
  :access (:public :static)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-sget-object "Landroid/provider/Settings$System;" "DEFAULT_RINGTONE_URI" "Landroid/net/Uri;")
          "Landroid/net/Uri;"
          "equals"
          "(Ljava/lang/Object;)Z"
          default-ringtone-uri))
      (return-from method (dex-sget "Landroid/media/RingtoneManager;" "TYPE_RINGTONE" "I")))
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-sget-object "Landroid/provider/Settings$System;" "DEFAULT_NOTIFICATION_URI" "Landroid/net/Uri;")
          "Landroid/net/Uri;"
          "equals"
          "(Ljava/lang/Object;)Z"
          default-ringtone-uri))
      (return-from method (dex-sget "Landroid/media/RingtoneManager;" "TYPE_NOTIFICATION" "I")))
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-sget-object "Landroid/provider/Settings$System;" "DEFAULT_ALARM_ALERT_URI" "Landroid/net/Uri;")
          "Landroid/net/Uri;"
          "equals"
          "(Ljava/lang/Object;)Z"
          default-ringtone-uri))
      (return-from method (dex-sget "Landroid/media/RingtoneManager;" "TYPE_ALARM" "I")))
    (return-from method -1)))
(defjava "Landroid/media/RingtoneManager;" "isDefault" "(Landroid/net/Uri;)Z" :ret :jboolean :args
  ((ringtone-uri :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-ne
          (dex-invoke-static "Landroid/media/RingtoneManager;" "getDefaultType" "(Landroid/net/Uri;)I"
            ringtone-uri)
          -1)))))
(defjava-class "Landroid/media/SoundPool;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/media/SoundPool.java")
(defjava-field "Landroid/media/SoundPool;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/SoundPool;" "maxStreams" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/SoundPool;" "loader" "Ljava/util/concurrent/ExecutorService;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/media/SoundPool;" "sounds" "Ljava/util/HashMap;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/SoundPool;" "streams" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/SoundPool;" "autoPaused" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/SoundPool;" "listener" "Landroid/media/SoundPool$OnLoadCompleteListener;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/media/SoundPool;" "nextSample" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/SoundPool;" "released" "Z" :type :jboolean :access (:private))
(defjava "Landroid/media/SoundPool;" "<init>" "(III)V" :ret :void :args
  ((max-streams :jint) (stream-type :jint) (src-quality :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/media/SoundPool;" "<init>" "(ILandroid/media/AudioAttributes;)V"
      max-streams
      (dex-invoke-virtual
        (let
          ((%new-1 (dex-new-instance "Landroid/media/AudioAttributes$Builder;")))
          (dex-invoke-direct %new-1 "Landroid/media/AudioAttributes$Builder;" "<init>" "()V")
          %new-1)
        "Landroid/media/AudioAttributes$Builder;"
        "build"
        "()Landroid/media/AudioAttributes;"))))
(defjava "Landroid/media/SoundPool;" "<init>" "(ILandroid/media/AudioAttributes;)V" :ret :void :args
  ((max-streams :jint) (attributes :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/SoundPool;" "loader" "Ljava/util/concurrent/ExecutorService;"
      (dex-invoke-static "Ljava/util/concurrent/Executors;" "newSingleThreadExecutor"
        "(Ljava/util/concurrent/ThreadFactory;)Ljava/util/concurrent/ExecutorService;"
        (dex-invoke-custom "Ljava/util/concurrent/ThreadFactory;" "newThread"
          "(Ljava/lang/Runnable;)Ljava/lang/Thread;"
          (:invoke-static "Landroid/media/SoundPool;" "lambda$new$0" "(Ljava/lang/Runnable;)Ljava/lang/Thread;"))))
    (dex-iput-object this "Landroid/media/SoundPool;" "sounds" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/media/SoundPool;" "streams" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/media/SoundPool;" "autoPaused" "Ljava/util/ArrayList;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))
    (dex-iput this "Landroid/media/SoundPool;" "nextSample" "I" 1)
    (dex-iput this "Landroid/media/SoundPool;" "maxStreams" "I" max-streams)
    (let
      ((looper (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;")))
      (dex-iput-object this "Landroid/media/SoundPool;" "handler" "Landroid/os/Handler;"
        (let
          ((%new-4 (dex-new-instance "Landroid/os/Handler;")))
          (dex-invoke-direct %new-4 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
            (if
              (dex-if-nez looper)
              looper
              (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;")))
          %new-4)))))
(defjava "Landroid/media/SoundPool;" "setOnLoadCompleteListener"
  "(Landroid/media/SoundPool$OnLoadCompleteListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/SoundPool;" "listener"
      "Landroid/media/SoundPool$OnLoadCompleteListener;"
      listener)))
(defjava "Landroid/media/SoundPool;" "load" "(Landroid/media/SoundPool$Source;)I" :ret :jint :args
  ((source :jobject))
  :access (:private :synchronized)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/media/SoundPool;" "released" "Z"))
      (return-from method 0))
    (let
      ((id (let* ((%old-1 (dex-iget this "Landroid/media/SoundPool;" "nextSample" "I")) (%new-2 (dex-add-int %old-1 1))) (dex-iput this "Landroid/media/SoundPool;" "nextSample" "I" %new-2) %old-1)))
      (dex-invoke-interface
        (dex-iget-object this "Landroid/media/SoundPool;" "loader" "Ljava/util/concurrent/ExecutorService;")
        "Ljava/util/concurrent/ExecutorService;"
        "execute"
        "(Ljava/lang/Runnable;)V"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-direct "Landroid/media/SoundPool;" "lambda$load$1" "(Landroid/media/SoundPool$Source;I)V")
          this
          source
          id))
      (return-from method id))))
(defjava "Landroid/media/SoundPool;" "load" "(Ljava/lang/String;I)I" :ret :jint :args
  ((path :jstring) (priority :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/media/SoundPool;" "load" "(Landroid/media/SoundPool$Source;)I"
        (dex-invoke-custom "Landroid/media/SoundPool$Source;" "read" "()[B"
          (:invoke-static "Landroid/media/SoundPool;" "lambda$load$3" "(Ljava/lang/String;)[B")
          path)))))
(defjava "Landroid/media/SoundPool;" "load" "(Landroid/content/Context;II)I" :ret :jint :args
  ((context :jobject) (res-id :jint) (priority :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/media/SoundPool;" "load" "(Landroid/media/SoundPool$Source;)I"
        (dex-invoke-custom "Landroid/media/SoundPool$Source;" "read" "()[B"
          (:invoke-static "Landroid/media/SoundPool;" "lambda$load$4" "(Landroid/content/Context;I)[B")
          context
          res-id)))))
(defjava "Landroid/media/SoundPool;" "load" "(Landroid/content/res/AssetFileDescriptor;I)I" :ret :jint :args
  ((afd :jobject) (priority :jint))
  :access (:public)
  (block method
    (when (dex-if-eqz afd) (return-from method 0))
    (let
      ((fd (dex-invoke-virtual afd "Landroid/content/res/AssetFileDescriptor;" "getFileDescriptor" "()Ljava/io/FileDescriptor;")))
      (let
        ((offset (dex-invoke-virtual afd "Landroid/content/res/AssetFileDescriptor;" "getStartOffset" "()J")))
        (let
          ((length (dex-invoke-virtual afd "Landroid/content/res/AssetFileDescriptor;" "getLength" "()J")))
          (let
            ((data 0))
            (dex-try
              (setq data
                (dex-invoke-static "Lsnx/android/media/Audio;" "read" "(Ljava/io/FileDescriptor;JJ)[B" fd
                  offset
                  length))
              (:catch ("Ljava/io/IOException;") e (setq data (dex-new-array "[B" 0))))
            (let
              ((bytes data))
              (return-from method
                (dex-invoke-direct this "Landroid/media/SoundPool;" "load"
                  "(Landroid/media/SoundPool$Source;)I"
                  (dex-invoke-custom "Landroid/media/SoundPool$Source;" "read" "()[B"
                    (:invoke-static "Landroid/media/SoundPool;" "lambda$load$5" "([B)[B")
                    bytes))))))))))
(defjava "Landroid/media/SoundPool;" "load" "(Ljava/io/FileDescriptor;JJI)I" :ret :jint :args
  ((fd :jobject) (offset :jlong) (length :jlong) (priority :jint))
  :access (:public)
  (block method
    (let
      ((data 0))
      (dex-try
        (setq data
          (dex-invoke-static "Lsnx/android/media/Audio;" "read" "(Ljava/io/FileDescriptor;JJ)[B" fd offset
            length))
        (:catch ("Ljava/io/IOException;") e (setq data (dex-new-array "[B" 0))))
      (let
        ((bytes data))
        (return-from method
          (dex-invoke-direct this "Landroid/media/SoundPool;" "load" "(Landroid/media/SoundPool$Source;)I"
            (dex-invoke-custom "Landroid/media/SoundPool$Source;" "read" "()[B"
              (:invoke-static "Landroid/media/SoundPool;" "lambda$load$6" "([B)[B")
              bytes)))))))
(defjava "Landroid/media/SoundPool;" "unload" "(I)Z" :ret :jboolean :args
  ((sound-id :jint))
  :access (:public :synchronized)
  (block method
    (let
      ((sound (dex-check-cast "Ljava/lang/Long;" (dex-invoke-virtual (dex-iget-object this "Landroid/media/SoundPool;" "sounds" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "remove" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" sound-id)))))
      (when (dex-if-eqz sound) (return-from method 0))
      (dex-invoke-static "Lsnx/android/media/Audio;" "nativeUnload" "(J)V"
        (dex-invoke-virtual sound "Ljava/lang/Long;" "longValue" "()J"))
      (return-from method 1))))
(defjava "Landroid/media/SoundPool;" "play" "(IFFIIF)I" :ret :jint :args
  ((sound-id :jint) (left-volume :jfloat) (right-volume :jfloat) (priority :jint) (loop :jint) (rate :jfloat))
  :access (:public :synchronized)
  (block method
    (let
      ((sound (if (dex-if-nez (dex-iget-boolean this "Landroid/media/SoundPool;" "released" "Z")) 0 (dex-check-cast "Ljava/lang/Long;" (dex-invoke-virtual (dex-iget-object this "Landroid/media/SoundPool;" "sounds" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" sound-id))))))
      (when (dex-if-eqz sound) (return-from method 0))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/SoundPool;" "streams" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "removeIf"
        "(Ljava/util/function/Predicate;)Z"
        (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
          (:invoke-static "Landroid/media/SoundPool;" "lambda$play$7" "(Ljava/lang/Integer;)Z")))
      (block break-1
        (loop
          (unless
            (dex-if-ge
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/media/SoundPool;" "streams" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "size"
                "()I")
              (dex-iget this "Landroid/media/SoundPool;" "maxStreams" "I"))
            (return-from break-1))
          (block continue-2
            (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(II)V"
              (dex-invoke-virtual
                (dex-check-cast "Ljava/lang/Integer;"
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/media/SoundPool;" "streams" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "remove"
                    "(I)Ljava/lang/Object;"
                    0))
                "Ljava/lang/Integer;"
                "intValue"
                "()I")
              (dex-sget "Lsnx/android/media/Audio;" "STOP" "I")))))
      (let
        ((r (if (dex-if-ltz (dex-cmpg-float rate (dex-const-float #x3F000000))) (dex-const-float #x3F000000) (if (dex-if-gtz (dex-cmpl-float rate (dex-const-float #x40000000))) (dex-const-float #x40000000) rate))))
        (let
          ((stream (dex-invoke-static "Lsnx/android/media/Audio;" "nativePlay" "(JFFIF)I" (dex-invoke-virtual sound "Ljava/lang/Long;" "longValue" "()J") (dex-invoke-static "Lsnx/android/media/Audio;" "volume" "(F)F" left-volume) (dex-invoke-static "Lsnx/android/media/Audio;" "volume" "(F)F" right-volume) loop r)))
          (when
            (dex-if-nez stream)
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/media/SoundPool;" "streams" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "add"
              "(Ljava/lang/Object;)Z"
              (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" stream)))
          (return-from method stream))))))
(defjava "Landroid/media/SoundPool;" "pause" "(I)V" :ret :void :args
  ((stream-id :jint))
  :access (:public)
  (block method
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(II)V" stream-id
      (dex-sget "Lsnx/android/media/Audio;" "PAUSE" "I"))))
(defjava "Landroid/media/SoundPool;" "resume" "(I)V" :ret :void :args
  ((stream-id :jint))
  :access (:public)
  (block method
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(II)V" stream-id
      (dex-sget "Lsnx/android/media/Audio;" "RESUME" "I"))))
(defjava "Landroid/media/SoundPool;" "autoPause" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/media/SoundPool;" "streams" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (s 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq s (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (when
              (dex-if-gez
                (dex-cmp-long
                  (dex-invoke-static "Lsnx/android/media/Audio;" "nativePosition" "(I[Z)J" s 0)
                  (dex-int-to-long 0)))
              (progn
                (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(II)V" s
                  (dex-sget "Lsnx/android/media/Audio;" "PAUSE" "I"))
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/media/SoundPool;" "autoPaused" "Ljava/util/ArrayList;")
                  "Ljava/util/ArrayList;"
                  "add"
                  "(Ljava/lang/Object;)Z"
                  (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" s))))))))))
(defjava "Landroid/media/SoundPool;" "autoResume" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/media/SoundPool;" "autoPaused" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (s 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq s (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(II)V" s
              (dex-sget "Lsnx/android/media/Audio;" "RESUME" "I"))))))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/SoundPool;" "autoPaused" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")))
(defjava "Landroid/media/SoundPool;" "stop" "(I)V" :ret :void :args
  ((stream-id :jint))
  :access (:public :synchronized)
  (block method
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(II)V" stream-id
      (dex-sget "Lsnx/android/media/Audio;" "STOP" "I"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/SoundPool;" "streams" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" stream-id))))
(defjava "Landroid/media/SoundPool;" "setVolume" "(IFF)V" :ret :void :args
  ((stream-id :jint) (left-volume :jfloat) (right-volume :jfloat))
  :access (:public)
  (block method
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(IIDD)V" stream-id
      (dex-sget "Lsnx/android/media/Audio;" "VOLUME" "I")
      (dex-float-to-double (dex-invoke-static "Lsnx/android/media/Audio;" "volume" "(F)F" left-volume))
      (dex-float-to-double (dex-invoke-static "Lsnx/android/media/Audio;" "volume" "(F)F" right-volume)))))
(defjava "Landroid/media/SoundPool;" "setPriority" "(II)V" :ret :void :args
  ((stream-id :jint) (priority :jint))
  :access (:public)
  (block method))
(defjava "Landroid/media/SoundPool;" "setLoop" "(II)V" :ret :void :args
  ((stream-id :jint) (loop :jint))
  :access (:public)
  (block method
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(IIDD)V" stream-id
      (dex-sget "Lsnx/android/media/Audio;" "LOOPS" "I")
      (dex-int-to-double loop)
      (dex-int-to-double 0))))
(defjava "Landroid/media/SoundPool;" "setRate" "(IF)V" :ret :void :args
  ((stream-id :jint) (rate :jfloat))
  :access (:public)
  (block method
    (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(IIDD)V" stream-id
      (dex-sget "Lsnx/android/media/Audio;" "RATE" "I")
      (dex-float-to-double
        (if
          (dex-if-ltz (dex-cmpg-float rate (dex-const-float #x3F000000)))
          (dex-const-float #x3F000000)
          (if
            (dex-if-gtz (dex-cmpl-float rate (dex-const-float #x40000000)))
            (dex-const-float #x40000000)
            rate)))
      (dex-int-to-double 0))))
(defjava "Landroid/media/SoundPool;" "release" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-iput-boolean this "Landroid/media/SoundPool;" "released" "Z" 1)
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/media/SoundPool;" "streams" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (s 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq s (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-static "Lsnx/android/media/Audio;" "set" "(II)V" s
              (dex-sget "Lsnx/android/media/Audio;" "STOP" "I"))))))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/SoundPool;" "streams" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")
    (let
      ((%iterator-6 (dex-invoke-interface (dex-invoke-virtual (dex-iget-object this "Landroid/media/SoundPool;" "sounds" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "values" "()Ljava/util/Collection;") "Ljava/util/Collection;" "iterator" "()Ljava/util/Iterator;"))
        (sound 0))
      (block break-4
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-4))
          (setq sound (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-5 (dex-invoke-static "Lsnx/android/media/Audio;" "nativeUnload" "(J)V" sound)))))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/SoundPool;" "sounds" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "clear"
      "()V")
    (dex-invoke-interface
      (dex-iget-object this "Landroid/media/SoundPool;" "loader" "Ljava/util/concurrent/ExecutorService;")
      "Ljava/util/concurrent/ExecutorService;"
      "shutdown"
      "()V")))
(defjava "Landroid/media/SoundPool;" "lambda$new$0" "(Ljava/lang/Runnable;)Ljava/lang/Thread;" :ret :jobject
  :args ((r :jobject))
  :access (:private :static :synthetic)
  (block method
    (let
      ((t% (let ((%new-1 (dex-new-instance "Ljava/lang/Thread;"))) (dex-invoke-direct %new-1 "Ljava/lang/Thread;" "<init>" "(Ljava/lang/Runnable;Ljava/lang/String;)V" r (dex-const-string "SoundPool")) %new-1)))
      (dex-invoke-virtual t% "Ljava/lang/Thread;" "setDaemon" "(Z)V" 1)
      (return-from method t%))))
(defjava "Landroid/media/SoundPool;" "lambda$static$2" "(II)V" :ret :void :args
  ((id :jint) (status :jint))
  :access (:private :synthetic)
  (block method
    (let
      ((l (dex-iget-object this "Landroid/media/SoundPool;" "listener" "Landroid/media/SoundPool$OnLoadCompleteListener;")))
      (when
        (and
          (dex-if-nez l)
          (not (dex-if-nez (dex-iget-boolean this "Landroid/media/SoundPool;" "released" "Z"))))
        (dex-invoke-interface l "Landroid/media/SoundPool$OnLoadCompleteListener;" "onLoadComplete"
          "(Landroid/media/SoundPool;II)V"
          this
          id
          status)))))
(defjava "Landroid/media/SoundPool;" "lambda$load$1" "(Landroid/media/SoundPool$Source;I)V" :ret :void :args
  ((source :jobject) (id :jint))
  :access (:private :synthetic)
  (block method
    (let
      ((sound (dex-int-to-long 0)))
      (dex-try
        (setq sound
          (dex-invoke-static "Lsnx/android/media/Audio;" "nativeLoad" "([B)J"
            (dex-invoke-interface source "Landroid/media/SoundPool$Source;" "read" "()[B")))
        (:catch
          ("Ljava/io/IOException;" "Ljava/lang/RuntimeException;")
          e
          (dex-invoke-static "Landroid/util/Log;" "w" "(Ljava/lang/String;Ljava/lang/String;)I"
            (dex-const-string "SoundPool")
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "cannot load sound "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                id)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ": "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                e)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
      (let
        ((status (if (dex-if-nez (dex-cmp-long sound (dex-int-to-long 0))) 0 1)))
        (let
          ((%monitor-2 this))
          (dex-monitor-enter %monitor-2)
          (unwind-protect
            (if
              (or
                (dex-if-nez (dex-iget-boolean this "Landroid/media/SoundPool;" "released" "Z"))
                (dex-if-eqz (dex-cmp-long sound (dex-int-to-long 0))))
              (when
                (dex-if-nez (dex-cmp-long sound (dex-int-to-long 0)))
                (dex-invoke-static "Lsnx/android/media/Audio;" "nativeUnload" "(J)V" sound))
              (dex-check-cast "Ljava/lang/Long;"
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/media/SoundPool;" "sounds" "Ljava/util/HashMap;")
                  "Ljava/util/HashMap;"
                  "put"
                  "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                  (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" id)
                  (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" sound))))
            (dex-monitor-exit %monitor-2)))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/media/SoundPool;" "handler" "Landroid/os/Handler;")
          "Landroid/os/Handler;"
          "post"
          "(Ljava/lang/Runnable;)Z"
          (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
            (:invoke-direct "Landroid/media/SoundPool;" "lambda$static$2" "(II)V")
            this
            id
            status))))))
(defjava "Landroid/media/SoundPool;" "lambda$load$3" "(Ljava/lang/String;)[B" :ret :jarray :args
  ((path :jstring))
  :access (:private :static :synthetic)
  (block method
    (return-from method (dex-invoke-static "Lsnx/android/media/Audio;" "read" "(Ljava/lang/String;)[B" path))))
(defjava "Landroid/media/SoundPool;" "lambda$load$4" "(Landroid/content/Context;I)[B" :ret :jarray :args
  ((context :jobject) (res-id :jint))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-static "Lsnx/android/media/Audio;" "read" "(Landroid/content/Context;I)[B" context res-id))))
(defjava "Landroid/media/SoundPool;" "lambda$load$5" "([B)[B" :ret :jarray :args
  ((bytes :jarray))
  :access (:private :static :synthetic)
  (block method (return-from method bytes)))
(defjava "Landroid/media/SoundPool;" "lambda$load$6" "([B)[B" :ret :jarray :args
  ((bytes :jarray))
  :access (:private :static :synthetic)
  (block method (return-from method bytes)))
(defjava "Landroid/media/SoundPool;" "lambda$play$7" "(Ljava/lang/Integer;)Z" :ret :jboolean :args
  ((s :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (b2i
        (dex-if-ltz
          (dex-cmp-long
            (dex-invoke-static "Lsnx/android/media/Audio;" "nativePosition" "(I[Z)J"
              (dex-invoke-virtual s "Ljava/lang/Integer;" "intValue" "()I")
              0)
            (dex-int-to-long 0)))))))
(defjava-class "Landroid/media/SoundPool$OnLoadCompleteListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/media/SoundPool.java"
  :outer "Landroid/media/SoundPool;")
(defjava "Landroid/media/SoundPool$OnLoadCompleteListener;" "onLoadComplete" "(Landroid/media/SoundPool;II)V"
  :ret :void
  :args ((sound-pool :jobject) (sample-id :jint) (status :jint))
  :access (:public :abstract))
(defjava-class "Landroid/media/SoundPool$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/media/SoundPool.java"
  :outer "Landroid/media/SoundPool;")
(defjava-field "Landroid/media/SoundPool$Builder;" "maxStreams" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/SoundPool$Builder;" "attributes" "Landroid/media/AudioAttributes;" :type
  :jobject :access
  (:private))
(defjava "Landroid/media/SoundPool$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/SoundPool$Builder;" "maxStreams" "I" 1)))
(defjava "Landroid/media/SoundPool$Builder;" "setMaxStreams" "(I)Landroid/media/SoundPool$Builder;" :ret
  :jobject :args
  ((max-streams :jint))
  :access (:public)
  (block method
    (when
      (dex-if-lez max-streams)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Strictly positive value required for the maximum number of streams"))
          %new-1)))
    (dex-iput this "Landroid/media/SoundPool$Builder;" "maxStreams" "I" max-streams)
    (return-from method this)))
(defjava "Landroid/media/SoundPool$Builder;" "setAudioAttributes"
  "(Landroid/media/AudioAttributes;)Landroid/media/SoundPool$Builder;"
  :ret :jobject
  :args ((attributes :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz attributes)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Invalid null AudioAttributes"))
          %new-1)))
    (dex-iput-object this "Landroid/media/SoundPool$Builder;" "attributes" "Landroid/media/AudioAttributes;"
      attributes)
    (return-from method this)))
(defjava "Landroid/media/SoundPool$Builder;" "setAudioSessionId" "(I)Landroid/media/SoundPool$Builder;" :ret
  :jobject :args
  ((session-id :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/media/SoundPool$Builder;" "setContext"
  "(Landroid/content/Context;)Landroid/media/SoundPool$Builder;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/media/SoundPool$Builder;" "build" "()Landroid/media/SoundPool;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/media/SoundPool;")))
        (dex-invoke-direct %new-2 "Landroid/media/SoundPool;" "<init>" "(ILandroid/media/AudioAttributes;)V"
          (dex-iget this "Landroid/media/SoundPool$Builder;" "maxStreams" "I")
          (if
            (dex-if-nez
              (dex-iget-object this "Landroid/media/SoundPool$Builder;" "attributes"
                "Landroid/media/AudioAttributes;"))
            (dex-iget-object this "Landroid/media/SoundPool$Builder;" "attributes"
              "Landroid/media/AudioAttributes;")
            (dex-invoke-virtual
              (let
                ((%new-1 (dex-new-instance "Landroid/media/AudioAttributes$Builder;")))
                (dex-invoke-direct %new-1 "Landroid/media/AudioAttributes$Builder;" "<init>" "()V")
                %new-1)
              "Landroid/media/AudioAttributes$Builder;"
              "build"
              "()Landroid/media/AudioAttributes;")))
        %new-2))))
(defjava-class "Landroid/media/SoundPool$Source;" :super "Ljava/lang/Object;" :access
  (:private :static :abstract :interface)
  :source "android/media/SoundPool.java"
  :outer "Landroid/media/SoundPool;")
(defjava "Landroid/media/SoundPool$Source;" "read" "()[B" :ret :jarray :args () :access (:public :abstract))
(defjava-class "Landroid/media/ThumbnailUtils;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/media/ThumbnailUtils.java")
(defjava-field "Landroid/media/ThumbnailUtils;" "OPTIONS_RECYCLE_INPUT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava "Landroid/media/ThumbnailUtils;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/ThumbnailUtils;" "createVideoThumbnail"
  "(Ljava/lang/String;I)Landroid/graphics/Bitmap;"
  :ret :jobject
  :args ((file-path :jstring) (kind :jint))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/media/ThumbnailUtils;" "createVideoThumbnail"
  "(Ljava/io/File;Landroid/util/Size;Landroid/os/CancellationSignal;)Landroid/graphics/Bitmap;"
  :ret :jobject
  :args ((file :jobject) (size :jobject) (signal :jobject))
  :access (:public :static)
  (block method
    (when
      (dex-if-nez signal)
      (dex-invoke-virtual signal "Landroid/os/CancellationSignal;" "throwIfCanceled" "()V"))
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/io/IOException;")))
        (dex-invoke-direct %new-2 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "snx: no video decoder for "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
              file)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava-class "Landroid/media/VolumeProvider;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/media/VolumeProvider.java")
(defjava-field "Landroid/media/VolumeProvider;" "VOLUME_CONTROL_FIXED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/VolumeProvider;" "VOLUME_CONTROL_RELATIVE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/VolumeProvider;" "VOLUME_CONTROL_ABSOLUTE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/VolumeProvider;" "control" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/VolumeProvider;" "maxVolume" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/VolumeProvider;" "controlId" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/media/VolumeProvider;" "currentVolume" "I" :type :jint :access (:private))
(defjava "Landroid/media/VolumeProvider;" "<init>" "(III)V" :ret :void :args
  ((volume-control :jint) (max-volume :jint) (current-volume :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/media/VolumeProvider;" "<init>" "(IIILjava/lang/String;)V" volume-control
      max-volume
      current-volume
      0)))
(defjava "Landroid/media/VolumeProvider;" "<init>" "(IIILjava/lang/String;)V" :ret :void :args
  ((volume-control :jint) (max-volume :jint) (current-volume :jint) (volume-control-id :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/VolumeProvider;" "control" "I" volume-control)
    (dex-iput this "Landroid/media/VolumeProvider;" "maxVolume" "I" max-volume)
    (dex-iput this "Landroid/media/VolumeProvider;" "currentVolume" "I" current-volume)
    (dex-iput-object this "Landroid/media/VolumeProvider;" "controlId" "Ljava/lang/String;" volume-control-id)))
(defjava "Landroid/media/VolumeProvider;" "getVolumeControl" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/media/VolumeProvider;" "control" "I"))))
(defjava "Landroid/media/VolumeProvider;" "getMaxVolume" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/media/VolumeProvider;" "maxVolume" "I"))))
(defjava "Landroid/media/VolumeProvider;" "getCurrentVolume" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/media/VolumeProvider;" "currentVolume" "I"))))
(defjava "Landroid/media/VolumeProvider;" "getVolumeControlId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/VolumeProvider;" "controlId" "Ljava/lang/String;"))))
(defjava "Landroid/media/VolumeProvider;" "setCurrentVolume" "(I)V" :ret :void :args
  ((current-volume :jint))
  :access (:public :final)
  (block method (dex-iput this "Landroid/media/VolumeProvider;" "currentVolume" "I" current-volume)))
(defjava "Landroid/media/VolumeProvider;" "onSetVolumeTo" "(I)V" :ret :void :args
  ((volume :jint))
  :access (:public)
  (block method))
(defjava "Landroid/media/VolumeProvider;" "onAdjustVolume" "(I)V" :ret :void :args
  ((direction :jint))
  :access (:public)
  (block method))
(defjava-class "Landroid/media/browse/MediaBrowser;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/browse/MediaBrowser.java")
(defjava-field "Landroid/media/browse/MediaBrowser;" "EXTRA_PAGE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.media.browse.extra.PAGE"))
(defjava-field "Landroid/media/browse/MediaBrowser;" "EXTRA_PAGE_SIZE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.browse.extra.PAGE_SIZE"))
(defjava-field "Landroid/media/browse/MediaBrowser;" "DISCONNECTED" "I" :type :jint :access
  (:private :static :final)
  :value 0)
(defjava-field "Landroid/media/browse/MediaBrowser;" "CONNECTING" "I" :type :jint :access
  (:private :static :final)
  :value 1)
(defjava-field "Landroid/media/browse/MediaBrowser;" "serviceComponent" "Landroid/content/ComponentName;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/media/browse/MediaBrowser;" "callback"
  "Landroid/media/browse/MediaBrowser$ConnectionCallback;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/media/browse/MediaBrowser;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/browse/MediaBrowser;" "state" "I" :type :jint :access (:private))
(defjava "Landroid/media/browse/MediaBrowser;" "<init>"
  "(Landroid/content/Context;Landroid/content/ComponentName;Landroid/media/browse/MediaBrowser$ConnectionCallback;Landroid/os/Bundle;)V"
  :ret :void
  :args ((context :jobject) (service-component :jobject) (callback :jobject) (root-hints :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/browse/MediaBrowser;" "state" "I"
      (dex-sget "Landroid/media/browse/MediaBrowser;" "DISCONNECTED" "I"))
    (when
      (dex-if-eqz context)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "context must not be null"))
          %new-1)))
    (when
      (dex-if-eqz service-component)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "service component must not be null"))
          %new-2)))
    (when
      (dex-if-eqz callback)
      (dex-throw
        (let
          ((%new-3 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-3 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "connection callback must not be null"))
          %new-3)))
    (dex-iput-object this "Landroid/media/browse/MediaBrowser;" "serviceComponent"
      "Landroid/content/ComponentName;"
      service-component)
    (dex-iput-object this "Landroid/media/browse/MediaBrowser;" "callback"
      "Landroid/media/browse/MediaBrowser$ConnectionCallback;"
      callback)
    (let
      ((looper (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;")))
      (dex-iput-object this "Landroid/media/browse/MediaBrowser;" "handler" "Landroid/os/Handler;"
        (let
          ((%new-4 (dex-new-instance "Landroid/os/Handler;")))
          (dex-invoke-direct %new-4 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
            (if
              (dex-if-nez looper)
              looper
              (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;")))
          %new-4)))))
(defjava "Landroid/media/browse/MediaBrowser;" "connect" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/media/browse/MediaBrowser;" "state" "I")
        (dex-sget "Landroid/media/browse/MediaBrowser;" "DISCONNECTED" "I"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "connect() called while neither disconnecting nor disconnected (state="))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-iget this "Landroid/media/browse/MediaBrowser;" "state" "I"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ")"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput this "Landroid/media/browse/MediaBrowser;" "state" "I"
      (dex-sget "Landroid/media/browse/MediaBrowser;" "CONNECTING" "I"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/browse/MediaBrowser;" "handler" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "post"
      "(Ljava/lang/Runnable;)Z"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-direct "Landroid/media/browse/MediaBrowser;" "lambda$connect$0" "()V")
        this))))
(defjava "Landroid/media/browse/MediaBrowser;" "disconnect" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/browse/MediaBrowser;" "state" "I"
      (dex-sget "Landroid/media/browse/MediaBrowser;" "DISCONNECTED" "I"))))
(defjava "Landroid/media/browse/MediaBrowser;" "isConnected" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/browse/MediaBrowser;" "getServiceComponent" "()Landroid/content/ComponentName;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "getServiceComponent() called while not connected (state="))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              (dex-iget this "Landroid/media/browse/MediaBrowser;" "state" "I"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string ")"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/media/browse/MediaBrowser;" "getRoot" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "getRoot() called while not connected(state="))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              (dex-iget this "Landroid/media/browse/MediaBrowser;" "state" "I"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string ")"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/media/browse/MediaBrowser;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "getExtras() called while not connected (state="))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              (dex-iget this "Landroid/media/browse/MediaBrowser;" "state" "I"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string ")"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/media/browse/MediaBrowser;" "getSessionToken" "()Landroid/media/session/MediaSession$Token;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "getSessionToken() called while not connected(state="))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              (dex-iget this "Landroid/media/browse/MediaBrowser;" "state" "I"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string ")"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/media/browse/MediaBrowser;" "subscribe"
  "(Ljava/lang/String;Landroid/media/browse/MediaBrowser$SubscriptionCallback;)V"
  :ret :void
  :args ((parent-id :jstring) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/media/browse/MediaBrowser;" "subscribe"
      "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/browse/MediaBrowser$SubscriptionCallback;)V"
      parent-id
      0
      callback)))
(defjava "Landroid/media/browse/MediaBrowser;" "subscribe"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/browse/MediaBrowser$SubscriptionCallback;)V"
  :ret :void
  :args ((parent-id :jstring) (options :jobject) (callback :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz parent-id)
        (dex-if-nez (dex-invoke-virtual parent-id "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "parentId cannot be empty."))
          %new-1)))
    (when
      (dex-if-eqz callback)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "callback cannot be null"))
          %new-2)))))
(defjava "Landroid/media/browse/MediaBrowser;" "unsubscribe" "(Ljava/lang/String;)V" :ret :void :args
  ((parent-id :jstring))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz parent-id)
        (dex-if-nez (dex-invoke-virtual parent-id "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "parentId cannot be empty."))
          %new-1)))))
(defjava "Landroid/media/browse/MediaBrowser;" "unsubscribe"
  "(Ljava/lang/String;Landroid/media/browse/MediaBrowser$SubscriptionCallback;)V"
  :ret :void
  :args ((parent-id :jstring) (callback :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz parent-id)
        (dex-if-nez (dex-invoke-virtual parent-id "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "parentId cannot be empty."))
          %new-1)))
    (when
      (dex-if-eqz callback)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "callback cannot be null"))
          %new-2)))))
(defjava "Landroid/media/browse/MediaBrowser;" "getItem"
  "(Ljava/lang/String;Landroid/media/browse/MediaBrowser$ItemCallback;)V"
  :ret :void
  :args ((media-id :jstring) (cb :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz media-id)
        (dex-if-nez (dex-invoke-virtual media-id "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "mediaId cannot be empty."))
          %new-1)))
    (when
      (dex-if-eqz cb)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "cb cannot be null."))
          %new-2)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/browse/MediaBrowser;" "handler" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "post"
      "(Ljava/lang/Runnable;)Z"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/media/browse/MediaBrowser;" "lambda$getItem$1"
          "(Landroid/media/browse/MediaBrowser$ItemCallback;Ljava/lang/String;)V")
        cb
        media-id))))
(defjava "Landroid/media/browse/MediaBrowser;" "lambda$connect$0" "()V" :ret :void :args
  ()
  :access (:private :synthetic)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/media/browse/MediaBrowser;" "state" "I")
        (dex-sget "Landroid/media/browse/MediaBrowser;" "CONNECTING" "I"))
      (return-from method))
    (dex-iput this "Landroid/media/browse/MediaBrowser;" "state" "I"
      (dex-sget "Landroid/media/browse/MediaBrowser;" "DISCONNECTED" "I"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/browse/MediaBrowser;" "callback"
        "Landroid/media/browse/MediaBrowser$ConnectionCallback;")
      "Landroid/media/browse/MediaBrowser$ConnectionCallback;"
      "onConnectionFailed"
      "()V")))
(defjava "Landroid/media/browse/MediaBrowser;" "lambda$getItem$1"
  "(Landroid/media/browse/MediaBrowser$ItemCallback;Ljava/lang/String;)V"
  :ret :void
  :args ((cb :jobject) (media-id :jstring))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual cb "Landroid/media/browse/MediaBrowser$ItemCallback;" "onError" "(Ljava/lang/String;)V"
      media-id)))
(defjava-class "Landroid/media/browse/MediaBrowser$MediaItem;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static)
  :source "android/media/browse/MediaBrowser.java"
  :outer "Landroid/media/browse/MediaBrowser;")
(defjava-field "Landroid/media/browse/MediaBrowser$MediaItem;" "FLAG_BROWSABLE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/browse/MediaBrowser$MediaItem;" "FLAG_PLAYABLE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/browse/MediaBrowser$MediaItem;" "flags" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/media/browse/MediaBrowser$MediaItem;" "description" "Landroid/media/MediaDescription;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/media/browse/MediaBrowser$MediaItem;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem;" "<init>" "(Landroid/media/MediaDescription;I)V" :ret
  :void :args
  ((description :jobject) (flags :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz description)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "description cannot be null"))
          %new-1)))
    (when
      (or
        (dex-if-eqz
          (dex-invoke-virtual description "Landroid/media/MediaDescription;" "getMediaId"
            "()Ljava/lang/String;"))
        (dex-if-nez
          (dex-invoke-virtual
            (dex-invoke-virtual description "Landroid/media/MediaDescription;" "getMediaId"
              "()Ljava/lang/String;")
            "Ljava/lang/String;"
            "isEmpty"
            "()Z")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "description must have a non-empty media id"))
          %new-2)))
    (dex-iput this "Landroid/media/browse/MediaBrowser$MediaItem;" "flags" "I" flags)
    (dex-iput-object this "Landroid/media/browse/MediaBrowser$MediaItem;" "description"
      "Landroid/media/MediaDescription;"
      description)))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem;" "getFlags" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/media/browse/MediaBrowser$MediaItem;" "flags" "I"))))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem;" "isBrowsable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-and-int
            (dex-iget this "Landroid/media/browse/MediaBrowser$MediaItem;" "flags" "I")
            (dex-sget "Landroid/media/browse/MediaBrowser$MediaItem;" "FLAG_BROWSABLE" "I")))))))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem;" "isPlayable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-and-int
            (dex-iget this "Landroid/media/browse/MediaBrowser$MediaItem;" "flags" "I")
            (dex-sget "Landroid/media/browse/MediaBrowser$MediaItem;" "FLAG_PLAYABLE" "I")))))))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem;" "getDescription" "()Landroid/media/MediaDescription;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/browse/MediaBrowser$MediaItem;" "description"
        "Landroid/media/MediaDescription;"))))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem;" "getMediaId" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/browse/MediaBrowser$MediaItem;" "description"
          "Landroid/media/MediaDescription;")
        "Landroid/media/MediaDescription;"
        "getMediaId"
        "()Ljava/lang/String;"))))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "MediaItem{mFlags="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/media/browse/MediaBrowser$MediaItem;" "flags" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", mDescription="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/media/browse/MediaBrowser$MediaItem;" "description"
            "Landroid/media/MediaDescription;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((out :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual out "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/media/browse/MediaBrowser$MediaItem;" "flags" "I"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/browse/MediaBrowser$MediaItem;" "description"
        "Landroid/media/MediaDescription;")
      "Landroid/media/MediaDescription;"
      "writeToParcel"
      "(Landroid/os/Parcel;I)V"
      out
      flags)))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/browse/MediaBrowser$MediaItem;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/browse/MediaBrowser$MediaItem$1;")))
        (dex-invoke-direct %new-1 "Landroid/media/browse/MediaBrowser$MediaItem$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/browse/MediaBrowser$MediaItem$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/media/browse/MediaBrowser.java")
(defjava "Landroid/media/browse/MediaBrowser$MediaItem$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/media/browse/MediaBrowser$MediaItem;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (let
      ((f (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I")))
      (return-from method
        (let
          ((%new-1 (dex-new-instance "Landroid/media/browse/MediaBrowser$MediaItem;")))
          (dex-invoke-direct %new-1 "Landroid/media/browse/MediaBrowser$MediaItem;" "<init>"
            "(Landroid/media/MediaDescription;I)V"
            (dex-check-cast "Landroid/media/MediaDescription;"
              (dex-invoke-interface
                (dex-sget-object "Landroid/media/MediaDescription;" "CREATOR" "Landroid/os/Parcelable$Creator;")
                "Landroid/os/Parcelable$Creator;"
                "createFromParcel"
                "(Landroid/os/Parcel;)Ljava/lang/Object;"
                in))
            f)
          %new-1)))))
(defjava "Landroid/media/browse/MediaBrowser$MediaItem$1;" "newArray"
  "(I)[Landroid/media/browse/MediaBrowser$MediaItem;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/media/browse/MediaBrowser$MediaItem;" size))))
(defjava-class "Landroid/media/browse/MediaBrowser$ConnectionCallback;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/media/browse/MediaBrowser.java"
  :outer "Landroid/media/browse/MediaBrowser;")
(defjava "Landroid/media/browse/MediaBrowser$ConnectionCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/browse/MediaBrowser$ConnectionCallback;" "onConnected" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/browse/MediaBrowser$ConnectionCallback;" "onConnectionSuspended" "()V" :ret :void
  :args ()
  :access (:public)
  (block method))
(defjava "Landroid/media/browse/MediaBrowser$ConnectionCallback;" "onConnectionFailed" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/media/browse/MediaBrowser$SubscriptionCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/media/browse/MediaBrowser.java"
  :outer "Landroid/media/browse/MediaBrowser;")
(defjava "Landroid/media/browse/MediaBrowser$SubscriptionCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/browse/MediaBrowser$SubscriptionCallback;" "onChildrenLoaded"
  "(Ljava/lang/String;Ljava/util/List;)V"
  :ret :void
  :args ((parent-id :jstring) (children :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/browse/MediaBrowser$SubscriptionCallback;" "onChildrenLoaded"
  "(Ljava/lang/String;Ljava/util/List;Landroid/os/Bundle;)V"
  :ret :void
  :args ((parent-id :jstring) (children :jobject) (options :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/browse/MediaBrowser$SubscriptionCallback;" "onError" "(Ljava/lang/String;)V" :ret
  :void :args
  ((parent-id :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/media/browse/MediaBrowser$SubscriptionCallback;" "onError"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((parent-id :jstring) (options :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/media/browse/MediaBrowser$ItemCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/media/browse/MediaBrowser.java"
  :outer "Landroid/media/browse/MediaBrowser;")
(defjava "Landroid/media/browse/MediaBrowser$ItemCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/browse/MediaBrowser$ItemCallback;" "onItemLoaded"
  "(Landroid/media/browse/MediaBrowser$MediaItem;)V"
  :ret :void
  :args ((item :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/browse/MediaBrowser$ItemCallback;" "onError" "(Ljava/lang/String;)V" :ret :void :args
  ((media-id :jstring))
  :access (:public)
  (block method))
(defjava-class "Landroid/media/projection/MediaProjectionManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/projection/MediaProjectionManager.java")
(defjava "Landroid/media/projection/MediaProjectionManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/projection/MediaProjectionManager;" "createScreenCaptureIntent"
  "()Landroid/content/Intent;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (let
          ((%new-1 (dex-new-instance "Landroid/content/Intent;")))
          (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "()V")
          %new-1)
        "Landroid/content/Intent;"
        "setClassName"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;"
        (dex-const-string "com.android.systemui")
        (dex-const-string "com.android.systemui.mediaprojection.permission.MediaProjectionPermissionActivity")))))
(defjava-class "Landroid/media/session/MediaController;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/session/MediaController.java")
(defjava-field "Landroid/media/session/MediaController;" "session" "Landroid/media/session/MediaSession;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/media/session/MediaController;" "transportControls"
  "Landroid/media/session/MediaController$TransportControls;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/media/session/MediaController;" "<init>"
  "(Landroid/content/Context;Landroid/media/session/MediaSession$Token;)V"
  :ret :void
  :args ((context :jobject) (token :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/session/MediaController;" "transportControls"
      "Landroid/media/session/MediaController$TransportControls;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/MediaController$TransportControls;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/MediaController$TransportControls;" "<init>"
          "(Landroid/media/session/MediaController;)V"
          this)
        %new-1))
    (when
      (dex-if-eqz context)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "context shouldn't be null"))
          %new-2)))
    (when
      (dex-if-eqz token)
      (dex-throw
        (let
          ((%new-3 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-3 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "token shouldn't be null"))
          %new-3)))
    (dex-iput-object this "Landroid/media/session/MediaController;" "session"
      "Landroid/media/session/MediaSession;"
      (dex-iget-object token "Landroid/media/session/MediaSession$Token;" "session"
        "Landroid/media/session/MediaSession;"))))
(defjava "Landroid/media/session/MediaController;" "getTransportControls"
  "()Landroid/media/session/MediaController$TransportControls;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/session/MediaController;" "transportControls"
        "Landroid/media/session/MediaController$TransportControls;"))))
(defjava "Landroid/media/session/MediaController;" "isMediaKey" "(I)Z" :ret :jboolean :args
  ((key-code :jint))
  :access (:private :static)
  (block method
    (return-from method
      (block switch-1
        (let
          ((%switch-2 key-code))
          (tagbody
            (dex-sparse-switch %switch-2 ((79 85 86 87 88 89 90 126 127 130) case-3) (:default case-4))
            case-3
            (return-from switch-1 1)
            case-4
            (return-from switch-1 0)))))))
(defjava "Landroid/media/session/MediaController;" "dispatchMediaButtonEvent" "(Landroid/view/KeyEvent;)Z" :ret
  :jboolean :args
  ((key-event :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz key-event)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "KeyEvent may not be null"))
          %new-1)))
    (when
      (not
        (dex-if-nez
          (dex-invoke-static "Landroid/media/session/MediaController;" "isMediaKey" "(I)Z"
            (dex-invoke-virtual key-event "Landroid/view/KeyEvent;" "getKeyCode" "()I"))))
      (return-from method 0))
    (let
      ((intent (dex-invoke-virtual (let ((%new-2 (dex-new-instance "Landroid/content/Intent;"))) (dex-invoke-direct %new-2 "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;)V" (dex-sget-object "Landroid/media/session/MediaSession;" "ACTION_MEDIA_BUTTON" "Ljava/lang/String;")) %new-2) "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;Landroid/os/Parcelable;)Landroid/content/Intent;" (dex-sget-object "Landroid/media/session/MediaSession;" "EXTRA_KEY_EVENT" "Ljava/lang/String;") key-event)))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "dispatch"
        "(Ljava/util/function/Consumer;)V"
        (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
          (:invoke-static "Landroid/media/session/MediaController;" "lambda$dispatchMediaButtonEvent$0"
            "(Landroid/content/Intent;Landroid/media/session/MediaSession$Callback;)V")
          intent))
      (return-from method 1))))
(defjava "Landroid/media/session/MediaController;" "getPlaybackState" "()Landroid/media/session/PlaybackState;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "state"
        "Landroid/media/session/PlaybackState;"))))
(defjava "Landroid/media/session/MediaController;" "getMetadata" "()Landroid/media/MediaMetadata;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "metadata"
        "Landroid/media/MediaMetadata;"))))
(defjava "Landroid/media/session/MediaController;" "getQueue" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "queue"
        "Ljava/util/List;"))))
(defjava "Landroid/media/session/MediaController;" "getQueueTitle" "()Ljava/lang/CharSequence;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "queueTitle"
        "Ljava/lang/CharSequence;"))))
(defjava "Landroid/media/session/MediaController;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "extras"
        "Landroid/os/Bundle;"))))
(defjava "Landroid/media/session/MediaController;" "getRatingType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "ratingType"
        "I"))))
(defjava "Landroid/media/session/MediaController;" "getFlags" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-wide
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "flags"
        "J"))))
(defjava "Landroid/media/session/MediaController;" "getPlaybackInfo"
  "()Landroid/media/session/MediaController$PlaybackInfo;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/media/session/MediaController;" "playbackInfo"
        "(Landroid/media/session/MediaSession;)Landroid/media/session/MediaController$PlaybackInfo;"
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")))))
(defjava "Landroid/media/session/MediaController;" "getSessionActivity" "()Landroid/app/PendingIntent;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "sessionActivity"
        "Landroid/app/PendingIntent;"))))
(defjava "Landroid/media/session/MediaController;" "getSessionToken"
  "()Landroid/media/session/MediaSession$Token;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "token"
        "Landroid/media/session/MediaSession$Token;"))))
(defjava "Landroid/media/session/MediaController;" "getPackageName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "packageName"
        "()Ljava/lang/String;"))))
(defjava "Landroid/media/session/MediaController;" "getTag" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController;" "session"
          "Landroid/media/session/MediaSession;")
        "Landroid/media/session/MediaSession;"
        "tag"
        "Ljava/lang/String;"))))
(defjava "Landroid/media/session/MediaController;" "getSessionInfo" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/media/session/MediaController;" "playbackInfo"
  "(Landroid/media/session/MediaSession;)Landroid/media/session/MediaController$PlaybackInfo;"
  :ret :jobject
  :args ((s :jobject))
  :access (:static)
  (block method
    (let
      ((vp (dex-iget-object s "Landroid/media/session/MediaSession;" "volumeProvider" "Landroid/media/VolumeProvider;")))
      (when
        (dex-if-nez vp)
        (return-from method
          (let
            ((%new-2 (dex-new-instance "Landroid/media/session/MediaController$PlaybackInfo;")))
            (dex-invoke-direct %new-2 "Landroid/media/session/MediaController$PlaybackInfo;" "<init>"
              "(IIIILandroid/media/AudioAttributes;)V"
              (dex-sget "Landroid/media/session/MediaController$PlaybackInfo;" "PLAYBACK_TYPE_REMOTE" "I")
              (dex-invoke-virtual vp "Landroid/media/VolumeProvider;" "getVolumeControl" "()I")
              (dex-invoke-virtual vp "Landroid/media/VolumeProvider;" "getMaxVolume" "()I")
              (dex-invoke-virtual vp "Landroid/media/VolumeProvider;" "getCurrentVolume" "()I")
              (dex-invoke-virtual
                (dex-invoke-virtual
                  (let
                    ((%new-1 (dex-new-instance "Landroid/media/AudioAttributes$Builder;")))
                    (dex-invoke-direct %new-1 "Landroid/media/AudioAttributes$Builder;" "<init>" "()V")
                    %new-1)
                  "Landroid/media/AudioAttributes$Builder;"
                  "setUsage"
                  "(I)Landroid/media/AudioAttributes$Builder;"
                  (dex-sget "Landroid/media/AudioAttributes;" "USAGE_MEDIA" "I"))
                "Landroid/media/AudioAttributes$Builder;"
                "build"
                "()Landroid/media/AudioAttributes;"))
            %new-2)))
      (let
        ((am (let ((%new-3 (dex-new-instance "Landroid/media/AudioManager;"))) (dex-invoke-direct %new-3 "Landroid/media/AudioManager;" "<init>" "()V") %new-3)))
        (let
          ((stream (dex-invoke-virtual (dex-iget-object s "Landroid/media/session/MediaSession;" "localAttributes" "Landroid/media/AudioAttributes;") "Landroid/media/AudioAttributes;" "getVolumeControlStream" "()I")))
          (return-from method
            (let
              ((%new-4 (dex-new-instance "Landroid/media/session/MediaController$PlaybackInfo;")))
              (dex-invoke-direct %new-4 "Landroid/media/session/MediaController$PlaybackInfo;" "<init>"
                "(IIIILandroid/media/AudioAttributes;)V"
                (dex-sget "Landroid/media/session/MediaController$PlaybackInfo;" "PLAYBACK_TYPE_LOCAL" "I")
                (dex-sget "Landroid/media/VolumeProvider;" "VOLUME_CONTROL_ABSOLUTE" "I")
                (dex-invoke-virtual am "Landroid/media/AudioManager;" "getStreamMaxVolume" "(I)I" stream)
                (dex-invoke-virtual am "Landroid/media/AudioManager;" "getStreamVolume" "(I)I" stream)
                (dex-iget-object s "Landroid/media/session/MediaSession;" "localAttributes"
                  "Landroid/media/AudioAttributes;"))
              %new-4)))))))
(defjava "Landroid/media/session/MediaController;" "setVolumeTo" "(II)V" :ret :void :args
  ((value :jint) (flags :jint))
  :access (:public)
  (block method
    (let
      ((vp (dex-iget-object (dex-iget-object this "Landroid/media/session/MediaController;" "session" "Landroid/media/session/MediaSession;") "Landroid/media/session/MediaSession;" "volumeProvider" "Landroid/media/VolumeProvider;")))
      (if
        (dex-if-nez vp)
        (when
          (dex-if-eq
            (dex-invoke-virtual vp "Landroid/media/VolumeProvider;" "getVolumeControl" "()I")
            (dex-sget "Landroid/media/VolumeProvider;" "VOLUME_CONTROL_ABSOLUTE" "I"))
          (dex-invoke-virtual vp "Landroid/media/VolumeProvider;" "onSetVolumeTo" "(I)V" value))
        (dex-invoke-virtual
          (let
            ((%new-1 (dex-new-instance "Landroid/media/AudioManager;")))
            (dex-invoke-direct %new-1 "Landroid/media/AudioManager;" "<init>" "()V")
            %new-1)
          "Landroid/media/AudioManager;"
          "setStreamVolume"
          "(III)V"
          (dex-invoke-virtual
            (dex-iget-object
              (dex-iget-object this "Landroid/media/session/MediaController;" "session"
                "Landroid/media/session/MediaSession;")
              "Landroid/media/session/MediaSession;"
              "localAttributes"
              "Landroid/media/AudioAttributes;")
            "Landroid/media/AudioAttributes;"
            "getVolumeControlStream"
            "()I")
          value
          flags)))))
(defjava "Landroid/media/session/MediaController;" "adjustVolume" "(II)V" :ret :void :args
  ((direction :jint) (flags :jint))
  :access (:public)
  (block method
    (let
      ((vp (dex-iget-object (dex-iget-object this "Landroid/media/session/MediaController;" "session" "Landroid/media/session/MediaSession;") "Landroid/media/session/MediaSession;" "volumeProvider" "Landroid/media/VolumeProvider;")))
      (if
        (dex-if-nez vp)
        (when
          (dex-if-ne
            (dex-invoke-virtual vp "Landroid/media/VolumeProvider;" "getVolumeControl" "()I")
            (dex-sget "Landroid/media/VolumeProvider;" "VOLUME_CONTROL_FIXED" "I"))
          (dex-invoke-virtual vp "Landroid/media/VolumeProvider;" "onAdjustVolume" "(I)V" direction))
        (dex-invoke-virtual
          (let
            ((%new-1 (dex-new-instance "Landroid/media/AudioManager;")))
            (dex-invoke-direct %new-1 "Landroid/media/AudioManager;" "<init>" "()V")
            %new-1)
          "Landroid/media/AudioManager;"
          "adjustStreamVolume"
          "(III)V"
          (dex-invoke-virtual
            (dex-iget-object
              (dex-iget-object this "Landroid/media/session/MediaController;" "session"
                "Landroid/media/session/MediaSession;")
              "Landroid/media/session/MediaSession;"
              "localAttributes"
              "Landroid/media/AudioAttributes;")
            "Landroid/media/AudioAttributes;"
            "getVolumeControlStream"
            "()I")
          direction
          flags)))))
(defjava "Landroid/media/session/MediaController;" "registerCallback"
  "(Landroid/media/session/MediaController$Callback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/media/session/MediaController;" "registerCallback"
      "(Landroid/media/session/MediaController$Callback;Landroid/os/Handler;)V"
      callback
      0)))
(defjava "Landroid/media/session/MediaController;" "registerCallback"
  "(Landroid/media/session/MediaController$Callback;Landroid/os/Handler;)V"
  :ret :void
  :args ((callback :jobject) (handler :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz callback)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "callback must not be null"))
          %new-1)))
    (let
      ((looper (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;")))
      (let
        ((h (if (dex-if-nez handler) handler (let ((%new-2 (dex-new-instance "Landroid/os/Handler;"))) (dex-invoke-direct %new-2 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V" (if (dex-if-nez looper) looper (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))) %new-2))))
        (let
          ((%monitor-3 (dex-iget-object (dex-iget-object this "Landroid/media/session/MediaController;" "session" "Landroid/media/session/MediaSession;") "Landroid/media/session/MediaSession;" "controllerCallbacks" "Ljava/util/ArrayList;")))
          (dex-monitor-enter %monitor-3)
          (unwind-protect
            (progn
              (let
                ((%iterator-6 (dex-invoke-virtual (dex-iget-object (dex-iget-object this "Landroid/media/session/MediaController;" "session" "Landroid/media/session/MediaSession;") "Landroid/media/session/MediaSession;" "controllerCallbacks" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
                  (e 0))
                (block break-4
                  (loop
                    (unless
                      (dex-if-nez (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "hasNext" "()Z"))
                      (return-from break-4))
                    (setq e
                      (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                    (block continue-5 (when (dex-if-eq (dex-aget-object e 0) callback) (return-from method))))))
              (dex-invoke-virtual
                (dex-iget-object
                  (dex-iget-object this "Landroid/media/session/MediaController;" "session"
                    "Landroid/media/session/MediaSession;")
                  "Landroid/media/session/MediaSession;"
                  "controllerCallbacks"
                  "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "add"
                "(Ljava/lang/Object;)Z"
                (let
                  ((%array-7 (dex-new-array "[Ljava/lang/Object;" 2)))
                  (dex-aput-object %array-7 0 callback)
                  (dex-aput-object %array-7 1 h)
                  %array-7)))
            (dex-monitor-exit %monitor-3)))))))
(defjava "Landroid/media/session/MediaController;" "unregisterCallback"
  "(Landroid/media/session/MediaController$Callback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz callback)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "callback must not be null"))
          %new-1)))
    (let
      ((%monitor-2 (dex-iget-object (dex-iget-object this "Landroid/media/session/MediaController;" "session" "Landroid/media/session/MediaSession;") "Landroid/media/session/MediaSession;" "controllerCallbacks" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-2)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object
            (dex-iget-object this "Landroid/media/session/MediaController;" "session"
              "Landroid/media/session/MediaSession;")
            "Landroid/media/session/MediaSession;"
            "controllerCallbacks"
            "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "removeIf"
          "(Ljava/util/function/Predicate;)Z"
          (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
            (:invoke-static "Landroid/media/session/MediaController;" "lambda$unregisterCallback$1"
              "(Landroid/media/session/MediaController$Callback;[Ljava/lang/Object;)Z")
            callback))
        (dex-monitor-exit %monitor-2)))))
(defjava "Landroid/media/session/MediaController;" "sendCommand"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/os/ResultReceiver;)V"
  :ret :void
  :args ((command :jstring) (args :jobject) (cb :jobject))
  :access (:public)
  (block method
    (when
      (or (dex-if-eqz command) (dex-if-nez (dex-invoke-virtual command "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "command cannot be null or empty"))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/session/MediaController;" "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController;" "lambda$sendCommand$2"
          "(Ljava/lang/String;Landroid/os/Bundle;Landroid/os/ResultReceiver;Landroid/media/session/MediaSession$Callback;)V")
        command
        args
        cb))))
(defjava "Landroid/media/session/MediaController;" "lambda$dispatchMediaButtonEvent$0"
  "(Landroid/content/Intent;Landroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((intent :jobject) (cb :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual cb "Landroid/media/session/MediaSession$Callback;" "onMediaButtonEvent"
      "(Landroid/content/Intent;)Z"
      intent)))
(defjava "Landroid/media/session/MediaController;" "lambda$unregisterCallback$1"
  "(Landroid/media/session/MediaController$Callback;[Ljava/lang/Object;)Z"
  :ret :jboolean
  :args ((callback :jobject) (e :jarray))
  :access (:private :static :synthetic)
  (block method (return-from method (b2i (dex-if-eq (dex-aget-object e 0) callback)))))
(defjava "Landroid/media/session/MediaController;" "lambda$sendCommand$2"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/os/ResultReceiver;Landroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((command :jstring) (args :jobject) (cb :jobject) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onCommand"
      "(Ljava/lang/String;Landroid/os/Bundle;Landroid/os/ResultReceiver;)V"
      command
      args
      cb)))
(defjava-class "Landroid/media/session/MediaController$Callback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/media/session/MediaController.java"
  :outer "Landroid/media/session/MediaController;")
(defjava "Landroid/media/session/MediaController$Callback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/session/MediaController$Callback;" "onSessionDestroyed" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaController$Callback;" "onSessionEvent"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((event :jstring) (extras :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaController$Callback;" "onPlaybackStateChanged"
  "(Landroid/media/session/PlaybackState;)V"
  :ret :void
  :args ((state :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaController$Callback;" "onMetadataChanged"
  "(Landroid/media/MediaMetadata;)V"
  :ret :void
  :args ((metadata :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaController$Callback;" "onQueueChanged" "(Ljava/util/List;)V" :ret :void
  :args ((queue :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaController$Callback;" "onQueueTitleChanged" "(Ljava/lang/CharSequence;)V"
  :ret :void
  :args ((title :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaController$Callback;" "onExtrasChanged" "(Landroid/os/Bundle;)V" :ret
  :void :args
  ((extras :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaController$Callback;" "onAudioInfoChanged"
  "(Landroid/media/session/MediaController$PlaybackInfo;)V"
  :ret :void
  :args ((info :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/media/session/MediaController$TransportControls;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/session/MediaController.java"
  :outer "Landroid/media/session/MediaController;")
(defjava-field "Landroid/media/session/MediaController$TransportControls;" "this$0"
  "Landroid/media/session/MediaController;"
  :type :jobject
  :access (:final :synthetic))
(defjava "Landroid/media/session/MediaController$TransportControls;" "<init>"
  "(Landroid/media/session/MediaController;)V"
  :ret :void
  :args ((%outer :jobject))
  :access (:private :constructor)
  (block method
    (dex-iput-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
      "Landroid/media/session/MediaController;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/session/MediaController$TransportControls;" "prepare" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-virtual "Landroid/media/session/MediaSession$Callback;" "onPrepare" "()V")))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "prepareFromMediaId"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((media-id :jstring) (extras :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz media-id)
        (dex-if-nez (dex-invoke-virtual media-id "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "You must specify a non-empty String for prepareFromMediaId."))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController$TransportControls;"
          "lambda$prepareFromMediaId$0"
          "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V")
        media-id
        extras))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "prepareFromSearch"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((query :jstring) (extras :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController$TransportControls;"
          "lambda$prepareFromSearch$1"
          "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V")
        query
        extras))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "prepareFromUri"
  "(Landroid/net/Uri;Landroid/os/Bundle;)V"
  :ret :void
  :args ((uri :jobject) (extras :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz uri)
        (dex-if-nez
          (dex-invoke-virtual
            (dex-sget-object "Landroid/net/Uri;" "EMPTY" "Landroid/net/Uri;")
            "Landroid/net/Uri;"
            "equals"
            "(Ljava/lang/Object;)Z"
            uri)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "You must specify a non-empty Uri for prepareFromUri."))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController$TransportControls;" "lambda$prepareFromUri$2"
          "(Landroid/net/Uri;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V")
        uri
        extras))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "play" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-virtual "Landroid/media/session/MediaSession$Callback;" "onPlay" "()V")))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "playFromMediaId"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((media-id :jstring) (extras :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz media-id)
        (dex-if-nez (dex-invoke-virtual media-id "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "You must specify a non-empty String for playFromMediaId."))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController$TransportControls;" "lambda$playFromMediaId$3"
          "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V")
        media-id
        extras))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "playFromSearch"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((query :jstring) (extras :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController$TransportControls;" "lambda$playFromSearch$4"
          "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V")
        query
        extras))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "playFromUri"
  "(Landroid/net/Uri;Landroid/os/Bundle;)V"
  :ret :void
  :args ((uri :jobject) (extras :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz uri)
        (dex-if-nez
          (dex-invoke-virtual
            (dex-sget-object "Landroid/net/Uri;" "EMPTY" "Landroid/net/Uri;")
            "Landroid/net/Uri;"
            "equals"
            "(Ljava/lang/Object;)Z"
            uri)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "You must specify a non-empty Uri for playFromUri."))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController$TransportControls;" "lambda$playFromUri$5"
          "(Landroid/net/Uri;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V")
        uri
        extras))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "skipToQueueItem" "(J)V" :ret :void :args
  ((id :jlong))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController$TransportControls;" "lambda$skipToQueueItem$6"
          "(JLandroid/media/session/MediaSession$Callback;)V")
        id))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "pause" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-virtual "Landroid/media/session/MediaSession$Callback;" "onPause" "()V")))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "stop" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-virtual "Landroid/media/session/MediaSession$Callback;" "onStop" "()V")))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "seekTo" "(J)V" :ret :void :args
  ((pos :jlong))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController$TransportControls;" "lambda$seekTo$7"
          "(JLandroid/media/session/MediaSession$Callback;)V")
        pos))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "fastForward" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-virtual "Landroid/media/session/MediaSession$Callback;" "onFastForward" "()V")))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "skipToNext" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-virtual "Landroid/media/session/MediaSession$Callback;" "onSkipToNext" "()V")))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "rewind" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-virtual "Landroid/media/session/MediaSession$Callback;" "onRewind" "()V")))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "skipToPrevious" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-virtual "Landroid/media/session/MediaSession$Callback;" "onSkipToPrevious" "()V")))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "setRating" "(Landroid/media/Rating;)V"
  :ret :void
  :args ((rating :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController$TransportControls;" "lambda$setRating$8"
          "(Landroid/media/Rating;Landroid/media/session/MediaSession$Callback;)V")
        rating))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "setPlaybackSpeed" "(F)V" :ret :void :args
  ((speed :jfloat))
  :access (:public)
  (block method
    (when
      (dex-if-eqz (dex-cmpl-float speed (dex-const-float #x0)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "speed must not be zero"))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController$TransportControls;" "lambda$setPlaybackSpeed$9"
          "(FLandroid/media/session/MediaSession$Callback;)V")
        speed))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "sendCustomAction"
  "(Landroid/media/session/PlaybackState$CustomAction;Landroid/os/Bundle;)V"
  :ret :void
  :args ((custom-action :jobject) (args :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz custom-action)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "CustomAction cannot be null."))
          %new-1)))
    (dex-invoke-virtual this "Landroid/media/session/MediaController$TransportControls;" "sendCustomAction"
      "(Ljava/lang/String;Landroid/os/Bundle;)V"
      (dex-invoke-virtual custom-action "Landroid/media/session/PlaybackState$CustomAction;" "getAction"
        "()Ljava/lang/String;")
      args)))
(defjava "Landroid/media/session/MediaController$TransportControls;" "sendCustomAction"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((action :jstring) (args :jobject))
  :access (:public)
  (block method
    (when
      (or (dex-if-eqz action) (dex-if-nez (dex-invoke-virtual action "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "CustomAction cannot be null."))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/media/session/MediaController$TransportControls;" "this$0"
          "Landroid/media/session/MediaController;")
        "Landroid/media/session/MediaController;"
        "session"
        "Landroid/media/session/MediaSession;")
      "Landroid/media/session/MediaSession;"
      "dispatch"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaController$TransportControls;"
          "lambda$sendCustomAction$10"
          "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V")
        action
        args))))
(defjava "Landroid/media/session/MediaController$TransportControls;" "lambda$prepareFromMediaId$0"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((media-id :jstring) (extras :jobject) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onPrepareFromMediaId"
      "(Ljava/lang/String;Landroid/os/Bundle;)V"
      media-id
      extras)))
(defjava "Landroid/media/session/MediaController$TransportControls;" "lambda$prepareFromSearch$1"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((query :jstring) (extras :jobject) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onPrepareFromSearch"
      "(Ljava/lang/String;Landroid/os/Bundle;)V"
      (if (dex-if-nez query) query (dex-const-string ""))
      extras)))
(defjava "Landroid/media/session/MediaController$TransportControls;" "lambda$prepareFromUri$2"
  "(Landroid/net/Uri;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((uri :jobject) (extras :jobject) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onPrepareFromUri"
      "(Landroid/net/Uri;Landroid/os/Bundle;)V"
      uri
      extras)))
(defjava "Landroid/media/session/MediaController$TransportControls;" "lambda$playFromMediaId$3"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((media-id :jstring) (extras :jobject) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onPlayFromMediaId"
      "(Ljava/lang/String;Landroid/os/Bundle;)V"
      media-id
      extras)))
(defjava "Landroid/media/session/MediaController$TransportControls;" "lambda$playFromSearch$4"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((query :jstring) (extras :jobject) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onPlayFromSearch"
      "(Ljava/lang/String;Landroid/os/Bundle;)V"
      (if (dex-if-nez query) query (dex-const-string ""))
      extras)))
(defjava "Landroid/media/session/MediaController$TransportControls;" "lambda$playFromUri$5"
  "(Landroid/net/Uri;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((uri :jobject) (extras :jobject) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onPlayFromUri"
      "(Landroid/net/Uri;Landroid/os/Bundle;)V"
      uri
      extras)))
(defjava "Landroid/media/session/MediaController$TransportControls;" "lambda$skipToQueueItem$6"
  "(JLandroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((id :jlong) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onSkipToQueueItem" "(J)V" id)))
(defjava "Landroid/media/session/MediaController$TransportControls;" "lambda$seekTo$7"
  "(JLandroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((pos :jlong) (c :jobject))
  :access (:private :static :synthetic)
  (block method (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onSeekTo" "(J)V" pos)))
(defjava "Landroid/media/session/MediaController$TransportControls;" "lambda$setRating$8"
  "(Landroid/media/Rating;Landroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((rating :jobject) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onSetRating"
      "(Landroid/media/Rating;)V"
      rating)))
(defjava "Landroid/media/session/MediaController$TransportControls;" "lambda$setPlaybackSpeed$9"
  "(FLandroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((speed :jfloat) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onSetPlaybackSpeed" "(F)V" speed)))
(defjava "Landroid/media/session/MediaController$TransportControls;" "lambda$sendCustomAction$10"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((action :jstring) (args :jobject) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual c "Landroid/media/session/MediaSession$Callback;" "onCustomAction"
      "(Ljava/lang/String;Landroid/os/Bundle;)V"
      action
      args)))
(defjava-class "Landroid/media/session/MediaController$PlaybackInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static :final)
  :source "android/media/session/MediaController.java"
  :outer "Landroid/media/session/MediaController;")
(defjava-field "Landroid/media/session/MediaController$PlaybackInfo;" "PLAYBACK_TYPE_LOCAL" "I" :type :jint
  :access (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/session/MediaController$PlaybackInfo;" "PLAYBACK_TYPE_REMOTE" "I" :type :jint
  :access (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/session/MediaController$PlaybackInfo;" "type" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/media/session/MediaController$PlaybackInfo;" "control" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/media/session/MediaController$PlaybackInfo;" "max" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/media/session/MediaController$PlaybackInfo;" "current" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/media/session/MediaController$PlaybackInfo;" "attributes"
  "Landroid/media/AudioAttributes;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/media/session/MediaController$PlaybackInfo;" "CREATOR"
  "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/media/session/MediaController$PlaybackInfo;" "<init>"
  "(IIIILandroid/media/AudioAttributes;)V"
  :ret :void
  :args ((type :jint) (control :jint) (max :jint) (current :jint) (attributes :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/session/MediaController$PlaybackInfo;" "type" "I" type)
    (dex-iput this "Landroid/media/session/MediaController$PlaybackInfo;" "control" "I" control)
    (dex-iput this "Landroid/media/session/MediaController$PlaybackInfo;" "max" "I" max)
    (dex-iput this "Landroid/media/session/MediaController$PlaybackInfo;" "current" "I" current)
    (dex-iput-object this "Landroid/media/session/MediaController$PlaybackInfo;" "attributes"
      "Landroid/media/AudioAttributes;"
      attributes)))
(defjava "Landroid/media/session/MediaController$PlaybackInfo;" "getPlaybackType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/media/session/MediaController$PlaybackInfo;" "type" "I"))))
(defjava "Landroid/media/session/MediaController$PlaybackInfo;" "getAudioAttributes"
  "()Landroid/media/AudioAttributes;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/session/MediaController$PlaybackInfo;" "attributes"
        "Landroid/media/AudioAttributes;"))))
(defjava "Landroid/media/session/MediaController$PlaybackInfo;" "getVolumeControl" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/media/session/MediaController$PlaybackInfo;" "control" "I"))))
(defjava "Landroid/media/session/MediaController$PlaybackInfo;" "getMaxVolume" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/media/session/MediaController$PlaybackInfo;" "max" "I"))))
(defjava "Landroid/media/session/MediaController$PlaybackInfo;" "getCurrentVolume" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/media/session/MediaController$PlaybackInfo;" "current" "I"))))
(defjava "Landroid/media/session/MediaController$PlaybackInfo;" "getVolumeControlId" "()Ljava/lang/String;"
  :ret :jstring
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/session/MediaController$PlaybackInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/session/MediaController$PlaybackInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret
  :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/media/session/MediaController$PlaybackInfo;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/session/MediaController$PlaybackInfo;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/MediaController$PlaybackInfo$1;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/MediaController$PlaybackInfo$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/session/MediaController$PlaybackInfo$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/media/session/MediaController.java")
(defjava "Landroid/media/session/MediaController$PlaybackInfo$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/session/MediaController$PlaybackInfo$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/media/session/MediaController$PlaybackInfo;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/media/session/MediaController$PlaybackInfo;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/media/session/MediaController$PlaybackInfo$1;" "newArray"
  "(I)[Landroid/media/session/MediaController$PlaybackInfo;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/media/session/MediaController$PlaybackInfo;" size))))
(defjava-class "Landroid/media/session/MediaSession;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/session/MediaSession.java")
(defjava-field "Landroid/media/session/MediaSession;" "FLAG_HANDLES_MEDIA_BUTTONS" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/session/MediaSession;" "FLAG_HANDLES_TRANSPORT_CONTROLS" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/session/MediaSession;" "ACTION_MEDIA_BUTTON" "Ljava/lang/String;" :type :jstring
  :access (:static :final)
  :value (dex-const-string "android.intent.action.MEDIA_BUTTON"))
(defjava-field "Landroid/media/session/MediaSession;" "EXTRA_KEY_EVENT" "Ljava/lang/String;" :type :jstring
  :access (:static :final)
  :value (dex-const-string "android.intent.extra.KEY_EVENT"))
(defjava-field "Landroid/media/session/MediaSession;" "context" "Landroid/content/Context;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/media/session/MediaSession;" "tag" "Ljava/lang/String;" :type :jstring :access
  (:final))
(defjava-field "Landroid/media/session/MediaSession;" "token" "Landroid/media/session/MediaSession$Token;"
  :type :jobject
  :access (:final))
(defjava-field "Landroid/media/session/MediaSession;" "callback"
  "Landroid/media/session/MediaSession$Callback;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/media/session/MediaSession;" "callbackHandler" "Landroid/os/Handler;" :type :jobject
  :access (:private))
(defjava-field "Landroid/media/session/MediaSession;" "active" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/media/session/MediaSession;" "released" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/media/session/MediaSession;" "controllerCallbacks" "Ljava/util/ArrayList;" :type
  :jobject :access
  (:final))
(defjava-field "Landroid/media/session/MediaSession;" "metadata" "Landroid/media/MediaMetadata;" :type :jobject)
(defjava-field "Landroid/media/session/MediaSession;" "state" "Landroid/media/session/PlaybackState;" :type
  :jobject)
(defjava-field "Landroid/media/session/MediaSession;" "queue" "Ljava/util/List;" :type :jobject)
(defjava-field "Landroid/media/session/MediaSession;" "queueTitle" "Ljava/lang/CharSequence;" :type :jobject)
(defjava-field "Landroid/media/session/MediaSession;" "extras" "Landroid/os/Bundle;" :type :jobject)
(defjava-field "Landroid/media/session/MediaSession;" "flags" "J" :type :jlong)
(defjava-field "Landroid/media/session/MediaSession;" "ratingType" "I" :type :jint)
(defjava-field "Landroid/media/session/MediaSession;" "sessionActivity" "Landroid/app/PendingIntent;" :type
  :jobject)
(defjava-field "Landroid/media/session/MediaSession;" "localAttributes" "Landroid/media/AudioAttributes;" :type
  :jobject)
(defjava-field "Landroid/media/session/MediaSession;" "volumeProvider" "Landroid/media/VolumeProvider;" :type
  :jobject)
(defjava "Landroid/media/session/MediaSession;" "<init>" "(Landroid/content/Context;Ljava/lang/String;)V" :ret
  :void :args
  ((context :jobject) (tag :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/session/MediaSession;" "token"
      "Landroid/media/session/MediaSession$Token;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/MediaSession$Token;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/MediaSession$Token;" "<init>"
          "(Landroid/media/session/MediaSession;)V"
          this)
        %new-1))
    (dex-iput-object this "Landroid/media/session/MediaSession;" "controllerCallbacks" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/media/session/MediaSession;" "localAttributes"
      "Landroid/media/AudioAttributes;"
      (dex-invoke-virtual
        (dex-invoke-virtual
          (let
            ((%new-3 (dex-new-instance "Landroid/media/AudioAttributes$Builder;")))
            (dex-invoke-direct %new-3 "Landroid/media/AudioAttributes$Builder;" "<init>" "()V")
            %new-3)
          "Landroid/media/AudioAttributes$Builder;"
          "setLegacyStreamType"
          "(I)Landroid/media/AudioAttributes$Builder;"
          (dex-sget "Landroid/media/AudioManager;" "STREAM_MUSIC" "I"))
        "Landroid/media/AudioAttributes$Builder;"
        "build"
        "()Landroid/media/AudioAttributes;"))
    (when
      (dex-if-eqz context)
      (dex-throw
        (let
          ((%new-4 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-4 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "context cannot be null."))
          %new-4)))
    (when
      (or (dex-if-eqz tag) (dex-if-nez (dex-invoke-virtual tag "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-5 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-5 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "tag cannot be null or empty"))
          %new-5)))
    (dex-iput-object this "Landroid/media/session/MediaSession;" "context" "Landroid/content/Context;" context)
    (dex-iput-object this "Landroid/media/session/MediaSession;" "tag" "Ljava/lang/String;" tag)))
(defjava "Landroid/media/session/MediaSession;" "<init>"
  "(Landroid/content/Context;Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((context :jobject) (tag :jstring) (session-info :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/media/session/MediaSession;" "<init>"
      "(Landroid/content/Context;Ljava/lang/String;)V"
      context
      tag)))
(defjava "Landroid/media/session/MediaSession;" "packageName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/session/MediaSession;" "context" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getPackageName"
        "()Ljava/lang/String;"))))
(defjava "Landroid/media/session/MediaSession;" "setCallback"
  "(Landroid/media/session/MediaSession$Callback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/media/session/MediaSession;" "setCallback"
      "(Landroid/media/session/MediaSession$Callback;Landroid/os/Handler;)V"
      callback
      0)))
(defjava "Landroid/media/session/MediaSession;" "setCallback"
  "(Landroid/media/session/MediaSession$Callback;Landroid/os/Handler;)V"
  :ret :void
  :args ((callback :jobject) (handler :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/media/session/MediaSession;" "callback"
          "Landroid/media/session/MediaSession$Callback;"))
      (let*
        ((%object-1 (dex-iget-object this "Landroid/media/session/MediaSession;" "callback" "Landroid/media/session/MediaSession$Callback;")))
        (dex-iput-object %object-1 "Landroid/media/session/MediaSession$Callback;" "session"
          "Landroid/media/session/MediaSession;"
          0)))
    (dex-iput-object this "Landroid/media/session/MediaSession;" "callback"
      "Landroid/media/session/MediaSession$Callback;"
      callback)
    (when
      (dex-if-nez callback)
      (dex-iput-object callback "Landroid/media/session/MediaSession$Callback;" "session"
        "Landroid/media/session/MediaSession;"
        this))
    (let
      ((looper (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;")))
      (dex-iput-object this "Landroid/media/session/MediaSession;" "callbackHandler" "Landroid/os/Handler;"
        (if
          (dex-if-nez handler)
          handler
          (let
            ((%new-2 (dex-new-instance "Landroid/os/Handler;")))
            (dex-invoke-direct %new-2 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
              (if
                (dex-if-nez looper)
                looper
                (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;")))
            %new-2))))))
(defjava "Landroid/media/session/MediaSession;" "dispatch" "(Ljava/util/function/Consumer;)V" :ret :void :args
  ((call :jobject))
  (block method
    (let
      ((cb (dex-iget-object this "Landroid/media/session/MediaSession;" "callback" "Landroid/media/session/MediaSession$Callback;")))
      (when
        (or
          (dex-if-eqz cb)
          (dex-if-nez (dex-iget-boolean this "Landroid/media/session/MediaSession;" "released" "Z")))
        (return-from method))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/media/session/MediaSession;" "callbackHandler" "Landroid/os/Handler;")
        "Landroid/os/Handler;"
        "post"
        "(Ljava/lang/Runnable;)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-direct "Landroid/media/session/MediaSession;" "lambda$dispatch$0"
            "(Landroid/media/session/MediaSession$Callback;Ljava/util/function/Consumer;)V")
          this
          cb
          call)))))
(defjava "Landroid/media/session/MediaSession;" "notifyControllers" "(Ljava/util/function/Consumer;)V" :ret
  :void :args
  ((call :jobject))
  (block method
    (let
      ((snapshot 0))
      (let
        ((%monitor-1 (dex-iget-object this "Landroid/media/session/MediaSession;" "controllerCallbacks" "Ljava/util/ArrayList;")))
        (dex-monitor-enter %monitor-1)
        (unwind-protect
          (setq snapshot
            (let
              ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
              (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
                (dex-iget-object this "Landroid/media/session/MediaSession;" "controllerCallbacks"
                  "Ljava/util/ArrayList;"))
              %new-2))
          (dex-monitor-exit %monitor-1)))
      (let
        ((%iterator-5 (dex-invoke-interface snapshot "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
          (e 0))
        (block break-3
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-3))
            (setq e (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-4
              (let
                ((cb (dex-check-cast "Landroid/media/session/MediaController$Callback;" (dex-aget-object e 0))))
                (dex-invoke-virtual
                  (dex-check-cast "Landroid/os/Handler;" (dex-aget-object e 1))
                  "Landroid/os/Handler;"
                  "post"
                  "(Ljava/lang/Runnable;)Z"
                  (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
                    (:invoke-static "Landroid/media/session/MediaSession;" "lambda$notifyControllers$1"
                      "(Ljava/util/function/Consumer;Landroid/media/session/MediaController$Callback;)V")
                    call
                    cb))))))))))
(defjava "Landroid/media/session/MediaSession;" "setSessionActivity" "(Landroid/app/PendingIntent;)V" :ret
  :void :args
  ((pi% :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/session/MediaSession;" "sessionActivity"
      "Landroid/app/PendingIntent;"
      pi%)))
(defjava "Landroid/media/session/MediaSession;" "setMediaButtonReceiver" "(Landroid/app/PendingIntent;)V" :ret
  :void :args
  ((mbr :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession;" "setMediaButtonBroadcastReceiver"
  "(Landroid/content/ComponentName;)V"
  :ret :void
  :args ((broadcast-receiver :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession;" "setFlags" "(I)V" :ret :void :args
  ((flags :jint))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/media/session/MediaSession;" "flags" "J" (dex-int-to-long flags))))
(defjava "Landroid/media/session/MediaSession;" "setPlaybackToLocal" "(Landroid/media/AudioAttributes;)V" :ret
  :void :args
  ((attributes :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz attributes)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Attributes cannot be null for local playback."))
          %new-1)))
    (dex-iput-object this "Landroid/media/session/MediaSession;" "localAttributes"
      "Landroid/media/AudioAttributes;"
      attributes)
    (dex-iput-object this "Landroid/media/session/MediaSession;" "volumeProvider"
      "Landroid/media/VolumeProvider;"
      0)
    (dex-invoke-virtual this "Landroid/media/session/MediaSession;" "notifyControllers"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-direct "Landroid/media/session/MediaSession;" "lambda$setPlaybackToLocal$2"
          "(Landroid/media/session/MediaController$Callback;)V")
        this))))
(defjava "Landroid/media/session/MediaSession;" "setPlaybackToRemote" "(Landroid/media/VolumeProvider;)V" :ret
  :void :args
  ((volume-provider :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz volume-provider)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "volumeProvider may not be null!"))
          %new-1)))
    (dex-iput-object this "Landroid/media/session/MediaSession;" "volumeProvider"
      "Landroid/media/VolumeProvider;"
      volume-provider)
    (dex-invoke-virtual this "Landroid/media/session/MediaSession;" "notifyControllers"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-direct "Landroid/media/session/MediaSession;" "lambda$setPlaybackToRemote$3"
          "(Landroid/media/session/MediaController$Callback;)V")
        this))))
(defjava "Landroid/media/session/MediaSession;" "setActive" "(Z)V" :ret :void :args
  ((active :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/media/session/MediaSession;" "active" "Z" active)))
(defjava "Landroid/media/session/MediaSession;" "isActive" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/media/session/MediaSession;" "active" "Z"))))
(defjava "Landroid/media/session/MediaSession;" "sendSessionEvent" "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((event :jstring) (extras :jobject))
  :access (:public)
  (block method
    (when
      (or (dex-if-eqz event) (dex-if-nez (dex-invoke-virtual event "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "event cannot be null or empty"))
          %new-1)))
    (dex-invoke-virtual this "Landroid/media/session/MediaSession;" "notifyControllers"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaSession;" "lambda$sendSessionEvent$4"
          "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaController$Callback;)V")
        event
        extras))))
(defjava "Landroid/media/session/MediaSession;" "release" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/media/session/MediaSession;" "released" "Z" 1)
    (dex-iput-boolean this "Landroid/media/session/MediaSession;" "active" "Z" 0)
    (dex-invoke-virtual this "Landroid/media/session/MediaSession;" "notifyControllers"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-virtual "Landroid/media/session/MediaController$Callback;" "onSessionDestroyed" "()V")))
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/media/session/MediaSession;" "controllerCallbacks" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/media/session/MediaSession;" "controllerCallbacks"
            "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "clear"
          "()V")
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/media/session/MediaSession;" "getSessionToken"
  "()Landroid/media/session/MediaSession$Token;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/session/MediaSession;" "token"
        "Landroid/media/session/MediaSession$Token;"))))
(defjava "Landroid/media/session/MediaSession;" "getController" "()Landroid/media/session/MediaController;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/MediaController;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/MediaController;" "<init>"
          "(Landroid/content/Context;Landroid/media/session/MediaSession$Token;)V"
          (dex-iget-object this "Landroid/media/session/MediaSession;" "context" "Landroid/content/Context;")
          (dex-iget-object this "Landroid/media/session/MediaSession;" "token"
            "Landroid/media/session/MediaSession$Token;"))
        %new-1))))
(defjava "Landroid/media/session/MediaSession;" "setPlaybackState" "(Landroid/media/session/PlaybackState;)V"
  :ret :void
  :args ((state :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/session/MediaSession;" "state"
      "Landroid/media/session/PlaybackState;"
      state)
    (dex-invoke-virtual this "Landroid/media/session/MediaSession;" "notifyControllers"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaSession;" "lambda$setPlaybackState$5"
          "(Landroid/media/session/PlaybackState;Landroid/media/session/MediaController$Callback;)V")
        state))))
(defjava "Landroid/media/session/MediaSession;" "setMetadata" "(Landroid/media/MediaMetadata;)V" :ret :void
  :args ((metadata :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/session/MediaSession;" "metadata" "Landroid/media/MediaMetadata;"
      metadata)
    (dex-invoke-virtual this "Landroid/media/session/MediaSession;" "notifyControllers"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaSession;" "lambda$setMetadata$6"
          "(Landroid/media/MediaMetadata;Landroid/media/session/MediaController$Callback;)V")
        metadata))))
(defjava "Landroid/media/session/MediaSession;" "setQueue" "(Ljava/util/List;)V" :ret :void :args
  ((queue :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/session/MediaSession;" "queue" "Ljava/util/List;"
      (if
        (dex-if-nez queue)
        (let
          ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" queue)
          %new-1)
        0))
    (let
      ((q (dex-iget-object this "Landroid/media/session/MediaSession;" "queue" "Ljava/util/List;")))
      (dex-invoke-virtual this "Landroid/media/session/MediaSession;" "notifyControllers"
        "(Ljava/util/function/Consumer;)V"
        (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
          (:invoke-static "Landroid/media/session/MediaSession;" "lambda$setQueue$7"
            "(Ljava/util/List;Landroid/media/session/MediaController$Callback;)V")
          q)))))
(defjava "Landroid/media/session/MediaSession;" "setQueueTitle" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((title :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/session/MediaSession;" "queueTitle" "Ljava/lang/CharSequence;" title)
    (dex-invoke-virtual this "Landroid/media/session/MediaSession;" "notifyControllers"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaSession;" "lambda$setQueueTitle$8"
          "(Ljava/lang/CharSequence;Landroid/media/session/MediaController$Callback;)V")
        title))))
(defjava "Landroid/media/session/MediaSession;" "setRatingType" "(I)V" :ret :void :args
  ((type :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/media/session/MediaSession;" "ratingType" "I" type)))
(defjava "Landroid/media/session/MediaSession;" "setExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/session/MediaSession;" "extras" "Landroid/os/Bundle;" extras)
    (dex-invoke-virtual this "Landroid/media/session/MediaSession;" "notifyControllers"
      "(Ljava/util/function/Consumer;)V"
      (dex-invoke-custom "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
        (:invoke-static "Landroid/media/session/MediaSession;" "lambda$setExtras$9"
          "(Landroid/os/Bundle;Landroid/media/session/MediaController$Callback;)V")
        extras))))
(defjava "Landroid/media/session/MediaSession;" "getCurrentControllerInfo"
  "()Landroid/media/session/MediaSessionManager$RemoteUserInfo;"
  :ret :jobject
  :args ()
  :access (:public :final)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/MediaSessionManager$RemoteUserInfo;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "<init>"
          "(Ljava/lang/String;II)V"
          (dex-invoke-virtual this "Landroid/media/session/MediaSession;" "packageName" "()Ljava/lang/String;")
          (dex-invoke-static "Landroid/os/Process;" "myPid" "()I")
          (dex-invoke-static "Landroid/os/Process;" "myUid" "()I"))
        %new-1))))
(defjava "Landroid/media/session/MediaSession;" "lambda$dispatch$0"
  "(Landroid/media/session/MediaSession$Callback;Ljava/util/function/Consumer;)V"
  :ret :void
  :args ((cb :jobject) (call :jobject))
  :access (:private :synthetic)
  (block method
    (when
      (dex-if-eq
        (dex-iget-object this "Landroid/media/session/MediaSession;" "callback"
          "Landroid/media/session/MediaSession$Callback;")
        cb)
      (dex-invoke-interface call "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V" cb))))
(defjava "Landroid/media/session/MediaSession;" "lambda$notifyControllers$1"
  "(Ljava/util/function/Consumer;Landroid/media/session/MediaController$Callback;)V"
  :ret :void
  :args ((call :jobject) (cb :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface call "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V" cb)))
(defjava "Landroid/media/session/MediaSession;" "lambda$setPlaybackToLocal$2"
  "(Landroid/media/session/MediaController$Callback;)V"
  :ret :void
  :args ((cb :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-virtual cb "Landroid/media/session/MediaController$Callback;" "onAudioInfoChanged"
      "(Landroid/media/session/MediaController$PlaybackInfo;)V"
      (dex-invoke-static "Landroid/media/session/MediaController;" "playbackInfo"
        "(Landroid/media/session/MediaSession;)Landroid/media/session/MediaController$PlaybackInfo;"
        this))))
(defjava "Landroid/media/session/MediaSession;" "lambda$setPlaybackToRemote$3"
  "(Landroid/media/session/MediaController$Callback;)V"
  :ret :void
  :args ((cb :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-virtual cb "Landroid/media/session/MediaController$Callback;" "onAudioInfoChanged"
      "(Landroid/media/session/MediaController$PlaybackInfo;)V"
      (dex-invoke-static "Landroid/media/session/MediaController;" "playbackInfo"
        "(Landroid/media/session/MediaSession;)Landroid/media/session/MediaController$PlaybackInfo;"
        this))))
(defjava "Landroid/media/session/MediaSession;" "lambda$sendSessionEvent$4"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/media/session/MediaController$Callback;)V"
  :ret :void
  :args ((event :jstring) (extras :jobject) (cb :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual cb "Landroid/media/session/MediaController$Callback;" "onSessionEvent"
      "(Ljava/lang/String;Landroid/os/Bundle;)V"
      event
      extras)))
(defjava "Landroid/media/session/MediaSession;" "lambda$setPlaybackState$5"
  "(Landroid/media/session/PlaybackState;Landroid/media/session/MediaController$Callback;)V"
  :ret :void
  :args ((state :jobject) (cb :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual cb "Landroid/media/session/MediaController$Callback;" "onPlaybackStateChanged"
      "(Landroid/media/session/PlaybackState;)V"
      state)))
(defjava "Landroid/media/session/MediaSession;" "lambda$setMetadata$6"
  "(Landroid/media/MediaMetadata;Landroid/media/session/MediaController$Callback;)V"
  :ret :void
  :args ((metadata :jobject) (cb :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual cb "Landroid/media/session/MediaController$Callback;" "onMetadataChanged"
      "(Landroid/media/MediaMetadata;)V"
      metadata)))
(defjava "Landroid/media/session/MediaSession;" "lambda$setQueue$7"
  "(Ljava/util/List;Landroid/media/session/MediaController$Callback;)V"
  :ret :void
  :args ((q :jobject) (cb :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual cb "Landroid/media/session/MediaController$Callback;" "onQueueChanged"
      "(Ljava/util/List;)V"
      q)))
(defjava "Landroid/media/session/MediaSession;" "lambda$setQueueTitle$8"
  "(Ljava/lang/CharSequence;Landroid/media/session/MediaController$Callback;)V"
  :ret :void
  :args ((title :jobject) (cb :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual cb "Landroid/media/session/MediaController$Callback;" "onQueueTitleChanged"
      "(Ljava/lang/CharSequence;)V"
      title)))
(defjava "Landroid/media/session/MediaSession;" "lambda$setExtras$9"
  "(Landroid/os/Bundle;Landroid/media/session/MediaController$Callback;)V"
  :ret :void
  :args ((extras :jobject) (cb :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual cb "Landroid/media/session/MediaController$Callback;" "onExtrasChanged"
      "(Landroid/os/Bundle;)V"
      extras)))
(defjava-class "Landroid/media/session/MediaSession$Token;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static :final)
  :source "android/media/session/MediaSession.java"
  :outer "Landroid/media/session/MediaSession;")
(defjava-field "Landroid/media/session/MediaSession$Token;" "session" "Landroid/media/session/MediaSession;"
  :type :jobject
  :access (:final))
(defjava-field "Landroid/media/session/MediaSession$Token;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/media/session/MediaSession$Token;" "<init>" "(Landroid/media/session/MediaSession;)V" :ret
  :void :args
  ((session :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/session/MediaSession$Token;" "session"
      "Landroid/media/session/MediaSession;"
      session)))
(defjava "Landroid/media/session/MediaSession$Token;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                (dex-if-nez (dex-instance-of %object-1 "Landroid/media/session/MediaSession$Token;"))
                (progn (setq t% (dex-check-cast "Landroid/media/session/MediaSession$Token;" %object-1)) t)))
            (dex-if-eq
              (dex-iget-object t% "Landroid/media/session/MediaSession$Token;" "session"
                "Landroid/media/session/MediaSession;")
              (dex-iget-object this "Landroid/media/session/MediaSession$Token;" "session"
                "Landroid/media/session/MediaSession;"))))))))
(defjava "Landroid/media/session/MediaSession$Token;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/System;" "identityHashCode" "(Ljava/lang/Object;)I"
        (dex-iget-object this "Landroid/media/session/MediaSession$Token;" "session"
          "Landroid/media/session/MediaSession;")))))
(defjava "Landroid/media/session/MediaSession$Token;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/session/MediaSession$Token;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/media/session/MediaSession$Token;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/session/MediaSession$Token;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/MediaSession$Token$1;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/MediaSession$Token$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/session/MediaSession$Token$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/media/session/MediaSession.java")
(defjava "Landroid/media/session/MediaSession$Token$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/session/MediaSession$Token$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/media/session/MediaSession$Token;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/media/session/MediaSession$Token;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/media/session/MediaSession$Token$1;" "newArray"
  "(I)[Landroid/media/session/MediaSession$Token;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/media/session/MediaSession$Token;" size))))
(defjava-class "Landroid/media/session/MediaSession$Callback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/media/session/MediaSession.java"
  :outer "Landroid/media/session/MediaSession;")
(defjava-field "Landroid/media/session/MediaSession$Callback;" "session" "Landroid/media/session/MediaSession;"
  :type :jobject)
(defjava "Landroid/media/session/MediaSession$Callback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/session/MediaSession$Callback;" "onCommand"
  "(Ljava/lang/String;Landroid/os/Bundle;Landroid/os/ResultReceiver;)V"
  :ret :void
  :args ((command :jstring) (args :jobject) (cb :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onMediaButtonEvent" "(Landroid/content/Intent;)Z"
  :ret :jboolean
  :args ((media-button-intent :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz
          (dex-iget-object this "Landroid/media/session/MediaSession$Callback;" "session"
            "Landroid/media/session/MediaSession;"))
        (not
          (dex-if-nez
            (dex-invoke-virtual
              (dex-sget-object "Landroid/media/session/MediaSession;" "ACTION_MEDIA_BUTTON"
                "Ljava/lang/String;")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              (dex-invoke-virtual media-button-intent "Landroid/content/Intent;" "getAction"
                "()Ljava/lang/String;")))))
      (return-from method 0))
    (let
      ((ke (dex-check-cast "Landroid/view/KeyEvent;" (dex-invoke-virtual media-button-intent "Landroid/content/Intent;" "getParcelableExtra" "(Ljava/lang/String;)Landroid/os/Parcelable;" (dex-sget-object "Landroid/media/session/MediaSession;" "EXTRA_KEY_EVENT" "Ljava/lang/String;")))))
      (when
        (or
          (dex-if-eqz ke)
          (dex-if-ne
            (dex-invoke-virtual ke "Landroid/view/KeyEvent;" "getAction" "()I")
            (dex-sget "Landroid/view/KeyEvent;" "ACTION_DOWN" "I")))
        (return-from method 0))
      (let
        ((state (dex-iget-object (dex-iget-object this "Landroid/media/session/MediaSession$Callback;" "session" "Landroid/media/session/MediaSession;") "Landroid/media/session/MediaSession;" "state" "Landroid/media/session/PlaybackState;")))
        (let
          ((actions (if (dex-if-nez state) (dex-invoke-virtual state "Landroid/media/session/PlaybackState;" "getActions" "()J") (dex-int-to-long 0))))
          (block break-1
            (let
              ((%switch-2 (dex-invoke-virtual ke "Landroid/view/KeyEvent;" "getKeyCode" "()I")))
              (tagbody
                (dex-sparse-switch %switch-2
                  ((126) case-3)
                  ((127) case-4)
                  ((87) case-5)
                  ((88) case-6)
                  ((86) case-7)
                  ((90) case-8)
                  ((89) case-9)
                  ((85 79) case-10)
                  (:default case-11))
                case-3
                (when
                  (dex-if-nez
                    (dex-cmp-long
                      (dex-and-long actions
                        (dex-sget-wide "Landroid/media/session/PlaybackState;" "ACTION_PLAY" "J"))
                      (dex-int-to-long 0)))
                  (dex-invoke-virtual this "Landroid/media/session/MediaSession$Callback;" "onPlay" "()V"))
                (return-from break-1)
                case-4
                (when
                  (dex-if-nez
                    (dex-cmp-long
                      (dex-and-long actions
                        (dex-sget-wide "Landroid/media/session/PlaybackState;" "ACTION_PAUSE" "J"))
                      (dex-int-to-long 0)))
                  (dex-invoke-virtual this "Landroid/media/session/MediaSession$Callback;" "onPause" "()V"))
                (return-from break-1)
                case-5
                (when
                  (dex-if-nez
                    (dex-cmp-long
                      (dex-and-long actions
                        (dex-sget-wide "Landroid/media/session/PlaybackState;" "ACTION_SKIP_TO_NEXT" "J"))
                      (dex-int-to-long 0)))
                  (dex-invoke-virtual this "Landroid/media/session/MediaSession$Callback;" "onSkipToNext" "()V"))
                (return-from break-1)
                case-6
                (when
                  (dex-if-nez
                    (dex-cmp-long
                      (dex-and-long actions
                        (dex-sget-wide "Landroid/media/session/PlaybackState;" "ACTION_SKIP_TO_PREVIOUS" "J"))
                      (dex-int-to-long 0)))
                  (dex-invoke-virtual this "Landroid/media/session/MediaSession$Callback;" "onSkipToPrevious"
                    "()V"))
                (return-from break-1)
                case-7
                (when
                  (dex-if-nez
                    (dex-cmp-long
                      (dex-and-long actions
                        (dex-sget-wide "Landroid/media/session/PlaybackState;" "ACTION_STOP" "J"))
                      (dex-int-to-long 0)))
                  (dex-invoke-virtual this "Landroid/media/session/MediaSession$Callback;" "onStop" "()V"))
                (return-from break-1)
                case-8
                (when
                  (dex-if-nez
                    (dex-cmp-long
                      (dex-and-long actions
                        (dex-sget-wide "Landroid/media/session/PlaybackState;" "ACTION_FAST_FORWARD" "J"))
                      (dex-int-to-long 0)))
                  (dex-invoke-virtual this "Landroid/media/session/MediaSession$Callback;" "onFastForward"
                    "()V"))
                (return-from break-1)
                case-9
                (when
                  (dex-if-nez
                    (dex-cmp-long
                      (dex-and-long actions
                        (dex-sget-wide "Landroid/media/session/PlaybackState;" "ACTION_REWIND" "J"))
                      (dex-int-to-long 0)))
                  (dex-invoke-virtual this "Landroid/media/session/MediaSession$Callback;" "onRewind" "()V"))
                (return-from break-1)
                case-10
                (let
                  ((playing (b2i (and (dex-if-nez state) (dex-if-eq (dex-invoke-virtual state "Landroid/media/session/PlaybackState;" "getState" "()I") (dex-sget "Landroid/media/session/PlaybackState;" "STATE_PLAYING" "I"))))))
                  (let
                    ((can-play (b2i (dex-if-nez (dex-cmp-long (dex-and-long actions (dex-or-long (dex-sget-wide "Landroid/media/session/PlaybackState;" "ACTION_PLAY_PAUSE" "J") (dex-sget-wide "Landroid/media/session/PlaybackState;" "ACTION_PLAY" "J"))) (dex-int-to-long 0))))))
                    (let
                      ((can-pause (b2i (dex-if-nez (dex-cmp-long (dex-and-long actions (dex-or-long (dex-sget-wide "Landroid/media/session/PlaybackState;" "ACTION_PLAY_PAUSE" "J") (dex-sget-wide "Landroid/media/session/PlaybackState;" "ACTION_PAUSE" "J"))) (dex-int-to-long 0))))))
                      (if
                        (and (dex-if-nez playing) (dex-if-nez can-pause))
                        (dex-invoke-virtual this "Landroid/media/session/MediaSession$Callback;" "onPause"
                          "()V")
                        (when
                          (and (not (dex-if-nez playing)) (dex-if-nez can-play))
                          (dex-invoke-virtual this "Landroid/media/session/MediaSession$Callback;" "onPlay"
                            "()V"))))))
                (return-from break-1)
                case-11
                (return-from method 0)
                (return-from break-1))))
          (return-from method 1))))))
(defjava "Landroid/media/session/MediaSession$Callback;" "onPrepare" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onPrepareFromMediaId"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((media-id :jstring) (extras :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onPrepareFromSearch"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((query :jstring) (extras :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onPrepareFromUri"
  "(Landroid/net/Uri;Landroid/os/Bundle;)V"
  :ret :void
  :args ((uri :jobject) (extras :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onPlay" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onPlayFromSearch"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((query :jstring) (extras :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onPlayFromMediaId"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((media-id :jstring) (extras :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onPlayFromUri"
  "(Landroid/net/Uri;Landroid/os/Bundle;)V"
  :ret :void
  :args ((uri :jobject) (extras :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onSkipToQueueItem" "(J)V" :ret :void :args
  ((id :jlong))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onPause" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onSkipToNext" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onSkipToPrevious" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onFastForward" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onRewind" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onStop" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onSeekTo" "(J)V" :ret :void :args
  ((pos :jlong))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onSetRating" "(Landroid/media/Rating;)V" :ret :void
  :args ((rating :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onSetPlaybackSpeed" "(F)V" :ret :void :args
  ((speed :jfloat))
  :access (:public)
  (block method))
(defjava "Landroid/media/session/MediaSession$Callback;" "onCustomAction"
  "(Ljava/lang/String;Landroid/os/Bundle;)V"
  :ret :void
  :args ((action :jstring) (extras :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/media/session/MediaSession$QueueItem;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static :final)
  :source "android/media/session/MediaSession.java"
  :outer "Landroid/media/session/MediaSession;")
(defjava-field "Landroid/media/session/MediaSession$QueueItem;" "UNKNOWN_ID" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/media/session/MediaSession$QueueItem;" "description"
  "Landroid/media/MediaDescription;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/media/session/MediaSession$QueueItem;" "id" "J" :type :jlong :access
  (:private :final))
(defjava-field "Landroid/media/session/MediaSession$QueueItem;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/media/session/MediaSession$QueueItem;" "<init>" "(Landroid/media/MediaDescription;J)V" :ret
  :void :args
  ((description :jobject) (id :jlong))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz description)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Description cannot be null."))
          %new-1)))
    (when
      (dex-if-eqz
        (dex-cmp-long id
          (dex-int-to-long (dex-sget "Landroid/media/session/MediaSession$QueueItem;" "UNKNOWN_ID" "I"))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Id cannot be QueueItem.UNKNOWN_ID"))
          %new-2)))
    (dex-iput-object this "Landroid/media/session/MediaSession$QueueItem;" "description"
      "Landroid/media/MediaDescription;"
      description)
    (dex-iput-wide this "Landroid/media/session/MediaSession$QueueItem;" "id" "J" id)))
(defjava "Landroid/media/session/MediaSession$QueueItem;" "getDescription" "()Landroid/media/MediaDescription;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/session/MediaSession$QueueItem;" "description"
        "Landroid/media/MediaDescription;"))))
(defjava "Landroid/media/session/MediaSession$QueueItem;" "getQueueId" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/media/session/MediaSession$QueueItem;" "id" "J"))))
(defjava "Landroid/media/session/MediaSession$QueueItem;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((q 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (let
                ((%object-1 o))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/media/session/MediaSession$QueueItem;"))
                  (progn
                    (setq q (dex-check-cast "Landroid/media/session/MediaSession$QueueItem;" %object-1))
                    t)))
              (dex-if-eqz
                (dex-cmp-long
                  (dex-iget-wide q "Landroid/media/session/MediaSession$QueueItem;" "id" "J")
                  (dex-iget-wide this "Landroid/media/session/MediaSession$QueueItem;" "id" "J"))))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                (dex-iget-object q "Landroid/media/session/MediaSession$QueueItem;" "description"
                  "Landroid/media/MediaDescription;")
                (dex-iget-object this "Landroid/media/session/MediaSession$QueueItem;" "description"
                  "Landroid/media/MediaDescription;")))))))))
(defjava "Landroid/media/session/MediaSession$QueueItem;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Long;" "hashCode" "(J)I"
        (dex-iget-wide this "Landroid/media/session/MediaSession$QueueItem;" "id" "J")))))
(defjava "Landroid/media/session/MediaSession$QueueItem;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "MediaSession.QueueItem {Description="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/media/session/MediaSession$QueueItem;" "description"
            "Landroid/media/MediaDescription;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", Id="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(J)Ljava/lang/StringBuilder;"
          (dex-iget-wide this "Landroid/media/session/MediaSession$QueueItem;" "id" "J"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " }"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/media/session/MediaSession$QueueItem;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/session/MediaSession$QueueItem;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/session/MediaSession$QueueItem;" "description"
        "Landroid/media/MediaDescription;")
      "Landroid/media/MediaDescription;"
      "writeToParcel"
      "(Landroid/os/Parcel;I)V"
      dest
      flags)
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeLong" "(J)V"
      (dex-iget-wide this "Landroid/media/session/MediaSession$QueueItem;" "id" "J"))))
(defjava "Landroid/media/session/MediaSession$QueueItem;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/session/MediaSession$QueueItem;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/MediaSession$QueueItem$1;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/MediaSession$QueueItem$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/session/MediaSession$QueueItem$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/media/session/MediaSession.java")
(defjava "Landroid/media/session/MediaSession$QueueItem$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/session/MediaSession$QueueItem$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/media/session/MediaSession$QueueItem;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/MediaSession$QueueItem;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/MediaSession$QueueItem;" "<init>"
          "(Landroid/media/MediaDescription;J)V"
          (dex-check-cast "Landroid/media/MediaDescription;"
            (dex-invoke-interface
              (dex-sget-object "Landroid/media/MediaDescription;" "CREATOR" "Landroid/os/Parcelable$Creator;")
              "Landroid/os/Parcelable$Creator;"
              "createFromParcel"
              "(Landroid/os/Parcel;)Ljava/lang/Object;"
              in))
          (dex-invoke-virtual in "Landroid/os/Parcel;" "readLong" "()J"))
        %new-1))))
(defjava "Landroid/media/session/MediaSession$QueueItem$1;" "newArray"
  "(I)[Landroid/media/session/MediaSession$QueueItem;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/media/session/MediaSession$QueueItem;" size))))
(defjava-class "Landroid/media/session/MediaSessionManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/session/MediaSessionManager.java")
(defjava "Landroid/media/session/MediaSessionManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/session/MediaSessionManager;" "isTrustedForMediaControl"
  "(Landroid/media/session/MediaSessionManager$RemoteUserInfo;)Z"
  :ret :jboolean
  :args ((user-info :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz user-info)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "userInfo may not be null"))
          %new-1)))
    (return-from method
      (b2i
        (dex-if-eq
          (dex-invoke-virtual user-info "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "getUid"
            "()I")
          (dex-invoke-static "Landroid/os/Process;" "myUid" "()I"))))))
(defjava-class "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/media/session/MediaSessionManager.java"
  :outer "Landroid/media/session/MediaSessionManager;")
(defjava-field "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "packageName" "Ljava/lang/String;"
  :type :jstring
  :access (:private :final))
(defjava-field "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "pid" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "uid" "I" :type :jint :access
  (:private :final))
(defjava "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "<init>" "(Ljava/lang/String;II)V" :ret
  :void :args
  ((package-name :jstring) (pid :jint) (uid :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz package-name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "packageName shouldn't be null"))
          %new-1)))
    (when
      (dex-if-nez (dex-invoke-virtual package-name "Ljava/lang/String;" "isEmpty" "()Z"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "packageName shouldn't be empty"))
          %new-2)))
    (dex-iput-object this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "packageName"
      "Ljava/lang/String;"
      package-name)
    (dex-iput this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "pid" "I" pid)
    (dex-iput this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "uid" "I" uid)))
(defjava "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "getPackageName" "()Ljava/lang/String;"
  :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "packageName"
        "Ljava/lang/String;"))))
(defjava "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "getPid" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "pid" "I"))))
(defjava "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "getUid" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "uid" "I"))))
(defjava "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "equals" "(Ljava/lang/Object;)Z" :ret
  :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((r 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (and
                (let
                  ((%object-1 o))
                  (and
                    (dex-if-nez
                      (dex-instance-of %object-1 "Landroid/media/session/MediaSessionManager$RemoteUserInfo;"))
                    (progn
                      (setq r
                        (dex-check-cast "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" %object-1))
                      t)))
                (dex-if-nez
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;"
                      "packageName"
                      "Ljava/lang/String;")
                    "Ljava/lang/String;"
                    "equals"
                    "(Ljava/lang/Object;)Z"
                    (dex-iget-object r "Landroid/media/session/MediaSessionManager$RemoteUserInfo;"
                      "packageName"
                      "Ljava/lang/String;"))))
              (dex-if-eq
                (dex-iget this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "pid" "I")
                (dex-iget r "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "pid" "I")))
            (dex-if-eq
              (dex-iget this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "uid" "I")
              (dex-iget r "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "uid" "I"))))))))
(defjava "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Objects;" "hash" "([Ljava/lang/Object;)I"
        (let
          ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 3)))
          (dex-aput-object %varargs-1 0
            (dex-iget-object this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "packageName"
              "Ljava/lang/String;"))
          (dex-aput-object %varargs-1 1
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "pid" "I")))
          (dex-aput-object %varargs-1 2
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/media/session/MediaSessionManager$RemoteUserInfo;" "uid" "I")))
          %varargs-1)))))
(defjava-class "Landroid/media/session/PlaybackState;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/media/session/PlaybackState.java")
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_STOP" "J" :type :jlong :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_PAUSE" "J" :type :jlong :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_PLAY" "J" :type :jlong :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_REWIND" "J" :type :jlong :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_SKIP_TO_PREVIOUS" "J" :type :jlong :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_SKIP_TO_NEXT" "J" :type :jlong :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_FAST_FORWARD" "J" :type :jlong :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_SET_RATING" "J" :type :jlong :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_SEEK_TO" "J" :type :jlong :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_PLAY_PAUSE" "J" :type :jlong :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_PLAY_FROM_MEDIA_ID" "J" :type :jlong :access
  (:public :static :final)
  :value 1024)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_PLAY_FROM_SEARCH" "J" :type :jlong :access
  (:public :static :final)
  :value 2048)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_SKIP_TO_QUEUE_ITEM" "J" :type :jlong :access
  (:public :static :final)
  :value 4096)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_PLAY_FROM_URI" "J" :type :jlong :access
  (:public :static :final)
  :value 8192)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_PREPARE" "J" :type :jlong :access
  (:public :static :final)
  :value 16384)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_PREPARE_FROM_MEDIA_ID" "J" :type :jlong :access
  (:public :static :final)
  :value 32768)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_PREPARE_FROM_SEARCH" "J" :type :jlong :access
  (:public :static :final)
  :value 65536)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_PREPARE_FROM_URI" "J" :type :jlong :access
  (:public :static :final)
  :value 131072)
(defjava-field "Landroid/media/session/PlaybackState;" "ACTION_SET_PLAYBACK_SPEED" "J" :type :jlong :access
  (:public :static :final)
  :value 4194304)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_STOPPED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_PAUSED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_PLAYING" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_FAST_FORWARDING" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_REWINDING" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_BUFFERING" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_ERROR" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_CONNECTING" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_SKIPPING_TO_PREVIOUS" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_SKIPPING_TO_NEXT" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/media/session/PlaybackState;" "STATE_SKIPPING_TO_QUEUE_ITEM" "I" :type :jint :access
  (:public :static :final)
  :value 11)
(defjava-field "Landroid/media/session/PlaybackState;" "PLAYBACK_POSITION_UNKNOWN" "J" :type :jlong :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/media/session/PlaybackState;" "state" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/media/session/PlaybackState;" "position" "J" :type :jlong :access (:private :final))
(defjava-field "Landroid/media/session/PlaybackState;" "bufferedPosition" "J" :type :jlong :access
  (:private :final))
(defjava-field "Landroid/media/session/PlaybackState;" "actions" "J" :type :jlong :access (:private :final))
(defjava-field "Landroid/media/session/PlaybackState;" "updateTime" "J" :type :jlong :access
  (:private :final))
(defjava-field "Landroid/media/session/PlaybackState;" "activeItemId" "J" :type :jlong :access
  (:private :final))
(defjava-field "Landroid/media/session/PlaybackState;" "speed" "F" :type :jfloat :access (:private :final))
(defjava-field "Landroid/media/session/PlaybackState;" "customActions" "Ljava/util/ArrayList;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/media/session/PlaybackState;" "errorMessage" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/media/session/PlaybackState;" "extras" "Landroid/os/Bundle;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/media/session/PlaybackState;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/media/session/PlaybackState;" "<init>"
  "(IJJFJJLjava/util/List;JLjava/lang/CharSequence;Landroid/os/Bundle;)V"
  :ret :void
  :args ((state :jint)
          (position :jlong)
          (update-time :jlong)
          (speed :jfloat)
          (buffered-position :jlong)
          (actions :jlong)
          (custom-actions :jobject)
          (active-item-id :jlong)
          (error :jobject)
          (extras :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/media/session/PlaybackState;" "state" "I" state)
    (dex-iput-wide this "Landroid/media/session/PlaybackState;" "position" "J" position)
    (dex-iput-wide this "Landroid/media/session/PlaybackState;" "updateTime" "J" update-time)
    (dex-iput this "Landroid/media/session/PlaybackState;" "speed" "F" speed)
    (dex-iput-wide this "Landroid/media/session/PlaybackState;" "bufferedPosition" "J" buffered-position)
    (dex-iput-wide this "Landroid/media/session/PlaybackState;" "actions" "J" actions)
    (dex-iput-object this "Landroid/media/session/PlaybackState;" "customActions" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" custom-actions)
        %new-1))
    (dex-iput-wide this "Landroid/media/session/PlaybackState;" "activeItemId" "J" active-item-id)
    (dex-iput-object this "Landroid/media/session/PlaybackState;" "errorMessage" "Ljava/lang/CharSequence;"
      error)
    (dex-iput-object this "Landroid/media/session/PlaybackState;" "extras" "Landroid/os/Bundle;" extras)))
(defjava "Landroid/media/session/PlaybackState;" "getState" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/session/PlaybackState;" "state" "I"))))
(defjava "Landroid/media/session/PlaybackState;" "getPosition" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/media/session/PlaybackState;" "position" "J"))))
(defjava "Landroid/media/session/PlaybackState;" "getBufferedPosition" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/media/session/PlaybackState;" "bufferedPosition" "J"))))
(defjava "Landroid/media/session/PlaybackState;" "getPlaybackSpeed" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/media/session/PlaybackState;" "speed" "F"))))
(defjava "Landroid/media/session/PlaybackState;" "getActions" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/media/session/PlaybackState;" "actions" "J"))))
(defjava "Landroid/media/session/PlaybackState;" "getCustomActions" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/session/PlaybackState;" "customActions" "Ljava/util/ArrayList;"))))
(defjava "Landroid/media/session/PlaybackState;" "getErrorMessage" "()Ljava/lang/CharSequence;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/session/PlaybackState;" "errorMessage" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/media/session/PlaybackState;" "getLastPositionUpdateTime" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/media/session/PlaybackState;" "updateTime" "J"))))
(defjava "Landroid/media/session/PlaybackState;" "getActiveQueueItemId" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/media/session/PlaybackState;" "activeItemId" "J"))))
(defjava "Landroid/media/session/PlaybackState;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/session/PlaybackState;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/media/session/PlaybackState;" "isActive" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (block switch-1
        (let
          ((%switch-2 (dex-iget this "Landroid/media/session/PlaybackState;" "state" "I")))
          (tagbody
            (dex-sparse-switch %switch-2 ((4 5 9 10 11 6 8 3) case-3) (:default case-4))
            case-3
            (return-from switch-1 1)
            case-4
            (return-from switch-1 0)))))))
(defjava "Landroid/media/session/PlaybackState;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "PlaybackState {state="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/media/session/PlaybackState;" "state" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", position="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(J)Ljava/lang/StringBuilder;"
          (dex-iget-wide this "Landroid/media/session/PlaybackState;" "position" "J"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", speed="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(F)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/media/session/PlaybackState;" "speed" "F"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/media/session/PlaybackState;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/session/PlaybackState;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/media/session/PlaybackState;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/session/PlaybackState;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/PlaybackState$1;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/PlaybackState$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/session/PlaybackState$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/media/session/PlaybackState.java")
(defjava "Landroid/media/session/PlaybackState$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/session/PlaybackState$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/media/session/PlaybackState;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/media/session/PlaybackState;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/media/session/PlaybackState$1;" "newArray" "(I)[Landroid/media/session/PlaybackState;" :ret
  :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/media/session/PlaybackState;" size))))
(defjava-class "Landroid/media/session/PlaybackState$CustomAction;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static :final)
  :source "android/media/session/PlaybackState.java"
  :outer "Landroid/media/session/PlaybackState;")
(defjava-field "Landroid/media/session/PlaybackState$CustomAction;" "action" "Ljava/lang/String;" :type
  :jstring :access
  (:private :final))
(defjava-field "Landroid/media/session/PlaybackState$CustomAction;" "name" "Ljava/lang/CharSequence;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/media/session/PlaybackState$CustomAction;" "icon" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/media/session/PlaybackState$CustomAction;" "extras" "Landroid/os/Bundle;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/media/session/PlaybackState$CustomAction;" "CREATOR" "Landroid/os/Parcelable$Creator;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/media/session/PlaybackState$CustomAction;" "<init>"
  "(Ljava/lang/String;Ljava/lang/CharSequence;ILandroid/os/Bundle;)V"
  :ret :void
  :args ((action :jstring) (name :jobject) (icon :jint) (extras :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/session/PlaybackState$CustomAction;" "action" "Ljava/lang/String;"
      action)
    (dex-iput-object this "Landroid/media/session/PlaybackState$CustomAction;" "name"
      "Ljava/lang/CharSequence;"
      name)
    (dex-iput this "Landroid/media/session/PlaybackState$CustomAction;" "icon" "I" icon)
    (dex-iput-object this "Landroid/media/session/PlaybackState$CustomAction;" "extras" "Landroid/os/Bundle;"
      extras)))
(defjava "Landroid/media/session/PlaybackState$CustomAction;" "getAction" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/session/PlaybackState$CustomAction;" "action" "Ljava/lang/String;"))))
(defjava "Landroid/media/session/PlaybackState$CustomAction;" "getName" "()Ljava/lang/CharSequence;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/session/PlaybackState$CustomAction;" "name"
        "Ljava/lang/CharSequence;"))))
(defjava "Landroid/media/session/PlaybackState$CustomAction;" "getIcon" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/media/session/PlaybackState$CustomAction;" "icon" "I"))))
(defjava "Landroid/media/session/PlaybackState$CustomAction;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/media/session/PlaybackState$CustomAction;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/media/session/PlaybackState$CustomAction;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/media/session/PlaybackState$CustomAction;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret
  :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/media/session/PlaybackState$CustomAction;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/media/session/PlaybackState$CustomAction;" "CREATOR"
      "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/PlaybackState$CustomAction$1;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/PlaybackState$CustomAction$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/media/session/PlaybackState$CustomAction$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/media/session/PlaybackState.java")
(defjava "Landroid/media/session/PlaybackState$CustomAction$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/session/PlaybackState$CustomAction$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/media/session/PlaybackState$CustomAction;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/media/session/PlaybackState$CustomAction;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/media/session/PlaybackState$CustomAction$1;" "newArray"
  "(I)[Landroid/media/session/PlaybackState$CustomAction;"
  :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/media/session/PlaybackState$CustomAction;" size))))
(defjava-class "Landroid/media/session/PlaybackState$CustomAction$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/media/session/PlaybackState.java"
  :outer "Landroid/media/session/PlaybackState$CustomAction;")
(defjava-field "Landroid/media/session/PlaybackState$CustomAction$Builder;" "action" "Ljava/lang/String;" :type
  :jstring :access
  (:private :final))
(defjava-field "Landroid/media/session/PlaybackState$CustomAction$Builder;" "name" "Ljava/lang/CharSequence;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/media/session/PlaybackState$CustomAction$Builder;" "icon" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/media/session/PlaybackState$CustomAction$Builder;" "extras" "Landroid/os/Bundle;"
  :type :jobject
  :access (:private))
(defjava "Landroid/media/session/PlaybackState$CustomAction$Builder;" "<init>"
  "(Ljava/lang/String;Ljava/lang/CharSequence;I)V"
  :ret :void
  :args ((action :jstring) (name :jobject) (icon :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (or (dex-if-eqz action) (dex-if-nez (dex-invoke-virtual action "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "You must specify an action to build a CustomAction."))
          %new-1)))
    (when
      (or
        (dex-if-eqz name)
        (dex-if-eqz (dex-invoke-interface name "Ljava/lang/CharSequence;" "length" "()I")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "You must specify a name to build a CustomAction."))
          %new-2)))
    (when
      (dex-if-eqz icon)
      (dex-throw
        (let
          ((%new-3 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-3 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "You must specify an icon resource id to build a CustomAction."))
          %new-3)))
    (dex-iput-object this "Landroid/media/session/PlaybackState$CustomAction$Builder;" "action"
      "Ljava/lang/String;"
      action)
    (dex-iput-object this "Landroid/media/session/PlaybackState$CustomAction$Builder;" "name"
      "Ljava/lang/CharSequence;"
      name)
    (dex-iput this "Landroid/media/session/PlaybackState$CustomAction$Builder;" "icon" "I" icon)))
(defjava "Landroid/media/session/PlaybackState$CustomAction$Builder;" "setExtras"
  "(Landroid/os/Bundle;)Landroid/media/session/PlaybackState$CustomAction$Builder;"
  :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/session/PlaybackState$CustomAction$Builder;" "extras"
      "Landroid/os/Bundle;"
      extras)
    (return-from method this)))
(defjava "Landroid/media/session/PlaybackState$CustomAction$Builder;" "build"
  "()Landroid/media/session/PlaybackState$CustomAction;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/PlaybackState$CustomAction;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/PlaybackState$CustomAction;" "<init>"
          "(Ljava/lang/String;Ljava/lang/CharSequence;ILandroid/os/Bundle;)V"
          (dex-iget-object this "Landroid/media/session/PlaybackState$CustomAction$Builder;" "action"
            "Ljava/lang/String;")
          (dex-iget-object this "Landroid/media/session/PlaybackState$CustomAction$Builder;" "name"
            "Ljava/lang/CharSequence;")
          (dex-iget this "Landroid/media/session/PlaybackState$CustomAction$Builder;" "icon" "I")
          (dex-iget-object this "Landroid/media/session/PlaybackState$CustomAction$Builder;" "extras"
            "Landroid/os/Bundle;"))
        %new-1))))
(defjava-class "Landroid/media/session/PlaybackState$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/media/session/PlaybackState.java"
  :outer "Landroid/media/session/PlaybackState;")
(defjava-field "Landroid/media/session/PlaybackState$Builder;" "customActions" "Ljava/util/ArrayList;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/media/session/PlaybackState$Builder;" "state" "I" :type :jint :access (:private))
(defjava-field "Landroid/media/session/PlaybackState$Builder;" "position" "J" :type :jlong :access (:private))
(defjava-field "Landroid/media/session/PlaybackState$Builder;" "bufferedPosition" "J" :type :jlong :access
  (:private))
(defjava-field "Landroid/media/session/PlaybackState$Builder;" "actions" "J" :type :jlong :access (:private))
(defjava-field "Landroid/media/session/PlaybackState$Builder;" "updateTime" "J" :type :jlong :access
  (:private))
(defjava-field "Landroid/media/session/PlaybackState$Builder;" "activeItemId" "J" :type :jlong :access
  (:private))
(defjava-field "Landroid/media/session/PlaybackState$Builder;" "speed" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/media/session/PlaybackState$Builder;" "errorMessage" "Ljava/lang/CharSequence;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/media/session/PlaybackState$Builder;" "extras" "Landroid/os/Bundle;" :type :jobject
  :access (:private))
(defjava "Landroid/media/session/PlaybackState$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/session/PlaybackState$Builder;" "customActions"
      "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "activeItemId" "J"
      (dex-int-to-long (dex-sget "Landroid/media/session/MediaSession$QueueItem;" "UNKNOWN_ID" "I")))))
(defjava "Landroid/media/session/PlaybackState$Builder;" "<init>" "(Landroid/media/session/PlaybackState;)V"
  :ret :void
  :args ((from :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/media/session/PlaybackState$Builder;" "customActions"
      "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "activeItemId" "J"
      (dex-int-to-long (dex-sget "Landroid/media/session/MediaSession$QueueItem;" "UNKNOWN_ID" "I")))
    (dex-iput this "Landroid/media/session/PlaybackState$Builder;" "state" "I"
      (dex-iget from "Landroid/media/session/PlaybackState;" "state" "I"))
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "position" "J"
      (dex-iget-wide from "Landroid/media/session/PlaybackState;" "position" "J"))
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "bufferedPosition" "J"
      (dex-iget-wide from "Landroid/media/session/PlaybackState;" "bufferedPosition" "J"))
    (dex-iput this "Landroid/media/session/PlaybackState$Builder;" "speed" "F"
      (dex-iget from "Landroid/media/session/PlaybackState;" "speed" "F"))
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "actions" "J"
      (dex-iget-wide from "Landroid/media/session/PlaybackState;" "actions" "J"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/session/PlaybackState$Builder;" "customActions"
        "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      (dex-iget-object from "Landroid/media/session/PlaybackState;" "customActions" "Ljava/util/ArrayList;"))
    (dex-iput-object this "Landroid/media/session/PlaybackState$Builder;" "errorMessage"
      "Ljava/lang/CharSequence;"
      (dex-iget-object from "Landroid/media/session/PlaybackState;" "errorMessage" "Ljava/lang/CharSequence;"))
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "updateTime" "J"
      (dex-iget-wide from "Landroid/media/session/PlaybackState;" "updateTime" "J"))
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "activeItemId" "J"
      (dex-iget-wide from "Landroid/media/session/PlaybackState;" "activeItemId" "J"))
    (dex-iput-object this "Landroid/media/session/PlaybackState$Builder;" "extras" "Landroid/os/Bundle;"
      (dex-iget-object from "Landroid/media/session/PlaybackState;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/media/session/PlaybackState$Builder;" "setState"
  "(IJFJ)Landroid/media/session/PlaybackState$Builder;"
  :ret :jobject
  :args ((state :jint) (position :jlong) (playback-speed :jfloat) (update-time :jlong))
  :access (:public)
  (block method
    (dex-iput this "Landroid/media/session/PlaybackState$Builder;" "state" "I" state)
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "position" "J" position)
    (dex-iput this "Landroid/media/session/PlaybackState$Builder;" "speed" "F" playback-speed)
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "updateTime" "J" update-time)
    (return-from method this)))
(defjava "Landroid/media/session/PlaybackState$Builder;" "setState"
  "(IJF)Landroid/media/session/PlaybackState$Builder;"
  :ret :jobject
  :args ((state :jint) (position :jlong) (playback-speed :jfloat))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/media/session/PlaybackState$Builder;" "setState"
        "(IJFJ)Landroid/media/session/PlaybackState$Builder;"
        state
        position
        playback-speed
        (dex-invoke-static "Landroid/os/SystemClock;" "elapsedRealtime" "()J")))))
(defjava "Landroid/media/session/PlaybackState$Builder;" "setActions"
  "(J)Landroid/media/session/PlaybackState$Builder;"
  :ret :jobject
  :args ((actions :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "actions" "J" actions)
    (return-from method this)))
(defjava "Landroid/media/session/PlaybackState$Builder;" "addCustomAction"
  "(Ljava/lang/String;Ljava/lang/String;I)Landroid/media/session/PlaybackState$Builder;"
  :ret :jobject
  :args ((action :jstring) (name :jstring) (icon :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/media/session/PlaybackState$Builder;" "addCustomAction"
        "(Landroid/media/session/PlaybackState$CustomAction;)Landroid/media/session/PlaybackState$Builder;"
        (let
          ((%new-1 (dex-new-instance "Landroid/media/session/PlaybackState$CustomAction;")))
          (dex-invoke-direct %new-1 "Landroid/media/session/PlaybackState$CustomAction;" "<init>"
            "(Ljava/lang/String;Ljava/lang/CharSequence;ILandroid/os/Bundle;)V"
            action
            name
            icon
            0)
          %new-1)))))
(defjava "Landroid/media/session/PlaybackState$Builder;" "addCustomAction"
  "(Landroid/media/session/PlaybackState$CustomAction;)Landroid/media/session/PlaybackState$Builder;"
  :ret :jobject
  :args ((custom-action :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz custom-action)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "You may not add a null CustomAction to PlaybackState."))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/media/session/PlaybackState$Builder;" "customActions"
        "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      custom-action)
    (return-from method this)))
(defjava "Landroid/media/session/PlaybackState$Builder;" "setBufferedPosition"
  "(J)Landroid/media/session/PlaybackState$Builder;"
  :ret :jobject
  :args ((buffered-position :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "bufferedPosition" "J"
      buffered-position)
    (return-from method this)))
(defjava "Landroid/media/session/PlaybackState$Builder;" "setActiveQueueItemId"
  "(J)Landroid/media/session/PlaybackState$Builder;"
  :ret :jobject
  :args ((id :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/media/session/PlaybackState$Builder;" "activeItemId" "J" id)
    (return-from method this)))
(defjava "Landroid/media/session/PlaybackState$Builder;" "setErrorMessage"
  "(Ljava/lang/CharSequence;)Landroid/media/session/PlaybackState$Builder;"
  :ret :jobject
  :args ((error :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/session/PlaybackState$Builder;" "errorMessage"
      "Ljava/lang/CharSequence;"
      error)
    (return-from method this)))
(defjava "Landroid/media/session/PlaybackState$Builder;" "setExtras"
  "(Landroid/os/Bundle;)Landroid/media/session/PlaybackState$Builder;"
  :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/media/session/PlaybackState$Builder;" "extras" "Landroid/os/Bundle;" extras)
    (return-from method this)))
(defjava "Landroid/media/session/PlaybackState$Builder;" "build" "()Landroid/media/session/PlaybackState;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/media/session/PlaybackState;")))
        (dex-invoke-direct %new-1 "Landroid/media/session/PlaybackState;" "<init>"
          "(IJJFJJLjava/util/List;JLjava/lang/CharSequence;Landroid/os/Bundle;)V"
          (dex-iget this "Landroid/media/session/PlaybackState$Builder;" "state" "I")
          (dex-iget-wide this "Landroid/media/session/PlaybackState$Builder;" "position" "J")
          (dex-iget-wide this "Landroid/media/session/PlaybackState$Builder;" "updateTime" "J")
          (dex-iget this "Landroid/media/session/PlaybackState$Builder;" "speed" "F")
          (dex-iget-wide this "Landroid/media/session/PlaybackState$Builder;" "bufferedPosition" "J")
          (dex-iget-wide this "Landroid/media/session/PlaybackState$Builder;" "actions" "J")
          (dex-iget-object this "Landroid/media/session/PlaybackState$Builder;" "customActions"
            "Ljava/util/ArrayList;")
          (dex-iget-wide this "Landroid/media/session/PlaybackState$Builder;" "activeItemId" "J")
          (dex-iget-object this "Landroid/media/session/PlaybackState$Builder;" "errorMessage"
            "Ljava/lang/CharSequence;")
          (dex-iget-object this "Landroid/media/session/PlaybackState$Builder;" "extras" "Landroid/os/Bundle;"))
        %new-1))))
(defjava-class "Landroid/media/tv/TvInputManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/media/tv/TvInputManager.java")
(defjava-field "Landroid/media/tv/TvInputManager;" "INPUT_STATE_CONNECTED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/media/tv/TvInputManager;" "INPUT_STATE_CONNECTED_STANDBY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/media/tv/TvInputManager;" "INPUT_STATE_DISCONNECTED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/media/tv/TvInputManager;" "ACTION_SETUP_INPUTS" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.tv.action.SETUP_INPUTS"))
(defjava "Landroid/media/tv/TvInputManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/media/tv/TvInputManager;" "getInputState" "(Ljava/lang/String;)I" :ret :jint :args
  ((input-id :jstring))
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/media/tv/TvInputManager;" "INPUT_STATE_DISCONNECTED" "I"))))
(defjava "Landroid/media/tv/TvInputManager;" "isParentalControlsEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
