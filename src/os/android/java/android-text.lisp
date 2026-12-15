;;;; android-text.lisp - Java classes of android-text, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/text/AndroidCharacter;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/text/AndroidCharacter.java")
(defjava-field "Landroid/text/AndroidCharacter;" "EAST_ASIAN_WIDTH_NEUTRAL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/text/AndroidCharacter;" "EAST_ASIAN_WIDTH_AMBIGUOUS" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/AndroidCharacter;" "EAST_ASIAN_WIDTH_HALF_WIDTH" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/text/AndroidCharacter;" "EAST_ASIAN_WIDTH_FULL_WIDTH" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/text/AndroidCharacter;" "EAST_ASIAN_WIDTH_NARROW" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/text/AndroidCharacter;" "EAST_ASIAN_WIDTH_WIDE" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/text/AndroidCharacter;" "MIRRORS" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string
           (dex-utf16 40 41 60 62 91 93 123 125 171 187 8249 8250 8261 8262 8317 8318 8333 8334 8804 8805 8712
             8715
             8834
             8835
             8838
             8839
             9001
             9002
             10214
             10215
             10216
             10217
             10218
             10219
             12296
             12297
             12298
             12299
             12300
             12301
             12302
             12303
             12304
             12305
             12308
             12309
             12310
             12311
             12312
             12313
             12314
             12315
             65288
             65289
             65308
             65310
             65339
             65341
             65371
             65373
             65375
             65376
             65378
             65379)))
(defjava "Landroid/text/AndroidCharacter;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/AndroidCharacter;" "getMirror" "(C)C" :ret :jchar :args
  ((ch :jchar))
  :access (:public :static)
  (block method
    (let
      ((i (dex-invoke-virtual (dex-sget-object "Landroid/text/AndroidCharacter;" "MIRRORS" "Ljava/lang/String;") "Ljava/lang/String;" "indexOf" "(I)I" ch)))
      (return-from method
        (if
          (dex-if-ltz i)
          ch
          (dex-invoke-virtual
            (dex-sget-object "Landroid/text/AndroidCharacter;" "MIRRORS" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "charAt"
            "(I)C"
            (dex-xor-int i 1)))))))
(defjava "Landroid/text/AndroidCharacter;" "mirror" "([CII)Z" :ret :jboolean :args
  ((text :jarray) (start :jint) (count :jint))
  :access (:public :static)
  (block method
    (let
      ((changed 0))
      (let*
        ((i start))
        (block break-1
          (loop
            (unless (dex-if-lt i (dex-add-int start count)) (return-from break-1))
            (block continue-2
              (let
                ((m (dex-invoke-static "Landroid/text/AndroidCharacter;" "getMirror" "(C)C" (dex-aget-char text i))))
                (when
                  (dex-if-ne m (dex-aget-char text i))
                  (progn
                    (let* ((%array-3 text) (%index-4 i)) (dex-aput-char %array-3 %index-4 m))
                    (setq changed 1)))))
            (setq i (dex-add-int i 1)))))
      (return-from method changed))))
(defjava-class "Landroid/text/Annotation;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/ParcelableSpan;")
  :access (:public)
  :source "android/text/Annotation.java")
(defjava-field "Landroid/text/Annotation;" "key" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/text/Annotation;" "value" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/text/Annotation;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((key :jstring) (value :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/Annotation;" "key" "Ljava/lang/String;" key)
    (dex-iput-object this "Landroid/text/Annotation;" "value" "Ljava/lang/String;" value)))
(defjava "Landroid/text/Annotation;" "getKey" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/text/Annotation;" "key" "Ljava/lang/String;"))))
(defjava "Landroid/text/Annotation;" "getValue" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/text/Annotation;" "value" "Ljava/lang/String;"))))
(defjava "Landroid/text/Annotation;" "getSpanTypeId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 18)))
(defjava "Landroid/text/Annotation;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/text/Annotation;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/text/Annotation;" "key" "Ljava/lang/String;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/text/Annotation;" "value" "Ljava/lang/String;"))))
(defjava-class "Landroid/text/BoringLayout;" :super "Landroid/text/Layout;" :access
  (:public)
  :source "android/text/BoringLayout.java")
(defjava "Landroid/text/BoringLayout;" "<init>"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFLandroid/text/BoringLayout$Metrics;Z)V"
  :ret :void
  :args ((source :jobject)
          (paint :jobject)
          (outerwidth :jint)
          (align :jobject)
          (spacing-mult :jfloat)
          (spacing-add :jfloat)
          (metrics :jobject)
          (include-pad :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/BoringLayout;" "<init>"
      "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFLandroid/text/BoringLayout$Metrics;ZLandroid/text/TextUtils$TruncateAt;I)V"
      source
      paint
      outerwidth
      align
      spacing-mult
      spacing-add
      metrics
      include-pad
      0
      outerwidth)))
(defjava "Landroid/text/BoringLayout;" "<init>"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFLandroid/text/BoringLayout$Metrics;ZLandroid/text/TextUtils$TruncateAt;I)V"
  :ret :void
  :args ((source :jobject)
          (paint :jobject)
          (outerwidth :jint)
          (align :jobject)
          (spacing-mult :jfloat)
          (spacing-add :jfloat)
          (metrics :jobject)
          (include-pad :jboolean)
          (ellipsize :jobject)
          (ellipsized-width :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/Layout;" "<init>"
      "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FF)V"
      source
      paint
      outerwidth
      align
      spacing-mult
      spacing-add)
    (dex-invoke-virtual this "Landroid/text/BoringLayout;" "generate"
      "(IIILandroid/text/TextUtils$TruncateAt;IZ[I[I)V"
      0
      (dex-invoke-interface source "Ljava/lang/CharSequence;" "length" "()I")
      1
      ellipsize
      ellipsized-width
      include-pad
      0
      0)))
(defjava "Landroid/text/BoringLayout;" "<init>"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFLandroid/text/BoringLayout$Metrics;ZLandroid/text/TextUtils$TruncateAt;IZ)V"
  :ret :void
  :args ((source :jobject)
          (paint :jobject)
          (outer-width :jint)
          (align :jobject)
          (spacing-mult :jfloat)
          (spacing-add :jfloat)
          (metrics :jobject)
          (include-pad :jboolean)
          (ellipsize :jobject)
          (ellipsized-width :jint)
          (use-fallback-line-spacing :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/BoringLayout;" "<init>"
      "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFLandroid/text/BoringLayout$Metrics;ZLandroid/text/TextUtils$TruncateAt;I)V"
      source
      paint
      outer-width
      align
      spacing-mult
      spacing-add
      metrics
      include-pad
      ellipsize
      ellipsized-width)))
(defjava "Landroid/text/BoringLayout;" "make"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFLandroid/text/BoringLayout$Metrics;Z)Landroid/text/BoringLayout;"
  :ret :jobject
  :args ((source :jobject)
          (paint :jobject)
          (outer-width :jint)
          (align :jobject)
          (spacing-mult :jfloat)
          (spacing-add :jfloat)
          (metrics :jobject)
          (include-pad :jboolean))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/text/BoringLayout;")))
        (dex-invoke-direct %new-1 "Landroid/text/BoringLayout;" "<init>"
          "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFLandroid/text/BoringLayout$Metrics;Z)V"
          source
          paint
          outer-width
          align
          spacing-mult
          spacing-add
          metrics
          include-pad)
        %new-1))))
(defjava "Landroid/text/BoringLayout;" "isBoring"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;)Landroid/text/BoringLayout$Metrics;"
  :ret :jobject
  :args ((text :jobject) (paint :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/BoringLayout;" "isBoring"
        "(Ljava/lang/CharSequence;Landroid/text/TextPaint;Landroid/text/BoringLayout$Metrics;)Landroid/text/BoringLayout$Metrics;"
        text
        paint
        0))))
(defjava "Landroid/text/BoringLayout;" "isBoring"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;Landroid/text/BoringLayout$Metrics;)Landroid/text/BoringLayout$Metrics;"
  :ret :jobject
  :args ((text :jobject) (paint :jobject) (metrics :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/BoringLayout;" "isBoring"
        "(Ljava/lang/CharSequence;Landroid/text/TextPaint;Landroid/text/TextDirectionHeuristic;ZLandroid/text/BoringLayout$Metrics;)Landroid/text/BoringLayout$Metrics;"
        text
        paint
        (dex-sget-object "Landroid/text/TextDirectionHeuristics;" "FIRSTSTRONG_LTR"
          "Landroid/text/TextDirectionHeuristic;")
        0
        metrics))))
(defjava "Landroid/text/BoringLayout;" "isBoring"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;Landroid/text/TextDirectionHeuristic;Landroid/text/BoringLayout$Metrics;)Landroid/text/BoringLayout$Metrics;"
  :ret :jobject
  :args ((text :jobject) (paint :jobject) (text-dir :jobject) (metrics :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/BoringLayout;" "isBoring"
        "(Ljava/lang/CharSequence;Landroid/text/TextPaint;Landroid/text/TextDirectionHeuristic;ZLandroid/text/BoringLayout$Metrics;)Landroid/text/BoringLayout$Metrics;"
        text
        paint
        text-dir
        0
        metrics))))
(defjava "Landroid/text/BoringLayout;" "isBoring"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;Landroid/text/TextDirectionHeuristic;ZLandroid/text/BoringLayout$Metrics;)Landroid/text/BoringLayout$Metrics;"
  :ret :jobject
  :args ((text :jobject)
          (paint :jobject)
          (text-dir :jobject)
          (use-fallback-line-spacing :jboolean)
          (metrics :jobject))
  :access (:public :static)
  (let
    ((s 0) (s-2 0))
    (block method
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless
              (dex-if-lt i (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I"))
              (return-from break-1))
            (block continue-2
              (let
                ((c (dex-invoke-interface text "Ljava/lang/CharSequence;" "charAt" "(I)C" i)))
                (when
                  (or
                    (or
                      (or (or (dex-if-eq c 10) (dex-if-eq c 9)) (and (dex-if-ge c 1424) (dex-if-le c 2303)))
                      (and (dex-if-ge c 55296) (dex-if-le c 57343)))
                    (and (dex-if-ge c 64285) (dex-if-le c 65276)))
                  (return-from method 0))))
            (setq i (dex-add-int i 1)))))
      (when
        (and
          (let
            ((%object-4 text))
            (and
              (dex-if-nez (dex-instance-of %object-4 "Landroid/text/Spanned;"))
              (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-4)) t)))
          (dex-if-gtz
            (dex-array-length
              (dex-check-cast "[Landroid/text/style/ParagraphStyle;"
                (dex-invoke-interface s "Landroid/text/Spanned;" "getSpans"
                  "(IILjava/lang/Class;)[Ljava/lang/Object;"
                  0
                  (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I")
                  (dex-const-class "Landroid/text/style/ParagraphStyle;"))))))
        (return-from method 0))
      (when
        (and
          (let
            ((%object-5 text))
            (and
              (dex-if-nez (dex-instance-of %object-5 "Landroid/text/Spanned;"))
              (progn (setq s-2 (dex-check-cast "Landroid/text/Spanned;" %object-5)) t)))
          (dex-if-gtz
            (dex-array-length
              (dex-check-cast "[Landroid/text/style/MetricAffectingSpan;"
                (dex-invoke-interface s-2 "Landroid/text/Spanned;" "getSpans"
                  "(IILjava/lang/Class;)[Ljava/lang/Object;"
                  0
                  (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I")
                  (dex-const-class "Landroid/text/style/MetricAffectingSpan;"))))))
        (return-from method 0))
      (let
        ((m (if (dex-if-nez metrics) metrics (let ((%new-6 (dex-new-instance "Landroid/text/BoringLayout$Metrics;"))) (dex-invoke-direct %new-6 "Landroid/text/BoringLayout$Metrics;" "<init>" "()V") %new-6))))
        (dex-invoke-virtual paint "Landroid/text/TextPaint;" "getFontMetricsInt"
          "(Landroid/graphics/Paint$FontMetricsInt;)I"
          m)
        (dex-iput m "Landroid/text/BoringLayout$Metrics;" "width" "I"
          (dex-double-to-int
            (dex-invoke-static "Ljava/lang/Math;" "ceil" "(D)D"
              (dex-float-to-double
                (dex-invoke-virtual paint "Landroid/text/TextPaint;" "measureText"
                  "(Ljava/lang/CharSequence;II)F"
                  text
                  0
                  (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I"))))))
        (return-from method m)))))
(defjava "Landroid/text/BoringLayout;" "isBoring"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;Landroid/text/TextDirectionHeuristic;ZLandroid/graphics/Paint$FontMetrics;Landroid/text/BoringLayout$Metrics;)Landroid/text/BoringLayout$Metrics;"
  :ret :jobject
  :args ((text :jobject)
          (paint :jobject)
          (text-dir :jobject)
          (use-fallback-line-spacing :jboolean)
          (minimum-font-metrics :jobject)
          (metrics :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/BoringLayout;" "isBoring"
        "(Ljava/lang/CharSequence;Landroid/text/TextPaint;Landroid/text/TextDirectionHeuristic;ZLandroid/text/BoringLayout$Metrics;)Landroid/text/BoringLayout$Metrics;"
        text
        paint
        text-dir
        use-fallback-line-spacing
        metrics))))
(defjava-class "Landroid/text/BoringLayout$Metrics;" :super "Landroid/graphics/Paint$FontMetricsInt;" :access
  (:public :static)
  :source "android/text/BoringLayout.java"
  :outer "Landroid/text/BoringLayout;")
(defjava-field "Landroid/text/BoringLayout$Metrics;" "width" "I" :type :jint :access (:public))
(defjava "Landroid/text/BoringLayout$Metrics;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/graphics/Paint$FontMetricsInt;" "<init>" "()V")))
(defjava "Landroid/text/BoringLayout$Metrics;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-super this "Landroid/graphics/Paint$FontMetricsInt;" "toString" "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " width="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/text/BoringLayout$Metrics;" "width" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/text/ClipboardManager;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/text/ClipboardManager.java")
(defjava "Landroid/text/ClipboardManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/ClipboardManager;" "getText" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/text/ClipboardManager;" "setText" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((text :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/ClipboardManager;" "hasText" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/text/Editable;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/CharSequence;" "Landroid/text/GetChars;" "Landroid/text/Spannable;" "Ljava/lang/Appendable;")
  :access (:public :abstract :interface)
  :source "android/text/Editable.java")
(defjava "Landroid/text/Editable;" "replace" "(IILjava/lang/CharSequence;II)Landroid/text/Editable;" :ret
  :jobject :args
  ((st :jint) (en :jint) (source :jobject) (start :jint) (end :jint))
  :access (:public :abstract))
(defjava "Landroid/text/Editable;" "replace" "(IILjava/lang/CharSequence;)Landroid/text/Editable;" :ret
  :jobject :args
  ((st :jint) (en :jint) (text :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/Editable;" "insert" "(ILjava/lang/CharSequence;II)Landroid/text/Editable;" :ret
  :jobject :args
  ((where :jint) (text :jobject) (start :jint) (end :jint))
  :access (:public :abstract))
(defjava "Landroid/text/Editable;" "insert" "(ILjava/lang/CharSequence;)Landroid/text/Editable;" :ret :jobject
  :args ((where :jint) (text :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/Editable;" "delete" "(II)Landroid/text/Editable;" :ret :jobject :args
  ((st :jint) (en :jint))
  :access (:public :abstract))
(defjava "Landroid/text/Editable;" "append" "(Ljava/lang/CharSequence;)Landroid/text/Editable;" :ret :jobject
  :args ((text :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/Editable;" "append" "(Ljava/lang/CharSequence;II)Landroid/text/Editable;" :ret :jobject
  :args ((text :jobject) (start :jint) (end :jint))
  :access (:public :abstract))
(defjava "Landroid/text/Editable;" "append" "(C)Landroid/text/Editable;" :ret :jobject :args
  ((text :jchar))
  :access (:public :abstract))
(defjava "Landroid/text/Editable;" "clear" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Landroid/text/Editable;" "clearSpans" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Landroid/text/Editable;" "setFilters" "([Landroid/text/InputFilter;)V" :ret :void :args
  ((filters :jarray))
  :access (:public :abstract))
(defjava "Landroid/text/Editable;" "getFilters" "()[Landroid/text/InputFilter;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/text/Editable$Factory;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/text/Editable.java"
  :outer "Landroid/text/Editable;")
(defjava-field "Landroid/text/Editable$Factory;" "INSTANCE" "Landroid/text/Editable$Factory;" :type :jobject
  :access (:private :static :final))
(defjava "Landroid/text/Editable$Factory;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/Editable$Factory;" "getInstance" "()Landroid/text/Editable$Factory;" :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/text/Editable$Factory;" "INSTANCE" "Landroid/text/Editable$Factory;"))))
(defjava "Landroid/text/Editable$Factory;" "newEditable" "(Ljava/lang/CharSequence;)Landroid/text/Editable;"
  :ret :jobject
  :args ((source :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/text/SpannableStringBuilder;")))
        (dex-invoke-direct %new-1 "Landroid/text/SpannableStringBuilder;" "<init>"
          "(Ljava/lang/CharSequence;)V"
          source)
        %new-1))))
(defjava "Landroid/text/Editable$Factory;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/Editable$Factory;" "INSTANCE" "Landroid/text/Editable$Factory;"
      (let
        ((%new-1 (dex-new-instance "Landroid/text/Editable$Factory;")))
        (dex-invoke-direct %new-1 "Landroid/text/Editable$Factory;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/text/GetChars;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/CharSequence;")
  :access (:public :abstract :interface)
  :source "android/text/GetChars.java")
(defjava "Landroid/text/GetChars;" "getChars" "(II[CI)V" :ret :void :args
  ((start :jint) (end :jint) (dest :jarray) (destoff :jint))
  :access (:public :abstract))
(defjava-class "Landroid/text/GraphemeClusterSegmentFinder;" :super "Landroid/text/SegmentFinder;" :access
  (:public)
  :source "android/text/GraphemeClusterSegmentFinder.java")
(defjava-field "Landroid/text/GraphemeClusterSegmentFinder;" "it" "Ljava/text/BreakIterator;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/text/GraphemeClusterSegmentFinder;" "length" "I" :type :jint :access
  (:private :final))
(defjava "Landroid/text/GraphemeClusterSegmentFinder;" "<init>"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;)V"
  :ret :void
  :args ((text :jobject) (paint :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/SegmentFinder;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/GraphemeClusterSegmentFinder;" "it" "Ljava/text/BreakIterator;"
      (dex-invoke-static "Ljava/text/BreakIterator;" "getCharacterInstance" "()Ljava/text/BreakIterator;"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/GraphemeClusterSegmentFinder;" "it" "Ljava/text/BreakIterator;")
      "Ljava/text/BreakIterator;"
      "setText"
      "(Ljava/lang/String;)V"
      (dex-invoke-interface text "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;"))
    (dex-iput this "Landroid/text/GraphemeClusterSegmentFinder;" "length" "I"
      (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I"))))
(defjava "Landroid/text/GraphemeClusterSegmentFinder;" "previousStartBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-lez offset)
        (dex-sget "Landroid/text/SegmentFinder;" "DONE" "I")
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/text/GraphemeClusterSegmentFinder;" "it" "Ljava/text/BreakIterator;")
          "Ljava/text/BreakIterator;"
          "preceding"
          "(I)I"
          (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" offset
            (dex-iget this "Landroid/text/GraphemeClusterSegmentFinder;" "length" "I")))))))
(defjava "Landroid/text/GraphemeClusterSegmentFinder;" "previousEndBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-lez offset)
        (dex-sget "Landroid/text/SegmentFinder;" "DONE" "I")
        (if
          (dex-if-eqz
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/text/GraphemeClusterSegmentFinder;" "it"
                "Ljava/text/BreakIterator;")
              "Ljava/text/BreakIterator;"
              "preceding"
              "(I)I"
              (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" offset
                (dex-iget this "Landroid/text/GraphemeClusterSegmentFinder;" "length" "I"))))
          (dex-sget "Landroid/text/SegmentFinder;" "DONE" "I")
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/text/GraphemeClusterSegmentFinder;" "it"
              "Ljava/text/BreakIterator;")
            "Ljava/text/BreakIterator;"
            "current"
            "()I"))))))
(defjava "Landroid/text/GraphemeClusterSegmentFinder;" "nextStartBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public)
  (block method
    (let
      ((n (if (dex-if-ge offset (dex-iget this "Landroid/text/GraphemeClusterSegmentFinder;" "length" "I")) (dex-sget "Landroid/text/SegmentFinder;" "DONE" "I") (dex-invoke-virtual (dex-iget-object this "Landroid/text/GraphemeClusterSegmentFinder;" "it" "Ljava/text/BreakIterator;") "Ljava/text/BreakIterator;" "following" "(I)I" offset))))
      (return-from method
        (if
          (dex-if-ge n (dex-iget this "Landroid/text/GraphemeClusterSegmentFinder;" "length" "I"))
          (dex-sget "Landroid/text/SegmentFinder;" "DONE" "I")
          n)))))
(defjava "Landroid/text/GraphemeClusterSegmentFinder;" "nextEndBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-ge offset (dex-iget this "Landroid/text/GraphemeClusterSegmentFinder;" "length" "I"))
        (dex-sget "Landroid/text/SegmentFinder;" "DONE" "I")
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/text/GraphemeClusterSegmentFinder;" "it" "Ljava/text/BreakIterator;")
          "Ljava/text/BreakIterator;"
          "following"
          "(I)I"
          offset)))))
(defjava-class "Landroid/text/Html;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/text/Html.java")
(defjava-field "Landroid/text/Html;" "TO_HTML_PARAGRAPH_LINES_CONSECUTIVE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/text/Html;" "TO_HTML_PARAGRAPH_LINES_INDIVIDUAL" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_PARAGRAPH" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_HEADING" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_LIST_ITEM" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_LIST" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_DIV" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_BLOCKQUOTE" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/text/Html;" "FROM_HTML_OPTION_USE_CSS_COLORS" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/text/Html;" "FROM_HTML_MODE_LEGACY" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/text/Html;" "FROM_HTML_MODE_COMPACT" "I" :type :jint :access
  (:public :static :final)
  :value 63)
(defjava-field "Landroid/text/Html;" "HEADING_SIZES" "[F" :type :jarray :access (:private :static :final))
(defjava-field "Landroid/text/Html;" "ATTR" "Ljava/util/regex/Pattern;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/text/Html;" "ENTITY" "Ljava/util/regex/Pattern;" :type :jobject :access
  (:private :static :final))
(defjava "Landroid/text/Html;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/Html;" "fromHtml" "(Ljava/lang/String;)Landroid/text/Spanned;" :ret :jobject :args
  ((source :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/Html;" "fromHtml"
        "(Ljava/lang/String;ILandroid/text/Html$ImageGetter;Landroid/text/Html$TagHandler;)Landroid/text/Spanned;"
        source
        (dex-sget "Landroid/text/Html;" "FROM_HTML_MODE_LEGACY" "I")
        0
        0))))
(defjava "Landroid/text/Html;" "fromHtml" "(Ljava/lang/String;I)Landroid/text/Spanned;" :ret :jobject :args
  ((source :jstring) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/Html;" "fromHtml"
        "(Ljava/lang/String;ILandroid/text/Html$ImageGetter;Landroid/text/Html$TagHandler;)Landroid/text/Spanned;"
        source
        flags
        0
        0))))
(defjava "Landroid/text/Html;" "fromHtml"
  "(Ljava/lang/String;Landroid/text/Html$ImageGetter;Landroid/text/Html$TagHandler;)Landroid/text/Spanned;"
  :ret :jobject
  :args ((source :jstring) (image-getter :jobject) (tag-handler :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/Html;" "fromHtml"
        "(Ljava/lang/String;ILandroid/text/Html$ImageGetter;Landroid/text/Html$TagHandler;)Landroid/text/Spanned;"
        source
        (dex-sget "Landroid/text/Html;" "FROM_HTML_MODE_LEGACY" "I")
        image-getter
        tag-handler))))
(defjava "Landroid/text/Html;" "fromHtml"
  "(Ljava/lang/String;ILandroid/text/Html$ImageGetter;Landroid/text/Html$TagHandler;)Landroid/text/Spanned;"
  :ret :jobject
  :args ((source :jstring) (flags :jint) (image-getter :jobject) (tag-handler :jobject))
  :access (:public :static)
  (block method
    (let
      ((out (let ((%new-1 (dex-new-instance "Landroid/text/SpannableStringBuilder;"))) (dex-invoke-direct %new-1 "Landroid/text/SpannableStringBuilder;" "<init>" "()V") %new-1)))
      (let
        ((open (let ((%new-2 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V") %new-2)))
        (let
          ((i 0))
          (let
            ((n (dex-invoke-virtual source "Ljava/lang/String;" "length" "()I")))
            (block break-3
              (loop
                (unless (dex-if-lt i n) (return-from break-3))
                (block continue-4
                  (let
                    ((c (dex-invoke-virtual source "Ljava/lang/String;" "charAt" "(I)C" i)))
                    (when
                      (dex-if-eq c 60)
                      (progn
                        (when
                          (dex-if-nez
                            (dex-invoke-virtual source "Ljava/lang/String;" "startsWith"
                              "(Ljava/lang/String;I)Z"
                              (dex-const-string "<!--")
                              i))
                          (let
                            ((e (dex-invoke-virtual source "Ljava/lang/String;" "indexOf" "(Ljava/lang/String;I)I" (dex-const-string "-->") (dex-add-int i 4))))
                            (setq i (if (dex-if-ltz e) n (dex-add-int e 3)))
                            (return-from continue-4)))
                        (let
                          ((e-2 (dex-invoke-virtual source "Ljava/lang/String;" "indexOf" "(II)I" 62 i)))
                          (when (dex-if-ltz e-2) (setq e-2 n))
                          (let
                            ((body (dex-invoke-virtual (dex-invoke-virtual source "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" (dex-add-int i 1) e-2) "Ljava/lang/String;" "trim" "()Ljava/lang/String;")))
                            (setq i (dex-add-int e-2 1))
                            (let
                              ((closing (dex-invoke-virtual body "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" (dex-const-string "/"))))
                              (when
                                (dex-if-nez closing)
                                (setq body
                                  (dex-invoke-virtual body "Ljava/lang/String;" "substring"
                                    "(I)Ljava/lang/String;"
                                    1)))
                              (let
                                ((self-closing (dex-invoke-virtual body "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z" (dex-const-string "/"))))
                                (when
                                  (dex-if-nez self-closing)
                                  (setq body
                                    (dex-invoke-virtual body "Ljava/lang/String;" "substring"
                                      "(II)Ljava/lang/String;"
                                      0
                                      (dex-sub-int
                                        (dex-invoke-virtual body "Ljava/lang/String;" "length" "()I")
                                        1))))
                                (let
                                  ((sp 0))
                                  (block break-5
                                    (loop
                                      (unless
                                        (and
                                          (dex-if-lt sp
                                            (dex-invoke-virtual body "Ljava/lang/String;" "length" "()I"))
                                          (not
                                            (dex-if-nez
                                              (dex-invoke-static "Ljava/lang/Character;" "isWhitespace" "(C)Z"
                                                (dex-invoke-virtual body "Ljava/lang/String;" "charAt" "(I)C"
                                                  sp)))))
                                        (return-from break-5))
                                      (block continue-6 (setq sp (dex-add-int sp 1)))))
                                  (let
                                    ((tag (dex-invoke-virtual (dex-invoke-virtual body "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 sp) "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;" (dex-sget-object "Ljava/util/Locale;" "ROOT" "Ljava/util/Locale;"))))
                                    (when
                                      (or
                                        (or
                                          (dex-if-nez
                                            (dex-invoke-virtual tag "Ljava/lang/String;" "isEmpty" "()Z"))
                                          (dex-if-nez
                                            (dex-invoke-virtual tag "Ljava/lang/String;" "startsWith"
                                              "(Ljava/lang/String;)Z"
                                              (dex-const-string "!"))))
                                        (dex-if-nez
                                          (dex-invoke-virtual tag "Ljava/lang/String;" "startsWith"
                                            "(Ljava/lang/String;)Z"
                                            (dex-const-string "?"))))
                                      (return-from continue-4))
                                    (if
                                      (dex-if-nez closing)
                                      (dex-invoke-static "Landroid/text/Html;" "end"
                                        "(Landroid/text/SpannableStringBuilder;Ljava/util/ArrayList;Ljava/lang/String;ILandroid/text/Html$TagHandler;)V"
                                        out
                                        open
                                        tag
                                        flags
                                        tag-handler)
                                      (let
                                        ((attrs (let ((%new-8 (dex-new-instance "Ljava/util/HashMap;"))) (dex-invoke-direct %new-8 "Ljava/util/HashMap;" "<init>" "()V") %new-8)))
                                        (let
                                          ((m (dex-invoke-virtual (dex-sget-object "Landroid/text/Html;" "ATTR" "Ljava/util/regex/Pattern;") "Ljava/util/regex/Pattern;" "matcher" "(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;" (dex-invoke-virtual body "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" sp))))
                                          (block break-9
                                            (loop
                                              (unless
                                                (dex-if-nez
                                                  (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "find"
                                                    "()Z"))
                                                (return-from break-9))
                                              (block continue-10
                                                (let
                                                  ((v (if (dex-if-nez (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "group" "(I)Ljava/lang/String;" 2)) (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "group" "(I)Ljava/lang/String;" 2) (if (dex-if-nez (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "group" "(I)Ljava/lang/String;" 3)) (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "group" "(I)Ljava/lang/String;" 3) (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "group" "(I)Ljava/lang/String;" 4)))))
                                                  (dex-check-cast "Ljava/lang/String;"
                                                    (dex-invoke-interface attrs "Ljava/util/Map;" "put"
                                                      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                                                      (dex-invoke-virtual
                                                        (dex-invoke-virtual m "Ljava/util/regex/Matcher;"
                                                          "group"
                                                          "(I)Ljava/lang/String;"
                                                          1)
                                                        "Ljava/lang/String;"
                                                        "toLowerCase"
                                                        "(Ljava/util/Locale;)Ljava/lang/String;"
                                                        (dex-sget-object "Ljava/util/Locale;" "ROOT"
                                                          "Ljava/util/Locale;"))
                                                      (if
                                                        (dex-if-nez v)
                                                        (dex-invoke-static "Landroid/text/Html;" "decode"
                                                          "(Ljava/lang/String;)Ljava/lang/String;"
                                                          v)
                                                        (dex-const-string ""))))))))
                                          (dex-invoke-static "Landroid/text/Html;" "start"
                                            "(Landroid/text/SpannableStringBuilder;Ljava/util/ArrayList;Ljava/lang/String;Ljava/util/Map;ILandroid/text/Html$ImageGetter;Landroid/text/Html$TagHandler;)V"
                                            out
                                            open
                                            tag
                                            attrs
                                            flags
                                            image-getter
                                            tag-handler)
                                          (when
                                            (dex-if-nez self-closing)
                                            (dex-invoke-static "Landroid/text/Html;" "end"
                                              "(Landroid/text/SpannableStringBuilder;Ljava/util/ArrayList;Ljava/lang/String;ILandroid/text/Html$TagHandler;)V"
                                              out
                                              open
                                              tag
                                              flags
                                              tag-handler)))))
                                    (return-from continue-4)))))))))
                    (let
                      ((e-3 (dex-invoke-virtual source "Ljava/lang/String;" "indexOf" "(II)I" 60 i)))
                      (when (dex-if-ltz e-3) (setq e-3 n))
                      (let
                        ((text (dex-invoke-static "Landroid/text/Html;" "decode" "(Ljava/lang/String;)Ljava/lang/String;" (dex-invoke-virtual source "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" i e-3))))
                        (setq i e-3)
                        (let*
                          ((k 0))
                          (block break-11
                            (loop
                              (unless
                                (dex-if-lt k (dex-invoke-virtual text "Ljava/lang/String;" "length" "()I"))
                                (return-from break-11))
                              (block continue-12
                                (let
                                  ((t% (dex-invoke-virtual text "Ljava/lang/String;" "charAt" "(I)C" k)))
                                  (if
                                    (or
                                      (or (or (dex-if-eq t% 32) (dex-if-eq t% 10)) (dex-if-eq t% 9))
                                      (dex-if-eq t% 13))
                                    (let
                                      ((len (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "length" "()I")))
                                      (let
                                        ((last (if (dex-if-eqz len) 10 (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "charAt" "(I)C" (dex-sub-int len 1)))))
                                        (when
                                          (and (dex-if-ne last 32) (dex-if-ne last 10))
                                          (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;"
                                            "append"
                                            "(C)Landroid/text/SpannableStringBuilder;"
                                            32))))
                                    (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "append"
                                      "(C)Landroid/text/SpannableStringBuilder;"
                                      t%))))
                              (setq k (dex-add-int k 1)))))))))))
            (return-from method out)))))))
(defjava "Landroid/text/Html;" "separator" "(Ljava/lang/String;I)I" :ret :jint :args
  ((tag :jstring) (flags :jint))
  :access (:private :static)
  (block method
    (let
      ((bit 0))
      (block break-1
        (let
          ((%switch-2 tag))
          (tagbody
            (dex-string-switch %switch-2
              (("p") case-3)
              (("div") case-4)
              (("li") case-5)
              (("ul") case-6)
              (("ol") case-7)
              (("blockquote") case-8)
              (:default case-9))
            case-3
            (setq bit (dex-sget "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_PARAGRAPH" "I"))
            (return-from break-1)
            case-4
            (setq bit (dex-sget "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_DIV" "I"))
            (return-from break-1)
            case-5
            (setq bit (dex-sget "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_LIST_ITEM" "I"))
            (return-from break-1)
            case-6
            case-7
            (setq bit (dex-sget "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_LIST" "I"))
            (return-from break-1)
            case-8
            (setq bit (dex-sget "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_BLOCKQUOTE" "I"))
            (return-from break-1)
            case-9
            (when
              (and
                (and
                  (and
                    (dex-if-eq (dex-invoke-virtual tag "Ljava/lang/String;" "length" "()I") 2)
                    (dex-if-eq (dex-invoke-virtual tag "Ljava/lang/String;" "charAt" "(I)C" 0) 104))
                  (dex-if-ge (dex-invoke-virtual tag "Ljava/lang/String;" "charAt" "(I)C" 1) 49))
                (dex-if-le (dex-invoke-virtual tag "Ljava/lang/String;" "charAt" "(I)C" 1) 54))
              (progn
                (setq bit (dex-sget "Landroid/text/Html;" "FROM_HTML_SEPARATOR_LINE_BREAK_HEADING" "I"))
                (return-from break-1)))
            (return-from method 0))))
      (return-from method (if (dex-if-nez (dex-and-int flags bit)) 1 2)))))
(defjava "Landroid/text/Html;" "newlines" "(Landroid/text/SpannableStringBuilder;I)V" :ret :void :args
  ((out :jobject) (count :jint))
  :access (:private :static)
  (block method
    (let
      ((len (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "length" "()I")))
      (when (dex-if-eqz len) (return-from method))
      (let
        ((have 0))
        (block break-1
          (loop
            (unless
              (and
                (dex-if-lt have len)
                (dex-if-eq
                  (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "charAt" "(I)C"
                    (dex-sub-int (dex-sub-int len 1) have))
                  10))
              (return-from break-1))
            (block continue-2 (setq have (dex-add-int have 1)))))
        (when
          (and
            (dex-if-eqz have)
            (dex-if-eq
              (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "charAt" "(I)C"
                (dex-sub-int len 1))
              32))
          (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "delete"
            "(II)Landroid/text/SpannableStringBuilder;"
            (dex-sub-int len 1)
            len))
        (block break-4
          (loop
            (unless (dex-if-lt have count) (return-from break-4))
            (block continue-5
              (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "append"
                "(C)Landroid/text/SpannableStringBuilder;"
                10))
            (setq have (dex-add-int have 1))))))))
(defjava "Landroid/text/Html;" "start"
  "(Landroid/text/SpannableStringBuilder;Ljava/util/ArrayList;Ljava/lang/String;Ljava/util/Map;ILandroid/text/Html$ImageGetter;Landroid/text/Html$TagHandler;)V"
  :ret :void
  :args ((out :jobject)
          (open :jobject)
          (tag :jstring)
          (attrs :jobject)
          (flags :jint)
          (getter :jobject)
          (handler :jobject))
  :access (:private :static)
  (block method
    (let
      ((sep (dex-invoke-static "Landroid/text/Html;" "separator" "(Ljava/lang/String;I)I" tag flags)))
      (when
        (dex-if-gtz sep)
        (dex-invoke-static "Landroid/text/Html;" "newlines" "(Landroid/text/SpannableStringBuilder;I)V" out sep))
      (block break-1
        (let
          ((%switch-2 tag))
          (tagbody
            (dex-string-switch %switch-2
              (("br") case-3)
              (("img") case-4)
              (("p") case-7)
              (("div") case-8)
              (("ul") case-9)
              (("ol") case-10)
              (("li") case-11)
              (("blockquote") case-12)
              (("b") case-13)
              (("strong") case-14)
              (("i") case-15)
              (("em") case-16)
              (("cite") case-17)
              (("dfn") case-18)
              (("u") case-19)
              (("ins") case-20)
              (("s") case-21)
              (("strike") case-22)
              (("del") case-23)
              (("sub") case-24)
              (("sup") case-25)
              (("big") case-26)
              (("small") case-27)
              (("tt") case-28)
              (("a") case-29)
              (("font") case-30)
              (("span") case-31)
              (("h1") case-32)
              (("h2") case-33)
              (("h3") case-34)
              (("h4") case-35)
              (("h5") case-36)
              (("h6") case-37)
              (:default case-39))
            case-3
            (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "append"
              "(C)Landroid/text/SpannableStringBuilder;"
              10)
            (return-from method)
            case-4
            (let
              ((src (dex-check-cast "Ljava/lang/String;" (dex-invoke-interface attrs "Ljava/util/Map;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-const-string "src")))))
              (let
                ((d (if (dex-if-nez getter) (dex-invoke-interface getter "Landroid/text/Html$ImageGetter;" "getDrawable" "(Ljava/lang/String;)Landroid/graphics/drawable/Drawable;" src) 0)))
                (when
                  (dex-if-eqz d)
                  (setq d
                    (let
                      ((%new-5 (dex-new-instance "Landroid/graphics/drawable/ColorDrawable;")))
                      (dex-invoke-direct %new-5 "Landroid/graphics/drawable/ColorDrawable;" "<init>" "(I)V" 0)
                      %new-5)))
                (let
                  ((len (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "length" "()I")))
                  (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "append"
                    "(C)Landroid/text/SpannableStringBuilder;"
                    65532)
                  (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "setSpan"
                    "(Ljava/lang/Object;III)V"
                    (let
                      ((%new-6 (dex-new-instance "Landroid/text/style/ImageSpan;")))
                      (dex-invoke-direct %new-6 "Landroid/text/style/ImageSpan;" "<init>"
                        "(Landroid/graphics/drawable/Drawable;Ljava/lang/String;)V"
                        d
                        src)
                      %new-6)
                    len
                    (dex-add-int len 1)
                    (dex-sget "Landroid/text/Spanned;" "SPAN_EXCLUSIVE_EXCLUSIVE" "I"))
                  (return-from method))))
            case-7
            case-8
            case-9
            case-10
            case-11
            case-12
            case-13
            case-14
            case-15
            case-16
            case-17
            case-18
            case-19
            case-20
            case-21
            case-22
            case-23
            case-24
            case-25
            case-26
            case-27
            case-28
            case-29
            case-30
            case-31
            case-32
            case-33
            case-34
            case-35
            case-36
            case-37
            (dex-invoke-virtual open "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
              (let
                ((%new-38 (dex-new-instance "Landroid/text/Html$Open;")))
                (dex-invoke-direct %new-38 "Landroid/text/Html$Open;" "<init>"
                  "(Ljava/lang/String;ILjava/util/Map;)V"
                  tag
                  (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "length" "()I")
                  attrs)
                %new-38))
            (return-from method)
            case-39
            (when
              (dex-if-nez handler)
              (dex-invoke-interface handler "Landroid/text/Html$TagHandler;" "handleTag"
                "(ZLjava/lang/String;Landroid/text/Editable;Lorg/xml/sax/XMLReader;)V"
                1
                tag
                out
                0))))))))
(defjava "Landroid/text/Html;" "end"
  "(Landroid/text/SpannableStringBuilder;Ljava/util/ArrayList;Ljava/lang/String;ILandroid/text/Html$TagHandler;)V"
  :ret :void
  :args ((out :jobject) (open :jobject) (tag :jstring) (flags :jint) (handler :jobject))
  :access (:private :static)
  (block method
    (when
      (or
        (dex-if-nez
          (dex-invoke-virtual tag "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
            (dex-const-string "br")))
        (dex-if-nez
          (dex-invoke-virtual tag "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
            (dex-const-string "img"))))
      (return-from method))
    (let
      ((at (dex-sub-int (dex-invoke-virtual open "Ljava/util/ArrayList;" "size" "()I") 1)))
      (block break-1
        (loop
          (unless
            (and
              (dex-if-gez at)
              (not
                (dex-if-nez
                  (dex-invoke-virtual
                    (dex-iget-object
                      (dex-check-cast "Landroid/text/Html$Open;"
                        (dex-invoke-virtual open "Ljava/util/ArrayList;" "get" "(I)Ljava/lang/Object;" at))
                      "Landroid/text/Html$Open;"
                      "tag"
                      "Ljava/lang/String;")
                    "Ljava/lang/String;"
                    "equals"
                    "(Ljava/lang/Object;)Z"
                    tag))))
            (return-from break-1))
          (block continue-2 (setq at (dex-sub-int at 1)))))
      (when
        (dex-if-ltz at)
        (progn
          (when
            (and
              (dex-if-nez handler)
              (dex-if-eqz
                (dex-invoke-static "Landroid/text/Html;" "separator" "(Ljava/lang/String;I)I" tag flags)))
            (dex-invoke-interface handler "Landroid/text/Html$TagHandler;" "handleTag"
              "(ZLjava/lang/String;Landroid/text/Editable;Lorg/xml/sax/XMLReader;)V"
              0
              tag
              out
              0))
          (return-from method)))
      (let
        ((o (dex-check-cast "Landroid/text/Html$Open;" (dex-invoke-virtual open "Ljava/util/ArrayList;" "remove" "(I)Ljava/lang/Object;" at))))
        (let
          ((sep (dex-invoke-static "Landroid/text/Html;" "separator" "(Ljava/lang/String;I)I" tag flags)))
          (when
            (dex-if-gtz sep)
            (dex-invoke-static "Landroid/text/Html;" "newlines" "(Landroid/text/SpannableStringBuilder;I)V" out
              sep))
          (let
            ((s (dex-iget o "Landroid/text/Html$Open;" "start" "I")))
            (let
              ((e (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "length" "()I")))
              (when (dex-if-eq s e) (return-from method))
              (block break-4
                (let
                  ((%switch-5 tag))
                  (tagbody
                    (dex-string-switch %switch-5
                      (("b") case-6)
                      (("strong") case-7)
                      (("i") case-9)
                      (("em") case-10)
                      (("cite") case-11)
                      (("dfn") case-12)
                      (("u") case-14)
                      (("ins") case-15)
                      (("s") case-17)
                      (("strike") case-18)
                      (("del") case-19)
                      (("sub") case-21)
                      (("sup") case-23)
                      (("big") case-25)
                      (("small") case-27)
                      (("tt") case-29)
                      (("a") case-31)
                      (("font") case-33)
                      (("span") case-35)
                      (("p") case-36)
                      (("div") case-37)
                      (:default case-38))
                    case-6
                    case-7
                    (dex-invoke-static "Landroid/text/Html;" "span"
                      "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                      out
                      (let
                        ((%new-8 (dex-new-instance "Landroid/text/style/StyleSpan;")))
                        (dex-invoke-direct %new-8 "Landroid/text/style/StyleSpan;" "<init>" "(I)V"
                          (dex-sget "Landroid/graphics/Typeface;" "BOLD" "I"))
                        %new-8)
                      s
                      e)
                    (return-from break-4)
                    case-9
                    case-10
                    case-11
                    case-12
                    (dex-invoke-static "Landroid/text/Html;" "span"
                      "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                      out
                      (let
                        ((%new-13 (dex-new-instance "Landroid/text/style/StyleSpan;")))
                        (dex-invoke-direct %new-13 "Landroid/text/style/StyleSpan;" "<init>" "(I)V"
                          (dex-sget "Landroid/graphics/Typeface;" "ITALIC" "I"))
                        %new-13)
                      s
                      e)
                    (return-from break-4)
                    case-14
                    case-15
                    (dex-invoke-static "Landroid/text/Html;" "span"
                      "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                      out
                      (let
                        ((%new-16 (dex-new-instance "Landroid/text/style/UnderlineSpan;")))
                        (dex-invoke-direct %new-16 "Landroid/text/style/UnderlineSpan;" "<init>" "()V")
                        %new-16)
                      s
                      e)
                    (return-from break-4)
                    case-17
                    case-18
                    case-19
                    (dex-invoke-static "Landroid/text/Html;" "span"
                      "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                      out
                      (let
                        ((%new-20 (dex-new-instance "Landroid/text/style/StrikethroughSpan;")))
                        (dex-invoke-direct %new-20 "Landroid/text/style/StrikethroughSpan;" "<init>" "()V")
                        %new-20)
                      s
                      e)
                    (return-from break-4)
                    case-21
                    (dex-invoke-static "Landroid/text/Html;" "span"
                      "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                      out
                      (let
                        ((%new-22 (dex-new-instance "Landroid/text/style/SubscriptSpan;")))
                        (dex-invoke-direct %new-22 "Landroid/text/style/SubscriptSpan;" "<init>" "()V")
                        %new-22)
                      s
                      e)
                    (return-from break-4)
                    case-23
                    (dex-invoke-static "Landroid/text/Html;" "span"
                      "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                      out
                      (let
                        ((%new-24 (dex-new-instance "Landroid/text/style/SuperscriptSpan;")))
                        (dex-invoke-direct %new-24 "Landroid/text/style/SuperscriptSpan;" "<init>" "()V")
                        %new-24)
                      s
                      e)
                    (return-from break-4)
                    case-25
                    (dex-invoke-static "Landroid/text/Html;" "span"
                      "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                      out
                      (let
                        ((%new-26 (dex-new-instance "Landroid/text/style/RelativeSizeSpan;")))
                        (dex-invoke-direct %new-26 "Landroid/text/style/RelativeSizeSpan;" "<init>" "(F)V"
                          (dex-const-float #x3FA00000))
                        %new-26)
                      s
                      e)
                    (return-from break-4)
                    case-27
                    (dex-invoke-static "Landroid/text/Html;" "span"
                      "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                      out
                      (let
                        ((%new-28 (dex-new-instance "Landroid/text/style/RelativeSizeSpan;")))
                        (dex-invoke-direct %new-28 "Landroid/text/style/RelativeSizeSpan;" "<init>" "(F)V"
                          (dex-const-float #x3F4CCCCD))
                        %new-28)
                      s
                      e)
                    (return-from break-4)
                    case-29
                    (dex-invoke-static "Landroid/text/Html;" "span"
                      "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                      out
                      (let
                        ((%new-30 (dex-new-instance "Landroid/text/style/TypefaceSpan;")))
                        (dex-invoke-direct %new-30 "Landroid/text/style/TypefaceSpan;" "<init>"
                          "(Ljava/lang/String;)V"
                          (dex-const-string "monospace"))
                        %new-30)
                      s
                      e)
                    (return-from break-4)
                    case-31
                    (when
                      (dex-if-nez
                        (dex-check-cast "Ljava/lang/String;"
                          (dex-invoke-interface
                            (dex-iget-object o "Landroid/text/Html$Open;" "attrs" "Ljava/util/Map;")
                            "Ljava/util/Map;"
                            "get"
                            "(Ljava/lang/Object;)Ljava/lang/Object;"
                            (dex-const-string "href"))))
                      (dex-invoke-static "Landroid/text/Html;" "span"
                        "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                        out
                        (let
                          ((%new-32 (dex-new-instance "Landroid/text/style/URLSpan;")))
                          (dex-invoke-direct %new-32 "Landroid/text/style/URLSpan;" "<init>"
                            "(Ljava/lang/String;)V"
                            (dex-check-cast "Ljava/lang/String;"
                              (dex-invoke-interface
                                (dex-iget-object o "Landroid/text/Html$Open;" "attrs" "Ljava/util/Map;")
                                "Ljava/util/Map;"
                                "get"
                                "(Ljava/lang/Object;)Ljava/lang/Object;"
                                (dex-const-string "href"))))
                          %new-32)
                        s
                        e))
                    (return-from break-4)
                    case-33
                    (let
                      ((face (dex-check-cast "Ljava/lang/String;" (dex-invoke-interface (dex-iget-object o "Landroid/text/Html$Open;" "attrs" "Ljava/util/Map;") "Ljava/util/Map;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-const-string "face")))))
                      (when
                        (and
                          (dex-if-nez face)
                          (not (dex-if-nez (dex-invoke-virtual face "Ljava/lang/String;" "isEmpty" "()Z"))))
                        (dex-invoke-static "Landroid/text/Html;" "span"
                          "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                          out
                          (let
                            ((%new-34 (dex-new-instance "Landroid/text/style/TypefaceSpan;")))
                            (dex-invoke-direct %new-34 "Landroid/text/style/TypefaceSpan;" "<init>"
                              "(Ljava/lang/String;)V"
                              face)
                            %new-34)
                          s
                          e))
                      (dex-invoke-static "Landroid/text/Html;" "color"
                        "(Landroid/text/SpannableStringBuilder;Ljava/lang/String;II)V"
                        out
                        (dex-check-cast "Ljava/lang/String;"
                          (dex-invoke-interface
                            (dex-iget-object o "Landroid/text/Html$Open;" "attrs" "Ljava/util/Map;")
                            "Ljava/util/Map;"
                            "get"
                            "(Ljava/lang/Object;)Ljava/lang/Object;"
                            (dex-const-string "color")))
                        s
                        e)
                      (return-from break-4))
                    case-35
                    case-36
                    case-37
                    (let
                      ((style (dex-check-cast "Ljava/lang/String;" (dex-invoke-interface (dex-iget-object o "Landroid/text/Html$Open;" "attrs" "Ljava/util/Map;") "Ljava/util/Map;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-const-string "style")))))
                      (let
                        ((m (if (dex-if-nez style) (dex-invoke-virtual (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;)Ljava/util/regex/Pattern;" (dex-const-string "(?:^|;)\\s*color\\s*:\\s*([^;]+)")) "Ljava/util/regex/Pattern;" "matcher" "(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;" style) 0)))
                        (when
                          (and
                            (dex-if-nez m)
                            (dex-if-nez (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "find" "()Z")))
                          (dex-invoke-static "Landroid/text/Html;" "color"
                            "(Landroid/text/SpannableStringBuilder;Ljava/lang/String;II)V"
                            out
                            (dex-invoke-virtual
                              (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "group" "(I)Ljava/lang/String;"
                                1)
                              "Ljava/lang/String;"
                              "trim"
                              "()Ljava/lang/String;")
                            s
                            e))
                        (return-from break-4)))
                    case-38
                    (when
                      (and
                        (dex-if-eq (dex-invoke-virtual tag "Ljava/lang/String;" "length" "()I") 2)
                        (dex-if-eq (dex-invoke-virtual tag "Ljava/lang/String;" "charAt" "(I)C" 0) 104))
                      (let
                        ((end e))
                        (block break-39
                          (loop
                            (unless
                              (and
                                (dex-if-gt end s)
                                (dex-if-eq
                                  (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "charAt"
                                    "(I)C"
                                    (dex-sub-int end 1))
                                  10))
                              (return-from break-39))
                            (block continue-40 (setq end (dex-sub-int end 1)))))
                        (when
                          (dex-if-gt end s)
                          (progn
                            (dex-invoke-static "Landroid/text/Html;" "span"
                              "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                              out
                              (let
                                ((%new-42 (dex-new-instance "Landroid/text/style/RelativeSizeSpan;")))
                                (dex-invoke-direct %new-42 "Landroid/text/style/RelativeSizeSpan;" "<init>"
                                  "(F)V"
                                  (dex-aget
                                    (dex-sget-object "Landroid/text/Html;" "HEADING_SIZES" "[F")
                                    (dex-sub-int
                                      (dex-invoke-virtual tag "Ljava/lang/String;" "charAt" "(I)C" 1)
                                      49)))
                                %new-42)
                              s
                              end)
                            (dex-invoke-static "Landroid/text/Html;" "span"
                              "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
                              out
                              (let
                                ((%new-43 (dex-new-instance "Landroid/text/style/StyleSpan;")))
                                (dex-invoke-direct %new-43 "Landroid/text/style/StyleSpan;" "<init>" "(I)V"
                                  (dex-sget "Landroid/graphics/Typeface;" "BOLD" "I"))
                                %new-43)
                              s
                              end)))))))))))))))
(defjava "Landroid/text/Html;" "span" "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V" :ret :void
  :args ((out :jobject) (what :jobject) (start :jint) (end :jint))
  :access (:private :static)
  (block method
    (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "setSpan" "(Ljava/lang/Object;III)V" what
      start
      end
      (dex-sget "Landroid/text/Spanned;" "SPAN_EXCLUSIVE_EXCLUSIVE" "I"))))
(defjava "Landroid/text/Html;" "color" "(Landroid/text/SpannableStringBuilder;Ljava/lang/String;II)V" :ret
  :void :args
  ((out :jobject) (c :jstring) (start :jint) (end :jint))
  :access (:private :static)
  (block method
    (when
      (or (dex-if-eqz c) (dex-if-nez (dex-invoke-virtual c "Ljava/lang/String;" "isEmpty" "()Z")))
      (return-from method))
    (dex-try
      (dex-invoke-static "Landroid/text/Html;" "span"
        "(Landroid/text/SpannableStringBuilder;Ljava/lang/Object;II)V"
        out
        (let
          ((%new-1 (dex-new-instance "Landroid/text/style/ForegroundColorSpan;")))
          (dex-invoke-direct %new-1 "Landroid/text/style/ForegroundColorSpan;" "<init>" "(I)V"
            (dex-or-int
              (dex-invoke-static "Landroid/graphics/Color;" "parseColor" "(Ljava/lang/String;)I" c)
              -16777216))
          %new-1)
        start
        end)
      (:catch ("Ljava/lang/IllegalArgumentException;") e))))
(defjava "Landroid/text/Html;" "decode" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((s :jstring))
  :access (:private :static)
  (block method
    (when (dex-if-ltz (dex-invoke-virtual s "Ljava/lang/String;" "indexOf" "(I)I" 38)) (return-from method s))
    (let
      ((m (dex-invoke-virtual (dex-sget-object "Landroid/text/Html;" "ENTITY" "Ljava/util/regex/Pattern;") "Ljava/util/regex/Pattern;" "matcher" "(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;" s)))
      (let
        ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
        (let
          ((last 0))
          (block break-2
            (loop
              (unless
                (dex-if-nez (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "find" "()Z"))
                (return-from break-2))
              (block continue-3
                (progn
                  (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/CharSequence;II)Ljava/lang/StringBuilder;"
                    s
                    last
                    (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "start" "()I"))
                  (let
                    ((name (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "group" "(I)Ljava/lang/String;" 1)))
                    (let
                      ((r 0))
                      (dex-try
                        (if
                          (or
                            (dex-if-nez
                              (dex-invoke-virtual name "Ljava/lang/String;" "startsWith"
                                "(Ljava/lang/String;)Z"
                                (dex-const-string "#x")))
                            (dex-if-nez
                              (dex-invoke-virtual name "Ljava/lang/String;" "startsWith"
                                "(Ljava/lang/String;)Z"
                                (dex-const-string "#X"))))
                          (setq r
                            (let
                              ((%new-4 (dex-new-instance "Ljava/lang/String;")))
                              (dex-invoke-direct %new-4 "Ljava/lang/String;" "<init>" "([C)V"
                                (dex-invoke-static "Ljava/lang/Character;" "toChars" "(I)[C"
                                  (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;I)I"
                                    (dex-invoke-virtual name "Ljava/lang/String;" "substring"
                                      "(I)Ljava/lang/String;"
                                      2)
                                    16)))
                              %new-4))
                          (if
                            (dex-if-nez
                              (dex-invoke-virtual name "Ljava/lang/String;" "startsWith"
                                "(Ljava/lang/String;)Z"
                                (dex-const-string "#")))
                            (setq r
                              (let
                                ((%new-5 (dex-new-instance "Ljava/lang/String;")))
                                (dex-invoke-direct %new-5 "Ljava/lang/String;" "<init>" "([C)V"
                                  (dex-invoke-static "Ljava/lang/Character;" "toChars" "(I)[C"
                                    (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I"
                                      (dex-invoke-virtual name "Ljava/lang/String;" "substring"
                                        "(I)Ljava/lang/String;"
                                        1))))
                                %new-5))
                            (setq r
                              (block switch-6
                                (let
                                  ((%switch-7 name))
                                  (tagbody
                                    (dex-string-switch %switch-7
                                      (("lt") case-8)
                                      (("gt") case-9)
                                      (("amp") case-10)
                                      (("quot") case-11)
                                      (("apos") case-12)
                                      (("nbsp") case-13)
                                      (("copy") case-14)
                                      (("reg") case-15)
                                      (:default case-16))
                                    case-8
                                    (return-from switch-6 (dex-const-string "<"))
                                    case-9
                                    (return-from switch-6 (dex-const-string ">"))
                                    case-10
                                    (return-from switch-6 (dex-const-string "&"))
                                    case-11
                                    (return-from switch-6 (dex-const-string "\""))
                                    case-12
                                    (return-from switch-6 (dex-const-string "'"))
                                    case-13
                                    (return-from switch-6 (dex-const-string (dex-utf16 160)))
                                    case-14
                                    (return-from switch-6 (dex-const-string (dex-utf16 169)))
                                    case-15
                                    (return-from switch-6 (dex-const-string (dex-utf16 174)))
                                    case-16
                                    (return-from switch-6
                                      (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "group"
                                        "()Ljava/lang/String;"))))))))
                        (:catch
                          ("Ljava/lang/IllegalArgumentException;")
                          e
                          (setq r
                            (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "group" "()Ljava/lang/String;"))))
                      (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        r)
                      (setq last (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "end" "()I"))))))))
          (return-from method
            (dex-invoke-virtual
              (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/CharSequence;II)Ljava/lang/StringBuilder;"
                s
                last
                (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I"))
              "Ljava/lang/StringBuilder;"
              "toString"
              "()Ljava/lang/String;")))))))
(defjava "Landroid/text/Html;" "toHtml" "(Landroid/text/Spanned;)Ljava/lang/String;" :ret :jstring :args
  ((text :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/Html;" "toHtml" "(Landroid/text/Spanned;I)Ljava/lang/String;" text
        (dex-sget "Landroid/text/Html;" "TO_HTML_PARAGRAPH_LINES_CONSECUTIVE" "I")))))
(defjava "Landroid/text/Html;" "toHtml" "(Landroid/text/Spanned;I)Ljava/lang/String;" :ret :jstring :args
  ((text :jobject) (option :jint))
  :access (:public :static)
  (block method
    (let
      ((out (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (let
        ((len (dex-invoke-interface text "Landroid/text/Spanned;" "length" "()I")))
        (when
          (dex-if-nez
            (dex-and-int option (dex-sget "Landroid/text/Html;" "TO_HTML_PARAGRAPH_LINES_INDIVIDUAL" "I")))
          (progn
            (let*
              ((i 0))
              (block break-2
                (loop
                  (unless (dex-if-le i len) (return-from break-2))
                  (block continue-3
                    (let
                      ((nl (dex-invoke-static "Landroid/text/TextUtils;" "indexOf" "(Ljava/lang/CharSequence;CII)I" text 10 i len)))
                      (let
                        ((end (if (dex-if-ltz nl) len nl)))
                        (if
                          (dex-if-eq end i)
                          (when
                            (dex-if-gez nl)
                            (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                              (dex-const-string (dex-utf16 60 98 114 62 10))))
                          (progn
                            (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                              (dex-const-string "<p dir=\"ltr\">"))
                            (dex-invoke-static "Landroid/text/Html;" "withinStyle"
                              "(Ljava/lang/StringBuilder;Landroid/text/Spanned;II)V"
                              out
                              text
                              i
                              end)
                            (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                              (dex-const-string (dex-utf16 60 47 112 62 10)))))
                        (when (dex-if-ltz nl) (return-from break-2))
                        (setq i (dex-add-int nl 1))))))))
            (return-from method
              (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
        (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "<p dir=\"ltr\">"))
        (let*
          ((i-2 0))
          (block break-4
            (loop
              (unless (dex-if-lt i-2 len) (return-from break-4))
              (block continue-5
                (let
                  ((nl-2 (dex-invoke-static "Landroid/text/TextUtils;" "indexOf" "(Ljava/lang/CharSequence;CII)I" text 10 i-2 len)))
                  (let
                    ((end-2 (if (dex-if-ltz nl-2) len nl-2)))
                    (dex-invoke-static "Landroid/text/Html;" "withinStyle"
                      "(Ljava/lang/StringBuilder;Landroid/text/Spanned;II)V"
                      out
                      text
                      i-2
                      end-2)
                    (when (dex-if-ltz nl-2) (return-from break-4))
                    (let
                      ((count 0))
                      (block break-6
                        (loop
                          (unless
                            (and
                              (dex-if-lt end-2 len)
                              (dex-if-eq
                                (dex-invoke-interface text "Landroid/text/Spanned;" "charAt" "(I)C" end-2)
                                10))
                            (return-from break-6))
                          (block continue-7
                            (progn (setq count (dex-add-int count 1)) (setq end-2 (dex-add-int end-2 1))))))
                      (if
                        (dex-if-eq count 1)
                        (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-const-string (dex-utf16 60 98 114 62 10)))
                        (if
                          (dex-if-eq end-2 len)
                          (progn
                            (let*
                              ((k 2))
                              (block break-10
                                (loop
                                  (unless (dex-if-lt k count) (return-from break-10))
                                  (block continue-11
                                    (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                      (dex-const-string "<br>")))
                                  (setq k (dex-add-int k 1)))))
                            (return-from method
                              (dex-invoke-virtual
                                (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                  (dex-const-string (dex-utf16 60 47 112 62 10)))
                                "Ljava/lang/StringBuilder;"
                                "toString"
                                "()Ljava/lang/String;")))
                          (progn
                            (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                              (dex-const-string (dex-utf16 60 47 112 62 10)))
                            (let*
                              ((k-2 2))
                              (block break-13
                                (loop
                                  (unless (dex-if-lt k-2 count) (return-from break-13))
                                  (block continue-14
                                    (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                      (dex-const-string "<br>")))
                                  (setq k-2 (dex-add-int k-2 1)))))
                            (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                              (dex-const-string "<p dir=\"ltr\">")))))
                      (setq i-2 end-2))))))))
        (return-from method
          (dex-invoke-virtual
            (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string (dex-utf16 60 47 112 62 10)))
            "Ljava/lang/StringBuilder;"
            "toString"
            "()Ljava/lang/String;"))))))
(defjava "Landroid/text/Html;" "withinStyle" "(Ljava/lang/StringBuilder;Landroid/text/Spanned;II)V" :ret :void
  :args ((out :jobject) (text :jobject) (start :jint) (end :jint))
  :access (:private :static)
  (let
    ((st 0) (t% 0) (u 0) (f 0) (img 0))
    (block method
      (let*
        ((i start) (next 0))
        (block break-1
          (loop
            (unless (dex-if-lt i end) (return-from break-1))
            (block continue-2
              (progn
                (setq next
                  (dex-invoke-interface text "Landroid/text/Spanned;" "nextSpanTransition"
                    "(IILjava/lang/Class;)I"
                    i
                    end
                    (dex-const-class "Landroid/text/style/CharacterStyle;")))
                (let
                  ((spans (dex-check-cast "[Landroid/text/style/CharacterStyle;" (dex-invoke-interface text "Landroid/text/Spanned;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" i next (dex-const-class "Landroid/text/style/CharacterStyle;")))))
                  (let
                    ((closes (let ((%new-3 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V") %new-3)))
                    (let
                      ((replaced 0))
                      (let
                        ((%array-12 spans) (%i-13 0) (s 0))
                        (block break-4
                          (loop
                            (unless (dex-if-lt %i-13 (dex-array-length %array-12)) (return-from break-4))
                            (setq s (dex-aget-object %array-12 %i-13))
                            (block continue-5
                              (if
                                (let
                                  ((%object-6 s))
                                  (and
                                    (dex-if-nez (dex-instance-of %object-6 "Landroid/text/style/StyleSpan;"))
                                    (progn
                                      (setq st (dex-check-cast "Landroid/text/style/StyleSpan;" %object-6))
                                      t)))
                                (progn
                                  (when
                                    (dex-if-nez
                                      (dex-and-int
                                        (dex-invoke-virtual st "Landroid/text/style/StyleSpan;" "getStyle"
                                          "()I")
                                        (dex-sget "Landroid/graphics/Typeface;" "BOLD" "I")))
                                    (progn
                                      (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                        (dex-const-string "<b>"))
                                      (dex-invoke-virtual closes "Ljava/util/ArrayList;" "add"
                                        "(Ljava/lang/Object;)Z"
                                        (dex-const-string "</b>"))))
                                  (when
                                    (dex-if-nez
                                      (dex-and-int
                                        (dex-invoke-virtual st "Landroid/text/style/StyleSpan;" "getStyle"
                                          "()I")
                                        (dex-sget "Landroid/graphics/Typeface;" "ITALIC" "I")))
                                    (progn
                                      (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                        (dex-const-string "<i>"))
                                      (dex-invoke-virtual closes "Ljava/util/ArrayList;" "add"
                                        "(Ljava/lang/Object;)Z"
                                        (dex-const-string "</i>")))))
                                (if
                                  (and
                                    (let
                                      ((%object-7 s))
                                      (and
                                        (dex-if-nez
                                          (dex-instance-of %object-7 "Landroid/text/style/TypefaceSpan;"))
                                        (progn
                                          (setq t%
                                            (dex-check-cast "Landroid/text/style/TypefaceSpan;" %object-7))
                                          t)))
                                    (dex-if-nez
                                      (dex-invoke-virtual
                                        (dex-const-string "monospace")
                                        "Ljava/lang/String;"
                                        "equals"
                                        "(Ljava/lang/Object;)Z"
                                        (dex-invoke-virtual t% "Landroid/text/style/TypefaceSpan;" "getFamily"
                                          "()Ljava/lang/String;"))))
                                  (progn
                                    (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                      (dex-const-string "<tt>"))
                                    (dex-invoke-virtual closes "Ljava/util/ArrayList;" "add"
                                      "(Ljava/lang/Object;)Z"
                                      (dex-const-string "</tt>")))
                                  (if
                                    (dex-if-nez (dex-instance-of s "Landroid/text/style/SuperscriptSpan;"))
                                    (progn
                                      (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                        (dex-const-string "<sup>"))
                                      (dex-invoke-virtual closes "Ljava/util/ArrayList;" "add"
                                        "(Ljava/lang/Object;)Z"
                                        (dex-const-string "</sup>")))
                                    (if
                                      (dex-if-nez (dex-instance-of s "Landroid/text/style/SubscriptSpan;"))
                                      (progn
                                        (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                          (dex-const-string "<sub>"))
                                        (dex-invoke-virtual closes "Ljava/util/ArrayList;" "add"
                                          "(Ljava/lang/Object;)Z"
                                          (dex-const-string "</sub>")))
                                      (if
                                        (dex-if-nez (dex-instance-of s "Landroid/text/style/UnderlineSpan;"))
                                        (progn
                                          (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                            (dex-const-string "<u>"))
                                          (dex-invoke-virtual closes "Ljava/util/ArrayList;" "add"
                                            "(Ljava/lang/Object;)Z"
                                            (dex-const-string "</u>")))
                                        (if
                                          (dex-if-nez
                                            (dex-instance-of s "Landroid/text/style/StrikethroughSpan;"))
                                          (progn
                                            (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                              (dex-const-string
                                                "<span style=\"text-decoration:line-through;\">"))
                                            (dex-invoke-virtual closes "Ljava/util/ArrayList;" "add"
                                              "(Ljava/lang/Object;)Z"
                                              (dex-const-string "</span>")))
                                          (if
                                            (let
                                              ((%object-8 s))
                                              (and
                                                (dex-if-nez
                                                  (dex-instance-of %object-8 "Landroid/text/style/URLSpan;"))
                                                (progn
                                                  (setq u
                                                    (dex-check-cast "Landroid/text/style/URLSpan;" %object-8))
                                                  t)))
                                            (progn
                                              (dex-invoke-virtual
                                                (dex-invoke-virtual
                                                  (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                                    (dex-const-string "<a href=\""))
                                                  "Ljava/lang/StringBuilder;"
                                                  "append"
                                                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                                  (dex-invoke-virtual u "Landroid/text/style/URLSpan;" "getURL"
                                                    "()Ljava/lang/String;"))
                                                "Ljava/lang/StringBuilder;"
                                                "append"
                                                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                                (dex-const-string "\">"))
                                              (dex-invoke-virtual closes "Ljava/util/ArrayList;" "add"
                                                "(Ljava/lang/Object;)Z"
                                                (dex-const-string "</a>")))
                                            (if
                                              (let
                                                ((%object-9 s))
                                                (and
                                                  (dex-if-nez
                                                    (dex-instance-of %object-9
                                                      "Landroid/text/style/ForegroundColorSpan;"))
                                                  (progn
                                                    (setq f
                                                      (dex-check-cast
                                                        "Landroid/text/style/ForegroundColorSpan;"
                                                        %object-9))
                                                    t)))
                                              (progn
                                                (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                                  (dex-invoke-static "Ljava/lang/String;" "format"
                                                    "(Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
                                                    (dex-const-string "<span style=\"color:#%06X;\">")
                                                    (let
                                                      ((%varargs-10 (dex-new-array "[Ljava/lang/Object;" 1)))
                                                      (dex-aput-object %varargs-10 0
                                                        (dex-invoke-static "Ljava/lang/Integer;" "valueOf"
                                                          "(I)Ljava/lang/Integer;"
                                                          (dex-and-int
                                                            (dex-invoke-virtual f
                                                              "Landroid/text/style/ForegroundColorSpan;"
                                                              "getForegroundColor"
                                                              "()I")
                                                            16777215)))
                                                      %varargs-10)))
                                                (dex-invoke-virtual closes "Ljava/util/ArrayList;" "add"
                                                  "(Ljava/lang/Object;)Z"
                                                  (dex-const-string "</span>")))
                                              (when
                                                (let
                                                  ((%object-11 s))
                                                  (and
                                                    (dex-if-nez
                                                      (dex-instance-of %object-11
                                                        "Landroid/text/style/ImageSpan;"))
                                                    (progn
                                                      (setq img
                                                        (dex-check-cast "Landroid/text/style/ImageSpan;"
                                                          %object-11))
                                                      t)))
                                                (progn
                                                  (dex-invoke-virtual
                                                    (dex-invoke-virtual
                                                      (dex-invoke-virtual out "Ljava/lang/StringBuilder;"
                                                        "append"
                                                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                                        (dex-const-string "<img src=\""))
                                                      "Ljava/lang/StringBuilder;"
                                                      "append"
                                                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                                      (dex-invoke-virtual img "Landroid/text/style/ImageSpan;"
                                                        "getSource"
                                                        "()Ljava/lang/String;"))
                                                    "Ljava/lang/StringBuilder;"
                                                    "append"
                                                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                                    (dex-const-string "\">"))
                                                  (setq replaced 1))))))))))))
                            (setq %i-13 (dex-add-int %i-13 1)))))
                      (when
                        (not (dex-if-nez replaced))
                        (dex-invoke-static "Landroid/text/Html;" "escape"
                          "(Ljava/lang/StringBuilder;Ljava/lang/CharSequence;II)V"
                          out
                          text
                          i
                          next))
                      (let*
                        ((k (dex-sub-int (dex-invoke-virtual closes "Ljava/util/ArrayList;" "size" "()I") 1)))
                        (block break-14
                          (loop
                            (unless (dex-if-gez k) (return-from break-14))
                            (block continue-15
                              (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                (dex-check-cast "Ljava/lang/String;"
                                  (dex-invoke-virtual closes "Ljava/util/ArrayList;" "get"
                                    "(I)Ljava/lang/Object;"
                                    k))))
                            (setq k (dex-sub-int k 1))))))))))
            (setq i next)))))))
(defjava "Landroid/text/Html;" "escapeHtml" "(Ljava/lang/CharSequence;)Ljava/lang/String;" :ret :jstring :args
  ((text :jobject))
  :access (:public :static)
  (block method
    (let
      ((out (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (dex-invoke-static "Landroid/text/Html;" "escape"
        "(Ljava/lang/StringBuilder;Ljava/lang/CharSequence;II)V"
        out
        text
        0
        (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I"))
      (return-from method
        (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/text/Html;" "escape" "(Ljava/lang/StringBuilder;Ljava/lang/CharSequence;II)V" :ret :void
  :args ((out :jobject) (text :jobject) (start :jint) (end :jint))
  :access (:private :static)
  (block method
    (let*
      ((i start))
      (block break-1
        (loop
          (unless (dex-if-lt i end) (return-from break-1))
          (block continue-2
            (let
              ((c (dex-invoke-interface text "Ljava/lang/CharSequence;" "charAt" "(I)C" i)))
              (if
                (dex-if-eq c 60)
                (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "&lt;"))
                (if
                  (dex-if-eq c 62)
                  (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "&gt;"))
                  (if
                    (dex-if-eq c 38)
                    (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "&amp;"))
                    (if
                      (and
                        (and
                          (dex-if-nez (dex-invoke-static "Ljava/lang/Character;" "isHighSurrogate" "(C)Z" c))
                          (dex-if-lt (dex-add-int i 1) end))
                        (dex-if-nez
                          (dex-invoke-static "Ljava/lang/Character;" "isLowSurrogate" "(C)Z"
                            (dex-invoke-interface text "Ljava/lang/CharSequence;" "charAt" "(I)C"
                              (dex-add-int i 1)))))
                      (dex-invoke-virtual
                        (dex-invoke-virtual
                          (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-const-string "&#"))
                          "Ljava/lang/StringBuilder;"
                          "append"
                          "(I)Ljava/lang/StringBuilder;"
                          (dex-invoke-static "Ljava/lang/Character;" "toCodePoint" "(CC)I" c
                            (dex-invoke-interface text "Ljava/lang/CharSequence;" "charAt" "(I)C"
                              (setq i (dex-add-int i 1)))))
                        "Ljava/lang/StringBuilder;"
                        "append"
                        "(C)Ljava/lang/StringBuilder;"
                        59)
                      (if
                        (or (dex-if-gt c 126) (dex-if-lt c 32))
                        (dex-invoke-virtual
                          (dex-invoke-virtual
                            (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                              (dex-const-string "&#"))
                            "Ljava/lang/StringBuilder;"
                            "append"
                            "(I)Ljava/lang/StringBuilder;"
                            c)
                          "Ljava/lang/StringBuilder;"
                          "append"
                          "(C)Ljava/lang/StringBuilder;"
                          59)
                        (if
                          (dex-if-eq c 32)
                          (progn
                            (block break-4
                              (loop
                                (unless
                                  (and
                                    (dex-if-lt (dex-add-int i 1) end)
                                    (dex-if-eq
                                      (dex-invoke-interface text "Ljava/lang/CharSequence;" "charAt" "(I)C"
                                        (dex-add-int i 1))
                                      32))
                                  (return-from break-4))
                                (block continue-5
                                  (progn
                                    (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                      (dex-const-string "&nbsp;"))
                                    (setq i (dex-add-int i 1))))))
                            (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                              "(C)Ljava/lang/StringBuilder;"
                              32))
                          (dex-invoke-virtual out "Ljava/lang/StringBuilder;" "append"
                            "(C)Ljava/lang/StringBuilder;"
                            c)))))))))
          (setq i (dex-add-int i 1)))))))
(defjava "Landroid/text/Html;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/Html;" "HEADING_SIZES" "[F"
      (let
        ((%array-1 (dex-new-array "[F" 6)))
        (dex-aput %array-1 0 (dex-const-float #x3FC00000))
        (dex-aput %array-1 1 (dex-const-float #x3FB33333))
        (dex-aput %array-1 2 (dex-const-float #x3FA66666))
        (dex-aput %array-1 3 (dex-const-float #x3F99999A))
        (dex-aput %array-1 4 (dex-const-float #x3F8CCCCD))
        (dex-aput %array-1 5 (dex-const-float #x3F800000))
        %array-1))
    (dex-sput-object "Landroid/text/Html;" "ATTR" "Ljava/util/regex/Pattern;"
      (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;)Ljava/util/regex/Pattern;"
        (dex-const-string "([A-Za-z_:][-\\w:.]*)\\s*(?:=\\s*(?:\"([^\"]*)\"|'([^']*)'|([^\\s\"'>]+)))?")))
    (dex-sput-object "Landroid/text/Html;" "ENTITY" "Ljava/util/regex/Pattern;"
      (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;)Ljava/util/regex/Pattern;"
        (dex-const-string "&(#[0-9]+|#[xX][0-9a-fA-F]+|[A-Za-z]+);")))))
(defjava-class "Landroid/text/Html$ImageGetter;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/text/Html.java"
  :outer "Landroid/text/Html;")
(defjava "Landroid/text/Html$ImageGetter;" "getDrawable"
  "(Ljava/lang/String;)Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ((source :jstring))
  :access (:public :abstract))
(defjava-class "Landroid/text/Html$TagHandler;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/text/Html.java"
  :outer "Landroid/text/Html;")
(defjava "Landroid/text/Html$TagHandler;" "handleTag"
  "(ZLjava/lang/String;Landroid/text/Editable;Lorg/xml/sax/XMLReader;)V"
  :ret :void
  :args ((opening :jboolean) (tag :jstring) (output :jobject) (xml-reader :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/text/Html$Open;" :super "Ljava/lang/Object;" :access
  (:private :static :final)
  :source "android/text/Html.java"
  :outer "Landroid/text/Html;")
(defjava-field "Landroid/text/Html$Open;" "tag" "Ljava/lang/String;" :type :jstring :access (:final))
(defjava-field "Landroid/text/Html$Open;" "start" "I" :type :jint :access (:final))
(defjava-field "Landroid/text/Html$Open;" "attrs" "Ljava/util/Map;" :type :jobject :access (:final))
(defjava "Landroid/text/Html$Open;" "<init>" "(Ljava/lang/String;ILjava/util/Map;)V" :ret :void :args
  ((tag :jstring) (start :jint) (attrs :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/Html$Open;" "tag" "Ljava/lang/String;" tag)
    (dex-iput this "Landroid/text/Html$Open;" "start" "I" start)
    (dex-iput-object this "Landroid/text/Html$Open;" "attrs" "Ljava/util/Map;" attrs)))
(defjava-class "Landroid/text/InputFilter;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/text/InputFilter.java")
(defjava "Landroid/text/InputFilter;" "filter"
  "(Ljava/lang/CharSequence;IILandroid/text/Spanned;II)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((source :jobject) (start :jint) (end :jint) (dest :jobject) (dstart :jint) (dend :jint))
  :access (:public :abstract))
(defjava-class "Landroid/text/InputFilter$LengthFilter;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/InputFilter;")
  :access (:public :static)
  :source "android/text/InputFilter.java"
  :outer "Landroid/text/InputFilter;")
(defjava-field "Landroid/text/InputFilter$LengthFilter;" "max" "I" :type :jint :access (:private :final))
(defjava "Landroid/text/InputFilter$LengthFilter;" "<init>" "(I)V" :ret :void :args
  ((max :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/text/InputFilter$LengthFilter;" "max" "I" max)))
(defjava "Landroid/text/InputFilter$LengthFilter;" "getMax" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/InputFilter$LengthFilter;" "max" "I"))))
(defjava "Landroid/text/InputFilter$LengthFilter;" "filter"
  "(Ljava/lang/CharSequence;IILandroid/text/Spanned;II)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((source :jobject) (start :jint) (end :jint) (dest :jobject) (dstart :jint) (dend :jint))
  :access (:public)
  (block method
    (let
      ((keep (dex-sub-int (dex-iget this "Landroid/text/InputFilter$LengthFilter;" "max" "I") (dex-sub-int (dex-invoke-interface dest "Landroid/text/Spanned;" "length" "()I") (dex-sub-int dend dstart)))))
      (when (dex-if-lez keep) (return-from method (dex-const-string "")))
      (when (dex-if-ge keep (dex-sub-int end start)) (return-from method 0))
      (setq keep (dex-add-int keep start))
      (when
        (and
          (dex-if-nez
            (dex-invoke-static "Ljava/lang/Character;" "isHighSurrogate" "(C)Z"
              (dex-invoke-interface source "Ljava/lang/CharSequence;" "charAt" "(I)C" (dex-sub-int keep 1))))
          (dex-if-eq (setq keep (dex-sub-int keep 1)) start))
        (return-from method (dex-const-string "")))
      (return-from method
        (dex-invoke-interface source "Ljava/lang/CharSequence;" "subSequence" "(II)Ljava/lang/CharSequence;"
          start
          keep)))))
(defjava-class "Landroid/text/InputFilter$AllCaps;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/InputFilter;")
  :access (:public :static)
  :source "android/text/InputFilter.java"
  :outer "Landroid/text/InputFilter;")
(defjava-field "Landroid/text/InputFilter$AllCaps;" "locale" "Ljava/util/Locale;" :type :jobject :access
  (:private :final))
(defjava "Landroid/text/InputFilter$AllCaps;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/InputFilter$AllCaps;" "locale" "Ljava/util/Locale;" 0)))
(defjava "Landroid/text/InputFilter$AllCaps;" "<init>" "(Ljava/util/Locale;)V" :ret :void :args
  ((locale :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/InputFilter$AllCaps;" "locale" "Ljava/util/Locale;" locale)))
(defjava "Landroid/text/InputFilter$AllCaps;" "filter"
  "(Ljava/lang/CharSequence;IILandroid/text/Spanned;II)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((source :jobject) (start :jint) (end :jint) (dest :jobject) (dstart :jint) (dend :jint))
  :access (:public)
  (block method
    (let
      ((in (dex-invoke-interface (dex-invoke-interface source "Ljava/lang/CharSequence;" "subSequence" "(II)Ljava/lang/CharSequence;" start end) "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;")))
      (let
        ((up (dex-invoke-virtual in "Ljava/lang/String;" "toUpperCase" "(Ljava/util/Locale;)Ljava/lang/String;" (if (dex-if-nez (dex-iget-object this "Landroid/text/InputFilter$AllCaps;" "locale" "Ljava/util/Locale;")) (dex-iget-object this "Landroid/text/InputFilter$AllCaps;" "locale" "Ljava/util/Locale;") (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;")))))
        (return-from method
          (if
            (dex-if-nez (dex-invoke-virtual up "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z" in))
            0
            up))))))
(defjava-class "Landroid/text/InputType;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/text/InputType.java")
(defjava-field "Landroid/text/InputType;" "TYPE_MASK_CLASS" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/text/InputType;" "TYPE_MASK_VARIATION" "I" :type :jint :access
  (:public :static :final)
  :value 4080)
(defjava-field "Landroid/text/InputType;" "TYPE_MASK_FLAGS" "I" :type :jint :access
  (:public :static :final)
  :value 16773120)
(defjava-field "Landroid/text/InputType;" "TYPE_NULL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/text/InputType;" "TYPE_CLASS_TEXT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_FLAG_CAP_CHARACTERS" "I" :type :jint :access
  (:public :static :final)
  :value 4096)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_FLAG_CAP_WORDS" "I" :type :jint :access
  (:public :static :final)
  :value 8192)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_FLAG_CAP_SENTENCES" "I" :type :jint :access
  (:public :static :final)
  :value 16384)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_FLAG_AUTO_CORRECT" "I" :type :jint :access
  (:public :static :final)
  :value 32768)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_FLAG_AUTO_COMPLETE" "I" :type :jint :access
  (:public :static :final)
  :value 65536)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_FLAG_MULTI_LINE" "I" :type :jint :access
  (:public :static :final)
  :value 131072)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_FLAG_IME_MULTI_LINE" "I" :type :jint :access
  (:public :static :final)
  :value 262144)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_FLAG_NO_SUGGESTIONS" "I" :type :jint :access
  (:public :static :final)
  :value 524288)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_VARIATION_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_VARIATION_URI" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_VARIATION_EMAIL_ADDRESS" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_VARIATION_PASSWORD" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_VARIATION_VISIBLE_PASSWORD" "I" :type :jint :access
  (:public :static :final)
  :value 144)
(defjava-field "Landroid/text/InputType;" "TYPE_TEXT_VARIATION_WEB_PASSWORD" "I" :type :jint :access
  (:public :static :final)
  :value 224)
(defjava-field "Landroid/text/InputType;" "TYPE_CLASS_NUMBER" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/text/InputType;" "TYPE_NUMBER_FLAG_SIGNED" "I" :type :jint :access
  (:public :static :final)
  :value 4096)
(defjava-field "Landroid/text/InputType;" "TYPE_NUMBER_FLAG_DECIMAL" "I" :type :jint :access
  (:public :static :final)
  :value 8192)
(defjava-field "Landroid/text/InputType;" "TYPE_NUMBER_VARIATION_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/text/InputType;" "TYPE_NUMBER_VARIATION_PASSWORD" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/text/InputType;" "TYPE_CLASS_PHONE" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/text/InputType;" "TYPE_CLASS_DATETIME" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/text/InputType;" "TYPE_DATETIME_VARIATION_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/text/InputType;" "TYPE_DATETIME_VARIATION_DATE" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/text/InputType;" "TYPE_DATETIME_VARIATION_TIME" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-class "Landroid/text/Layout;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/text/Layout.java")
(defjava-field "Landroid/text/Layout;" "DIR_LEFT_TO_RIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/Layout;" "DIR_RIGHT_TO_LEFT" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/text/Layout;" "BREAK_STRATEGY_SIMPLE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/text/Layout;" "BREAK_STRATEGY_HIGH_QUALITY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/Layout;" "BREAK_STRATEGY_BALANCED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/text/Layout;" "HYPHENATION_FREQUENCY_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/text/Layout;" "HYPHENATION_FREQUENCY_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/Layout;" "HYPHENATION_FREQUENCY_FULL" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/text/Layout;" "HYPHENATION_FREQUENCY_NORMAL_FAST" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/text/Layout;" "HYPHENATION_FREQUENCY_FULL_FAST" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/text/Layout;" "JUSTIFICATION_MODE_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/text/Layout;" "JUSTIFICATION_MODE_INTER_WORD" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/Layout;" "JUSTIFICATION_MODE_INTER_CHARACTER" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/text/Layout;" "DEFAULT_LINESPACING_MULTIPLIER" "F" :type :jfloat :access
  (:public :static :final)
  :value (dex-const-float #x3F800000))
(defjava-field "Landroid/text/Layout;" "DEFAULT_LINESPACING_ADDITION" "F" :type :jfloat :access
  (:public :static :final)
  :value (dex-const-float #x0))
(defjava-field "Landroid/text/Layout;" "INCLUSION_STRATEGY_ANY_OVERLAP"
  "Landroid/text/Layout$TextInclusionStrategy;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/text/Layout;" "INCLUSION_STRATEGY_CONTAINS_CENTER"
  "Landroid/text/Layout$TextInclusionStrategy;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/text/Layout;" "INCLUSION_STRATEGY_CONTAINS_ALL"
  "Landroid/text/Layout$TextInclusionStrategy;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/text/Layout;" "text" "Ljava/lang/CharSequence;" :type :jobject :access (:private))
(defjava-field "Landroid/text/Layout;" "paint" "Landroid/text/TextPaint;" :type :jobject :access (:private))
(defjava-field "Landroid/text/Layout;" "width" "I" :type :jint :access (:private))
(defjava-field "Landroid/text/Layout;" "alignment" "Landroid/text/Layout$Alignment;" :type :jobject :access
  (:private))
(defjava-field "Landroid/text/Layout;" "spacingMult" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/text/Layout;" "spacingAdd" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/text/Layout;" "lineCount" "I" :type :jint)
(defjava-field "Landroid/text/Layout;" "starts" "[I" :type :jarray)
(defjava-field "Landroid/text/Layout;" "tops" "[I" :type :jarray)
(defjava-field "Landroid/text/Layout;" "ascents" "[I" :type :jarray)
(defjava-field "Landroid/text/Layout;" "descents" "[I" :type :jarray)
(defjava-field "Landroid/text/Layout;" "ellipsisStarts" "[I" :type :jarray)
(defjava-field "Landroid/text/Layout;" "ellipsisCounts" "[I" :type :jarray)
(defjava-field "Landroid/text/Layout;" "margins" "[I" :type :jarray)
(defjava-field "Landroid/text/Layout;" "lineWidths" "[F" :type :jarray)
(defjava-field "Landroid/text/Layout;" "advances" "[F" :type :jarray)
(defjava-field "Landroid/text/Layout;" "topPadding" "I" :type :jint)
(defjava-field "Landroid/text/Layout;" "bottomPadding" "I" :type :jint)
(defjava-field "Landroid/text/Layout;" "leftIndents" "[I" :type :jarray :access (:private))
(defjava-field "Landroid/text/Layout;" "rightIndents" "[I" :type :jarray :access (:private))
(defjava "Landroid/text/Layout;" "<init>"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FF)V"
  :ret :void
  :args ((text :jobject)
          (paint :jobject)
          (width :jint)
          (align :jobject)
          (spacing-mult :jfloat)
          (spacing-add :jfloat))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/Layout;" "starts" "[I" (dex-new-array "[I" 2))
    (dex-iput-object this "Landroid/text/Layout;" "tops" "[I" (dex-new-array "[I" 2))
    (dex-iput-object this "Landroid/text/Layout;" "ascents" "[I" (dex-new-array "[I" 1))
    (dex-iput-object this "Landroid/text/Layout;" "descents" "[I" (dex-new-array "[I" 1))
    (dex-iput-object this "Landroid/text/Layout;" "ellipsisStarts" "[I" (dex-new-array "[I" 1))
    (dex-iput-object this "Landroid/text/Layout;" "ellipsisCounts" "[I" (dex-new-array "[I" 1))
    (dex-iput-object this "Landroid/text/Layout;" "margins" "[I" (dex-new-array "[I" 1))
    (dex-iput-object this "Landroid/text/Layout;" "lineWidths" "[F" (dex-new-array "[F" 1))
    (dex-iput-object this "Landroid/text/Layout;" "advances" "[F" (dex-new-array "[F" 0))
    (when
      (dex-if-ltz width)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Layout: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                width)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " < 0"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput-object this "Landroid/text/Layout;" "text" "Ljava/lang/CharSequence;" text)
    (dex-iput-object this "Landroid/text/Layout;" "paint" "Landroid/text/TextPaint;" paint)
    (dex-iput this "Landroid/text/Layout;" "width" "I" width)
    (dex-iput-object this "Landroid/text/Layout;" "alignment" "Landroid/text/Layout$Alignment;"
      (if
        (dex-if-nez align)
        align
        (dex-sget-object "Landroid/text/Layout$Alignment;" "ALIGN_NORMAL" "Landroid/text/Layout$Alignment;")))
    (dex-iput this "Landroid/text/Layout;" "spacingMult" "F" spacing-mult)
    (dex-iput this "Landroid/text/Layout;" "spacingAdd" "F" spacing-add)))
(defjava "Landroid/text/Layout;" "measuring"
  "(Landroid/text/TextPaint;Landroid/text/Spanned;IIZ)Landroid/text/TextPaint;"
  :ret :jobject
  :args ((base :jobject) (sp :jobject) (start :jint) (end :jint) (draw :jboolean))
  :access (:private :static)
  (block method
    (let
      ((wp (let ((%new-1 (dex-new-instance "Landroid/text/TextPaint;"))) (dex-invoke-direct %new-1 "Landroid/text/TextPaint;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual wp "Landroid/text/TextPaint;" "set" "(Landroid/text/TextPaint;)V" base)
      (when (dex-if-eqz sp) (return-from method wp))
      (let
        ((%array-4 (dex-check-cast "[Landroid/text/style/MetricAffectingSpan;" (dex-invoke-static "Landroid/text/Layout;" "covering" "(Landroid/text/Spanned;IILjava/lang/Class;)[Ljava/lang/Object;" sp start end (dex-const-class "Landroid/text/style/MetricAffectingSpan;"))))
          (%i-5 0)
          (s 0))
        (block break-2
          (loop
            (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
            (setq s (dex-aget-object %array-4 %i-5))
            (block continue-3
              (dex-invoke-virtual s "Landroid/text/style/MetricAffectingSpan;" "updateMeasureState"
                "(Landroid/text/TextPaint;)V"
                wp))
            (setq %i-5 (dex-add-int %i-5 1)))))
      (when
        (dex-if-nez draw)
        (let
          ((%array-8 (dex-check-cast "[Landroid/text/style/CharacterStyle;" (dex-invoke-static "Landroid/text/Layout;" "covering" "(Landroid/text/Spanned;IILjava/lang/Class;)[Ljava/lang/Object;" sp start end (dex-const-class "Landroid/text/style/CharacterStyle;"))))
            (%i-9 0)
            (s-2 0))
          (block break-6
            (loop
              (unless (dex-if-lt %i-9 (dex-array-length %array-8)) (return-from break-6))
              (setq s-2 (dex-aget-object %array-8 %i-9))
              (block continue-7
                (dex-invoke-virtual s-2 "Landroid/text/style/CharacterStyle;" "updateDrawState"
                  "(Landroid/text/TextPaint;)V"
                  wp))
              (setq %i-9 (dex-add-int %i-9 1))))))
      (return-from method wp))))
(defjava "Landroid/text/Layout;" "covering" "(Landroid/text/Spanned;IILjava/lang/Class;)[Ljava/lang/Object;"
  :ret :jarray
  :args ((sp :jobject) (start :jint) (end :jint) (type :jclass))
  :access (:private :static)
  (block method
    (let
      ((all (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" start end type)))
      (let
        ((n 0))
        (let
          ((%array-7 all) (%i-8 0) (s 0))
          (block break-1
            (loop
              (unless (dex-if-lt %i-8 (dex-array-length %array-7)) (return-from break-1))
              (setq s (dex-aget-object %array-7 %i-8))
              (block continue-2
                (let
                  ((a (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpanStart" "(Ljava/lang/Object;)I" s)))
                  (let
                    ((b (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpanEnd" "(Ljava/lang/Object;)I" s)))
                    (when
                      (and (and (dex-if-lt a b) (dex-if-lt a end)) (dex-if-gt b start))
                      (let*
                        ((%array-3 all)
                          (%index-4
                            (let* ((%old-5 n) (%new-6 (dex-add-int %old-5 1))) (setq n %new-6) %old-5)))
                        (dex-aput-object %array-3 %index-4 s))))))
              (setq %i-8 (dex-add-int %i-8 1)))))
        (return-from method
          (if
            (dex-if-eq n (dex-array-length all))
            all
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([Ljava/lang/Object;I)[Ljava/lang/Object;" all n)))))))
(defjava "Landroid/text/Layout;" "measure"
  "(Ljava/lang/CharSequence;II)[Landroid/graphics/Paint$FontMetricsInt;"
  :ret :jarray
  :args ((t% :jobject) (start :jint) (end :jint))
  :access (:private)
  (let
    ((s 0))
    (block method
      (dex-iput-object this "Landroid/text/Layout;" "advances" "[F"
        (dex-new-array "[F" (dex-invoke-interface t% "Ljava/lang/CharSequence;" "length" "()I")))
      (let
        ((fm (dex-new-array "[Landroid/graphics/Paint$FontMetricsInt;" (dex-add-int (dex-invoke-interface t% "Ljava/lang/CharSequence;" "length" "()I") 1))))
        (let
          ((sp (if (let ((%object-1 t%)) (and (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spanned;")) (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-1)) t))) s 0)))
          (let
            ((chars (dex-new-array "[C" (dex-invoke-interface t% "Ljava/lang/CharSequence;" "length" "()I"))))
            (dex-invoke-static "Landroid/text/TextUtils;" "getChars" "(Ljava/lang/CharSequence;II[CI)V" t% 0
              (dex-invoke-interface t% "Ljava/lang/CharSequence;" "length" "()I")
              chars
              0)
            (let
              ((base (dex-invoke-virtual (dex-iget-object this "Landroid/text/Layout;" "paint" "Landroid/text/TextPaint;") "Landroid/text/TextPaint;" "getFontMetricsInt" "()Landroid/graphics/Paint$FontMetricsInt;")))
              (let*
                ((i start))
                (block break-2
                  (loop
                    (unless (dex-if-lt i end) (return-from break-2))
                    (block continue-3
                      (let
                        ((next (if (dex-if-nez sp) (dex-invoke-interface sp "Landroid/text/Spanned;" "nextSpanTransition" "(IILjava/lang/Class;)I" i end (dex-const-class "Landroid/text/style/MetricAffectingSpan;")) end)))
                        (let
                          ((wp (dex-invoke-static "Landroid/text/Layout;" "measuring" "(Landroid/text/TextPaint;Landroid/text/Spanned;IIZ)Landroid/text/TextPaint;" (dex-iget-object this "Landroid/text/Layout;" "paint" "Landroid/text/TextPaint;") sp i next 0)))
                          (let
                            ((m (dex-invoke-virtual wp "Landroid/text/TextPaint;" "getFontMetricsInt" "()Landroid/graphics/Paint$FontMetricsInt;")))
                            (let
                              ((rep (if (dex-if-nez sp) (dex-check-cast "[Landroid/text/style/ReplacementSpan;" (dex-invoke-static "Landroid/text/Layout;" "covering" "(Landroid/text/Spanned;IILjava/lang/Class;)[Ljava/lang/Object;" sp i next (dex-const-class "Landroid/text/style/ReplacementSpan;"))) (dex-new-array "[Landroid/text/style/ReplacementSpan;" 0))))
                              (if
                                (dex-if-gtz (dex-array-length rep))
                                (let
                                  ((rm (let ((%new-4 (dex-new-instance "Landroid/graphics/Paint$FontMetricsInt;"))) (dex-invoke-direct %new-4 "Landroid/graphics/Paint$FontMetricsInt;" "<init>" "()V") %new-4)))
                                  (dex-invoke-virtual rm "Landroid/graphics/Paint$FontMetricsInt;" "set"
                                    "(Landroid/graphics/Paint$FontMetricsInt;)V"
                                    m)
                                  (let*
                                    ((%array-5 (dex-iget-object this "Landroid/text/Layout;" "advances" "[F"))
                                      (%index-6 i))
                                    (dex-aput %array-5 %index-6
                                      (dex-int-to-float
                                        (dex-invoke-virtual
                                          (dex-aget-object rep 0)
                                          "Landroid/text/style/ReplacementSpan;"
                                          "getSize"
                                          "(Landroid/graphics/Paint;Ljava/lang/CharSequence;IILandroid/graphics/Paint$FontMetricsInt;)I"
                                          wp
                                          t%
                                          i
                                          next
                                          rm))))
                                  (setq m rm))
                                (let*
                                  ((p i))
                                  (block break-7
                                    (loop
                                      (unless (dex-if-lt p next) (return-from break-7))
                                      (block continue-8
                                        (let
                                          ((nl p))
                                          (block break-9
                                            (loop
                                              (unless
                                                (and
                                                  (dex-if-lt nl next)
                                                  (dex-if-ne (dex-aget-char chars nl) 10))
                                                (return-from break-9))
                                              (block continue-10 (setq nl (dex-add-int nl 1)))))
                                          (when
                                            (dex-if-gt nl p)
                                            (dex-invoke-virtual wp "Landroid/text/TextPaint;"
                                              "getTextRunAdvances"
                                              "([CIIIIZ[FI)F"
                                              chars
                                              p
                                              (dex-sub-int nl p)
                                              p
                                              (dex-sub-int nl p)
                                              0
                                              (dex-iget-object this "Landroid/text/Layout;" "advances" "[F")
                                              p))
                                          (setq p (if (dex-if-lt nl next) (dex-add-int nl 1) next))))))))
                              (let*
                                ((k i))
                                (block break-12
                                  (loop
                                    (unless (dex-if-lt k next) (return-from break-12))
                                    (block continue-13
                                      (let*
                                        ((%array-14 fm) (%index-15 k))
                                        (dex-aput-object %array-14 %index-15 m)))
                                    (setq k (dex-add-int k 1)))))
                              (setq i next)))))))))
              (let*
                ((%array-17 fm)
                  (%index-18 (dex-invoke-interface t% "Ljava/lang/CharSequence;" "length" "()I")))
                (dex-aput-object %array-17 %index-18 base))
              (let*
                ((k-2 0))
                (block break-19
                  (loop
                    (unless
                      (dex-if-lt k-2 (dex-invoke-interface t% "Ljava/lang/CharSequence;" "length" "()I"))
                      (return-from break-19))
                    (block continue-20
                      (when
                        (dex-if-eqz (dex-aget-object fm k-2))
                        (let* ((%array-21 fm) (%index-22 k-2)) (dex-aput-object %array-21 %index-22 base))))
                    (setq k-2 (dex-add-int k-2 1)))))
              (return-from method fm))))))))
(defjava "Landroid/text/Layout;" "ensure" "(I)V" :ret :void :args
  ((lines :jint))
  :access (:private)
  (block method
    (when
      (dex-if-lt
        (dex-add-int lines 1)
        (dex-array-length (dex-iget-object this "Landroid/text/Layout;" "starts" "[I")))
      (return-from method))
    (let
      ((n (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" (dex-add-int lines 2) (dex-mul-int (dex-array-length (dex-iget-object this "Landroid/text/Layout;" "starts" "[I")) 2))))
      (dex-iput-object this "Landroid/text/Layout;" "starts" "[I"
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
          (dex-iget-object this "Landroid/text/Layout;" "starts" "[I")
          n))
      (dex-iput-object this "Landroid/text/Layout;" "tops" "[I"
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
          (dex-iget-object this "Landroid/text/Layout;" "tops" "[I")
          n))
      (dex-iput-object this "Landroid/text/Layout;" "ascents" "[I"
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
          (dex-iget-object this "Landroid/text/Layout;" "ascents" "[I")
          n))
      (dex-iput-object this "Landroid/text/Layout;" "descents" "[I"
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
          (dex-iget-object this "Landroid/text/Layout;" "descents" "[I")
          n))
      (dex-iput-object this "Landroid/text/Layout;" "ellipsisStarts" "[I"
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
          (dex-iget-object this "Landroid/text/Layout;" "ellipsisStarts" "[I")
          n))
      (dex-iput-object this "Landroid/text/Layout;" "ellipsisCounts" "[I"
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
          (dex-iget-object this "Landroid/text/Layout;" "ellipsisCounts" "[I")
          n))
      (dex-iput-object this "Landroid/text/Layout;" "margins" "[I"
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
          (dex-iget-object this "Landroid/text/Layout;" "margins" "[I")
          n))
      (dex-iput-object this "Landroid/text/Layout;" "lineWidths" "[F"
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([FI)[F"
          (dex-iget-object this "Landroid/text/Layout;" "lineWidths" "[F")
          n)))))
(defjava "Landroid/text/Layout;" "generate" "(IIILandroid/text/TextUtils$TruncateAt;IZ[I[I)V" :ret :void :args
  ((start :jint)
    (end :jint)
    (max-lines :jint)
    (ellipsize :jobject)
    (ellipsized-width :jint)
    (include-pad :jboolean)
    (left-indents :jarray)
    (right-indents :jarray))
  (let
    ((s 0) (wd 0))
    (block method
      (dex-iput-object this "Landroid/text/Layout;" "leftIndents" "[I" left-indents)
      (dex-iput-object this "Landroid/text/Layout;" "rightIndents" "[I" right-indents)
      (let
        ((t% (dex-iget-object this "Landroid/text/Layout;" "text" "Ljava/lang/CharSequence;")))
        (let
          ((fm (dex-invoke-direct this "Landroid/text/Layout;" "measure" "(Ljava/lang/CharSequence;II)[Landroid/graphics/Paint$FontMetricsInt;" t% start end)))
          (let
            ((sp (if (let ((%object-1 t%)) (and (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spanned;")) (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-1)) t))) s 0)))
            (let
              ((str (dex-invoke-interface t% "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;")))
              (let
                ((break-before (dex-new-array "[Z" (dex-add-int (dex-invoke-interface t% "Ljava/lang/CharSequence;" "length" "()I") 1))))
                (let
                  ((lb (dex-invoke-static "Ljava/text/BreakIterator;" "getLineInstance" "(Ljava/util/Locale;)Ljava/text/BreakIterator;" (dex-invoke-virtual (dex-iget-object this "Landroid/text/Layout;" "paint" "Landroid/text/TextPaint;") "Landroid/text/TextPaint;" "getTextLocale" "()Ljava/util/Locale;"))))
                  (dex-invoke-virtual lb "Ljava/text/BreakIterator;" "setText" "(Ljava/lang/String;)V" str)
                  (let*
                    ((b (dex-invoke-virtual lb "Ljava/text/BreakIterator;" "first" "()I")))
                    (block break-2
                      (loop
                        (unless
                          (dex-if-ne b (dex-sget "Ljava/text/BreakIterator;" "DONE" "I"))
                          (return-from break-2))
                        (block continue-3
                          (let* ((%array-4 break-before) (%index-5 b)) (dex-aput-boolean %array-4 %index-5 1)))
                        (setq b (dex-invoke-virtual lb "Ljava/text/BreakIterator;" "next" "()I")))))
                  (dex-iput this "Landroid/text/Layout;" "lineCount" "I" 0)
                  (let
                    ((pos start))
                    (let
                      ((v 0))
                      (when
                        (dex-if-lez max-lines)
                        (setq max-lines (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I")))
                      (block break-6
                        (loop
                          (block continue-7
                            (progn
                              (dex-invoke-direct this "Landroid/text/Layout;" "ensure" "(I)V"
                                (dex-iget this "Landroid/text/Layout;" "lineCount" "I"))
                              (let
                                ((para-start pos))
                                (block break-8
                                  (loop
                                    (unless
                                      (and
                                        (dex-if-gt para-start start)
                                        (dex-if-ne
                                          (dex-invoke-virtual str "Ljava/lang/String;" "charAt" "(I)C"
                                            (dex-sub-int para-start 1))
                                          10))
                                      (return-from break-8))
                                    (block continue-9 (setq para-start (dex-sub-int para-start 1)))))
                                (let
                                  ((para-end (dex-invoke-virtual str "Ljava/lang/String;" "indexOf" "(II)I" 10 pos)))
                                  (when
                                    (or (dex-if-ltz para-end) (dex-if-ge para-end end))
                                    (setq para-end end))
                                  (let
                                    ((margin 0))
                                    (when
                                      (dex-if-nez sp)
                                      (let
                                        ((%array-13 (dex-check-cast "[Landroid/text/style/LeadingMarginSpan;" (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" para-start para-end (dex-const-class "Landroid/text/style/LeadingMarginSpan;"))))
                                          (%i-14 0)
                                          (m 0))
                                        (block break-11
                                          (loop
                                            (unless
                                              (dex-if-lt %i-14 (dex-array-length %array-13))
                                              (return-from break-11))
                                            (setq m (dex-aget-object %array-13 %i-14))
                                            (block continue-12
                                              (setq margin
                                                (dex-add-int margin
                                                  (dex-invoke-interface m
                                                    "Landroid/text/style/LeadingMarginSpan;"
                                                    "getLeadingMargin"
                                                    "(Z)I"
                                                    (b2i (dex-if-eq pos para-start))))))
                                            (setq %i-14 (dex-add-int %i-14 1))))))
                                    (let
                                      ((indent (dex-add-int (dex-invoke-static "Landroid/text/Layout;" "indent" "([II)I" left-indents (dex-iget this "Landroid/text/Layout;" "lineCount" "I")) (dex-invoke-static "Landroid/text/Layout;" "indent" "([II)I" right-indents (dex-iget this "Landroid/text/Layout;" "lineCount" "I")))))
                                      (let
                                        ((avail (dex-int-to-float (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 1 (dex-sub-int (dex-sub-int (dex-iget this "Landroid/text/Layout;" "width" "I") margin) indent)))))
                                        (let
                                          ((i pos))
                                          (let
                                            ((w (dex-int-to-float 0)))
                                            (let
                                              ((last-break -1))
                                              (block break-15
                                                (loop
                                                  (unless (dex-if-lt i para-end) (return-from break-15))
                                                  (block continue-16
                                                    (let
                                                      ((ch (dex-invoke-virtual str "Ljava/lang/String;" "charAt" "(I)C" i)))
                                                      (when
                                                        (and
                                                          (and
                                                            (dex-if-gtz
                                                              (dex-cmpl-float
                                                                (dex-add-float w
                                                                  (dex-aget
                                                                    (dex-iget-object this
                                                                      "Landroid/text/Layout;"
                                                                      "advances"
                                                                      "[F")
                                                                    i))
                                                                avail))
                                                            (not
                                                              (dex-if-nez
                                                                (dex-invoke-static "Ljava/lang/Character;"
                                                                  "isWhitespace"
                                                                  "(C)Z"
                                                                  ch))))
                                                          (dex-if-gt i pos))
                                                        (return-from break-15))
                                                      (setq w
                                                        (dex-add-float w
                                                          (dex-aget
                                                            (dex-iget-object this "Landroid/text/Layout;"
                                                              "advances"
                                                              "[F")
                                                            i)))
                                                      (setq i (dex-add-int i 1))
                                                      (when
                                                        (and
                                                          (dex-if-nez (dex-aget-boolean break-before i))
                                                          (dex-if-lt i para-end))
                                                        (setq last-break i))))))
                                              (let
                                                ((line-end 0))
                                                (if
                                                  (dex-if-lt i para-end)
                                                  (setq line-end
                                                    (if
                                                      (dex-if-gt last-break pos)
                                                      last-break
                                                      (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" i
                                                        (dex-add-int pos 1))))
                                                  (setq line-end
                                                    (if
                                                      (dex-if-lt para-end end)
                                                      (dex-add-int para-end 1)
                                                      para-end)))
                                                (let
                                                  ((last (b2i (dex-if-ge line-end end))))
                                                  (let
                                                    ((ell-start 0))
                                                    (let
                                                      ((ell-count 0))
                                                      (when
                                                        (and
                                                          (dex-if-eq
                                                            (dex-iget this "Landroid/text/Layout;" "lineCount"
                                                              "I")
                                                            (dex-sub-int max-lines 1))
                                                          (not (dex-if-nez last)))
                                                        (progn
                                                          (when
                                                            (or
                                                              (dex-if-eq ellipsize
                                                                (dex-sget-object
                                                                  "Landroid/text/TextUtils$TruncateAt;"
                                                                  "END"
                                                                  "Landroid/text/TextUtils$TruncateAt;"))
                                                              (dex-if-eq ellipsize
                                                                (dex-sget-object
                                                                  "Landroid/text/TextUtils$TruncateAt;"
                                                                  "END_SMALL"
                                                                  "Landroid/text/TextUtils$TruncateAt;")))
                                                            (let
                                                              ((ell-w (dex-invoke-virtual (dex-iget-object this "Landroid/text/Layout;" "paint" "Landroid/text/TextPaint;") "Landroid/text/TextPaint;" "measureText" "(Ljava/lang/String;)F" (dex-const-string (dex-utf16 8230)))))
                                                              (let
                                                                ((room (dex-sub-float (if (dex-if-gtz ellipsized-width) (dex-invoke-static "Ljava/lang/Math;" "min" "(FF)F" (dex-int-to-float ellipsized-width) avail) avail) ell-w)))
                                                                (let
                                                                  ((visible line-end))
                                                                  (block break-18
                                                                    (loop
                                                                      (unless
                                                                        (and
                                                                          (dex-if-gt visible pos)
                                                                          (or
                                                                            (dex-if-eq
                                                                              (dex-invoke-virtual str
                                                                                "Ljava/lang/String;"
                                                                                "charAt"
                                                                                "(I)C"
                                                                                (dex-sub-int visible 1))
                                                                              10)
                                                                            (dex-if-nez
                                                                              (dex-invoke-static
                                                                                "Ljava/lang/Character;"
                                                                                "isWhitespace"
                                                                                "(C)Z"
                                                                                (dex-invoke-virtual str
                                                                                  "Ljava/lang/String;"
                                                                                  "charAt"
                                                                                  "(I)C"
                                                                                  (dex-sub-int visible 1))))))
                                                                        (return-from break-18))
                                                                      (block continue-19
                                                                        (setq visible (dex-sub-int visible 1)))))
                                                                  (let
                                                                    ((sum (dex-int-to-float 0)))
                                                                    (let
                                                                      ((k pos))
                                                                      (block break-21
                                                                        (loop
                                                                          (unless
                                                                            (and
                                                                              (dex-if-lt k visible)
                                                                              (dex-if-lez
                                                                                (dex-cmpg-float
                                                                                  (dex-add-float sum
                                                                                    (dex-aget
                                                                                      (dex-iget-object this
                                                                                        "Landroid/text/Layout;"
                                                                                        "advances"
                                                                                        "[F")
                                                                                      k))
                                                                                  room)))
                                                                            (return-from break-21))
                                                                          (block continue-22
                                                                            (setq sum
                                                                              (dex-add-float sum
                                                                                (dex-aget
                                                                                  (dex-iget-object this
                                                                                    "Landroid/text/Layout;"
                                                                                    "advances"
                                                                                    "[F")
                                                                                  (let*
                                                                                    ((%old-23 k)
                                                                                      (%new-24
                                                                                        (dex-add-int %old-23 1)))
                                                                                    (setq k %new-24)
                                                                                    %old-23)))))))
                                                                      (let
                                                                        ((text-end para-end))
                                                                        (when
                                                                          (or
                                                                            (dex-if-lt k text-end)
                                                                            (dex-if-lt line-end end))
                                                                          (progn
                                                                            (setq ell-start
                                                                              (dex-sub-int k pos))
                                                                            (setq ell-count
                                                                              (dex-sub-int text-end k))
                                                                            (setq line-end text-end))))))))))
                                                          (setq last 1)))
                                                      (let
                                                        ((m-2 (let ((%new-25 (dex-new-instance "Landroid/graphics/Paint$FontMetricsInt;"))) (dex-invoke-direct %new-25 "Landroid/graphics/Paint$FontMetricsInt;" "<init>" "()V") %new-25)))
                                                        (dex-invoke-virtual m-2
                                                          "Landroid/graphics/Paint$FontMetricsInt;"
                                                          "set"
                                                          "(Landroid/graphics/Paint$FontMetricsInt;)V"
                                                          (dex-aget-object fm
                                                            (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I"
                                                              pos
                                                              (dex-invoke-interface t%
                                                                "Ljava/lang/CharSequence;"
                                                                "length"
                                                                "()I"))))
                                                        (let*
                                                          ((k-2 pos))
                                                          (block break-26
                                                            (loop
                                                              (unless
                                                                (and
                                                                  (dex-if-lt k-2 line-end)
                                                                  (dex-if-lt k-2
                                                                    (dex-invoke-interface t%
                                                                      "Ljava/lang/CharSequence;"
                                                                      "length"
                                                                      "()I")))
                                                                (return-from break-26))
                                                              (block continue-27
                                                                (progn
                                                                  (dex-iput m-2
                                                                    "Landroid/graphics/Paint$FontMetricsInt;"
                                                                    "ascent"
                                                                    "I"
                                                                    (dex-invoke-static "Ljava/lang/Math;" "min"
                                                                      "(II)I"
                                                                      (dex-iget m-2
                                                                        "Landroid/graphics/Paint$FontMetricsInt;"
                                                                        "ascent"
                                                                        "I")
                                                                      (dex-iget
                                                                        (dex-aget-object fm k-2)
                                                                        "Landroid/graphics/Paint$FontMetricsInt;"
                                                                        "ascent"
                                                                        "I")))
                                                                  (dex-iput m-2
                                                                    "Landroid/graphics/Paint$FontMetricsInt;"
                                                                    "descent"
                                                                    "I"
                                                                    (dex-invoke-static "Ljava/lang/Math;" "max"
                                                                      "(II)I"
                                                                      (dex-iget m-2
                                                                        "Landroid/graphics/Paint$FontMetricsInt;"
                                                                        "descent"
                                                                        "I")
                                                                      (dex-iget
                                                                        (dex-aget-object fm k-2)
                                                                        "Landroid/graphics/Paint$FontMetricsInt;"
                                                                        "descent"
                                                                        "I")))
                                                                  (dex-iput m-2
                                                                    "Landroid/graphics/Paint$FontMetricsInt;"
                                                                    "top"
                                                                    "I"
                                                                    (dex-invoke-static "Ljava/lang/Math;" "min"
                                                                      "(II)I"
                                                                      (dex-iget m-2
                                                                        "Landroid/graphics/Paint$FontMetricsInt;"
                                                                        "top"
                                                                        "I")
                                                                      (dex-iget
                                                                        (dex-aget-object fm k-2)
                                                                        "Landroid/graphics/Paint$FontMetricsInt;"
                                                                        "top"
                                                                        "I")))
                                                                  (dex-iput m-2
                                                                    "Landroid/graphics/Paint$FontMetricsInt;"
                                                                    "bottom"
                                                                    "I"
                                                                    (dex-invoke-static "Ljava/lang/Math;" "max"
                                                                      "(II)I"
                                                                      (dex-iget m-2
                                                                        "Landroid/graphics/Paint$FontMetricsInt;"
                                                                        "bottom"
                                                                        "I")
                                                                      (dex-iget
                                                                        (dex-aget-object fm k-2)
                                                                        "Landroid/graphics/Paint$FontMetricsInt;"
                                                                        "bottom"
                                                                        "I")))))
                                                              (setq k-2 (dex-add-int k-2 1)))))
                                                        (when
                                                          (dex-if-nez sp)
                                                          (let
                                                            ((%array-32 (dex-check-cast "[Landroid/text/style/LineHeightSpan;" (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" pos line-end (dex-const-class "Landroid/text/style/LineHeightSpan;"))))
                                                              (%i-33 0)
                                                              (h 0))
                                                            (block break-29
                                                              (loop
                                                                (unless
                                                                  (dex-if-lt %i-33
                                                                    (dex-array-length %array-32))
                                                                  (return-from break-29))
                                                                (setq h (dex-aget-object %array-32 %i-33))
                                                                (block continue-30
                                                                  (let
                                                                    ((span-start (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpanStart" "(Ljava/lang/Object;)I" h)))
                                                                    (let
                                                                      ((span-top (dex-aget (dex-iget-object this "Landroid/text/Layout;" "tops" "[I") (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0 (if (dex-if-eqz (dex-iget this "Landroid/text/Layout;" "lineCount" "I")) 0 (dex-invoke-direct this "Landroid/text/Layout;" "getLineForOffsetIn" "(II)I" span-start (dex-iget this "Landroid/text/Layout;" "lineCount" "I")))))))
                                                                      (if
                                                                        (let
                                                                          ((%object-31 h))
                                                                          (and
                                                                            (dex-if-nez
                                                                              (dex-instance-of %object-31
                                                                                "Landroid/text/style/LineHeightSpan$WithDensity;"))
                                                                            (progn
                                                                              (setq wd
                                                                                (dex-check-cast
                                                                                  "Landroid/text/style/LineHeightSpan$WithDensity;"
                                                                                  %object-31))
                                                                              t)))
                                                                        (dex-invoke-interface wd
                                                                          "Landroid/text/style/LineHeightSpan$WithDensity;"
                                                                          "chooseHeight"
                                                                          "(Ljava/lang/CharSequence;IIIILandroid/graphics/Paint$FontMetricsInt;Landroid/text/TextPaint;)V"
                                                                          t%
                                                                          pos
                                                                          line-end
                                                                          span-top
                                                                          v
                                                                          m-2
                                                                          (dex-iget-object this
                                                                            "Landroid/text/Layout;"
                                                                            "paint"
                                                                            "Landroid/text/TextPaint;"))
                                                                        (dex-invoke-interface h
                                                                          "Landroid/text/style/LineHeightSpan;"
                                                                          "chooseHeight"
                                                                          "(Ljava/lang/CharSequence;IIIILandroid/graphics/Paint$FontMetricsInt;)V"
                                                                          t%
                                                                          pos
                                                                          line-end
                                                                          span-top
                                                                          v
                                                                          m-2)))))
                                                                (setq %i-33 (dex-add-int %i-33 1))))))
                                                        (let
                                                          ((ascent (dex-iget m-2 "Landroid/graphics/Paint$FontMetricsInt;" "ascent" "I")))
                                                          (let
                                                            ((descent (dex-iget m-2 "Landroid/graphics/Paint$FontMetricsInt;" "descent" "I")))
                                                            (when
                                                              (and
                                                                (dex-if-nez include-pad)
                                                                (dex-if-eqz
                                                                  (dex-iget this "Landroid/text/Layout;"
                                                                    "lineCount"
                                                                    "I")))
                                                              (progn
                                                                (dex-iput this "Landroid/text/Layout;"
                                                                  "topPadding"
                                                                  "I"
                                                                  (dex-sub-int
                                                                    (dex-iget m-2
                                                                      "Landroid/graphics/Paint$FontMetricsInt;"
                                                                      "top"
                                                                      "I")
                                                                    (dex-iget m-2
                                                                      "Landroid/graphics/Paint$FontMetricsInt;"
                                                                      "ascent"
                                                                      "I")))
                                                                (setq ascent
                                                                  (dex-iget m-2
                                                                    "Landroid/graphics/Paint$FontMetricsInt;"
                                                                    "top"
                                                                    "I"))))
                                                            (when
                                                              (and (dex-if-nez include-pad) (dex-if-nez last))
                                                              (progn
                                                                (dex-iput this "Landroid/text/Layout;"
                                                                  "bottomPadding"
                                                                  "I"
                                                                  (dex-sub-int
                                                                    (dex-iget m-2
                                                                      "Landroid/graphics/Paint$FontMetricsInt;"
                                                                      "bottom"
                                                                      "I")
                                                                    (dex-iget m-2
                                                                      "Landroid/graphics/Paint$FontMetricsInt;"
                                                                      "descent"
                                                                      "I")))
                                                                (setq descent
                                                                  (dex-iget m-2
                                                                    "Landroid/graphics/Paint$FontMetricsInt;"
                                                                    "bottom"
                                                                    "I"))))
                                                            (let
                                                              ((extra (if (dex-if-nez last) 0 (dex-invoke-static "Ljava/lang/Math;" "round" "(F)I" (dex-add-float (dex-mul-float (dex-int-to-float (dex-sub-int descent ascent)) (dex-sub-float (dex-iget this "Landroid/text/Layout;" "spacingMult" "F") (dex-int-to-float 1))) (dex-iget this "Landroid/text/Layout;" "spacingAdd" "F"))))))
                                                              (let*
                                                                ((%array-34 (dex-iget-object this "Landroid/text/Layout;" "starts" "[I"))
                                                                  (%index-35
                                                                    (dex-iget this "Landroid/text/Layout;"
                                                                      "lineCount"
                                                                      "I")))
                                                                (dex-aput %array-34 %index-35 pos))
                                                              (let*
                                                                ((%array-36 (dex-iget-object this "Landroid/text/Layout;" "tops" "[I"))
                                                                  (%index-37
                                                                    (dex-iget this "Landroid/text/Layout;"
                                                                      "lineCount"
                                                                      "I")))
                                                                (dex-aput %array-36 %index-37 v))
                                                              (let*
                                                                ((%array-38 (dex-iget-object this "Landroid/text/Layout;" "ascents" "[I"))
                                                                  (%index-39
                                                                    (dex-iget this "Landroid/text/Layout;"
                                                                      "lineCount"
                                                                      "I")))
                                                                (dex-aput %array-38 %index-39 ascent))
                                                              (let*
                                                                ((%array-40 (dex-iget-object this "Landroid/text/Layout;" "descents" "[I"))
                                                                  (%index-41
                                                                    (dex-iget this "Landroid/text/Layout;"
                                                                      "lineCount"
                                                                      "I")))
                                                                (dex-aput %array-40 %index-41
                                                                  (dex-add-int descent extra)))
                                                              (let*
                                                                ((%array-42 (dex-iget-object this "Landroid/text/Layout;" "ellipsisStarts" "[I"))
                                                                  (%index-43
                                                                    (dex-iget this "Landroid/text/Layout;"
                                                                      "lineCount"
                                                                      "I")))
                                                                (dex-aput %array-42 %index-43 ell-start))
                                                              (let*
                                                                ((%array-44 (dex-iget-object this "Landroid/text/Layout;" "ellipsisCounts" "[I"))
                                                                  (%index-45
                                                                    (dex-iget this "Landroid/text/Layout;"
                                                                      "lineCount"
                                                                      "I")))
                                                                (dex-aput %array-44 %index-45 ell-count))
                                                              (let*
                                                                ((%array-46 (dex-iget-object this "Landroid/text/Layout;" "margins" "[I"))
                                                                  (%index-47
                                                                    (dex-iget this "Landroid/text/Layout;"
                                                                      "lineCount"
                                                                      "I")))
                                                                (dex-aput %array-46 %index-47 margin))
                                                              (let
                                                                ((lw (dex-int-to-float 0)))
                                                                (let
                                                                  ((visible-end (if (dex-if-gtz ell-count) (dex-add-int pos ell-start) line-end)))
                                                                  (let
                                                                    ((trim visible-end))
                                                                    (block break-48
                                                                      (loop
                                                                        (unless
                                                                          (and
                                                                            (dex-if-gt trim pos)
                                                                            (or
                                                                              (dex-if-eq
                                                                                (dex-invoke-virtual str
                                                                                  "Ljava/lang/String;"
                                                                                  "charAt"
                                                                                  "(I)C"
                                                                                  (dex-sub-int trim 1))
                                                                                10)
                                                                              (dex-if-nez
                                                                                (dex-invoke-static
                                                                                  "Ljava/lang/Character;"
                                                                                  "isWhitespace"
                                                                                  "(C)Z"
                                                                                  (dex-invoke-virtual str
                                                                                    "Ljava/lang/String;"
                                                                                    "charAt"
                                                                                    "(I)C"
                                                                                    (dex-sub-int trim 1))))))
                                                                          (return-from break-48))
                                                                        (block continue-49
                                                                          (setq trim (dex-sub-int trim 1)))))
                                                                    (let*
                                                                      ((k-3 pos))
                                                                      (block break-51
                                                                        (loop
                                                                          (unless
                                                                            (dex-if-lt k-3 trim)
                                                                            (return-from break-51))
                                                                          (block continue-52
                                                                            (setq lw
                                                                              (dex-add-float lw
                                                                                (dex-aget
                                                                                  (dex-iget-object this
                                                                                    "Landroid/text/Layout;"
                                                                                    "advances"
                                                                                    "[F")
                                                                                  k-3))))
                                                                          (setq k-3 (dex-add-int k-3 1)))))
                                                                    (when
                                                                      (dex-if-gtz ell-count)
                                                                      (setq lw
                                                                        (dex-add-float lw
                                                                          (dex-invoke-virtual
                                                                            (dex-iget-object this
                                                                              "Landroid/text/Layout;"
                                                                              "paint"
                                                                              "Landroid/text/TextPaint;")
                                                                            "Landroid/text/TextPaint;"
                                                                            "measureText"
                                                                            "(Ljava/lang/String;)F"
                                                                            (dex-const-string
                                                                              (dex-utf16 8230))))))
                                                                    (let*
                                                                      ((%array-54 (dex-iget-object this "Landroid/text/Layout;" "lineWidths" "[F"))
                                                                        (%index-55
                                                                          (dex-iget this
                                                                            "Landroid/text/Layout;"
                                                                            "lineCount"
                                                                            "I")))
                                                                      (dex-aput %array-54 %index-55 lw))
                                                                    (setq v
                                                                      (dex-add-int v
                                                                        (dex-sub-int
                                                                          (dex-add-int descent extra)
                                                                          ascent)))
                                                                    (dex-iput this "Landroid/text/Layout;"
                                                                      "lineCount"
                                                                      "I"
                                                                      (dex-add-int
                                                                        (dex-iget this "Landroid/text/Layout;"
                                                                          "lineCount"
                                                                          "I")
                                                                        1))
                                                                    (setq pos line-end)
                                                                    (when
                                                                      (dex-if-nez last)
                                                                      (return-from break-6)))))))))))))))))))))))
                          (unless
                            (or
                              (dex-if-lt pos end)
                              (and
                                (and
                                  (and (dex-if-eq pos end) (dex-if-gt end start))
                                  (dex-if-eq
                                    (dex-invoke-virtual str "Ljava/lang/String;" "charAt" "(I)C"
                                      (dex-sub-int end 1))
                                    10))
                                (dex-if-lt (dex-iget this "Landroid/text/Layout;" "lineCount" "I") max-lines)))
                            (return-from break-6))))
                      (dex-invoke-direct this "Landroid/text/Layout;" "ensure" "(I)V"
                        (dex-iget this "Landroid/text/Layout;" "lineCount" "I"))
                      (let*
                        ((%array-57 (dex-iget-object this "Landroid/text/Layout;" "starts" "[I"))
                          (%index-58 (dex-iget this "Landroid/text/Layout;" "lineCount" "I")))
                        (dex-aput %array-57 %index-58 pos))
                      (let*
                        ((%array-59 (dex-iget-object this "Landroid/text/Layout;" "tops" "[I"))
                          (%index-60 (dex-iget this "Landroid/text/Layout;" "lineCount" "I")))
                        (dex-aput %array-59 %index-60 v)))))))))))))
(defjava "Landroid/text/Layout;" "getLineForOffsetIn" "(II)I" :ret :jint :args
  ((offset :jint) (count :jint))
  :access (:private)
  (block method
    (let
      ((line 0))
      (block break-1
        (loop
          (unless
            (and
              (dex-if-lt (dex-add-int line 1) count)
              (dex-if-le
                (dex-aget (dex-iget-object this "Landroid/text/Layout;" "starts" "[I") (dex-add-int line 1))
                offset))
            (return-from break-1))
          (block continue-2 (setq line (dex-add-int line 1)))))
      (return-from method line))))
(defjava "Landroid/text/Layout;" "indent" "([II)I" :ret :jint :args
  ((indents :jarray) (line :jint))
  :access (:private :static)
  (block method
    (when (or (dex-if-eqz indents) (dex-if-eqz (dex-array-length indents))) (return-from method 0))
    (return-from method
      (dex-aget indents
        (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" line (dex-sub-int (dex-array-length indents) 1))))))
(defjava "Landroid/text/Layout;" "getText" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-object this "Landroid/text/Layout;" "text" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/text/Layout;" "getPaint" "()Landroid/text/TextPaint;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-object this "Landroid/text/Layout;" "paint" "Landroid/text/TextPaint;"))))
(defjava "Landroid/text/Layout;" "getWidth" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/text/Layout;" "width" "I"))))
(defjava "Landroid/text/Layout;" "getEllipsizedWidth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/Layout;" "width" "I"))))
(defjava "Landroid/text/Layout;" "increaseWidthTo" "(I)V" :ret :void :args
  ((wid :jint))
  :access (:public :final)
  (block method
    (dex-iput this "Landroid/text/Layout;" "width" "I"
      (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I"
        (dex-iget this "Landroid/text/Layout;" "width" "I")
        wid))))
(defjava "Landroid/text/Layout;" "getHeight" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/Layout;" "getLineTop" "(I)I"
        (dex-invoke-virtual this "Landroid/text/Layout;" "getLineCount" "()I")))))
(defjava "Landroid/text/Layout;" "getHeight" "(Z)I" :ret :jint :args
  ((cap :jboolean))
  :access (:public)
  (block method (return-from method (dex-invoke-virtual this "Landroid/text/Layout;" "getHeight" "()I"))))
(defjava "Landroid/text/Layout;" "getAlignment" "()Landroid/text/Layout$Alignment;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/Layout;" "alignment" "Landroid/text/Layout$Alignment;"))))
(defjava "Landroid/text/Layout;" "getSpacingMultiplier" "()F" :ret :jfloat :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/text/Layout;" "spacingMult" "F"))))
(defjava "Landroid/text/Layout;" "getSpacingAdd" "()F" :ret :jfloat :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/text/Layout;" "spacingAdd" "F"))))
(defjava "Landroid/text/Layout;" "getLineSpacingMultiplier" "()F" :ret :jfloat :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/text/Layout;" "spacingMult" "F"))))
(defjava "Landroid/text/Layout;" "getLineSpacingAmount" "()F" :ret :jfloat :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/text/Layout;" "spacingAdd" "F"))))
(defjava "Landroid/text/Layout;" "getLineCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/Layout;" "lineCount" "I"))))
(defjava "Landroid/text/Layout;" "getLineTop" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget
        (dex-iget-object this "Landroid/text/Layout;" "tops" "[I")
        (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0
          (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" line
            (dex-iget this "Landroid/text/Layout;" "lineCount" "I")))))))
(defjava "Landroid/text/Layout;" "getLineDescent" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public)
  (block method
    (return-from method (dex-aget (dex-iget-object this "Landroid/text/Layout;" "descents" "[I") line))))
(defjava "Landroid/text/Layout;" "getLineAscent" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public)
  (block method
    (return-from method (dex-aget (dex-iget-object this "Landroid/text/Layout;" "ascents" "[I") line))))
(defjava "Landroid/text/Layout;" "getLineStart" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget
        (dex-iget-object this "Landroid/text/Layout;" "starts" "[I")
        (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0
          (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" line
            (dex-iget this "Landroid/text/Layout;" "lineCount" "I")))))))
(defjava "Landroid/text/Layout;" "getLineEnd" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/Layout;" "getLineStart" "(I)I" (dex-add-int line 1)))))
(defjava "Landroid/text/Layout;" "getLineVisibleEnd" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public)
  (block method
    (let
      ((end (dex-invoke-virtual this "Landroid/text/Layout;" "getLineEnd" "(I)I" line)))
      (let
        ((start (dex-invoke-virtual this "Landroid/text/Layout;" "getLineStart" "(I)I" line)))
        (when
          (dex-if-gtz (dex-aget (dex-iget-object this "Landroid/text/Layout;" "ellipsisCounts" "[I") line))
          (return-from method
            (dex-add-int start
              (dex-aget (dex-iget-object this "Landroid/text/Layout;" "ellipsisStarts" "[I") line))))
        (block break-1
          (loop
            (unless
              (and
                (dex-if-gt end start)
                (or
                  (dex-if-eq
                    (dex-invoke-interface
                      (dex-iget-object this "Landroid/text/Layout;" "text" "Ljava/lang/CharSequence;")
                      "Ljava/lang/CharSequence;"
                      "charAt"
                      "(I)C"
                      (dex-sub-int end 1))
                    10)
                  (dex-if-nez
                    (dex-invoke-static "Ljava/lang/Character;" "isWhitespace" "(C)Z"
                      (dex-invoke-interface
                        (dex-iget-object this "Landroid/text/Layout;" "text" "Ljava/lang/CharSequence;")
                        "Ljava/lang/CharSequence;"
                        "charAt"
                        "(I)C"
                        (dex-sub-int end 1))))))
              (return-from break-1))
            (block continue-2 (setq end (dex-sub-int end 1)))))
        (return-from method end)))))
(defjava "Landroid/text/Layout;" "getLineBottom" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/Layout;" "getLineTop" "(I)I" (dex-add-int line 1)))))
(defjava "Landroid/text/Layout;" "getLineBottom" "(IZ)I" :ret :jint :args
  ((line :jint) (include-line-spacing :jboolean))
  :access (:public :final)
  (block method
    (return-from method (dex-invoke-virtual this "Landroid/text/Layout;" "getLineBottom" "(I)I" line))))
(defjava "Landroid/text/Layout;" "getLineBaseline" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-sub-int
        (dex-invoke-virtual this "Landroid/text/Layout;" "getLineTop" "(I)I" (dex-add-int line 1))
        (dex-invoke-virtual this "Landroid/text/Layout;" "getLineDescent" "(I)I" line)))))
(defjava "Landroid/text/Layout;" "getLineBounds" "(ILandroid/graphics/Rect;)I" :ret :jint :args
  ((line :jint) (bounds :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez bounds)
      (dex-invoke-virtual bounds "Landroid/graphics/Rect;" "set" "(IIII)V" 0
        (dex-invoke-virtual this "Landroid/text/Layout;" "getLineTop" "(I)I" line)
        (dex-iget this "Landroid/text/Layout;" "width" "I")
        (dex-invoke-virtual this "Landroid/text/Layout;" "getLineTop" "(I)I" (dex-add-int line 1))))
    (return-from method (dex-invoke-virtual this "Landroid/text/Layout;" "getLineBaseline" "(I)I" line))))
(defjava "Landroid/text/Layout;" "getTopPadding" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/Layout;" "topPadding" "I"))))
(defjava "Landroid/text/Layout;" "getBottomPadding" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/Layout;" "bottomPadding" "I"))))
(defjava "Landroid/text/Layout;" "getEllipsisStart" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public)
  (block method
    (return-from method (dex-aget (dex-iget-object this "Landroid/text/Layout;" "ellipsisStarts" "[I") line))))
(defjava "Landroid/text/Layout;" "getEllipsisCount" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public)
  (block method
    (return-from method (dex-aget (dex-iget-object this "Landroid/text/Layout;" "ellipsisCounts" "[I") line))))
(defjava "Landroid/text/Layout;" "getParagraphDirection" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/text/Layout;" "DIR_LEFT_TO_RIGHT" "I"))))
(defjava "Landroid/text/Layout;" "getParagraphAlignment" "(I)Landroid/text/Layout$Alignment;" :ret :jobject
  :args ((line :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/Layout;" "alignment" "Landroid/text/Layout$Alignment;"))))
(defjava "Landroid/text/Layout;" "getParagraphLeft" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/text/Layout;" "getParagraphRight" "(I)I" :ret :jint :args
  ((line :jint))
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/text/Layout;" "width" "I"))))
(defjava "Landroid/text/Layout;" "getLineContainsTab" "(I)Z" :ret :jboolean :args
  ((line :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/text/Layout;" "isRtlCharAt" "(I)Z" :ret :jboolean :args
  ((offset :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/text/Layout;" "isLevelBoundary" "(I)Z" :ret :jboolean :args
  ((offset :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/text/Layout;" "isFallbackLineSpacingEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/text/Layout;" "getLineMax" "(I)F" :ret :jfloat :args
  ((line :jint))
  :access (:public)
  (block method
    (return-from method (dex-aget (dex-iget-object this "Landroid/text/Layout;" "lineWidths" "[F") line))))
(defjava "Landroid/text/Layout;" "getLineWidth" "(I)F" :ret :jfloat :args
  ((line :jint))
  :access (:public)
  (block method
    (return-from method (dex-aget (dex-iget-object this "Landroid/text/Layout;" "lineWidths" "[F") line))))
(defjava "Landroid/text/Layout;" "getIndentAdjust" "(ILandroid/text/Layout$Alignment;)I" :ret :jint :args
  ((line :jint) (alignment :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/text/Layout;" "getLineLeft" "(I)F" :ret :jfloat :args
  ((line :jint))
  :access (:public)
  (block method
    (let
      ((left (dex-add-int (dex-invoke-static "Landroid/text/Layout;" "indent" "([II)I" (dex-iget-object this "Landroid/text/Layout;" "leftIndents" "[I") line) (dex-aget (dex-iget-object this "Landroid/text/Layout;" "margins" "[I") line))))
      (let
        ((right (dex-invoke-static "Landroid/text/Layout;" "indent" "([II)I" (dex-iget-object this "Landroid/text/Layout;" "rightIndents" "[I") line)))
        (let
          ((lw (dex-aget (dex-iget-object this "Landroid/text/Layout;" "lineWidths" "[F") line)))
          (block break-1
            (let
              ((%switch-2 (dex-invoke-virtual (dex-iget-object this "Landroid/text/Layout;" "alignment" "Landroid/text/Layout$Alignment;") "Landroid/text/Layout$Alignment;" "ordinal" "()I")))
              (tagbody
                (dex-sparse-switch %switch-2 ((1) case-3) ((4) case-4) ((2) case-5) (:default case-6))
                case-3
                case-4
                (return-from method
                  (dex-sub-float
                    (dex-int-to-float (dex-sub-int (dex-iget this "Landroid/text/Layout;" "width" "I") right))
                    lw))
                case-5
                (return-from method
                  (dex-add-float
                    (dex-int-to-float left)
                    (dex-div-float
                      (dex-sub-float
                        (dex-int-to-float
                          (dex-sub-int
                            (dex-sub-int (dex-iget this "Landroid/text/Layout;" "width" "I") left)
                            right))
                        lw)
                      (dex-const-float #x40000000))))
                case-6
                (return-from method (dex-int-to-float left))))))))))
(defjava "Landroid/text/Layout;" "getLineRight" "(I)F" :ret :jfloat :args
  ((line :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-add-float
        (dex-invoke-virtual this "Landroid/text/Layout;" "getLineLeft" "(I)F" line)
        (dex-aget (dex-iget-object this "Landroid/text/Layout;" "lineWidths" "[F") line)))))
(defjava "Landroid/text/Layout;" "getLineForOffset" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public)
  (block method
    (let
      ((low 0))
      (let
        ((high (dex-sub-int (dex-iget this "Landroid/text/Layout;" "lineCount" "I") 1)))
        (block break-1
          (loop
            (unless (dex-if-lt low high) (return-from break-1))
            (block continue-2
              (let
                ((mid (dex-ushr-int (dex-add-int (dex-add-int low high) 1) 1)))
                (if
                  (dex-if-le
                    (dex-aget (dex-iget-object this "Landroid/text/Layout;" "starts" "[I") mid)
                    offset)
                  (setq low mid)
                  (setq high (dex-sub-int mid 1)))))))
        (return-from method (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0 low))))))
(defjava "Landroid/text/Layout;" "getLineForVertical" "(I)I" :ret :jint :args
  ((vertical :jint))
  :access (:public)
  (block method
    (let
      ((low 0))
      (let
        ((high (dex-sub-int (dex-iget this "Landroid/text/Layout;" "lineCount" "I") 1)))
        (block break-1
          (loop
            (unless (dex-if-lt low high) (return-from break-1))
            (block continue-2
              (let
                ((mid (dex-ushr-int (dex-add-int (dex-add-int low high) 1) 1)))
                (if
                  (dex-if-le
                    (dex-aget (dex-iget-object this "Landroid/text/Layout;" "tops" "[I") mid)
                    vertical)
                  (setq low mid)
                  (setq high (dex-sub-int mid 1)))))))
        (return-from method (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0 low))))))
(defjava "Landroid/text/Layout;" "getPrimaryHorizontal" "(I)F" :ret :jfloat :args
  ((offset :jint))
  :access (:public)
  (block method
    (let
      ((line (dex-invoke-virtual this "Landroid/text/Layout;" "getLineForOffset" "(I)I" offset)))
      (let
        ((x (dex-invoke-virtual this "Landroid/text/Layout;" "getLineLeft" "(I)F" line)))
        (let
          ((end (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" offset (dex-add-int (dex-invoke-virtual this "Landroid/text/Layout;" "getLineVisibleEnd" "(I)I" line) (if (dex-if-gtz (dex-aget (dex-iget-object this "Landroid/text/Layout;" "ellipsisCounts" "[I") line)) 0 1)))))
          (let*
            ((k (dex-invoke-virtual this "Landroid/text/Layout;" "getLineStart" "(I)I" line)))
            (block break-1
              (loop
                (unless
                  (and
                    (and (dex-if-lt k end) (dex-if-lt k offset))
                    (dex-if-lt k
                      (dex-array-length (dex-iget-object this "Landroid/text/Layout;" "advances" "[F"))))
                  (return-from break-1))
                (block continue-2
                  (setq x
                    (dex-add-float x
                      (dex-aget (dex-iget-object this "Landroid/text/Layout;" "advances" "[F") k))))
                (setq k (dex-add-int k 1)))))
          (return-from method x))))))
(defjava "Landroid/text/Layout;" "getPrimaryHorizontal" "(IZ)F" :ret :jfloat :args
  ((offset :jint) (clamped :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/Layout;" "getPrimaryHorizontal" "(I)F" offset))))
(defjava "Landroid/text/Layout;" "getSecondaryHorizontal" "(I)F" :ret :jfloat :args
  ((offset :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/Layout;" "getPrimaryHorizontal" "(I)F" offset))))
(defjava "Landroid/text/Layout;" "getSecondaryHorizontal" "(IZ)F" :ret :jfloat :args
  ((offset :jint) (clamped :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/Layout;" "getPrimaryHorizontal" "(I)F" offset))))
(defjava "Landroid/text/Layout;" "getOffsetForHorizontal" "(IF)I" :ret :jint :args
  ((line :jint) (horiz :jfloat))
  :access (:public)
  (block method
    (let
      ((start (dex-invoke-virtual this "Landroid/text/Layout;" "getLineStart" "(I)I" line)))
      (let
        ((end (dex-invoke-virtual this "Landroid/text/Layout;" "getLineVisibleEnd" "(I)I" line)))
        (let
          ((x (dex-invoke-virtual this "Landroid/text/Layout;" "getLineLeft" "(I)F" line)))
          (let*
            ((k start))
            (block break-1
              (loop
                (unless (dex-if-lt k end) (return-from break-1))
                (block continue-2
                  (let
                    ((a (dex-aget (dex-iget-object this "Landroid/text/Layout;" "advances" "[F") k)))
                    (when
                      (dex-if-ltz
                        (dex-cmpg-float horiz (dex-add-float x (dex-div-float a (dex-int-to-float 2)))))
                      (return-from method k))
                    (setq x (dex-add-float x a))))
                (setq k (dex-add-int k 1)))))
          (return-from method end))))))
(defjava "Landroid/text/Layout;" "getOffsetForHorizontal" "(IFZ)I" :ret :jint :args
  ((line :jint) (horiz :jfloat) (primary :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/Layout;" "getOffsetForHorizontal" "(IF)I" line horiz))))
(defjava "Landroid/text/Layout;" "getOffsetToLeftOf" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public)
  (block method
    (return-from method (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0 (dex-sub-int offset 1)))))
(defjava "Landroid/text/Layout;" "getOffsetToRightOf" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I"
        (dex-invoke-interface
          (dex-iget-object this "Landroid/text/Layout;" "text" "Ljava/lang/CharSequence;")
          "Ljava/lang/CharSequence;"
          "length"
          "()I")
        (dex-add-int offset 1)))))
(defjava "Landroid/text/Layout;" "getDesiredWidth" "(Ljava/lang/CharSequence;Landroid/text/TextPaint;)F" :ret
  :jfloat :args
  ((source :jobject) (paint :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/Layout;" "getDesiredWidth"
        "(Ljava/lang/CharSequence;IILandroid/text/TextPaint;)F"
        source
        0
        (dex-invoke-interface source "Ljava/lang/CharSequence;" "length" "()I")
        paint))))
(defjava "Landroid/text/Layout;" "getDesiredWidth" "(Ljava/lang/CharSequence;IILandroid/text/TextPaint;)F" :ret
  :jfloat :args
  ((source :jobject) (start :jint) (end :jint) (paint :jobject))
  :access (:public :static)
  (block method
    (let
      ((max (dex-int-to-float 0)))
      (let
        ((l (let ((%new-1 (dex-new-instance "Landroid/text/StaticLayout;"))) (dex-invoke-direct %new-1 "Landroid/text/StaticLayout;" "<init>" "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFZ)V" (dex-invoke-interface source "Ljava/lang/CharSequence;" "subSequence" "(II)Ljava/lang/CharSequence;" start end) paint (dex-div-int (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I") 4) (dex-sget-object "Landroid/text/Layout$Alignment;" "ALIGN_NORMAL" "Landroid/text/Layout$Alignment;") (dex-int-to-float 1) (dex-int-to-float 0) 0) %new-1)))
        (let*
          ((i 0))
          (block break-2
            (loop
              (unless
                (dex-if-lt i (dex-invoke-virtual l "Landroid/text/StaticLayout;" "getLineCount" "()I"))
                (return-from break-2))
              (block continue-3
                (setq max
                  (dex-invoke-static "Ljava/lang/Math;" "max" "(FF)F" max
                    (dex-invoke-virtual l "Landroid/text/StaticLayout;" "getLineWidth" "(I)F" i))))
              (setq i (dex-add-int i 1)))))
        (return-from method max)))))
(defjava "Landroid/text/Layout;" "getDesiredWidth"
  "(Ljava/lang/CharSequence;IILandroid/text/TextPaint;Landroid/text/TextDirectionHeuristic;)F"
  :ret :jfloat
  :args ((source :jobject) (start :jint) (end :jint) (paint :jobject) (text-dir :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/Layout;" "getDesiredWidth"
        "(Ljava/lang/CharSequence;IILandroid/text/TextPaint;)F"
        source
        start
        end
        paint))))
(defjava "Landroid/text/Layout;" "getRangeForRect"
  "(Landroid/graphics/RectF;Landroid/text/SegmentFinder;Landroid/text/Layout$TextInclusionStrategy;)[I"
  :ret :jarray
  :args ((area :jobject) (segment-finder :jobject) (inclusion-strategy :jobject))
  :access (:public)
  (block method
    (let
      ((first (dex-invoke-virtual this "Landroid/text/Layout;" "getLineForVertical" "(I)I" (dex-float-to-int (dex-iget area "Landroid/graphics/RectF;" "top" "F")))))
      (let
        ((last (dex-invoke-virtual this "Landroid/text/Layout;" "getLineForVertical" "(I)I" (dex-float-to-int (dex-iget area "Landroid/graphics/RectF;" "bottom" "F")))))
        (let
          ((start -1))
          (let
            ((end -1))
            (let*
              ((line first))
              (block break-1
                (loop
                  (unless (dex-if-le line last) (return-from break-1))
                  (block continue-2
                    (let
                      ((a (dex-invoke-virtual this "Landroid/text/Layout;" "getOffsetForHorizontal" "(IF)I" line (dex-iget area "Landroid/graphics/RectF;" "left" "F"))))
                      (let
                        ((b (dex-invoke-virtual this "Landroid/text/Layout;" "getOffsetForHorizontal" "(IF)I" line (dex-iget area "Landroid/graphics/RectF;" "right" "F"))))
                        (when (dex-if-lt a b) (progn (when (dex-if-ltz start) (setq start a)) (setq end b))))))
                  (setq line (dex-add-int line 1)))))
            (return-from method
              (if
                (dex-if-ltz start)
                0
                (let
                  ((%array-4 (dex-new-array "[I" 2)))
                  (dex-aput %array-4 0 start)
                  (dex-aput %array-4 1 end)
                  %array-4)))))))))
(defjava "Landroid/text/Layout;" "getSelectionPath" "(IILandroid/graphics/Path;)V" :ret :void :args
  ((start :jint) (end :jint) (dest :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/graphics/Path;" "reset" "()V")
    (when (dex-if-eq start end) (return-from method))
    (when (dex-if-lt end start) (let ((t% end)) (setq end start) (setq start t%)))
    (let
      ((first (dex-invoke-virtual this "Landroid/text/Layout;" "getLineForOffset" "(I)I" start)))
      (let
        ((last (dex-invoke-virtual this "Landroid/text/Layout;" "getLineForOffset" "(I)I" end)))
        (let*
          ((line first))
          (block break-1
            (loop
              (unless (dex-if-le line last) (return-from break-1))
              (block continue-2
                (let
                  ((l (if (dex-if-eq line first) (dex-invoke-virtual this "Landroid/text/Layout;" "getPrimaryHorizontal" "(I)F" start) (dex-invoke-virtual this "Landroid/text/Layout;" "getLineLeft" "(I)F" line))))
                  (let
                    ((r (if (dex-if-eq line last) (dex-invoke-virtual this "Landroid/text/Layout;" "getPrimaryHorizontal" "(I)F" end) (dex-invoke-virtual this "Landroid/text/Layout;" "getLineRight" "(I)F" line))))
                    (dex-invoke-virtual dest "Landroid/graphics/Path;" "addRect"
                      "(FFFFLandroid/graphics/Path$Direction;)V"
                      l
                      (dex-int-to-float
                        (dex-invoke-virtual this "Landroid/text/Layout;" "getLineTop" "(I)I" line))
                      (dex-invoke-static "Ljava/lang/Math;" "max" "(FF)F" l r)
                      (dex-int-to-float
                        (dex-invoke-virtual this "Landroid/text/Layout;" "getLineBottom" "(I)I" line))
                      (dex-sget-object "Landroid/graphics/Path$Direction;" "CW"
                        "Landroid/graphics/Path$Direction;")))))
              (setq line (dex-add-int line 1)))))))))
(defjava "Landroid/text/Layout;" "getCursorPath" "(ILandroid/graphics/Path;Ljava/lang/CharSequence;)V" :ret
  :void :args
  ((point :jint) (dest :jobject) (editing-buffer :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/graphics/Path;" "reset" "()V")
    (let
      ((line (dex-invoke-virtual this "Landroid/text/Layout;" "getLineForOffset" "(I)I" point)))
      (let
        ((x (dex-sub-float (dex-invoke-virtual this "Landroid/text/Layout;" "getPrimaryHorizontal" "(I)F" point) (dex-const-float #x3F000000))))
        (dex-invoke-virtual dest "Landroid/graphics/Path;" "moveTo" "(FF)V" x
          (dex-int-to-float (dex-invoke-virtual this "Landroid/text/Layout;" "getLineTop" "(I)I" line)))
        (dex-invoke-virtual dest "Landroid/graphics/Path;" "lineTo" "(FF)V" x
          (dex-int-to-float (dex-invoke-virtual this "Landroid/text/Layout;" "getLineBottom" "(I)I" line)))))))
(defjava "Landroid/text/Layout;" "draw" "(Landroid/graphics/Canvas;)V" :ret :void :args
  ((canvas :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/text/Layout;" "draw"
      "(Landroid/graphics/Canvas;Landroid/graphics/Path;Landroid/graphics/Paint;I)V"
      canvas
      0
      0
      0)))
(defjava "Landroid/text/Layout;" "draw"
  "(Landroid/graphics/Canvas;Landroid/graphics/Path;Landroid/graphics/Paint;I)V"
  :ret :void
  :args ((c :jobject) (highlight :jobject) (highlight-paint :jobject) (cursor-offset-vertical :jint))
  :access (:public)
  (let
    ((s 0))
    (block method
      (when
        (and (dex-if-nez highlight) (dex-if-nez highlight-paint))
        (progn
          (dex-invoke-virtual c "Landroid/graphics/Canvas;" "translate" "(FF)V"
            (dex-int-to-float 0)
            (dex-int-to-float cursor-offset-vertical))
          (dex-invoke-virtual c "Landroid/graphics/Canvas;" "drawPath"
            "(Landroid/graphics/Path;Landroid/graphics/Paint;)V"
            highlight
            highlight-paint)
          (dex-invoke-virtual c "Landroid/graphics/Canvas;" "translate" "(FF)V"
            (dex-int-to-float 0)
            (dex-int-to-float (dex-neg-int cursor-offset-vertical)))))
      (let
        ((sp (if (let ((%object-1 (dex-iget-object this "Landroid/text/Layout;" "text" "Ljava/lang/CharSequence;"))) (and (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spanned;")) (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-1)) t))) s 0)))
        (let*
          ((line 0))
          (block break-2
            (loop
              (unless
                (dex-if-lt line (dex-iget this "Landroid/text/Layout;" "lineCount" "I"))
                (return-from break-2))
              (block continue-3
                (let
                  ((start (dex-invoke-virtual this "Landroid/text/Layout;" "getLineStart" "(I)I" line)))
                  (let
                    ((end (dex-invoke-virtual this "Landroid/text/Layout;" "getLineVisibleEnd" "(I)I" line)))
                    (let
                      ((top (dex-invoke-virtual this "Landroid/text/Layout;" "getLineTop" "(I)I" line)))
                      (let
                        ((bottom (dex-invoke-virtual this "Landroid/text/Layout;" "getLineBottom" "(I)I" line)))
                        (let
                          ((baseline (dex-invoke-virtual this "Landroid/text/Layout;" "getLineBaseline" "(I)I" line)))
                          (let
                            ((x (dex-invoke-virtual this "Landroid/text/Layout;" "getLineLeft" "(I)F" line)))
                            (let
                              ((last-paint (dex-iget-object this "Landroid/text/Layout;" "paint" "Landroid/text/TextPaint;")))
                              (let*
                                ((i start))
                                (block break-4
                                  (loop
                                    (unless (dex-if-lt i end) (return-from break-4))
                                    (block continue-5
                                      (let
                                        ((next (if (dex-if-nez sp) (dex-invoke-interface sp "Landroid/text/Spanned;" "nextSpanTransition" "(IILjava/lang/Class;)I" i end (dex-const-class "Landroid/text/style/CharacterStyle;")) end)))
                                        (let
                                          ((wp (dex-invoke-static "Landroid/text/Layout;" "measuring" "(Landroid/text/TextPaint;Landroid/text/Spanned;IIZ)Landroid/text/TextPaint;" (dex-iget-object this "Landroid/text/Layout;" "paint" "Landroid/text/TextPaint;") sp i next 1)))
                                          (setq last-paint wp)
                                          (let
                                            ((w (dex-int-to-float 0)))
                                            (let*
                                              ((k i))
                                              (block break-6
                                                (loop
                                                  (unless (dex-if-lt k next) (return-from break-6))
                                                  (block continue-7
                                                    (setq w
                                                      (dex-add-float w
                                                        (dex-aget
                                                          (dex-iget-object this "Landroid/text/Layout;"
                                                            "advances"
                                                            "[F")
                                                          k))))
                                                  (setq k (dex-add-int k 1)))))
                                            (when
                                              (dex-if-nez
                                                (dex-iget wp "Landroid/text/TextPaint;" "bgColor" "I"))
                                              (let
                                                ((bg (let ((%new-9 (dex-new-instance "Landroid/graphics/Paint;"))) (dex-invoke-direct %new-9 "Landroid/graphics/Paint;" "<init>" "()V") %new-9)))
                                                (dex-invoke-virtual bg "Landroid/graphics/Paint;" "setColor"
                                                  "(I)V"
                                                  (dex-iget wp "Landroid/text/TextPaint;" "bgColor" "I"))
                                                (dex-invoke-virtual c "Landroid/graphics/Canvas;" "drawRect"
                                                  "(FFFFLandroid/graphics/Paint;)V"
                                                  x
                                                  (dex-int-to-float top)
                                                  (dex-add-float x w)
                                                  (dex-int-to-float bottom)
                                                  bg)))
                                            (let
                                              ((rep (if (dex-if-nez sp) (dex-check-cast "[Landroid/text/style/ReplacementSpan;" (dex-invoke-static "Landroid/text/Layout;" "covering" "(Landroid/text/Spanned;IILjava/lang/Class;)[Ljava/lang/Object;" sp i next (dex-const-class "Landroid/text/style/ReplacementSpan;"))) (dex-new-array "[Landroid/text/style/ReplacementSpan;" 0))))
                                              (if
                                                (dex-if-gtz (dex-array-length rep))
                                                (dex-invoke-virtual
                                                  (dex-aget-object rep 0)
                                                  "Landroid/text/style/ReplacementSpan;"
                                                  "draw"
                                                  "(Landroid/graphics/Canvas;Ljava/lang/CharSequence;IIFIIILandroid/graphics/Paint;)V"
                                                  c
                                                  (dex-iget-object this "Landroid/text/Layout;" "text"
                                                    "Ljava/lang/CharSequence;")
                                                  i
                                                  next
                                                  x
                                                  top
                                                  baseline
                                                  bottom
                                                  wp)
                                                (dex-invoke-virtual c "Landroid/graphics/Canvas;" "drawTextRun"
                                                  "(Ljava/lang/CharSequence;IIIIFFZLandroid/graphics/Paint;)V"
                                                  (dex-iget-object this "Landroid/text/Layout;" "text"
                                                    "Ljava/lang/CharSequence;")
                                                  i
                                                  next
                                                  i
                                                  next
                                                  x
                                                  (dex-int-to-float
                                                    (dex-add-int baseline
                                                      (dex-iget wp "Landroid/text/TextPaint;" "baselineShift"
                                                        "I")))
                                                  0
                                                  wp))
                                              (setq x (dex-add-float x w))
                                              (setq i next)))))))))
                              (when
                                (dex-if-gtz
                                  (dex-aget
                                    (dex-iget-object this "Landroid/text/Layout;" "ellipsisCounts" "[I")
                                    line))
                                (dex-invoke-virtual c "Landroid/graphics/Canvas;" "drawText"
                                  "(Ljava/lang/String;FFLandroid/graphics/Paint;)V"
                                  (dex-const-string (dex-utf16 8230))
                                  x
                                  (dex-int-to-float baseline)
                                  last-paint))))))))))
              (setq line (dex-add-int line 1)))))))))
(defjava "Landroid/text/Layout;" "drawText" "(Landroid/graphics/Canvas;)V" :ret :void :args
  ((canvas :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/text/Layout;" "draw" "(Landroid/graphics/Canvas;)V" canvas)))
(defjava "Landroid/text/Layout;" "drawBackground" "(Landroid/graphics/Canvas;)V" :ret :void :args
  ((canvas :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/text/Layout;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/Layout;" "INCLUSION_STRATEGY_ANY_OVERLAP"
      "Landroid/text/Layout$TextInclusionStrategy;"
      (dex-invoke-custom "Landroid/text/Layout$TextInclusionStrategy;" "isSegmentInside"
        "(Landroid/graphics/RectF;Landroid/graphics/RectF;)Z"
        (:invoke-static "Landroid/graphics/RectF;" "intersects"
          "(Landroid/graphics/RectF;Landroid/graphics/RectF;)Z")))
    (dex-sput-object "Landroid/text/Layout;" "INCLUSION_STRATEGY_CONTAINS_CENTER"
      "Landroid/text/Layout$TextInclusionStrategy;"
      (dex-invoke-custom "Landroid/text/Layout$TextInclusionStrategy;" "isSegmentInside"
        "(Landroid/graphics/RectF;Landroid/graphics/RectF;)Z"
        (:invoke-static "Landroid/text/Layout;" "lambda$static$0"
          "(Landroid/graphics/RectF;Landroid/graphics/RectF;)Z")))
    (dex-sput-object "Landroid/text/Layout;" "INCLUSION_STRATEGY_CONTAINS_ALL"
      "Landroid/text/Layout$TextInclusionStrategy;"
      (dex-invoke-custom "Landroid/text/Layout$TextInclusionStrategy;" "isSegmentInside"
        "(Landroid/graphics/RectF;Landroid/graphics/RectF;)Z"
        (:invoke-static "Landroid/text/Layout;" "lambda$static$1"
          "(Landroid/graphics/RectF;Landroid/graphics/RectF;)Z")))))
(defjava "Landroid/text/Layout;" "lambda$static$0" "(Landroid/graphics/RectF;Landroid/graphics/RectF;)Z" :ret
  :jboolean :args
  ((s :jobject) (a :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-virtual a "Landroid/graphics/RectF;" "contains" "(FF)Z"
        (dex-invoke-virtual s "Landroid/graphics/RectF;" "centerX" "()F")
        (dex-invoke-virtual s "Landroid/graphics/RectF;" "centerY" "()F")))))
(defjava "Landroid/text/Layout;" "lambda$static$1" "(Landroid/graphics/RectF;Landroid/graphics/RectF;)Z" :ret
  :jboolean :args
  ((s :jobject) (a :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-virtual a "Landroid/graphics/RectF;" "contains" "(Landroid/graphics/RectF;)Z" s))))
(defjava-class "Landroid/text/Layout$Alignment;" :super "Ljava/lang/Enum;" :access
  (:public :static :final :enum)
  :source "android/text/Layout.java"
  :outer "Landroid/text/Layout;")
(defjava-field "Landroid/text/Layout$Alignment;" "ALIGN_NORMAL" "Landroid/text/Layout$Alignment;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/text/Layout$Alignment;" "ALIGN_OPPOSITE" "Landroid/text/Layout$Alignment;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/text/Layout$Alignment;" "ALIGN_CENTER" "Landroid/text/Layout$Alignment;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/text/Layout$Alignment;" "ALIGN_LEFT" "Landroid/text/Layout$Alignment;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/text/Layout$Alignment;" "ALIGN_RIGHT" "Landroid/text/Layout$Alignment;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/text/Layout$Alignment;" "$VALUES" "[Landroid/text/Layout$Alignment;" :type :jarray
  :access (:private :static :final :synthetic))
(defjava "Landroid/text/Layout$Alignment;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/text/Layout$Alignment;" "values" "()[Landroid/text/Layout$Alignment;" :ret :jarray :args
  ()
  :access (:public :static)
  (dex-check-cast "[Landroid/text/Layout$Alignment;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/text/Layout$Alignment;" "$VALUES" "[Landroid/text/Layout$Alignment;")
      "[Landroid/text/Layout$Alignment;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/text/Layout$Alignment;" "valueOf" "(Ljava/lang/String;)Landroid/text/Layout$Alignment;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/text/Layout$Alignment;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/text/Layout$Alignment;")
      name)))
(defjava "Landroid/text/Layout$Alignment;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/Layout$Alignment;" "ALIGN_NORMAL" "Landroid/text/Layout$Alignment;"
      (let
        ((%new-1 (dex-new-instance "Landroid/text/Layout$Alignment;")))
        (dex-invoke-direct %new-1 "Landroid/text/Layout$Alignment;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "ALIGN_NORMAL")
          0)
        %new-1))
    (dex-sput-object "Landroid/text/Layout$Alignment;" "ALIGN_OPPOSITE" "Landroid/text/Layout$Alignment;"
      (let
        ((%new-2 (dex-new-instance "Landroid/text/Layout$Alignment;")))
        (dex-invoke-direct %new-2 "Landroid/text/Layout$Alignment;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "ALIGN_OPPOSITE")
          1)
        %new-2))
    (dex-sput-object "Landroid/text/Layout$Alignment;" "ALIGN_CENTER" "Landroid/text/Layout$Alignment;"
      (let
        ((%new-3 (dex-new-instance "Landroid/text/Layout$Alignment;")))
        (dex-invoke-direct %new-3 "Landroid/text/Layout$Alignment;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "ALIGN_CENTER")
          2)
        %new-3))
    (dex-sput-object "Landroid/text/Layout$Alignment;" "ALIGN_LEFT" "Landroid/text/Layout$Alignment;"
      (let
        ((%new-4 (dex-new-instance "Landroid/text/Layout$Alignment;")))
        (dex-invoke-direct %new-4 "Landroid/text/Layout$Alignment;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "ALIGN_LEFT")
          3)
        %new-4))
    (dex-sput-object "Landroid/text/Layout$Alignment;" "ALIGN_RIGHT" "Landroid/text/Layout$Alignment;"
      (let
        ((%new-5 (dex-new-instance "Landroid/text/Layout$Alignment;")))
        (dex-invoke-direct %new-5 "Landroid/text/Layout$Alignment;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "ALIGN_RIGHT")
          4)
        %new-5))
    (let
      ((%values (dex-new-array "[Landroid/text/Layout$Alignment;" 5)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/text/Layout$Alignment;" "ALIGN_NORMAL" "Landroid/text/Layout$Alignment;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/text/Layout$Alignment;" "ALIGN_OPPOSITE" "Landroid/text/Layout$Alignment;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/text/Layout$Alignment;" "ALIGN_CENTER" "Landroid/text/Layout$Alignment;"))
      (dex-aput-object %values 3
        (dex-sget-object "Landroid/text/Layout$Alignment;" "ALIGN_LEFT" "Landroid/text/Layout$Alignment;"))
      (dex-aput-object %values 4
        (dex-sget-object "Landroid/text/Layout$Alignment;" "ALIGN_RIGHT" "Landroid/text/Layout$Alignment;"))
      (dex-sput-object "Landroid/text/Layout$Alignment;" "$VALUES" "[Landroid/text/Layout$Alignment;" %values))))
(defjava-class "Landroid/text/Layout$TextInclusionStrategy;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/text/Layout.java"
  :outer "Landroid/text/Layout;")
(defjava "Landroid/text/Layout$TextInclusionStrategy;" "isSegmentInside"
  "(Landroid/graphics/RectF;Landroid/graphics/RectF;)Z"
  :ret :jboolean
  :args ((segment-bounds :jobject) (area :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/text/NoCopySpan;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/text/NoCopySpan.java")
(defjava-class "Landroid/text/NoCopySpan$Concrete;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/NoCopySpan;")
  :access (:public :static)
  :source "android/text/NoCopySpan.java"
  :outer "Landroid/text/NoCopySpan;")
(defjava "Landroid/text/NoCopySpan$Concrete;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/text/ParcelableSpan;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :abstract :interface)
  :source "android/text/ParcelableSpan.java")
(defjava "Landroid/text/ParcelableSpan;" "getSpanTypeId" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/text/PrecomputedText;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/Spannable;")
  :access (:public)
  :source "android/text/PrecomputedText.java")
(defjava-field "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/text/PrecomputedText;" "params" "Landroid/text/PrecomputedText$Params;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/text/PrecomputedText;" "paragraphEnds" "[I" :type :jarray :access (:private :final))
(defjava "Landroid/text/PrecomputedText;" "<init>"
  "(Ljava/lang/CharSequence;Landroid/text/PrecomputedText$Params;)V"
  :ret :void
  :args ((text :jobject) (params :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;"
      (let
        ((%new-1 (dex-new-instance "Landroid/text/SpannableString;")))
        (dex-invoke-direct %new-1 "Landroid/text/SpannableString;" "<init>" "(Ljava/lang/CharSequence;)V" text)
        %new-1))
    (dex-iput-object this "Landroid/text/PrecomputedText;" "params" "Landroid/text/PrecomputedText$Params;"
      params)
    (let
      ((n 0))
      (let
        ((len (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I")))
        (let
          ((ends (dex-new-array "[I" 4)))
          (let*
            ((start 0))
            (block break-2
              (loop
                (unless (dex-if-lt start len) (return-from break-2))
                (block continue-3
                  (let
                    ((lf (dex-invoke-static "Landroid/text/TextUtils;" "indexOf" "(Ljava/lang/CharSequence;CI)I" text 10 start)))
                    (let
                      ((end (if (dex-if-ltz lf) len (dex-add-int lf 1))))
                      (when
                        (dex-if-eq n (dex-array-length ends))
                        (setq ends
                          (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I" ends (dex-mul-int n 2))))
                      (let*
                        ((%array-4 ends)
                          (%index-5
                            (let* ((%old-6 n) (%new-7 (dex-add-int %old-6 1))) (setq n %new-7) %old-6)))
                        (dex-aput %array-4 %index-5 end))
                      (setq start end)))))))
          (dex-iput-object this "Landroid/text/PrecomputedText;" "paragraphEnds" "[I"
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I" ends n)))))))
(defjava "Landroid/text/PrecomputedText;" "create"
  "(Ljava/lang/CharSequence;Landroid/text/PrecomputedText$Params;)Landroid/text/PrecomputedText;"
  :ret :jobject
  :args ((text :jobject) (params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/text/PrecomputedText;")))
        (dex-invoke-direct %new-1 "Landroid/text/PrecomputedText;" "<init>"
          "(Ljava/lang/CharSequence;Landroid/text/PrecomputedText$Params;)V"
          text
          params)
        %new-1))))
(defjava "Landroid/text/PrecomputedText;" "getParams" "()Landroid/text/PrecomputedText$Params;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/PrecomputedText;" "params" "Landroid/text/PrecomputedText$Params;"))))
(defjava "Landroid/text/PrecomputedText;" "getParagraphCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-array-length (dex-iget-object this "Landroid/text/PrecomputedText;" "paragraphEnds" "[I")))))
(defjava "Landroid/text/PrecomputedText;" "getParagraphStart" "(I)I" :ret :jint :args
  ((para-index :jint))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/text/PrecomputedText;" "checkParagraph" "(I)V" para-index)
    (return-from method
      (if
        (dex-if-eqz para-index)
        0
        (dex-aget
          (dex-iget-object this "Landroid/text/PrecomputedText;" "paragraphEnds" "[I")
          (dex-sub-int para-index 1))))))
(defjava "Landroid/text/PrecomputedText;" "getParagraphEnd" "(I)I" :ret :jint :args
  ((para-index :jint))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/text/PrecomputedText;" "checkParagraph" "(I)V" para-index)
    (return-from method
      (dex-aget (dex-iget-object this "Landroid/text/PrecomputedText;" "paragraphEnds" "[I") para-index))))
(defjava "Landroid/text/PrecomputedText;" "checkParagraph" "(I)V" :ret :void :args
  ((i :jint))
  :access (:private)
  (block method
    (when
      (or
        (dex-if-ltz i)
        (dex-if-ge i
          (dex-array-length (dex-iget-object this "Landroid/text/PrecomputedText;" "paragraphEnds" "[I"))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "paraIndex must be in [0, "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-array-length
                  (dex-iget-object this "Landroid/text/PrecomputedText;" "paragraphEnds" "[I")))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ")"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/text/PrecomputedText;" "length" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;")
        "Landroid/text/SpannableString;"
        "length"
        "()I"))))
(defjava "Landroid/text/PrecomputedText;" "charAt" "(I)C" :ret :jchar :args
  ((i :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;")
        "Landroid/text/SpannableString;"
        "charAt"
        "(I)C"
        i))))
(defjava "Landroid/text/PrecomputedText;" "subSequence" "(II)Ljava/lang/CharSequence;" :ret :jobject :args
  ((start :jint) (end :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;")
        "Landroid/text/SpannableString;"
        "subSequence"
        "(II)Ljava/lang/CharSequence;"
        start
        end))))
(defjava "Landroid/text/PrecomputedText;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;")
        "Landroid/text/SpannableString;"
        "toString"
        "()Ljava/lang/String;"))))
(defjava "Landroid/text/PrecomputedText;" "setSpan" "(Ljava/lang/Object;III)V" :ret :void :args
  ((what :jobject) (start :jint) (end :jint) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;")
      "Landroid/text/SpannableString;"
      "setSpan"
      "(Ljava/lang/Object;III)V"
      what
      start
      end
      flags)))
(defjava "Landroid/text/PrecomputedText;" "removeSpan" "(Ljava/lang/Object;)V" :ret :void :args
  ((what :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;")
      "Landroid/text/SpannableString;"
      "removeSpan"
      "(Ljava/lang/Object;)V"
      what)))
(defjava "Landroid/text/PrecomputedText;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" :ret :jarray
  :args ((start :jint) (end :jint) (type :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;")
        "Landroid/text/SpannableString;"
        "getSpans"
        "(IILjava/lang/Class;)[Ljava/lang/Object;"
        start
        end
        type))))
(defjava "Landroid/text/PrecomputedText;" "getSpanStart" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;")
        "Landroid/text/SpannableString;"
        "getSpanStart"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/PrecomputedText;" "getSpanEnd" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;")
        "Landroid/text/SpannableString;"
        "getSpanEnd"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/PrecomputedText;" "getSpanFlags" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;")
        "Landroid/text/SpannableString;"
        "getSpanFlags"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/PrecomputedText;" "nextSpanTransition" "(IILjava/lang/Class;)I" :ret :jint :args
  ((start :jint) (limit :jint) (type :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/PrecomputedText;" "text" "Landroid/text/SpannableString;")
        "Landroid/text/SpannableString;"
        "nextSpanTransition"
        "(IILjava/lang/Class;)I"
        start
        limit
        type))))
(defjava-class "Landroid/text/PrecomputedText$Params;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/text/PrecomputedText.java"
  :outer "Landroid/text/PrecomputedText;")
(defjava-field "Landroid/text/PrecomputedText$Params;" "paint" "Landroid/text/TextPaint;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/text/PrecomputedText$Params;" "textDir" "Landroid/text/TextDirectionHeuristic;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/text/PrecomputedText$Params;" "breakStrategy" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/text/PrecomputedText$Params;" "hyphenationFrequency" "I" :type :jint :access
  (:private :final))
(defjava "Landroid/text/PrecomputedText$Params;" "<init>"
  "(Landroid/text/TextPaint;Landroid/text/TextDirectionHeuristic;II)V"
  :ret :void
  :args ((paint :jobject) (text-dir :jobject) (break-strategy :jint) (hyphenation-frequency :jint))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/PrecomputedText$Params;" "paint" "Landroid/text/TextPaint;" paint)
    (dex-iput-object this "Landroid/text/PrecomputedText$Params;" "textDir"
      "Landroid/text/TextDirectionHeuristic;"
      text-dir)
    (dex-iput this "Landroid/text/PrecomputedText$Params;" "breakStrategy" "I" break-strategy)
    (dex-iput this "Landroid/text/PrecomputedText$Params;" "hyphenationFrequency" "I" hyphenation-frequency)))
(defjava "Landroid/text/PrecomputedText$Params;" "getTextPaint" "()Landroid/text/TextPaint;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/PrecomputedText$Params;" "paint" "Landroid/text/TextPaint;"))))
(defjava "Landroid/text/PrecomputedText$Params;" "getTextDirection" "()Landroid/text/TextDirectionHeuristic;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/PrecomputedText$Params;" "textDir"
        "Landroid/text/TextDirectionHeuristic;"))))
(defjava "Landroid/text/PrecomputedText$Params;" "getBreakStrategy" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/text/PrecomputedText$Params;" "breakStrategy" "I"))))
(defjava "Landroid/text/PrecomputedText$Params;" "getHyphenationFrequency" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/text/PrecomputedText$Params;" "hyphenationFrequency" "I"))))
(defjava-class "Landroid/text/PrecomputedText$Params$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/text/PrecomputedText.java"
  :outer "Landroid/text/PrecomputedText$Params;")
(defjava-field "Landroid/text/PrecomputedText$Params$Builder;" "paint" "Landroid/text/TextPaint;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/text/PrecomputedText$Params$Builder;" "textDir"
  "Landroid/text/TextDirectionHeuristic;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/text/PrecomputedText$Params$Builder;" "breakStrategy" "I" :type :jint :access
  (:private))
(defjava-field "Landroid/text/PrecomputedText$Params$Builder;" "hyphenationFrequency" "I" :type :jint :access
  (:private))
(defjava "Landroid/text/PrecomputedText$Params$Builder;" "<init>" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((paint :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/PrecomputedText$Params$Builder;" "textDir"
      "Landroid/text/TextDirectionHeuristic;"
      (dex-sget-object "Landroid/text/TextDirectionHeuristics;" "FIRSTSTRONG_LTR"
        "Landroid/text/TextDirectionHeuristic;"))
    (dex-iput this "Landroid/text/PrecomputedText$Params$Builder;" "breakStrategy" "I"
      (dex-sget "Landroid/text/Layout;" "BREAK_STRATEGY_HIGH_QUALITY" "I"))
    (dex-iput this "Landroid/text/PrecomputedText$Params$Builder;" "hyphenationFrequency" "I"
      (dex-sget "Landroid/text/Layout;" "HYPHENATION_FREQUENCY_NORMAL" "I"))
    (dex-iput-object this "Landroid/text/PrecomputedText$Params$Builder;" "paint" "Landroid/text/TextPaint;"
      paint)))
(defjava "Landroid/text/PrecomputedText$Params$Builder;" "<init>" "(Landroid/text/PrecomputedText$Params;)V"
  :ret :void
  :args ((params :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/PrecomputedText$Params$Builder;" "textDir"
      "Landroid/text/TextDirectionHeuristic;"
      (dex-sget-object "Landroid/text/TextDirectionHeuristics;" "FIRSTSTRONG_LTR"
        "Landroid/text/TextDirectionHeuristic;"))
    (dex-iput this "Landroid/text/PrecomputedText$Params$Builder;" "breakStrategy" "I"
      (dex-sget "Landroid/text/Layout;" "BREAK_STRATEGY_HIGH_QUALITY" "I"))
    (dex-iput this "Landroid/text/PrecomputedText$Params$Builder;" "hyphenationFrequency" "I"
      (dex-sget "Landroid/text/Layout;" "HYPHENATION_FREQUENCY_NORMAL" "I"))
    (dex-iput-object this "Landroid/text/PrecomputedText$Params$Builder;" "paint" "Landroid/text/TextPaint;"
      (dex-iget-object params "Landroid/text/PrecomputedText$Params;" "paint" "Landroid/text/TextPaint;"))
    (dex-iput-object this "Landroid/text/PrecomputedText$Params$Builder;" "textDir"
      "Landroid/text/TextDirectionHeuristic;"
      (dex-iget-object params "Landroid/text/PrecomputedText$Params;" "textDir"
        "Landroid/text/TextDirectionHeuristic;"))
    (dex-iput this "Landroid/text/PrecomputedText$Params$Builder;" "breakStrategy" "I"
      (dex-iget params "Landroid/text/PrecomputedText$Params;" "breakStrategy" "I"))
    (dex-iput this "Landroid/text/PrecomputedText$Params$Builder;" "hyphenationFrequency" "I"
      (dex-iget params "Landroid/text/PrecomputedText$Params;" "hyphenationFrequency" "I"))))
(defjava "Landroid/text/PrecomputedText$Params$Builder;" "setBreakStrategy"
  "(I)Landroid/text/PrecomputedText$Params$Builder;"
  :ret :jobject
  :args ((strategy :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/text/PrecomputedText$Params$Builder;" "breakStrategy" "I" strategy)
    (return-from method this)))
(defjava "Landroid/text/PrecomputedText$Params$Builder;" "setHyphenationFrequency"
  "(I)Landroid/text/PrecomputedText$Params$Builder;"
  :ret :jobject
  :args ((frequency :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/text/PrecomputedText$Params$Builder;" "hyphenationFrequency" "I" frequency)
    (return-from method this)))
(defjava "Landroid/text/PrecomputedText$Params$Builder;" "setTextDirection"
  "(Landroid/text/TextDirectionHeuristic;)Landroid/text/PrecomputedText$Params$Builder;"
  :ret :jobject
  :args ((text-dir :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/text/PrecomputedText$Params$Builder;" "textDir"
      "Landroid/text/TextDirectionHeuristic;"
      text-dir)
    (return-from method this)))
(defjava "Landroid/text/PrecomputedText$Params$Builder;" "build" "()Landroid/text/PrecomputedText$Params;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/text/PrecomputedText$Params;")))
        (dex-invoke-direct %new-1 "Landroid/text/PrecomputedText$Params;" "<init>"
          "(Landroid/text/TextPaint;Landroid/text/TextDirectionHeuristic;II)V"
          (dex-iget-object this "Landroid/text/PrecomputedText$Params$Builder;" "paint"
            "Landroid/text/TextPaint;")
          (dex-iget-object this "Landroid/text/PrecomputedText$Params$Builder;" "textDir"
            "Landroid/text/TextDirectionHeuristic;")
          (dex-iget this "Landroid/text/PrecomputedText$Params$Builder;" "breakStrategy" "I")
          (dex-iget this "Landroid/text/PrecomputedText$Params$Builder;" "hyphenationFrequency" "I"))
        %new-1))))
(defjava-class "Landroid/text/SegmentFinder;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/text/SegmentFinder.java")
(defjava-field "Landroid/text/SegmentFinder;" "DONE" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava "Landroid/text/SegmentFinder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/SegmentFinder;" "previousStartBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public :abstract))
(defjava "Landroid/text/SegmentFinder;" "previousEndBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public :abstract))
(defjava "Landroid/text/SegmentFinder;" "nextStartBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public :abstract))
(defjava "Landroid/text/SegmentFinder;" "nextEndBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public :abstract))
(defjava-class "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" :super "Landroid/text/SegmentFinder;"
  :access (:public :static)
  :source "android/text/SegmentFinder.java"
  :outer "Landroid/text/SegmentFinder;")
(defjava-field "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I" :type :jarray :access
  (:private :final))
(defjava "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "<init>" "([I)V" :ret :void :args
  ((segments :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/SegmentFinder;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I"
      (dex-check-cast "[I" (dex-invoke-virtual segments "[I" "clone" "()Ljava/lang/Object;")))))
(defjava "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "previousStartBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public)
  (block method
    (let*
      ((i (dex-sub-int (dex-array-length (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")) 2)))
      (block break-1
        (loop
          (unless (dex-if-gez i) (return-from break-1))
          (block continue-2
            (when
              (dex-if-lt
                (dex-aget
                  (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")
                  i)
                offset)
              (return-from method
                (dex-aget
                  (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")
                  i))))
          (setq i (dex-sub-int i 2)))))
    (return-from method (dex-sget "Landroid/text/SegmentFinder;" "DONE" "I"))))
(defjava "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "previousEndBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public)
  (block method
    (let*
      ((i (dex-sub-int (dex-array-length (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")) 1)))
      (block break-1
        (loop
          (unless (dex-if-ge i 1) (return-from break-1))
          (block continue-2
            (when
              (dex-if-lt
                (dex-aget
                  (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")
                  i)
                offset)
              (return-from method
                (dex-aget
                  (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")
                  i))))
          (setq i (dex-sub-int i 2)))))
    (return-from method (dex-sget "Landroid/text/SegmentFinder;" "DONE" "I"))))
(defjava "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "nextStartBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i
              (dex-array-length
                (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-gt
                (dex-aget
                  (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")
                  i)
                offset)
              (return-from method
                (dex-aget
                  (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")
                  i))))
          (setq i (dex-add-int i 2)))))
    (return-from method (dex-sget "Landroid/text/SegmentFinder;" "DONE" "I"))))
(defjava "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "nextEndBoundary" "(I)I" :ret :jint :args
  ((offset :jint))
  :access (:public)
  (block method
    (let*
      ((i 1))
      (block break-1
        (loop
          (unless
            (dex-if-lt i
              (dex-array-length
                (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-gt
                (dex-aget
                  (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")
                  i)
                offset)
              (return-from method
                (dex-aget
                  (dex-iget-object this "Landroid/text/SegmentFinder$PrescribedSegmentFinder;" "segments" "[I")
                  i))))
          (setq i (dex-add-int i 2)))))
    (return-from method (dex-sget "Landroid/text/SegmentFinder;" "DONE" "I"))))
(defjava-class "Landroid/text/Selection;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/text/Selection.java")
(defjava-field "Landroid/text/Selection;" "SELECTION_START" "Ljava/lang/Object;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/text/Selection;" "SELECTION_END" "Ljava/lang/Object;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/text/Selection;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/Selection;" "getSelectionStart" "(Ljava/lang/CharSequence;)I" :ret :jint :args
  ((text :jobject))
  :access (:public :static :final)
  (let
    ((s 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 text))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spanned;"))
              (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-1)) t)))
          (dex-invoke-interface s "Landroid/text/Spanned;" "getSpanStart" "(Ljava/lang/Object;)I"
            (dex-sget-object "Landroid/text/Selection;" "SELECTION_START" "Ljava/lang/Object;"))
          -1)))))
(defjava "Landroid/text/Selection;" "getSelectionEnd" "(Ljava/lang/CharSequence;)I" :ret :jint :args
  ((text :jobject))
  :access (:public :static :final)
  (let
    ((s 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 text))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spanned;"))
              (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-1)) t)))
          (dex-invoke-interface s "Landroid/text/Spanned;" "getSpanStart" "(Ljava/lang/Object;)I"
            (dex-sget-object "Landroid/text/Selection;" "SELECTION_END" "Ljava/lang/Object;"))
          -1)))))
(defjava "Landroid/text/Selection;" "setSelection" "(Landroid/text/Spannable;II)V" :ret :void :args
  ((text :jobject) (start :jint) (stop :jint))
  :access (:public :static)
  (block method
    (when
      (or
        (dex-if-ne
          (dex-invoke-static "Landroid/text/Selection;" "getSelectionStart" "(Ljava/lang/CharSequence;)I" text)
          start)
        (dex-if-ne
          (dex-invoke-static "Landroid/text/Selection;" "getSelectionEnd" "(Ljava/lang/CharSequence;)I" text)
          stop))
      (progn
        (dex-invoke-interface text "Landroid/text/Spannable;" "setSpan" "(Ljava/lang/Object;III)V"
          (dex-sget-object "Landroid/text/Selection;" "SELECTION_START" "Ljava/lang/Object;")
          start
          start
          (dex-or-int
            (dex-sget "Landroid/text/Spanned;" "SPAN_POINT_POINT" "I")
            (dex-sget "Landroid/text/Spanned;" "SPAN_INTERMEDIATE" "I")))
        (dex-invoke-interface text "Landroid/text/Spannable;" "setSpan" "(Ljava/lang/Object;III)V"
          (dex-sget-object "Landroid/text/Selection;" "SELECTION_END" "Ljava/lang/Object;")
          stop
          stop
          (dex-sget "Landroid/text/Spanned;" "SPAN_POINT_POINT" "I"))))))
(defjava "Landroid/text/Selection;" "setSelection" "(Landroid/text/Spannable;I)V" :ret :void :args
  ((text :jobject) (index :jint))
  :access (:public :static :final)
  (block method
    (dex-invoke-static "Landroid/text/Selection;" "setSelection" "(Landroid/text/Spannable;II)V" text index
      index)))
(defjava "Landroid/text/Selection;" "selectAll" "(Landroid/text/Spannable;)V" :ret :void :args
  ((text :jobject))
  :access (:public :static :final)
  (block method
    (dex-invoke-static "Landroid/text/Selection;" "setSelection" "(Landroid/text/Spannable;II)V" text 0
      (dex-invoke-interface text "Landroid/text/Spannable;" "length" "()I"))))
(defjava "Landroid/text/Selection;" "extendSelection" "(Landroid/text/Spannable;I)V" :ret :void :args
  ((text :jobject) (index :jint))
  :access (:public :static :final)
  (block method
    (when
      (dex-if-ne
        (dex-invoke-interface text "Landroid/text/Spannable;" "getSpanStart" "(Ljava/lang/Object;)I"
          (dex-sget-object "Landroid/text/Selection;" "SELECTION_END" "Ljava/lang/Object;"))
        index)
      (dex-invoke-interface text "Landroid/text/Spannable;" "setSpan" "(Ljava/lang/Object;III)V"
        (dex-sget-object "Landroid/text/Selection;" "SELECTION_END" "Ljava/lang/Object;")
        index
        index
        (dex-sget "Landroid/text/Spanned;" "SPAN_POINT_POINT" "I")))))
(defjava "Landroid/text/Selection;" "removeSelection" "(Landroid/text/Spannable;)V" :ret :void :args
  ((text :jobject))
  :access (:public :static :final)
  (block method
    (dex-invoke-interface text "Landroid/text/Spannable;" "removeSpan" "(Ljava/lang/Object;)V"
      (dex-sget-object "Landroid/text/Selection;" "SELECTION_START" "Ljava/lang/Object;"))
    (dex-invoke-interface text "Landroid/text/Spannable;" "removeSpan" "(Ljava/lang/Object;)V"
      (dex-sget-object "Landroid/text/Selection;" "SELECTION_END" "Ljava/lang/Object;"))))
(defjava "Landroid/text/Selection;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/Selection;" "SELECTION_START" "Ljava/lang/Object;"
      (let
        ((%new-1 (dex-new-instance "Landroid/text/NoCopySpan$Concrete;")))
        (dex-invoke-direct %new-1 "Landroid/text/NoCopySpan$Concrete;" "<init>" "()V")
        %new-1))
    (dex-sput-object "Landroid/text/Selection;" "SELECTION_END" "Ljava/lang/Object;"
      (let
        ((%new-2 (dex-new-instance "Landroid/text/NoCopySpan$Concrete;")))
        (dex-invoke-direct %new-2 "Landroid/text/NoCopySpan$Concrete;" "<init>" "()V")
        %new-2))))
(defjava-class "Landroid/text/SpanSet;" :super "Ljava/lang/Object;" :access
  (:final)
  :source "android/text/SpanSet.java")
(defjava-field "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;" :type :jobject :access (:final))
(defjava-field "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;" :type :jobject :access (:final))
(defjava "Landroid/text/SpanSet;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))))
(defjava "Landroid/text/SpanSet;" "<init>" "(Landroid/text/SpanSet;)V" :ret :void :args
  ((o :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      (dex-iget-object o "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;"))
    (let
      ((%iterator-5 (dex-invoke-virtual (dex-iget-object o "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (r 0))
      (block break-3
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-3))
          (setq r (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-4
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "add"
              "(Ljava/lang/Object;)Z"
              (dex-check-cast "[I" (dex-invoke-virtual r "[I" "clone" "()Ljava/lang/Object;")))))))))
(defjava "Landroid/text/SpanSet;" "set" "(Ljava/lang/Object;IIII)V" :ret :void :args
  ((what :jobject) (start :jint) (end :jint) (flags :jint) (length :jint))
  (block method
    (when
      (or (or (dex-if-gt start end) (dex-if-ltz start)) (dex-if-gt end length))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IndexOutOfBoundsException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IndexOutOfBoundsException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "setSpan ("))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                start)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " ... "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                end)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ") ends beyond length "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                length)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (let
      ((i (dex-invoke-virtual (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "indexOf" "(Ljava/lang/Object;)I" what)))
      (when
        (dex-if-gez i)
        (progn
          (dex-check-cast "[I"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "set"
              "(ILjava/lang/Object;)Ljava/lang/Object;"
              i
              (let
                ((%array-3 (dex-new-array "[I" 3)))
                (dex-aput %array-3 0 start)
                (dex-aput %array-3 1 end)
                (dex-aput %array-3 2 flags)
                %array-3)))
          (return-from method)))
      (let
        ((priority (dex-and-int flags (dex-sget "Landroid/text/Spanned;" "SPAN_PRIORITY" "I"))))
        (let
          ((at (dex-invoke-virtual (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I")))
          (when
            (dex-if-nez priority)
            (progn
              (setq at 0)
              (block break-4
                (loop
                  (unless
                    (dex-if-lt at
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "size"
                        "()I"))
                    (return-from break-4))
                  (block continue-5
                    (when
                      (dex-if-lt
                        (dex-and-int
                          (dex-aget
                            (dex-check-cast "[I"
                              (dex-invoke-virtual
                                (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;")
                                "Ljava/util/ArrayList;"
                                "get"
                                "(I)Ljava/lang/Object;"
                                at))
                            2)
                          (dex-sget "Landroid/text/Spanned;" "SPAN_PRIORITY" "I"))
                        priority)
                      (return-from break-4)))
                  (setq at (dex-add-int at 1))))))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "add"
            "(ILjava/lang/Object;)V"
            at
            what)
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "add"
            "(ILjava/lang/Object;)V"
            at
            (let
              ((%array-7 (dex-new-array "[I" 3)))
              (dex-aput %array-7 0 start)
              (dex-aput %array-7 1 end)
              (dex-aput %array-7 2 flags)
              %array-7)))))))
(defjava "Landroid/text/SpanSet;" "remove" "(Ljava/lang/Object;)V" :ret :void :args
  ((what :jobject))
  (block method
    (let
      ((i (dex-invoke-virtual (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "indexOf" "(Ljava/lang/Object;)I" what)))
      (when
        (dex-if-gez i)
        (progn
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "remove"
            "(I)Ljava/lang/Object;"
            i)
          (dex-check-cast "[I"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "remove"
              "(I)Ljava/lang/Object;"
              i)))))))
(defjava "Landroid/text/SpanSet;" "start" "(Ljava/lang/Object;)I" :ret :jint :args
  ((what :jobject))
  (block method
    (let
      ((i (dex-invoke-virtual (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "indexOf" "(Ljava/lang/Object;)I" what)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-aget
            (dex-check-cast "[I"
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "get"
                "(I)Ljava/lang/Object;"
                i))
            0)
          -1)))))
(defjava "Landroid/text/SpanSet;" "end" "(Ljava/lang/Object;)I" :ret :jint :args
  ((what :jobject))
  (block method
    (let
      ((i (dex-invoke-virtual (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "indexOf" "(Ljava/lang/Object;)I" what)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-aget
            (dex-check-cast "[I"
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "get"
                "(I)Ljava/lang/Object;"
                i))
            1)
          -1)))))
(defjava "Landroid/text/SpanSet;" "flags" "(Ljava/lang/Object;)I" :ret :jint :args
  ((what :jobject))
  (block method
    (let
      ((i (dex-invoke-virtual (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "indexOf" "(Ljava/lang/Object;)I" what)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-aget
            (dex-check-cast "[I"
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "get"
                "(I)Ljava/lang/Object;"
                i))
            2)
          0)))))
(defjava "Landroid/text/SpanSet;" "get" "(IILjava/lang/Class;)[Ljava/lang/Object;" :ret :jarray :args
  ((start :jint) (end :jint) (type :jclass))
  (block method
    (let
      ((out (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (let
        ((k (if (dex-if-nez type) type (dex-const-class "Ljava/lang/Object;"))))
        (let*
          ((i 0))
          (block break-2
            (loop
              (unless
                (dex-if-lt i
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "size"
                    "()I"))
                (return-from break-2))
              (block continue-3
                (let
                  ((s (dex-invoke-virtual (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "get" "(I)Ljava/lang/Object;" i)))
                  (when
                    (not
                      (dex-if-nez
                        (dex-invoke-virtual k "Ljava/lang/Class;" "isInstance" "(Ljava/lang/Object;)Z" s)))
                    (return-from continue-3))
                  (let
                    ((r (dex-check-cast "[I" (dex-invoke-virtual (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "get" "(I)Ljava/lang/Object;" i))))
                    (let
                      ((ss (dex-aget r 0)))
                      (let
                        ((se (dex-aget r 1)))
                        (when (or (dex-if-gt ss end) (dex-if-lt se start)) (return-from continue-3))
                        (when
                          (and (dex-if-ne ss se) (dex-if-ne start end))
                          (when (or (dex-if-eq ss end) (dex-if-eq se start)) (return-from continue-3)))
                        (dex-invoke-virtual out "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" s))))))
              (setq i (dex-add-int i 1)))))
        (return-from method
          (dex-invoke-virtual out "Ljava/util/ArrayList;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;"
            (dex-check-cast "[Ljava/lang/Object;"
              (dex-invoke-static "Ljava/lang/reflect/Array;" "newInstance"
                "(Ljava/lang/Class;I)Ljava/lang/Object;"
                k
                (dex-invoke-virtual out "Ljava/util/ArrayList;" "size" "()I")))))))))
(defjava "Landroid/text/SpanSet;" "nextTransition" "(IILjava/lang/Class;)I" :ret :jint :args
  ((start :jint) (limit :jint) (type :jclass))
  (block method
    (let
      ((k (if (dex-if-nez type) type (dex-const-class "Ljava/lang/Object;"))))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless
              (dex-if-lt i
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;")
                  "Ljava/util/ArrayList;"
                  "size"
                  "()I"))
              (return-from break-1))
            (block continue-2
              (progn
                (when
                  (not
                    (dex-if-nez
                      (dex-invoke-virtual k "Ljava/lang/Class;" "isInstance" "(Ljava/lang/Object;)Z"
                        (dex-invoke-virtual
                          (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;")
                          "Ljava/util/ArrayList;"
                          "get"
                          "(I)Ljava/lang/Object;"
                          i))))
                  (return-from continue-2))
                (let
                  ((r (dex-check-cast "[I" (dex-invoke-virtual (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "get" "(I)Ljava/lang/Object;" i))))
                  (when
                    (and (dex-if-gt (dex-aget r 0) start) (dex-if-lt (dex-aget r 0) limit))
                    (setq limit (dex-aget r 0)))
                  (when
                    (and (dex-if-gt (dex-aget r 1) start) (dex-if-lt (dex-aget r 1) limit))
                    (setq limit (dex-aget r 1))))))
            (setq i (dex-add-int i 1)))))
      (return-from method limit))))
(defjava "Landroid/text/SpanSet;" "replace" "(III)V" :ret :void :args
  ((start :jint) (end :jint) (count :jint))
  (block method
    (let
      ((delta (dex-sub-int count (dex-sub-int end start))))
      (let*
        ((i (dex-sub-int (dex-invoke-virtual (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I") 1)))
        (block break-1
          (loop
            (unless (dex-if-gez i) (return-from break-1))
            (block continue-2
              (let
                ((r (dex-check-cast "[I" (dex-invoke-virtual (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "get" "(I)Ljava/lang/Object;" i))))
                (let*
                  ((%array-3 r) (%index-4 0))
                  (dex-aput %array-3 %index-4
                    (dex-invoke-static "Landroid/text/SpanSet;" "move" "(IIIIZ)I"
                      (dex-aget r 0)
                      start
                      end
                      delta
                      (b2i (dex-if-eq (dex-and-int (dex-aget r 2) 240) 32)))))
                (let*
                  ((%array-5 r) (%index-6 1))
                  (dex-aput %array-5 %index-6
                    (dex-invoke-static "Landroid/text/SpanSet;" "move" "(IIIIZ)I"
                      (dex-aget r 1)
                      start
                      end
                      delta
                      (b2i (dex-if-eq (dex-and-int (dex-aget r 2) 15) 2)))))
                (when
                  (dex-if-gt (dex-aget r 0) (dex-aget r 1))
                  (let* ((%array-7 r) (%index-8 0)) (dex-aput %array-7 %index-8 (dex-aget r 1))))
                (when
                  (and
                    (and
                      (and
                        (and
                          (dex-if-eq (dex-aget r 0) (dex-aget r 1))
                          (dex-if-eq
                            (dex-and-int
                              (dex-aget r 2)
                              (dex-sget "Landroid/text/Spanned;" "SPAN_POINT_MARK_MASK" "I"))
                            (dex-sget "Landroid/text/Spanned;" "SPAN_EXCLUSIVE_EXCLUSIVE" "I")))
                        (dex-if-gt end start))
                      (dex-if-eqz count))
                    (dex-if-eq (dex-aget r 0) start))
                  (progn
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;")
                      "Ljava/util/ArrayList;"
                      "remove"
                      "(I)Ljava/lang/Object;"
                      i)
                    (dex-check-cast "[I"
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "remove"
                        "(I)Ljava/lang/Object;"
                        i))))))
            (setq i (dex-sub-int i 1))))))))
(defjava "Landroid/text/SpanSet;" "move" "(IIIIZ)I" :ret :jint :args
  ((at :jint) (start :jint) (end :jint) (delta :jint) (point :jboolean))
  :access (:private :static)
  (block method
    (when (dex-if-lt at start) (return-from method at))
    (when (dex-if-gt at end) (return-from method (dex-add-int at delta)))
    (when
      (and (dex-if-eq at start) (dex-if-eq start end))
      (return-from method (if (dex-if-nez point) (dex-add-int at delta) at)))
    (when (dex-if-eq at end) (return-from method (dex-add-int at delta)))
    (return-from method (if (dex-if-nez point) (dex-add-int end delta) start))))
(defjava-class "Landroid/text/SpanWatcher;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/NoCopySpan;")
  :access (:public :abstract :interface)
  :source "android/text/SpanWatcher.java")
(defjava "Landroid/text/SpanWatcher;" "onSpanAdded" "(Landroid/text/Spannable;Ljava/lang/Object;II)V" :ret
  :void :args
  ((text :jobject) (what :jobject) (start :jint) (end :jint))
  :access (:public :abstract))
(defjava "Landroid/text/SpanWatcher;" "onSpanRemoved" "(Landroid/text/Spannable;Ljava/lang/Object;II)V" :ret
  :void :args
  ((text :jobject) (what :jobject) (start :jint) (end :jint))
  :access (:public :abstract))
(defjava "Landroid/text/SpanWatcher;" "onSpanChanged" "(Landroid/text/Spannable;Ljava/lang/Object;IIII)V" :ret
  :void :args
  ((text :jobject) (what :jobject) (ostart :jint) (oend :jint) (nstart :jint) (nend :jint))
  :access (:public :abstract))
(defjava-class "Landroid/text/Spannable;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/Spanned;")
  :access (:public :abstract :interface)
  :source "android/text/Spannable.java")
(defjava "Landroid/text/Spannable;" "setSpan" "(Ljava/lang/Object;III)V" :ret :void :args
  ((what :jobject) (start :jint) (end :jint) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/text/Spannable;" "removeSpan" "(Ljava/lang/Object;)V" :ret :void :args
  ((what :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/Spannable;" "removeSpan" "(Ljava/lang/Object;I)V" :ret :void :args
  ((what :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-interface this "Landroid/text/Spannable;" "removeSpan" "(Ljava/lang/Object;)V" what)))
(defjava-class "Landroid/text/Spannable$Factory;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/text/Spannable.java"
  :outer "Landroid/text/Spannable;")
(defjava-field "Landroid/text/Spannable$Factory;" "INSTANCE" "Landroid/text/Spannable$Factory;" :type :jobject
  :access (:private :static :final))
(defjava "Landroid/text/Spannable$Factory;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/Spannable$Factory;" "getInstance" "()Landroid/text/Spannable$Factory;" :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/text/Spannable$Factory;" "INSTANCE" "Landroid/text/Spannable$Factory;"))))
(defjava "Landroid/text/Spannable$Factory;" "newSpannable" "(Ljava/lang/CharSequence;)Landroid/text/Spannable;"
  :ret :jobject
  :args ((source :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/text/SpannableString;")))
        (dex-invoke-direct %new-1 "Landroid/text/SpannableString;" "<init>" "(Ljava/lang/CharSequence;)V"
          source)
        %new-1))))
(defjava "Landroid/text/Spannable$Factory;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/Spannable$Factory;" "INSTANCE" "Landroid/text/Spannable$Factory;"
      (let
        ((%new-1 (dex-new-instance "Landroid/text/Spannable$Factory;")))
        (dex-invoke-direct %new-1 "Landroid/text/Spannable$Factory;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/text/SpannableString;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/Spannable;" "Landroid/text/GetChars;")
  :access (:public)
  :source "android/text/SpannableString.java")
(defjava-field "Landroid/text/SpannableString;" "text" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/text/SpannableString;" "spans" "Landroid/text/SpanSet;" :type :jobject :access
  (:private :final))
(defjava "Landroid/text/SpannableString;" "<init>" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((source :jobject))
  :access (:public :constructor)
  (let
    ((s 0))
    (block method
      (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
      (dex-iput-object this "Landroid/text/SpannableString;" "spans" "Landroid/text/SpanSet;"
        (let
          ((%new-1 (dex-new-instance "Landroid/text/SpanSet;")))
          (dex-invoke-direct %new-1 "Landroid/text/SpanSet;" "<init>" "()V")
          %new-1))
      (dex-iput-object this "Landroid/text/SpannableString;" "text" "Ljava/lang/String;"
        (dex-invoke-interface source "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;"))
      (when
        (let
          ((%object-2 source))
          (and
            (dex-if-nez (dex-instance-of %object-2 "Landroid/text/Spanned;"))
            (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-2)) t)))
        (dex-invoke-static "Landroid/text/SpannedString;" "copySpans"
          "(Landroid/text/Spanned;IILandroid/text/SpanSet;I)V"
          s
          0
          (dex-invoke-interface source "Ljava/lang/CharSequence;" "length" "()I")
          (dex-iget-object this "Landroid/text/SpannableString;" "spans" "Landroid/text/SpanSet;")
          0)))))
(defjava "Landroid/text/SpannableString;" "<init>" "(Ljava/lang/CharSequence;Z)V" :ret :void :args
  ((source :jobject) (ignore-no-copy-span :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/SpannableString;" "<init>" "(Ljava/lang/CharSequence;)V" source)))
(defjava "Landroid/text/SpannableString;" "valueOf" "(Ljava/lang/CharSequence;)Landroid/text/SpannableString;"
  :ret :jobject
  :args ((source :jobject))
  :access (:public :static)
  (let
    ((s 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 source))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/text/SpannableString;"))
              (progn (setq s (dex-check-cast "Landroid/text/SpannableString;" %object-1)) t)))
          s
          (let
            ((%new-2 (dex-new-instance "Landroid/text/SpannableString;")))
            (dex-invoke-direct %new-2 "Landroid/text/SpannableString;" "<init>" "(Ljava/lang/CharSequence;)V"
              source)
            %new-2))))))
(defjava "Landroid/text/SpannableString;" "length" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableString;" "text" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "length"
        "()I"))))
(defjava "Landroid/text/SpannableString;" "charAt" "(I)C" :ret :jchar :args
  ((i :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableString;" "text" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "charAt"
        "(I)C"
        i))))
(defjava "Landroid/text/SpannableString;" "subSequence" "(II)Ljava/lang/CharSequence;" :ret :jobject :args
  ((start :jint) (end :jint))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/text/SpannableString;")))
        (dex-invoke-direct %new-2 "Landroid/text/SpannableString;" "<init>" "(Ljava/lang/CharSequence;)V"
          (let
            ((%new-1 (dex-new-instance "Landroid/text/SpannableStringBuilder;")))
            (dex-invoke-direct %new-1 "Landroid/text/SpannableStringBuilder;" "<init>"
              "(Ljava/lang/CharSequence;II)V"
              this
              start
              end)
            %new-1))
        %new-2))))
(defjava "Landroid/text/SpannableString;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/text/SpannableString;" "text" "Ljava/lang/String;"))))
(defjava "Landroid/text/SpannableString;" "getChars" "(II[CI)V" :ret :void :args
  ((start :jint) (end :jint) (dest :jarray) (off :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/SpannableString;" "text" "Ljava/lang/String;")
      "Ljava/lang/String;"
      "getChars"
      "(II[CI)V"
      start
      end
      dest
      off)))
(defjava "Landroid/text/SpannableString;" "setSpan" "(Ljava/lang/Object;III)V" :ret :void :args
  ((what :jobject) (start :jint) (end :jint) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/SpannableString;" "spans" "Landroid/text/SpanSet;")
      "Landroid/text/SpanSet;"
      "set"
      "(Ljava/lang/Object;IIII)V"
      what
      start
      end
      flags
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableString;" "text" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "length"
        "()I"))))
(defjava "Landroid/text/SpannableString;" "removeSpan" "(Ljava/lang/Object;)V" :ret :void :args
  ((what :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/SpannableString;" "spans" "Landroid/text/SpanSet;")
      "Landroid/text/SpanSet;"
      "remove"
      "(Ljava/lang/Object;)V"
      what)))
(defjava "Landroid/text/SpannableString;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" :ret :jarray
  :args ((start :jint) (end :jint) (type :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableString;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "get"
        "(IILjava/lang/Class;)[Ljava/lang/Object;"
        start
        end
        type))))
(defjava "Landroid/text/SpannableString;" "getSpanStart" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableString;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "start"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/SpannableString;" "getSpanEnd" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableString;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "end"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/SpannableString;" "getSpanFlags" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableString;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "flags"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/SpannableString;" "nextSpanTransition" "(IILjava/lang/Class;)I" :ret :jint :args
  ((start :jint) (limit :jint) (type :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableString;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "nextTransition"
        "(IILjava/lang/Class;)I"
        start
        limit
        type))))
(defjava "Landroid/text/SpannableString;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spanned;"))
                (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-invoke-interface s "Landroid/text/Spanned;" "toString" "()Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object this "Landroid/text/SpannableString;" "text" "Ljava/lang/String;")))))))))
(defjava "Landroid/text/SpannableString;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableString;" "text" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "hashCode"
        "()I"))))
(defjava-class "Landroid/text/SpannableStringBuilder;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/CharSequence;" "Landroid/text/GetChars;" "Landroid/text/Spannable;" "Landroid/text/Editable;"
    "Ljava/lang/Appendable;")
  :access (:public)
  :source "android/text/SpannableStringBuilder.java")
(defjava-field "Landroid/text/SpannableStringBuilder;" "text" "Ljava/lang/StringBuilder;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;" :type :jobject :access
  (:private))
(defjava-field "Landroid/text/SpannableStringBuilder;" "filters" "[Landroid/text/InputFilter;" :type :jarray
  :access (:private))
(defjava "Landroid/text/SpannableStringBuilder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/SpannableStringBuilder;" "text" "Ljava/lang/StringBuilder;"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;"
      (let
        ((%new-2 (dex-new-instance "Landroid/text/SpanSet;")))
        (dex-invoke-direct %new-2 "Landroid/text/SpanSet;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/text/SpannableStringBuilder;" "filters" "[Landroid/text/InputFilter;"
      (dex-new-array "[Landroid/text/InputFilter;" 0))))
(defjava "Landroid/text/SpannableStringBuilder;" "<init>" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((text :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/SpannableStringBuilder;" "<init>" "(Ljava/lang/CharSequence;II)V"
      text
      0
      (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I"))))
(defjava "Landroid/text/SpannableStringBuilder;" "<init>" "(Ljava/lang/CharSequence;II)V" :ret :void :args
  ((text :jobject) (start :jint) (end :jint))
  :access (:public :constructor)
  (let
    ((s 0))
    (block method
      (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
      (dex-iput-object this "Landroid/text/SpannableStringBuilder;" "text" "Ljava/lang/StringBuilder;"
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          %new-1))
      (dex-iput-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;"
        (let
          ((%new-2 (dex-new-instance "Landroid/text/SpanSet;")))
          (dex-invoke-direct %new-2 "Landroid/text/SpanSet;" "<init>" "()V")
          %new-2))
      (dex-iput-object this "Landroid/text/SpannableStringBuilder;" "filters" "[Landroid/text/InputFilter;"
        (dex-new-array "[Landroid/text/InputFilter;" 0))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "text" "Ljava/lang/StringBuilder;")
        "Ljava/lang/StringBuilder;"
        "append"
        "(Ljava/lang/CharSequence;II)Ljava/lang/StringBuilder;"
        text
        start
        end)
      (when
        (let
          ((%object-3 text))
          (and
            (dex-if-nez (dex-instance-of %object-3 "Landroid/text/Spanned;"))
            (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-3)) t)))
        (dex-invoke-static "Landroid/text/SpannedString;" "copySpans"
          "(Landroid/text/Spanned;IILandroid/text/SpanSet;I)V"
          s
          start
          end
          (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;")
          0)))))
(defjava "Landroid/text/SpannableStringBuilder;" "valueOf"
  "(Ljava/lang/CharSequence;)Landroid/text/SpannableStringBuilder;"
  :ret :jobject
  :args ((source :jobject))
  :access (:public :static)
  (let
    ((s 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 source))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/text/SpannableStringBuilder;"))
              (progn (setq s (dex-check-cast "Landroid/text/SpannableStringBuilder;" %object-1)) t)))
          s
          (let
            ((%new-2 (dex-new-instance "Landroid/text/SpannableStringBuilder;")))
            (dex-invoke-direct %new-2 "Landroid/text/SpannableStringBuilder;" "<init>"
              "(Ljava/lang/CharSequence;)V"
              source)
            %new-2))))))
(defjava "Landroid/text/SpannableStringBuilder;" "length" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "text" "Ljava/lang/StringBuilder;")
        "Ljava/lang/StringBuilder;"
        "length"
        "()I"))))
(defjava "Landroid/text/SpannableStringBuilder;" "charAt" "(I)C" :ret :jchar :args
  ((i :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "text" "Ljava/lang/StringBuilder;")
        "Ljava/lang/StringBuilder;"
        "charAt"
        "(I)C"
        i))))
(defjava "Landroid/text/SpannableStringBuilder;" "subSequence" "(II)Ljava/lang/CharSequence;" :ret :jobject
  :args ((start :jint) (end :jint))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/text/SpannableStringBuilder;")))
        (dex-invoke-direct %new-1 "Landroid/text/SpannableStringBuilder;" "<init>"
          "(Ljava/lang/CharSequence;II)V"
          this
          start
          end)
        %new-1))))
(defjava "Landroid/text/SpannableStringBuilder;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "text" "Ljava/lang/StringBuilder;")
        "Ljava/lang/StringBuilder;"
        "toString"
        "()Ljava/lang/String;"))))
(defjava "Landroid/text/SpannableStringBuilder;" "getChars" "(II[CI)V" :ret :void :args
  ((start :jint) (end :jint) (dest :jarray) (off :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "text" "Ljava/lang/StringBuilder;")
      "Ljava/lang/StringBuilder;"
      "getChars"
      "(II[CI)V"
      start
      end
      dest
      off)))
(defjava "Landroid/text/SpannableStringBuilder;" "replace"
  "(IILjava/lang/CharSequence;II)Landroid/text/SpannableStringBuilder;"
  :ret :jobject
  :args ((start :jint) (end :jint) (tb :jobject) (tbstart :jint) (tbend :jint))
  :access (:public)
  (let
    ((s 0))
    (block method
      (let
        ((%array-3 (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "filters" "[Landroid/text/InputFilter;"))
          (%i-4 0)
          (f 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
            (setq f (dex-aget-object %array-3 %i-4))
            (block continue-2
              (let
                ((r (dex-invoke-interface f "Landroid/text/InputFilter;" "filter" "(Ljava/lang/CharSequence;IILandroid/text/Spanned;II)Ljava/lang/CharSequence;" tb tbstart tbend this start end)))
                (when
                  (dex-if-nez r)
                  (progn
                    (setq tb r)
                    (setq tbstart 0)
                    (setq tbend (dex-invoke-interface r "Ljava/lang/CharSequence;" "length" "()I"))))))
            (setq %i-4 (dex-add-int %i-4 1)))))
      (let
        ((watchers (dex-check-cast "[Landroid/text/TextWatcher;" (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" start (dex-add-int start (dex-sub-int end start)) (dex-const-class "Landroid/text/TextWatcher;")))))
        (let
          ((count (dex-sub-int tbend tbstart)))
          (let
            ((%array-7 watchers) (%i-8 0) (w 0))
            (block break-5
              (loop
                (unless (dex-if-lt %i-8 (dex-array-length %array-7)) (return-from break-5))
                (setq w (dex-aget-object %array-7 %i-8))
                (block continue-6
                  (dex-invoke-interface w "Landroid/text/TextWatcher;" "beforeTextChanged"
                    "(Ljava/lang/CharSequence;III)V"
                    this
                    start
                    (dex-sub-int end start)
                    count))
                (setq %i-8 (dex-add-int %i-8 1)))))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "text" "Ljava/lang/StringBuilder;")
            "Ljava/lang/StringBuilder;"
            "replace"
            "(IILjava/lang/String;)Ljava/lang/StringBuilder;"
            start
            end
            (dex-invoke-interface
              (dex-invoke-interface tb "Ljava/lang/CharSequence;" "subSequence" "(II)Ljava/lang/CharSequence;"
                tbstart
                tbend)
              "Ljava/lang/CharSequence;"
              "toString"
              "()Ljava/lang/String;"))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;")
            "Landroid/text/SpanSet;"
            "replace"
            "(III)V"
            start
            end
            count)
          (when
            (let
              ((%object-9 tb))
              (and
                (dex-if-nez (dex-instance-of %object-9 "Landroid/text/Spanned;"))
                (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-9)) t)))
            (dex-invoke-static "Landroid/text/SpannedString;" "copySpans"
              "(Landroid/text/Spanned;IILandroid/text/SpanSet;I)V"
              s
              tbstart
              tbend
              (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;")
              start))
          (let
            ((%array-12 watchers) (%i-13 0) (w-2 0))
            (block break-10
              (loop
                (unless (dex-if-lt %i-13 (dex-array-length %array-12)) (return-from break-10))
                (setq w-2 (dex-aget-object %array-12 %i-13))
                (block continue-11
                  (dex-invoke-interface w-2 "Landroid/text/TextWatcher;" "onTextChanged"
                    "(Ljava/lang/CharSequence;III)V"
                    this
                    start
                    (dex-sub-int end start)
                    count))
                (setq %i-13 (dex-add-int %i-13 1)))))
          (let
            ((%array-16 watchers) (%i-17 0) (w-3 0))
            (block break-14
              (loop
                (unless (dex-if-lt %i-17 (dex-array-length %array-16)) (return-from break-14))
                (setq w-3 (dex-aget-object %array-16 %i-17))
                (block continue-15
                  (dex-invoke-interface w-3 "Landroid/text/TextWatcher;" "afterTextChanged"
                    "(Landroid/text/Editable;)V"
                    this))
                (setq %i-17 (dex-add-int %i-17 1)))))
          (return-from method this))))))
(defjava "Landroid/text/SpannableStringBuilder;" "replace"
  "(IILjava/lang/CharSequence;)Landroid/text/SpannableStringBuilder;"
  :ret :jobject
  :args ((start :jint) (end :jint) (tb :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "replace"
        "(IILjava/lang/CharSequence;II)Landroid/text/SpannableStringBuilder;"
        start
        end
        tb
        0
        (dex-invoke-interface tb "Ljava/lang/CharSequence;" "length" "()I")))))
(defjava "Landroid/text/SpannableStringBuilder;" "insert"
  "(ILjava/lang/CharSequence;II)Landroid/text/SpannableStringBuilder;"
  :ret :jobject
  :args ((where :jint) (tb :jobject) (start :jint) (end :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "replace"
        "(IILjava/lang/CharSequence;II)Landroid/text/SpannableStringBuilder;"
        where
        where
        tb
        start
        end))))
(defjava "Landroid/text/SpannableStringBuilder;" "insert"
  "(ILjava/lang/CharSequence;)Landroid/text/SpannableStringBuilder;"
  :ret :jobject
  :args ((where :jint) (tb :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "replace"
        "(IILjava/lang/CharSequence;II)Landroid/text/SpannableStringBuilder;"
        where
        where
        tb
        0
        (dex-invoke-interface tb "Ljava/lang/CharSequence;" "length" "()I")))))
(defjava "Landroid/text/SpannableStringBuilder;" "delete" "(II)Landroid/text/SpannableStringBuilder;" :ret
  :jobject :args
  ((start :jint) (end :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "replace"
        "(IILjava/lang/CharSequence;II)Landroid/text/SpannableStringBuilder;"
        start
        end
        (dex-const-string "")
        0
        0))))
(defjava "Landroid/text/SpannableStringBuilder;" "append"
  "(Ljava/lang/CharSequence;)Landroid/text/SpannableStringBuilder;"
  :ret :jobject
  :args ((t% :jobject))
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "length" "()I")))
      (return-from method
        (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "replace"
          "(IILjava/lang/CharSequence;II)Landroid/text/SpannableStringBuilder;"
          n
          n
          t%
          0
          (dex-invoke-interface t% "Ljava/lang/CharSequence;" "length" "()I"))))))
(defjava "Landroid/text/SpannableStringBuilder;" "append"
  "(Ljava/lang/CharSequence;Ljava/lang/Object;I)Landroid/text/SpannableStringBuilder;"
  :ret :jobject
  :args ((t% :jobject) (what :jobject) (flags :jint))
  :access (:public)
  (block method
    (let
      ((start (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "length" "()I")))
      (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "append"
        "(Ljava/lang/CharSequence;)Landroid/text/SpannableStringBuilder;"
        t%)
      (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "setSpan" "(Ljava/lang/Object;III)V"
        what
        start
        (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "length" "()I")
        flags)
      (return-from method this))))
(defjava "Landroid/text/SpannableStringBuilder;" "append"
  "(Ljava/lang/CharSequence;II)Landroid/text/SpannableStringBuilder;"
  :ret :jobject
  :args ((t% :jobject) (start :jint) (end :jint))
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "length" "()I")))
      (return-from method
        (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "replace"
          "(IILjava/lang/CharSequence;II)Landroid/text/SpannableStringBuilder;"
          n
          n
          t%
          start
          end)))))
(defjava "Landroid/text/SpannableStringBuilder;" "append" "(C)Landroid/text/SpannableStringBuilder;" :ret
  :jobject :args
  ((t% :jchar))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "append"
        "(Ljava/lang/CharSequence;)Landroid/text/SpannableStringBuilder;"
        (dex-invoke-static "Ljava/lang/String;" "valueOf" "(C)Ljava/lang/String;" t%)))))
(defjava "Landroid/text/SpannableStringBuilder;" "clear" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "replace"
      "(IILjava/lang/CharSequence;II)Landroid/text/SpannableStringBuilder;"
      0
      (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "length" "()I")
      (dex-const-string "")
      0
      0)))
(defjava "Landroid/text/SpannableStringBuilder;" "clearSpans" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;"
      (let
        ((%new-1 (dex-new-instance "Landroid/text/SpanSet;")))
        (dex-invoke-direct %new-1 "Landroid/text/SpanSet;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/text/SpannableStringBuilder;" "setFilters" "([Landroid/text/InputFilter;)V" :ret :void :args
  ((filters :jarray))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/text/SpannableStringBuilder;" "filters" "[Landroid/text/InputFilter;"
      filters)))
(defjava "Landroid/text/SpannableStringBuilder;" "getFilters" "()[Landroid/text/InputFilter;" :ret :jarray
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "filters" "[Landroid/text/InputFilter;"))))
(defjava "Landroid/text/SpannableStringBuilder;" "setSpan" "(Ljava/lang/Object;III)V" :ret :void :args
  ((what :jobject) (start :jint) (end :jint) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;")
      "Landroid/text/SpanSet;"
      "set"
      "(Ljava/lang/Object;IIII)V"
      what
      start
      end
      flags
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "text" "Ljava/lang/StringBuilder;")
        "Ljava/lang/StringBuilder;"
        "length"
        "()I"))))
(defjava "Landroid/text/SpannableStringBuilder;" "removeSpan" "(Ljava/lang/Object;)V" :ret :void :args
  ((what :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;")
      "Landroid/text/SpanSet;"
      "remove"
      "(Ljava/lang/Object;)V"
      what)))
(defjava "Landroid/text/SpannableStringBuilder;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" :ret
  :jarray :args
  ((start :jint) (end :jint) (type :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "get"
        "(IILjava/lang/Class;)[Ljava/lang/Object;"
        start
        end
        type))))
(defjava "Landroid/text/SpannableStringBuilder;" "getSpans" "(IILjava/lang/Class;Z)[Ljava/lang/Object;" :ret
  :jarray :args
  ((start :jint) (end :jint) (type :jclass) (sort-by-insertion-order :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "get"
        "(IILjava/lang/Class;)[Ljava/lang/Object;"
        start
        end
        type))))
(defjava "Landroid/text/SpannableStringBuilder;" "getSpanStart" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "start"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/SpannableStringBuilder;" "getSpanEnd" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "end"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/SpannableStringBuilder;" "getSpanFlags" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "flags"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/SpannableStringBuilder;" "nextSpanTransition" "(IILjava/lang/Class;)I" :ret :jint :args
  ((start :jint) (limit :jint) (type :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannableStringBuilder;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "nextTransition"
        "(IILjava/lang/Class;)I"
        start
        limit
        type))))
(defjava "Landroid/text/SpannableStringBuilder;" "getTextWatcherDepth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/text/SpannableStringBuilder;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spanned;"))
                (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-invoke-interface s "Landroid/text/Spanned;" "toString" "()Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "toString"
                  "()Ljava/lang/String;")))))))))
(defjava "Landroid/text/SpannableStringBuilder;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/text/SpannableStringBuilder;" "toString" "()Ljava/lang/String;")
        "Ljava/lang/String;"
        "hashCode"
        "()I"))))
(defjava-class "Landroid/text/Spanned;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/CharSequence;")
  :access (:public :abstract :interface)
  :source "android/text/Spanned.java")
(defjava-field "Landroid/text/Spanned;" "SPAN_POINT_MARK_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 51)
(defjava-field "Landroid/text/Spanned;" "SPAN_MARK_MARK" "I" :type :jint :access
  (:public :static :final)
  :value 17)
(defjava-field "Landroid/text/Spanned;" "SPAN_MARK_POINT" "I" :type :jint :access
  (:public :static :final)
  :value 18)
(defjava-field "Landroid/text/Spanned;" "SPAN_POINT_MARK" "I" :type :jint :access
  (:public :static :final)
  :value 33)
(defjava-field "Landroid/text/Spanned;" "SPAN_POINT_POINT" "I" :type :jint :access
  (:public :static :final)
  :value 34)
(defjava-field "Landroid/text/Spanned;" "SPAN_PARAGRAPH" "I" :type :jint :access
  (:public :static :final)
  :value 51)
(defjava-field "Landroid/text/Spanned;" "SPAN_INCLUSIVE_EXCLUSIVE" "I" :type :jint :access
  (:public :static :final)
  :value 17)
(defjava-field "Landroid/text/Spanned;" "SPAN_INCLUSIVE_INCLUSIVE" "I" :type :jint :access
  (:public :static :final)
  :value 18)
(defjava-field "Landroid/text/Spanned;" "SPAN_EXCLUSIVE_EXCLUSIVE" "I" :type :jint :access
  (:public :static :final)
  :value 33)
(defjava-field "Landroid/text/Spanned;" "SPAN_EXCLUSIVE_INCLUSIVE" "I" :type :jint :access
  (:public :static :final)
  :value 34)
(defjava-field "Landroid/text/Spanned;" "SPAN_COMPOSING" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/text/Spanned;" "SPAN_INTERMEDIATE" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/text/Spanned;" "SPAN_USER_SHIFT" "I" :type :jint :access
  (:public :static :final)
  :value 24)
(defjava-field "Landroid/text/Spanned;" "SPAN_USER" "I" :type :jint :access
  (:public :static :final)
  :value -16777216)
(defjava-field "Landroid/text/Spanned;" "SPAN_PRIORITY_SHIFT" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/text/Spanned;" "SPAN_PRIORITY" "I" :type :jint :access
  (:public :static :final)
  :value 16711680)
(defjava "Landroid/text/Spanned;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" :ret :jarray :args
  ((start :jint) (end :jint) (type :jclass))
  :access (:public :abstract))
(defjava "Landroid/text/Spanned;" "getSpanStart" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/Spanned;" "getSpanEnd" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/Spanned;" "getSpanFlags" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/Spanned;" "nextSpanTransition" "(IILjava/lang/Class;)I" :ret :jint :args
  ((start :jint) (limit :jint) (type :jclass))
  :access (:public :abstract))
(defjava-class "Landroid/text/SpannedString;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/Spanned;" "Landroid/text/GetChars;")
  :access (:public :final)
  :source "android/text/SpannedString.java")
(defjava-field "Landroid/text/SpannedString;" "text" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/text/SpannedString;" "spans" "Landroid/text/SpanSet;" :type :jobject :access
  (:private :final))
(defjava "Landroid/text/SpannedString;" "<init>" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((source :jobject))
  :access (:public :constructor)
  (let
    ((s 0))
    (block method
      (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
      (dex-iput-object this "Landroid/text/SpannedString;" "text" "Ljava/lang/String;"
        (dex-invoke-interface source "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;"))
      (dex-iput-object this "Landroid/text/SpannedString;" "spans" "Landroid/text/SpanSet;"
        (let
          ((%new-1 (dex-new-instance "Landroid/text/SpanSet;")))
          (dex-invoke-direct %new-1 "Landroid/text/SpanSet;" "<init>" "()V")
          %new-1))
      (when
        (let
          ((%object-2 source))
          (and
            (dex-if-nez (dex-instance-of %object-2 "Landroid/text/Spanned;"))
            (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-2)) t)))
        (dex-invoke-static "Landroid/text/SpannedString;" "copySpans"
          "(Landroid/text/Spanned;IILandroid/text/SpanSet;I)V"
          s
          0
          (dex-invoke-interface source "Ljava/lang/CharSequence;" "length" "()I")
          (dex-iget-object this "Landroid/text/SpannedString;" "spans" "Landroid/text/SpanSet;")
          0)))))
(defjava "Landroid/text/SpannedString;" "copySpans" "(Landroid/text/Spanned;IILandroid/text/SpanSet;I)V" :ret
  :void :args
  ((s :jobject) (start :jint) (end :jint) (into :jobject) (offset :jint))
  :access (:static)
  (block method
    (let
      ((%array-4 (dex-invoke-interface s "Landroid/text/Spanned;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" start end (dex-const-class "Ljava/lang/Object;")))
        (%i-5 0)
        (o 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-1))
          (setq o (dex-aget-object %array-4 %i-5))
          (block continue-2
            (progn
              (when (dex-if-nez (dex-instance-of o "Landroid/text/NoCopySpan;")) (return-from continue-2))
              (let
                ((st (dex-add-int (dex-sub-int (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" (dex-invoke-interface s "Landroid/text/Spanned;" "getSpanStart" "(Ljava/lang/Object;)I" o) start) start) offset)))
                (let
                  ((en (dex-add-int (dex-sub-int (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" (dex-invoke-interface s "Landroid/text/Spanned;" "getSpanEnd" "(Ljava/lang/Object;)I" o) end) start) offset)))
                  (dex-invoke-virtual
                    (dex-iget-object into "Landroid/text/SpanSet;" "spans" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "add"
                    "(Ljava/lang/Object;)Z"
                    o)
                  (dex-invoke-virtual
                    (dex-iget-object into "Landroid/text/SpanSet;" "ranges" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "add"
                    "(Ljava/lang/Object;)Z"
                    (let
                      ((%array-3 (dex-new-array "[I" 3)))
                      (dex-aput %array-3 0 st)
                      (dex-aput %array-3 1 en)
                      (dex-aput %array-3 2
                        (dex-invoke-interface s "Landroid/text/Spanned;" "getSpanFlags" "(Ljava/lang/Object;)I"
                          o))
                      %array-3))))))
          (setq %i-5 (dex-add-int %i-5 1)))))))
(defjava "Landroid/text/SpannedString;" "valueOf" "(Ljava/lang/CharSequence;)Landroid/text/SpannedString;" :ret
  :jobject :args
  ((source :jobject))
  :access (:public :static)
  (let
    ((s 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 source))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/text/SpannedString;"))
              (progn (setq s (dex-check-cast "Landroid/text/SpannedString;" %object-1)) t)))
          s
          (let
            ((%new-2 (dex-new-instance "Landroid/text/SpannedString;")))
            (dex-invoke-direct %new-2 "Landroid/text/SpannedString;" "<init>" "(Ljava/lang/CharSequence;)V"
              source)
            %new-2))))))
(defjava "Landroid/text/SpannedString;" "length" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannedString;" "text" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "length"
        "()I"))))
(defjava "Landroid/text/SpannedString;" "charAt" "(I)C" :ret :jchar :args
  ((i :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannedString;" "text" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "charAt"
        "(I)C"
        i))))
(defjava "Landroid/text/SpannedString;" "subSequence" "(II)Ljava/lang/CharSequence;" :ret :jobject :args
  ((start :jint) (end :jint))
  :access (:public)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Landroid/text/SpannableStringBuilder;"))) (dex-invoke-direct %new-1 "Landroid/text/SpannableStringBuilder;" "<init>" "(Ljava/lang/CharSequence;II)V" this start end) %new-1)))
      (return-from method
        (let
          ((%new-2 (dex-new-instance "Landroid/text/SpannedString;")))
          (dex-invoke-direct %new-2 "Landroid/text/SpannedString;" "<init>" "(Ljava/lang/CharSequence;)V" b)
          %new-2)))))
(defjava "Landroid/text/SpannedString;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/text/SpannedString;" "text" "Ljava/lang/String;"))))
(defjava "Landroid/text/SpannedString;" "getChars" "(II[CI)V" :ret :void :args
  ((start :jint) (end :jint) (dest :jarray) (off :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/SpannedString;" "text" "Ljava/lang/String;")
      "Ljava/lang/String;"
      "getChars"
      "(II[CI)V"
      start
      end
      dest
      off)))
(defjava "Landroid/text/SpannedString;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" :ret :jarray
  :args ((start :jint) (end :jint) (type :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannedString;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "get"
        "(IILjava/lang/Class;)[Ljava/lang/Object;"
        start
        end
        type))))
(defjava "Landroid/text/SpannedString;" "getSpanStart" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannedString;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "start"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/SpannedString;" "getSpanEnd" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannedString;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "end"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/SpannedString;" "getSpanFlags" "(Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannedString;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "flags"
        "(Ljava/lang/Object;)I"
        tag))))
(defjava "Landroid/text/SpannedString;" "nextSpanTransition" "(IILjava/lang/Class;)I" :ret :jint :args
  ((start :jint) (limit :jint) (type :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannedString;" "spans" "Landroid/text/SpanSet;")
        "Landroid/text/SpanSet;"
        "nextTransition"
        "(IILjava/lang/Class;)I"
        start
        limit
        type))))
(defjava "Landroid/text/SpannedString;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spanned;"))
                (progn (setq s (dex-check-cast "Landroid/text/Spanned;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-invoke-interface s "Landroid/text/Spanned;" "toString" "()Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object this "Landroid/text/SpannedString;" "text" "Ljava/lang/String;")))))))))
(defjava "Landroid/text/SpannedString;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/SpannedString;" "text" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "hashCode"
        "()I"))))
(defjava-class "Landroid/text/StaticLayout;" :super "Landroid/text/Layout;" :access
  (:public)
  :source "android/text/StaticLayout.java")
(defjava "Landroid/text/StaticLayout;" "<init>"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFZ)V"
  :ret :void
  :args ((source :jobject)
          (paint :jobject)
          (width :jint)
          (align :jobject)
          (spacingmult :jfloat)
          (spacingadd :jfloat)
          (includepad :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/StaticLayout;" "<init>"
      "(Ljava/lang/CharSequence;IILandroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFZ)V"
      source
      0
      (dex-invoke-interface source "Ljava/lang/CharSequence;" "length" "()I")
      paint
      width
      align
      spacingmult
      spacingadd
      includepad)))
(defjava "Landroid/text/StaticLayout;" "<init>"
  "(Ljava/lang/CharSequence;IILandroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFZ)V"
  :ret :void
  :args ((source :jobject)
          (bufstart :jint)
          (bufend :jint)
          (paint :jobject)
          (outerwidth :jint)
          (align :jobject)
          (spacingmult :jfloat)
          (spacingadd :jfloat)
          (includepad :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/StaticLayout;" "<init>"
      "(Ljava/lang/CharSequence;IILandroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFZLandroid/text/TextUtils$TruncateAt;I)V"
      source
      bufstart
      bufend
      paint
      outerwidth
      align
      spacingmult
      spacingadd
      includepad
      0
      0)))
(defjava "Landroid/text/StaticLayout;" "<init>"
  "(Ljava/lang/CharSequence;IILandroid/text/TextPaint;ILandroid/text/Layout$Alignment;FFZLandroid/text/TextUtils$TruncateAt;I)V"
  :ret :void
  :args ((source :jobject)
          (bufstart :jint)
          (bufend :jint)
          (paint :jobject)
          (outerwidth :jint)
          (align :jobject)
          (spacingmult :jfloat)
          (spacingadd :jfloat)
          (includepad :jboolean)
          (ellipsize :jobject)
          (ellipsized-width :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/Layout;" "<init>"
      "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FF)V"
      source
      paint
      outerwidth
      align
      spacingmult
      spacingadd)
    (dex-invoke-virtual this "Landroid/text/StaticLayout;" "generate"
      "(IIILandroid/text/TextUtils$TruncateAt;IZ[I[I)V"
      bufstart
      bufend
      (if (dex-if-nez ellipsize) 1 0)
      ellipsize
      ellipsized-width
      includepad
      0
      0)))
(defjava "Landroid/text/StaticLayout;" "<init>" "(Landroid/text/StaticLayout$Builder;)V" :ret :void :args
  ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/Layout;" "<init>"
      "(Ljava/lang/CharSequence;Landroid/text/TextPaint;ILandroid/text/Layout$Alignment;FF)V"
      (dex-iget-object b "Landroid/text/StaticLayout$Builder;" "text" "Ljava/lang/CharSequence;")
      (dex-iget-object b "Landroid/text/StaticLayout$Builder;" "paint" "Landroid/text/TextPaint;")
      (dex-iget b "Landroid/text/StaticLayout$Builder;" "width" "I")
      (dex-iget-object b "Landroid/text/StaticLayout$Builder;" "alignment" "Landroid/text/Layout$Alignment;")
      (dex-iget b "Landroid/text/StaticLayout$Builder;" "spacingMult" "F")
      (dex-iget b "Landroid/text/StaticLayout$Builder;" "spacingAdd" "F"))
    (dex-invoke-virtual this "Landroid/text/StaticLayout;" "generate"
      "(IIILandroid/text/TextUtils$TruncateAt;IZ[I[I)V"
      (dex-iget b "Landroid/text/StaticLayout$Builder;" "start" "I")
      (dex-iget b "Landroid/text/StaticLayout$Builder;" "end" "I")
      (dex-iget b "Landroid/text/StaticLayout$Builder;" "maxLines" "I")
      (dex-iget-object b "Landroid/text/StaticLayout$Builder;" "ellipsize"
        "Landroid/text/TextUtils$TruncateAt;")
      (dex-iget b "Landroid/text/StaticLayout$Builder;" "ellipsizedWidth" "I")
      (dex-iget-boolean b "Landroid/text/StaticLayout$Builder;" "includePad" "Z")
      (dex-iget-object b "Landroid/text/StaticLayout$Builder;" "leftIndents" "[I")
      (dex-iget-object b "Landroid/text/StaticLayout$Builder;" "rightIndents" "[I"))))
(defjava-class "Landroid/text/StaticLayout$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/text/StaticLayout.java"
  :outer "Landroid/text/StaticLayout;")
(defjava-field "Landroid/text/StaticLayout$Builder;" "text" "Ljava/lang/CharSequence;" :type :jobject)
(defjava-field "Landroid/text/StaticLayout$Builder;" "start" "I" :type :jint)
(defjava-field "Landroid/text/StaticLayout$Builder;" "end" "I" :type :jint)
(defjava-field "Landroid/text/StaticLayout$Builder;" "width" "I" :type :jint)
(defjava-field "Landroid/text/StaticLayout$Builder;" "maxLines" "I" :type :jint)
(defjava-field "Landroid/text/StaticLayout$Builder;" "ellipsizedWidth" "I" :type :jint)
(defjava-field "Landroid/text/StaticLayout$Builder;" "paint" "Landroid/text/TextPaint;" :type :jobject)
(defjava-field "Landroid/text/StaticLayout$Builder;" "alignment" "Landroid/text/Layout$Alignment;" :type
  :jobject)
(defjava-field "Landroid/text/StaticLayout$Builder;" "spacingMult" "F" :type :jfloat)
(defjava-field "Landroid/text/StaticLayout$Builder;" "spacingAdd" "F" :type :jfloat)
(defjava-field "Landroid/text/StaticLayout$Builder;" "includePad" "Z" :type :jboolean)
(defjava-field "Landroid/text/StaticLayout$Builder;" "ellipsize" "Landroid/text/TextUtils$TruncateAt;" :type
  :jobject)
(defjava-field "Landroid/text/StaticLayout$Builder;" "leftIndents" "[I" :type :jarray)
(defjava-field "Landroid/text/StaticLayout$Builder;" "rightIndents" "[I" :type :jarray)
(defjava "Landroid/text/StaticLayout$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/text/StaticLayout$Builder;" "maxLines" "I"
      (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I"))
    (dex-iput-object this "Landroid/text/StaticLayout$Builder;" "alignment" "Landroid/text/Layout$Alignment;"
      (dex-sget-object "Landroid/text/Layout$Alignment;" "ALIGN_NORMAL" "Landroid/text/Layout$Alignment;"))
    (dex-iput this "Landroid/text/StaticLayout$Builder;" "spacingMult" "F" (dex-int-to-float 1))
    (dex-iput-boolean this "Landroid/text/StaticLayout$Builder;" "includePad" "Z" 1)))
(defjava "Landroid/text/StaticLayout$Builder;" "obtain"
  "(Ljava/lang/CharSequence;IILandroid/text/TextPaint;I)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((source :jobject) (start :jint) (end :jint) (paint :jobject) (width :jint))
  :access (:public :static)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Landroid/text/StaticLayout$Builder;"))) (dex-invoke-direct %new-1 "Landroid/text/StaticLayout$Builder;" "<init>" "()V") %new-1)))
      (dex-iput-object b "Landroid/text/StaticLayout$Builder;" "text" "Ljava/lang/CharSequence;" source)
      (dex-iput b "Landroid/text/StaticLayout$Builder;" "start" "I" start)
      (dex-iput b "Landroid/text/StaticLayout$Builder;" "end" "I" end)
      (dex-iput-object b "Landroid/text/StaticLayout$Builder;" "paint" "Landroid/text/TextPaint;" paint)
      (dex-iput b "Landroid/text/StaticLayout$Builder;" "width" "I" width)
      (dex-iput b "Landroid/text/StaticLayout$Builder;" "ellipsizedWidth" "I" width)
      (return-from method b))))
(defjava "Landroid/text/StaticLayout$Builder;" "setText"
  "(Ljava/lang/CharSequence;)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((source :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/StaticLayout$Builder;" "setText"
        "(Ljava/lang/CharSequence;II)Landroid/text/StaticLayout$Builder;"
        source
        0
        (dex-invoke-interface source "Ljava/lang/CharSequence;" "length" "()I")))))
(defjava "Landroid/text/StaticLayout$Builder;" "setText"
  "(Ljava/lang/CharSequence;II)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((source :jobject) (start :jint) (end :jint))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/text/StaticLayout$Builder;" "text" "Ljava/lang/CharSequence;" source)
    (dex-iput this "Landroid/text/StaticLayout$Builder;" "start" "I" start)
    (dex-iput this "Landroid/text/StaticLayout$Builder;" "end" "I" end)
    (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setPaint"
  "(Landroid/text/TextPaint;)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((paint :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/text/StaticLayout$Builder;" "paint" "Landroid/text/TextPaint;" paint)
    (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setWidth" "(I)Landroid/text/StaticLayout$Builder;" :ret
  :jobject :args
  ((width :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/text/StaticLayout$Builder;" "width" "I" width)
    (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setAlignment"
  "(Landroid/text/Layout$Alignment;)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((alignment :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/text/StaticLayout$Builder;" "alignment" "Landroid/text/Layout$Alignment;"
      alignment)
    (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setTextDirection"
  "(Landroid/text/TextDirectionHeuristic;)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((text-dir :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setLineSpacing" "(FF)Landroid/text/StaticLayout$Builder;" :ret
  :jobject :args
  ((spacing-add :jfloat) (spacing-mult :jfloat))
  :access (:public)
  (block method
    (dex-iput this "Landroid/text/StaticLayout$Builder;" "spacingAdd" "F" spacing-add)
    (dex-iput this "Landroid/text/StaticLayout$Builder;" "spacingMult" "F" spacing-mult)
    (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setIncludePad" "(Z)Landroid/text/StaticLayout$Builder;" :ret
  :jobject :args
  ((include-pad :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/text/StaticLayout$Builder;" "includePad" "Z" include-pad)
    (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setUseLineSpacingFromFallbacks"
  "(Z)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((use-line-spacing-from-fallbacks :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setEllipsizedWidth" "(I)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((ellipsized-width :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/text/StaticLayout$Builder;" "ellipsizedWidth" "I" ellipsized-width)
    (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setEllipsize"
  "(Landroid/text/TextUtils$TruncateAt;)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((ellipsize :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/text/StaticLayout$Builder;" "ellipsize"
      "Landroid/text/TextUtils$TruncateAt;"
      ellipsize)
    (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setMaxLines" "(I)Landroid/text/StaticLayout$Builder;" :ret
  :jobject :args
  ((max-lines :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/text/StaticLayout$Builder;" "maxLines" "I" max-lines)
    (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setBreakStrategy" "(I)Landroid/text/StaticLayout$Builder;" :ret
  :jobject :args
  ((break-strategy :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setHyphenationFrequency"
  "(I)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((hyphenation-frequency :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setIndents" "([I[I)Landroid/text/StaticLayout$Builder;" :ret
  :jobject :args
  ((left-indents :jarray) (right-indents :jarray))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/text/StaticLayout$Builder;" "leftIndents" "[I" left-indents)
    (dex-iput-object this "Landroid/text/StaticLayout$Builder;" "rightIndents" "[I" right-indents)
    (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setJustificationMode" "(I)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((justification-mode :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setLineBreakConfig"
  "(Landroid/graphics/text/LineBreakConfig;)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((line-break-config :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setUseBoundsForWidth" "(Z)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((use-bounds-for-width :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setShiftDrawingOffsetForStartOverhang"
  "(Z)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((shift :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "setMinimumFontMetrics"
  "(Landroid/graphics/Paint$FontMetrics;)Landroid/text/StaticLayout$Builder;"
  :ret :jobject
  :args ((minimum-font-metrics :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/text/StaticLayout$Builder;" "build" "()Landroid/text/StaticLayout;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/text/StaticLayout;")))
        (dex-invoke-direct %new-1 "Landroid/text/StaticLayout;" "<init>"
          "(Landroid/text/StaticLayout$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/text/TextDirectionHeuristic;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/text/TextDirectionHeuristic.java")
(defjava "Landroid/text/TextDirectionHeuristic;" "isRtl" "([CII)Z" :ret :jboolean :args
  ((array :jarray) (start :jint) (count :jint))
  :access (:public :abstract))
(defjava "Landroid/text/TextDirectionHeuristic;" "isRtl" "(Ljava/lang/CharSequence;II)Z" :ret :jboolean :args
  ((cs :jobject) (start :jint) (count :jint))
  :access (:public :abstract))
(defjava-class "Landroid/text/TextDirectionHeuristics;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/text/TextDirectionHeuristics.java")
(defjava-field "Landroid/text/TextDirectionHeuristics;" "LTR" "Landroid/text/TextDirectionHeuristic;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Landroid/text/TextDirectionHeuristics;" "RTL" "Landroid/text/TextDirectionHeuristic;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Landroid/text/TextDirectionHeuristics;" "FIRSTSTRONG_LTR"
  "Landroid/text/TextDirectionHeuristic;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/text/TextDirectionHeuristics;" "FIRSTSTRONG_RTL"
  "Landroid/text/TextDirectionHeuristic;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/text/TextDirectionHeuristics;" "ANYRTL_LTR" "Landroid/text/TextDirectionHeuristic;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/text/TextDirectionHeuristics;" "LOCALE" "Landroid/text/TextDirectionHeuristic;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/text/TextDirectionHeuristics;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/TextDirectionHeuristics;" "rtl" "(C)Z" :ret :jboolean :args
  ((c :jchar))
  :access (:private :static)
  (block method
    (let
      ((d (dex-invoke-static "Ljava/lang/Character;" "getDirectionality" "(C)B" c)))
      (return-from method
        (b2i
          (or
            (dex-if-eq d (dex-sget-byte "Ljava/lang/Character;" "DIRECTIONALITY_RIGHT_TO_LEFT" "B"))
            (dex-if-eq d (dex-sget-byte "Ljava/lang/Character;" "DIRECTIONALITY_RIGHT_TO_LEFT_ARABIC" "B"))))))))
(defjava "Landroid/text/TextDirectionHeuristics;" "ltr" "(C)Z" :ret :jboolean :args
  ((c :jchar))
  :access (:private :static)
  (block method
    (return-from method
      (b2i
        (dex-if-eq
          (dex-invoke-static "Ljava/lang/Character;" "getDirectionality" "(C)B" c)
          (dex-sget-byte "Ljava/lang/Character;" "DIRECTIONALITY_LEFT_TO_RIGHT" "B"))))))
(defjava "Landroid/text/TextDirectionHeuristics;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/TextDirectionHeuristics;" "LTR" "Landroid/text/TextDirectionHeuristic;"
      (let
        ((%new-1 (dex-new-instance "Landroid/text/TextDirectionHeuristics$Heuristic;")))
        (dex-invoke-direct %new-1 "Landroid/text/TextDirectionHeuristics$Heuristic;" "<init>" "(IZ)V" 0 0)
        %new-1))
    (dex-sput-object "Landroid/text/TextDirectionHeuristics;" "RTL" "Landroid/text/TextDirectionHeuristic;"
      (let
        ((%new-2 (dex-new-instance "Landroid/text/TextDirectionHeuristics$Heuristic;")))
        (dex-invoke-direct %new-2 "Landroid/text/TextDirectionHeuristics$Heuristic;" "<init>" "(IZ)V" 1 1)
        %new-2))
    (dex-sput-object "Landroid/text/TextDirectionHeuristics;" "FIRSTSTRONG_LTR"
      "Landroid/text/TextDirectionHeuristic;"
      (let
        ((%new-3 (dex-new-instance "Landroid/text/TextDirectionHeuristics$Heuristic;")))
        (dex-invoke-direct %new-3 "Landroid/text/TextDirectionHeuristics$Heuristic;" "<init>" "(IZ)V" 3 0)
        %new-3))
    (dex-sput-object "Landroid/text/TextDirectionHeuristics;" "FIRSTSTRONG_RTL"
      "Landroid/text/TextDirectionHeuristic;"
      (let
        ((%new-4 (dex-new-instance "Landroid/text/TextDirectionHeuristics$Heuristic;")))
        (dex-invoke-direct %new-4 "Landroid/text/TextDirectionHeuristics$Heuristic;" "<init>" "(IZ)V" 3 1)
        %new-4))
    (dex-sput-object "Landroid/text/TextDirectionHeuristics;" "ANYRTL_LTR"
      "Landroid/text/TextDirectionHeuristic;"
      (let
        ((%new-5 (dex-new-instance "Landroid/text/TextDirectionHeuristics$Heuristic;")))
        (dex-invoke-direct %new-5 "Landroid/text/TextDirectionHeuristics$Heuristic;" "<init>" "(IZ)V" 2 0)
        %new-5))
    (dex-sput-object "Landroid/text/TextDirectionHeuristics;" "LOCALE" "Landroid/text/TextDirectionHeuristic;"
      (dex-sget-object "Landroid/text/TextDirectionHeuristics;" "FIRSTSTRONG_LTR"
        "Landroid/text/TextDirectionHeuristic;"))))
(defjava-class "Landroid/text/TextDirectionHeuristics$Heuristic;" :super "Ljava/lang/Record;" :interfaces
  ("Landroid/text/TextDirectionHeuristic;")
  :access (:private :static :final)
  :source "android/text/TextDirectionHeuristics.java"
  :outer "Landroid/text/TextDirectionHeuristics;")
(defjava-field "Landroid/text/TextDirectionHeuristics$Heuristic;" "kind" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/text/TextDirectionHeuristics$Heuristic;" "fallback" "Z" :type :jboolean :access
  (:private :final))
(defjava "Landroid/text/TextDirectionHeuristics$Heuristic;" "<init>" "(IZ)V" :ret :void :args
  ((kind :jint) (fallback :jboolean))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Record;" "<init>" "()V")))
(defjava "Landroid/text/TextDirectionHeuristics$Heuristic;" "isRtl" "([CII)Z" :ret :jboolean :args
  ((array :jarray) (start :jint) (count :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/text/TextDirectionHeuristics$Heuristic;" "isRtl"
        "(Ljava/lang/CharSequence;II)Z"
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/String;")))
          (dex-invoke-direct %new-1 "Ljava/lang/String;" "<init>" "([CII)V" array start count)
          %new-1)
        0
        count))))
(defjava "Landroid/text/TextDirectionHeuristics$Heuristic;" "isRtl" "(Ljava/lang/CharSequence;II)Z" :ret
  :jboolean :args
  ((cs :jobject) (start :jint) (count :jint))
  :access (:public)
  (block method
    (block break-1
      (let
        ((%switch-2 (dex-iget this "Landroid/text/TextDirectionHeuristics$Heuristic;" "kind" "I")))
        (tagbody
          (dex-sparse-switch %switch-2 ((0) case-3) ((1) case-4) ((2) case-5) (:default case-9))
          case-3
          (return-from method 0)
          case-4
          (return-from method 1)
          case-5
          (let*
            ((i start))
            (block break-6
              (loop
                (unless (dex-if-lt i (dex-add-int start count)) (return-from break-6))
                (block continue-7
                  (when
                    (dex-if-nez
                      (dex-invoke-static "Landroid/text/TextDirectionHeuristics;" "rtl" "(C)Z"
                        (dex-invoke-interface cs "Ljava/lang/CharSequence;" "charAt" "(I)C" i)))
                    (return-from method 1)))
                (setq i (dex-add-int i 1)))))
          (return-from method
            (dex-iget-boolean this "Landroid/text/TextDirectionHeuristics$Heuristic;" "fallback" "Z"))
          case-9
          (let*
            ((i-2 start))
            (block break-10
              (loop
                (unless (dex-if-lt i-2 (dex-add-int start count)) (return-from break-10))
                (block continue-11
                  (let
                    ((c (dex-invoke-interface cs "Ljava/lang/CharSequence;" "charAt" "(I)C" i-2)))
                    (when
                      (dex-if-nez (dex-invoke-static "Landroid/text/TextDirectionHeuristics;" "rtl" "(C)Z" c))
                      (return-from method 1))
                    (when
                      (dex-if-nez (dex-invoke-static "Landroid/text/TextDirectionHeuristics;" "ltr" "(C)Z" c))
                      (return-from method 0))))
                (setq i-2 (dex-add-int i-2 1)))))
          (return-from method
            (dex-iget-boolean this "Landroid/text/TextDirectionHeuristics$Heuristic;" "fallback" "Z")))))))
(defjava-class "Landroid/text/TextPaint;" :super "Landroid/graphics/Paint;" :access
  (:public)
  :source "android/text/TextPaint.java")
(defjava-field "Landroid/text/TextPaint;" "bgColor" "I" :type :jint :access (:public))
(defjava-field "Landroid/text/TextPaint;" "baselineShift" "I" :type :jint :access (:public))
(defjava-field "Landroid/text/TextPaint;" "linkColor" "I" :type :jint :access (:public))
(defjava-field "Landroid/text/TextPaint;" "drawableState" "[I" :type :jarray :access (:public))
(defjava-field "Landroid/text/TextPaint;" "density" "F" :type :jfloat :access (:public))
(defjava-field "Landroid/text/TextPaint;" "underlineColor" "I" :type :jint :access (:public))
(defjava-field "Landroid/text/TextPaint;" "underlineThickness" "F" :type :jfloat :access (:public))
(defjava "Landroid/text/TextPaint;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/graphics/Paint;" "<init>" "()V")
    (dex-iput this "Landroid/text/TextPaint;" "density" "F" (dex-const-float #x3F800000))))
(defjava "Landroid/text/TextPaint;" "<init>" "(I)V" :ret :void :args
  ((flags :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/graphics/Paint;" "<init>" "(I)V" flags)
    (dex-iput this "Landroid/text/TextPaint;" "density" "F" (dex-const-float #x3F800000))))
(defjava "Landroid/text/TextPaint;" "<init>" "(Landroid/graphics/Paint;)V" :ret :void :args
  ((p :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/graphics/Paint;" "<init>" "(Landroid/graphics/Paint;)V" p)
    (dex-iput this "Landroid/text/TextPaint;" "density" "F" (dex-const-float #x3F800000))))
(defjava "Landroid/text/TextPaint;" "set" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((tp :jobject))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/graphics/Paint;" "set" "(Landroid/graphics/Paint;)V" tp)
    (dex-iput this "Landroid/text/TextPaint;" "bgColor" "I"
      (dex-iget tp "Landroid/text/TextPaint;" "bgColor" "I"))
    (dex-iput this "Landroid/text/TextPaint;" "baselineShift" "I"
      (dex-iget tp "Landroid/text/TextPaint;" "baselineShift" "I"))
    (dex-iput this "Landroid/text/TextPaint;" "linkColor" "I"
      (dex-iget tp "Landroid/text/TextPaint;" "linkColor" "I"))
    (dex-iput-object this "Landroid/text/TextPaint;" "drawableState" "[I"
      (dex-iget-object tp "Landroid/text/TextPaint;" "drawableState" "[I"))
    (dex-iput this "Landroid/text/TextPaint;" "density" "F"
      (dex-iget tp "Landroid/text/TextPaint;" "density" "F"))
    (dex-iput this "Landroid/text/TextPaint;" "underlineColor" "I"
      (dex-iget tp "Landroid/text/TextPaint;" "underlineColor" "I"))
    (dex-iput this "Landroid/text/TextPaint;" "underlineThickness" "F"
      (dex-iget tp "Landroid/text/TextPaint;" "underlineThickness" "F"))))
(defjava "Landroid/text/TextPaint;" "setUnderlineText" "(IF)V" :ret :void :args
  ((color :jint) (thickness :jfloat))
  :access (:public)
  (block method
    (dex-iput this "Landroid/text/TextPaint;" "underlineColor" "I" color)
    (dex-iput this "Landroid/text/TextPaint;" "underlineThickness" "F" thickness)))
(defjava-class "Landroid/text/TextUtils;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/text/TextUtils.java")
(defjava-field "Landroid/text/TextUtils;" "CAP_MODE_CHARACTERS" "I" :type :jint :access
  (:public :static :final)
  :value 4096)
(defjava-field "Landroid/text/TextUtils;" "CAP_MODE_WORDS" "I" :type :jint :access
  (:public :static :final)
  :value 8192)
(defjava-field "Landroid/text/TextUtils;" "CAP_MODE_SENTENCES" "I" :type :jint :access
  (:public :static :final)
  :value 16384)
(defjava-field "Landroid/text/TextUtils;" "SAFE_STRING_FLAG_TRIM" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/TextUtils;" "SAFE_STRING_FLAG_SINGLE_LINE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/text/TextUtils;" "SAFE_STRING_FLAG_FIRST_LINE" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/text/TextUtils;" "CHAR_SEQUENCE_CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/text/TextUtils;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/TextUtils;" "isEmpty" "(Ljava/lang/CharSequence;)Z" :ret :jboolean :args
  ((s :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (or (dex-if-eqz s) (dex-if-eqz (dex-invoke-interface s "Ljava/lang/CharSequence;" "length" "()I")))))))
(defjava "Landroid/text/TextUtils;" "isGraphic" "(Ljava/lang/CharSequence;)Z" :ret :jboolean :args
  ((s :jobject))
  :access (:public :static)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-invoke-interface s "Ljava/lang/CharSequence;" "length" "()I"))
            (return-from break-1))
          (block continue-2
            (when
              (and
                (not
                  (dex-if-nez
                    (dex-invoke-static "Ljava/lang/Character;" "isWhitespace" "(C)Z"
                      (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C" i))))
                (not
                  (dex-if-nez
                    (dex-invoke-static "Ljava/lang/Character;" "isISOControl" "(C)Z"
                      (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C" i)))))
              (return-from method 1)))
          (setq i (dex-add-int i 1)))))
    (return-from method 0)))
(defjava "Landroid/text/TextUtils;" "isDigitsOnly" "(Ljava/lang/CharSequence;)Z" :ret :jboolean :args
  ((s :jobject))
  :access (:public :static)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-invoke-interface s "Ljava/lang/CharSequence;" "length" "()I"))
            (return-from break-1))
          (block continue-2
            (when
              (not
                (dex-if-nez
                  (dex-invoke-static "Ljava/lang/Character;" "isDigit" "(C)Z"
                    (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C" i))))
              (return-from method 0)))
          (setq i (dex-add-int i 1)))))
    (return-from method 1)))
(defjava "Landroid/text/TextUtils;" "getTrimmedLength" "(Ljava/lang/CharSequence;)I" :ret :jint :args
  ((s :jobject))
  :access (:public :static)
  (block method
    (let
      ((start 0))
      (let
        ((end (dex-invoke-interface s "Ljava/lang/CharSequence;" "length" "()I")))
        (block break-1
          (loop
            (unless
              (and
                (dex-if-lt start end)
                (dex-if-le (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C" start) 32))
              (return-from break-1))
            (block continue-2 (setq start (dex-add-int start 1)))))
        (block break-4
          (loop
            (unless
              (and
                (dex-if-gt end start)
                (dex-if-le
                  (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C" (dex-sub-int end 1))
                  32))
              (return-from break-4))
            (block continue-5 (setq end (dex-sub-int end 1)))))
        (return-from method (dex-sub-int end start))))))
(defjava "Landroid/text/TextUtils;" "equals" "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Z" :ret
  :jboolean :args
  ((a :jobject) (b :jobject))
  :access (:public :static)
  (block method
    (when (dex-if-eq a b) (return-from method 1))
    (when
      (or
        (or (dex-if-eqz a) (dex-if-eqz b))
        (dex-if-ne
          (dex-invoke-interface a "Ljava/lang/CharSequence;" "length" "()I")
          (dex-invoke-interface b "Ljava/lang/CharSequence;" "length" "()I")))
      (return-from method 0))
    (when
      (and
        (dex-if-nez (dex-instance-of a "Ljava/lang/String;"))
        (dex-if-nez (dex-instance-of b "Ljava/lang/String;")))
      (return-from method
        (dex-invoke-interface a "Ljava/lang/CharSequence;" "equals" "(Ljava/lang/Object;)Z" b)))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-invoke-interface a "Ljava/lang/CharSequence;" "length" "()I"))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-ne
                (dex-invoke-interface a "Ljava/lang/CharSequence;" "charAt" "(I)C" i)
                (dex-invoke-interface b "Ljava/lang/CharSequence;" "charAt" "(I)C" i))
              (return-from method 0)))
          (setq i (dex-add-int i 1)))))
    (return-from method 1)))
(defjava "Landroid/text/TextUtils;" "join" "(Ljava/lang/CharSequence;[Ljava/lang/Object;)Ljava/lang/String;"
  :ret :jstring
  :args ((delimiter :jobject) (tokens :jarray))
  :access (:public :static)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (let*
        ((i 0))
        (block break-2
          (loop
            (unless (dex-if-lt i (dex-array-length tokens)) (return-from break-2))
            (block continue-3
              (dex-invoke-virtual
                (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;"
                  (if (dex-if-gtz i) delimiter (dex-const-string "")))
                "Ljava/lang/StringBuilder;"
                "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-aget-object tokens i)))
            (setq i (dex-add-int i 1)))))
      (return-from method
        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/text/TextUtils;" "join" "(Ljava/lang/CharSequence;Ljava/lang/Iterable;)Ljava/lang/String;"
  :ret :jstring
  :args ((delimiter :jobject) (tokens :jobject))
  :access (:public :static)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (let
        ((it (dex-invoke-interface tokens "Ljava/lang/Iterable;" "iterator" "()Ljava/util/Iterator;")))
        (block break-2
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface it "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-2))
            (block continue-3
              (progn
                (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  (dex-invoke-interface it "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                (when
                  (dex-if-nez (dex-invoke-interface it "Ljava/util/Iterator;" "hasNext" "()Z"))
                  (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;"
                    delimiter))))))
        (return-from method
          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava "Landroid/text/TextUtils;" "split" "(Ljava/lang/String;Ljava/lang/String;)[Ljava/lang/String;" :ret
  :jarray :args
  ((text :jstring) (expression :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-invoke-virtual text "Ljava/lang/String;" "isEmpty" "()Z"))
        (dex-new-array "[Ljava/lang/String;" 0)
        (dex-invoke-virtual text "Ljava/lang/String;" "split" "(Ljava/lang/String;I)[Ljava/lang/String;"
          expression
          -1)))))
(defjava "Landroid/text/TextUtils;" "expandTemplate"
  "(Ljava/lang/CharSequence;[Ljava/lang/CharSequence;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((template :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (when
      (dex-if-gt (dex-array-length values) 9)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "max of 9 values are supported"))
          %new-1)))
    (let
      ((b (let ((%new-2 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-2 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-2)))
      (let
        ((t% (dex-invoke-interface template "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;")))
        (let*
          ((i 0))
          (block break-3
            (loop
              (unless
                (dex-if-lt i (dex-invoke-virtual t% "Ljava/lang/String;" "length" "()I"))
                (return-from break-3))
              (block continue-4
                (let
                  ((c (dex-invoke-virtual t% "Ljava/lang/String;" "charAt" "(I)C" i)))
                  (when
                    (or
                      (dex-if-ne c 94)
                      (dex-if-ge
                        (dex-add-int i 1)
                        (dex-invoke-virtual t% "Ljava/lang/String;" "length" "()I")))
                    (progn
                      (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;"
                        c)
                      (return-from continue-4)))
                  (let
                    ((next (dex-invoke-virtual t% "Ljava/lang/String;" "charAt" "(I)C" (dex-add-int i 1))))
                    (when
                      (dex-if-eq next 94)
                      (progn
                        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                          "(C)Ljava/lang/StringBuilder;"
                          94)
                        (setq i (dex-add-int i 1))
                        (return-from continue-4)))
                    (when
                      (dex-if-nez (dex-invoke-static "Ljava/lang/Character;" "isDigit" "(C)Z" next))
                      (let
                        ((which (dex-sub-int next 49)))
                        (when
                          (or (dex-if-ltz which) (dex-if-ge which (dex-array-length values)))
                          (dex-throw
                            (let
                              ((%new-7 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
                              (dex-invoke-direct %new-7 "Ljava/lang/IllegalArgumentException;" "<init>"
                                "(Ljava/lang/String;)V"
                                (let
                                  ((%builder-6 (dex-new-instance "Ljava/lang/StringBuilder;")))
                                  (dex-invoke-direct %builder-6 "Ljava/lang/StringBuilder;" "<init>" "()V")
                                  (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                    (dex-const-string "template requests value ^"))
                                  (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                                    "(I)Ljava/lang/StringBuilder;"
                                    (dex-add-int which 1))
                                  (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                    (dex-const-string "; only "))
                                  (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                                    "(I)Ljava/lang/StringBuilder;"
                                    (dex-array-length values))
                                  (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                    (dex-const-string " provided"))
                                  (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "toString"
                                    "()Ljava/lang/String;")))
                              %new-7)))
                        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;"
                          (dex-aget-object values which))
                        (setq i (dex-add-int i 1))
                        (return-from continue-4)))
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" c))))
              (setq i (dex-add-int i 1)))))
        (return-from method
          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava "Landroid/text/TextUtils;" "concat" "([Ljava/lang/CharSequence;)Ljava/lang/CharSequence;" :ret
  :jobject :args
  ((text :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (let
        ((%array-4 text) (%i-5 0) (t% 0))
        (block break-2
          (loop
            (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
            (setq t% (dex-aget-object %array-4 %i-5))
            (block continue-3
              (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;"
                t%))
            (setq %i-5 (dex-add-int %i-5 1)))))
      (return-from method
        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/text/TextUtils;" "substring" "(Ljava/lang/CharSequence;II)Ljava/lang/String;" :ret :jstring
  :args ((source :jobject) (start :jint) (end :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-invoke-interface source "Ljava/lang/CharSequence;" "subSequence" "(II)Ljava/lang/CharSequence;"
          start
          end)
        "Ljava/lang/CharSequence;"
        "toString"
        "()Ljava/lang/String;"))))
(defjava "Landroid/text/TextUtils;" "getChars" "(Ljava/lang/CharSequence;II[CI)V" :ret :void :args
  ((s :jobject) (start :jint) (end :jint) (dest :jarray) (destoff :jint))
  :access (:public :static)
  (let
    ((str 0) (g 0))
    (block method
      (when
        (let
          ((%object-1 s))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/String;"))
            (progn (setq str (dex-check-cast "Ljava/lang/String;" %object-1)) t)))
        (progn
          (dex-invoke-virtual str "Ljava/lang/String;" "getChars" "(II[CI)V" start end dest destoff)
          (return-from method)))
      (when
        (let
          ((%object-2 s))
          (and
            (dex-if-nez (dex-instance-of %object-2 "Landroid/text/GetChars;"))
            (progn (setq g (dex-check-cast "Landroid/text/GetChars;" %object-2)) t)))
        (progn
          (dex-invoke-interface g "Landroid/text/GetChars;" "getChars" "(II[CI)V" start end dest destoff)
          (return-from method)))
      (let*
        ((i start))
        (block break-3
          (loop
            (unless (dex-if-lt i end) (return-from break-3))
            (block continue-4
              (let*
                ((%array-5 dest)
                  (%index-6
                    (let* ((%old-7 destoff) (%new-8 (dex-add-int %old-7 1))) (setq destoff %new-8) %old-7)))
                (dex-aput-char %array-5 %index-6
                  (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C" i))))
            (setq i (dex-add-int i 1))))))))
(defjava "Landroid/text/TextUtils;" "indexOf" "(Ljava/lang/CharSequence;C)I" :ret :jint :args
  ((s :jobject) (ch :jchar))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/TextUtils;" "indexOf" "(Ljava/lang/CharSequence;CI)I" s ch 0))))
(defjava "Landroid/text/TextUtils;" "indexOf" "(Ljava/lang/CharSequence;CI)I" :ret :jint :args
  ((s :jobject) (ch :jchar) (start :jint))
  :access (:public :static)
  (block method
    (let*
      ((i start))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-invoke-interface s "Ljava/lang/CharSequence;" "length" "()I"))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-eq (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C" i) ch)
              (return-from method i)))
          (setq i (dex-add-int i 1)))))
    (return-from method -1)))
(defjava "Landroid/text/TextUtils;" "indexOf" "(Ljava/lang/CharSequence;CII)I" :ret :jint :args
  ((s :jobject) (ch :jchar) (start :jint) (end :jint))
  :access (:public :static)
  (block method
    (let*
      ((i (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" start 0))
        (n
          (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" end
            (dex-invoke-interface s "Ljava/lang/CharSequence;" "length" "()I"))))
      (block break-1
        (loop
          (unless (dex-if-lt i n) (return-from break-1))
          (block continue-2
            (when
              (dex-if-eq (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C" i) ch)
              (return-from method i)))
          (setq i (dex-add-int i 1)))))
    (return-from method -1)))
(defjava "Landroid/text/TextUtils;" "lastIndexOf" "(Ljava/lang/CharSequence;C)I" :ret :jint :args
  ((s :jobject) (ch :jchar))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/TextUtils;" "lastIndexOf" "(Ljava/lang/CharSequence;CII)I" s ch 0
        (dex-sub-int (dex-invoke-interface s "Ljava/lang/CharSequence;" "length" "()I") 1)))))
(defjava "Landroid/text/TextUtils;" "lastIndexOf" "(Ljava/lang/CharSequence;CI)I" :ret :jint :args
  ((s :jobject) (ch :jchar) (last :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/TextUtils;" "lastIndexOf" "(Ljava/lang/CharSequence;CII)I" s ch 0 last))))
(defjava "Landroid/text/TextUtils;" "lastIndexOf" "(Ljava/lang/CharSequence;CII)I" :ret :jint :args
  ((s :jobject) (ch :jchar) (start :jint) (last :jint))
  :access (:public :static)
  (block method
    (when (dex-if-ltz last) (return-from method -1))
    (let*
      ((i (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" last (dex-sub-int (dex-invoke-interface s "Ljava/lang/CharSequence;" "length" "()I") 1))))
      (block break-1
        (loop
          (unless
            (dex-if-ge i (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" start 0))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-eq (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C" i) ch)
              (return-from method i)))
          (setq i (dex-sub-int i 1)))))
    (return-from method -1)))
(defjava "Landroid/text/TextUtils;" "indexOf" "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)I" :ret :jint
  :args ((s :jobject) (needle :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/TextUtils;" "indexOf"
        "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;II)I"
        s
        needle
        0
        (dex-invoke-interface s "Ljava/lang/CharSequence;" "length" "()I")))))
(defjava "Landroid/text/TextUtils;" "indexOf" "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;I)I" :ret :jint
  :args ((s :jobject) (needle :jobject) (start :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/TextUtils;" "indexOf"
        "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;II)I"
        s
        needle
        start
        (dex-invoke-interface s "Ljava/lang/CharSequence;" "length" "()I")))))
(defjava "Landroid/text/TextUtils;" "indexOf" "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;II)I" :ret
  :jint :args
  ((s :jobject) (needle :jobject) (start :jint) (end :jint))
  :access (:public :static)
  (block method
    (let
      ((n (dex-invoke-interface needle "Ljava/lang/CharSequence;" "length" "()I")))
      (when (dex-if-eqz n) (return-from method start))
      (setq end
        (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" end
          (dex-invoke-interface s "Ljava/lang/CharSequence;" "length" "()I")))
      (let*
        ((i (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" start 0)))
        (block break-1
          (loop
            (unless (dex-if-le (dex-add-int i n) end) (return-from break-1))
            (block continue-2
              (progn
                (let*
                  ((k 0))
                  (block break-3
                    (loop
                      (unless (dex-if-lt k n) (return-from break-3))
                      (block continue-4
                        (when
                          (dex-if-ne
                            (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C"
                              (dex-add-int i k))
                            (dex-invoke-interface needle "Ljava/lang/CharSequence;" "charAt" "(I)C" k))
                          (return-from continue-2)))
                      (setq k (dex-add-int k 1)))))
                (return-from method i)))
            (setq i (dex-add-int i 1)))))
      (return-from method -1))))
(defjava "Landroid/text/TextUtils;" "getOffsetAfter" "(Ljava/lang/CharSequence;I)I" :ret :jint :args
  ((text :jobject) (offset :jint))
  :access (:public :static)
  (let
    ((sp 0))
    (block method
      (let
        ((len (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I")))
        (when (dex-if-ge offset len) (return-from method len))
        (setq offset
          (dex-add-int offset
            (if
              (and
                (and
                  (dex-if-nez
                    (dex-invoke-static "Ljava/lang/Character;" "isHighSurrogate" "(C)Z"
                      (dex-invoke-interface text "Ljava/lang/CharSequence;" "charAt" "(I)C" offset)))
                  (dex-if-lt (dex-add-int offset 1) len))
                (dex-if-nez
                  (dex-invoke-static "Ljava/lang/Character;" "isLowSurrogate" "(C)Z"
                    (dex-invoke-interface text "Ljava/lang/CharSequence;" "charAt" "(I)C"
                      (dex-add-int offset 1)))))
              2
              1)))
        (when
          (let
            ((%object-1 text))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spanned;"))
              (progn (setq sp (dex-check-cast "Landroid/text/Spanned;" %object-1)) t)))
          (let
            ((%array-4 (dex-check-cast "[Landroid/text/style/ReplacementSpan;" (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" offset offset (dex-const-class "Landroid/text/style/ReplacementSpan;"))))
              (%i-5 0)
              (r 0))
            (block break-2
              (loop
                (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
                (setq r (dex-aget-object %array-4 %i-5))
                (block continue-3
                  (let
                    ((a (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpanStart" "(Ljava/lang/Object;)I" r)))
                    (let
                      ((b (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpanEnd" "(Ljava/lang/Object;)I" r)))
                      (when (and (dex-if-lt a offset) (dex-if-gt b offset)) (setq offset b)))))
                (setq %i-5 (dex-add-int %i-5 1))))))
        (return-from method offset)))))
(defjava "Landroid/text/TextUtils;" "getOffsetBefore" "(Ljava/lang/CharSequence;I)I" :ret :jint :args
  ((text :jobject) (offset :jint))
  :access (:public :static)
  (let
    ((sp 0))
    (block method
      (when (dex-if-lez offset) (return-from method 0))
      (when (dex-if-eq offset 1) (return-from method 0))
      (setq offset
        (dex-sub-int offset
          (if
            (and
              (dex-if-nez
                (dex-invoke-static "Ljava/lang/Character;" "isLowSurrogate" "(C)Z"
                  (dex-invoke-interface text "Ljava/lang/CharSequence;" "charAt" "(I)C"
                    (dex-sub-int offset 1))))
              (dex-if-nez
                (dex-invoke-static "Ljava/lang/Character;" "isHighSurrogate" "(C)Z"
                  (dex-invoke-interface text "Ljava/lang/CharSequence;" "charAt" "(I)C"
                    (dex-sub-int offset 2)))))
            2
            1)))
      (when
        (let
          ((%object-1 text))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spanned;"))
            (progn (setq sp (dex-check-cast "Landroid/text/Spanned;" %object-1)) t)))
        (let
          ((%array-4 (dex-check-cast "[Landroid/text/style/ReplacementSpan;" (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" offset offset (dex-const-class "Landroid/text/style/ReplacementSpan;"))))
            (%i-5 0)
            (r 0))
          (block break-2
            (loop
              (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
              (setq r (dex-aget-object %array-4 %i-5))
              (block continue-3
                (let
                  ((a (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpanStart" "(Ljava/lang/Object;)I" r)))
                  (let
                    ((b (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpanEnd" "(Ljava/lang/Object;)I" r)))
                    (when (and (dex-if-lt a offset) (dex-if-gt b offset)) (setq offset a)))))
              (setq %i-5 (dex-add-int %i-5 1))))))
      (return-from method offset))))
(defjava "Landroid/text/TextUtils;" "stringOrSpannedString"
  "(Ljava/lang/CharSequence;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((source :jobject))
  :access (:public :static)
  (block method
    (when (dex-if-eqz source) (return-from method 0))
    (when (dex-if-nez (dex-instance-of source "Landroid/text/SpannedString;")) (return-from method source))
    (when
      (dex-if-nez (dex-instance-of source "Landroid/text/Spanned;"))
      (return-from method
        (let
          ((%new-1 (dex-new-instance "Landroid/text/SpannedString;")))
          (dex-invoke-direct %new-1 "Landroid/text/SpannedString;" "<init>" "(Ljava/lang/CharSequence;)V"
            source)
          %new-1)))
    (return-from method
      (dex-invoke-interface source "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;"))))
(defjava "Landroid/text/TextUtils;" "htmlEncode" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((s :jstring))
  :access (:public :static)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (let
        ((%array-12 (dex-invoke-virtual s "Ljava/lang/String;" "toCharArray" "()[C")) (%i-13 0) (c 0))
        (block break-2
          (loop
            (unless (dex-if-lt %i-13 (dex-array-length %array-12)) (return-from break-2))
            (setq c (dex-aget-char %array-12 %i-13))
            (block continue-3
              (block break-4
                (let
                  ((%switch-5 c))
                  (tagbody
                    (dex-sparse-switch %switch-5
                      ((60) case-6)
                      ((62) case-7)
                      ((38) case-8)
                      ((39) case-9)
                      ((34) case-10)
                      (:default case-11))
                    case-6
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "&lt;"))
                    (return-from break-4)
                    case-7
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "&gt;"))
                    (return-from break-4)
                    case-8
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "&amp;"))
                    (return-from break-4)
                    case-9
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "&#39;"))
                    (return-from break-4)
                    case-10
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "&quot;"))
                    (return-from break-4)
                    case-11
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" c)
                    (return-from break-4)))))
            (setq %i-13 (dex-add-int %i-13 1)))))
      (return-from method
        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/text/TextUtils;" "getLayoutDirectionFromLocale" "(Ljava/util/Locale;)I" :ret :jint :args
  ((locale :jobject))
  :access (:public :static)
  (block method
    (when (dex-if-eqz locale) (return-from method 0))
    (let
      ((d (dex-invoke-static "Ljava/lang/Character;" "getDirectionality" "(I)B" (dex-invoke-static "Ljava/lang/Character;" "codePointAt" "(Ljava/lang/CharSequence;I)I" (let ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-invoke-virtual locale "Ljava/util/Locale;" "getDisplayName" "(Ljava/util/Locale;)Ljava/lang/String;" locale)) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string " ")) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")) 0))))
      (let
        ((lang (dex-invoke-virtual locale "Ljava/util/Locale;" "getLanguage" "()Ljava/lang/String;")))
        (return-from method
          (if
            (or
              (or
                (or
                  (or
                    (or
                      (dex-if-nez
                        (dex-invoke-virtual lang "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                          (dex-const-string "ar")))
                      (dex-if-nez
                        (dex-invoke-virtual lang "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                          (dex-const-string "fa"))))
                    (dex-if-nez
                      (dex-invoke-virtual lang "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                        (dex-const-string "he"))))
                  (dex-if-nez
                    (dex-invoke-virtual lang "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                      (dex-const-string "iw"))))
                (dex-if-nez
                  (dex-invoke-virtual lang "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                    (dex-const-string "ur"))))
              (dex-if-eq d (dex-sget-byte "Ljava/lang/Character;" "DIRECTIONALITY_RIGHT_TO_LEFT_ARABIC" "B")))
            1
            0))))))
(defjava "Landroid/text/TextUtils;" "ellipsize"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;FLandroid/text/TextUtils$TruncateAt;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((text :jobject) (p :jobject) (avail :jfloat) (where :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/TextUtils;" "ellipsize"
        "(Ljava/lang/CharSequence;Landroid/text/TextPaint;FLandroid/text/TextUtils$TruncateAt;ZLandroid/text/TextUtils$EllipsizeCallback;)Ljava/lang/CharSequence;"
        text
        p
        avail
        where
        0
        0))))
(defjava "Landroid/text/TextUtils;" "ellipsize"
  "(Ljava/lang/CharSequence;Landroid/text/TextPaint;FLandroid/text/TextUtils$TruncateAt;ZLandroid/text/TextUtils$EllipsizeCallback;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((text :jobject)
          (paint :jobject)
          (avail :jfloat)
          (where :jobject)
          (preserve-length :jboolean)
          (callback :jobject))
  :access (:public :static)
  (block method
    (when
      (dex-if-lez
        (dex-cmpg-float
          (dex-invoke-virtual paint "Landroid/text/TextPaint;" "measureText" "(Ljava/lang/CharSequence;II)F"
            text
            0
            (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I"))
          avail))
      (return-from method text))
    (let
      ((e (dex-const-string (dex-utf16 8230))))
      (let
        ((end (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I")))
        (block break-1
          (loop
            (unless
              (and
                (dex-if-gtz end)
                (dex-if-gtz
                  (dex-cmpl-float
                    (dex-add-float
                      (dex-invoke-virtual paint "Landroid/text/TextPaint;" "measureText"
                        "(Ljava/lang/CharSequence;II)F"
                        text
                        0
                        end)
                      (dex-invoke-virtual paint "Landroid/text/TextPaint;" "measureText"
                        "(Ljava/lang/String;)F"
                        e))
                    avail)))
              (return-from break-1))
            (block continue-2 (setq end (dex-sub-int end 1)))))
        (return-from method
          (let
            ((%builder-4 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-4 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;"
              (dex-invoke-interface text "Ljava/lang/CharSequence;" "subSequence"
                "(II)Ljava/lang/CharSequence;"
                0
                end))
            (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              e)
            (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))))
(defjava "Landroid/text/TextUtils;" "getCapsMode" "(Ljava/lang/CharSequence;II)I" :ret :jint :args
  ((cs :jobject) (off :jint) (req-modes :jint))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/text/TextUtils;" "writeToParcel" "(Ljava/lang/CharSequence;Landroid/os/Parcel;I)V" :ret
  :void :args
  ((cs :jobject) (p :jobject) (parcelable-flags :jint))
  :access (:public :static)
  (block method (dex-invoke-virtual p "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" cs)))
(defjava "Landroid/text/TextUtils;" "nullIfEmpty" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((str :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-static "Landroid/text/TextUtils;" "isEmpty" "(Ljava/lang/CharSequence;)Z" str))
        0
        str))))
(defjava "Landroid/text/TextUtils;" "emptyIfNull" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((str :jstring))
  :access (:public :static)
  (block method (return-from method (if (dex-if-eqz str) (dex-const-string "") str))))
(defjava "Landroid/text/TextUtils;" "trimToSize" "(Ljava/lang/CharSequence;I)Ljava/lang/CharSequence;" :ret
  :jobject :args
  ((text :jobject) (size :jint))
  :access (:public :static)
  (block method
    (return-from method
      (if
        (or
          (dex-if-eqz text)
          (dex-if-le (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I") size))
        text
        (dex-invoke-interface text "Ljava/lang/CharSequence;" "subSequence" "(II)Ljava/lang/CharSequence;" 0
          size)))))
(defjava "Landroid/text/TextUtils;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/TextUtils;" "CHAR_SEQUENCE_CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/text/TextUtils$1;")))
        (dex-invoke-direct %new-1 "Landroid/text/TextUtils$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/text/TextUtils$TruncateAt;" :super "Ljava/lang/Enum;" :access
  (:public :static :final :enum)
  :source "android/text/TextUtils.java"
  :outer "Landroid/text/TextUtils;")
(defjava-field "Landroid/text/TextUtils$TruncateAt;" "START" "Landroid/text/TextUtils$TruncateAt;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/text/TextUtils$TruncateAt;" "MIDDLE" "Landroid/text/TextUtils$TruncateAt;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/text/TextUtils$TruncateAt;" "END" "Landroid/text/TextUtils$TruncateAt;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/text/TextUtils$TruncateAt;" "MARQUEE" "Landroid/text/TextUtils$TruncateAt;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/text/TextUtils$TruncateAt;" "END_SMALL" "Landroid/text/TextUtils$TruncateAt;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/text/TextUtils$TruncateAt;" "$VALUES" "[Landroid/text/TextUtils$TruncateAt;" :type
  :jarray :access
  (:private :static :final :synthetic))
(defjava "Landroid/text/TextUtils$TruncateAt;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/text/TextUtils$TruncateAt;" "values" "()[Landroid/text/TextUtils$TruncateAt;" :ret :jarray
  :args ()
  :access (:public :static)
  (dex-check-cast "[Landroid/text/TextUtils$TruncateAt;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/text/TextUtils$TruncateAt;" "$VALUES" "[Landroid/text/TextUtils$TruncateAt;")
      "[Landroid/text/TextUtils$TruncateAt;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/text/TextUtils$TruncateAt;" "valueOf"
  "(Ljava/lang/String;)Landroid/text/TextUtils$TruncateAt;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/text/TextUtils$TruncateAt;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/text/TextUtils$TruncateAt;")
      name)))
(defjava "Landroid/text/TextUtils$TruncateAt;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/TextUtils$TruncateAt;" "START" "Landroid/text/TextUtils$TruncateAt;"
      (let
        ((%new-1 (dex-new-instance "Landroid/text/TextUtils$TruncateAt;")))
        (dex-invoke-direct %new-1 "Landroid/text/TextUtils$TruncateAt;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "START")
          0)
        %new-1))
    (dex-sput-object "Landroid/text/TextUtils$TruncateAt;" "MIDDLE" "Landroid/text/TextUtils$TruncateAt;"
      (let
        ((%new-2 (dex-new-instance "Landroid/text/TextUtils$TruncateAt;")))
        (dex-invoke-direct %new-2 "Landroid/text/TextUtils$TruncateAt;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "MIDDLE")
          1)
        %new-2))
    (dex-sput-object "Landroid/text/TextUtils$TruncateAt;" "END" "Landroid/text/TextUtils$TruncateAt;"
      (let
        ((%new-3 (dex-new-instance "Landroid/text/TextUtils$TruncateAt;")))
        (dex-invoke-direct %new-3 "Landroid/text/TextUtils$TruncateAt;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "END")
          2)
        %new-3))
    (dex-sput-object "Landroid/text/TextUtils$TruncateAt;" "MARQUEE" "Landroid/text/TextUtils$TruncateAt;"
      (let
        ((%new-4 (dex-new-instance "Landroid/text/TextUtils$TruncateAt;")))
        (dex-invoke-direct %new-4 "Landroid/text/TextUtils$TruncateAt;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "MARQUEE")
          3)
        %new-4))
    (dex-sput-object "Landroid/text/TextUtils$TruncateAt;" "END_SMALL" "Landroid/text/TextUtils$TruncateAt;"
      (let
        ((%new-5 (dex-new-instance "Landroid/text/TextUtils$TruncateAt;")))
        (dex-invoke-direct %new-5 "Landroid/text/TextUtils$TruncateAt;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "END_SMALL")
          4)
        %new-5))
    (let
      ((%values (dex-new-array "[Landroid/text/TextUtils$TruncateAt;" 5)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/text/TextUtils$TruncateAt;" "START" "Landroid/text/TextUtils$TruncateAt;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/text/TextUtils$TruncateAt;" "MIDDLE" "Landroid/text/TextUtils$TruncateAt;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/text/TextUtils$TruncateAt;" "END" "Landroid/text/TextUtils$TruncateAt;"))
      (dex-aput-object %values 3
        (dex-sget-object "Landroid/text/TextUtils$TruncateAt;" "MARQUEE" "Landroid/text/TextUtils$TruncateAt;"))
      (dex-aput-object %values 4
        (dex-sget-object "Landroid/text/TextUtils$TruncateAt;" "END_SMALL"
          "Landroid/text/TextUtils$TruncateAt;"))
      (dex-sput-object "Landroid/text/TextUtils$TruncateAt;" "$VALUES" "[Landroid/text/TextUtils$TruncateAt;"
        %values))))
(defjava-class "Landroid/text/TextUtils$EllipsizeCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/text/TextUtils.java"
  :outer "Landroid/text/TextUtils;")
(defjava "Landroid/text/TextUtils$EllipsizeCallback;" "ellipsized" "(II)V" :ret :void :args
  ((start :jint) (end :jint))
  :access (:public :abstract))
(defjava-class "Landroid/text/TextUtils$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/text/TextUtils.java")
(defjava "Landroid/text/TextUtils$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/TextUtils$1;" "createFromParcel" "(Landroid/os/Parcel;)Ljava/lang/CharSequence;" :ret
  :jobject :args
  ((p :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/CharSequence;"
        (dex-invoke-virtual p "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;" 0)))))
(defjava "Landroid/text/TextUtils$1;" "newArray" "(I)[Ljava/lang/CharSequence;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Ljava/lang/CharSequence;" size))))
(defjava-class "Landroid/text/TextWatcher;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/NoCopySpan;")
  :access (:public :abstract :interface)
  :source "android/text/TextWatcher.java")
(defjava "Landroid/text/TextWatcher;" "beforeTextChanged" "(Ljava/lang/CharSequence;III)V" :ret :void :args
  ((s :jobject) (start :jint) (count :jint) (after :jint))
  :access (:public :abstract))
(defjava "Landroid/text/TextWatcher;" "onTextChanged" "(Ljava/lang/CharSequence;III)V" :ret :void :args
  ((s :jobject) (start :jint) (before :jint) (count :jint))
  :access (:public :abstract))
(defjava "Landroid/text/TextWatcher;" "afterTextChanged" "(Landroid/text/Editable;)V" :ret :void :args
  ((s :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/text/format/DateFormat;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/text/format/DateFormat.java")
(defjava "Landroid/text/format/DateFormat;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/format/DateFormat;" "format"
  "(Ljava/lang/CharSequence;Ljava/util/Date;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((in-format :jobject) (in-date :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (let
          ((%new-1 (dex-new-instance "Ljava/text/SimpleDateFormat;")))
          (dex-invoke-direct %new-1 "Ljava/text/SimpleDateFormat;" "<init>" "(Ljava/lang/String;)V"
            (dex-invoke-interface in-format "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;"))
          %new-1)
        "Ljava/text/SimpleDateFormat;"
        "format"
        "(Ljava/util/Date;)Ljava/lang/String;"
        in-date))))
(defjava "Landroid/text/format/DateFormat;" "format" "(Ljava/lang/CharSequence;J)Ljava/lang/CharSequence;" :ret
  :jobject :args
  ((in-format :jobject) (in-time-in-millis :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/format/DateFormat;" "format"
        "(Ljava/lang/CharSequence;Ljava/util/Date;)Ljava/lang/CharSequence;"
        in-format
        (let
          ((%new-1 (dex-new-instance "Ljava/util/Date;")))
          (dex-invoke-direct %new-1 "Ljava/util/Date;" "<init>" "(J)V" in-time-in-millis)
          %new-1)))))
(defjava "Landroid/text/format/DateFormat;" "format"
  "(Ljava/lang/CharSequence;Ljava/util/Calendar;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((in-format :jobject) (in-date :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/format/DateFormat;" "format"
        "(Ljava/lang/CharSequence;Ljava/util/Date;)Ljava/lang/CharSequence;"
        in-format
        (dex-invoke-virtual in-date "Ljava/util/Calendar;" "getTime" "()Ljava/util/Date;")))))
(defjava "Landroid/text/format/DateFormat;" "is24HourFormat" "(Landroid/content/Context;)Z" :ret :jboolean
  :args ((context :jobject))
  :access (:public :static)
  (block method (return-from method 1)))
(defjava "Landroid/text/format/DateFormat;" "getDateFormat" "(Landroid/content/Context;)Ljava/text/DateFormat;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/text/DateFormat;" "getDateInstance" "(I)Ljava/text/DateFormat;"
        (dex-sget "Ljava/text/DateFormat;" "SHORT" "I")))))
(defjava "Landroid/text/format/DateFormat;" "getTimeFormat" "(Landroid/content/Context;)Ljava/text/DateFormat;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/text/DateFormat;" "getTimeInstance" "(I)Ljava/text/DateFormat;"
        (dex-sget "Ljava/text/DateFormat;" "SHORT" "I")))))
(defjava "Landroid/text/format/DateFormat;" "getBestDateTimePattern"
  "(Ljava/util/Locale;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((locale :jobject) (skeleton :jstring))
  :access (:public :static)
  (block method (return-from method skeleton)))
(defjava-class "Landroid/text/format/DateUtils;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/text/format/DateUtils.java")
(defjava-field "Landroid/text/format/DateUtils;" "SECOND_IN_MILLIS" "J" :type :jlong :access
  (:public :static :final)
  :value 1000)
(defjava-field "Landroid/text/format/DateUtils;" "MINUTE_IN_MILLIS" "J" :type :jlong :access
  (:public :static :final)
  :value 60000)
(defjava-field "Landroid/text/format/DateUtils;" "HOUR_IN_MILLIS" "J" :type :jlong :access
  (:public :static :final)
  :value 3600000)
(defjava-field "Landroid/text/format/DateUtils;" "DAY_IN_MILLIS" "J" :type :jlong :access
  (:public :static :final)
  :value 86400000)
(defjava-field "Landroid/text/format/DateUtils;" "WEEK_IN_MILLIS" "J" :type :jlong :access
  (:public :static :final)
  :value 604800000)
(defjava "Landroid/text/format/DateUtils;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/format/DateUtils;" "isToday" "(J)Z" :ret :jboolean :args
  ((when :jlong))
  :access (:public :static)
  (block method
    (let
      ((z (dex-invoke-static "Ljava/time/ZoneId;" "systemDefault" "()Ljava/time/ZoneId;")))
      (return-from method
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-invoke-static "Ljava/time/Instant;" "ofEpochMilli" "(J)Ljava/time/Instant;" when)
              "Ljava/time/Instant;"
              "atZone"
              "(Ljava/time/ZoneId;)Ljava/time/ZonedDateTime;"
              z)
            "Ljava/time/ZonedDateTime;"
            "toLocalDate"
            "()Ljava/time/LocalDate;")
          "Ljava/time/LocalDate;"
          "equals"
          "(Ljava/lang/Object;)Z"
          (dex-invoke-static "Ljava/time/LocalDate;" "now" "(Ljava/time/ZoneId;)Ljava/time/LocalDate;" z))))))
(defjava "Landroid/text/format/DateUtils;" "getRelativeTimeSpanString" "(JJJ)Ljava/lang/CharSequence;" :ret
  :jobject :args
  ((time :jlong) (now :jlong) (min-resolution :jlong))
  :access (:public :static)
  (block method
    (let
      ((d (dex-sub-long now time)))
      (let
        ((a (dex-invoke-static "Ljava/lang/Math;" "abs" "(J)J" d)))
        (let
          ((unit 0))
          (let
            ((n 0))
            (if
              (and
                (dex-if-ltz
                  (dex-cmp-long a (dex-sget-wide "Landroid/text/format/DateUtils;" "MINUTE_IN_MILLIS" "J")))
                (dex-if-ltz
                  (dex-cmp-long min-resolution
                    (dex-sget-wide "Landroid/text/format/DateUtils;" "MINUTE_IN_MILLIS" "J"))))
              (progn
                (setq n
                  (dex-div-long a (dex-sget-wide "Landroid/text/format/DateUtils;" "SECOND_IN_MILLIS" "J")))
                (setq unit
                  (if
                    (dex-if-eqz (dex-cmp-long n (dex-int-to-long 1)))
                    (dex-const-string "second")
                    (dex-const-string "seconds"))))
              (if
                (and
                  (dex-if-ltz
                    (dex-cmp-long a (dex-sget-wide "Landroid/text/format/DateUtils;" "HOUR_IN_MILLIS" "J")))
                  (dex-if-ltz
                    (dex-cmp-long min-resolution
                      (dex-sget-wide "Landroid/text/format/DateUtils;" "HOUR_IN_MILLIS" "J"))))
                (progn
                  (setq n
                    (dex-div-long a (dex-sget-wide "Landroid/text/format/DateUtils;" "MINUTE_IN_MILLIS" "J")))
                  (setq unit
                    (if
                      (dex-if-eqz (dex-cmp-long n (dex-int-to-long 1)))
                      (dex-const-string "minute")
                      (dex-const-string "minutes"))))
                (if
                  (and
                    (dex-if-ltz
                      (dex-cmp-long a (dex-sget-wide "Landroid/text/format/DateUtils;" "DAY_IN_MILLIS" "J")))
                    (dex-if-ltz
                      (dex-cmp-long min-resolution
                        (dex-sget-wide "Landroid/text/format/DateUtils;" "DAY_IN_MILLIS" "J"))))
                  (progn
                    (setq n
                      (dex-div-long a (dex-sget-wide "Landroid/text/format/DateUtils;" "HOUR_IN_MILLIS" "J")))
                    (setq unit
                      (if
                        (dex-if-eqz (dex-cmp-long n (dex-int-to-long 1)))
                        (dex-const-string "hour")
                        (dex-const-string "hours"))))
                  (if
                    (dex-if-ltz
                      (dex-cmp-long a (dex-sget-wide "Landroid/text/format/DateUtils;" "WEEK_IN_MILLIS" "J")))
                    (progn
                      (setq n
                        (dex-div-long a (dex-sget-wide "Landroid/text/format/DateUtils;" "DAY_IN_MILLIS" "J")))
                      (when
                        (dex-if-eqz (dex-cmp-long n (dex-int-to-long 1)))
                        (return-from method
                          (if
                            (dex-if-gez (dex-cmp-long d (dex-int-to-long 0)))
                            (dex-const-string "Yesterday")
                            (dex-const-string "Tomorrow"))))
                      (setq unit (dex-const-string "days")))
                    (return-from method
                      (dex-invoke-virtual
                        (dex-invoke-static "Ljava/text/DateFormat;" "getDateInstance"
                          "(I)Ljava/text/DateFormat;"
                          (dex-sget "Ljava/text/DateFormat;" "MEDIUM" "I"))
                        "Ljava/text/DateFormat;"
                        "format"
                        "(Ljava/util/Date;)Ljava/lang/String;"
                        (let
                          ((%new-1 (dex-new-instance "Ljava/util/Date;")))
                          (dex-invoke-direct %new-1 "Ljava/util/Date;" "<init>" "(J)V" time)
                          %new-1)))))))
            (return-from method
              (if
                (dex-if-gez (dex-cmp-long d (dex-int-to-long 0)))
                (let
                  ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(J)Ljava/lang/StringBuilder;"
                    n)
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string " "))
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    unit)
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string " ago"))
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
                (let
                  ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "In "))
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                    "(J)Ljava/lang/StringBuilder;"
                    n)
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string " "))
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    unit)
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))))))
(defjava "Landroid/text/format/DateUtils;" "getRelativeTimeSpanString" "(J)Ljava/lang/CharSequence;" :ret
  :jobject :args
  ((start-time :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/format/DateUtils;" "getRelativeTimeSpanString"
        "(JJJ)Ljava/lang/CharSequence;"
        start-time
        (dex-invoke-static "Ljava/lang/System;" "currentTimeMillis" "()J")
        (dex-sget-wide "Landroid/text/format/DateUtils;" "MINUTE_IN_MILLIS" "J")))))
(defjava "Landroid/text/format/DateUtils;" "formatElapsedTime" "(J)Ljava/lang/String;" :ret :jstring :args
  ((elapsed-seconds :jlong))
  :access (:public :static)
  (block method
    (let
      ((h (dex-div-long elapsed-seconds (dex-int-to-long 3600))))
      (let
        ((m (dex-rem-long (dex-div-long elapsed-seconds (dex-int-to-long 60)) (dex-int-to-long 60))))
        (let
          ((s (dex-rem-long elapsed-seconds (dex-int-to-long 60))))
          (return-from method
            (if
              (dex-if-gtz (dex-cmp-long h (dex-int-to-long 0)))
              (dex-invoke-static "Ljava/lang/String;" "format"
                "(Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
                (dex-const-string "%d:%02d:%02d")
                (let
                  ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 3)))
                  (dex-aput-object %varargs-1 0
                    (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" h))
                  (dex-aput-object %varargs-1 1
                    (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" m))
                  (dex-aput-object %varargs-1 2
                    (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" s))
                  %varargs-1))
              (dex-invoke-static "Ljava/lang/String;" "format"
                "(Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
                (dex-const-string "%02d:%02d")
                (let
                  ((%varargs-2 (dex-new-array "[Ljava/lang/Object;" 2)))
                  (dex-aput-object %varargs-2 0
                    (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" m))
                  (dex-aput-object %varargs-2 1
                    (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" s))
                  %varargs-2)))))))))
(defjava-class "Landroid/text/format/Formatter;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/text/format/Formatter.java")
(defjava-field "Landroid/text/format/Formatter;" "UNITS" "[Ljava/lang/String;" :type :jarray :access
  (:private :static :final))
(defjava "Landroid/text/format/Formatter;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/format/Formatter;" "formatFileSize" "(Landroid/content/Context;J)Ljava/lang/String;"
  :ret :jstring
  :args ((context :jobject) (size-bytes :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/format/Formatter;" "format"
        "(Landroid/content/Context;JZ)Ljava/lang/String;"
        context
        size-bytes
        0))))
(defjava "Landroid/text/format/Formatter;" "formatShortFileSize"
  "(Landroid/content/Context;J)Ljava/lang/String;"
  :ret :jstring
  :args ((context :jobject) (size-bytes :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/format/Formatter;" "format"
        "(Landroid/content/Context;JZ)Ljava/lang/String;"
        context
        size-bytes
        1))))
(defjava "Landroid/text/format/Formatter;" "formatIpAddress" "(I)Ljava/lang/String;" :ret :jstring :args
  ((ipv4-address :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-and-int ipv4-address 255))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "."))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-and-int (dex-shr-int ipv4-address 8) 255))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "."))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-and-int (dex-shr-int ipv4-address 16) 255))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "."))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-and-int (dex-ushr-int ipv4-address 24) 255))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/text/format/Formatter;" "format" "(Landroid/content/Context;JZ)Ljava/lang/String;" :ret
  :jstring :args
  ((context :jobject) (size-bytes :jlong) (shorter :jboolean))
  :access (:private :static)
  (block method
    (when (dex-if-eqz context) (return-from method (dex-const-string "")))
    (let
      ((negative (b2i (dex-if-ltz (dex-cmp-long size-bytes (dex-int-to-long 0))))))
      (let
        ((result (if (dex-if-nez negative) (dex-neg-double (dex-long-to-double size-bytes)) (dex-long-to-double size-bytes))))
        (let
          ((unit 0))
          (block break-1
            (loop
              (unless
                (and
                  (dex-if-gtz (dex-cmpl-double result (dex-int-to-double 900)))
                  (dex-if-lt unit
                    (dex-sub-int
                      (dex-array-length
                        (dex-sget-object "Landroid/text/format/Formatter;" "UNITS" "[Ljava/lang/String;"))
                      1)))
                (return-from break-1))
              (block continue-2
                (progn
                  (setq result (dex-div-double result (dex-int-to-double 1000)))
                  (setq unit (dex-add-int unit 1))))))
          (let
            ((number 0))
            (if
              (or (dex-if-eqz unit) (dex-if-gez (dex-cmpl-double result (dex-int-to-double 100))))
              (setq number
                (dex-invoke-static "Ljava/lang/String;" "format"
                  "(Ljava/util/Locale;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
                  (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;")
                  (dex-const-string "%.0f")
                  (let
                    ((%varargs-4 (dex-new-array "[Ljava/lang/Object;" 1)))
                    (dex-aput-object %varargs-4 0
                      (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" result))
                    %varargs-4)))
              (if
                (dex-if-ltz (dex-cmpg-double result (dex-int-to-double 1)))
                (setq number
                  (dex-invoke-static "Ljava/lang/String;" "format"
                    "(Ljava/util/Locale;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
                    (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;")
                    (dex-const-string "%.2f")
                    (let
                      ((%varargs-5 (dex-new-array "[Ljava/lang/Object;" 1)))
                      (dex-aput-object %varargs-5 0
                        (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" result))
                      %varargs-5)))
                (if
                  (dex-if-ltz (dex-cmpg-double result (dex-int-to-double 10)))
                  (setq number
                    (dex-invoke-static "Ljava/lang/String;" "format"
                      "(Ljava/util/Locale;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
                      (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;")
                      (if (dex-if-nez shorter) (dex-const-string "%.1f") (dex-const-string "%.2f"))
                      (let
                        ((%varargs-6 (dex-new-array "[Ljava/lang/Object;" 1)))
                        (dex-aput-object %varargs-6 0
                          (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" result))
                        %varargs-6)))
                  (setq number
                    (dex-invoke-static "Ljava/lang/String;" "format"
                      "(Ljava/util/Locale;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
                      (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;")
                      (if (dex-if-nez shorter) (dex-const-string "%.0f") (dex-const-string "%.2f"))
                      (let
                        ((%varargs-7 (dex-new-array "[Ljava/lang/Object;" 1)))
                        (dex-aput-object %varargs-7 0
                          (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" result))
                        %varargs-7))))))
            (return-from method
              (let
                ((%builder-8 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-8 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-8 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (if (dex-if-nez negative) (dex-const-string "-") (dex-const-string "")))
                (dex-invoke-virtual %builder-8 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  number)
                (dex-invoke-virtual %builder-8 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string " "))
                (dex-invoke-virtual %builder-8 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-aget-object
                    (dex-sget-object "Landroid/text/format/Formatter;" "UNITS" "[Ljava/lang/String;")
                    unit))
                (dex-invoke-virtual %builder-8 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))))))
(defjava "Landroid/text/format/Formatter;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/format/Formatter;" "UNITS" "[Ljava/lang/String;"
      (let
        ((%array-1 (dex-new-array "[Ljava/lang/String;" 6)))
        (dex-aput-object %array-1 0 (dex-const-string "B"))
        (dex-aput-object %array-1 1 (dex-const-string "kB"))
        (dex-aput-object %array-1 2 (dex-const-string "MB"))
        (dex-aput-object %array-1 3 (dex-const-string "GB"))
        (dex-aput-object %array-1 4 (dex-const-string "TB"))
        (dex-aput-object %array-1 5 (dex-const-string "PB"))
        %array-1))))
(defjava-class "Landroid/text/method/BaseKeyListener;" :super "Landroid/text/method/MetaKeyKeyListener;"
  :interfaces ("Landroid/text/method/KeyListener;")
  :access (:public :abstract)
  :source "android/text/method/BaseKeyListener.java")
(defjava "Landroid/text/method/BaseKeyListener;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/text/method/MetaKeyKeyListener;" "<init>" "()V")))
(defjava "Landroid/text/method/BaseKeyListener;" "backspace"
  "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((view :jobject) (content :jobject) (key-code :jint) (event :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/method/BaseKeyListener;" "delete" "(Landroid/text/Editable;Z)Z" content
        0))))
(defjava "Landroid/text/method/BaseKeyListener;" "forwardDelete"
  "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((view :jobject) (content :jobject) (key-code :jint) (event :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/method/BaseKeyListener;" "delete" "(Landroid/text/Editable;Z)Z" content
        1))))
(defjava "Landroid/text/method/BaseKeyListener;" "delete" "(Landroid/text/Editable;Z)Z" :ret :jboolean :args
  ((content :jobject) (forward :jboolean))
  :access (:private :static)
  (block method
    (let
      ((a (dex-invoke-static "Landroid/text/Selection;" "getSelectionStart" "(Ljava/lang/CharSequence;)I" content)))
      (let
        ((b (dex-invoke-static "Landroid/text/Selection;" "getSelectionEnd" "(Ljava/lang/CharSequence;)I" content)))
        (when (or (dex-if-ltz a) (dex-if-ltz b)) (return-from method 0))
        (let
          ((start (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" a b)))
          (let
            ((end (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" a b)))
            (when
              (dex-if-eq start end)
              (progn
                (if
                  (dex-if-nez forward)
                  (setq end
                    (dex-invoke-static "Landroid/text/TextUtils;" "getOffsetAfter"
                      "(Ljava/lang/CharSequence;I)I"
                      content
                      start))
                  (setq start
                    (dex-invoke-static "Landroid/text/TextUtils;" "getOffsetBefore"
                      "(Ljava/lang/CharSequence;I)I"
                      content
                      start)))
                (when (dex-if-eq start end) (return-from method 0))))
            (dex-invoke-interface content "Landroid/text/Editable;" "delete" "(II)Landroid/text/Editable;"
              start
              end)
            (return-from method 1)))))))
(defjava "Landroid/text/method/BaseKeyListener;" "onKeyDown"
  "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((view :jobject) (content :jobject) (key-code :jint) (event :jobject))
  :access (:public)
  (block method
    (let
      ((handled 0))
      (if
        (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_DEL" "I"))
        (setq handled
          (dex-invoke-virtual this "Landroid/text/method/BaseKeyListener;" "backspace"
            "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
            view
            content
            key-code
            event))
        (if
          (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_FORWARD_DEL" "I"))
          (setq handled
            (dex-invoke-virtual this "Landroid/text/method/BaseKeyListener;" "forwardDelete"
              "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
              view
              content
              key-code
              event))
          (return-from method
            (dex-invoke-super this "Landroid/text/method/MetaKeyKeyListener;" "onKeyDown"
              "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
              view
              content
              key-code
              event))))
      (when
        (dex-if-nez handled)
        (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "adjustMetaAfterKeypress"
          "(Landroid/text/Spannable;)V"
          content))
      (return-from method handled))))
(defjava "Landroid/text/method/BaseKeyListener;" "onKeyOther"
  "(Landroid/view/View;Landroid/text/Editable;Landroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((view :jobject) (content :jobject) (event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/text/method/KeyListener;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/text/method/KeyListener.java")
(defjava "Landroid/text/method/KeyListener;" "getInputType" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Landroid/text/method/KeyListener;" "onKeyDown"
  "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((view :jobject) (text :jobject) (key-code :jint) (event :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/method/KeyListener;" "onKeyUp"
  "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((view :jobject) (text :jobject) (key-code :jint) (event :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/method/KeyListener;" "onKeyOther"
  "(Landroid/view/View;Landroid/text/Editable;Landroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((view :jobject) (text :jobject) (event :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/method/KeyListener;" "clearMetaKeyState"
  "(Landroid/view/View;Landroid/text/Editable;I)V"
  :ret :void
  :args ((view :jobject) (content :jobject) (states :jint))
  :access (:public :abstract))
(defjava-class "Landroid/text/method/LinkMovementMethod;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/method/MovementMethod;")
  :access (:public)
  :source "android/text/method/LinkMovementMethod.java")
(defjava-field "Landroid/text/method/LinkMovementMethod;" "INSTANCE" "Landroid/text/method/LinkMovementMethod;"
  :type :jobject
  :access (:private :static :final))
(defjava "Landroid/text/method/LinkMovementMethod;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/method/LinkMovementMethod;" "getInstance" "()Landroid/text/method/MovementMethod;" :ret
  :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/text/method/LinkMovementMethod;" "INSTANCE"
        "Landroid/text/method/LinkMovementMethod;"))))
(defjava "Landroid/text/method/LinkMovementMethod;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/method/LinkMovementMethod;" "INSTANCE"
      "Landroid/text/method/LinkMovementMethod;"
      (let
        ((%new-1 (dex-new-instance "Landroid/text/method/LinkMovementMethod;")))
        (dex-invoke-direct %new-1 "Landroid/text/method/LinkMovementMethod;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/text/method/MetaKeyKeyListener;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/text/method/MetaKeyKeyListener.java")
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "META_SHIFT_ON" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "META_ALT_ON" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "META_SYM_ON" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "META_CAP_LOCKED" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "META_ALT_LOCKED" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "META_SYM_LOCKED" "I" :type :jint :access
  (:public :static :final)
  :value 1024)
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "CAP" "Ljava/lang/Object;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "ALT" "Ljava/lang/Object;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "SYM" "Ljava/lang/Object;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "PRESSED" "I" :type :jint :access
  (:private :static :final)
  :value 16777233)
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "RELEASED" "I" :type :jint :access
  (:private :static :final)
  :value 33554449)
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "USED" "I" :type :jint :access
  (:private :static :final)
  :value 50331665)
(defjava-field "Landroid/text/method/MetaKeyKeyListener;" "LOCKED" "I" :type :jint :access
  (:private :static :final)
  :value 67108881)
(defjava "Landroid/text/method/MetaKeyKeyListener;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "state" "(Ljava/lang/CharSequence;Ljava/lang/Object;II)I"
  :ret :jint
  :args ((text :jobject) (what :jobject) (on :jint) (locked :jint))
  :access (:private :static)
  (let
    ((sp 0))
    (block method
      (when
        (not
          (let
            ((%object-1 text))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spanned;"))
              (progn (setq sp (dex-check-cast "Landroid/text/Spanned;" %object-1)) t))))
        (return-from method 0))
      (let
        ((flags (dex-invoke-interface sp "Landroid/text/Spanned;" "getSpanFlags" "(Ljava/lang/Object;)I" what)))
        (return-from method
          (if
            (dex-if-eq flags (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "LOCKED" "I"))
            locked
            (if (dex-if-nez flags) on 0)))))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "getMetaState" "(Ljava/lang/CharSequence;)I" :ret :jint
  :args ((text :jobject))
  :access (:public :static :final)
  (block method
    (return-from method
      (dex-or-int
        (dex-or-int
          (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "state"
            "(Ljava/lang/CharSequence;Ljava/lang/Object;II)I"
            text
            (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "CAP" "Ljava/lang/Object;")
            (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "META_SHIFT_ON" "I")
            (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "META_CAP_LOCKED" "I"))
          (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "state"
            "(Ljava/lang/CharSequence;Ljava/lang/Object;II)I"
            text
            (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "ALT" "Ljava/lang/Object;")
            (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "META_ALT_ON" "I")
            (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "META_ALT_LOCKED" "I")))
        (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "state"
          "(Ljava/lang/CharSequence;Ljava/lang/Object;II)I"
          text
          (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "SYM" "Ljava/lang/Object;")
          (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "META_SYM_ON" "I")
          (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "META_SYM_LOCKED" "I"))))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "getMetaState"
  "(Ljava/lang/CharSequence;Landroid/view/KeyEvent;)I"
  :ret :jint
  :args ((text :jobject) (event :jobject))
  :access (:public :static :final)
  (block method
    (let
      ((meta (dex-invoke-virtual event "Landroid/view/KeyEvent;" "getMetaState" "()I")))
      (return-from method
        (if
          (dex-if-nez (dex-instance-of text "Landroid/text/Spanned;"))
          (dex-or-int meta
            (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "getMetaState"
              "(Ljava/lang/CharSequence;)I"
              text))
          meta)))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "getMetaState" "(Ljava/lang/CharSequence;I)I" :ret :jint
  :args ((text :jobject) (meta :jint))
  :access (:public :static :final)
  (block method
    (block break-1
      (let
        ((%switch-2 meta))
        (tagbody
          (dex-sparse-switch %switch-2 ((1) case-3) ((2) case-4) ((4) case-5) (:default case-6))
          case-3
          (return-from method
            (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "state"
              "(Ljava/lang/CharSequence;Ljava/lang/Object;II)I"
              text
              (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "CAP" "Ljava/lang/Object;")
              1
              2))
          case-4
          (return-from method
            (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "state"
              "(Ljava/lang/CharSequence;Ljava/lang/Object;II)I"
              text
              (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "ALT" "Ljava/lang/Object;")
              1
              2))
          case-5
          (return-from method
            (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "state"
              "(Ljava/lang/CharSequence;Ljava/lang/Object;II)I"
              text
              (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "SYM" "Ljava/lang/Object;")
              1
              2))
          case-6
          (return-from method 0))))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "adjustMetaAfterKeypress" "(Landroid/text/Spannable;)V"
  :ret :void
  :args ((content :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "adjust"
      "(Landroid/text/Spannable;Ljava/lang/Object;)V"
      content
      (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "CAP" "Ljava/lang/Object;"))
    (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "adjust"
      "(Landroid/text/Spannable;Ljava/lang/Object;)V"
      content
      (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "ALT" "Ljava/lang/Object;"))
    (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "adjust"
      "(Landroid/text/Spannable;Ljava/lang/Object;)V"
      content
      (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "SYM" "Ljava/lang/Object;"))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "adjust" "(Landroid/text/Spannable;Ljava/lang/Object;)V"
  :ret :void
  :args ((content :jobject) (what :jobject))
  :access (:private :static)
  (block method
    (let
      ((flags (dex-invoke-interface content "Landroid/text/Spannable;" "getSpanFlags" "(Ljava/lang/Object;)I" what)))
      (if
        (dex-if-eq flags (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "PRESSED" "I"))
        (dex-invoke-interface content "Landroid/text/Spannable;" "setSpan" "(Ljava/lang/Object;III)V" what 0 0
          (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "USED" "I"))
        (when
          (dex-if-eq flags (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "RELEASED" "I"))
          (dex-invoke-interface content "Landroid/text/Spannable;" "removeSpan" "(Ljava/lang/Object;)V" what))))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "isMetaTracker"
  "(Ljava/lang/CharSequence;Ljava/lang/Object;)Z"
  :ret :jboolean
  :args ((text :jobject) (what :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (or
          (or
            (dex-if-eq what
              (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "CAP" "Ljava/lang/Object;"))
            (dex-if-eq what
              (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "ALT" "Ljava/lang/Object;")))
          (dex-if-eq what
            (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "SYM" "Ljava/lang/Object;")))))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "resetMetaState" "(Landroid/text/Spannable;)V" :ret :void
  :args ((text :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-interface text "Landroid/text/Spannable;" "removeSpan" "(Ljava/lang/Object;)V"
      (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "CAP" "Ljava/lang/Object;"))
    (dex-invoke-interface text "Landroid/text/Spannable;" "removeSpan" "(Ljava/lang/Object;)V"
      (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "ALT" "Ljava/lang/Object;"))
    (dex-invoke-interface text "Landroid/text/Spannable;" "removeSpan" "(Ljava/lang/Object;)V"
      (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "SYM" "Ljava/lang/Object;"))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "resetLockedMeta" "(Landroid/text/Spannable;)V" :ret :void
  :args ((content :jobject))
  :access (:protected :static)
  (block method
    (let
      ((%array-3 (let ((%array-5 (dex-new-array "[Ljava/lang/Object;" 3))) (dex-aput-object %array-5 0 (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "CAP" "Ljava/lang/Object;")) (dex-aput-object %array-5 1 (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "ALT" "Ljava/lang/Object;")) (dex-aput-object %array-5 2 (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "SYM" "Ljava/lang/Object;")) %array-5))
        (%i-4 0)
        (what 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq what (dex-aget-object %array-3 %i-4))
          (block continue-2
            (when
              (dex-if-eq
                (dex-invoke-interface content "Landroid/text/Spannable;" "getSpanFlags" "(Ljava/lang/Object;)I"
                  what)
                (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "LOCKED" "I"))
              (dex-invoke-interface content "Landroid/text/Spannable;" "removeSpan" "(Ljava/lang/Object;)V"
                what)))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "tracker" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((key-code :jint))
  :access (:private :static)
  (block method
    (when
      (or
        (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_SHIFT_LEFT" "I"))
        (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_SHIFT_RIGHT" "I")))
      (return-from method
        (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "CAP" "Ljava/lang/Object;")))
    (when
      (or
        (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_ALT_LEFT" "I"))
        (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_ALT_RIGHT" "I")))
      (return-from method
        (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "ALT" "Ljava/lang/Object;")))
    (return-from method
      (if
        (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_SYM" "I"))
        (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "SYM" "Ljava/lang/Object;")
        0))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "onKeyDown"
  "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((view :jobject) (content :jobject) (key-code :jint) (event :jobject))
  :access (:public)
  (block method
    (let
      ((what (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "tracker" "(I)Ljava/lang/Object;" key-code)))
      (when (dex-if-eqz what) (return-from method 0))
      (let
        ((flags (dex-invoke-interface content "Landroid/text/Editable;" "getSpanFlags" "(Ljava/lang/Object;)I" what)))
        (if
          (dex-if-eq flags (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "RELEASED" "I"))
          (dex-invoke-interface content "Landroid/text/Editable;" "setSpan" "(Ljava/lang/Object;III)V" what 0 0
            (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "LOCKED" "I"))
          (if
            (dex-if-eq flags (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "LOCKED" "I"))
            (dex-invoke-interface content "Landroid/text/Editable;" "removeSpan" "(Ljava/lang/Object;)V" what)
            (when
              (and
                (dex-if-ne flags (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "PRESSED" "I"))
                (dex-if-ne flags (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "USED" "I")))
              (dex-invoke-interface content "Landroid/text/Editable;" "setSpan" "(Ljava/lang/Object;III)V" what
                0
                0
                (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "PRESSED" "I")))))
        (return-from method 1)))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "onKeyUp"
  "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((view :jobject) (content :jobject) (key-code :jint) (event :jobject))
  :access (:public)
  (block method
    (let
      ((what (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "tracker" "(I)Ljava/lang/Object;" key-code)))
      (when (dex-if-eqz what) (return-from method 0))
      (let
        ((flags (dex-invoke-interface content "Landroid/text/Editable;" "getSpanFlags" "(Ljava/lang/Object;)I" what)))
        (if
          (dex-if-eq flags (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "USED" "I"))
          (dex-invoke-interface content "Landroid/text/Editable;" "removeSpan" "(Ljava/lang/Object;)V" what)
          (when
            (dex-if-eq flags (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "PRESSED" "I"))
            (dex-invoke-interface content "Landroid/text/Editable;" "setSpan" "(Ljava/lang/Object;III)V" what 0
              0
              (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "RELEASED" "I"))))
        (return-from method 1)))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "clearMetaKeyState"
  "(Landroid/view/View;Landroid/text/Editable;I)V"
  :ret :void
  :args ((view :jobject) (content :jobject) (states :jint))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "clearMetaKeyState"
      "(Landroid/text/Editable;I)V"
      content
      states)))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "clearMetaKeyState" "(Landroid/text/Editable;I)V" :ret
  :void :args
  ((content :jobject) (states :jint))
  :access (:public :static)
  (block method
    (when
      (dex-if-nez
        (dex-and-int states (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "META_SHIFT_ON" "I")))
      (dex-invoke-interface content "Landroid/text/Editable;" "removeSpan" "(Ljava/lang/Object;)V"
        (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "CAP" "Ljava/lang/Object;")))
    (when
      (dex-if-nez
        (dex-and-int states (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "META_ALT_ON" "I")))
      (dex-invoke-interface content "Landroid/text/Editable;" "removeSpan" "(Ljava/lang/Object;)V"
        (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "ALT" "Ljava/lang/Object;")))
    (when
      (dex-if-nez
        (dex-and-int states (dex-sget "Landroid/text/method/MetaKeyKeyListener;" "META_SYM_ON" "I")))
      (dex-invoke-interface content "Landroid/text/Editable;" "removeSpan" "(Ljava/lang/Object;)V"
        (dex-sget-object "Landroid/text/method/MetaKeyKeyListener;" "SYM" "Ljava/lang/Object;")))))
(defjava "Landroid/text/method/MetaKeyKeyListener;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/method/MetaKeyKeyListener;" "CAP" "Ljava/lang/Object;"
      (let
        ((%new-1 (dex-new-instance "Landroid/text/NoCopySpan$Concrete;")))
        (dex-invoke-direct %new-1 "Landroid/text/NoCopySpan$Concrete;" "<init>" "()V")
        %new-1))
    (dex-sput-object "Landroid/text/method/MetaKeyKeyListener;" "ALT" "Ljava/lang/Object;"
      (let
        ((%new-2 (dex-new-instance "Landroid/text/NoCopySpan$Concrete;")))
        (dex-invoke-direct %new-2 "Landroid/text/NoCopySpan$Concrete;" "<init>" "()V")
        %new-2))
    (dex-sput-object "Landroid/text/method/MetaKeyKeyListener;" "SYM" "Ljava/lang/Object;"
      (let
        ((%new-3 (dex-new-instance "Landroid/text/NoCopySpan$Concrete;")))
        (dex-invoke-direct %new-3 "Landroid/text/NoCopySpan$Concrete;" "<init>" "()V")
        %new-3))))
(defjava-class "Landroid/text/method/MovementMethod;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/text/method/MovementMethod.java")
(defjava "Landroid/text/method/MovementMethod;" "canSelectArbitrarily" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/text/method/NumberKeyListener;" :super "Landroid/text/method/BaseKeyListener;"
  :interfaces ("Landroid/text/InputFilter;")
  :access (:public :abstract)
  :source "android/text/method/NumberKeyListener.java")
(defjava "Landroid/text/method/NumberKeyListener;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/text/method/BaseKeyListener;" "<init>" "()V")))
(defjava "Landroid/text/method/NumberKeyListener;" "getAcceptedChars" "()[C" :ret :jarray :args
  ()
  :access (:protected :abstract))
(defjava "Landroid/text/method/NumberKeyListener;" "lookup"
  "(Landroid/view/KeyEvent;Landroid/text/Spannable;)I"
  :ret :jint
  :args ((event :jobject) (content :jobject))
  :access (:protected)
  (block method
    (return-from method
      (dex-invoke-virtual event "Landroid/view/KeyEvent;" "getMatch" "([CI)C"
        (dex-invoke-virtual this "Landroid/text/method/NumberKeyListener;" "getAcceptedChars" "()[C")
        (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "getMetaState"
          "(Ljava/lang/CharSequence;Landroid/view/KeyEvent;)I"
          content
          event)))))
(defjava "Landroid/text/method/NumberKeyListener;" "ok" "([CC)Z" :ret :jboolean :args
  ((accept :jarray) (c :jchar))
  :access (:protected :static)
  (block method
    (let
      ((%array-3 accept) (%i-4 0) (a 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq a (dex-aget-char %array-3 %i-4))
          (block continue-2 (when (dex-if-eq a c) (return-from method 1)))
          (setq %i-4 (dex-add-int %i-4 1)))))
    (return-from method 0)))
(defjava "Landroid/text/method/NumberKeyListener;" "filter"
  "(Ljava/lang/CharSequence;IILandroid/text/Spanned;II)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((source :jobject) (start :jint) (end :jint) (dest :jobject) (dstart :jint) (dend :jint))
  :access (:public)
  (block method
    (let
      ((accept (dex-invoke-virtual this "Landroid/text/method/NumberKeyListener;" "getAcceptedChars" "()[C")))
      (let
        ((i start))
        (block break-1
          (loop
            (unless
              (and
                (dex-if-lt i end)
                (dex-if-nez
                  (dex-invoke-static "Landroid/text/method/NumberKeyListener;" "ok" "([CC)Z" accept
                    (dex-invoke-interface source "Ljava/lang/CharSequence;" "charAt" "(I)C" i))))
              (return-from break-1))
            (block continue-2 (setq i (dex-add-int i 1)))))
        (when (dex-if-eq i end) (return-from method 0))
        (when (dex-if-eq (dex-sub-int end start) 1) (return-from method (dex-const-string "")))
        (let
          ((filtered (let ((%new-4 (dex-new-instance "Landroid/text/SpannableStringBuilder;"))) (dex-invoke-direct %new-4 "Landroid/text/SpannableStringBuilder;" "<init>" "(Ljava/lang/CharSequence;II)V" source start end) %new-4)))
          (let*
            ((k (dex-sub-int (dex-sub-int end start) 1)))
            (block break-5
              (loop
                (unless (dex-if-ge k (dex-sub-int i start)) (return-from break-5))
                (block continue-6
                  (when
                    (not
                      (dex-if-nez
                        (dex-invoke-static "Landroid/text/method/NumberKeyListener;" "ok" "([CC)Z" accept
                          (dex-invoke-interface source "Ljava/lang/CharSequence;" "charAt" "(I)C"
                            (dex-add-int start k)))))
                    (dex-invoke-virtual filtered "Landroid/text/SpannableStringBuilder;" "delete"
                      "(II)Landroid/text/SpannableStringBuilder;"
                      k
                      (dex-add-int k 1))))
                (setq k (dex-sub-int k 1)))))
          (return-from method filtered))))))
(defjava "Landroid/text/method/NumberKeyListener;" "onKeyDown"
  "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((view :jobject) (content :jobject) (key-code :jint) (event :jobject))
  :access (:public)
  (block method
    (let
      ((a (dex-invoke-static "Landroid/text/Selection;" "getSelectionStart" "(Ljava/lang/CharSequence;)I" content)))
      (let
        ((b (dex-invoke-static "Landroid/text/Selection;" "getSelectionEnd" "(Ljava/lang/CharSequence;)I" content)))
        (let
          ((start (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0 (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" a b))))
          (let
            ((end (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0 (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" a b))))
            (let
              ((c (if (dex-if-nez event) (dex-invoke-virtual this "Landroid/text/method/NumberKeyListener;" "lookup" "(Landroid/view/KeyEvent;Landroid/text/Spannable;)I" event content) 0)))
              (when
                (and
                  (dex-if-nez c)
                  (dex-if-nez
                    (dex-invoke-static "Landroid/text/method/NumberKeyListener;" "ok" "([CC)Z"
                      (dex-invoke-virtual this "Landroid/text/method/NumberKeyListener;" "getAcceptedChars"
                        "()[C")
                      (dex-int-to-char c))))
                (progn
                  (dex-invoke-interface content "Landroid/text/Editable;" "replace"
                    "(IILjava/lang/CharSequence;)Landroid/text/Editable;"
                    start
                    end
                    (dex-invoke-static "Ljava/lang/String;" "valueOf" "(C)Ljava/lang/String;"
                      (dex-int-to-char c)))
                  (dex-invoke-static "Landroid/text/method/MetaKeyKeyListener;" "adjustMetaAfterKeypress"
                    "(Landroid/text/Spannable;)V"
                    content)
                  (return-from method 1)))
              (return-from method
                (dex-invoke-super this "Landroid/text/method/BaseKeyListener;" "onKeyDown"
                  "(Landroid/view/View;Landroid/text/Editable;ILandroid/view/KeyEvent;)Z"
                  view
                  content
                  key-code
                  event)))))))))
(defjava-class "Landroid/text/method/PasswordTransformationMethod;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/method/TransformationMethod;" "Landroid/text/TextWatcher;")
  :access (:public)
  :source "android/text/method/PasswordTransformationMethod.java")
(defjava-field "Landroid/text/method/PasswordTransformationMethod;" "DOT" "C" :type :jchar :access
  (:private :static :final)
  :value 8226)
(defjava-field "Landroid/text/method/PasswordTransformationMethod;" "instance"
  "Landroid/text/method/PasswordTransformationMethod;"
  :type :jobject
  :access (:private :static))
(defjava "Landroid/text/method/PasswordTransformationMethod;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/method/PasswordTransformationMethod;" "getInstance"
  "()Landroid/text/method/PasswordTransformationMethod;"
  :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz
        (dex-sget-object "Landroid/text/method/PasswordTransformationMethod;" "instance"
          "Landroid/text/method/PasswordTransformationMethod;"))
      (dex-sput-object "Landroid/text/method/PasswordTransformationMethod;" "instance"
        "Landroid/text/method/PasswordTransformationMethod;"
        (let
          ((%new-1 (dex-new-instance "Landroid/text/method/PasswordTransformationMethod;")))
          (dex-invoke-direct %new-1 "Landroid/text/method/PasswordTransformationMethod;" "<init>" "()V")
          %new-1)))
    (return-from method
      (dex-sget-object "Landroid/text/method/PasswordTransformationMethod;" "instance"
        "Landroid/text/method/PasswordTransformationMethod;"))))
(defjava "Landroid/text/method/PasswordTransformationMethod;" "getTransformation"
  "(Ljava/lang/CharSequence;Landroid/view/View;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((source :jobject) (view :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/text/method/PasswordTransformationMethod$Dots;")))
        (dex-invoke-direct %new-1 "Landroid/text/method/PasswordTransformationMethod$Dots;" "<init>"
          "(Ljava/lang/CharSequence;)V"
          source)
        %new-1))))
(defjava "Landroid/text/method/PasswordTransformationMethod;" "onFocusChanged"
  "(Landroid/view/View;Ljava/lang/CharSequence;ZILandroid/graphics/Rect;)V"
  :ret :void
  :args ((view :jobject)
          (source-text :jobject)
          (focused :jboolean)
          (direction :jint)
          (previously-focused-rect :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/text/method/PasswordTransformationMethod;" "beforeTextChanged"
  "(Ljava/lang/CharSequence;III)V"
  :ret :void
  :args ((s :jobject) (start :jint) (count :jint) (after :jint))
  :access (:public)
  (block method))
(defjava "Landroid/text/method/PasswordTransformationMethod;" "onTextChanged" "(Ljava/lang/CharSequence;III)V"
  :ret :void
  :args ((s :jobject) (start :jint) (before :jint) (count :jint))
  :access (:public)
  (block method))
(defjava "Landroid/text/method/PasswordTransformationMethod;" "afterTextChanged" "(Landroid/text/Editable;)V"
  :ret :void
  :args ((s :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/text/method/PasswordTransformationMethod$Dots;" :super "Ljava/lang/Object;"
  :interfaces ("Ljava/lang/CharSequence;" "Landroid/text/GetChars;")
  :access (:private :static :final)
  :source "android/text/method/PasswordTransformationMethod.java"
  :outer "Landroid/text/method/PasswordTransformationMethod;")
(defjava-field "Landroid/text/method/PasswordTransformationMethod$Dots;" "source" "Ljava/lang/CharSequence;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/text/method/PasswordTransformationMethod$Dots;" "<init>" "(Ljava/lang/CharSequence;)V" :ret
  :void :args
  ((source :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/method/PasswordTransformationMethod$Dots;" "source"
      "Ljava/lang/CharSequence;"
      source)))
(defjava "Landroid/text/method/PasswordTransformationMethod$Dots;" "length" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/text/method/PasswordTransformationMethod$Dots;" "source"
          "Ljava/lang/CharSequence;")
        "Ljava/lang/CharSequence;"
        "length"
        "()I"))))
(defjava "Landroid/text/method/PasswordTransformationMethod$Dots;" "charAt" "(I)C" :ret :jchar :args
  ((i :jint))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/text/method/PasswordTransformationMethod$Dots;" "source"
        "Ljava/lang/CharSequence;")
      "Ljava/lang/CharSequence;"
      "charAt"
      "(I)C"
      i)
    (return-from method (dex-sget-char "Landroid/text/method/PasswordTransformationMethod;" "DOT" "C"))))
(defjava "Landroid/text/method/PasswordTransformationMethod$Dots;" "subSequence" "(II)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((start :jint) (end :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-static "Ljava/lang/String;" "valueOf" "(C)Ljava/lang/String;"
          (dex-sget-char "Landroid/text/method/PasswordTransformationMethod;" "DOT" "C"))
        "Ljava/lang/String;"
        "repeat"
        "(I)Ljava/lang/String;"
        (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0 (dex-sub-int end start))))))
(defjava "Landroid/text/method/PasswordTransformationMethod$Dots;" "toString" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-invoke-virtual this "Landroid/text/method/PasswordTransformationMethod$Dots;" "subSequence"
          "(II)Ljava/lang/CharSequence;"
          0
          (dex-invoke-virtual this "Landroid/text/method/PasswordTransformationMethod$Dots;" "length" "()I"))
        "Ljava/lang/CharSequence;"
        "toString"
        "()Ljava/lang/String;"))))
(defjava "Landroid/text/method/PasswordTransformationMethod$Dots;" "getChars" "(II[CI)V" :ret :void :args
  ((start :jint) (end :jint) (dest :jarray) (off :jint))
  :access (:public)
  (block method
    (dex-invoke-static "Ljava/util/Arrays;" "fill" "([CIIC)V" dest off
      (dex-sub-int (dex-add-int off end) start)
      (dex-sget-char "Landroid/text/method/PasswordTransformationMethod;" "DOT" "C"))))
(defjava-class "Landroid/text/method/ReplacementTransformationMethod;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/method/TransformationMethod;")
  :access (:public :abstract)
  :source "android/text/method/ReplacementTransformationMethod.java")
(defjava "Landroid/text/method/ReplacementTransformationMethod;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/method/ReplacementTransformationMethod;" "getOriginal" "()[C" :ret :jarray :args
  ()
  :access (:protected :abstract))
(defjava "Landroid/text/method/ReplacementTransformationMethod;" "getReplacement" "()[C" :ret :jarray :args
  ()
  :access (:protected :abstract))
(defjava "Landroid/text/method/ReplacementTransformationMethod;" "getTransformation"
  "(Ljava/lang/CharSequence;Landroid/view/View;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((source :jobject) (v :jobject))
  :access (:public)
  (block method
    (let
      ((original (dex-invoke-virtual this "Landroid/text/method/ReplacementTransformationMethod;" "getOriginal" "()[C")))
      (let
        ((replacement (dex-invoke-virtual this "Landroid/text/method/ReplacementTransformationMethod;" "getReplacement" "()[C")))
        (let
          ((chars (dex-invoke-virtual (dex-invoke-interface source "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;") "Ljava/lang/String;" "toCharArray" "()[C")))
          (let
            ((changed 0))
            (let*
              ((i 0))
              (block break-1
                (loop
                  (unless (dex-if-lt i (dex-array-length chars)) (return-from break-1))
                  (block continue-2
                    (let*
                      ((k 0))
                      (block break-3
                        (loop
                          (unless (dex-if-lt k (dex-array-length original)) (return-from break-3))
                          (block continue-4
                            (when
                              (dex-if-eq (dex-aget-char chars i) (dex-aget-char original k))
                              (progn
                                (let*
                                  ((%array-5 chars) (%index-6 i))
                                  (dex-aput-char %array-5 %index-6 (dex-aget-char replacement k)))
                                (setq changed 1)
                                (return-from break-3))))
                          (setq k (dex-add-int k 1))))))
                  (setq i (dex-add-int i 1)))))
            (when (not (dex-if-nez changed)) (return-from method source))
            (when
              (not (dex-if-nez (dex-instance-of source "Landroid/text/Spanned;")))
              (return-from method
                (let
                  ((%new-9 (dex-new-instance "Ljava/lang/String;")))
                  (dex-invoke-direct %new-9 "Ljava/lang/String;" "<init>" "([C)V" chars)
                  %new-9)))
            (let
              ((out (let ((%new-10 (dex-new-instance "Landroid/text/SpannableStringBuilder;"))) (dex-invoke-direct %new-10 "Landroid/text/SpannableStringBuilder;" "<init>" "(Ljava/lang/CharSequence;)V" source) %new-10)))
              (let*
                ((i-2 0))
                (block break-11
                  (loop
                    (unless (dex-if-lt i-2 (dex-array-length chars)) (return-from break-11))
                    (block continue-12
                      (when
                        (dex-if-ne
                          (dex-aget-char chars i-2)
                          (dex-invoke-interface source "Ljava/lang/CharSequence;" "charAt" "(I)C" i-2))
                        (dex-invoke-virtual out "Landroid/text/SpannableStringBuilder;" "replace"
                          "(IILjava/lang/CharSequence;)Landroid/text/SpannableStringBuilder;"
                          i-2
                          (dex-add-int i-2 1)
                          (dex-invoke-static "Ljava/lang/String;" "valueOf" "(C)Ljava/lang/String;"
                            (dex-aget-char chars i-2)))))
                    (setq i-2 (dex-add-int i-2 1)))))
              (return-from method out))))))))
(defjava "Landroid/text/method/ReplacementTransformationMethod;" "onFocusChanged"
  "(Landroid/view/View;Ljava/lang/CharSequence;ZILandroid/graphics/Rect;)V"
  :ret :void
  :args ((view :jobject)
          (source-text :jobject)
          (focused :jboolean)
          (direction :jint)
          (previously-focused-rect :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/text/method/SingleLineTransformationMethod;" :super
  "Landroid/text/method/ReplacementTransformationMethod;"
  :access (:public)
  :source "android/text/method/SingleLineTransformationMethod.java")
(defjava-field "Landroid/text/method/SingleLineTransformationMethod;" "ORIGINAL" "[C" :type :jarray :access
  (:private :static :final))
(defjava-field "Landroid/text/method/SingleLineTransformationMethod;" "REPLACEMENT" "[C" :type :jarray :access
  (:private :static :final))
(defjava-field "Landroid/text/method/SingleLineTransformationMethod;" "instance"
  "Landroid/text/method/SingleLineTransformationMethod;"
  :type :jobject
  :access (:private :static))
(defjava "Landroid/text/method/SingleLineTransformationMethod;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/method/ReplacementTransformationMethod;" "<init>" "()V")))
(defjava "Landroid/text/method/SingleLineTransformationMethod;" "getInstance"
  "()Landroid/text/method/SingleLineTransformationMethod;"
  :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz
        (dex-sget-object "Landroid/text/method/SingleLineTransformationMethod;" "instance"
          "Landroid/text/method/SingleLineTransformationMethod;"))
      (dex-sput-object "Landroid/text/method/SingleLineTransformationMethod;" "instance"
        "Landroid/text/method/SingleLineTransformationMethod;"
        (let
          ((%new-1 (dex-new-instance "Landroid/text/method/SingleLineTransformationMethod;")))
          (dex-invoke-direct %new-1 "Landroid/text/method/SingleLineTransformationMethod;" "<init>" "()V")
          %new-1)))
    (return-from method
      (dex-sget-object "Landroid/text/method/SingleLineTransformationMethod;" "instance"
        "Landroid/text/method/SingleLineTransformationMethod;"))))
(defjava "Landroid/text/method/SingleLineTransformationMethod;" "getOriginal" "()[C" :ret :jarray :args
  ()
  :access (:protected)
  (block method
    (return-from method
      (dex-sget-object "Landroid/text/method/SingleLineTransformationMethod;" "ORIGINAL" "[C"))))
(defjava "Landroid/text/method/SingleLineTransformationMethod;" "getReplacement" "()[C" :ret :jarray :args
  ()
  :access (:protected)
  (block method
    (return-from method
      (dex-sget-object "Landroid/text/method/SingleLineTransformationMethod;" "REPLACEMENT" "[C"))))
(defjava "Landroid/text/method/SingleLineTransformationMethod;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/method/SingleLineTransformationMethod;" "ORIGINAL" "[C"
      (let
        ((%array-1 (dex-new-array "[C" 2)))
        (dex-aput-char %array-1 0 10)
        (dex-aput-char %array-1 1 13)
        %array-1))
    (dex-sput-object "Landroid/text/method/SingleLineTransformationMethod;" "REPLACEMENT" "[C"
      (let
        ((%array-2 (dex-new-array "[C" 2)))
        (dex-aput-char %array-2 0 32)
        (dex-aput-char %array-2 1 65279)
        %array-2))))
(defjava-class "Landroid/text/method/TransformationMethod;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/text/method/TransformationMethod.java")
(defjava "Landroid/text/method/TransformationMethod;" "getTransformation"
  "(Ljava/lang/CharSequence;Landroid/view/View;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((source :jobject) (view :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/method/TransformationMethod;" "onFocusChanged"
  "(Landroid/view/View;Ljava/lang/CharSequence;ZILandroid/graphics/Rect;)V"
  :ret :void
  :args ((view :jobject)
          (source-text :jobject)
          (focused :jboolean)
          (direction :jint)
          (previously-focused-rect :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/text/style/AbsoluteSizeSpan;" :super "Landroid/text/style/MetricAffectingSpan;"
  :access (:public)
  :source "android/text/style/AbsoluteSizeSpan.java")
(defjava-field "Landroid/text/style/AbsoluteSizeSpan;" "size" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/text/style/AbsoluteSizeSpan;" "dip" "Z" :type :jboolean :access (:private :final))
(defjava "Landroid/text/style/AbsoluteSizeSpan;" "<init>" "(I)V" :ret :void :args
  ((size :jint))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/text/style/AbsoluteSizeSpan;" "<init>" "(IZ)V" size 0)))
(defjava "Landroid/text/style/AbsoluteSizeSpan;" "<init>" "(IZ)V" :ret :void :args
  ((size :jint) (dip :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")
    (dex-iput this "Landroid/text/style/AbsoluteSizeSpan;" "size" "I" size)
    (dex-iput-boolean this "Landroid/text/style/AbsoluteSizeSpan;" "dip" "Z" dip)))
(defjava "Landroid/text/style/AbsoluteSizeSpan;" "getSize" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/style/AbsoluteSizeSpan;" "size" "I"))))
(defjava "Landroid/text/style/AbsoluteSizeSpan;" "getDip" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/text/style/AbsoluteSizeSpan;" "dip" "Z"))))
(defjava "Landroid/text/style/AbsoluteSizeSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((ds :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/text/style/AbsoluteSizeSpan;" "updateMeasureState"
      "(Landroid/text/TextPaint;)V"
      ds)))
(defjava "Landroid/text/style/AbsoluteSizeSpan;" "updateMeasureState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((ds :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual ds "Landroid/text/TextPaint;" "setTextSize" "(F)V"
      (if
        (dex-if-nez (dex-iget-boolean this "Landroid/text/style/AbsoluteSizeSpan;" "dip" "Z"))
        (dex-mul-float
          (dex-int-to-float (dex-iget this "Landroid/text/style/AbsoluteSizeSpan;" "size" "I"))
          (dex-iget ds "Landroid/text/TextPaint;" "density" "F"))
        (dex-int-to-float (dex-iget this "Landroid/text/style/AbsoluteSizeSpan;" "size" "I"))))))
(defjava-class "Landroid/text/style/BackgroundColorSpan;" :super "Landroid/text/style/CharacterStyle;"
  :interfaces ("Landroid/text/style/UpdateAppearance;")
  :access (:public)
  :source "android/text/style/BackgroundColorSpan.java")
(defjava-field "Landroid/text/style/BackgroundColorSpan;" "color" "I" :type :jint :access (:private :final))
(defjava "Landroid/text/style/BackgroundColorSpan;" "<init>" "(I)V" :ret :void :args
  ((color :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/CharacterStyle;" "<init>" "()V")
    (dex-iput this "Landroid/text/style/BackgroundColorSpan;" "color" "I" color)))
(defjava "Landroid/text/style/BackgroundColorSpan;" "getBackgroundColor" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/style/BackgroundColorSpan;" "color" "I"))))
(defjava "Landroid/text/style/BackgroundColorSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((tp :jobject))
  :access (:public)
  (block method
    (dex-iput tp "Landroid/text/TextPaint;" "bgColor" "I"
      (dex-iget this "Landroid/text/style/BackgroundColorSpan;" "color" "I"))))
(defjava-class "Landroid/text/style/CharacterStyle;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/text/style/CharacterStyle.java")
(defjava "Landroid/text/style/CharacterStyle;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/style/CharacterStyle;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((tp :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/style/CharacterStyle;" "wrap"
  "(Landroid/text/style/CharacterStyle;)Landroid/text/style/CharacterStyle;"
  :ret :jobject
  :args ((cs :jobject))
  :access (:public :static)
  (block method (return-from method cs)))
(defjava "Landroid/text/style/CharacterStyle;" "getUnderlying" "()Landroid/text/style/CharacterStyle;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method this)))
(defjava-class "Landroid/text/style/ClickableSpan;" :super "Landroid/text/style/CharacterStyle;" :interfaces
  ("Landroid/text/style/UpdateAppearance;")
  :access (:public :abstract)
  :source "android/text/style/ClickableSpan.java")
(defjava-field "Landroid/text/style/ClickableSpan;" "nextId" "I" :type :jint :access (:private :static))
(defjava-field "Landroid/text/style/ClickableSpan;" "id" "I" :type :jint :access (:private :final))
(defjava "Landroid/text/style/ClickableSpan;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/CharacterStyle;" "<init>" "()V")
    (dex-iput this "Landroid/text/style/ClickableSpan;" "id" "I"
      (let*
        ((%old-1 (dex-sget "Landroid/text/style/ClickableSpan;" "nextId" "I"))
          (%new-2 (dex-add-int %old-1 1)))
        (dex-sput "Landroid/text/style/ClickableSpan;" "nextId" "I" %new-2)
        %old-1))))
(defjava "Landroid/text/style/ClickableSpan;" "onClick" "(Landroid/view/View;)V" :ret :void :args
  ((widget :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/style/ClickableSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((ds :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual ds "Landroid/text/TextPaint;" "setColor" "(I)V"
      (dex-iget ds "Landroid/text/TextPaint;" "linkColor" "I"))
    (dex-invoke-virtual ds "Landroid/text/TextPaint;" "setUnderlineText" "(Z)V" 1)))
(defjava "Landroid/text/style/ClickableSpan;" "getId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/style/ClickableSpan;" "id" "I"))))
(defjava-class "Landroid/text/style/DynamicDrawableSpan;" :super "Landroid/text/style/ReplacementSpan;" :access
  (:public :abstract)
  :source "android/text/style/DynamicDrawableSpan.java")
(defjava-field "Landroid/text/style/DynamicDrawableSpan;" "ALIGN_BOTTOM" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/text/style/DynamicDrawableSpan;" "ALIGN_BASELINE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/style/DynamicDrawableSpan;" "ALIGN_CENTER" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/text/style/DynamicDrawableSpan;" "mVerticalAlignment" "I" :type :jint :access
  (:protected :final))
(defjava "Landroid/text/style/DynamicDrawableSpan;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/ReplacementSpan;" "<init>" "()V")
    (dex-iput this "Landroid/text/style/DynamicDrawableSpan;" "mVerticalAlignment" "I"
      (dex-sget "Landroid/text/style/DynamicDrawableSpan;" "ALIGN_BOTTOM" "I"))))
(defjava "Landroid/text/style/DynamicDrawableSpan;" "<init>" "(I)V" :ret :void :args
  ((vertical-alignment :jint))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/ReplacementSpan;" "<init>" "()V")
    (dex-iput this "Landroid/text/style/DynamicDrawableSpan;" "mVerticalAlignment" "I" vertical-alignment)))
(defjava "Landroid/text/style/DynamicDrawableSpan;" "getVerticalAlignment" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/text/style/DynamicDrawableSpan;" "mVerticalAlignment" "I"))))
(defjava "Landroid/text/style/DynamicDrawableSpan;" "getDrawable" "()Landroid/graphics/drawable/Drawable;" :ret
  :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/text/style/DynamicDrawableSpan;" "getSize"
  "(Landroid/graphics/Paint;Ljava/lang/CharSequence;IILandroid/graphics/Paint$FontMetricsInt;)I"
  :ret :jint
  :args ((paint :jobject) (text :jobject) (start :jint) (end :jint) (fm :jobject))
  :access (:public)
  (block method
    (let
      ((rect (dex-invoke-virtual (dex-invoke-virtual this "Landroid/text/style/DynamicDrawableSpan;" "getDrawable" "()Landroid/graphics/drawable/Drawable;") "Landroid/graphics/drawable/Drawable;" "getBounds" "()Landroid/graphics/Rect;")))
      (when
        (dex-if-nez fm)
        (progn
          (dex-iput fm "Landroid/graphics/Paint$FontMetricsInt;" "ascent" "I"
            (dex-neg-int (dex-iget rect "Landroid/graphics/Rect;" "bottom" "I")))
          (dex-iput fm "Landroid/graphics/Paint$FontMetricsInt;" "descent" "I" 0)
          (dex-iput fm "Landroid/graphics/Paint$FontMetricsInt;" "top" "I"
            (dex-iget fm "Landroid/graphics/Paint$FontMetricsInt;" "ascent" "I"))
          (dex-iput fm "Landroid/graphics/Paint$FontMetricsInt;" "bottom" "I" 0)))
      (return-from method (dex-iget rect "Landroid/graphics/Rect;" "right" "I")))))
(defjava "Landroid/text/style/DynamicDrawableSpan;" "draw"
  "(Landroid/graphics/Canvas;Ljava/lang/CharSequence;IIFIIILandroid/graphics/Paint;)V"
  :ret :void
  :args ((canvas :jobject)
          (text :jobject)
          (start :jint)
          (end :jint)
          (x :jfloat)
          (top :jint)
          (y :jint)
          (bottom :jint)
          (paint :jobject))
  :access (:public)
  (block method
    (let
      ((b (dex-invoke-virtual this "Landroid/text/style/DynamicDrawableSpan;" "getDrawable" "()Landroid/graphics/drawable/Drawable;")))
      (let
        ((h (dex-invoke-virtual (dex-invoke-virtual b "Landroid/graphics/drawable/Drawable;" "getBounds" "()Landroid/graphics/Rect;") "Landroid/graphics/Rect;" "height" "()I")))
        (let
          ((trans-y (dex-sub-int bottom (dex-iget (dex-invoke-virtual b "Landroid/graphics/drawable/Drawable;" "getBounds" "()Landroid/graphics/Rect;") "Landroid/graphics/Rect;" "bottom" "I"))))
          (if
            (dex-if-eq
              (dex-iget this "Landroid/text/style/DynamicDrawableSpan;" "mVerticalAlignment" "I")
              (dex-sget "Landroid/text/style/DynamicDrawableSpan;" "ALIGN_BASELINE" "I"))
            (setq trans-y
              (dex-sub-int trans-y
                (dex-iget
                  (dex-invoke-virtual paint "Landroid/graphics/Paint;" "getFontMetricsInt"
                    "()Landroid/graphics/Paint$FontMetricsInt;")
                  "Landroid/graphics/Paint$FontMetricsInt;"
                  "descent"
                  "I")))
            (when
              (dex-if-eq
                (dex-iget this "Landroid/text/style/DynamicDrawableSpan;" "mVerticalAlignment" "I")
                (dex-sget "Landroid/text/style/DynamicDrawableSpan;" "ALIGN_CENTER" "I"))
              (setq trans-y
                (dex-sub-int (dex-add-int top (dex-div-int (dex-sub-int bottom top) 2)) (dex-div-int h 2)))))
          (let
            ((save (dex-invoke-virtual canvas "Landroid/graphics/Canvas;" "save" "()I")))
            (dex-invoke-virtual canvas "Landroid/graphics/Canvas;" "translate" "(FF)V" x
              (dex-int-to-float trans-y))
            (dex-invoke-virtual b "Landroid/graphics/drawable/Drawable;" "draw" "(Landroid/graphics/Canvas;)V"
              canvas)
            (dex-invoke-virtual canvas "Landroid/graphics/Canvas;" "restoreToCount" "(I)V" save)))))))
(defjava-class "Landroid/text/style/ForegroundColorSpan;" :super "Landroid/text/style/CharacterStyle;"
  :interfaces ("Landroid/text/style/UpdateAppearance;")
  :access (:public)
  :source "android/text/style/ForegroundColorSpan.java")
(defjava-field "Landroid/text/style/ForegroundColorSpan;" "color" "I" :type :jint :access (:private :final))
(defjava "Landroid/text/style/ForegroundColorSpan;" "<init>" "(I)V" :ret :void :args
  ((color :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/CharacterStyle;" "<init>" "()V")
    (dex-iput this "Landroid/text/style/ForegroundColorSpan;" "color" "I" color)))
(defjava "Landroid/text/style/ForegroundColorSpan;" "getForegroundColor" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/style/ForegroundColorSpan;" "color" "I"))))
(defjava "Landroid/text/style/ForegroundColorSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((tp :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual tp "Landroid/text/TextPaint;" "setColor" "(I)V"
      (dex-iget this "Landroid/text/style/ForegroundColorSpan;" "color" "I"))))
(defjava-class "Landroid/text/style/ImageSpan;" :super "Landroid/text/style/DynamicDrawableSpan;" :access
  (:public)
  :source "android/text/style/ImageSpan.java")
(defjava-field "Landroid/text/style/ImageSpan;" "drawable" "Landroid/graphics/drawable/Drawable;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/text/style/ImageSpan;" "source" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/text/style/ImageSpan;" "<init>" "(Landroid/graphics/drawable/Drawable;)V" :ret :void :args
  ((drawable :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/ImageSpan;" "<init>"
      "(Landroid/graphics/drawable/Drawable;I)V"
      drawable
      (dex-sget "Landroid/text/style/DynamicDrawableSpan;" "ALIGN_BOTTOM" "I"))))
(defjava "Landroid/text/style/ImageSpan;" "<init>" "(Landroid/graphics/drawable/Drawable;I)V" :ret :void :args
  ((drawable :jobject) (vertical-alignment :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/ImageSpan;" "<init>"
      "(Landroid/graphics/drawable/Drawable;Ljava/lang/String;I)V"
      drawable
      0
      vertical-alignment)))
(defjava "Landroid/text/style/ImageSpan;" "<init>" "(Landroid/graphics/drawable/Drawable;Ljava/lang/String;)V"
  :ret :void
  :args ((drawable :jobject) (source :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/ImageSpan;" "<init>"
      "(Landroid/graphics/drawable/Drawable;Ljava/lang/String;I)V"
      drawable
      source
      (dex-sget "Landroid/text/style/DynamicDrawableSpan;" "ALIGN_BOTTOM" "I"))))
(defjava "Landroid/text/style/ImageSpan;" "<init>" "(Landroid/graphics/drawable/Drawable;Ljava/lang/String;I)V"
  :ret :void
  :args ((drawable :jobject) (source :jstring) (vertical-alignment :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/DynamicDrawableSpan;" "<init>" "(I)V" vertical-alignment)
    (dex-iput-object this "Landroid/text/style/ImageSpan;" "drawable" "Landroid/graphics/drawable/Drawable;"
      drawable)
    (dex-iput-object this "Landroid/text/style/ImageSpan;" "source" "Ljava/lang/String;" source)))
(defjava "Landroid/text/style/ImageSpan;" "<init>" "(Landroid/content/Context;Landroid/graphics/Bitmap;)V" :ret
  :void :args
  ((context :jobject) (bitmap :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/ImageSpan;" "<init>"
      "(Landroid/content/Context;Landroid/graphics/Bitmap;I)V"
      context
      bitmap
      (dex-sget "Landroid/text/style/DynamicDrawableSpan;" "ALIGN_BOTTOM" "I"))))
(defjava "Landroid/text/style/ImageSpan;" "<init>" "(Landroid/content/Context;Landroid/graphics/Bitmap;I)V"
  :ret :void
  :args ((context :jobject) (bitmap :jobject) (vertical-alignment :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/ImageSpan;" "<init>"
      "(Landroid/graphics/drawable/Drawable;I)V"
      (dex-invoke-static "Landroid/text/style/ImageSpan;" "bitmapDrawable"
        "(Landroid/content/Context;Landroid/graphics/Bitmap;)Landroid/graphics/drawable/Drawable;"
        context
        bitmap)
      vertical-alignment)))
(defjava "Landroid/text/style/ImageSpan;" "bitmapDrawable"
  "(Landroid/content/Context;Landroid/graphics/Bitmap;)Landroid/graphics/drawable/Drawable;"
  :ret :jobject
  :args ((context :jobject) (bitmap :jobject))
  :access (:private :static)
  (block method
    (let
      ((d (let ((%new-1 (dex-new-instance "Landroid/graphics/drawable/BitmapDrawable;"))) (dex-invoke-direct %new-1 "Landroid/graphics/drawable/BitmapDrawable;" "<init>" "(Landroid/content/res/Resources;Landroid/graphics/Bitmap;)V" (if (dex-if-nez context) (dex-invoke-virtual context "Landroid/content/Context;" "getResources" "()Landroid/content/res/Resources;") 0) bitmap) %new-1)))
      (dex-invoke-virtual d "Landroid/graphics/drawable/BitmapDrawable;" "setBounds" "(IIII)V" 0 0
        (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0
          (dex-invoke-virtual d "Landroid/graphics/drawable/BitmapDrawable;" "getIntrinsicWidth" "()I"))
        (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0
          (dex-invoke-virtual d "Landroid/graphics/drawable/BitmapDrawable;" "getIntrinsicHeight" "()I")))
      (return-from method d))))
(defjava "Landroid/text/style/ImageSpan;" "getDrawable" "()Landroid/graphics/drawable/Drawable;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/style/ImageSpan;" "drawable" "Landroid/graphics/drawable/Drawable;"))))
(defjava "Landroid/text/style/ImageSpan;" "getSource" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/text/style/ImageSpan;" "source" "Ljava/lang/String;"))))
(defjava-class "Landroid/text/style/LeadingMarginSpan;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/style/ParagraphStyle;")
  :access (:public :abstract :interface)
  :source "android/text/style/LeadingMarginSpan.java")
(defjava "Landroid/text/style/LeadingMarginSpan;" "getLeadingMargin" "(Z)I" :ret :jint :args
  ((first :jboolean))
  :access (:public :abstract))
(defjava "Landroid/text/style/LeadingMarginSpan;" "drawLeadingMargin"
  "(Landroid/graphics/Canvas;Landroid/graphics/Paint;IIIIILjava/lang/CharSequence;IIZLandroid/text/Layout;)V"
  :ret :void
  :args ((c :jobject)
          (p :jobject)
          (x :jint)
          (dir :jint)
          (top :jint)
          (baseline :jint)
          (bottom :jint)
          (text :jobject)
          (start :jint)
          (end :jint)
          (first :jboolean)
          (layout :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/text/style/LeadingMarginSpan$LeadingMarginSpan2;" :super "Ljava/lang/Object;"
  :interfaces ("Landroid/text/style/LeadingMarginSpan;" "Landroid/text/style/WrapTogetherSpan;")
  :access (:public :static :abstract :interface)
  :source "android/text/style/LeadingMarginSpan.java"
  :outer "Landroid/text/style/LeadingMarginSpan;")
(defjava "Landroid/text/style/LeadingMarginSpan$LeadingMarginSpan2;" "getLeadingMarginLineCount" "()I" :ret
  :jint :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/text/style/LeadingMarginSpan$Standard;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/style/LeadingMarginSpan;")
  :access (:public :static)
  :source "android/text/style/LeadingMarginSpan.java"
  :outer "Landroid/text/style/LeadingMarginSpan;")
(defjava-field "Landroid/text/style/LeadingMarginSpan$Standard;" "first" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/text/style/LeadingMarginSpan$Standard;" "rest" "I" :type :jint :access
  (:private :final))
(defjava "Landroid/text/style/LeadingMarginSpan$Standard;" "<init>" "(II)V" :ret :void :args
  ((first :jint) (rest :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/text/style/LeadingMarginSpan$Standard;" "first" "I" first)
    (dex-iput this "Landroid/text/style/LeadingMarginSpan$Standard;" "rest" "I" rest)))
(defjava "Landroid/text/style/LeadingMarginSpan$Standard;" "<init>" "(I)V" :ret :void :args
  ((every :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/LeadingMarginSpan$Standard;" "<init>" "(II)V" every every)))
(defjava "Landroid/text/style/LeadingMarginSpan$Standard;" "getLeadingMargin" "(Z)I" :ret :jint :args
  ((first :jboolean))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez first)
        (dex-iget this "Landroid/text/style/LeadingMarginSpan$Standard;" "first" "I")
        (dex-iget this "Landroid/text/style/LeadingMarginSpan$Standard;" "rest" "I")))))
(defjava "Landroid/text/style/LeadingMarginSpan$Standard;" "drawLeadingMargin"
  "(Landroid/graphics/Canvas;Landroid/graphics/Paint;IIIIILjava/lang/CharSequence;IIZLandroid/text/Layout;)V"
  :ret :void
  :args ((c :jobject)
          (p :jobject)
          (x :jint)
          (dir :jint)
          (top :jint)
          (baseline :jint)
          (bottom :jint)
          (text :jobject)
          (start :jint)
          (end :jint)
          (first :jboolean)
          (layout :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/text/style/LineHeightSpan;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/style/ParagraphStyle;" "Landroid/text/style/WrapTogetherSpan;")
  :access (:public :abstract :interface)
  :source "android/text/style/LineHeightSpan.java")
(defjava "Landroid/text/style/LineHeightSpan;" "chooseHeight"
  "(Ljava/lang/CharSequence;IIIILandroid/graphics/Paint$FontMetricsInt;)V"
  :ret :void
  :args ((text :jobject) (start :jint) (end :jint) (spanstartv :jint) (line-height :jint) (fm :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/text/style/LineHeightSpan$WithDensity;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/style/LineHeightSpan;")
  :access (:public :static :abstract :interface)
  :source "android/text/style/LineHeightSpan.java"
  :outer "Landroid/text/style/LineHeightSpan;")
(defjava "Landroid/text/style/LineHeightSpan$WithDensity;" "chooseHeight"
  "(Ljava/lang/CharSequence;IIIILandroid/graphics/Paint$FontMetricsInt;Landroid/text/TextPaint;)V"
  :ret :void
  :args ((text :jobject)
          (start :jint)
          (end :jint)
          (spanstartv :jint)
          (line-height :jint)
          (fm :jobject)
          (paint :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/text/style/LineHeightSpan$Standard;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/style/LineHeightSpan;")
  :access (:public :static)
  :source "android/text/style/LineHeightSpan.java"
  :outer "Landroid/text/style/LineHeightSpan;")
(defjava-field "Landroid/text/style/LineHeightSpan$Standard;" "height" "I" :type :jint :access
  (:private :final))
(defjava "Landroid/text/style/LineHeightSpan$Standard;" "<init>" "(I)V" :ret :void :args
  ((height :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/text/style/LineHeightSpan$Standard;" "height" "I" height)))
(defjava "Landroid/text/style/LineHeightSpan$Standard;" "getHeight" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/text/style/LineHeightSpan$Standard;" "height" "I"))))
(defjava "Landroid/text/style/LineHeightSpan$Standard;" "chooseHeight"
  "(Ljava/lang/CharSequence;IIIILandroid/graphics/Paint$FontMetricsInt;)V"
  :ret :void
  :args ((text :jobject) (start :jint) (end :jint) (spanstartv :jint) (line-height :jint) (fm :jobject))
  :access (:public)
  (block method
    (let
      ((original (dex-sub-int (dex-iget fm "Landroid/graphics/Paint$FontMetricsInt;" "descent" "I") (dex-iget fm "Landroid/graphics/Paint$FontMetricsInt;" "ascent" "I"))))
      (when (dex-if-lez original) (return-from method))
      (let
        ((ratio (dex-div-float (dex-int-to-float (dex-iget this "Landroid/text/style/LineHeightSpan$Standard;" "height" "I")) (dex-int-to-float original))))
        (dex-iput fm "Landroid/graphics/Paint$FontMetricsInt;" "descent" "I"
          (dex-invoke-static "Ljava/lang/Math;" "round" "(F)I"
            (dex-mul-float
              (dex-int-to-float (dex-iget fm "Landroid/graphics/Paint$FontMetricsInt;" "descent" "I"))
              ratio)))
        (dex-iput fm "Landroid/graphics/Paint$FontMetricsInt;" "ascent" "I"
          (dex-sub-int
            (dex-iget fm "Landroid/graphics/Paint$FontMetricsInt;" "descent" "I")
            (dex-iget this "Landroid/text/style/LineHeightSpan$Standard;" "height" "I")))))))
(defjava-class "Landroid/text/style/LocaleSpan;" :super "Landroid/text/style/MetricAffectingSpan;" :access
  (:public)
  :source "android/text/style/LocaleSpan.java")
(defjava-field "Landroid/text/style/LocaleSpan;" "locales" "Landroid/os/LocaleList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/text/style/LocaleSpan;" "<init>" "(Ljava/util/Locale;)V" :ret :void :args
  ((locale :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/style/LocaleSpan;" "locales" "Landroid/os/LocaleList;"
      (if
        (dex-if-eqz locale)
        (dex-invoke-static "Landroid/os/LocaleList;" "getEmptyLocaleList" "()Landroid/os/LocaleList;")
        (let
          ((%new-2 (dex-new-instance "Landroid/os/LocaleList;")))
          (dex-invoke-direct %new-2 "Landroid/os/LocaleList;" "<init>" "([Ljava/util/Locale;)V"
            (let
              ((%varargs-1 (dex-new-array "[Ljava/util/Locale;" 1)))
              (dex-aput-object %varargs-1 0 locale)
              %varargs-1))
          %new-2)))))
(defjava "Landroid/text/style/LocaleSpan;" "<init>" "(Landroid/os/LocaleList;)V" :ret :void :args
  ((locales :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/style/LocaleSpan;" "locales" "Landroid/os/LocaleList;" locales)))
(defjava "Landroid/text/style/LocaleSpan;" "getLocale" "()Ljava/util/Locale;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/text/style/LocaleSpan;" "locales" "Landroid/os/LocaleList;")
        "Landroid/os/LocaleList;"
        "get"
        "(I)Ljava/util/Locale;"
        0))))
(defjava "Landroid/text/style/LocaleSpan;" "getLocales" "()Landroid/os/LocaleList;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/style/LocaleSpan;" "locales" "Landroid/os/LocaleList;"))))
(defjava "Landroid/text/style/LocaleSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((ds :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual ds "Landroid/text/TextPaint;" "setTextLocales" "(Landroid/os/LocaleList;)V"
      (dex-iget-object this "Landroid/text/style/LocaleSpan;" "locales" "Landroid/os/LocaleList;"))))
(defjava "Landroid/text/style/LocaleSpan;" "updateMeasureState" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((paint :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual paint "Landroid/text/TextPaint;" "setTextLocales" "(Landroid/os/LocaleList;)V"
      (dex-iget-object this "Landroid/text/style/LocaleSpan;" "locales" "Landroid/os/LocaleList;"))))
(defjava-class "Landroid/text/style/MetricAffectingSpan;" :super "Landroid/text/style/CharacterStyle;"
  :interfaces ("Landroid/text/style/UpdateLayout;")
  :access (:public :abstract)
  :source "android/text/style/MetricAffectingSpan.java")
(defjava "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/text/style/CharacterStyle;" "<init>" "()V")))
(defjava "Landroid/text/style/MetricAffectingSpan;" "updateMeasureState" "(Landroid/text/TextPaint;)V" :ret
  :void :args
  ((text-paint :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/style/MetricAffectingSpan;" "getUnderlying"
  "()Landroid/text/style/MetricAffectingSpan;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava-class "Landroid/text/style/ParagraphStyle;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/text/style/ParagraphStyle.java")
(defjava-class "Landroid/text/style/RelativeSizeSpan;" :super "Landroid/text/style/MetricAffectingSpan;"
  :access (:public)
  :source "android/text/style/RelativeSizeSpan.java")
(defjava-field "Landroid/text/style/RelativeSizeSpan;" "proportion" "F" :type :jfloat :access
  (:private :final))
(defjava "Landroid/text/style/RelativeSizeSpan;" "<init>" "(F)V" :ret :void :args
  ((proportion :jfloat))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")
    (dex-iput this "Landroid/text/style/RelativeSizeSpan;" "proportion" "F" proportion)))
(defjava "Landroid/text/style/RelativeSizeSpan;" "getSizeChange" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/style/RelativeSizeSpan;" "proportion" "F"))))
(defjava "Landroid/text/style/RelativeSizeSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((ds :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/text/style/RelativeSizeSpan;" "updateMeasureState"
      "(Landroid/text/TextPaint;)V"
      ds)))
(defjava "Landroid/text/style/RelativeSizeSpan;" "updateMeasureState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((ds :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual ds "Landroid/text/TextPaint;" "setTextSize" "(F)V"
      (dex-mul-float
        (dex-invoke-virtual ds "Landroid/text/TextPaint;" "getTextSize" "()F")
        (dex-iget this "Landroid/text/style/RelativeSizeSpan;" "proportion" "F")))))
(defjava-class "Landroid/text/style/ReplacementSpan;" :super "Landroid/text/style/MetricAffectingSpan;" :access
  (:public :abstract)
  :source "android/text/style/ReplacementSpan.java")
(defjava-field "Landroid/text/style/ReplacementSpan;" "contentDescription" "Ljava/lang/CharSequence;" :type
  :jobject :access
  (:private))
(defjava "Landroid/text/style/ReplacementSpan;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")))
(defjava "Landroid/text/style/ReplacementSpan;" "getSize"
  "(Landroid/graphics/Paint;Ljava/lang/CharSequence;IILandroid/graphics/Paint$FontMetricsInt;)I"
  :ret :jint
  :args ((paint :jobject) (text :jobject) (start :jint) (end :jint) (fm :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/style/ReplacementSpan;" "draw"
  "(Landroid/graphics/Canvas;Ljava/lang/CharSequence;IIFIIILandroid/graphics/Paint;)V"
  :ret :void
  :args ((canvas :jobject)
          (text :jobject)
          (start :jint)
          (end :jint)
          (x :jfloat)
          (top :jint)
          (y :jint)
          (bottom :jint)
          (paint :jobject))
  :access (:public :abstract))
(defjava "Landroid/text/style/ReplacementSpan;" "getContentDescription" "()Ljava/lang/CharSequence;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/style/ReplacementSpan;" "contentDescription"
        "Ljava/lang/CharSequence;"))))
(defjava "Landroid/text/style/ReplacementSpan;" "setContentDescription" "(Ljava/lang/CharSequence;)V" :ret
  :void :args
  ((d :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/text/style/ReplacementSpan;" "contentDescription"
      "Ljava/lang/CharSequence;"
      d)))
(defjava "Landroid/text/style/ReplacementSpan;" "updateMeasureState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((p :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/text/style/ReplacementSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((ds :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/text/style/ScaleXSpan;" :super "Landroid/text/style/MetricAffectingSpan;" :access
  (:public)
  :source "android/text/style/ScaleXSpan.java")
(defjava-field "Landroid/text/style/ScaleXSpan;" "proportion" "F" :type :jfloat :access (:private :final))
(defjava "Landroid/text/style/ScaleXSpan;" "<init>" "(F)V" :ret :void :args
  ((proportion :jfloat))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")
    (dex-iput this "Landroid/text/style/ScaleXSpan;" "proportion" "F" proportion)))
(defjava "Landroid/text/style/ScaleXSpan;" "getScaleX" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/style/ScaleXSpan;" "proportion" "F"))))
(defjava "Landroid/text/style/ScaleXSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((ds :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/text/style/ScaleXSpan;" "updateMeasureState"
      "(Landroid/text/TextPaint;)V"
      ds)))
(defjava "Landroid/text/style/ScaleXSpan;" "updateMeasureState" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((ds :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual ds "Landroid/text/TextPaint;" "setTextScaleX" "(F)V"
      (dex-mul-float
        (dex-invoke-virtual ds "Landroid/text/TextPaint;" "getTextScaleX" "()F")
        (dex-iget this "Landroid/text/style/ScaleXSpan;" "proportion" "F")))))
(defjava-class "Landroid/text/style/StrikethroughSpan;" :super "Landroid/text/style/CharacterStyle;"
  :interfaces ("Landroid/text/style/UpdateAppearance;")
  :access (:public)
  :source "android/text/style/StrikethroughSpan.java")
(defjava "Landroid/text/style/StrikethroughSpan;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/text/style/CharacterStyle;" "<init>" "()V")))
(defjava "Landroid/text/style/StrikethroughSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((ds :jobject))
  :access (:public)
  (block method (dex-invoke-virtual ds "Landroid/text/TextPaint;" "setStrikeThruText" "(Z)V" 1)))
(defjava-class "Landroid/text/style/StyleSpan;" :super "Landroid/text/style/MetricAffectingSpan;" :access
  (:public)
  :source "android/text/style/StyleSpan.java")
(defjava-field "Landroid/text/style/StyleSpan;" "style" "I" :type :jint :access (:private :final))
(defjava "Landroid/text/style/StyleSpan;" "<init>" "(I)V" :ret :void :args
  ((style :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")
    (dex-iput this "Landroid/text/style/StyleSpan;" "style" "I" style)))
(defjava "Landroid/text/style/StyleSpan;" "getStyle" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/style/StyleSpan;" "style" "I"))))
(defjava "Landroid/text/style/StyleSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((ds :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/text/style/StyleSpan;" "apply" "(Landroid/text/TextPaint;)V" ds)))
(defjava "Landroid/text/style/StyleSpan;" "updateMeasureState" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((paint :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/text/style/StyleSpan;" "apply" "(Landroid/text/TextPaint;)V" paint)))
(defjava "Landroid/text/style/StyleSpan;" "apply" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((p :jobject))
  :access (:private)
  (block method
    (let
      ((old (dex-invoke-virtual p "Landroid/text/TextPaint;" "getTypeface" "()Landroid/graphics/Typeface;")))
      (let
        ((want (dex-or-int (if (dex-if-nez old) (dex-invoke-virtual old "Landroid/graphics/Typeface;" "getStyle" "()I") 0) (dex-iget this "Landroid/text/style/StyleSpan;" "style" "I"))))
        (dex-invoke-virtual p "Landroid/text/TextPaint;" "setTypeface"
          "(Landroid/graphics/Typeface;)Landroid/graphics/Typeface;"
          (dex-invoke-static "Landroid/graphics/Typeface;" "create"
            "(Landroid/graphics/Typeface;I)Landroid/graphics/Typeface;"
            old
            want))))))
(defjava-class "Landroid/text/style/SubscriptSpan;" :super "Landroid/text/style/MetricAffectingSpan;"
  :interfaces ("Landroid/text/ParcelableSpan;")
  :access (:public)
  :source "android/text/style/SubscriptSpan.java")
(defjava "Landroid/text/style/SubscriptSpan;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")))
(defjava "Landroid/text/style/SubscriptSpan;" "<init>" "(Landroid/os/Parcel;)V" :ret :void :args
  ((src :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")))
(defjava "Landroid/text/style/SubscriptSpan;" "getSpanTypeId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 15)))
(defjava "Landroid/text/style/SubscriptSpan;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/text/style/SubscriptSpan;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/text/style/SubscriptSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((text-paint :jobject))
  :access (:public)
  (block method
    (dex-iput text-paint "Landroid/text/TextPaint;" "baselineShift" "I"
      (dex-sub-int
        (dex-iget text-paint "Landroid/text/TextPaint;" "baselineShift" "I")
        (dex-float-to-int
          (dex-div-float
            (dex-invoke-virtual text-paint "Landroid/text/TextPaint;" "ascent" "()F")
            (dex-int-to-float 2)))))))
(defjava "Landroid/text/style/SubscriptSpan;" "updateMeasureState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((text-paint :jobject))
  :access (:public)
  (block method
    (dex-iput text-paint "Landroid/text/TextPaint;" "baselineShift" "I"
      (dex-sub-int
        (dex-iget text-paint "Landroid/text/TextPaint;" "baselineShift" "I")
        (dex-float-to-int
          (dex-div-float
            (dex-invoke-virtual text-paint "Landroid/text/TextPaint;" "ascent" "()F")
            (dex-int-to-float 2)))))))
(defjava-class "Landroid/text/style/SuperscriptSpan;" :super "Landroid/text/style/MetricAffectingSpan;"
  :interfaces ("Landroid/text/ParcelableSpan;")
  :access (:public)
  :source "android/text/style/SuperscriptSpan.java")
(defjava "Landroid/text/style/SuperscriptSpan;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")))
(defjava "Landroid/text/style/SuperscriptSpan;" "<init>" "(Landroid/os/Parcel;)V" :ret :void :args
  ((src :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")))
(defjava "Landroid/text/style/SuperscriptSpan;" "getSpanTypeId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 14)))
(defjava "Landroid/text/style/SuperscriptSpan;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/text/style/SuperscriptSpan;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/text/style/SuperscriptSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((text-paint :jobject))
  :access (:public)
  (block method
    (dex-iput text-paint "Landroid/text/TextPaint;" "baselineShift" "I"
      (dex-add-int
        (dex-iget text-paint "Landroid/text/TextPaint;" "baselineShift" "I")
        (dex-float-to-int
          (dex-div-float
            (dex-invoke-virtual text-paint "Landroid/text/TextPaint;" "ascent" "()F")
            (dex-int-to-float 2)))))))
(defjava "Landroid/text/style/SuperscriptSpan;" "updateMeasureState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((text-paint :jobject))
  :access (:public)
  (block method
    (dex-iput text-paint "Landroid/text/TextPaint;" "baselineShift" "I"
      (dex-add-int
        (dex-iget text-paint "Landroid/text/TextPaint;" "baselineShift" "I")
        (dex-float-to-int
          (dex-div-float
            (dex-invoke-virtual text-paint "Landroid/text/TextPaint;" "ascent" "()F")
            (dex-int-to-float 2)))))))
(defjava-class "Landroid/text/style/TextAppearanceSpan;" :super "Landroid/text/style/MetricAffectingSpan;"
  :interfaces ("Landroid/text/ParcelableSpan;")
  :access (:public)
  :source "android/text/style/TextAppearanceSpan.java")
(defjava-field "Landroid/text/style/TextAppearanceSpan;" "family" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/text/style/TextAppearanceSpan;" "style" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/text/style/TextAppearanceSpan;" "size" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/text/style/TextAppearanceSpan;" "color" "Landroid/content/res/ColorStateList;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/text/style/TextAppearanceSpan;" "linkColor" "Landroid/content/res/ColorStateList;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/text/style/TextAppearanceSpan;" "<init>"
  "(Ljava/lang/String;IILandroid/content/res/ColorStateList;Landroid/content/res/ColorStateList;)V"
  :ret :void
  :args ((family :jstring) (style :jint) (size :jint) (color :jobject) (link-color :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/style/TextAppearanceSpan;" "family" "Ljava/lang/String;" family)
    (dex-iput this "Landroid/text/style/TextAppearanceSpan;" "style" "I" style)
    (dex-iput this "Landroid/text/style/TextAppearanceSpan;" "size" "I" size)
    (dex-iput-object this "Landroid/text/style/TextAppearanceSpan;" "color"
      "Landroid/content/res/ColorStateList;"
      color)
    (dex-iput-object this "Landroid/text/style/TextAppearanceSpan;" "linkColor"
      "Landroid/content/res/ColorStateList;"
      link-color)))
(defjava "Landroid/text/style/TextAppearanceSpan;" "getFamily" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/style/TextAppearanceSpan;" "family" "Ljava/lang/String;"))))
(defjava "Landroid/text/style/TextAppearanceSpan;" "getTextColor" "()Landroid/content/res/ColorStateList;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/style/TextAppearanceSpan;" "color"
        "Landroid/content/res/ColorStateList;"))))
(defjava "Landroid/text/style/TextAppearanceSpan;" "getLinkTextColor" "()Landroid/content/res/ColorStateList;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/style/TextAppearanceSpan;" "linkColor"
        "Landroid/content/res/ColorStateList;"))))
(defjava "Landroid/text/style/TextAppearanceSpan;" "getTextSize" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/style/TextAppearanceSpan;" "size" "I"))))
(defjava "Landroid/text/style/TextAppearanceSpan;" "getTextStyle" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/text/style/TextAppearanceSpan;" "style" "I"))))
(defjava "Landroid/text/style/TextAppearanceSpan;" "getSpanTypeId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 17)))
(defjava "Landroid/text/style/TextAppearanceSpan;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/text/style/TextAppearanceSpan;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/text/style/TextAppearanceSpan;" "family" "Ljava/lang/String;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/text/style/TextAppearanceSpan;" "style" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/text/style/TextAppearanceSpan;" "size" "I"))))
(defjava "Landroid/text/style/TextAppearanceSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((ds :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/text/style/TextAppearanceSpan;" "updateMeasureState"
      "(Landroid/text/TextPaint;)V"
      ds)
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/text/style/TextAppearanceSpan;" "color"
          "Landroid/content/res/ColorStateList;"))
      (dex-invoke-virtual ds "Landroid/text/TextPaint;" "setColor" "(I)V"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/text/style/TextAppearanceSpan;" "color"
            "Landroid/content/res/ColorStateList;")
          "Landroid/content/res/ColorStateList;"
          "getColorForState"
          "([II)I"
          (dex-iget-object ds "Landroid/text/TextPaint;" "drawableState" "[I")
          0)))
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/text/style/TextAppearanceSpan;" "linkColor"
          "Landroid/content/res/ColorStateList;"))
      (dex-iput ds "Landroid/text/TextPaint;" "linkColor" "I"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/text/style/TextAppearanceSpan;" "linkColor"
            "Landroid/content/res/ColorStateList;")
          "Landroid/content/res/ColorStateList;"
          "getColorForState"
          "([II)I"
          (dex-iget-object ds "Landroid/text/TextPaint;" "drawableState" "[I")
          0)))))
(defjava "Landroid/text/style/TextAppearanceSpan;" "updateMeasureState" "(Landroid/text/TextPaint;)V" :ret
  :void :args
  ((ds :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-nez
          (dex-iget-object this "Landroid/text/style/TextAppearanceSpan;" "family" "Ljava/lang/String;"))
        (dex-if-nez (dex-iget this "Landroid/text/style/TextAppearanceSpan;" "style" "I")))
      (let
        ((tf (dex-invoke-virtual ds "Landroid/text/TextPaint;" "getTypeface" "()Landroid/graphics/Typeface;")))
        (let
          ((old (if (dex-if-nez tf) (dex-invoke-virtual tf "Landroid/graphics/Typeface;" "getStyle" "()I") 0)))
          (dex-invoke-virtual ds "Landroid/text/TextPaint;" "setTypeface"
            "(Landroid/graphics/Typeface;)Landroid/graphics/Typeface;"
            (if
              (dex-if-nez
                (dex-iget-object this "Landroid/text/style/TextAppearanceSpan;" "family" "Ljava/lang/String;"))
              (dex-invoke-static "Landroid/graphics/Typeface;" "create"
                "(Ljava/lang/String;I)Landroid/graphics/Typeface;"
                (dex-iget-object this "Landroid/text/style/TextAppearanceSpan;" "family" "Ljava/lang/String;")
                (dex-or-int (dex-iget this "Landroid/text/style/TextAppearanceSpan;" "style" "I") old))
              (dex-invoke-static "Landroid/graphics/Typeface;" "create"
                "(Landroid/graphics/Typeface;I)Landroid/graphics/Typeface;"
                tf
                (dex-or-int (dex-iget this "Landroid/text/style/TextAppearanceSpan;" "style" "I") old)))))))
    (when
      (dex-if-gtz (dex-iget this "Landroid/text/style/TextAppearanceSpan;" "size" "I"))
      (dex-invoke-virtual ds "Landroid/text/TextPaint;" "setTextSize" "(F)V"
        (dex-int-to-float (dex-iget this "Landroid/text/style/TextAppearanceSpan;" "size" "I"))))))
(defjava-class "Landroid/text/style/TtsSpan;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/text/style/TtsSpan.java")
(defjava-field "Landroid/text/style/TtsSpan;" "TYPE_VERBATIM" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.type.verbatim"))
(defjava-field "Landroid/text/style/TtsSpan;" "type" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/text/style/TtsSpan;" "args" "Landroid/os/PersistableBundle;" :type :jobject :access
  (:private :final))
(defjava "Landroid/text/style/TtsSpan;" "<init>" "(Ljava/lang/String;Landroid/os/PersistableBundle;)V" :ret
  :void :args
  ((type :jstring) (args :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/style/TtsSpan;" "type" "Ljava/lang/String;" type)
    (dex-iput-object this "Landroid/text/style/TtsSpan;" "args" "Landroid/os/PersistableBundle;" args)))
(defjava "Landroid/text/style/TtsSpan;" "getType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/text/style/TtsSpan;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/text/style/TtsSpan;" "getArgs" "()Landroid/os/PersistableBundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/style/TtsSpan;" "args" "Landroid/os/PersistableBundle;"))))
(defjava-class "Landroid/text/style/TtsSpan$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/text/style/TtsSpan.java"
  :outer "Landroid/text/style/TtsSpan;")
(defjava-field "Landroid/text/style/TtsSpan$Builder;" "type" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/text/style/TtsSpan$Builder;" "args" "Landroid/os/PersistableBundle;" :type :jobject
  :access (:final))
(defjava "Landroid/text/style/TtsSpan$Builder;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((type :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/style/TtsSpan$Builder;" "args" "Landroid/os/PersistableBundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/PersistableBundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/PersistableBundle;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/text/style/TtsSpan$Builder;" "type" "Ljava/lang/String;" type)))
(defjava "Landroid/text/style/TtsSpan$Builder;" "setStringArgument"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/text/style/TtsSpan$Builder;"
  :ret :jobject
  :args ((arg :jstring) (value :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/text/style/TtsSpan$Builder;" "args" "Landroid/os/PersistableBundle;")
      "Landroid/os/PersistableBundle;"
      "putString"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      arg
      value)
    (return-from method this)))
(defjava "Landroid/text/style/TtsSpan$Builder;" "build" "()Landroid/text/style/TtsSpan;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/text/style/TtsSpan;")))
        (dex-invoke-direct %new-1 "Landroid/text/style/TtsSpan;" "<init>"
          "(Ljava/lang/String;Landroid/os/PersistableBundle;)V"
          (dex-iget-object this "Landroid/text/style/TtsSpan$Builder;" "type" "Ljava/lang/String;")
          (dex-iget-object this "Landroid/text/style/TtsSpan$Builder;" "args" "Landroid/os/PersistableBundle;"))
        %new-1))))
(defjava-class "Landroid/text/style/TtsSpan$VerbatimBuilder;" :super "Landroid/text/style/TtsSpan$Builder;"
  :access (:public :static)
  :source "android/text/style/TtsSpan.java"
  :outer "Landroid/text/style/TtsSpan;")
(defjava "Landroid/text/style/TtsSpan$VerbatimBuilder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/TtsSpan$Builder;" "<init>" "(Ljava/lang/String;)V"
      (dex-sget-object "Landroid/text/style/TtsSpan;" "TYPE_VERBATIM" "Ljava/lang/String;"))))
(defjava "Landroid/text/style/TtsSpan$VerbatimBuilder;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((verbatim :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/TtsSpan$Builder;" "<init>" "(Ljava/lang/String;)V"
      (dex-sget-object "Landroid/text/style/TtsSpan;" "TYPE_VERBATIM" "Ljava/lang/String;"))
    (dex-check-cast "Landroid/text/style/TtsSpan$VerbatimBuilder;"
      (dex-invoke-virtual this "Landroid/text/style/TtsSpan$VerbatimBuilder;" "setStringArgument"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/text/style/TtsSpan$Builder;"
        (dex-const-string "android.arg.verbatim")
        verbatim))))
(defjava-class "Landroid/text/style/TypefaceSpan;" :super "Landroid/text/style/MetricAffectingSpan;" :access
  (:public)
  :source "android/text/style/TypefaceSpan.java")
(defjava-field "Landroid/text/style/TypefaceSpan;" "family" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/text/style/TypefaceSpan;" "typeface" "Landroid/graphics/Typeface;" :type :jobject
  :access (:private :final))
(defjava "Landroid/text/style/TypefaceSpan;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((family :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/style/TypefaceSpan;" "family" "Ljava/lang/String;" family)
    (dex-iput-object this "Landroid/text/style/TypefaceSpan;" "typeface" "Landroid/graphics/Typeface;" 0)))
(defjava "Landroid/text/style/TypefaceSpan;" "<init>" "(Landroid/graphics/Typeface;)V" :ret :void :args
  ((typeface :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/MetricAffectingSpan;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/style/TypefaceSpan;" "family" "Ljava/lang/String;" 0)
    (dex-iput-object this "Landroid/text/style/TypefaceSpan;" "typeface" "Landroid/graphics/Typeface;" typeface)))
(defjava "Landroid/text/style/TypefaceSpan;" "getFamily" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/style/TypefaceSpan;" "family" "Ljava/lang/String;"))))
(defjava "Landroid/text/style/TypefaceSpan;" "getTypeface" "()Landroid/graphics/Typeface;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/text/style/TypefaceSpan;" "typeface" "Landroid/graphics/Typeface;"))))
(defjava "Landroid/text/style/TypefaceSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((ds :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/text/style/TypefaceSpan;" "apply" "(Landroid/text/TextPaint;)V" ds)))
(defjava "Landroid/text/style/TypefaceSpan;" "updateMeasureState" "(Landroid/text/TextPaint;)V" :ret :void
  :args ((paint :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/text/style/TypefaceSpan;" "apply" "(Landroid/text/TextPaint;)V" paint)))
(defjava "Landroid/text/style/TypefaceSpan;" "apply" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((p :jobject))
  :access (:private)
  (block method
    (let
      ((old (dex-invoke-virtual p "Landroid/text/TextPaint;" "getTypeface" "()Landroid/graphics/Typeface;")))
      (let
        ((style (if (dex-if-nez old) (dex-invoke-virtual old "Landroid/graphics/Typeface;" "getStyle" "()I") 0)))
        (dex-invoke-virtual p "Landroid/text/TextPaint;" "setTypeface"
          "(Landroid/graphics/Typeface;)Landroid/graphics/Typeface;"
          (if
            (dex-if-nez
              (dex-iget-object this "Landroid/text/style/TypefaceSpan;" "typeface"
                "Landroid/graphics/Typeface;"))
            (dex-invoke-static "Landroid/graphics/Typeface;" "create"
              "(Landroid/graphics/Typeface;I)Landroid/graphics/Typeface;"
              (dex-iget-object this "Landroid/text/style/TypefaceSpan;" "typeface"
                "Landroid/graphics/Typeface;")
              style)
            (dex-invoke-static "Landroid/graphics/Typeface;" "create"
              "(Ljava/lang/String;I)Landroid/graphics/Typeface;"
              (dex-iget-object this "Landroid/text/style/TypefaceSpan;" "family" "Ljava/lang/String;")
              style)))))))
(defjava-class "Landroid/text/style/URLSpan;" :super "Landroid/text/style/ClickableSpan;" :access
  (:public)
  :source "android/text/style/URLSpan.java")
(defjava-field "Landroid/text/style/URLSpan;" "url" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/text/style/URLSpan;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((url :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/text/style/ClickableSpan;" "<init>" "()V")
    (dex-iput-object this "Landroid/text/style/URLSpan;" "url" "Ljava/lang/String;" url)))
(defjava "Landroid/text/style/URLSpan;" "getURL" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/text/style/URLSpan;" "url" "Ljava/lang/String;"))))
(defjava "Landroid/text/style/URLSpan;" "onClick" "(Landroid/view/View;)V" :ret :void :args
  ((widget :jobject))
  :access (:public)
  (block method
    (let
      ((intent (let ((%new-1 (dex-new-instance "Landroid/content/Intent;"))) (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;Landroid/net/Uri;)V" (dex-sget-object "Landroid/content/Intent;" "ACTION_VIEW" "Ljava/lang/String;") (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;" (dex-iget-object this "Landroid/text/style/URLSpan;" "url" "Ljava/lang/String;"))) %new-1)))
      (dex-invoke-virtual
        (dex-invoke-virtual widget "Landroid/view/View;" "getContext" "()Landroid/content/Context;")
        "Landroid/content/Context;"
        "startActivity"
        "(Landroid/content/Intent;)V"
        intent))))
(defjava-class "Landroid/text/style/UnderlineSpan;" :super "Landroid/text/style/CharacterStyle;" :interfaces
  ("Landroid/text/style/UpdateAppearance;")
  :access (:public)
  :source "android/text/style/UnderlineSpan.java")
(defjava "Landroid/text/style/UnderlineSpan;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/text/style/CharacterStyle;" "<init>" "()V")))
(defjava "Landroid/text/style/UnderlineSpan;" "updateDrawState" "(Landroid/text/TextPaint;)V" :ret :void :args
  ((ds :jobject))
  :access (:public)
  (block method (dex-invoke-virtual ds "Landroid/text/TextPaint;" "setUnderlineText" "(Z)V" 1)))
(defjava-class "Landroid/text/style/UpdateAppearance;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/text/style/UpdateAppearance.java")
(defjava-class "Landroid/text/style/UpdateLayout;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/style/UpdateAppearance;")
  :access (:public :abstract :interface)
  :source "android/text/style/UpdateLayout.java")
(defjava-class "Landroid/text/style/WrapTogetherSpan;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/text/style/ParagraphStyle;")
  :access (:public :abstract :interface)
  :source "android/text/style/WrapTogetherSpan.java")
(defjava-class "Landroid/text/util/Linkify;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/text/util/Linkify.java")
(defjava-field "Landroid/text/util/Linkify;" "WEB_URLS" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/text/util/Linkify;" "EMAIL_ADDRESSES" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/text/util/Linkify;" "PHONE_NUMBERS" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/text/util/Linkify;" "MAP_ADDRESSES" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/text/util/Linkify;" "ALL" "I" :type :jint :access (:public :static :final) :value 15)
(defjava-field "Landroid/text/util/Linkify;" "WEB" "Ljava/util/regex/Pattern;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/text/util/Linkify;" "EMAIL" "Ljava/util/regex/Pattern;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/text/util/Linkify;" "PHONE" "Ljava/util/regex/Pattern;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/text/util/Linkify;" "sUrlMatchFilter" "Landroid/text/util/Linkify$MatchFilter;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Landroid/text/util/Linkify;" "sPhoneNumberMatchFilter"
  "Landroid/text/util/Linkify$MatchFilter;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/text/util/Linkify;" "sPhoneNumberTransformFilter"
  "Landroid/text/util/Linkify$TransformFilter;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/text/util/Linkify;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/text/util/Linkify;" "addLinks" "(Landroid/text/Spannable;I)Z" :ret :jboolean :args
  ((text :jobject) (mask :jint))
  :access (:public :static :final)
  (block method
    (when (dex-if-eqz mask) (return-from method 0))
    (let
      ((%array-3 (dex-check-cast "[Landroid/text/style/URLSpan;" (dex-invoke-interface text "Landroid/text/Spannable;" "getSpans" "(IILjava/lang/Class;)[Ljava/lang/Object;" 0 (dex-invoke-interface text "Landroid/text/Spannable;" "length" "()I") (dex-const-class "Landroid/text/style/URLSpan;"))))
        (%i-4 0)
        (old 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq old (dex-aget-object %array-3 %i-4))
          (block continue-2
            (dex-invoke-interface text "Landroid/text/Spannable;" "removeSpan" "(Ljava/lang/Object;)V" old))
          (setq %i-4 (dex-add-int %i-4 1)))))
    (let
      ((found 0))
      (when
        (dex-if-nez (dex-and-int mask (dex-sget "Landroid/text/util/Linkify;" "WEB_URLS" "I")))
        (setq found
          (dex-or-int found
            (dex-invoke-static "Landroid/text/util/Linkify;" "addLinks"
              "(Landroid/text/Spannable;Ljava/util/regex/Pattern;Ljava/lang/String;[Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)Z"
              text
              (dex-sget-object "Landroid/text/util/Linkify;" "WEB" "Ljava/util/regex/Pattern;")
              (dex-const-string "http://")
              (let
                ((%array-5 (dex-new-array "[Ljava/lang/String;" 3)))
                (dex-aput-object %array-5 0 (dex-const-string "https://"))
                (dex-aput-object %array-5 1 (dex-const-string "rtsp://"))
                (dex-aput-object %array-5 2 (dex-const-string "ftp://"))
                %array-5)
              (dex-sget-object "Landroid/text/util/Linkify;" "sUrlMatchFilter"
                "Landroid/text/util/Linkify$MatchFilter;")
              0))))
      (when
        (dex-if-nez (dex-and-int mask (dex-sget "Landroid/text/util/Linkify;" "EMAIL_ADDRESSES" "I")))
        (setq found
          (dex-or-int found
            (dex-invoke-static "Landroid/text/util/Linkify;" "addLinks"
              "(Landroid/text/Spannable;Ljava/util/regex/Pattern;Ljava/lang/String;[Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)Z"
              text
              (dex-sget-object "Landroid/text/util/Linkify;" "EMAIL" "Ljava/util/regex/Pattern;")
              (dex-const-string "mailto:")
              0
              0
              0))))
      (when
        (dex-if-nez (dex-and-int mask (dex-sget "Landroid/text/util/Linkify;" "PHONE_NUMBERS" "I")))
        (setq found
          (dex-or-int found
            (dex-invoke-static "Landroid/text/util/Linkify;" "addLinks"
              "(Landroid/text/Spannable;Ljava/util/regex/Pattern;Ljava/lang/String;[Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)Z"
              text
              (dex-sget-object "Landroid/text/util/Linkify;" "PHONE" "Ljava/util/regex/Pattern;")
              (dex-const-string "tel:")
              0
              (dex-sget-object "Landroid/text/util/Linkify;" "sPhoneNumberMatchFilter"
                "Landroid/text/util/Linkify$MatchFilter;")
              (dex-sget-object "Landroid/text/util/Linkify;" "sPhoneNumberTransformFilter"
                "Landroid/text/util/Linkify$TransformFilter;")))))
      (return-from method found))))
(defjava "Landroid/text/util/Linkify;" "addLinks" "(Landroid/widget/TextView;I)Z" :ret :jboolean :args
  ((text :jobject) (mask :jint))
  :access (:public :static :final)
  (let
    ((s 0))
    (block method
      (when (dex-if-eqz mask) (return-from method 0))
      (let
        ((t% (dex-invoke-virtual text "Landroid/widget/TextView;" "getText" "()Ljava/lang/CharSequence;")))
        (when
          (let
            ((%object-1 t%))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/text/Spannable;"))
              (progn (setq s (dex-check-cast "Landroid/text/Spannable;" %object-1)) t)))
          (progn
            (when
              (not
                (dex-if-nez
                  (dex-invoke-static "Landroid/text/util/Linkify;" "addLinks" "(Landroid/text/Spannable;I)Z" s
                    mask)))
              (return-from method 0))
            (dex-invoke-static "Landroid/text/util/Linkify;" "addLinkMovementMethod"
              "(Landroid/widget/TextView;)V"
              text)
            (return-from method 1)))
        (let
          ((s-2 (dex-invoke-static "Landroid/text/SpannableString;" "valueOf" "(Ljava/lang/CharSequence;)Landroid/text/SpannableString;" t%)))
          (when
            (not
              (dex-if-nez
                (dex-invoke-static "Landroid/text/util/Linkify;" "addLinks" "(Landroid/text/Spannable;I)Z" s-2
                  mask)))
            (return-from method 0))
          (dex-invoke-static "Landroid/text/util/Linkify;" "addLinkMovementMethod"
            "(Landroid/widget/TextView;)V"
            text)
          (dex-invoke-virtual text "Landroid/widget/TextView;" "setText" "(Ljava/lang/CharSequence;)V" s-2)
          (return-from method 1))))))
(defjava "Landroid/text/util/Linkify;" "addLinkMovementMethod" "(Landroid/widget/TextView;)V" :ret :void :args
  ((t% :jobject))
  :access (:private :static)
  (block method
    (let
      ((m (dex-invoke-virtual t% "Landroid/widget/TextView;" "getMovementMethod" "()Landroid/text/method/MovementMethod;")))
      (when
        (not (dex-if-nez (dex-instance-of m "Landroid/text/method/LinkMovementMethod;")))
        (dex-invoke-virtual t% "Landroid/widget/TextView;" "setMovementMethod"
          "(Landroid/text/method/MovementMethod;)V"
          (dex-invoke-static "Landroid/text/method/LinkMovementMethod;" "getInstance"
            "()Landroid/text/method/MovementMethod;"))))))
(defjava "Landroid/text/util/Linkify;" "addLinks"
  "(Landroid/widget/TextView;Ljava/util/regex/Pattern;Ljava/lang/String;)V"
  :ret :void
  :args ((text :jobject) (pattern :jobject) (scheme :jstring))
  :access (:public :static :final)
  (block method
    (dex-invoke-static "Landroid/text/util/Linkify;" "addLinks"
      "(Landroid/widget/TextView;Ljava/util/regex/Pattern;Ljava/lang/String;[Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)V"
      text
      pattern
      scheme
      0
      0
      0)))
(defjava "Landroid/text/util/Linkify;" "addLinks"
  "(Landroid/widget/TextView;Ljava/util/regex/Pattern;Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)V"
  :ret :void
  :args ((text :jobject)
          (pattern :jobject)
          (scheme :jstring)
          (match-filter :jobject)
          (transform-filter :jobject))
  :access (:public :static :final)
  (block method
    (dex-invoke-static "Landroid/text/util/Linkify;" "addLinks"
      "(Landroid/widget/TextView;Ljava/util/regex/Pattern;Ljava/lang/String;[Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)V"
      text
      pattern
      scheme
      0
      match-filter
      transform-filter)))
(defjava "Landroid/text/util/Linkify;" "addLinks"
  "(Landroid/widget/TextView;Ljava/util/regex/Pattern;Ljava/lang/String;[Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)V"
  :ret :void
  :args ((text :jobject)
          (pattern :jobject)
          (default-scheme :jstring)
          (schemes :jarray)
          (match-filter :jobject)
          (transform-filter :jobject))
  :access (:public :static :final)
  (block method
    (let
      ((s (dex-invoke-static "Landroid/text/SpannableString;" "valueOf" "(Ljava/lang/CharSequence;)Landroid/text/SpannableString;" (dex-invoke-virtual text "Landroid/widget/TextView;" "getText" "()Ljava/lang/CharSequence;"))))
      (when
        (dex-if-nez
          (dex-invoke-static "Landroid/text/util/Linkify;" "addLinks"
            "(Landroid/text/Spannable;Ljava/util/regex/Pattern;Ljava/lang/String;[Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)Z"
            s
            pattern
            default-scheme
            schemes
            match-filter
            transform-filter))
        (progn
          (dex-invoke-virtual text "Landroid/widget/TextView;" "setText" "(Ljava/lang/CharSequence;)V" s)
          (dex-invoke-static "Landroid/text/util/Linkify;" "addLinkMovementMethod"
            "(Landroid/widget/TextView;)V"
            text))))))
(defjava "Landroid/text/util/Linkify;" "addLinks"
  "(Landroid/text/Spannable;Ljava/util/regex/Pattern;Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((text :jobject) (pattern :jobject) (scheme :jstring))
  :access (:public :static :final)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/util/Linkify;" "addLinks"
        "(Landroid/text/Spannable;Ljava/util/regex/Pattern;Ljava/lang/String;[Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)Z"
        text
        pattern
        scheme
        0
        0
        0))))
(defjava "Landroid/text/util/Linkify;" "addLinks"
  "(Landroid/text/Spannable;Ljava/util/regex/Pattern;Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)Z"
  :ret :jboolean
  :args ((spannable :jobject)
          (pattern :jobject)
          (scheme :jstring)
          (match-filter :jobject)
          (transform-filter :jobject))
  :access (:public :static :final)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/text/util/Linkify;" "addLinks"
        "(Landroid/text/Spannable;Ljava/util/regex/Pattern;Ljava/lang/String;[Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)Z"
        spannable
        pattern
        scheme
        0
        match-filter
        transform-filter))))
(defjava "Landroid/text/util/Linkify;" "addLinks"
  "(Landroid/text/Spannable;Ljava/util/regex/Pattern;Ljava/lang/String;[Ljava/lang/String;Landroid/text/util/Linkify$MatchFilter;Landroid/text/util/Linkify$TransformFilter;)Z"
  :ret :jboolean
  :args ((spannable :jobject)
          (pattern :jobject)
          (default-scheme :jstring)
          (schemes :jarray)
          (match-filter :jobject)
          (transform-filter :jobject))
  :access (:public :static :final)
  (block method
    (when
      (or (dex-if-eqz spannable) (dex-if-eqz pattern))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "spannable and pattern must not be null"))
          %new-1)))
    (let
      ((first (if (dex-if-eqz default-scheme) (dex-const-string "") (dex-invoke-virtual default-scheme "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;" (dex-sget-object "Ljava/util/Locale;" "ROOT" "Ljava/util/Locale;")))))
      (let
        ((all (dex-new-array "[Ljava/lang/String;" (dex-add-int (if (dex-if-nez schemes) (dex-array-length schemes) 0) 1))))
        (let* ((%array-2 all) (%index-3 0)) (dex-aput-object %array-2 %index-3 first))
        (let*
          ((i 1))
          (block break-4
            (loop
              (unless (dex-if-lt i (dex-array-length all)) (return-from break-4))
              (block continue-5
                (let*
                  ((%array-6 all) (%index-7 i))
                  (dex-aput-object %array-6 %index-7
                    (if
                      (dex-if-eqz (dex-aget-object schemes (dex-sub-int i 1)))
                      (dex-const-string "")
                      (dex-invoke-virtual
                        (dex-aget-object schemes (dex-sub-int i 1))
                        "Ljava/lang/String;"
                        "toLowerCase"
                        "(Ljava/util/Locale;)Ljava/lang/String;"
                        (dex-sget-object "Ljava/util/Locale;" "ROOT" "Ljava/util/Locale;"))))))
              (setq i (dex-add-int i 1)))))
        (let
          ((found 0))
          (let
            ((m (dex-invoke-virtual pattern "Ljava/util/regex/Pattern;" "matcher" "(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;" spannable)))
            (block break-9
              (loop
                (unless
                  (dex-if-nez (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "find" "()Z"))
                  (return-from break-9))
                (block continue-10
                  (let
                    ((start (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "start" "()I")))
                    (let
                      ((end (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "end" "()I")))
                      (when
                        (and
                          (dex-if-nez match-filter)
                          (not
                            (dex-if-nez
                              (dex-invoke-interface match-filter "Landroid/text/util/Linkify$MatchFilter;"
                                "acceptMatch"
                                "(Ljava/lang/CharSequence;II)Z"
                                spannable
                                start
                                end))))
                        (return-from continue-10))
                      (dex-invoke-interface spannable "Landroid/text/Spannable;" "setSpan"
                        "(Ljava/lang/Object;III)V"
                        (let
                          ((%new-11 (dex-new-instance "Landroid/text/style/URLSpan;")))
                          (dex-invoke-direct %new-11 "Landroid/text/style/URLSpan;" "<init>"
                            "(Ljava/lang/String;)V"
                            (dex-invoke-static "Landroid/text/util/Linkify;" "makeUrl"
                              "(Ljava/lang/String;[Ljava/lang/String;Ljava/util/regex/Matcher;Landroid/text/util/Linkify$TransformFilter;)Ljava/lang/String;"
                              (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "group" "(I)Ljava/lang/String;"
                                0)
                              all
                              m
                              transform-filter))
                          %new-11)
                        start
                        end
                        (dex-sget "Landroid/text/Spanned;" "SPAN_EXCLUSIVE_EXCLUSIVE" "I"))
                      (setq found 1))))))
            (return-from method found)))))))
(defjava "Landroid/text/util/Linkify;" "makeUrl"
  "(Ljava/lang/String;[Ljava/lang/String;Ljava/util/regex/Matcher;Landroid/text/util/Linkify$TransformFilter;)Ljava/lang/String;"
  :ret :jstring
  :args ((url :jstring) (schemes :jarray) (m :jobject) (filter :jobject))
  :access (:private :static)
  (block method
    (when
      (dex-if-nez filter)
      (setq url
        (dex-invoke-interface filter "Landroid/text/util/Linkify$TransformFilter;" "transformUrl"
          "(Ljava/util/regex/Matcher;Ljava/lang/String;)Ljava/lang/String;"
          m
          url)))
    (let
      ((%array-4 schemes) (%i-5 0) (scheme 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-1))
          (setq scheme (dex-aget-object %array-4 %i-5))
          (block continue-2
            (when
              (and
                (not (dex-if-nez (dex-invoke-virtual scheme "Ljava/lang/String;" "isEmpty" "()Z")))
                (dex-if-nez
                  (dex-invoke-virtual url "Ljava/lang/String;" "regionMatches" "(ZILjava/lang/String;II)Z" 1 0
                    scheme
                    0
                    (dex-invoke-virtual scheme "Ljava/lang/String;" "length" "()I"))))
              (return-from method
                (if
                  (dex-if-nez
                    (dex-invoke-virtual url "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" scheme))
                  url
                  (let
                    ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      scheme)
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-invoke-virtual url "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                        (dex-invoke-virtual scheme "Ljava/lang/String;" "length" "()I")))
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;"))))))
          (setq %i-5 (dex-add-int %i-5 1)))))
    (return-from method
      (let
        ((%builder-6 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-6 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-aget-object schemes 0))
        (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          url)
        (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/text/util/Linkify;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/text/util/Linkify;" "WEB" "Ljava/util/regex/Pattern;"
      (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;I)Ljava/util/regex/Pattern;"
        (dex-const-string
          "((?:(?:https?|rtsp|ftp)://)?(?:[\\w-]+(?::[^@\\s]*)?@)?(?:(?:[A-Za-z0-9\\u00a0-\\uffff](?:[A-Za-z0-9\\u00a0-\\uffff-]{0,62}[A-Za-z0-9\\u00a0-\\uffff])?\\.)+[A-Za-z\\u00a0-\\uffff]{2,63}|(?:\\d{1,3}\\.){3}\\d{1,3})(?::\\d{1,5})?(?:[/?#][^\\s]*)?)")
        (dex-sget "Ljava/util/regex/Pattern;" "CASE_INSENSITIVE" "I")))
    (dex-sput-object "Landroid/text/util/Linkify;" "EMAIL" "Ljava/util/regex/Pattern;"
      (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;)Ljava/util/regex/Pattern;"
        (dex-const-string
          "[A-Za-z0-9+._%-]{1,256}@[A-Za-z0-9][A-Za-z0-9-]{0,64}(?:\\.[A-Za-z0-9][A-Za-z0-9-]{0,25})+")))
    (dex-sput-object "Landroid/text/util/Linkify;" "PHONE" "Ljava/util/regex/Pattern;"
      (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;)Ljava/util/regex/Pattern;"
        (dex-const-string "(?:\\+[0-9]+[\\- .]*)?(?:\\([0-9]+\\)[\\- .]*)?[0-9][0-9\\- .]{3,}[0-9]")))
    (dex-sput-object "Landroid/text/util/Linkify;" "sUrlMatchFilter" "Landroid/text/util/Linkify$MatchFilter;"
      (dex-invoke-custom "Landroid/text/util/Linkify$MatchFilter;" "acceptMatch"
        "(Ljava/lang/CharSequence;II)Z"
        (:invoke-static "Landroid/text/util/Linkify;" "lambda$static$0" "(Ljava/lang/CharSequence;II)Z")))
    (dex-sput-object "Landroid/text/util/Linkify;" "sPhoneNumberMatchFilter"
      "Landroid/text/util/Linkify$MatchFilter;"
      (dex-invoke-custom "Landroid/text/util/Linkify$MatchFilter;" "acceptMatch"
        "(Ljava/lang/CharSequence;II)Z"
        (:invoke-static "Landroid/text/util/Linkify;" "lambda$static$1" "(Ljava/lang/CharSequence;II)Z")))
    (dex-sput-object "Landroid/text/util/Linkify;" "sPhoneNumberTransformFilter"
      "Landroid/text/util/Linkify$TransformFilter;"
      (dex-invoke-custom "Landroid/text/util/Linkify$TransformFilter;" "transformUrl"
        "(Ljava/util/regex/Matcher;Ljava/lang/String;)Ljava/lang/String;"
        (:invoke-static "Landroid/text/util/Linkify;" "lambda$static$2"
          "(Ljava/util/regex/Matcher;Ljava/lang/String;)Ljava/lang/String;")))))
(defjava "Landroid/text/util/Linkify;" "lambda$static$0" "(Ljava/lang/CharSequence;II)Z" :ret :jboolean :args
  ((s :jobject) (start :jint) (end :jint))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (b2i
        (or
          (dex-if-eqz start)
          (dex-if-ne
            (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C" (dex-sub-int start 1))
            64))))))
(defjava "Landroid/text/util/Linkify;" "lambda$static$1" "(Ljava/lang/CharSequence;II)Z" :ret :jboolean :args
  ((s :jobject) (start :jint) (end :jint))
  :access (:private :static :synthetic)
  (block method
    (let
      ((digits 0))
      (let*
        ((i start))
        (block break-1
          (loop
            (unless (dex-if-lt i end) (return-from break-1))
            (block continue-2
              (when
                (and
                  (dex-if-nez
                    (dex-invoke-static "Ljava/lang/Character;" "isDigit" "(C)Z"
                      (dex-invoke-interface s "Ljava/lang/CharSequence;" "charAt" "(I)C" i)))
                  (dex-if-ge (setq digits (dex-add-int digits 1)) 5))
                (return-from method 1)))
            (setq i (dex-add-int i 1)))))
      (return-from method 0))))
(defjava "Landroid/text/util/Linkify;" "lambda$static$2"
  "(Ljava/util/regex/Matcher;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((match :jobject) (url :jstring))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-virtual url "Ljava/lang/String;" "replaceAll"
        "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
        (dex-const-string "[^0-9+]")
        (dex-const-string "")))))
(defjava-class "Landroid/text/util/Linkify$MatchFilter;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/text/util/Linkify.java"
  :outer "Landroid/text/util/Linkify;")
(defjava "Landroid/text/util/Linkify$MatchFilter;" "acceptMatch" "(Ljava/lang/CharSequence;II)Z" :ret :jboolean
  :args ((s :jobject) (start :jint) (end :jint))
  :access (:public :abstract))
(defjava-class "Landroid/text/util/Linkify$TransformFilter;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/text/util/Linkify.java"
  :outer "Landroid/text/util/Linkify;")
(defjava "Landroid/text/util/Linkify$TransformFilter;" "transformUrl"
  "(Ljava/util/regex/Matcher;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((match :jobject) (url :jstring))
  :access (:public :abstract))
