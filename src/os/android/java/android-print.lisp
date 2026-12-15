;;;; android-print.lisp - Java classes of android-print, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/print/PageRange;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/print/PageRange.java")
(defjava-field "Landroid/print/PageRange;" "ALL_PAGES" "Landroid/print/PageRange;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/print/PageRange;" "start" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/print/PageRange;" "end" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/print/PageRange;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/print/PageRange;" "<init>" "(II)V" :ret :void :args
  ((start :jint) (end :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-ltz start)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "start cannot be less than zero."))
          %new-1)))
    (when
      (dex-if-ltz end)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "end cannot be less than zero."))
          %new-2)))
    (when
      (dex-if-gt start end)
      (dex-throw
        (let
          ((%new-3 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-3 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "start must be lesser than end."))
          %new-3)))
    (dex-iput this "Landroid/print/PageRange;" "start" "I" start)
    (dex-iput this "Landroid/print/PageRange;" "end" "I" end)))
(defjava "Landroid/print/PageRange;" "getStart" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/PageRange;" "start" "I"))))
(defjava "Landroid/print/PageRange;" "getEnd" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/PageRange;" "end" "I"))))
(defjava "Landroid/print/PageRange;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((r 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (let
                ((%object-1 o))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/print/PageRange;"))
                  (progn (setq r (dex-check-cast "Landroid/print/PageRange;" %object-1)) t)))
              (dex-if-eq
                (dex-iget r "Landroid/print/PageRange;" "start" "I")
                (dex-iget this "Landroid/print/PageRange;" "start" "I")))
            (dex-if-eq
              (dex-iget r "Landroid/print/PageRange;" "end" "I")
              (dex-iget this "Landroid/print/PageRange;" "end" "I"))))))))
(defjava "Landroid/print/PageRange;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-mul-int (dex-iget this "Landroid/print/PageRange;" "start" "I") 31)
        (dex-iget this "Landroid/print/PageRange;" "end" "I")))))
(defjava "Landroid/print/PageRange;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eq this (dex-sget-object "Landroid/print/PageRange;" "ALL_PAGES" "Landroid/print/PageRange;"))
        (dex-const-string "PageRange[<all pages>]")
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "PageRange["))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
            (dex-iget this "Landroid/print/PageRange;" "start" "I"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string " - "))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
            (dex-iget this "Landroid/print/PageRange;" "end" "I"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "]"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava "Landroid/print/PageRange;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/print/PageRange;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/print/PageRange;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/print/PageRange;" "ALL_PAGES" "Landroid/print/PageRange;"
      (let
        ((%new-1 (dex-new-instance "Landroid/print/PageRange;")))
        (dex-invoke-direct %new-1 "Landroid/print/PageRange;" "<init>" "(II)V" 0
          (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I"))
        %new-1))
    (dex-sput-object "Landroid/print/PageRange;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-2 (dex-new-instance "Landroid/print/PageRange$1;")))
        (dex-invoke-direct %new-2 "Landroid/print/PageRange$1;" "<init>" "()V")
        %new-2))))
(defjava-class "Landroid/print/PageRange$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/print/PageRange.java")
(defjava "Landroid/print/PageRange$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/print/PageRange$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/print/PageRange;" :ret
  :jobject :args
  ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/print/PageRange;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/print/PageRange$1;" "newArray" "(I)[Landroid/print/PageRange;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/print/PageRange;" size))))
(defjava-class "Landroid/print/PrintAttributes;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/print/PrintAttributes.java")
(defjava-field "Landroid/print/PrintAttributes;" "COLOR_MODE_MONOCHROME" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/print/PrintAttributes;" "COLOR_MODE_COLOR" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/print/PrintAttributes;" "DUPLEX_MODE_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/print/PrintAttributes;" "DUPLEX_MODE_LONG_EDGE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/print/PrintAttributes;" "DUPLEX_MODE_SHORT_EDGE" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/print/PrintAttributes;" "mediaSize" "Landroid/print/PrintAttributes$MediaSize;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/print/PrintAttributes;" "resolution" "Landroid/print/PrintAttributes$Resolution;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/print/PrintAttributes;" "minMargins" "Landroid/print/PrintAttributes$Margins;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/print/PrintAttributes;" "colorMode" "I" :type :jint :access (:private))
(defjava-field "Landroid/print/PrintAttributes;" "duplexMode" "I" :type :jint :access (:private))
(defjava-field "Landroid/print/PrintAttributes;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/print/PrintAttributes;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/print/PrintAttributes;" "getMediaSize" "()Landroid/print/PrintAttributes$MediaSize;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/print/PrintAttributes;" "mediaSize"
        "Landroid/print/PrintAttributes$MediaSize;"))))
(defjava "Landroid/print/PrintAttributes;" "getResolution" "()Landroid/print/PrintAttributes$Resolution;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/print/PrintAttributes;" "resolution"
        "Landroid/print/PrintAttributes$Resolution;"))))
(defjava "Landroid/print/PrintAttributes;" "getMinMargins" "()Landroid/print/PrintAttributes$Margins;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/print/PrintAttributes;" "minMargins"
        "Landroid/print/PrintAttributes$Margins;"))))
(defjava "Landroid/print/PrintAttributes;" "getColorMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/PrintAttributes;" "colorMode" "I"))))
(defjava "Landroid/print/PrintAttributes;" "getDuplexMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/PrintAttributes;" "duplexMode" "I"))))
(defjava "Landroid/print/PrintAttributes;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                (and
                  (and
                    (let
                      ((%object-1 o))
                      (and
                        (dex-if-nez (dex-instance-of %object-1 "Landroid/print/PrintAttributes;"))
                        (progn (setq a (dex-check-cast "Landroid/print/PrintAttributes;" %object-1)) t)))
                    (dex-if-eq
                      (dex-iget a "Landroid/print/PrintAttributes;" "colorMode" "I")
                      (dex-iget this "Landroid/print/PrintAttributes;" "colorMode" "I")))
                  (dex-if-eq
                    (dex-iget a "Landroid/print/PrintAttributes;" "duplexMode" "I")
                    (dex-iget this "Landroid/print/PrintAttributes;" "duplexMode" "I")))
                (dex-if-nez
                  (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                    (dex-iget-object a "Landroid/print/PrintAttributes;" "mediaSize"
                      "Landroid/print/PrintAttributes$MediaSize;")
                    (dex-iget-object this "Landroid/print/PrintAttributes;" "mediaSize"
                      "Landroid/print/PrintAttributes$MediaSize;"))))
              (dex-if-nez
                (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                  (dex-iget-object a "Landroid/print/PrintAttributes;" "resolution"
                    "Landroid/print/PrintAttributes$Resolution;")
                  (dex-iget-object this "Landroid/print/PrintAttributes;" "resolution"
                    "Landroid/print/PrintAttributes$Resolution;"))))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                (dex-iget-object a "Landroid/print/PrintAttributes;" "minMargins"
                  "Landroid/print/PrintAttributes$Margins;")
                (dex-iget-object this "Landroid/print/PrintAttributes;" "minMargins"
                  "Landroid/print/PrintAttributes$Margins;")))))))))
(defjava "Landroid/print/PrintAttributes;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Objects;" "hash" "([Ljava/lang/Object;)I"
        (let
          ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 5)))
          (dex-aput-object %varargs-1 0
            (dex-iget-object this "Landroid/print/PrintAttributes;" "mediaSize"
              "Landroid/print/PrintAttributes$MediaSize;"))
          (dex-aput-object %varargs-1 1
            (dex-iget-object this "Landroid/print/PrintAttributes;" "resolution"
              "Landroid/print/PrintAttributes$Resolution;"))
          (dex-aput-object %varargs-1 2
            (dex-iget-object this "Landroid/print/PrintAttributes;" "minMargins"
              "Landroid/print/PrintAttributes$Margins;"))
          (dex-aput-object %varargs-1 3
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/print/PrintAttributes;" "colorMode" "I")))
          (dex-aput-object %varargs-1 4
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/print/PrintAttributes;" "duplexMode" "I")))
          %varargs-1)))))
(defjava "Landroid/print/PrintAttributes;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/print/PrintAttributes;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/print/PrintAttributes;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/print/PrintAttributes;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/print/PrintAttributes$1;")))
        (dex-invoke-direct %new-1 "Landroid/print/PrintAttributes$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/print/PrintAttributes$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/print/PrintAttributes.java")
(defjava "Landroid/print/PrintAttributes$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/print/PrintAttributes$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/print/PrintAttributes;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/print/PrintAttributes;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/print/PrintAttributes$1;" "newArray" "(I)[Landroid/print/PrintAttributes;" :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/print/PrintAttributes;" size))))
(defjava-class "Landroid/print/PrintAttributes$MediaSize;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/print/PrintAttributes.java"
  :outer "Landroid/print/PrintAttributes;")
(defjava-field "Landroid/print/PrintAttributes$MediaSize;" "UNKNOWN_PORTRAIT"
  "Landroid/print/PrintAttributes$MediaSize;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/print/PrintAttributes$MediaSize;" "UNKNOWN_LANDSCAPE"
  "Landroid/print/PrintAttributes$MediaSize;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/print/PrintAttributes$MediaSize;" "id" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/print/PrintAttributes$MediaSize;" "label" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/print/PrintAttributes$MediaSize;" "widthMils" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/print/PrintAttributes$MediaSize;" "heightMils" "I" :type :jint :access
  (:private :final))
(defjava "Landroid/print/PrintAttributes$MediaSize;" "<init>" "(Ljava/lang/String;Ljava/lang/String;II)V" :ret
  :void :args
  ((id :jstring) (label :jstring) (width-mils :jint) (height-mils :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-lez width-mils)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "widthMils cannot be less than or equal to zero."))
          %new-1)))
    (when
      (dex-if-lez height-mils)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "heightMils cannot be less than or equal to zero."))
          %new-2)))
    (dex-iput-object this "Landroid/print/PrintAttributes$MediaSize;" "id" "Ljava/lang/String;" id)
    (dex-iput-object this "Landroid/print/PrintAttributes$MediaSize;" "label" "Ljava/lang/String;" label)
    (dex-iput this "Landroid/print/PrintAttributes$MediaSize;" "widthMils" "I" width-mils)
    (dex-iput this "Landroid/print/PrintAttributes$MediaSize;" "heightMils" "I" height-mils)))
(defjava "Landroid/print/PrintAttributes$MediaSize;" "getId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/print/PrintAttributes$MediaSize;" "id" "Ljava/lang/String;"))))
(defjava "Landroid/print/PrintAttributes$MediaSize;" "getLabel"
  "(Landroid/content/pm/PackageManager;)Ljava/lang/String;"
  :ret :jstring
  :args ((package-manager :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/print/PrintAttributes$MediaSize;" "label" "Ljava/lang/String;"))))
(defjava "Landroid/print/PrintAttributes$MediaSize;" "getWidthMils" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "widthMils" "I"))))
(defjava "Landroid/print/PrintAttributes$MediaSize;" "getHeightMils" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "heightMils" "I"))))
(defjava "Landroid/print/PrintAttributes$MediaSize;" "isPortrait" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-ge
          (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "heightMils" "I")
          (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "widthMils" "I"))))))
(defjava "Landroid/print/PrintAttributes$MediaSize;" "asPortrait" "()Landroid/print/PrintAttributes$MediaSize;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-invoke-virtual this "Landroid/print/PrintAttributes$MediaSize;" "isPortrait" "()Z"))
        this
        (let
          ((%new-1 (dex-new-instance "Landroid/print/PrintAttributes$MediaSize;")))
          (dex-invoke-direct %new-1 "Landroid/print/PrintAttributes$MediaSize;" "<init>"
            "(Ljava/lang/String;Ljava/lang/String;II)V"
            (dex-iget-object this "Landroid/print/PrintAttributes$MediaSize;" "id" "Ljava/lang/String;")
            (dex-iget-object this "Landroid/print/PrintAttributes$MediaSize;" "label" "Ljava/lang/String;")
            (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "heightMils" "I")
            (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "widthMils" "I"))
          %new-1)))))
(defjava "Landroid/print/PrintAttributes$MediaSize;" "asLandscape"
  "()Landroid/print/PrintAttributes$MediaSize;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-invoke-virtual this "Landroid/print/PrintAttributes$MediaSize;" "isPortrait" "()Z"))
        (let
          ((%new-1 (dex-new-instance "Landroid/print/PrintAttributes$MediaSize;")))
          (dex-invoke-direct %new-1 "Landroid/print/PrintAttributes$MediaSize;" "<init>"
            "(Ljava/lang/String;Ljava/lang/String;II)V"
            (dex-iget-object this "Landroid/print/PrintAttributes$MediaSize;" "id" "Ljava/lang/String;")
            (dex-iget-object this "Landroid/print/PrintAttributes$MediaSize;" "label" "Ljava/lang/String;")
            (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "heightMils" "I")
            (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "widthMils" "I"))
          %new-1)
        this))))
(defjava "Landroid/print/PrintAttributes$MediaSize;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((m 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (let
                ((%object-1 o))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/print/PrintAttributes$MediaSize;"))
                  (progn (setq m (dex-check-cast "Landroid/print/PrintAttributes$MediaSize;" %object-1)) t)))
              (dex-if-eq
                (dex-iget m "Landroid/print/PrintAttributes$MediaSize;" "widthMils" "I")
                (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "widthMils" "I")))
            (dex-if-eq
              (dex-iget m "Landroid/print/PrintAttributes$MediaSize;" "heightMils" "I")
              (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "heightMils" "I"))))))))
(defjava "Landroid/print/PrintAttributes$MediaSize;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-mul-int (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "widthMils" "I") 31)
        (dex-iget this "Landroid/print/PrintAttributes$MediaSize;" "heightMils" "I")))))
(defjava "Landroid/print/PrintAttributes$MediaSize;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/print/PrintAttributes$MediaSize;" "UNKNOWN_PORTRAIT"
      "Landroid/print/PrintAttributes$MediaSize;"
      (let
        ((%new-1 (dex-new-instance "Landroid/print/PrintAttributes$MediaSize;")))
        (dex-invoke-direct %new-1 "Landroid/print/PrintAttributes$MediaSize;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;II)V"
          (dex-const-string "UNKNOWN_PORTRAIT")
          (dex-const-string "android")
          1
          (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I"))
        %new-1))
    (dex-sput-object "Landroid/print/PrintAttributes$MediaSize;" "UNKNOWN_LANDSCAPE"
      "Landroid/print/PrintAttributes$MediaSize;"
      (let
        ((%new-2 (dex-new-instance "Landroid/print/PrintAttributes$MediaSize;")))
        (dex-invoke-direct %new-2 "Landroid/print/PrintAttributes$MediaSize;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;II)V"
          (dex-const-string "UNKNOWN_LANDSCAPE")
          (dex-const-string "android")
          (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I")
          1)
        %new-2))))
(defjava-class "Landroid/print/PrintAttributes$Resolution;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/print/PrintAttributes.java"
  :outer "Landroid/print/PrintAttributes;")
(defjava-field "Landroid/print/PrintAttributes$Resolution;" "id" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/print/PrintAttributes$Resolution;" "label" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/print/PrintAttributes$Resolution;" "horizontalDpi" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/print/PrintAttributes$Resolution;" "verticalDpi" "I" :type :jint :access
  (:private :final))
(defjava "Landroid/print/PrintAttributes$Resolution;" "<init>" "(Ljava/lang/String;Ljava/lang/String;II)V" :ret
  :void :args
  ((id :jstring) (label :jstring) (horizontal-dpi :jint) (vertical-dpi :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/print/PrintAttributes$Resolution;" "id" "Ljava/lang/String;" id)
    (dex-iput-object this "Landroid/print/PrintAttributes$Resolution;" "label" "Ljava/lang/String;" label)
    (dex-iput this "Landroid/print/PrintAttributes$Resolution;" "horizontalDpi" "I" horizontal-dpi)
    (dex-iput this "Landroid/print/PrintAttributes$Resolution;" "verticalDpi" "I" vertical-dpi)))
(defjava "Landroid/print/PrintAttributes$Resolution;" "getId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/print/PrintAttributes$Resolution;" "id" "Ljava/lang/String;"))))
(defjava "Landroid/print/PrintAttributes$Resolution;" "getLabel" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/print/PrintAttributes$Resolution;" "label" "Ljava/lang/String;"))))
(defjava "Landroid/print/PrintAttributes$Resolution;" "getHorizontalDpi" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/print/PrintAttributes$Resolution;" "horizontalDpi" "I"))))
(defjava "Landroid/print/PrintAttributes$Resolution;" "getVerticalDpi" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/print/PrintAttributes$Resolution;" "verticalDpi" "I"))))
(defjava "Landroid/print/PrintAttributes$Resolution;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((r 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (let
                ((%object-1 o))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/print/PrintAttributes$Resolution;"))
                  (progn (setq r (dex-check-cast "Landroid/print/PrintAttributes$Resolution;" %object-1)) t)))
              (dex-if-eq
                (dex-iget r "Landroid/print/PrintAttributes$Resolution;" "horizontalDpi" "I")
                (dex-iget this "Landroid/print/PrintAttributes$Resolution;" "horizontalDpi" "I")))
            (dex-if-eq
              (dex-iget r "Landroid/print/PrintAttributes$Resolution;" "verticalDpi" "I")
              (dex-iget this "Landroid/print/PrintAttributes$Resolution;" "verticalDpi" "I"))))))))
(defjava "Landroid/print/PrintAttributes$Resolution;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-mul-int (dex-iget this "Landroid/print/PrintAttributes$Resolution;" "horizontalDpi" "I") 31)
        (dex-iget this "Landroid/print/PrintAttributes$Resolution;" "verticalDpi" "I")))))
(defjava-class "Landroid/print/PrintAttributes$Margins;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/print/PrintAttributes.java"
  :outer "Landroid/print/PrintAttributes;")
(defjava-field "Landroid/print/PrintAttributes$Margins;" "NO_MARGINS" "Landroid/print/PrintAttributes$Margins;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/print/PrintAttributes$Margins;" "left" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/print/PrintAttributes$Margins;" "top" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/print/PrintAttributes$Margins;" "right" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/print/PrintAttributes$Margins;" "bottom" "I" :type :jint :access (:private :final))
(defjava "Landroid/print/PrintAttributes$Margins;" "<init>" "(IIII)V" :ret :void :args
  ((left-mils :jint) (top-mils :jint) (right-mils :jint) (bottom-mils :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/print/PrintAttributes$Margins;" "left" "I" left-mils)
    (dex-iput this "Landroid/print/PrintAttributes$Margins;" "top" "I" top-mils)
    (dex-iput this "Landroid/print/PrintAttributes$Margins;" "right" "I" right-mils)
    (dex-iput this "Landroid/print/PrintAttributes$Margins;" "bottom" "I" bottom-mils)))
(defjava "Landroid/print/PrintAttributes$Margins;" "getLeftMils" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/PrintAttributes$Margins;" "left" "I"))))
(defjava "Landroid/print/PrintAttributes$Margins;" "getTopMils" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/PrintAttributes$Margins;" "top" "I"))))
(defjava "Landroid/print/PrintAttributes$Margins;" "getRightMils" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/PrintAttributes$Margins;" "right" "I"))))
(defjava "Landroid/print/PrintAttributes$Margins;" "getBottomMils" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/PrintAttributes$Margins;" "bottom" "I"))))
(defjava "Landroid/print/PrintAttributes$Margins;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((m 0))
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
                      (dex-if-nez (dex-instance-of %object-1 "Landroid/print/PrintAttributes$Margins;"))
                      (progn (setq m (dex-check-cast "Landroid/print/PrintAttributes$Margins;" %object-1)) t)))
                  (dex-if-eq
                    (dex-iget m "Landroid/print/PrintAttributes$Margins;" "left" "I")
                    (dex-iget this "Landroid/print/PrintAttributes$Margins;" "left" "I")))
                (dex-if-eq
                  (dex-iget m "Landroid/print/PrintAttributes$Margins;" "top" "I")
                  (dex-iget this "Landroid/print/PrintAttributes$Margins;" "top" "I")))
              (dex-if-eq
                (dex-iget m "Landroid/print/PrintAttributes$Margins;" "right" "I")
                (dex-iget this "Landroid/print/PrintAttributes$Margins;" "right" "I")))
            (dex-if-eq
              (dex-iget m "Landroid/print/PrintAttributes$Margins;" "bottom" "I")
              (dex-iget this "Landroid/print/PrintAttributes$Margins;" "bottom" "I"))))))))
(defjava "Landroid/print/PrintAttributes$Margins;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Objects;" "hash" "([Ljava/lang/Object;)I"
        (let
          ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 4)))
          (dex-aput-object %varargs-1 0
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/print/PrintAttributes$Margins;" "left" "I")))
          (dex-aput-object %varargs-1 1
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/print/PrintAttributes$Margins;" "top" "I")))
          (dex-aput-object %varargs-1 2
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/print/PrintAttributes$Margins;" "right" "I")))
          (dex-aput-object %varargs-1 3
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Landroid/print/PrintAttributes$Margins;" "bottom" "I")))
          %varargs-1)))))
(defjava "Landroid/print/PrintAttributes$Margins;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/print/PrintAttributes$Margins;" "NO_MARGINS"
      "Landroid/print/PrintAttributes$Margins;"
      (let
        ((%new-1 (dex-new-instance "Landroid/print/PrintAttributes$Margins;")))
        (dex-invoke-direct %new-1 "Landroid/print/PrintAttributes$Margins;" "<init>" "(IIII)V" 0 0 0 0)
        %new-1))))
(defjava-class "Landroid/print/PrintAttributes$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/print/PrintAttributes.java"
  :outer "Landroid/print/PrintAttributes;")
(defjava-field "Landroid/print/PrintAttributes$Builder;" "attributes" "Landroid/print/PrintAttributes;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/print/PrintAttributes$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/print/PrintAttributes$Builder;" "attributes"
      "Landroid/print/PrintAttributes;"
      (let
        ((%new-1 (dex-new-instance "Landroid/print/PrintAttributes;")))
        (dex-invoke-direct %new-1 "Landroid/print/PrintAttributes;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/print/PrintAttributes$Builder;" "setMediaSize"
  "(Landroid/print/PrintAttributes$MediaSize;)Landroid/print/PrintAttributes$Builder;"
  :ret :jobject
  :args ((media-size :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/print/PrintAttributes$Builder;" "attributes" "Landroid/print/PrintAttributes;")))
      (dex-iput-object %object-1 "Landroid/print/PrintAttributes;" "mediaSize"
        "Landroid/print/PrintAttributes$MediaSize;"
        media-size))
    (return-from method this)))
(defjava "Landroid/print/PrintAttributes$Builder;" "setResolution"
  "(Landroid/print/PrintAttributes$Resolution;)Landroid/print/PrintAttributes$Builder;"
  :ret :jobject
  :args ((resolution :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/print/PrintAttributes$Builder;" "attributes" "Landroid/print/PrintAttributes;")))
      (dex-iput-object %object-1 "Landroid/print/PrintAttributes;" "resolution"
        "Landroid/print/PrintAttributes$Resolution;"
        resolution))
    (return-from method this)))
(defjava "Landroid/print/PrintAttributes$Builder;" "setMinMargins"
  "(Landroid/print/PrintAttributes$Margins;)Landroid/print/PrintAttributes$Builder;"
  :ret :jobject
  :args ((margins :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/print/PrintAttributes$Builder;" "attributes" "Landroid/print/PrintAttributes;")))
      (dex-iput-object %object-1 "Landroid/print/PrintAttributes;" "minMargins"
        "Landroid/print/PrintAttributes$Margins;"
        margins))
    (return-from method this)))
(defjava "Landroid/print/PrintAttributes$Builder;" "setColorMode" "(I)Landroid/print/PrintAttributes$Builder;"
  :ret :jobject
  :args ((color-mode :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/print/PrintAttributes$Builder;" "attributes" "Landroid/print/PrintAttributes;")))
      (dex-iput %object-1 "Landroid/print/PrintAttributes;" "colorMode" "I" color-mode))
    (return-from method this)))
(defjava "Landroid/print/PrintAttributes$Builder;" "setDuplexMode" "(I)Landroid/print/PrintAttributes$Builder;"
  :ret :jobject
  :args ((duplex-mode :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/print/PrintAttributes$Builder;" "attributes" "Landroid/print/PrintAttributes;")))
      (dex-iput %object-1 "Landroid/print/PrintAttributes;" "duplexMode" "I" duplex-mode))
    (return-from method this)))
(defjava "Landroid/print/PrintAttributes$Builder;" "build" "()Landroid/print/PrintAttributes;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/print/PrintAttributes;"))) (dex-invoke-direct %new-1 "Landroid/print/PrintAttributes;" "<init>" "()V") %new-1)))
      (dex-iput-object a "Landroid/print/PrintAttributes;" "mediaSize"
        "Landroid/print/PrintAttributes$MediaSize;"
        (dex-iget-object
          (dex-iget-object this "Landroid/print/PrintAttributes$Builder;" "attributes"
            "Landroid/print/PrintAttributes;")
          "Landroid/print/PrintAttributes;"
          "mediaSize"
          "Landroid/print/PrintAttributes$MediaSize;"))
      (dex-iput-object a "Landroid/print/PrintAttributes;" "resolution"
        "Landroid/print/PrintAttributes$Resolution;"
        (dex-iget-object
          (dex-iget-object this "Landroid/print/PrintAttributes$Builder;" "attributes"
            "Landroid/print/PrintAttributes;")
          "Landroid/print/PrintAttributes;"
          "resolution"
          "Landroid/print/PrintAttributes$Resolution;"))
      (dex-iput-object a "Landroid/print/PrintAttributes;" "minMargins"
        "Landroid/print/PrintAttributes$Margins;"
        (dex-iget-object
          (dex-iget-object this "Landroid/print/PrintAttributes$Builder;" "attributes"
            "Landroid/print/PrintAttributes;")
          "Landroid/print/PrintAttributes;"
          "minMargins"
          "Landroid/print/PrintAttributes$Margins;"))
      (dex-iput a "Landroid/print/PrintAttributes;" "colorMode" "I"
        (dex-iget
          (dex-iget-object this "Landroid/print/PrintAttributes$Builder;" "attributes"
            "Landroid/print/PrintAttributes;")
          "Landroid/print/PrintAttributes;"
          "colorMode"
          "I"))
      (dex-iput a "Landroid/print/PrintAttributes;" "duplexMode" "I"
        (dex-iget
          (dex-iget-object this "Landroid/print/PrintAttributes$Builder;" "attributes"
            "Landroid/print/PrintAttributes;")
          "Landroid/print/PrintAttributes;"
          "duplexMode"
          "I"))
      (return-from method a))))
(defjava-class "Landroid/print/PrintDocumentAdapter;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/print/PrintDocumentAdapter.java")
(defjava-field "Landroid/print/PrintDocumentAdapter;" "EXTRA_PRINT_PREVIEW" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "EXTRA_PRINT_PREVIEW"))
(defjava "Landroid/print/PrintDocumentAdapter;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/print/PrintDocumentAdapter;" "onStart" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/print/PrintDocumentAdapter;" "onLayout"
  "(Landroid/print/PrintAttributes;Landroid/print/PrintAttributes;Landroid/os/CancellationSignal;Landroid/print/PrintDocumentAdapter$LayoutResultCallback;Landroid/os/Bundle;)V"
  :ret :void
  :args ((old-attributes :jobject)
          (new-attributes :jobject)
          (cancellation-signal :jobject)
          (callback :jobject)
          (extras :jobject))
  :access (:public :abstract))
(defjava "Landroid/print/PrintDocumentAdapter;" "onWrite"
  "([Landroid/print/PageRange;Landroid/os/ParcelFileDescriptor;Landroid/os/CancellationSignal;Landroid/print/PrintDocumentAdapter$WriteResultCallback;)V"
  :ret :void
  :args ((pages :jarray) (destination :jobject) (cancellation-signal :jobject) (callback :jobject))
  :access (:public :abstract))
(defjava "Landroid/print/PrintDocumentAdapter;" "onFinish" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/print/PrintDocumentAdapter$LayoutResultCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/print/PrintDocumentAdapter.java"
  :outer "Landroid/print/PrintDocumentAdapter;")
(defjava "Landroid/print/PrintDocumentAdapter$LayoutResultCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/print/PrintDocumentAdapter$LayoutResultCallback;" "onLayoutFinished"
  "(Landroid/print/PrintDocumentInfo;Z)V"
  :ret :void
  :args ((info :jobject) (changed :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/print/PrintDocumentAdapter$LayoutResultCallback;" "onLayoutFailed"
  "(Ljava/lang/CharSequence;)V"
  :ret :void
  :args ((error :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/print/PrintDocumentAdapter$LayoutResultCallback;" "onLayoutCancelled" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/print/PrintDocumentAdapter$WriteResultCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/print/PrintDocumentAdapter.java"
  :outer "Landroid/print/PrintDocumentAdapter;")
(defjava "Landroid/print/PrintDocumentAdapter$WriteResultCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/print/PrintDocumentAdapter$WriteResultCallback;" "onWriteFinished"
  "([Landroid/print/PageRange;)V"
  :ret :void
  :args ((pages :jarray))
  :access (:public)
  (block method))
(defjava "Landroid/print/PrintDocumentAdapter$WriteResultCallback;" "onWriteFailed"
  "(Ljava/lang/CharSequence;)V"
  :ret :void
  :args ((error :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/print/PrintDocumentAdapter$WriteResultCallback;" "onWriteCancelled" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/print/PrintDocumentInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/print/PrintDocumentInfo.java")
(defjava-field "Landroid/print/PrintDocumentInfo;" "PAGE_COUNT_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/print/PrintDocumentInfo;" "CONTENT_TYPE_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/print/PrintDocumentInfo;" "CONTENT_TYPE_DOCUMENT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/print/PrintDocumentInfo;" "CONTENT_TYPE_PHOTO" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/print/PrintDocumentInfo;" "name" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/print/PrintDocumentInfo;" "pageCount" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/print/PrintDocumentInfo;" "contentType" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/print/PrintDocumentInfo;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/print/PrintDocumentInfo;" "<init>" "(Ljava/lang/String;II)V" :ret :void :args
  ((name :jstring) (page-count :jint) (content-type :jint))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/print/PrintDocumentInfo;" "name" "Ljava/lang/String;" name)
    (dex-iput this "Landroid/print/PrintDocumentInfo;" "pageCount" "I" page-count)
    (dex-iput this "Landroid/print/PrintDocumentInfo;" "contentType" "I" content-type)))
(defjava "Landroid/print/PrintDocumentInfo;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/print/PrintDocumentInfo;" "name" "Ljava/lang/String;"))))
(defjava "Landroid/print/PrintDocumentInfo;" "getPageCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/PrintDocumentInfo;" "pageCount" "I"))))
(defjava "Landroid/print/PrintDocumentInfo;" "getContentType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/PrintDocumentInfo;" "contentType" "I"))))
(defjava "Landroid/print/PrintDocumentInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/print/PrintDocumentInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/print/PrintDocumentInfo;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/print/PrintDocumentInfo;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/print/PrintDocumentInfo$1;")))
        (dex-invoke-direct %new-1 "Landroid/print/PrintDocumentInfo$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/print/PrintDocumentInfo$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/print/PrintDocumentInfo.java")
(defjava "Landroid/print/PrintDocumentInfo$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/print/PrintDocumentInfo$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/print/PrintDocumentInfo;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/print/PrintDocumentInfo;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/print/PrintDocumentInfo$1;" "newArray" "(I)[Landroid/print/PrintDocumentInfo;" :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/print/PrintDocumentInfo;" size))))
(defjava-class "Landroid/print/PrintDocumentInfo$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/print/PrintDocumentInfo.java"
  :outer "Landroid/print/PrintDocumentInfo;")
(defjava-field "Landroid/print/PrintDocumentInfo$Builder;" "name" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/print/PrintDocumentInfo$Builder;" "pageCount" "I" :type :jint :access (:private))
(defjava-field "Landroid/print/PrintDocumentInfo$Builder;" "contentType" "I" :type :jint :access (:private))
(defjava "Landroid/print/PrintDocumentInfo$Builder;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/print/PrintDocumentInfo$Builder;" "pageCount" "I"
      (dex-sget "Landroid/print/PrintDocumentInfo;" "PAGE_COUNT_UNKNOWN" "I"))
    (dex-iput this "Landroid/print/PrintDocumentInfo$Builder;" "contentType" "I"
      (dex-sget "Landroid/print/PrintDocumentInfo;" "CONTENT_TYPE_DOCUMENT" "I"))
    (when
      (or (dex-if-eqz name) (dex-if-nez (dex-invoke-virtual name "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "name cannot be empty"))
          %new-1)))
    (dex-iput-object this "Landroid/print/PrintDocumentInfo$Builder;" "name" "Ljava/lang/String;" name)))
(defjava "Landroid/print/PrintDocumentInfo$Builder;" "setPageCount"
  "(I)Landroid/print/PrintDocumentInfo$Builder;"
  :ret :jobject
  :args ((page-count :jint))
  :access (:public)
  (block method
    (when
      (and
        (dex-if-ltz page-count)
        (dex-if-ne page-count (dex-sget "Landroid/print/PrintDocumentInfo;" "PAGE_COUNT_UNKNOWN" "I")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "pageCount must be greater than or equal to zero or PAGE_COUNT_UNKNOWN"))
          %new-1)))
    (dex-iput this "Landroid/print/PrintDocumentInfo$Builder;" "pageCount" "I" page-count)
    (return-from method this)))
(defjava "Landroid/print/PrintDocumentInfo$Builder;" "setContentType"
  "(I)Landroid/print/PrintDocumentInfo$Builder;"
  :ret :jobject
  :args ((type :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/print/PrintDocumentInfo$Builder;" "contentType" "I" type)
    (return-from method this)))
(defjava "Landroid/print/PrintDocumentInfo$Builder;" "build" "()Landroid/print/PrintDocumentInfo;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/print/PrintDocumentInfo;")))
        (dex-invoke-direct %new-1 "Landroid/print/PrintDocumentInfo;" "<init>" "(Ljava/lang/String;II)V"
          (dex-iget-object this "Landroid/print/PrintDocumentInfo$Builder;" "name" "Ljava/lang/String;")
          (dex-iget this "Landroid/print/PrintDocumentInfo$Builder;" "pageCount" "I")
          (dex-iget this "Landroid/print/PrintDocumentInfo$Builder;" "contentType" "I"))
        %new-1))))
(defjava-class "Landroid/print/PrintJob;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/print/PrintJob.java")
(defjava "Landroid/print/PrintJob;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/print/PrintManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/print/PrintManager.java")
(defjava "Landroid/print/PrintManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/print/PrintManager;" "print"
  "(Ljava/lang/String;Landroid/print/PrintDocumentAdapter;Landroid/print/PrintAttributes;)Landroid/print/PrintJob;"
  :ret :jobject
  :args ((print-job-name :jstring) (document-adapter :jobject) (attributes :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/print/pdf/PrintedPdfDocument;" :super "Landroid/graphics/pdf/PdfDocument;" :access
  (:public)
  :source "android/print/pdf/PrintedPdfDocument.java")
(defjava-field "Landroid/print/pdf/PrintedPdfDocument;" "width" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/print/pdf/PrintedPdfDocument;" "height" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/print/pdf/PrintedPdfDocument;" "content" "Landroid/graphics/Rect;" :type :jobject
  :access (:private :final))
(defjava "Landroid/print/pdf/PrintedPdfDocument;" "<init>"
  "(Landroid/content/Context;Landroid/print/PrintAttributes;)V"
  :ret :void
  :args ((context :jobject) (attributes :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/graphics/pdf/PdfDocument;" "<init>" "()V")
    (let
      ((size (dex-invoke-virtual attributes "Landroid/print/PrintAttributes;" "getMediaSize" "()Landroid/print/PrintAttributes$MediaSize;")))
      (let
        ((margins (dex-invoke-virtual attributes "Landroid/print/PrintAttributes;" "getMinMargins" "()Landroid/print/PrintAttributes$Margins;")))
        (dex-iput this "Landroid/print/pdf/PrintedPdfDocument;" "width" "I"
          (dex-invoke-static "Landroid/print/pdf/PrintedPdfDocument;" "points" "(I)I"
            (dex-invoke-virtual size "Landroid/print/PrintAttributes$MediaSize;" "getWidthMils" "()I")))
        (dex-iput this "Landroid/print/pdf/PrintedPdfDocument;" "height" "I"
          (dex-invoke-static "Landroid/print/pdf/PrintedPdfDocument;" "points" "(I)I"
            (dex-invoke-virtual size "Landroid/print/PrintAttributes$MediaSize;" "getHeightMils" "()I")))
        (dex-iput-object this "Landroid/print/pdf/PrintedPdfDocument;" "content" "Landroid/graphics/Rect;"
          (if
            (dex-if-eqz margins)
            (let
              ((%new-1 (dex-new-instance "Landroid/graphics/Rect;")))
              (dex-invoke-direct %new-1 "Landroid/graphics/Rect;" "<init>" "(IIII)V" 0 0
                (dex-iget this "Landroid/print/pdf/PrintedPdfDocument;" "width" "I")
                (dex-iget this "Landroid/print/pdf/PrintedPdfDocument;" "height" "I"))
              %new-1)
            (let
              ((%new-2 (dex-new-instance "Landroid/graphics/Rect;")))
              (dex-invoke-direct %new-2 "Landroid/graphics/Rect;" "<init>" "(IIII)V"
                (dex-invoke-static "Landroid/print/pdf/PrintedPdfDocument;" "points" "(I)I"
                  (dex-invoke-virtual margins "Landroid/print/PrintAttributes$Margins;" "getLeftMils" "()I"))
                (dex-invoke-static "Landroid/print/pdf/PrintedPdfDocument;" "points" "(I)I"
                  (dex-invoke-virtual margins "Landroid/print/PrintAttributes$Margins;" "getTopMils" "()I"))
                (dex-sub-int
                  (dex-iget this "Landroid/print/pdf/PrintedPdfDocument;" "width" "I")
                  (dex-invoke-static "Landroid/print/pdf/PrintedPdfDocument;" "points" "(I)I"
                    (dex-invoke-virtual margins "Landroid/print/PrintAttributes$Margins;" "getRightMils" "()I")))
                (dex-sub-int
                  (dex-iget this "Landroid/print/pdf/PrintedPdfDocument;" "height" "I")
                  (dex-invoke-static "Landroid/print/pdf/PrintedPdfDocument;" "points" "(I)I"
                    (dex-invoke-virtual margins "Landroid/print/PrintAttributes$Margins;" "getBottomMils" "()I"))))
              %new-2)))))))
(defjava "Landroid/print/pdf/PrintedPdfDocument;" "points" "(I)I" :ret :jint :args
  ((mils :jint))
  :access (:private :static)
  (block method
    (return-from method
      (dex-long-to-int (dex-div-long (dex-mul-long (dex-int-to-long mils) 72) (dex-int-to-long 1000))))))
(defjava "Landroid/print/pdf/PrintedPdfDocument;" "startPage" "(I)Landroid/graphics/pdf/PdfDocument$Page;" :ret
  :jobject :args
  ((page-number :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/print/pdf/PrintedPdfDocument;" "startPage"
        "(Landroid/graphics/pdf/PdfDocument$PageInfo;)Landroid/graphics/pdf/PdfDocument$Page;"
        (dex-invoke-virtual
          (dex-invoke-virtual
            (let
              ((%new-1 (dex-new-instance "Landroid/graphics/pdf/PdfDocument$PageInfo$Builder;")))
              (dex-invoke-direct %new-1 "Landroid/graphics/pdf/PdfDocument$PageInfo$Builder;" "<init>" "(III)V"
                (dex-iget this "Landroid/print/pdf/PrintedPdfDocument;" "width" "I")
                (dex-iget this "Landroid/print/pdf/PrintedPdfDocument;" "height" "I")
                page-number)
              %new-1)
            "Landroid/graphics/pdf/PdfDocument$PageInfo$Builder;"
            "setContentRect"
            "(Landroid/graphics/Rect;)Landroid/graphics/pdf/PdfDocument$PageInfo$Builder;"
            (dex-iget-object this "Landroid/print/pdf/PrintedPdfDocument;" "content" "Landroid/graphics/Rect;"))
          "Landroid/graphics/pdf/PdfDocument$PageInfo$Builder;"
          "create"
          "()Landroid/graphics/pdf/PdfDocument$PageInfo;")))))
(defjava "Landroid/print/pdf/PrintedPdfDocument;" "getPageWidth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/pdf/PrintedPdfDocument;" "width" "I"))))
(defjava "Landroid/print/pdf/PrintedPdfDocument;" "getPageHeight" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/print/pdf/PrintedPdfDocument;" "height" "I"))))
(defjava "Landroid/print/pdf/PrintedPdfDocument;" "getPageContentRect" "()Landroid/graphics/Rect;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/print/pdf/PrintedPdfDocument;" "content" "Landroid/graphics/Rect;"))))
