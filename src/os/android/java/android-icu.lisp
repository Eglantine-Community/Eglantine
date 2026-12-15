;;;; android-icu.lisp - Java classes of android-icu, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/icu/text/DecimalFormat;" :super "Landroid/icu/text/NumberFormat;" :access
  (:public)
  :source "android/icu/text/DecimalFormat.java")
(defjava-field "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;" :type :jobject :access
  (:private :final))
(defjava "Landroid/icu/text/DecimalFormat;" "<init>" "(Ljava/text/NumberFormat;)V" :ret :void :args
  ((format :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/icu/text/NumberFormat;" "<init>" "()V")
    (dex-iput-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;" format)))
(defjava "Landroid/icu/text/DecimalFormat;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/icu/text/NumberFormat;" "<init>" "()V")
    (dex-iput-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;"
      (let
        ((%new-1 (dex-new-instance "Ljava/text/DecimalFormat;")))
        (dex-invoke-direct %new-1 "Ljava/text/DecimalFormat;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/icu/text/DecimalFormat;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((pattern :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/icu/text/NumberFormat;" "<init>" "()V")
    (dex-iput-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;"
      (let
        ((%new-1 (dex-new-instance "Ljava/text/DecimalFormat;")))
        (dex-invoke-direct %new-1 "Ljava/text/DecimalFormat;" "<init>" "(Ljava/lang/String;)V" pattern)
        %new-1))))
(defjava "Landroid/icu/text/DecimalFormat;" "<init>"
  "(Ljava/lang/String;Landroid/icu/text/DecimalFormatSymbols;)V"
  :ret :void
  :args ((pattern :jstring) (symbols :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/icu/text/NumberFormat;" "<init>" "()V")
    (dex-iput-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;"
      (let
        ((%new-1 (dex-new-instance "Ljava/text/DecimalFormat;")))
        (dex-invoke-direct %new-1 "Ljava/text/DecimalFormat;" "<init>"
          "(Ljava/lang/String;Ljava/text/DecimalFormatSymbols;)V"
          pattern
          (dex-iget-object symbols "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
            "Ljava/text/DecimalFormatSymbols;"))
        %new-1))))
(defjava "Landroid/icu/text/DecimalFormat;" "format" "(D)Ljava/lang/String;" :ret :jstring :args
  ((number :jdouble))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")
        "Ljava/text/NumberFormat;"
        "format"
        "(D)Ljava/lang/String;"
        number))))
(defjava "Landroid/icu/text/DecimalFormat;" "format" "(J)Ljava/lang/String;" :ret :jstring :args
  ((number :jlong))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")
        "Ljava/text/NumberFormat;"
        "format"
        "(J)Ljava/lang/String;"
        number))))
(defjava "Landroid/icu/text/DecimalFormat;" "format" "(Ljava/math/BigDecimal;)Ljava/lang/String;" :ret :jstring
  :args ((number :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")
        "Ljava/text/NumberFormat;"
        "format"
        "(Ljava/lang/Object;)Ljava/lang/String;"
        number))))
(defjava "Landroid/icu/text/DecimalFormat;" "getGroupingSize" "()I" :ret :jint :args
  ()
  :access (:public)
  (let
    ((d 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/text/DecimalFormat;"))
              (progn (setq d (dex-check-cast "Ljava/text/DecimalFormat;" %object-1)) t)))
          (dex-invoke-virtual d "Ljava/text/DecimalFormat;" "getGroupingSize" "()I")
          3)))))
(defjava "Landroid/icu/text/DecimalFormat;" "setGroupingSize" "(I)V" :ret :void :args
  ((new-value :jint))
  :access (:public)
  (let
    ((d 0))
    (block method
      (when
        (let
          ((%object-1 (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/text/DecimalFormat;"))
            (progn (setq d (dex-check-cast "Ljava/text/DecimalFormat;" %object-1)) t)))
        (dex-invoke-virtual d "Ljava/text/DecimalFormat;" "setGroupingSize" "(I)V" new-value)))))
(defjava "Landroid/icu/text/DecimalFormat;" "parse" "(Ljava/lang/String;)Ljava/lang/Number;" :ret :jobject
  :args ((text :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")
        "Ljava/text/NumberFormat;"
        "parse"
        "(Ljava/lang/String;)Ljava/lang/Number;"
        text))))
(defjava "Landroid/icu/text/DecimalFormat;" "setMaximumFractionDigits" "(I)V" :ret :void :args
  ((new-value :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")
      "Ljava/text/NumberFormat;"
      "setMaximumFractionDigits"
      "(I)V"
      new-value)))
(defjava "Landroid/icu/text/DecimalFormat;" "setMinimumFractionDigits" "(I)V" :ret :void :args
  ((new-value :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")
      "Ljava/text/NumberFormat;"
      "setMinimumFractionDigits"
      "(I)V"
      new-value)))
(defjava "Landroid/icu/text/DecimalFormat;" "setGroupingUsed" "(Z)V" :ret :void :args
  ((new-value :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")
      "Ljava/text/NumberFormat;"
      "setGroupingUsed"
      "(Z)V"
      new-value)))
(defjava "Landroid/icu/text/DecimalFormat;" "setMaximumSignificantDigits" "(I)V" :ret :void :args
  ((max :jint))
  :access (:public)
  (block method))
(defjava "Landroid/icu/text/DecimalFormat;" "setMinimumSignificantDigits" "(I)V" :ret :void :args
  ((min :jint))
  :access (:public)
  (block method))
(defjava "Landroid/icu/text/DecimalFormat;" "setSignificantDigitsUsed" "(Z)V" :ret :void :args
  ((use-significant-digits :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/icu/text/DecimalFormat;" "setRoundingMode" "(I)V" :ret :void :args
  ((rounding-mode :jint))
  :access (:public)
  (let
    ((d 0))
    (block method
      (when
        (let
          ((%object-1 (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/text/DecimalFormat;"))
            (progn (setq d (dex-check-cast "Ljava/text/DecimalFormat;" %object-1)) t)))
        (dex-invoke-virtual d "Ljava/text/DecimalFormat;" "setRoundingMode" "(Ljava/math/RoundingMode;)V"
          (dex-invoke-static "Ljava/math/RoundingMode;" "valueOf" "(I)Ljava/math/RoundingMode;" rounding-mode))))))
(defjava "Landroid/icu/text/DecimalFormat;" "setDecimalFormatSymbols"
  "(Landroid/icu/text/DecimalFormatSymbols;)V"
  :ret :void
  :args ((new-symbols :jobject))
  :access (:public)
  (let
    ((d 0))
    (block method
      (when
        (let
          ((%object-1 (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/text/DecimalFormat;"))
            (progn (setq d (dex-check-cast "Ljava/text/DecimalFormat;" %object-1)) t)))
        (dex-invoke-virtual d "Ljava/text/DecimalFormat;" "setDecimalFormatSymbols"
          "(Ljava/text/DecimalFormatSymbols;)V"
          (dex-iget-object new-symbols "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
            "Ljava/text/DecimalFormatSymbols;"))))))
(defjava "Landroid/icu/text/DecimalFormat;" "getDecimalFormatSymbols"
  "()Landroid/icu/text/DecimalFormatSymbols;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/icu/text/DecimalFormatSymbols;")))
        (dex-invoke-direct %new-1 "Landroid/icu/text/DecimalFormatSymbols;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/icu/text/DecimalFormat;" "applyPattern" "(Ljava/lang/String;)V" :ret :void :args
  ((pattern :jstring))
  :access (:public)
  (let
    ((d 0))
    (block method
      (when
        (let
          ((%object-1 (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/text/DecimalFormat;"))
            (progn (setq d (dex-check-cast "Ljava/text/DecimalFormat;" %object-1)) t)))
        (dex-invoke-virtual d "Ljava/text/DecimalFormat;" "applyPattern" "(Ljava/lang/String;)V" pattern)))))
(defjava "Landroid/icu/text/DecimalFormat;" "toPattern" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (let
    ((d 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/icu/text/DecimalFormat;" "format" "Ljava/text/NumberFormat;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/text/DecimalFormat;"))
              (progn (setq d (dex-check-cast "Ljava/text/DecimalFormat;" %object-1)) t)))
          (dex-invoke-virtual d "Ljava/text/DecimalFormat;" "toPattern" "()Ljava/lang/String;")
          (dex-const-string ""))))))
(defjava-class "Landroid/icu/text/DecimalFormatSymbols;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/icu/text/DecimalFormatSymbols.java")
(defjava-field "Landroid/icu/text/DecimalFormatSymbols;" "symbols" "Ljava/text/DecimalFormatSymbols;" :type
  :jobject :access
  (:final))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
      "Ljava/text/DecimalFormatSymbols;"
      (let
        ((%new-1 (dex-new-instance "Ljava/text/DecimalFormatSymbols;")))
        (dex-invoke-direct %new-1 "Ljava/text/DecimalFormatSymbols;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "<init>" "(Ljava/util/Locale;)V" :ret :void :args
  ((locale :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
      "Ljava/text/DecimalFormatSymbols;"
      (let
        ((%new-1 (dex-new-instance "Ljava/text/DecimalFormatSymbols;")))
        (dex-invoke-direct %new-1 "Ljava/text/DecimalFormatSymbols;" "<init>" "(Ljava/util/Locale;)V" locale)
        %new-1))))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "getInstance"
  "(Ljava/util/Locale;)Landroid/icu/text/DecimalFormatSymbols;"
  :ret :jobject
  :args ((locale :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/icu/text/DecimalFormatSymbols;")))
        (dex-invoke-direct %new-1 "Landroid/icu/text/DecimalFormatSymbols;" "<init>" "(Ljava/util/Locale;)V"
          locale)
        %new-1))))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "getDecimalSeparator" "()C" :ret :jchar :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
          "Ljava/text/DecimalFormatSymbols;")
        "Ljava/text/DecimalFormatSymbols;"
        "getDecimalSeparator"
        "()C"))))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "getGroupingSeparator" "()C" :ret :jchar :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
          "Ljava/text/DecimalFormatSymbols;")
        "Ljava/text/DecimalFormatSymbols;"
        "getGroupingSeparator"
        "()C"))))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "getMinusSign" "()C" :ret :jchar :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
          "Ljava/text/DecimalFormatSymbols;")
        "Ljava/text/DecimalFormatSymbols;"
        "getMinusSign"
        "()C"))))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "getZeroDigit" "()C" :ret :jchar :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
          "Ljava/text/DecimalFormatSymbols;")
        "Ljava/text/DecimalFormatSymbols;"
        "getZeroDigit"
        "()C"))))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "getDigitStrings" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((digits (dex-new-array "[Ljava/lang/String;" 10)))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless (dex-if-lt i 10) (return-from break-1))
            (block continue-2
              (let*
                ((%array-3 digits) (%index-4 i))
                (dex-aput-object %array-3 %index-4
                  (dex-invoke-static "Ljava/lang/String;" "valueOf" "(C)Ljava/lang/String;"
                    (dex-int-to-char
                      (dex-add-int
                        (dex-invoke-virtual
                          (dex-iget-object this "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
                            "Ljava/text/DecimalFormatSymbols;")
                          "Ljava/text/DecimalFormatSymbols;"
                          "getZeroDigit"
                          "()C")
                        i))))))
            (let* ((%old-5 i) (%new-6 (dex-add-int %old-5 1))) (setq i %new-6) %old-5))))
      (return-from method digits))))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "getExponentSeparator" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
          "Ljava/text/DecimalFormatSymbols;")
        "Ljava/text/DecimalFormatSymbols;"
        "getExponentSeparator"
        "()Ljava/lang/String;"))))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "setDecimalSeparator" "(C)V" :ret :void :args
  ((c :jchar))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
        "Ljava/text/DecimalFormatSymbols;")
      "Ljava/text/DecimalFormatSymbols;"
      "setDecimalSeparator"
      "(C)V"
      c)))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "setGroupingSeparator" "(C)V" :ret :void :args
  ((c :jchar))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
        "Ljava/text/DecimalFormatSymbols;")
      "Ljava/text/DecimalFormatSymbols;"
      "setGroupingSeparator"
      "(C)V"
      c)))
(defjava "Landroid/icu/text/DecimalFormatSymbols;" "setZeroDigit" "(C)V" :ret :void :args
  ((c :jchar))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/icu/text/DecimalFormatSymbols;" "symbols"
        "Ljava/text/DecimalFormatSymbols;")
      "Ljava/text/DecimalFormatSymbols;"
      "setZeroDigit"
      "(C)V"
      c)))
(defjava-class "Landroid/icu/text/NumberFormat;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/icu/text/NumberFormat.java")
(defjava "Landroid/icu/text/NumberFormat;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/icu/text/NumberFormat;" "getInstance" "(Ljava/util/Locale;)Landroid/icu/text/NumberFormat;"
  :ret :jobject
  :args ((locale :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/icu/text/DecimalFormat;")))
        (dex-invoke-direct %new-1 "Landroid/icu/text/DecimalFormat;" "<init>" "(Ljava/text/NumberFormat;)V"
          (dex-invoke-static "Ljava/text/NumberFormat;" "getInstance"
            "(Ljava/util/Locale;)Ljava/text/NumberFormat;"
            locale))
        %new-1))))
(defjava "Landroid/icu/text/NumberFormat;" "getInstance" "()Landroid/icu/text/NumberFormat;" :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/icu/text/NumberFormat;" "getInstance"
        "(Ljava/util/Locale;)Landroid/icu/text/NumberFormat;"
        (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;")))))
(defjava "Landroid/icu/text/NumberFormat;" "format" "(D)Ljava/lang/String;" :ret :jstring :args
  ((number :jdouble))
  :access (:public :abstract))
(defjava "Landroid/icu/text/NumberFormat;" "format" "(J)Ljava/lang/String;" :ret :jstring :args
  ((number :jlong))
  :access (:public :abstract))
(defjava "Landroid/icu/text/NumberFormat;" "parse" "(Ljava/lang/String;)Ljava/lang/Number;" :ret :jobject :args
  ((text :jstring))
  :access (:public :abstract))
(defjava "Landroid/icu/text/NumberFormat;" "setMaximumFractionDigits" "(I)V" :ret :void :args
  ((new-value :jint))
  :access (:public :abstract))
(defjava "Landroid/icu/text/NumberFormat;" "setMinimumFractionDigits" "(I)V" :ret :void :args
  ((new-value :jint))
  :access (:public :abstract))
(defjava "Landroid/icu/text/NumberFormat;" "setGroupingUsed" "(Z)V" :ret :void :args
  ((new-value :jboolean))
  :access (:public :abstract))
(defjava-class "Landroid/icu/text/PluralRules;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/io/Serializable;")
  :access (:public)
  :source "android/icu/text/PluralRules.java")
(defjava-field "Landroid/icu/text/PluralRules;" "serialVersionUID" "J" :type :jlong :access
  (:private :static :final)
  :value 1)
(defjava-field "Landroid/icu/text/PluralRules;" "KEYWORD_ZERO" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "zero"))
(defjava-field "Landroid/icu/text/PluralRules;" "KEYWORD_ONE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "one"))
(defjava-field "Landroid/icu/text/PluralRules;" "KEYWORD_TWO" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "two"))
(defjava-field "Landroid/icu/text/PluralRules;" "KEYWORD_FEW" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "few"))
(defjava-field "Landroid/icu/text/PluralRules;" "KEYWORD_MANY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "many"))
(defjava-field "Landroid/icu/text/PluralRules;" "KEYWORD_OTHER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "other"))
(defjava-field "Landroid/icu/text/PluralRules;" "DEFAULT" "Landroid/icu/text/PluralRules;" :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/icu/text/PluralRules;" "RULES" "[[Ljava/lang/String;" :type :jarray :access
  (:private :static :final))
(defjava-field "Landroid/icu/text/PluralRules;" "description" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/icu/text/PluralRules;" "keywords" "[Ljava/lang/String;" :type :jarray :access
  (:private :final))
(defjava-field "Landroid/icu/text/PluralRules;" "conditions" "[[[Ljava/lang/String;" :type :jarray :access
  (:private :final))
(defjava "Landroid/icu/text/PluralRules;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((description :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/icu/text/PluralRules;" "description" "Ljava/lang/String;" description)
    (let
      ((rules (if (dex-if-nez (dex-invoke-virtual description "Ljava/lang/String;" "isEmpty" "()Z")) (dex-new-array "[Ljava/lang/String;" 0) (dex-invoke-virtual description "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string ";")))))
      (dex-iput-object this "Landroid/icu/text/PluralRules;" "keywords" "[Ljava/lang/String;"
        (dex-new-array "[Ljava/lang/String;" (dex-array-length rules)))
      (dex-iput-object this "Landroid/icu/text/PluralRules;" "conditions" "[[[Ljava/lang/String;"
        (dex-new-array "[[[Ljava/lang/String;" (dex-array-length rules)))
      (let*
        ((k 0))
        (block break-1
          (loop
            (unless (dex-if-lt k (dex-array-length rules)) (return-from break-1))
            (block continue-2
              (let
                ((colon (dex-invoke-virtual (dex-aget-object rules k) "Ljava/lang/String;" "indexOf" "(I)I" 58)))
                (let*
                  ((%array-3 (dex-iget-object this "Landroid/icu/text/PluralRules;" "keywords" "[Ljava/lang/String;"))
                    (%index-4 k))
                  (dex-aput-object %array-3 %index-4
                    (dex-invoke-virtual
                      (dex-invoke-virtual
                        (dex-aget-object rules k)
                        "Ljava/lang/String;"
                        "substring"
                        "(II)Ljava/lang/String;"
                        0
                        colon)
                      "Ljava/lang/String;"
                      "trim"
                      "()Ljava/lang/String;")))
                (let
                  ((or (dex-invoke-virtual (dex-invoke-virtual (dex-aget-object rules k) "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" (dex-add-int colon 1)) "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string " or "))))
                  (let*
                    ((%array-5 (dex-iget-object this "Landroid/icu/text/PluralRules;" "conditions" "[[[Ljava/lang/String;"))
                      (%index-6 k))
                    (dex-aput-object %array-5 %index-6
                      (dex-new-array "[[Ljava/lang/String;" (dex-array-length or))))
                  (let*
                    ((o 0))
                    (block break-7
                      (loop
                        (unless (dex-if-lt o (dex-array-length or)) (return-from break-7))
                        (block continue-8
                          (let*
                            ((%array-9 (dex-aget-object (dex-iget-object this "Landroid/icu/text/PluralRules;" "conditions" "[[[Ljava/lang/String;") k))
                              (%index-10 o))
                            (dex-aput-object %array-9 %index-10
                              (dex-invoke-virtual
                                (dex-invoke-virtual
                                  (dex-aget-object or o)
                                  "Ljava/lang/String;"
                                  "trim"
                                  "()Ljava/lang/String;")
                                "Ljava/lang/String;"
                                "split"
                                "(Ljava/lang/String;)[Ljava/lang/String;"
                                (dex-const-string " and ")))))
                        (setq o (dex-add-int o 1))))))))
            (setq k (dex-add-int k 1))))))))
(defjava "Landroid/icu/text/PluralRules;" "forLocale" "(Ljava/util/Locale;)Landroid/icu/text/PluralRules;" :ret
  :jobject :args
  ((locale :jobject))
  :access (:public :static)
  (block method
    (let
      ((language (dex-invoke-virtual locale "Ljava/util/Locale;" "getLanguage" "()Ljava/lang/String;")))
      (let
        ((region (let ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" language) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "_")) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-invoke-virtual locale "Ljava/util/Locale;" "getCountry" "()Ljava/lang/String;")) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
        (let
          ((found 0))
          (let
            ((%array-9 (dex-sget-object "Landroid/icu/text/PluralRules;" "RULES" "[[Ljava/lang/String;"))
              (%i-10 0)
              (r 0))
            (block break-2
              (loop
                (unless (dex-if-lt %i-10 (dex-array-length %array-9)) (return-from break-2))
                (setq r (dex-aget-object %array-9 %i-10))
                (block continue-3
                  (let
                    ((%array-7 (dex-invoke-virtual (dex-aget-object r 1) "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string " ")))
                      (%i-8 0)
                      (l 0))
                    (block break-4
                      (loop
                        (unless (dex-if-lt %i-8 (dex-array-length %array-7)) (return-from break-4))
                        (setq l (dex-aget-object %array-7 %i-8))
                        (block continue-5
                          (progn
                            (when
                              (dex-if-nez
                                (dex-invoke-virtual l "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                                  region))
                              (return-from method
                                (let
                                  ((%new-6 (dex-new-instance "Landroid/icu/text/PluralRules;")))
                                  (dex-invoke-direct %new-6 "Landroid/icu/text/PluralRules;" "<init>"
                                    "(Ljava/lang/String;)V"
                                    (dex-aget-object r 0))
                                  %new-6)))
                            (when
                              (dex-if-nez
                                (dex-invoke-virtual l "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                                  language))
                              (setq found (dex-aget-object r 0)))))
                        (setq %i-8 (dex-add-int %i-8 1))))))
                (setq %i-10 (dex-add-int %i-10 1)))))
          (return-from method
            (if
              (dex-if-nez found)
              (let
                ((%new-11 (dex-new-instance "Landroid/icu/text/PluralRules;")))
                (dex-invoke-direct %new-11 "Landroid/icu/text/PluralRules;" "<init>" "(Ljava/lang/String;)V"
                  found)
                %new-11)
              (dex-sget-object "Landroid/icu/text/PluralRules;" "DEFAULT" "Landroid/icu/text/PluralRules;"))))))))
(defjava "Landroid/icu/text/PluralRules;" "forLocale"
  "(Landroid/icu/util/ULocale;)Landroid/icu/text/PluralRules;"
  :ret :jobject
  :args ((locale :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/icu/text/PluralRules;" "forLocale"
        "(Ljava/util/Locale;)Landroid/icu/text/PluralRules;"
        (dex-invoke-virtual locale "Landroid/icu/util/ULocale;" "toLocale" "()Ljava/util/Locale;")))))
(defjava "Landroid/icu/text/PluralRules;" "select" "(D)Ljava/lang/String;" :ret :jstring :args
  ((number :jdouble))
  :access (:public)
  (block method
    (let
      ((operands (dex-invoke-static "Landroid/icu/text/PluralRules;" "operands" "(D)[D" number)))
      (let*
        ((k 0))
        (block break-1
          (loop
            (unless
              (dex-if-lt k
                (dex-array-length
                  (dex-iget-object this "Landroid/icu/text/PluralRules;" "keywords" "[Ljava/lang/String;")))
              (return-from break-1))
            (block continue-2
              (let
                ((%array-9 (dex-aget-object (dex-iget-object this "Landroid/icu/text/PluralRules;" "conditions" "[[[Ljava/lang/String;") k))
                  (%i-10 0)
                  (and 0))
                (block break-3
                  (loop
                    (unless (dex-if-lt %i-10 (dex-array-length %array-9)) (return-from break-3))
                    (setq and (dex-aget-object %array-9 %i-10))
                    (block continue-4
                      (let
                        ((all 1))
                        (let
                          ((%array-7 and) (%i-8 0) (relation 0))
                          (block break-5
                            (loop
                              (unless (dex-if-lt %i-8 (dex-array-length %array-7)) (return-from break-5))
                              (setq relation (dex-aget-object %array-7 %i-8))
                              (block continue-6
                                (setq all
                                  (b2i
                                    (and
                                      (dex-if-nez all)
                                      (dex-if-nez
                                        (dex-invoke-static "Landroid/icu/text/PluralRules;" "holds"
                                          "(Ljava/lang/String;[D)Z"
                                          relation
                                          operands))))))
                              (setq %i-8 (dex-add-int %i-8 1)))))
                        (when
                          (dex-if-nez all)
                          (return-from method
                            (dex-aget-object
                              (dex-iget-object this "Landroid/icu/text/PluralRules;" "keywords"
                                "[Ljava/lang/String;")
                              k)))))
                    (setq %i-10 (dex-add-int %i-10 1))))))
            (setq k (dex-add-int k 1)))))
      (return-from method
        (dex-sget-object "Landroid/icu/text/PluralRules;" "KEYWORD_OTHER" "Ljava/lang/String;")))))
(defjava "Landroid/icu/text/PluralRules;" "getKeywords" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((all (let ((%new-1 (dex-new-instance "Ljava/util/LinkedHashSet;"))) (dex-invoke-direct %new-1 "Ljava/util/LinkedHashSet;" "<init>" "()V") %new-1)))
      (dex-invoke-static "Ljava/util/Collections;" "addAll" "(Ljava/util/Collection;[Ljava/lang/Object;)Z" all
        (dex-iget-object this "Landroid/icu/text/PluralRules;" "keywords" "[Ljava/lang/String;"))
      (dex-invoke-interface all "Ljava/util/Set;" "add" "(Ljava/lang/Object;)Z"
        (dex-sget-object "Landroid/icu/text/PluralRules;" "KEYWORD_OTHER" "Ljava/lang/String;"))
      (return-from method all))))
(defjava "Landroid/icu/text/PluralRules;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/icu/text/PluralRules;" "description" "Ljava/lang/String;"))))
(defjava "Landroid/icu/text/PluralRules;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((p 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/icu/text/PluralRules;"))
                (progn (setq p (dex-check-cast "Landroid/icu/text/PluralRules;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object p "Landroid/icu/text/PluralRules;" "description" "Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object this "Landroid/icu/text/PluralRules;" "description" "Ljava/lang/String;")))))))))
(defjava "Landroid/icu/text/PluralRules;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/text/PluralRules;" "description" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "hashCode"
        "()I"))))
(defjava "Landroid/icu/text/PluralRules;" "operands" "(D)[D" :ret :jarray :args
  ((number :jdouble))
  :access (:private :static)
  (block method
    (let
      ((n (dex-invoke-static "Ljava/lang/Math;" "abs" "(D)D" number)))
      (let
        ((i (dex-invoke-static "Ljava/lang/Math;" "floor" "(D)D" n)))
        (let
          ((v 0))
          (when
            (and
              (and
                (dex-if-nez (dex-cmpl-double n i))
                (not (dex-if-nez (dex-invoke-static "Ljava/lang/Double;" "isInfinite" "(D)Z" n))))
              (not (dex-if-nez (dex-invoke-static "Ljava/lang/Double;" "isNaN" "(D)Z" n))))
            (if
              (dex-if-ltz (dex-cmpg-double n (dex-const-double #x41CDCD6500000000)))
              (let
                ((digits (dex-rem-long (dex-double-to-long (dex-mul-double n (dex-int-to-double 1000000))) (dex-int-to-long 1000000))))
                (let*
                  ((mask 10) (count 6))
                  (block break-1
                    (loop
                      (unless (and (dex-if-gtz count) (dex-if-eqz v)) (return-from break-1))
                      (block continue-2
                        (when
                          (dex-if-nez
                            (dex-cmp-long (dex-rem-long digits (dex-int-to-long mask)) (dex-int-to-long 0)))
                          (setq v count)))
                      (setq mask (dex-mul-int mask 10))
                      (setq count (dex-sub-int count 1))))))
              (let
                ((sci (dex-invoke-static "Ljava/lang/String;" "format" "(Ljava/util/Locale;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;" (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;") (dex-const-string "%1.15e") (let ((%varargs-4 (dex-new-array "[Ljava/lang/Object;" 1))) (dex-aput-object %varargs-4 0 (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" n)) %varargs-4))))
                (let
                  ((e (dex-invoke-virtual sci "Ljava/lang/String;" "lastIndexOf" "(I)I" 101)))
                  (setq v
                    (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0
                      (dex-sub-int
                        (dex-sub-int e 2)
                        (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I"
                          (dex-invoke-virtual
                            (dex-invoke-virtual sci "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                              (dex-add-int e 1))
                            "Ljava/lang/String;"
                            "replace"
                            "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Ljava/lang/String;"
                            (dex-const-string "+")
                            (dex-const-string ""))))))
                  (let*
                    ((k (dex-sub-int e 1)))
                    (block break-5
                      (loop
                        (unless
                          (and
                            (dex-if-gtz v)
                            (dex-if-eq (dex-invoke-virtual sci "Ljava/lang/String;" "charAt" "(I)C" k) 48))
                          (return-from break-5))
                        (block continue-6 (setq v (dex-sub-int v 1)))
                        (setq k (dex-sub-int k 1)))))))))
          (let
            ((scale (dex-double-to-long (dex-invoke-static "Ljava/lang/Math;" "pow" "(DD)D" (dex-int-to-double 10) (dex-int-to-double v)))))
            (let
              ((f (if (dex-if-eqz v) (dex-int-to-long 0) (dex-rem-long (dex-invoke-static "Ljava/lang/Math;" "round" "(D)J" (dex-mul-double n (dex-long-to-double scale))) scale))))
              (let
                ((t% f))
                (let
                  ((w v))
                  (block break-9
                    (loop
                      (unless
                        (and
                          (dex-if-nez (dex-cmp-long t% (dex-int-to-long 0)))
                          (dex-if-eqz
                            (dex-cmp-long (dex-rem-long t% (dex-int-to-long 10)) (dex-int-to-long 0))))
                        (return-from break-9))
                      (block continue-10
                        (progn (setq t% (dex-div-long t% (dex-int-to-long 10))) (setq w (dex-sub-int w 1))))))
                  (when (dex-if-eqz (dex-cmp-long f (dex-int-to-long 0))) (setq w 0))
                  (return-from method
                    (let
                      ((%array-12 (dex-new-array "[D" 6)))
                      (dex-aput-wide %array-12 0 n)
                      (dex-aput-wide %array-12 1 i)
                      (dex-aput-wide %array-12 2 (dex-int-to-double v))
                      (dex-aput-wide %array-12 3 (dex-int-to-double w))
                      (dex-aput-wide %array-12 4 (dex-long-to-double f))
                      (dex-aput-wide %array-12 5 (dex-long-to-double t%))
                      %array-12)))))))))))
(defjava "Landroid/icu/text/PluralRules;" "holds" "(Ljava/lang/String;[D)Z" :ret :jboolean :args
  ((relation :jstring) (operands :jarray))
  :access (:private :static)
  (block method
    (let
      ((not (dex-invoke-virtual relation "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z" (dex-const-string "!="))))
      (let
        ((at (dex-invoke-virtual relation "Ljava/lang/String;" "indexOf" "(Ljava/lang/String;)I" (if (dex-if-nez not) (dex-const-string "!=") (dex-const-string "=")))))
        (let
          ((left (dex-invoke-virtual (dex-invoke-virtual relation "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 at) "Ljava/lang/String;" "trim" "()Ljava/lang/String;")))
          (let
            ((value (block switch-1 (let ((%switch-2 (dex-invoke-virtual left "Ljava/lang/String;" "charAt" "(I)C" 0))) (tagbody (dex-sparse-switch %switch-2 ((110) case-3) ((105) case-4) ((118) case-5) ((119) case-6) ((102) case-7) ((116) case-8) ((101 99) case-9) (:default case-10)) case-3 (return-from switch-1 (dex-aget-wide operands 0)) case-4 (return-from switch-1 (dex-aget-wide operands 1)) case-5 (return-from switch-1 (dex-aget-wide operands 2)) case-6 (return-from switch-1 (dex-aget-wide operands 3)) case-7 (return-from switch-1 (dex-aget-wide operands 4)) case-8 (return-from switch-1 (dex-aget-wide operands 5)) case-9 (return-from switch-1 0) case-10 (dex-throw (let ((%new-12 (dex-new-instance "Ljava/lang/IllegalArgumentException;"))) (dex-invoke-direct %new-12 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V" (let ((%builder-11 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-11 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "snx: plural rule operand ")) (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" left) (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string " in ")) (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" relation) (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))) %new-12)))))))
            (let
              ((modulo (dex-invoke-virtual left "Ljava/lang/String;" "indexOf" "(I)I" 37)))
              (when
                (dex-if-gtz modulo)
                (setq value
                  (dex-rem-double value
                    (dex-long-to-double
                      (dex-invoke-static "Ljava/lang/Long;" "parseLong" "(Ljava/lang/String;)J"
                        (dex-invoke-virtual
                          (dex-invoke-virtual left "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                            (dex-add-int modulo 1))
                          "Ljava/lang/String;"
                          "trim"
                          "()Ljava/lang/String;"))))))
              (let
                ((in 0))
                (let
                  ((%array-15 (dex-invoke-virtual (dex-invoke-virtual relation "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" (dex-add-int at (if (dex-if-nez not) 2 1))) "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string ",")))
                    (%i-16 0)
                    (item 0))
                  (block break-13
                    (loop
                      (unless (dex-if-lt %i-16 (dex-array-length %array-15)) (return-from break-13))
                      (setq item (dex-aget-object %array-15 %i-16))
                      (block continue-14
                        (let
                          ((dots (dex-invoke-virtual item "Ljava/lang/String;" "indexOf" "(Ljava/lang/String;)I" (dex-const-string ".."))))
                          (if
                            (dex-if-ltz dots)
                            (setq in
                              (dex-or-int in
                                (b2i
                                  (dex-if-eqz
                                    (dex-cmpl-double value
                                      (dex-long-to-double
                                        (dex-invoke-static "Ljava/lang/Long;" "parseLong"
                                          "(Ljava/lang/String;)J"
                                          (dex-invoke-virtual item "Ljava/lang/String;" "trim"
                                            "()Ljava/lang/String;"))))))))
                            (setq in
                              (dex-or-int in
                                (b2i
                                  (and
                                    (and
                                      (dex-if-eqz
                                        (dex-cmpl-double value
                                          (dex-invoke-static "Ljava/lang/Math;" "floor" "(D)D" value)))
                                      (dex-if-gez
                                        (dex-cmpl-double value
                                          (dex-long-to-double
                                            (dex-invoke-static "Ljava/lang/Long;" "parseLong"
                                              "(Ljava/lang/String;)J"
                                              (dex-invoke-virtual
                                                (dex-invoke-virtual item "Ljava/lang/String;" "substring"
                                                  "(II)Ljava/lang/String;"
                                                  0
                                                  dots)
                                                "Ljava/lang/String;"
                                                "trim"
                                                "()Ljava/lang/String;"))))))
                                    (dex-if-lez
                                      (dex-cmpg-double value
                                        (dex-long-to-double
                                          (dex-invoke-static "Ljava/lang/Long;" "parseLong"
                                            "(Ljava/lang/String;)J"
                                            (dex-invoke-virtual
                                              (dex-invoke-virtual item "Ljava/lang/String;" "substring"
                                                "(I)Ljava/lang/String;"
                                                (dex-add-int dots 2))
                                              "Ljava/lang/String;"
                                              "trim"
                                              "()Ljava/lang/String;"))))))))))))
                      (setq %i-16 (dex-add-int %i-16 1)))))
                (return-from method (b2i (dex-if-ne in not)))))))))))
(defjava "Landroid/icu/text/PluralRules;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/icu/text/PluralRules;" "DEFAULT" "Landroid/icu/text/PluralRules;"
      (let
        ((%new-1 (dex-new-instance "Landroid/icu/text/PluralRules;")))
        (dex-invoke-direct %new-1 "Landroid/icu/text/PluralRules;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string ""))
        %new-1))
    (dex-sput-object "Landroid/icu/text/PluralRules;" "RULES" "[[Ljava/lang/String;"
      (let
        ((%array-2 (dex-new-array "[[Ljava/lang/String;" 38)))
        (dex-aput-object %array-2 0
          (let
            ((%array-3 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-3 0 (dex-const-string "one: i = 0 or n = 1"))
            (dex-aput-object %array-3 1 (dex-const-string "am as bn doi fa gu hi kn pcm zu"))
            %array-3))
        (dex-aput-object %array-2 1
          (let
            ((%array-4 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-4 0 (dex-const-string "one: i = 0 or n = 1;few: n = 2..10"))
            (dex-aput-object %array-4 1 (dex-const-string "shi"))
            %array-4))
        (dex-aput-object %array-2 2
          (let
            ((%array-5 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-5 0 (dex-const-string "one: i = 0,1"))
            (dex-aput-object %array-5 1 (dex-const-string "ff hy kab"))
            %array-5))
        (dex-aput-object %array-2 3
          (let
            ((%array-6 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-6 0
              (dex-const-string
                "one: i = 0,1;many: e = 0 and i != 0 and i % 1000000 = 0 and v = 0 or e != 0..5"))
            (dex-aput-object %array-6 1 (dex-const-string "fr"))
            %array-6))
        (dex-aput-object %array-2 4
          (let
            ((%array-7 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-7 0
              (dex-const-string
                "one: i = 0..1;many: e = 0 and i != 0 and i % 1000000 = 0 and v = 0 or e != 0..5"))
            (dex-aput-object %array-7 1 (dex-const-string "pt"))
            %array-7))
        (dex-aput-object %array-2 5
          (let
            ((%array-8 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-8 0 (dex-const-string "one: i = 1 and v = 0"))
            (dex-aput-object %array-8 1 (dex-const-string "ast de en et fi fy gl ia lij nl sc sv sw ur yi"))
            %array-8))
        (dex-aput-object %array-2 6
          (let
            ((%array-9 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-9 0
              (dex-const-string "one: i = 1 and v = 0 or i = 0 and v != 0;two: i = 2 and v = 0"))
            (dex-aput-object %array-9 1 (dex-const-string "he"))
            %array-9))
        (dex-aput-object %array-2 7
          (let
            ((%array-10 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-10 0
              (dex-const-string "one: i = 1 and v = 0;few: i = 2..4 and v = 0;many: v != 0"))
            (dex-aput-object %array-10 1 (dex-const-string "cs sk"))
            %array-10))
        (dex-aput-object %array-2 8
          (let
            ((%array-11 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-11 0
              (dex-const-string "one: i = 1 and v = 0;few: v != 0 or n = 0 or n != 1 and n % 100 = 1..19"))
            (dex-aput-object %array-11 1 (dex-const-string "ro"))
            %array-11))
        (dex-aput-object %array-2 9
          (let
            ((%array-12 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-12 0
              (dex-const-string
                "one: i = 1 and v = 0;few: v = 0 and i % 10 = 2..4 and i % 100 != 12..14;many: v = 0 and i != 1 and i % 10 = 0..1 or v = 0 and i % 10 = 5..9 or v = 0 and i % 100 = 12..14"))
            (dex-aput-object %array-12 1 (dex-const-string "pl"))
            %array-12))
        (dex-aput-object %array-2 10
          (let
            ((%array-13 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-13 0
              (dex-const-string
                "one: i = 1 and v = 0;many: e = 0 and i != 0 and i % 1000000 = 0 and v = 0 or e != 0..5"))
            (dex-aput-object %array-13 1 (dex-const-string "ca it pt_PT vec"))
            %array-13))
        (dex-aput-object %array-2 11
          (let
            ((%array-14 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-14 0
              (dex-const-string
                "one: n % 10 = 1 and n % 100 != 11,71,91;two: n % 10 = 2 and n % 100 != 12,72,92;few: n % 10 = 3..4,9 and n % 100 != 10..19,70..79,90..99;many: n != 0 and n % 1000000 = 0"))
            (dex-aput-object %array-14 1 (dex-const-string "br"))
            %array-14))
        (dex-aput-object %array-2 12
          (let
            ((%array-15 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-15 0
              (dex-const-string
                "one: n % 10 = 1 and n % 100 != 11..19;few: n % 10 = 2..9 and n % 100 != 11..19;many: f != 0"))
            (dex-aput-object %array-15 1 (dex-const-string "lt"))
            %array-15))
        (dex-aput-object %array-2 13
          (let
            ((%array-16 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-16 0
              (dex-const-string
                "one: n % 10 = 1 and n % 100 != 11;few: n % 10 = 2..4 and n % 100 != 12..14;many: n % 10 = 0 or n % 10 = 5..9 or n % 100 = 11..14"))
            (dex-aput-object %array-16 1 (dex-const-string "be"))
            %array-16))
        (dex-aput-object %array-2 14
          (let
            ((%array-17 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-17 0 (dex-const-string "one: n = 0,1 or i = 0 and f = 1"))
            (dex-aput-object %array-17 1 (dex-const-string "si"))
            %array-17))
        (dex-aput-object %array-2 15
          (let
            ((%array-18 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-18 0 (dex-const-string "one: n = 0..1"))
            (dex-aput-object %array-18 1 (dex-const-string "ak bho csw ln mg nso pa ti"))
            %array-18))
        (dex-aput-object %array-2 16
          (let
            ((%array-19 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-19 0 (dex-const-string "one: n = 0..1 or n = 11..99"))
            (dex-aput-object %array-19 1 (dex-const-string "tzm"))
            %array-19))
        (dex-aput-object %array-2 17
          (let
            ((%array-20 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-20 0 (dex-const-string "one: n = 1"))
            (dex-aput-object %array-20 1
              (dex-const-string
                "af asa az bem bez bg brx ce cgg chr ckb ee el eo eu fo fur gsw ha haw hu jgo jmc ka kk kkj kl ks ksb ku ky lb lg mas mgo ml mn mr nb nd ne nn nnh no nyn om or os ps rm rof rwk saq sd seh sn so sq st syr ta te teo tk tn tr ug uz vun wae xh xog"))
            %array-20))
        (dex-aput-object %array-2 18
          (let
            ((%array-21 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-21 0 (dex-const-string "one: n = 1 or t != 0 and i = 0,1"))
            (dex-aput-object %array-21 1 (dex-const-string "da"))
            %array-21))
        (dex-aput-object %array-2 19
          (let
            ((%array-22 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-22 0
              (dex-const-string "one: n = 1,11;two: n = 2,12;few: n = 3..10,13..19"))
            (dex-aput-object %array-22 1 (dex-const-string "gd"))
            %array-22))
        (dex-aput-object %array-2 20
          (let
            ((%array-23 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-23 0
              (dex-const-string "one: n = 1;two: n = 2;few: n = 0 or n % 100 = 3..10;many: n % 100 = 11..19"))
            (dex-aput-object %array-23 1 (dex-const-string "mt"))
            %array-23))
        (dex-aput-object %array-2 21
          (let
            ((%array-24 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-24 0
              (dex-const-string "one: n = 1;two: n = 2;few: n = 3..6;many: n = 7..10"))
            (dex-aput-object %array-24 1 (dex-const-string "ga"))
            %array-24))
        (dex-aput-object %array-2 22
          (let
            ((%array-25 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-25 0
              (dex-const-string "one: n = 1;many: e = 0 and i != 0 and i % 1000000 = 0 and v = 0 or e != 0..5"))
            (dex-aput-object %array-25 1 (dex-const-string "es"))
            %array-25))
        (dex-aput-object %array-2 23
          (let
            ((%array-26 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-26 0 (dex-const-string "one: n = 1;two: n = 2"))
            (dex-aput-object %array-26 1 (dex-const-string "naq sat se smn sms"))
            %array-26))
        (dex-aput-object %array-2 24
          (let
            ((%array-27 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-27 0
              (dex-const-string "one: t = 0 and i % 10 = 1 and i % 100 != 11 or t % 10 = 1 and t % 100 != 11"))
            (dex-aput-object %array-27 1 (dex-const-string "is"))
            %array-27))
        (dex-aput-object %array-2 25
          (let
            ((%array-28 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-28 0
              (dex-const-string "one: v = 0 and i % 10 = 1 and i % 100 != 11 or f % 10 = 1 and f % 100 != 11"))
            (dex-aput-object %array-28 1 (dex-const-string "mk"))
            %array-28))
        (dex-aput-object %array-2 26
          (let
            ((%array-29 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-29 0
              (dex-const-string
                "one: v = 0 and i % 10 = 1 and i % 100 != 11 or f % 10 = 1 and f % 100 != 11;few: v = 0 and i % 10 = 2..4 and i % 100 != 12..14 or f % 10 = 2..4 and f % 100 != 12..14"))
            (dex-aput-object %array-29 1 (dex-const-string "bs hr sr"))
            %array-29))
        (dex-aput-object %array-2 27
          (let
            ((%array-30 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-30 0
              (dex-const-string
                "one: v = 0 and i % 10 = 1 and i % 100 != 11;few: v = 0 and i % 10 = 2..4 and i % 100 != 12..14;many: v = 0 and i % 10 = 0 or v = 0 and i % 10 = 5..9 or v = 0 and i % 100 = 11..14"))
            (dex-aput-object %array-30 1 (dex-const-string "ru uk"))
            %array-30))
        (dex-aput-object %array-2 28
          (let
            ((%array-31 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-31 0
              (dex-const-string
                "one: v = 0 and i % 10 = 1;two: v = 0 and i % 10 = 2;few: v = 0 and i % 100 = 0,20,40,60,80;many: v != 0"))
            (dex-aput-object %array-31 1 (dex-const-string "gv"))
            %array-31))
        (dex-aput-object %array-2 29
          (let
            ((%array-32 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-32 0
              (dex-const-string
                "one: v = 0 and i % 100 = 1 or f % 100 = 1;two: v = 0 and i % 100 = 2 or f % 100 = 2;few: v = 0 and i % 100 = 3..4 or f % 100 = 3..4"))
            (dex-aput-object %array-32 1 (dex-const-string "dsb hsb"))
            %array-32))
        (dex-aput-object %array-2 30
          (let
            ((%array-33 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-33 0
              (dex-const-string
                "one: v = 0 and i % 100 = 1;two: v = 0 and i % 100 = 2;few: v = 0 and i % 100 = 3..4 or v != 0"))
            (dex-aput-object %array-33 1 (dex-const-string "sl"))
            %array-33))
        (dex-aput-object %array-2 31
          (let
            ((%array-34 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-34 0
              (dex-const-string
                "one: v = 0 and i = 1,2,3 or v = 0 and i % 10 != 4,6,9 or v != 0 and f % 10 != 4,6,9"))
            (dex-aput-object %array-34 1 (dex-const-string "ceb fil"))
            %array-34))
        (dex-aput-object %array-2 32
          (let
            ((%array-35 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-35 0
              (dex-const-string
                "zero: n % 10 = 0 or n % 100 = 11..19 or v = 2 and f % 100 = 11..19;one: n % 10 = 1 and n % 100 != 11 or v = 2 and f % 10 = 1 and f % 100 != 11 or v != 2 and f % 10 = 1"))
            (dex-aput-object %array-35 1 (dex-const-string "lv"))
            %array-35))
        (dex-aput-object %array-2 33
          (let
            ((%array-36 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-36 0 (dex-const-string "zero: n = 0;one: i = 0,1 and n != 0"))
            (dex-aput-object %array-36 1 (dex-const-string "lag"))
            %array-36))
        (dex-aput-object %array-2 34
          (let
            ((%array-37 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-37 0 (dex-const-string "zero: n = 0;one: n = 1"))
            (dex-aput-object %array-37 1 (dex-const-string "blo ksh"))
            %array-37))
        (dex-aput-object %array-2 35
          (let
            ((%array-38 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-38 0
              (dex-const-string
                "zero: n = 0;one: n = 1;two: n % 100 = 2,22,42,62,82 or n % 1000 = 0 and n % 100000 = 1000..20000,40000,60000,80000 or n != 0 and n % 1000000 = 100000;few: n % 100 = 3,23,43,63,83;many: n != 1 and n % 100 = 1,21,41,61,81"))
            (dex-aput-object %array-38 1 (dex-const-string "kw"))
            %array-38))
        (dex-aput-object %array-2 36
          (let
            ((%array-39 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-39 0
              (dex-const-string "zero: n = 0;one: n = 1;two: n = 2;few: n % 100 = 3..10;many: n % 100 = 11..99"))
            (dex-aput-object %array-39 1 (dex-const-string "ar"))
            %array-39))
        (dex-aput-object %array-2 37
          (let
            ((%array-40 (dex-new-array "[Ljava/lang/String;" 2)))
            (dex-aput-object %array-40 0
              (dex-const-string "zero: n = 0;one: n = 1;two: n = 2;few: n = 3;many: n = 6"))
            (dex-aput-object %array-40 1 (dex-const-string "cy"))
            %array-40))
        %array-2))))
(defjava-class "Landroid/icu/util/ULocale;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/io/Serializable;" "Ljava/lang/Comparable;")
  :access (:public :final)
  :source "android/icu/util/ULocale.java")
(defjava-field "Landroid/icu/util/ULocale;" "serialVersionUID" "J" :type :jlong :access
  (:private :static :final)
  :value 1)
(defjava-field "Landroid/icu/util/ULocale;" "LIKELY" "Ljava/util/Map;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/icu/util/ULocale;" "ROOT" "Landroid/icu/util/ULocale;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/icu/util/ULocale;" "ENGLISH" "Landroid/icu/util/ULocale;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/icu/util/ULocale;" "US" "Landroid/icu/util/ULocale;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/icu/util/ULocale;" "JAPANESE" "Landroid/icu/util/ULocale;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/icu/util/ULocale;" "CHINESE" "Landroid/icu/util/ULocale;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;" :type :jobject :access
  (:private :final))
(defjava "Landroid/icu/util/ULocale;" "<init>" "(Ljava/util/Locale;)V" :ret :void :args
  ((locale :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;" locale)))
(defjava "Landroid/icu/util/ULocale;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((locale-id :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/icu/util/ULocale;" "<init>" "(Ljava/util/Locale;)V"
      (dex-invoke-static "Ljava/util/Locale;" "forLanguageTag" "(Ljava/lang/String;)Ljava/util/Locale;"
        (dex-invoke-virtual locale-id "Ljava/lang/String;" "replace" "(CC)Ljava/lang/String;" 95 45)))))
(defjava "Landroid/icu/util/ULocale;" "forLocale" "(Ljava/util/Locale;)Landroid/icu/util/ULocale;" :ret
  :jobject :args
  ((loc :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (if
        (dex-if-eqz loc)
        0
        (let
          ((%new-1 (dex-new-instance "Landroid/icu/util/ULocale;")))
          (dex-invoke-direct %new-1 "Landroid/icu/util/ULocale;" "<init>" "(Ljava/util/Locale;)V" loc)
          %new-1)))))
(defjava "Landroid/icu/util/ULocale;" "forLanguageTag" "(Ljava/lang/String;)Landroid/icu/util/ULocale;" :ret
  :jobject :args
  ((language-tag :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/icu/util/ULocale;")))
        (dex-invoke-direct %new-1 "Landroid/icu/util/ULocale;" "<init>" "(Ljava/util/Locale;)V"
          (dex-invoke-static "Ljava/util/Locale;" "forLanguageTag" "(Ljava/lang/String;)Ljava/util/Locale;"
            language-tag))
        %new-1))))
(defjava "Landroid/icu/util/ULocale;" "getDefault" "()Landroid/icu/util/ULocale;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/icu/util/ULocale;")))
        (dex-invoke-direct %new-1 "Landroid/icu/util/ULocale;" "<init>" "(Ljava/util/Locale;)V"
          (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;"))
        %new-1))))
(defjava "Landroid/icu/util/ULocale;" "toLocale" "()Ljava/util/Locale;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;"))))
(defjava "Landroid/icu/util/ULocale;" "getLanguage" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;")
        "Ljava/util/Locale;"
        "getLanguage"
        "()Ljava/lang/String;"))))
(defjava "Landroid/icu/util/ULocale;" "getScript" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;")
        "Ljava/util/Locale;"
        "getScript"
        "()Ljava/lang/String;"))))
(defjava "Landroid/icu/util/ULocale;" "getCountry" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;")
        "Ljava/util/Locale;"
        "getCountry"
        "()Ljava/lang/String;"))))
(defjava "Landroid/icu/util/ULocale;" "getVariant" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;")
        "Ljava/util/Locale;"
        "getVariant"
        "()Ljava/lang/String;"))))
(defjava "Landroid/icu/util/ULocale;" "toLanguageTag" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;")
        "Ljava/util/Locale;"
        "toLanguageTag"
        "()Ljava/lang/String;"))))
(defjava "Landroid/icu/util/ULocale;" "addLikelySubtags"
  "(Landroid/icu/util/ULocale;)Landroid/icu/util/ULocale;"
  :ret :jobject
  :args ((loc :jobject))
  :access (:public :static)
  (block method
    (let
      ((lang (dex-invoke-virtual loc "Landroid/icu/util/ULocale;" "getLanguage" "()Ljava/lang/String;")))
      (let
        ((script (dex-invoke-virtual loc "Landroid/icu/util/ULocale;" "getScript" "()Ljava/lang/String;")))
        (let
          ((region (dex-invoke-virtual loc "Landroid/icu/util/ULocale;" "getCountry" "()Ljava/lang/String;")))
          (let
            ((likely (dex-check-cast "[Ljava/lang/String;" (dex-invoke-interface (dex-sget-object "Landroid/icu/util/ULocale;" "LIKELY" "Ljava/util/Map;") "Ljava/util/Map;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (if (dex-if-nez (dex-invoke-virtual lang "Ljava/lang/String;" "isEmpty" "()Z")) (dex-const-string "en") lang)))))
            (when (dex-if-eqz likely) (return-from method loc))
            (when
              (and
                (and
                  (dex-if-nez
                    (dex-invoke-virtual lang "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                      (dex-const-string "zh")))
                  (dex-if-nez (dex-invoke-virtual script "Ljava/lang/String;" "isEmpty" "()Z")))
                (or
                  (or
                    (dex-if-nez
                      (dex-invoke-virtual region "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                        (dex-const-string "TW")))
                    (dex-if-nez
                      (dex-invoke-virtual region "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                        (dex-const-string "HK"))))
                  (dex-if-nez
                    (dex-invoke-virtual region "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                      (dex-const-string "MO")))))
              (setq script (dex-const-string "Hant")))
            (let
              ((b (dex-invoke-virtual (let ((%new-1 (dex-new-instance "Ljava/util/Locale$Builder;"))) (dex-invoke-direct %new-1 "Ljava/util/Locale$Builder;" "<init>" "()V") %new-1) "Ljava/util/Locale$Builder;" "setLocale" "(Ljava/util/Locale;)Ljava/util/Locale$Builder;" (dex-iget-object loc "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;"))))
              (when
                (dex-if-nez (dex-invoke-virtual lang "Ljava/lang/String;" "isEmpty" "()Z"))
                (dex-invoke-virtual b "Ljava/util/Locale$Builder;" "setLanguage"
                  "(Ljava/lang/String;)Ljava/util/Locale$Builder;"
                  (dex-const-string "en")))
              (when
                (dex-if-nez (dex-invoke-virtual script "Ljava/lang/String;" "isEmpty" "()Z"))
                (dex-invoke-virtual b "Ljava/util/Locale$Builder;" "setScript"
                  "(Ljava/lang/String;)Ljava/util/Locale$Builder;"
                  (dex-aget-object likely 0)))
              (when
                (dex-if-nez (dex-invoke-virtual region "Ljava/lang/String;" "isEmpty" "()Z"))
                (dex-invoke-virtual b "Ljava/util/Locale$Builder;" "setRegion"
                  "(Ljava/lang/String;)Ljava/util/Locale$Builder;"
                  (if
                    (and
                      (dex-if-nez
                        (dex-invoke-virtual lang "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                          (dex-const-string "zh")))
                      (dex-if-nez
                        (dex-invoke-virtual
                          (dex-const-string "Hant")
                          "Ljava/lang/String;"
                          "equals"
                          "(Ljava/lang/Object;)Z"
                          script)))
                    (dex-const-string "TW")
                    (dex-aget-object likely 1))))
              (return-from method
                (let
                  ((%new-2 (dex-new-instance "Landroid/icu/util/ULocale;")))
                  (dex-invoke-direct %new-2 "Landroid/icu/util/ULocale;" "<init>" "(Ljava/util/Locale;)V"
                    (dex-invoke-virtual b "Ljava/util/Locale$Builder;" "build" "()Ljava/util/Locale;"))
                  %new-2)))))))))
(defjava "Landroid/icu/util/ULocale;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((u 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/icu/util/ULocale;"))
                (progn (setq u (dex-check-cast "Landroid/icu/util/ULocale;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;")
                "Ljava/util/Locale;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object u "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;")))))))))
(defjava "Landroid/icu/util/ULocale;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;")
        "Ljava/util/Locale;"
        "hashCode"
        "()I"))))
(defjava "Landroid/icu/util/ULocale;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/icu/util/ULocale;" "locale" "Ljava/util/Locale;")
        "Ljava/util/Locale;"
        "toString"
        "()Ljava/lang/String;"))))
(defjava "Landroid/icu/util/ULocale;" "compareTo" "(Landroid/icu/util/ULocale;)I" :ret :jint :args
  ((other :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/icu/util/ULocale;" "toString" "()Ljava/lang/String;")
        "Ljava/lang/String;"
        "compareTo"
        "(Ljava/lang/String;)I"
        (dex-invoke-virtual other "Landroid/icu/util/ULocale;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/icu/util/ULocale;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/icu/util/ULocale;" "LIKELY" "Ljava/util/Map;"
      (dex-invoke-static "Ljava/util/Map;" "ofEntries" "([Ljava/util/Map$Entry;)Ljava/util/Map;"
        (let
          ((%varargs-1 (dex-new-array "[Ljava/util/Map$Entry;" 24)))
          (dex-aput-object %varargs-1 0
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "ar")
              (let
                ((%array-2 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-2 0 (dex-const-string "Arab"))
                (dex-aput-object %array-2 1 (dex-const-string "EG"))
                %array-2)))
          (dex-aput-object %varargs-1 1
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "bn")
              (let
                ((%array-3 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-3 0 (dex-const-string "Beng"))
                (dex-aput-object %array-3 1 (dex-const-string "BD"))
                %array-3)))
          (dex-aput-object %varargs-1 2
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "de")
              (let
                ((%array-4 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-4 0 (dex-const-string "Latn"))
                (dex-aput-object %array-4 1 (dex-const-string "DE"))
                %array-4)))
          (dex-aput-object %varargs-1 3
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "el")
              (let
                ((%array-5 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-5 0 (dex-const-string "Grek"))
                (dex-aput-object %array-5 1 (dex-const-string "GR"))
                %array-5)))
          (dex-aput-object %varargs-1 4
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "en")
              (let
                ((%array-6 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-6 0 (dex-const-string "Latn"))
                (dex-aput-object %array-6 1 (dex-const-string "US"))
                %array-6)))
          (dex-aput-object %varargs-1 5
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "es")
              (let
                ((%array-7 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-7 0 (dex-const-string "Latn"))
                (dex-aput-object %array-7 1 (dex-const-string "ES"))
                %array-7)))
          (dex-aput-object %varargs-1 6
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "fa")
              (let
                ((%array-8 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-8 0 (dex-const-string "Arab"))
                (dex-aput-object %array-8 1 (dex-const-string "IR"))
                %array-8)))
          (dex-aput-object %varargs-1 7
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "fr")
              (let
                ((%array-9 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-9 0 (dex-const-string "Latn"))
                (dex-aput-object %array-9 1 (dex-const-string "FR"))
                %array-9)))
          (dex-aput-object %varargs-1 8
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "he")
              (let
                ((%array-10 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-10 0 (dex-const-string "Hebr"))
                (dex-aput-object %array-10 1 (dex-const-string "IL"))
                %array-10)))
          (dex-aput-object %varargs-1 9
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "hi")
              (let
                ((%array-11 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-11 0 (dex-const-string "Deva"))
                (dex-aput-object %array-11 1 (dex-const-string "IN"))
                %array-11)))
          (dex-aput-object %varargs-1 10
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "id")
              (let
                ((%array-12 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-12 0 (dex-const-string "Latn"))
                (dex-aput-object %array-12 1 (dex-const-string "ID"))
                %array-12)))
          (dex-aput-object %varargs-1 11
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "it")
              (let
                ((%array-13 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-13 0 (dex-const-string "Latn"))
                (dex-aput-object %array-13 1 (dex-const-string "IT"))
                %array-13)))
          (dex-aput-object %varargs-1 12
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "ja")
              (let
                ((%array-14 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-14 0 (dex-const-string "Jpan"))
                (dex-aput-object %array-14 1 (dex-const-string "JP"))
                %array-14)))
          (dex-aput-object %varargs-1 13
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "ko")
              (let
                ((%array-15 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-15 0 (dex-const-string "Kore"))
                (dex-aput-object %array-15 1 (dex-const-string "KR"))
                %array-15)))
          (dex-aput-object %varargs-1 14
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "nl")
              (let
                ((%array-16 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-16 0 (dex-const-string "Latn"))
                (dex-aput-object %array-16 1 (dex-const-string "NL"))
                %array-16)))
          (dex-aput-object %varargs-1 15
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "pl")
              (let
                ((%array-17 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-17 0 (dex-const-string "Latn"))
                (dex-aput-object %array-17 1 (dex-const-string "PL"))
                %array-17)))
          (dex-aput-object %varargs-1 16
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "pt")
              (let
                ((%array-18 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-18 0 (dex-const-string "Latn"))
                (dex-aput-object %array-18 1 (dex-const-string "BR"))
                %array-18)))
          (dex-aput-object %varargs-1 17
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "ru")
              (let
                ((%array-19 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-19 0 (dex-const-string "Cyrl"))
                (dex-aput-object %array-19 1 (dex-const-string "RU"))
                %array-19)))
          (dex-aput-object %varargs-1 18
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "sv")
              (let
                ((%array-20 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-20 0 (dex-const-string "Latn"))
                (dex-aput-object %array-20 1 (dex-const-string "SE"))
                %array-20)))
          (dex-aput-object %varargs-1 19
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "th")
              (let
                ((%array-21 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-21 0 (dex-const-string "Thai"))
                (dex-aput-object %array-21 1 (dex-const-string "TH"))
                %array-21)))
          (dex-aput-object %varargs-1 20
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "tr")
              (let
                ((%array-22 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-22 0 (dex-const-string "Latn"))
                (dex-aput-object %array-22 1 (dex-const-string "TR"))
                %array-22)))
          (dex-aput-object %varargs-1 21
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "uk")
              (let
                ((%array-23 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-23 0 (dex-const-string "Cyrl"))
                (dex-aput-object %array-23 1 (dex-const-string "UA"))
                %array-23)))
          (dex-aput-object %varargs-1 22
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "vi")
              (let
                ((%array-24 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-24 0 (dex-const-string "Latn"))
                (dex-aput-object %array-24 1 (dex-const-string "VN"))
                %array-24)))
          (dex-aput-object %varargs-1 23
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "zh")
              (let
                ((%array-25 (dex-new-array "[Ljava/lang/String;" 2)))
                (dex-aput-object %array-25 0 (dex-const-string "Hans"))
                (dex-aput-object %array-25 1 (dex-const-string "CN"))
                %array-25)))
          %varargs-1)))
    (dex-sput-object "Landroid/icu/util/ULocale;" "ROOT" "Landroid/icu/util/ULocale;"
      (let
        ((%new-26 (dex-new-instance "Landroid/icu/util/ULocale;")))
        (dex-invoke-direct %new-26 "Landroid/icu/util/ULocale;" "<init>" "(Ljava/util/Locale;)V"
          (dex-sget-object "Ljava/util/Locale;" "ROOT" "Ljava/util/Locale;"))
        %new-26))
    (dex-sput-object "Landroid/icu/util/ULocale;" "ENGLISH" "Landroid/icu/util/ULocale;"
      (let
        ((%new-27 (dex-new-instance "Landroid/icu/util/ULocale;")))
        (dex-invoke-direct %new-27 "Landroid/icu/util/ULocale;" "<init>" "(Ljava/util/Locale;)V"
          (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))
        %new-27))
    (dex-sput-object "Landroid/icu/util/ULocale;" "US" "Landroid/icu/util/ULocale;"
      (let
        ((%new-28 (dex-new-instance "Landroid/icu/util/ULocale;")))
        (dex-invoke-direct %new-28 "Landroid/icu/util/ULocale;" "<init>" "(Ljava/util/Locale;)V"
          (dex-sget-object "Ljava/util/Locale;" "US" "Ljava/util/Locale;"))
        %new-28))
    (dex-sput-object "Landroid/icu/util/ULocale;" "JAPANESE" "Landroid/icu/util/ULocale;"
      (let
        ((%new-29 (dex-new-instance "Landroid/icu/util/ULocale;")))
        (dex-invoke-direct %new-29 "Landroid/icu/util/ULocale;" "<init>" "(Ljava/util/Locale;)V"
          (dex-sget-object "Ljava/util/Locale;" "JAPANESE" "Ljava/util/Locale;"))
        %new-29))
    (dex-sput-object "Landroid/icu/util/ULocale;" "CHINESE" "Landroid/icu/util/ULocale;"
      (let
        ((%new-30 (dex-new-instance "Landroid/icu/util/ULocale;")))
        (dex-invoke-direct %new-30 "Landroid/icu/util/ULocale;" "<init>" "(Ljava/util/Locale;)V"
          (dex-sget-object "Ljava/util/Locale;" "CHINESE" "Ljava/util/Locale;"))
        %new-30))))
