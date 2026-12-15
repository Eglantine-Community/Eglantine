;;;; org-json.lisp - Java classes of org-json, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Lorg/json/JSON;" :super "Ljava/lang/Object;" :access (:final) :source "org/json/JSON.java")
(defjava "Lorg/json/JSON;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/json/JSON;" "checkDouble" "(D)D" :ret :jdouble :args
  ((d :jdouble))
  :access (:static)
  (block method
    (when
      (or
        (dex-if-nez (dex-invoke-static "Ljava/lang/Double;" "isInfinite" "(D)Z" d))
        (dex-if-nez (dex-invoke-static "Ljava/lang/Double;" "isNaN" "(D)Z" d)))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Lorg/json/JSONException;")))
          (dex-invoke-direct %new-2 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Forbidden numeric value: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(D)Ljava/lang/StringBuilder;"
                d)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (return-from method d)))
(defjava "Lorg/json/JSON;" "toBoolean" "(Ljava/lang/Object;)Ljava/lang/Boolean;" :ret :jobject :args
  ((value :jobject))
  :access (:static)
  (let
    ((b 0) (s 0))
    (block method
      (when
        (let
          ((%object-1 value))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Boolean;"))
            (progn (setq b (dex-check-cast "Ljava/lang/Boolean;" %object-1)) t)))
        (return-from method b))
      (when
        (let
          ((%object-2 value))
          (and
            (dex-if-nez (dex-instance-of %object-2 "Ljava/lang/String;"))
            (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-2)) t)))
        (progn
          (when
            (dex-if-nez
              (dex-invoke-virtual
                (dex-const-string "true")
                "Ljava/lang/String;"
                "equalsIgnoreCase"
                "(Ljava/lang/String;)Z"
                s))
            (return-from method
              (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 1)))
          (when
            (dex-if-nez
              (dex-invoke-virtual
                (dex-const-string "false")
                "Ljava/lang/String;"
                "equalsIgnoreCase"
                "(Ljava/lang/String;)Z"
                s))
            (return-from method
              (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 0)))))
      (return-from method 0))))
(defjava "Lorg/json/JSON;" "toDouble" "(Ljava/lang/Object;)Ljava/lang/Double;" :ret :jobject :args
  ((value :jobject))
  :access (:static)
  (let
    ((d 0) (n 0) (s 0))
    (block method
      (when
        (let
          ((%object-1 value))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Double;"))
            (progn (setq d (dex-check-cast "Ljava/lang/Double;" %object-1)) t)))
        (return-from method d))
      (when
        (let
          ((%object-2 value))
          (and
            (dex-if-nez (dex-instance-of %object-2 "Ljava/lang/Number;"))
            (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-2)) t)))
        (return-from method
          (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;"
            (dex-invoke-virtual n "Ljava/lang/Number;" "doubleValue" "()D"))))
      (when
        (let
          ((%object-3 value))
          (and
            (dex-if-nez (dex-instance-of %object-3 "Ljava/lang/String;"))
            (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-3)) t)))
        (dex-try
          (return-from method
            (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(Ljava/lang/String;)Ljava/lang/Double;" s))
          (:catch ("Ljava/lang/NumberFormatException;") ignored)))
      (return-from method 0))))
(defjava "Lorg/json/JSON;" "toInteger" "(Ljava/lang/Object;)Ljava/lang/Integer;" :ret :jobject :args
  ((value :jobject))
  :access (:static)
  (let
    ((i 0) (n 0) (s 0))
    (block method
      (when
        (let
          ((%object-1 value))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Integer;"))
            (progn (setq i (dex-check-cast "Ljava/lang/Integer;" %object-1)) t)))
        (return-from method i))
      (when
        (let
          ((%object-2 value))
          (and
            (dex-if-nez (dex-instance-of %object-2 "Ljava/lang/Number;"))
            (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-2)) t)))
        (return-from method
          (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
            (dex-invoke-virtual n "Ljava/lang/Number;" "intValue" "()I"))))
      (when
        (let
          ((%object-3 value))
          (and
            (dex-if-nez (dex-instance-of %object-3 "Ljava/lang/String;"))
            (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-3)) t)))
        (dex-try
          (return-from method
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-double-to-int
                (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D" s))))
          (:catch ("Ljava/lang/NumberFormatException;") ignored)))
      (return-from method 0))))
(defjava "Lorg/json/JSON;" "toLong" "(Ljava/lang/Object;)Ljava/lang/Long;" :ret :jobject :args
  ((value :jobject))
  :access (:static)
  (let
    ((l 0) (n 0) (s 0))
    (block method
      (when
        (let
          ((%object-1 value))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Long;"))
            (progn (setq l (dex-check-cast "Ljava/lang/Long;" %object-1)) t)))
        (return-from method l))
      (when
        (let
          ((%object-2 value))
          (and
            (dex-if-nez (dex-instance-of %object-2 "Ljava/lang/Number;"))
            (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-2)) t)))
        (return-from method
          (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;"
            (dex-invoke-virtual n "Ljava/lang/Number;" "longValue" "()J"))))
      (when
        (let
          ((%object-3 value))
          (and
            (dex-if-nez (dex-instance-of %object-3 "Ljava/lang/String;"))
            (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-3)) t)))
        (dex-try
          (return-from method
            (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;"
              (dex-double-to-long
                (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D" s))))
          (:catch ("Ljava/lang/NumberFormatException;") ignored)))
      (return-from method 0))))
(defjava "Lorg/json/JSON;" "toString" "(Ljava/lang/Object;)Ljava/lang/String;" :ret :jstring :args
  ((value :jobject))
  :access (:static)
  (let
    ((s 0))
    (block method
      (when
        (let
          ((%object-1 value))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/String;"))
            (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-1)) t)))
        (return-from method s))
      (return-from method
        (if
          (dex-if-nez value)
          (dex-invoke-static "Lsnx/dalvik/Digits;" "valueOf" "(Ljava/lang/Object;)Ljava/lang/String;" value)
          0)))))
(defjava "Lorg/json/JSON;" "typeMismatch"
  "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
  :ret :jobject
  :args ((index-or-name :jobject) (actual :jobject) (required-type :jstring))
  :access (:static)
  (block method
    (when
      (dex-if-eqz actual)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Lorg/json/JSONException;")))
          (dex-invoke-direct %new-2 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Value at "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                index-or-name)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " is null."))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-throw
      (let
        ((%new-4 (dex-new-instance "Lorg/json/JSONException;")))
        (dex-invoke-direct %new-4 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "Value "))
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
              actual)
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " at "))
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
              index-or-name)
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " of type "))
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-invoke-virtual
                (dex-invoke-virtual actual "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")
                "Ljava/lang/Class;"
                "getName"
                "()Ljava/lang/String;"))
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " cannot be converted to "))
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              required-type)
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-4))))
(defjava "Lorg/json/JSON;" "typeMismatch" "(Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;" :ret
  :jobject :args
  ((actual :jobject) (required-type :jstring))
  :access (:static)
  (block method
    (when
      (dex-if-eqz actual)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Lorg/json/JSONException;")))
          (dex-invoke-direct %new-1 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Value is null."))
          %new-1)))
    (dex-throw
      (let
        ((%new-3 (dex-new-instance "Lorg/json/JSONException;")))
        (dex-invoke-direct %new-3 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "Value "))
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
              actual)
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " of type "))
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-invoke-virtual
                (dex-invoke-virtual actual "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")
                "Ljava/lang/Class;"
                "getName"
                "()Ljava/lang/String;"))
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " cannot be converted to "))
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              required-type)
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-3))))
(defjava-class "Lorg/json/JSONArray;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "org/json/JSONArray.java")
(defjava-field "Lorg/json/JSONArray;" "values" "Ljava/util/List;" :type :jobject :access (:private :final))
(defjava "Lorg/json/JSONArray;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/json/JSONArray;" "<init>" "(Ljava/util/Collection;)V" :ret :void :args
  ((copy-from :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/json/JSONArray;" "<init>" "()V")
    (when
      (dex-if-nez copy-from)
      (let
        ((%iterator-3 (dex-invoke-interface copy-from "Ljava/util/Collection;" "iterator" "()Ljava/util/Iterator;"))
          (o 0))
        (block break-1
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-1))
            (setq o (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-2
              (dex-invoke-virtual this "Lorg/json/JSONArray;" "put" "(Ljava/lang/Object;)Lorg/json/JSONArray;"
                (dex-invoke-static "Lorg/json/JSONObject;" "wrap" "(Ljava/lang/Object;)Ljava/lang/Object;" o)))))))))
(defjava "Lorg/json/JSONArray;" "<init>" "(Lorg/json/JSONTokener;)V" :ret :void :args
  ((read-from :jobject))
  :access (:public :constructor)
  (let
    ((a 0))
    (block method
      (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
      (let
        ((object (dex-invoke-virtual read-from "Lorg/json/JSONTokener;" "nextValue" "()Ljava/lang/Object;")))
        (when
          (not
            (let
              ((%object-1 object))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONArray;"))
                (progn (setq a (dex-check-cast "Lorg/json/JSONArray;" %object-1)) t))))
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              object
              (dex-const-string "JSONArray"))))
        (dex-iput-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;"
          (dex-iget-object a "Lorg/json/JSONArray;" "values" "Ljava/util/List;"))))))
(defjava "Lorg/json/JSONArray;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((json :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/json/JSONArray;" "<init>" "(Lorg/json/JSONTokener;)V"
      (let
        ((%new-1 (dex-new-instance "Lorg/json/JSONTokener;")))
        (dex-invoke-direct %new-1 "Lorg/json/JSONTokener;" "<init>" "(Ljava/lang/String;)V" json)
        %new-1))))
(defjava "Lorg/json/JSONArray;" "<init>" "(Ljava/lang/Object;)V" :ret :void :args
  ((array :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-invoke-virtual array "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")
            "Ljava/lang/Class;"
            "isArray"
            "()Z")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Lorg/json/JSONException;")))
          (dex-invoke-direct %new-2 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Not a primitive array: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-invoke-virtual array "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (let
      ((length (dex-invoke-static "Ljava/lang/reflect/Array;" "getLength" "(Ljava/lang/Object;)I" array)))
      (dex-iput-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;"
        (let
          ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "(I)V" length)
          %new-3))
      (let*
        ((i 0))
        (block break-4
          (loop
            (unless (dex-if-lt i length) (return-from break-4))
            (block continue-5
              (dex-invoke-virtual this "Lorg/json/JSONArray;" "put" "(Ljava/lang/Object;)Lorg/json/JSONArray;"
                (dex-invoke-static "Lorg/json/JSONObject;" "wrap" "(Ljava/lang/Object;)Ljava/lang/Object;"
                  (dex-invoke-static "Ljava/lang/reflect/Array;" "get"
                    "(Ljava/lang/Object;I)Ljava/lang/Object;"
                    array
                    i))))
            (setq i (dex-add-int i 1))))))))
(defjava "Lorg/json/JSONArray;" "length" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
        "Ljava/util/List;"
        "size"
        "()I"))))
(defjava "Lorg/json/JSONArray;" "put" "(Z)Lorg/json/JSONArray;" :ret :jobject :args
  ((value :jboolean))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" value))
    (return-from method this)))
(defjava "Lorg/json/JSONArray;" "put" "(D)Lorg/json/JSONArray;" :ret :jobject :args
  ((value :jdouble))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;"
        (dex-invoke-static "Lorg/json/JSON;" "checkDouble" "(D)D" value)))
    (return-from method this)))
(defjava "Lorg/json/JSONArray;" "put" "(I)Lorg/json/JSONArray;" :ret :jobject :args
  ((value :jint))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" value))
    (return-from method this)))
(defjava "Lorg/json/JSONArray;" "put" "(J)Lorg/json/JSONArray;" :ret :jobject :args
  ((value :jlong))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" value))
    (return-from method this)))
(defjava "Lorg/json/JSONArray;" "put" "(Ljava/lang/Object;)Lorg/json/JSONArray;" :ret :jobject :args
  ((value :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      value)
    (return-from method this)))
(defjava "Lorg/json/JSONArray;" "checkedPut" "(Ljava/lang/Object;)V" :ret :void :args
  ((value :jobject))
  (let
    ((n 0))
    (block method
      (when
        (let
          ((%object-1 value))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
            (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
        (dex-invoke-static "Lorg/json/JSON;" "checkDouble" "(D)D"
          (dex-invoke-virtual n "Ljava/lang/Number;" "doubleValue" "()D")))
      (dex-invoke-virtual this "Lorg/json/JSONArray;" "put" "(Ljava/lang/Object;)Lorg/json/JSONArray;" value))))
(defjava "Lorg/json/JSONArray;" "put" "(IZ)Lorg/json/JSONArray;" :ret :jobject :args
  ((index :jint) (value :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONArray;" "put" "(ILjava/lang/Object;)Lorg/json/JSONArray;" index
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" value)))))
(defjava "Lorg/json/JSONArray;" "put" "(ID)Lorg/json/JSONArray;" :ret :jobject :args
  ((index :jint) (value :jdouble))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONArray;" "put" "(ILjava/lang/Object;)Lorg/json/JSONArray;" index
        (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" value)))))
(defjava "Lorg/json/JSONArray;" "put" "(II)Lorg/json/JSONArray;" :ret :jobject :args
  ((index :jint) (value :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONArray;" "put" "(ILjava/lang/Object;)Lorg/json/JSONArray;" index
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" value)))))
(defjava "Lorg/json/JSONArray;" "put" "(IJ)Lorg/json/JSONArray;" :ret :jobject :args
  ((index :jint) (value :jlong))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONArray;" "put" "(ILjava/lang/Object;)Lorg/json/JSONArray;" index
        (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" value)))))
(defjava "Lorg/json/JSONArray;" "put" "(ILjava/lang/Object;)Lorg/json/JSONArray;" :ret :jobject :args
  ((index :jint) (value :jobject))
  :access (:public)
  (let
    ((n 0))
    (block method
      (when
        (let
          ((%object-1 value))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
            (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
        (dex-invoke-static "Lorg/json/JSON;" "checkDouble" "(D)D"
          (dex-invoke-virtual n "Ljava/lang/Number;" "doubleValue" "()D")))
      (block break-2
        (loop
          (unless
            (dex-if-le
              (dex-invoke-interface
                (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
                "Ljava/util/List;"
                "size"
                "()I")
              index)
            (return-from break-2))
          (block continue-3
            (dex-invoke-interface
              (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
              "Ljava/util/List;"
              "add"
              "(Ljava/lang/Object;)Z"
              0))))
      (dex-invoke-interface
        (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
        "Ljava/util/List;"
        "set"
        "(ILjava/lang/Object;)Ljava/lang/Object;"
        index
        value)
      (return-from method this))))
(defjava "Lorg/json/JSONArray;" "isNull" "(I)Z" :ret :jboolean :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((value (dex-invoke-virtual this "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" index)))
      (return-from method
        (b2i
          (or
            (dex-if-eqz value)
            (dex-if-eq value (dex-sget-object "Lorg/json/JSONObject;" "NULL" "Ljava/lang/Object;"))))))))
(defjava "Lorg/json/JSONArray;" "get" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (dex-try
      (let
        ((value (dex-invoke-interface (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;") "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" index)))
        (when
          (dex-if-eqz value)
          (dex-throw
            (let
              ((%new-2 (dex-new-instance "Lorg/json/JSONException;")))
              (dex-invoke-direct %new-2 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
                (let
                  ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "Value at "))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(I)Ljava/lang/StringBuilder;"
                    index)
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string " is null."))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
              %new-2)))
        (return-from method value))
      (:catch
        ("Ljava/lang/IndexOutOfBoundsException;")
        e
        (dex-throw
          (let
            ((%new-4 (dex-new-instance "Lorg/json/JSONException;")))
            (dex-invoke-direct %new-4 "Lorg/json/JSONException;" "<init>"
              "(Ljava/lang/String;Ljava/lang/Throwable;)V"
              (let
                ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Index "))
                (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  index)
                (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string " out of range [0.."))
                (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  (dex-invoke-interface
                    (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
                    "Ljava/util/List;"
                    "size"
                    "()I"))
                (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string ")"))
                (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
              e)
            %new-4))))))
(defjava "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (or
          (dex-if-ltz index)
          (dex-if-ge index
            (dex-invoke-interface
              (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
              "Ljava/util/List;"
              "size"
              "()I")))
        0
        (dex-invoke-interface
          (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
          "Ljava/util/List;"
          "get"
          "(I)Ljava/lang/Object;"
          index)))))
(defjava "Lorg/json/JSONArray;" "remove" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (or
          (dex-if-ltz index)
          (dex-if-ge index
            (dex-invoke-interface
              (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
              "Ljava/util/List;"
              "size"
              "()I")))
        0
        (dex-invoke-interface
          (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
          "Ljava/util/List;"
          "remove"
          "(I)Ljava/lang/Object;"
          index)))))
(defjava "Lorg/json/JSONArray;" "getBoolean" "(I)Z" :ret :jboolean :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((object (dex-invoke-virtual this "Lorg/json/JSONArray;" "get" "(I)Ljava/lang/Object;" index)))
      (let
        ((result (dex-invoke-static "Lorg/json/JSON;" "toBoolean" "(Ljava/lang/Object;)Ljava/lang/Boolean;" object)))
        (when
          (dex-if-eqz result)
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" index)
              object
              (dex-const-string "boolean"))))
        (return-from method (dex-invoke-virtual result "Ljava/lang/Boolean;" "booleanValue" "()Z"))))))
(defjava "Lorg/json/JSONArray;" "optBoolean" "(I)Z" :ret :jboolean :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Lorg/json/JSONArray;" "optBoolean" "(IZ)Z" index 0))))
(defjava "Lorg/json/JSONArray;" "optBoolean" "(IZ)Z" :ret :jboolean :args
  ((index :jint) (fallback :jboolean))
  :access (:public)
  (block method
    (let
      ((r (dex-invoke-static "Lorg/json/JSON;" "toBoolean" "(Ljava/lang/Object;)Ljava/lang/Boolean;" (dex-invoke-virtual this "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" index))))
      (return-from method
        (if (dex-if-nez r) (dex-invoke-virtual r "Ljava/lang/Boolean;" "booleanValue" "()Z") fallback)))))
(defjava "Lorg/json/JSONArray;" "getDouble" "(I)D" :ret :jdouble :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((object (dex-invoke-virtual this "Lorg/json/JSONArray;" "get" "(I)Ljava/lang/Object;" index)))
      (let
        ((result (dex-invoke-static "Lorg/json/JSON;" "toDouble" "(Ljava/lang/Object;)Ljava/lang/Double;" object)))
        (when
          (dex-if-eqz result)
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" index)
              object
              (dex-const-string "double"))))
        (return-from method (dex-invoke-virtual result "Ljava/lang/Double;" "doubleValue" "()D"))))))
(defjava "Lorg/json/JSONArray;" "optDouble" "(I)D" :ret :jdouble :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONArray;" "optDouble" "(ID)D" index
        (dex-sget-wide "Ljava/lang/Double;" "NaN" "D")))))
(defjava "Lorg/json/JSONArray;" "optDouble" "(ID)D" :ret :jdouble :args
  ((index :jint) (fallback :jdouble))
  :access (:public)
  (block method
    (let
      ((r (dex-invoke-static "Lorg/json/JSON;" "toDouble" "(Ljava/lang/Object;)Ljava/lang/Double;" (dex-invoke-virtual this "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" index))))
      (return-from method
        (if (dex-if-nez r) (dex-invoke-virtual r "Ljava/lang/Double;" "doubleValue" "()D") fallback)))))
(defjava "Lorg/json/JSONArray;" "getInt" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((object (dex-invoke-virtual this "Lorg/json/JSONArray;" "get" "(I)Ljava/lang/Object;" index)))
      (let
        ((result (dex-invoke-static "Lorg/json/JSON;" "toInteger" "(Ljava/lang/Object;)Ljava/lang/Integer;" object)))
        (when
          (dex-if-eqz result)
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" index)
              object
              (dex-const-string "int"))))
        (return-from method (dex-invoke-virtual result "Ljava/lang/Integer;" "intValue" "()I"))))))
(defjava "Lorg/json/JSONArray;" "optInt" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Lorg/json/JSONArray;" "optInt" "(II)I" index 0))))
(defjava "Lorg/json/JSONArray;" "optInt" "(II)I" :ret :jint :args
  ((index :jint) (fallback :jint))
  :access (:public)
  (block method
    (let
      ((r (dex-invoke-static "Lorg/json/JSON;" "toInteger" "(Ljava/lang/Object;)Ljava/lang/Integer;" (dex-invoke-virtual this "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" index))))
      (return-from method
        (if (dex-if-nez r) (dex-invoke-virtual r "Ljava/lang/Integer;" "intValue" "()I") fallback)))))
(defjava "Lorg/json/JSONArray;" "getLong" "(I)J" :ret :jlong :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((object (dex-invoke-virtual this "Lorg/json/JSONArray;" "get" "(I)Ljava/lang/Object;" index)))
      (let
        ((result (dex-invoke-static "Lorg/json/JSON;" "toLong" "(Ljava/lang/Object;)Ljava/lang/Long;" object)))
        (when
          (dex-if-eqz result)
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" index)
              object
              (dex-const-string "long"))))
        (return-from method (dex-invoke-virtual result "Ljava/lang/Long;" "longValue" "()J"))))))
(defjava "Lorg/json/JSONArray;" "optLong" "(I)J" :ret :jlong :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Lorg/json/JSONArray;" "optLong" "(IJ)J" index 0))))
(defjava "Lorg/json/JSONArray;" "optLong" "(IJ)J" :ret :jlong :args
  ((index :jint) (fallback :jlong))
  :access (:public)
  (block method
    (let
      ((r (dex-invoke-static "Lorg/json/JSON;" "toLong" "(Ljava/lang/Object;)Ljava/lang/Long;" (dex-invoke-virtual this "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" index))))
      (return-from method
        (if (dex-if-nez r) (dex-invoke-virtual r "Ljava/lang/Long;" "longValue" "()J") fallback)))))
(defjava "Lorg/json/JSONArray;" "getString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((object (dex-invoke-virtual this "Lorg/json/JSONArray;" "get" "(I)Ljava/lang/Object;" index)))
      (let
        ((result (dex-invoke-static "Lorg/json/JSON;" "toString" "(Ljava/lang/Object;)Ljava/lang/String;" object)))
        (when
          (dex-if-eqz result)
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" index)
              object
              (dex-const-string "String"))))
        (return-from method result)))))
(defjava "Lorg/json/JSONArray;" "optString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONArray;" "optString" "(ILjava/lang/String;)Ljava/lang/String;"
        index
        (dex-const-string "")))))
(defjava "Lorg/json/JSONArray;" "optString" "(ILjava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((index :jint) (fallback :jstring))
  :access (:public)
  (block method
    (let
      ((r (dex-invoke-static "Lorg/json/JSON;" "toString" "(Ljava/lang/Object;)Ljava/lang/String;" (dex-invoke-virtual this "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" index))))
      (return-from method (if (dex-if-nez r) r fallback)))))
(defjava "Lorg/json/JSONArray;" "getJSONArray" "(I)Lorg/json/JSONArray;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (let
    ((a 0))
    (block method
      (let
        ((object (dex-invoke-virtual this "Lorg/json/JSONArray;" "get" "(I)Ljava/lang/Object;" index)))
        (when
          (let
            ((%object-1 object))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONArray;"))
              (progn (setq a (dex-check-cast "Lorg/json/JSONArray;" %object-1)) t)))
          (return-from method a))
        (dex-throw
          (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
            "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" index)
            object
            (dex-const-string "JSONArray")))))))
(defjava "Lorg/json/JSONArray;" "optJSONArray" "(I)Lorg/json/JSONArray;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (let
    ((a 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-virtual this "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" index)))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONArray;"))
              (progn (setq a (dex-check-cast "Lorg/json/JSONArray;" %object-1)) t)))
          a
          0)))))
(defjava "Lorg/json/JSONArray;" "getJSONObject" "(I)Lorg/json/JSONObject;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (let
    ((o 0))
    (block method
      (let
        ((object (dex-invoke-virtual this "Lorg/json/JSONArray;" "get" "(I)Ljava/lang/Object;" index)))
        (when
          (let
            ((%object-1 object))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONObject;"))
              (progn (setq o (dex-check-cast "Lorg/json/JSONObject;" %object-1)) t)))
          (return-from method o))
        (dex-throw
          (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
            "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" index)
            object
            (dex-const-string "JSONObject")))))))
(defjava "Lorg/json/JSONArray;" "optJSONObject" "(I)Lorg/json/JSONObject;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (let
    ((o 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-virtual this "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" index)))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONObject;"))
              (progn (setq o (dex-check-cast "Lorg/json/JSONObject;" %object-1)) t)))
          o
          0)))))
(defjava "Lorg/json/JSONArray;" "toJSONObject" "(Lorg/json/JSONArray;)Lorg/json/JSONObject;" :ret :jobject
  :args ((names :jobject))
  :access (:public)
  (block method
    (let
      ((result (let ((%new-1 (dex-new-instance "Lorg/json/JSONObject;"))) (dex-invoke-direct %new-1 "Lorg/json/JSONObject;" "<init>" "()V") %new-1)))
      (let
        ((length (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" (dex-invoke-virtual names "Lorg/json/JSONArray;" "length" "()I") (dex-invoke-interface (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;") "Ljava/util/List;" "size" "()I"))))
        (when (dex-if-eqz length) (return-from method 0))
        (let*
          ((i 0))
          (block break-2
            (loop
              (unless (dex-if-lt i length) (return-from break-2))
              (block continue-3
                (dex-invoke-virtual result "Lorg/json/JSONObject;" "put"
                  "(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;"
                  (dex-invoke-static "Lorg/json/JSON;" "toString" "(Ljava/lang/Object;)Ljava/lang/String;"
                    (dex-invoke-virtual names "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" i))
                  (dex-invoke-virtual this "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" i)))
              (setq i (dex-add-int i 1)))))
        (return-from method result)))))
(defjava "Lorg/json/JSONArray;" "join" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((separator :jstring))
  :access (:public)
  (block method
    (let
      ((stringer (let ((%new-1 (dex-new-instance "Lorg/json/JSONStringer;"))) (dex-invoke-direct %new-1 "Lorg/json/JSONStringer;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "open"
        "(Lorg/json/JSONStringer$Scope;Ljava/lang/String;)Lorg/json/JSONStringer;"
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NULL" "Lorg/json/JSONStringer$Scope;")
        (dex-const-string ""))
      (let*
        ((i 0))
        (block break-2
          (loop
            (unless
              (dex-if-lt i
                (dex-invoke-interface
                  (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
                  "Ljava/util/List;"
                  "size"
                  "()I"))
              (return-from break-2))
            (block continue-3
              (progn
                (when
                  (dex-if-gtz i)
                  (dex-invoke-virtual
                    (dex-iget-object stringer "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
                    "Ljava/lang/StringBuilder;"
                    "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    separator))
                (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "value"
                  "(Ljava/lang/Object;)Lorg/json/JSONStringer;"
                  (dex-invoke-interface
                    (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
                    "Ljava/util/List;"
                    "get"
                    "(I)Ljava/lang/Object;"
                    i))))
            (setq i (dex-add-int i 1)))))
      (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "close"
        "(Lorg/json/JSONStringer$Scope;Lorg/json/JSONStringer$Scope;Ljava/lang/String;)Lorg/json/JSONStringer;"
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NULL" "Lorg/json/JSONStringer$Scope;")
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NULL" "Lorg/json/JSONStringer$Scope;")
        (dex-const-string ""))
      (return-from method
        (dex-invoke-virtual
          (dex-iget-object stringer "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
          "Ljava/lang/StringBuilder;"
          "toString"
          "()Ljava/lang/String;")))))
(defjava "Lorg/json/JSONArray;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (dex-try
      (let
        ((stringer (let ((%new-1 (dex-new-instance "Lorg/json/JSONStringer;"))) (dex-invoke-direct %new-1 "Lorg/json/JSONStringer;" "<init>" "()V") %new-1)))
        (dex-invoke-virtual this "Lorg/json/JSONArray;" "writeTo" "(Lorg/json/JSONStringer;)V" stringer)
        (return-from method
          (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "toString" "()Ljava/lang/String;")))
      (:catch ("Lorg/json/JSONException;") e (return-from method 0)))))
(defjava "Lorg/json/JSONArray;" "toString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((indent-spaces :jint))
  :access (:public)
  (block method
    (let
      ((stringer (let ((%new-1 (dex-new-instance "Lorg/json/JSONStringer;"))) (dex-invoke-direct %new-1 "Lorg/json/JSONStringer;" "<init>" "(I)V" indent-spaces) %new-1)))
      (dex-invoke-virtual this "Lorg/json/JSONArray;" "writeTo" "(Lorg/json/JSONStringer;)V" stringer)
      (return-from method
        (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "toString" "()Ljava/lang/String;")))))
(defjava "Lorg/json/JSONArray;" "writeTo" "(Lorg/json/JSONStringer;)V" :ret :void :args
  ((stringer :jobject))
  (block method
    (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "array" "()Lorg/json/JSONStringer;")
    (let
      ((%iterator-3 (dex-invoke-interface (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;") "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
        (value 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq value (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "value"
              "(Ljava/lang/Object;)Lorg/json/JSONStringer;"
              value)))))
    (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "endArray" "()Lorg/json/JSONStringer;")))
(defjava "Lorg/json/JSONArray;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((a 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONArray;"))
                (progn (setq a (dex-check-cast "Lorg/json/JSONArray;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-interface
                (dex-iget-object a "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
                "Ljava/util/List;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")))))))))
(defjava "Lorg/json/JSONArray;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Lorg/json/JSONArray;" "values" "Ljava/util/List;")
        "Ljava/util/List;"
        "hashCode"
        "()I"))))
(defjava-class "Lorg/json/JSONException;" :super "Ljava/lang/Exception;" :access
  (:public)
  :source "org/json/JSONException.java")
(defjava "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret :void :args
  ((message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      message
      cause)))
(defjava "Lorg/json/JSONException;" "<init>" "(Ljava/lang/Throwable;)V" :ret :void :args
  ((cause :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/Throwable;)V" cause)))
(defjava-class "Lorg/json/JSONObject;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "org/json/JSONObject.java")
(defjava-field "Lorg/json/JSONObject;" "NULL" "Ljava/lang/Object;" :type :jobject :access
  (:public :static :final))
(defjava-field "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;" :type :jobject :access
  (:private :final))
(defjava "Lorg/json/JSONObject;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/json/JSONObject;" "<init>" "(Ljava/util/Map;)V" :ret :void :args
  ((copy-from :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/json/JSONObject;" "<init>" "()V")
    (let
      ((%iterator-4 (dex-invoke-interface (dex-invoke-interface copy-from "Ljava/util/Map;" "entrySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
        (o 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq o (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (let
              ((e (dex-check-cast "Ljava/util/Map$Entry;" o)))
              (let
                ((key (dex-check-cast "Ljava/lang/String;" (dex-invoke-interface e "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;"))))
                (when
                  (dex-if-eqz key)
                  (dex-throw
                    (let
                      ((%new-3 (dex-new-instance "Ljava/lang/NullPointerException;")))
                      (dex-invoke-direct %new-3 "Ljava/lang/NullPointerException;" "<init>"
                        "(Ljava/lang/String;)V"
                        (dex-const-string "key == null"))
                      %new-3)))
                (dex-invoke-virtual
                  (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
                  "Ljava/util/LinkedHashMap;"
                  "put"
                  "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                  key
                  (dex-invoke-static "Lorg/json/JSONObject;" "wrap" "(Ljava/lang/Object;)Ljava/lang/Object;"
                    (dex-invoke-interface e "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;")))))))))))
(defjava "Lorg/json/JSONObject;" "<init>" "(Lorg/json/JSONTokener;)V" :ret :void :args
  ((read-from :jobject))
  :access (:public :constructor)
  (let
    ((o 0))
    (block method
      (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
      (let
        ((object (dex-invoke-virtual read-from "Lorg/json/JSONTokener;" "nextValue" "()Ljava/lang/Object;")))
        (when
          (not
            (let
              ((%object-1 object))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONObject;"))
                (progn (setq o (dex-check-cast "Lorg/json/JSONObject;" %object-1)) t))))
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              object
              (dex-const-string "JSONObject"))))
        (dex-iput-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;"
          (dex-iget-object o "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;"))))))
(defjava "Lorg/json/JSONObject;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((json :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/json/JSONObject;" "<init>" "(Lorg/json/JSONTokener;)V"
      (let
        ((%new-1 (dex-new-instance "Lorg/json/JSONTokener;")))
        (dex-invoke-direct %new-1 "Lorg/json/JSONTokener;" "<init>" "(Ljava/lang/String;)V" json)
        %new-1))))
(defjava "Lorg/json/JSONObject;" "<init>" "(Lorg/json/JSONObject;[Ljava/lang/String;)V" :ret :void :args
  ((copy-from :jobject) (names :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/json/JSONObject;" "<init>" "()V")
    (let
      ((%array-3 names) (%i-4 0) (name 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq name (dex-aget-object %array-3 %i-4))
          (block continue-2
            (let
              ((value (dex-invoke-virtual copy-from "Lorg/json/JSONObject;" "opt" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
              (when
                (dex-if-nez value)
                (dex-invoke-virtual
                  (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
                  "Ljava/util/LinkedHashMap;"
                  "put"
                  "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                  name
                  value))))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Lorg/json/JSONObject;" "length" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "size"
        "()I"))))
(defjava "Lorg/json/JSONObject;" "put" "(Ljava/lang/String;Z)Lorg/json/JSONObject;" :ret :jobject :args
  ((name :jstring) (value :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-invoke-virtual this "Lorg/json/JSONObject;" "checkName" "(Ljava/lang/String;)Ljava/lang/String;"
        name)
      (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" value))
    (return-from method this)))
(defjava "Lorg/json/JSONObject;" "put" "(Ljava/lang/String;D)Lorg/json/JSONObject;" :ret :jobject :args
  ((name :jstring) (value :jdouble))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-invoke-virtual this "Lorg/json/JSONObject;" "checkName" "(Ljava/lang/String;)Ljava/lang/String;"
        name)
      (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;"
        (dex-invoke-static "Lorg/json/JSON;" "checkDouble" "(D)D" value)))
    (return-from method this)))
(defjava "Lorg/json/JSONObject;" "put" "(Ljava/lang/String;I)Lorg/json/JSONObject;" :ret :jobject :args
  ((name :jstring) (value :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-invoke-virtual this "Lorg/json/JSONObject;" "checkName" "(Ljava/lang/String;)Ljava/lang/String;"
        name)
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" value))
    (return-from method this)))
(defjava "Lorg/json/JSONObject;" "put" "(Ljava/lang/String;J)Lorg/json/JSONObject;" :ret :jobject :args
  ((name :jstring) (value :jlong))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-invoke-virtual this "Lorg/json/JSONObject;" "checkName" "(Ljava/lang/String;)Ljava/lang/String;"
        name)
      (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" value))
    (return-from method this)))
(defjava "Lorg/json/JSONObject;" "put" "(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;" :ret
  :jobject :args
  ((name :jstring) (value :jobject))
  :access (:public)
  (let
    ((n 0))
    (block method
      (when
        (dex-if-eqz value)
        (progn
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
            "Ljava/util/LinkedHashMap;"
            "remove"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            name)
          (return-from method this)))
      (when
        (let
          ((%object-1 value))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
            (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
        (dex-invoke-static "Lorg/json/JSON;" "checkDouble" "(D)D"
          (dex-invoke-virtual n "Ljava/lang/Number;" "doubleValue" "()D")))
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-virtual this "Lorg/json/JSONObject;" "checkName" "(Ljava/lang/String;)Ljava/lang/String;"
          name)
        value)
      (return-from method this))))
(defjava "Lorg/json/JSONObject;" "putOpt" "(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;" :ret
  :jobject :args
  ((name :jstring) (value :jobject))
  :access (:public)
  (block method
    (when (or (dex-if-eqz name) (dex-if-eqz value)) (return-from method this))
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONObject;" "put"
        "(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;"
        name
        value))))
(defjava "Lorg/json/JSONObject;" "accumulate" "(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;"
  :ret :jobject
  :args ((name :jstring) (value :jobject))
  :access (:public)
  (let
    ((a 0))
    (block method
      (let
        ((current (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;") "Ljava/util/LinkedHashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-invoke-virtual this "Lorg/json/JSONObject;" "checkName" "(Ljava/lang/String;)Ljava/lang/String;" name))))
        (when
          (dex-if-eqz current)
          (return-from method
            (dex-invoke-virtual this "Lorg/json/JSONObject;" "put"
              "(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;"
              name
              value)))
        (if
          (let
            ((%object-1 current))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONArray;"))
              (progn (setq a (dex-check-cast "Lorg/json/JSONArray;" %object-1)) t)))
          (dex-invoke-virtual a "Lorg/json/JSONArray;" "checkedPut" "(Ljava/lang/Object;)V" value)
          (let
            ((array (let ((%new-2 (dex-new-instance "Lorg/json/JSONArray;"))) (dex-invoke-direct %new-2 "Lorg/json/JSONArray;" "<init>" "()V") %new-2)))
            (dex-invoke-virtual array "Lorg/json/JSONArray;" "checkedPut" "(Ljava/lang/Object;)V" current)
            (dex-invoke-virtual array "Lorg/json/JSONArray;" "checkedPut" "(Ljava/lang/Object;)V" value)
            (dex-invoke-virtual
              (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
              "Ljava/util/LinkedHashMap;"
              "put"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
              name
              array)))
        (return-from method this)))))
(defjava "Lorg/json/JSONObject;" "append" "(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;" :ret
  :jobject :args
  ((name :jstring) (value :jobject))
  :access (:public)
  (let
    ((a 0))
    (block method
      (let
        ((current (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;") "Ljava/util/LinkedHashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-invoke-virtual this "Lorg/json/JSONObject;" "checkName" "(Ljava/lang/String;)Ljava/lang/String;" name))))
        (let
          ((array 0))
          (if
            (let
              ((%object-1 current))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONArray;"))
                (progn (setq a (dex-check-cast "Lorg/json/JSONArray;" %object-1)) t)))
            (setq array a)
            (if
              (dex-if-eqz current)
              (progn
                (setq array
                  (let
                    ((%new-2 (dex-new-instance "Lorg/json/JSONArray;")))
                    (dex-invoke-direct %new-2 "Lorg/json/JSONArray;" "<init>" "()V")
                    %new-2))
                (dex-invoke-virtual
                  (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
                  "Ljava/util/LinkedHashMap;"
                  "put"
                  "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                  name
                  array))
              (dex-throw
                (let
                  ((%new-4 (dex-new-instance "Lorg/json/JSONException;")))
                  (dex-invoke-direct %new-4 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
                    (let
                      ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                      (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                      (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-const-string "Key "))
                      (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        name)
                      (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-const-string " is not a JSONArray"))
                      (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString"
                        "()Ljava/lang/String;")))
                  %new-4))))
          (dex-invoke-virtual array "Lorg/json/JSONArray;" "checkedPut" "(Ljava/lang/Object;)V" value)
          (return-from method this))))))
(defjava "Lorg/json/JSONObject;" "checkName" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((name :jstring))
  (block method
    (when
      (dex-if-eqz name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Lorg/json/JSONException;")))
          (dex-invoke-direct %new-1 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Names must be non-null"))
          %new-1)))
    (return-from method name)))
(defjava "Lorg/json/JSONObject;" "remove" "(Ljava/lang/String;)Ljava/lang/Object;" :ret :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "remove"
        "(Ljava/lang/Object;)Ljava/lang/Object;"
        name))))
(defjava "Lorg/json/JSONObject;" "isNull" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (let
      ((value (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;") "Ljava/util/LinkedHashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" name)))
      (return-from method
        (b2i
          (or
            (dex-if-eqz value)
            (dex-if-eq value (dex-sget-object "Lorg/json/JSONObject;" "NULL" "Ljava/lang/Object;"))))))))
(defjava "Lorg/json/JSONObject;" "has" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "containsKey"
        "(Ljava/lang/Object;)Z"
        name))))
(defjava "Lorg/json/JSONObject;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" :ret :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (let
      ((result (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;") "Ljava/util/LinkedHashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" name)))
      (when
        (dex-if-eqz result)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Lorg/json/JSONException;")))
            (dex-invoke-direct %new-2 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "No value for "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  name)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method result))))
(defjava "Lorg/json/JSONObject;" "opt" "(Ljava/lang/String;)Ljava/lang/Object;" :ret :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz name)
        0
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
          "Ljava/util/LinkedHashMap;"
          "get"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          name)))))
(defjava "Lorg/json/JSONObject;" "getBoolean" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (let
      ((object (dex-invoke-virtual this "Lorg/json/JSONObject;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
      (let
        ((result (dex-invoke-static "Lorg/json/JSON;" "toBoolean" "(Ljava/lang/Object;)Ljava/lang/Boolean;" object)))
        (when
          (dex-if-eqz result)
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              name
              object
              (dex-const-string "boolean"))))
        (return-from method (dex-invoke-virtual result "Ljava/lang/Boolean;" "booleanValue" "()Z"))))))
(defjava "Lorg/json/JSONObject;" "optBoolean" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONObject;" "optBoolean" "(Ljava/lang/String;Z)Z" name 0))))
(defjava "Lorg/json/JSONObject;" "optBoolean" "(Ljava/lang/String;Z)Z" :ret :jboolean :args
  ((name :jstring) (fallback :jboolean))
  :access (:public)
  (block method
    (let
      ((r (dex-invoke-static "Lorg/json/JSON;" "toBoolean" "(Ljava/lang/Object;)Ljava/lang/Boolean;" (dex-invoke-virtual this "Lorg/json/JSONObject;" "opt" "(Ljava/lang/String;)Ljava/lang/Object;" name))))
      (return-from method
        (if (dex-if-nez r) (dex-invoke-virtual r "Ljava/lang/Boolean;" "booleanValue" "()Z") fallback)))))
(defjava "Lorg/json/JSONObject;" "getDouble" "(Ljava/lang/String;)D" :ret :jdouble :args
  ((name :jstring))
  :access (:public)
  (block method
    (let
      ((object (dex-invoke-virtual this "Lorg/json/JSONObject;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
      (let
        ((result (dex-invoke-static "Lorg/json/JSON;" "toDouble" "(Ljava/lang/Object;)Ljava/lang/Double;" object)))
        (when
          (dex-if-eqz result)
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              name
              object
              (dex-const-string "double"))))
        (return-from method (dex-invoke-virtual result "Ljava/lang/Double;" "doubleValue" "()D"))))))
(defjava "Lorg/json/JSONObject;" "optDouble" "(Ljava/lang/String;)D" :ret :jdouble :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONObject;" "optDouble" "(Ljava/lang/String;D)D" name
        (dex-sget-wide "Ljava/lang/Double;" "NaN" "D")))))
(defjava "Lorg/json/JSONObject;" "optDouble" "(Ljava/lang/String;D)D" :ret :jdouble :args
  ((name :jstring) (fallback :jdouble))
  :access (:public)
  (block method
    (let
      ((r (dex-invoke-static "Lorg/json/JSON;" "toDouble" "(Ljava/lang/Object;)Ljava/lang/Double;" (dex-invoke-virtual this "Lorg/json/JSONObject;" "opt" "(Ljava/lang/String;)Ljava/lang/Object;" name))))
      (return-from method
        (if (dex-if-nez r) (dex-invoke-virtual r "Ljava/lang/Double;" "doubleValue" "()D") fallback)))))
(defjava "Lorg/json/JSONObject;" "getInt" "(Ljava/lang/String;)I" :ret :jint :args
  ((name :jstring))
  :access (:public)
  (block method
    (let
      ((object (dex-invoke-virtual this "Lorg/json/JSONObject;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
      (let
        ((result (dex-invoke-static "Lorg/json/JSON;" "toInteger" "(Ljava/lang/Object;)Ljava/lang/Integer;" object)))
        (when
          (dex-if-eqz result)
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              name
              object
              (dex-const-string "int"))))
        (return-from method (dex-invoke-virtual result "Ljava/lang/Integer;" "intValue" "()I"))))))
(defjava "Lorg/json/JSONObject;" "optInt" "(Ljava/lang/String;)I" :ret :jint :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONObject;" "optInt" "(Ljava/lang/String;I)I" name 0))))
(defjava "Lorg/json/JSONObject;" "optInt" "(Ljava/lang/String;I)I" :ret :jint :args
  ((name :jstring) (fallback :jint))
  :access (:public)
  (block method
    (let
      ((r (dex-invoke-static "Lorg/json/JSON;" "toInteger" "(Ljava/lang/Object;)Ljava/lang/Integer;" (dex-invoke-virtual this "Lorg/json/JSONObject;" "opt" "(Ljava/lang/String;)Ljava/lang/Object;" name))))
      (return-from method
        (if (dex-if-nez r) (dex-invoke-virtual r "Ljava/lang/Integer;" "intValue" "()I") fallback)))))
(defjava "Lorg/json/JSONObject;" "getLong" "(Ljava/lang/String;)J" :ret :jlong :args
  ((name :jstring))
  :access (:public)
  (block method
    (let
      ((object (dex-invoke-virtual this "Lorg/json/JSONObject;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
      (let
        ((result (dex-invoke-static "Lorg/json/JSON;" "toLong" "(Ljava/lang/Object;)Ljava/lang/Long;" object)))
        (when
          (dex-if-eqz result)
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              name
              object
              (dex-const-string "long"))))
        (return-from method (dex-invoke-virtual result "Ljava/lang/Long;" "longValue" "()J"))))))
(defjava "Lorg/json/JSONObject;" "optLong" "(Ljava/lang/String;)J" :ret :jlong :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONObject;" "optLong" "(Ljava/lang/String;J)J" name 0))))
(defjava "Lorg/json/JSONObject;" "optLong" "(Ljava/lang/String;J)J" :ret :jlong :args
  ((name :jstring) (fallback :jlong))
  :access (:public)
  (block method
    (let
      ((r (dex-invoke-static "Lorg/json/JSON;" "toLong" "(Ljava/lang/Object;)Ljava/lang/Long;" (dex-invoke-virtual this "Lorg/json/JSONObject;" "opt" "(Ljava/lang/String;)Ljava/lang/Object;" name))))
      (return-from method
        (if (dex-if-nez r) (dex-invoke-virtual r "Ljava/lang/Long;" "longValue" "()J") fallback)))))
(defjava "Lorg/json/JSONObject;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((name :jstring))
  :access (:public)
  (block method
    (let
      ((object (dex-invoke-virtual this "Lorg/json/JSONObject;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
      (let
        ((result (dex-invoke-static "Lorg/json/JSON;" "toString" "(Ljava/lang/Object;)Ljava/lang/String;" object)))
        (when
          (dex-if-eqz result)
          (dex-throw
            (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
              "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
              name
              object
              (dex-const-string "String"))))
        (return-from method result)))))
(defjava "Lorg/json/JSONObject;" "optString" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONObject;" "optString"
        "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
        name
        (dex-const-string "")))))
(defjava "Lorg/json/JSONObject;" "optString" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((name :jstring) (fallback :jstring))
  :access (:public)
  (block method
    (let
      ((r (dex-invoke-static "Lorg/json/JSON;" "toString" "(Ljava/lang/Object;)Ljava/lang/String;" (dex-invoke-virtual this "Lorg/json/JSONObject;" "opt" "(Ljava/lang/String;)Ljava/lang/Object;" name))))
      (return-from method (if (dex-if-nez r) r fallback)))))
(defjava "Lorg/json/JSONObject;" "getJSONArray" "(Ljava/lang/String;)Lorg/json/JSONArray;" :ret :jobject :args
  ((name :jstring))
  :access (:public)
  (let
    ((a 0))
    (block method
      (let
        ((object (dex-invoke-virtual this "Lorg/json/JSONObject;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
        (when
          (let
            ((%object-1 object))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONArray;"))
              (progn (setq a (dex-check-cast "Lorg/json/JSONArray;" %object-1)) t)))
          (return-from method a))
        (dex-throw
          (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
            "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
            name
            object
            (dex-const-string "JSONArray")))))))
(defjava "Lorg/json/JSONObject;" "optJSONArray" "(Ljava/lang/String;)Lorg/json/JSONArray;" :ret :jobject :args
  ((name :jstring))
  :access (:public)
  (let
    ((a 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-virtual this "Lorg/json/JSONObject;" "opt" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONArray;"))
              (progn (setq a (dex-check-cast "Lorg/json/JSONArray;" %object-1)) t)))
          a
          0)))))
(defjava "Lorg/json/JSONObject;" "getJSONObject" "(Ljava/lang/String;)Lorg/json/JSONObject;" :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (let
    ((o 0))
    (block method
      (let
        ((object (dex-invoke-virtual this "Lorg/json/JSONObject;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
        (when
          (let
            ((%object-1 object))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONObject;"))
              (progn (setq o (dex-check-cast "Lorg/json/JSONObject;" %object-1)) t)))
          (return-from method o))
        (dex-throw
          (dex-invoke-static "Lorg/json/JSON;" "typeMismatch"
            "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/String;)Lorg/json/JSONException;"
            name
            object
            (dex-const-string "JSONObject")))))))
(defjava "Lorg/json/JSONObject;" "optJSONObject" "(Ljava/lang/String;)Lorg/json/JSONObject;" :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (let
    ((o 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-virtual this "Lorg/json/JSONObject;" "opt" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Lorg/json/JSONObject;"))
              (progn (setq o (dex-check-cast "Lorg/json/JSONObject;" %object-1)) t)))
          o
          0)))))
(defjava "Lorg/json/JSONObject;" "toJSONArray" "(Lorg/json/JSONArray;)Lorg/json/JSONArray;" :ret :jobject :args
  ((names :jobject))
  :access (:public)
  (block method
    (let
      ((result (let ((%new-1 (dex-new-instance "Lorg/json/JSONArray;"))) (dex-invoke-direct %new-1 "Lorg/json/JSONArray;" "<init>" "()V") %new-1)))
      (when (dex-if-eqz names) (return-from method 0))
      (let
        ((length (dex-invoke-virtual names "Lorg/json/JSONArray;" "length" "()I")))
        (when (dex-if-eqz length) (return-from method 0))
        (let*
          ((i 0))
          (block break-2
            (loop
              (unless (dex-if-lt i length) (return-from break-2))
              (block continue-3
                (dex-invoke-virtual result "Lorg/json/JSONArray;" "put"
                  "(Ljava/lang/Object;)Lorg/json/JSONArray;"
                  (dex-invoke-virtual this "Lorg/json/JSONObject;" "opt"
                    "(Ljava/lang/String;)Ljava/lang/Object;"
                    (dex-invoke-static "Lorg/json/JSON;" "toString" "(Ljava/lang/Object;)Ljava/lang/String;"
                      (dex-invoke-virtual names "Lorg/json/JSONArray;" "opt" "(I)Ljava/lang/Object;" i)))))
              (setq i (dex-add-int i 1)))))
        (return-from method result)))))
(defjava "Lorg/json/JSONObject;" "keys" "()Ljava/util/Iterator;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
          "Ljava/util/LinkedHashMap;"
          "keySet"
          "()Ljava/util/Set;")
        "Ljava/util/Set;"
        "iterator"
        "()Ljava/util/Iterator;"))))
(defjava "Lorg/json/JSONObject;" "keySet" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "keySet"
        "()Ljava/util/Set;"))))
(defjava "Lorg/json/JSONObject;" "names" "()Lorg/json/JSONArray;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
            "Ljava/util/LinkedHashMap;"
            "isEmpty"
            "()Z"))
        0
        (let
          ((%new-2 (dex-new-instance "Lorg/json/JSONArray;")))
          (dex-invoke-direct %new-2 "Lorg/json/JSONArray;" "<init>" "(Ljava/util/Collection;)V"
            (let
              ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
              (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
                (dex-invoke-virtual
                  (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;")
                  "Ljava/util/LinkedHashMap;"
                  "keySet"
                  "()Ljava/util/Set;"))
              %new-1))
          %new-2)))))
(defjava "Lorg/json/JSONObject;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (dex-try
      (let
        ((stringer (let ((%new-1 (dex-new-instance "Lorg/json/JSONStringer;"))) (dex-invoke-direct %new-1 "Lorg/json/JSONStringer;" "<init>" "()V") %new-1)))
        (dex-invoke-virtual this "Lorg/json/JSONObject;" "writeTo" "(Lorg/json/JSONStringer;)V" stringer)
        (return-from method
          (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "toString" "()Ljava/lang/String;")))
      (:catch ("Lorg/json/JSONException;") e (return-from method 0)))))
(defjava "Lorg/json/JSONObject;" "toString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((indent-spaces :jint))
  :access (:public)
  (block method
    (let
      ((stringer (let ((%new-1 (dex-new-instance "Lorg/json/JSONStringer;"))) (dex-invoke-direct %new-1 "Lorg/json/JSONStringer;" "<init>" "(I)V" indent-spaces) %new-1)))
      (dex-invoke-virtual this "Lorg/json/JSONObject;" "writeTo" "(Lorg/json/JSONStringer;)V" stringer)
      (return-from method
        (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "toString" "()Ljava/lang/String;")))))
(defjava "Lorg/json/JSONObject;" "writeTo" "(Lorg/json/JSONStringer;)V" :ret :void :args
  ((stringer :jobject))
  (block method
    (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "object" "()Lorg/json/JSONStringer;")
    (let
      ((%iterator-3 (dex-invoke-interface (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONObject;" "values" "Ljava/util/LinkedHashMap;") "Ljava/util/LinkedHashMap;" "entrySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
        (e 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq e (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual
              (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "key"
                "(Ljava/lang/String;)Lorg/json/JSONStringer;"
                (dex-check-cast "Ljava/lang/String;"
                  (dex-invoke-interface e "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;")))
              "Lorg/json/JSONStringer;"
              "value"
              "(Ljava/lang/Object;)Lorg/json/JSONStringer;"
              (dex-invoke-interface e "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;"))))))
    (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "endObject" "()Lorg/json/JSONStringer;")))
(defjava "Lorg/json/JSONObject;" "numberToString" "(Ljava/lang/Number;)Ljava/lang/String;" :ret :jstring :args
  ((number :jobject))
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz number)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Lorg/json/JSONException;")))
          (dex-invoke-direct %new-1 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Number must be non-null"))
          %new-1)))
    (let
      ((d (dex-invoke-virtual number "Ljava/lang/Number;" "doubleValue" "()D")))
      (dex-invoke-static "Lorg/json/JSON;" "checkDouble" "(D)D" d)
      (when
        (dex-if-nez
          (dex-invoke-virtual number "Ljava/lang/Number;" "equals" "(Ljava/lang/Object;)Z"
            (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;"
              (dex-neg-double (dex-const-double #x0)))))
        (return-from method (dex-const-string "-0")))
      (let
        ((long-value (dex-invoke-virtual number "Ljava/lang/Number;" "longValue" "()J")))
        (when
          (dex-if-eqz (dex-cmpl-double d (dex-long-to-double long-value)))
          (return-from method
            (dex-invoke-static "Ljava/lang/Long;" "toString" "(J)Ljava/lang/String;" long-value)))
        (return-from method
          (dex-invoke-static "Lsnx/dalvik/Digits;" "valueOf" "(Ljava/lang/Object;)Ljava/lang/String;" number))))))
(defjava "Lorg/json/JSONObject;" "quote" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((data :jstring))
  :access (:public :static)
  (block method
    (when (dex-if-eqz data) (return-from method (dex-const-string "\"\"")))
    (dex-try
      (let
        ((stringer (let ((%new-1 (dex-new-instance "Lorg/json/JSONStringer;"))) (dex-invoke-direct %new-1 "Lorg/json/JSONStringer;" "<init>" "()V") %new-1)))
        (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "open"
          "(Lorg/json/JSONStringer$Scope;Ljava/lang/String;)Lorg/json/JSONStringer;"
          (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NULL" "Lorg/json/JSONStringer$Scope;")
          (dex-const-string ""))
        (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "value"
          "(Ljava/lang/Object;)Lorg/json/JSONStringer;"
          data)
        (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "close"
          "(Lorg/json/JSONStringer$Scope;Lorg/json/JSONStringer$Scope;Ljava/lang/String;)Lorg/json/JSONStringer;"
          (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NULL" "Lorg/json/JSONStringer$Scope;")
          (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NULL" "Lorg/json/JSONStringer$Scope;")
          (dex-const-string ""))
        (return-from method
          (dex-invoke-virtual stringer "Lorg/json/JSONStringer;" "toString" "()Ljava/lang/String;")))
      (:catch
        ("Lorg/json/JSONException;")
        e
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/AssertionError;")))
            (dex-invoke-direct %new-2 "Ljava/lang/AssertionError;" "<init>" "()V")
            %new-2))))))
(defjava "Lorg/json/JSONObject;" "wrap" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((o :jobject))
  :access (:public :static)
  (let
    ((c 0) (m 0))
    (block method
      (when
        (dex-if-eqz o)
        (return-from method (dex-sget-object "Lorg/json/JSONObject;" "NULL" "Ljava/lang/Object;")))
      (when
        (or
          (or
            (dex-if-nez (dex-instance-of o "Lorg/json/JSONArray;"))
            (dex-if-nez (dex-instance-of o "Lorg/json/JSONObject;")))
          (dex-if-nez
            (dex-invoke-virtual o "Ljava/lang/Object;" "equals" "(Ljava/lang/Object;)Z"
              (dex-sget-object "Lorg/json/JSONObject;" "NULL" "Ljava/lang/Object;"))))
        (return-from method o))
      (dex-try
        (progn
          (when
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Ljava/util/Collection;"))
                (progn (setq c (dex-check-cast "Ljava/util/Collection;" %object-1)) t)))
            (return-from method
              (let
                ((%new-2 (dex-new-instance "Lorg/json/JSONArray;")))
                (dex-invoke-direct %new-2 "Lorg/json/JSONArray;" "<init>" "(Ljava/util/Collection;)V" c)
                %new-2)))
          (when
            (dex-if-nez
              (dex-invoke-virtual
                (dex-invoke-virtual o "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")
                "Ljava/lang/Class;"
                "isArray"
                "()Z"))
            (return-from method
              (let
                ((%new-3 (dex-new-instance "Lorg/json/JSONArray;")))
                (dex-invoke-direct %new-3 "Lorg/json/JSONArray;" "<init>" "(Ljava/lang/Object;)V" o)
                %new-3)))
          (when
            (let
              ((%object-4 o))
              (and
                (dex-if-nez (dex-instance-of %object-4 "Ljava/util/Map;"))
                (progn (setq m (dex-check-cast "Ljava/util/Map;" %object-4)) t)))
            (return-from method
              (let
                ((%new-5 (dex-new-instance "Lorg/json/JSONObject;")))
                (dex-invoke-direct %new-5 "Lorg/json/JSONObject;" "<init>" "(Ljava/util/Map;)V" m)
                %new-5)))
          (when
            (or
              (or
                (or
                  (or
                    (or
                      (or
                        (or
                          (or
                            (dex-if-nez (dex-instance-of o "Ljava/lang/Boolean;"))
                            (dex-if-nez (dex-instance-of o "Ljava/lang/Byte;")))
                          (dex-if-nez (dex-instance-of o "Ljava/lang/Character;")))
                        (dex-if-nez (dex-instance-of o "Ljava/lang/Double;")))
                      (dex-if-nez (dex-instance-of o "Ljava/lang/Float;")))
                    (dex-if-nez (dex-instance-of o "Ljava/lang/Integer;")))
                  (dex-if-nez (dex-instance-of o "Ljava/lang/Long;")))
                (dex-if-nez (dex-instance-of o "Ljava/lang/Short;")))
              (dex-if-nez (dex-instance-of o "Ljava/lang/String;")))
            (return-from method o))
          (when
            (and
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-invoke-virtual o "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")
                  "Ljava/lang/Class;"
                  "getPackage"
                  "()Ljava/lang/Package;"))
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-invoke-virtual
                    (dex-invoke-virtual
                      (dex-invoke-virtual o "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")
                      "Ljava/lang/Class;"
                      "getPackage"
                      "()Ljava/lang/Package;")
                    "Ljava/lang/Package;"
                    "getName"
                    "()Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "startsWith"
                  "(Ljava/lang/String;)Z"
                  (dex-const-string "java."))))
            (return-from method (dex-invoke-virtual o "Ljava/lang/Object;" "toString" "()Ljava/lang/String;"))))
        (:catch ("Ljava/lang/Exception;") ignored))
      (return-from method 0))))
(defjava "Lorg/json/JSONObject;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Lorg/json/JSONObject;" "NULL" "Ljava/lang/Object;"
      (let
        ((%new-1 (dex-new-instance "Lorg/json/JSONObject$1;")))
        (dex-invoke-direct %new-1 "Lorg/json/JSONObject$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Lorg/json/JSONObject$1;" :super "Ljava/lang/Object;" :source "org/json/JSONObject.java")
(defjava "Lorg/json/JSONObject$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/json/JSONObject$1;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (block method (return-from method (b2i (or (dex-if-eq o this) (dex-if-eqz o))))))
(defjava "Lorg/json/JSONObject$1;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-static "Ljava/util/Objects;" "hashCode" "(Ljava/lang/Object;)I" 0))))
(defjava "Lorg/json/JSONObject$1;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string "null"))))
(defjava-class "Lorg/json/JSONStringer;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "org/json/JSONStringer.java")
(defjava-field "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;" :type :jobject :access (:final))
(defjava-field "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;" :type :jobject :access (:private :final))
(defjava-field "Lorg/json/JSONStringer;" "indent" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Lorg/json/JSONStringer;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Lorg/json/JSONStringer;" "indent" "Ljava/lang/String;" 0)))
(defjava "Lorg/json/JSONStringer;" "<init>" "(I)V" :ret :void :args
  ((indent-spaces :jint))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (let
      ((chars (dex-new-array "[C" indent-spaces)))
      (dex-invoke-static "Ljava/util/Arrays;" "fill" "([CC)V" chars 32)
      (dex-iput-object this "Lorg/json/JSONStringer;" "indent" "Ljava/lang/String;"
        (let
          ((%new-3 (dex-new-instance "Ljava/lang/String;")))
          (dex-invoke-direct %new-3 "Ljava/lang/String;" "<init>" "([C)V" chars)
          %new-3)))))
(defjava "Lorg/json/JSONStringer;" "array" "()Lorg/json/JSONStringer;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONStringer;" "open"
        "(Lorg/json/JSONStringer$Scope;Ljava/lang/String;)Lorg/json/JSONStringer;"
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "EMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;")
        (dex-const-string "[")))))
(defjava "Lorg/json/JSONStringer;" "endArray" "()Lorg/json/JSONStringer;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONStringer;" "close"
        "(Lorg/json/JSONStringer$Scope;Lorg/json/JSONStringer$Scope;Ljava/lang/String;)Lorg/json/JSONStringer;"
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "EMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;")
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NONEMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;")
        (dex-const-string "]")))))
(defjava "Lorg/json/JSONStringer;" "object" "()Lorg/json/JSONStringer;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONStringer;" "open"
        "(Lorg/json/JSONStringer$Scope;Ljava/lang/String;)Lorg/json/JSONStringer;"
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "EMPTY_OBJECT" "Lorg/json/JSONStringer$Scope;")
        (dex-const-string "{")))))
(defjava "Lorg/json/JSONStringer;" "endObject" "()Lorg/json/JSONStringer;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONStringer;" "close"
        "(Lorg/json/JSONStringer$Scope;Lorg/json/JSONStringer$Scope;Ljava/lang/String;)Lorg/json/JSONStringer;"
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "EMPTY_OBJECT" "Lorg/json/JSONStringer$Scope;")
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NONEMPTY_OBJECT" "Lorg/json/JSONStringer$Scope;")
        (dex-const-string "}")))))
(defjava "Lorg/json/JSONStringer;" "open"
  "(Lorg/json/JSONStringer$Scope;Ljava/lang/String;)Lorg/json/JSONStringer;"
  :ret :jobject
  :args ((empty :jobject) (open-bracket :jstring))
  (block method
    (when
      (and
        (dex-if-nez
          (dex-invoke-interface
            (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
            "Ljava/util/List;"
            "isEmpty"
            "()Z"))
        (dex-if-gtz
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
            "Ljava/lang/StringBuilder;"
            "length"
            "()I")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Lorg/json/JSONException;")))
          (dex-invoke-direct %new-1 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Nesting problem: multiple top-level roots"))
          %new-1)))
    (dex-invoke-direct this "Lorg/json/JSONStringer;" "beforeValue" "()V")
    (dex-invoke-interface
      (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
      "Ljava/util/List;"
      "add"
      "(Ljava/lang/Object;)Z"
      empty)
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
      "Ljava/lang/StringBuilder;"
      "append"
      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
      open-bracket)
    (return-from method this)))
(defjava "Lorg/json/JSONStringer;" "close"
  "(Lorg/json/JSONStringer$Scope;Lorg/json/JSONStringer$Scope;Ljava/lang/String;)Lorg/json/JSONStringer;"
  :ret :jobject
  :args ((empty :jobject) (nonempty :jobject) (close-bracket :jstring))
  (block method
    (let
      ((context (dex-invoke-direct this "Lorg/json/JSONStringer;" "peek" "()Lorg/json/JSONStringer$Scope;")))
      (when
        (and (dex-if-ne context nonempty) (dex-if-ne context empty))
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Lorg/json/JSONException;")))
            (dex-invoke-direct %new-1 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "Nesting problem"))
            %new-1)))
      (dex-check-cast "Lorg/json/JSONStringer$Scope;"
        (dex-invoke-interface
          (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
          "Ljava/util/List;"
          "remove"
          "(I)Ljava/lang/Object;"
          (dex-sub-int
            (dex-invoke-interface
              (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
              "Ljava/util/List;"
              "size"
              "()I")
            1)))
      (when (dex-if-eq context nonempty) (dex-invoke-direct this "Lorg/json/JSONStringer;" "newline" "()V"))
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
        "Ljava/lang/StringBuilder;"
        "append"
        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
        close-bracket)
      (return-from method this))))
(defjava "Lorg/json/JSONStringer;" "peek" "()Lorg/json/JSONStringer$Scope;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-interface
          (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
          "Ljava/util/List;"
          "isEmpty"
          "()Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Lorg/json/JSONException;")))
          (dex-invoke-direct %new-1 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Nesting problem"))
          %new-1)))
    (return-from method
      (dex-check-cast "Lorg/json/JSONStringer$Scope;"
        (dex-invoke-interface
          (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
          "Ljava/util/List;"
          "get"
          "(I)Ljava/lang/Object;"
          (dex-sub-int
            (dex-invoke-interface
              (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
              "Ljava/util/List;"
              "size"
              "()I")
            1))))))
(defjava "Lorg/json/JSONStringer;" "replaceTop" "(Lorg/json/JSONStringer$Scope;)V" :ret :void :args
  ((top-of-stack :jobject))
  :access (:private)
  (block method
    (dex-check-cast "Lorg/json/JSONStringer$Scope;"
      (dex-invoke-interface
        (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
        "Ljava/util/List;"
        "set"
        "(ILjava/lang/Object;)Ljava/lang/Object;"
        (dex-sub-int
          (dex-invoke-interface
            (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
            "Ljava/util/List;"
            "size"
            "()I")
          1)
        top-of-stack))))
(defjava "Lorg/json/JSONStringer;" "value" "(Ljava/lang/Object;)Lorg/json/JSONStringer;" :ret :jobject :args
  ((value :jobject))
  :access (:public)
  (let
    ((a 0) (o 0) (n 0))
    (block method
      (when
        (dex-if-nez
          (dex-invoke-interface
            (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
            "Ljava/util/List;"
            "isEmpty"
            "()Z"))
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Lorg/json/JSONException;")))
            (dex-invoke-direct %new-1 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "Nesting problem"))
            %new-1)))
      (when
        (let
          ((%object-2 value))
          (and
            (dex-if-nez (dex-instance-of %object-2 "Lorg/json/JSONArray;"))
            (progn (setq a (dex-check-cast "Lorg/json/JSONArray;" %object-2)) t)))
        (progn
          (dex-invoke-virtual a "Lorg/json/JSONArray;" "writeTo" "(Lorg/json/JSONStringer;)V" this)
          (return-from method this)))
      (when
        (let
          ((%object-3 value))
          (and
            (dex-if-nez (dex-instance-of %object-3 "Lorg/json/JSONObject;"))
            (progn (setq o (dex-check-cast "Lorg/json/JSONObject;" %object-3)) t)))
        (progn
          (dex-invoke-virtual o "Lorg/json/JSONObject;" "writeTo" "(Lorg/json/JSONStringer;)V" this)
          (return-from method this)))
      (dex-invoke-direct this "Lorg/json/JSONStringer;" "beforeValue" "()V")
      (if
        (or
          (or (dex-if-eqz value) (dex-if-nez (dex-instance-of value "Ljava/lang/Boolean;")))
          (dex-if-eq value (dex-sget-object "Lorg/json/JSONObject;" "NULL" "Ljava/lang/Object;")))
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
          "Ljava/lang/StringBuilder;"
          "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          value)
        (if
          (let
            ((%object-4 value))
            (and
              (dex-if-nez (dex-instance-of %object-4 "Ljava/lang/Number;"))
              (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-4)) t)))
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
            "Ljava/lang/StringBuilder;"
            "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-invoke-static "Lorg/json/JSONObject;" "numberToString"
              "(Ljava/lang/Number;)Ljava/lang/String;"
              n))
          (dex-invoke-direct this "Lorg/json/JSONStringer;" "string" "(Ljava/lang/String;)V"
            (dex-invoke-virtual value "Ljava/lang/Object;" "toString" "()Ljava/lang/String;"))))
      (return-from method this))))
(defjava "Lorg/json/JSONStringer;" "value" "(Z)Lorg/json/JSONStringer;" :ret :jobject :args
  ((value :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONStringer;" "value" "(Ljava/lang/Object;)Lorg/json/JSONStringer;"
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" value)))))
(defjava "Lorg/json/JSONStringer;" "value" "(D)Lorg/json/JSONStringer;" :ret :jobject :args
  ((value :jdouble))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONStringer;" "value" "(Ljava/lang/Object;)Lorg/json/JSONStringer;"
        (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;"
          (dex-invoke-static "Lorg/json/JSON;" "checkDouble" "(D)D" value))))))
(defjava "Lorg/json/JSONStringer;" "value" "(J)Lorg/json/JSONStringer;" :ret :jobject :args
  ((value :jlong))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/json/JSONStringer;" "value" "(Ljava/lang/Object;)Lorg/json/JSONStringer;"
        (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" value)))))
(defjava "Lorg/json/JSONStringer;" "string" "(Ljava/lang/String;)V" :ret :void :args
  ((value :jstring))
  :access (:private)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
      "Ljava/lang/StringBuilder;"
      "append"
      "(C)Ljava/lang/StringBuilder;"
      34)
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-invoke-virtual value "Ljava/lang/String;" "length" "()I"))
            (return-from break-1))
          (block continue-2
            (let
              ((c (dex-invoke-virtual value "Ljava/lang/String;" "charAt" "(I)C" i)))
              (block break-3
                (let
                  ((%switch-4 c))
                  (tagbody
                    (dex-sparse-switch %switch-4
                      ((34) case-5)
                      ((92) case-6)
                      ((47) case-7)
                      ((9) case-8)
                      ((8) case-9)
                      ((10) case-10)
                      ((13) case-11)
                      ((12) case-12)
                      (:default case-13))
                    case-5
                    case-6
                    case-7
                    (dex-invoke-virtual
                      (dex-invoke-virtual
                        (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
                        "Ljava/lang/StringBuilder;"
                        "append"
                        "(C)Ljava/lang/StringBuilder;"
                        92)
                      "Ljava/lang/StringBuilder;"
                      "append"
                      "(C)Ljava/lang/StringBuilder;"
                      c)
                    (return-from break-3)
                    case-8
                    (dex-invoke-virtual
                      (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
                      "Ljava/lang/StringBuilder;"
                      "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "\\t"))
                    (return-from break-3)
                    case-9
                    (dex-invoke-virtual
                      (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
                      "Ljava/lang/StringBuilder;"
                      "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "\\b"))
                    (return-from break-3)
                    case-10
                    (dex-invoke-virtual
                      (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
                      "Ljava/lang/StringBuilder;"
                      "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "\\n"))
                    (return-from break-3)
                    case-11
                    (dex-invoke-virtual
                      (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
                      "Ljava/lang/StringBuilder;"
                      "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "\\r"))
                    (return-from break-3)
                    case-12
                    (dex-invoke-virtual
                      (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
                      "Ljava/lang/StringBuilder;"
                      "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "\\f"))
                    (return-from break-3)
                    case-13
                    (if
                      (dex-if-le c 31)
                      (dex-invoke-virtual
                        (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
                        "Ljava/lang/StringBuilder;"
                        "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-invoke-static "Ljava/lang/String;" "format"
                          "(Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
                          (dex-const-string "\\u%04x")
                          (let
                            ((%varargs-14 (dex-new-array "[Ljava/lang/Object;" 1)))
                            (dex-aput-object %varargs-14 0
                              (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" c))
                            %varargs-14)))
                      (dex-invoke-virtual
                        (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
                        "Ljava/lang/StringBuilder;"
                        "append"
                        "(C)Ljava/lang/StringBuilder;"
                        c)))))))
          (setq i (dex-add-int i 1)))))
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
      "Ljava/lang/StringBuilder;"
      "append"
      "(C)Ljava/lang/StringBuilder;"
      34)))
(defjava "Lorg/json/JSONStringer;" "newline" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-eqz (dex-iget-object this "Lorg/json/JSONStringer;" "indent" "Ljava/lang/String;"))
      (return-from method))
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
      "Ljava/lang/StringBuilder;"
      "append"
      "(C)Ljava/lang/StringBuilder;"
      10)
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i
              (dex-invoke-interface
                (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
                "Ljava/util/List;"
                "size"
                "()I"))
            (return-from break-1))
          (block continue-2
            (dex-invoke-virtual
              (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
              "Ljava/lang/StringBuilder;"
              "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-iget-object this "Lorg/json/JSONStringer;" "indent" "Ljava/lang/String;")))
          (setq i (dex-add-int i 1)))))))
(defjava "Lorg/json/JSONStringer;" "key" "(Ljava/lang/String;)Lorg/json/JSONStringer;" :ret :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Lorg/json/JSONException;")))
          (dex-invoke-direct %new-1 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Names must be non-null"))
          %new-1)))
    (dex-invoke-direct this "Lorg/json/JSONStringer;" "beforeKey" "()V")
    (dex-invoke-direct this "Lorg/json/JSONStringer;" "string" "(Ljava/lang/String;)V" name)
    (return-from method this)))
(defjava "Lorg/json/JSONStringer;" "beforeKey" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (let
      ((context (dex-invoke-direct this "Lorg/json/JSONStringer;" "peek" "()Lorg/json/JSONStringer$Scope;")))
      (if
        (dex-if-eq context
          (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NONEMPTY_OBJECT" "Lorg/json/JSONStringer$Scope;"))
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
          "Ljava/lang/StringBuilder;"
          "append"
          "(C)Ljava/lang/StringBuilder;"
          44)
        (when
          (dex-if-ne context
            (dex-sget-object "Lorg/json/JSONStringer$Scope;" "EMPTY_OBJECT" "Lorg/json/JSONStringer$Scope;"))
          (dex-throw
            (let
              ((%new-1 (dex-new-instance "Lorg/json/JSONException;")))
              (dex-invoke-direct %new-1 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
                (dex-const-string "Nesting problem"))
              %new-1))))
      (dex-invoke-direct this "Lorg/json/JSONStringer;" "newline" "()V")
      (dex-invoke-direct this "Lorg/json/JSONStringer;" "replaceTop" "(Lorg/json/JSONStringer$Scope;)V"
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "DANGLING_KEY" "Lorg/json/JSONStringer$Scope;")))))
(defjava "Lorg/json/JSONStringer;" "beforeValue" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-interface
          (dex-iget-object this "Lorg/json/JSONStringer;" "stack" "Ljava/util/List;")
          "Ljava/util/List;"
          "isEmpty"
          "()Z"))
      (return-from method))
    (let
      ((context (dex-invoke-direct this "Lorg/json/JSONStringer;" "peek" "()Lorg/json/JSONStringer$Scope;")))
      (if
        (dex-if-eq context
          (dex-sget-object "Lorg/json/JSONStringer$Scope;" "EMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;"))
        (progn
          (dex-invoke-direct this "Lorg/json/JSONStringer;" "replaceTop" "(Lorg/json/JSONStringer$Scope;)V"
            (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NONEMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;"))
          (dex-invoke-direct this "Lorg/json/JSONStringer;" "newline" "()V"))
        (if
          (dex-if-eq context
            (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NONEMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;"))
          (progn
            (dex-invoke-virtual
              (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
              "Ljava/lang/StringBuilder;"
              "append"
              "(C)Ljava/lang/StringBuilder;"
              44)
            (dex-invoke-direct this "Lorg/json/JSONStringer;" "newline" "()V"))
          (if
            (dex-if-eq context
              (dex-sget-object "Lorg/json/JSONStringer$Scope;" "DANGLING_KEY" "Lorg/json/JSONStringer$Scope;"))
            (progn
              (dex-invoke-virtual
                (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
                "Ljava/lang/StringBuilder;"
                "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (if
                  (dex-if-eqz (dex-iget-object this "Lorg/json/JSONStringer;" "indent" "Ljava/lang/String;"))
                  (dex-const-string ":")
                  (dex-const-string ": ")))
              (dex-invoke-direct this "Lorg/json/JSONStringer;" "replaceTop" "(Lorg/json/JSONStringer$Scope;)V"
                (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NONEMPTY_OBJECT"
                  "Lorg/json/JSONStringer$Scope;")))
            (when
              (dex-if-ne context
                (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NULL" "Lorg/json/JSONStringer$Scope;"))
              (dex-throw
                (let
                  ((%new-1 (dex-new-instance "Lorg/json/JSONException;")))
                  (dex-invoke-direct %new-1 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
                    (dex-const-string "Nesting problem"))
                  %new-1)))))))))
(defjava "Lorg/json/JSONStringer;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
            "Ljava/lang/StringBuilder;"
            "length"
            "()I"))
        0
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/json/JSONStringer;" "out" "Ljava/lang/StringBuilder;")
          "Ljava/lang/StringBuilder;"
          "toString"
          "()Ljava/lang/String;")))))
(defjava-class "Lorg/json/JSONStringer$Scope;" :super "Ljava/lang/Enum;" :access
  (:static :final :enum)
  :source "org/json/JSONStringer.java"
  :outer "Lorg/json/JSONStringer;")
(defjava-field "Lorg/json/JSONStringer$Scope;" "EMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Lorg/json/JSONStringer$Scope;" "NONEMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Lorg/json/JSONStringer$Scope;" "EMPTY_OBJECT" "Lorg/json/JSONStringer$Scope;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Lorg/json/JSONStringer$Scope;" "DANGLING_KEY" "Lorg/json/JSONStringer$Scope;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Lorg/json/JSONStringer$Scope;" "NONEMPTY_OBJECT" "Lorg/json/JSONStringer$Scope;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Lorg/json/JSONStringer$Scope;" "NULL" "Lorg/json/JSONStringer$Scope;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Lorg/json/JSONStringer$Scope;" "$VALUES" "[Lorg/json/JSONStringer$Scope;" :type :jarray :access
  (:private :static :final :synthetic))
(defjava "Lorg/json/JSONStringer$Scope;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Lorg/json/JSONStringer$Scope;" "values" "()[Lorg/json/JSONStringer$Scope;" :ret :jarray :args
  ()
  :access (:public :static)
  (dex-check-cast "[Lorg/json/JSONStringer$Scope;"
    (dex-invoke-virtual
      (dex-sget-object "Lorg/json/JSONStringer$Scope;" "$VALUES" "[Lorg/json/JSONStringer$Scope;")
      "[Lorg/json/JSONStringer$Scope;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Lorg/json/JSONStringer$Scope;" "valueOf" "(Ljava/lang/String;)Lorg/json/JSONStringer$Scope;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Lorg/json/JSONStringer$Scope;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Lorg/json/JSONStringer$Scope;")
      name)))
(defjava "Lorg/json/JSONStringer$Scope;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Lorg/json/JSONStringer$Scope;" "EMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;"
      (let
        ((%new-1 (dex-new-instance "Lorg/json/JSONStringer$Scope;")))
        (dex-invoke-direct %new-1 "Lorg/json/JSONStringer$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "EMPTY_ARRAY")
          0)
        %new-1))
    (dex-sput-object "Lorg/json/JSONStringer$Scope;" "NONEMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;"
      (let
        ((%new-2 (dex-new-instance "Lorg/json/JSONStringer$Scope;")))
        (dex-invoke-direct %new-2 "Lorg/json/JSONStringer$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NONEMPTY_ARRAY")
          1)
        %new-2))
    (dex-sput-object "Lorg/json/JSONStringer$Scope;" "EMPTY_OBJECT" "Lorg/json/JSONStringer$Scope;"
      (let
        ((%new-3 (dex-new-instance "Lorg/json/JSONStringer$Scope;")))
        (dex-invoke-direct %new-3 "Lorg/json/JSONStringer$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "EMPTY_OBJECT")
          2)
        %new-3))
    (dex-sput-object "Lorg/json/JSONStringer$Scope;" "DANGLING_KEY" "Lorg/json/JSONStringer$Scope;"
      (let
        ((%new-4 (dex-new-instance "Lorg/json/JSONStringer$Scope;")))
        (dex-invoke-direct %new-4 "Lorg/json/JSONStringer$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "DANGLING_KEY")
          3)
        %new-4))
    (dex-sput-object "Lorg/json/JSONStringer$Scope;" "NONEMPTY_OBJECT" "Lorg/json/JSONStringer$Scope;"
      (let
        ((%new-5 (dex-new-instance "Lorg/json/JSONStringer$Scope;")))
        (dex-invoke-direct %new-5 "Lorg/json/JSONStringer$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NONEMPTY_OBJECT")
          4)
        %new-5))
    (dex-sput-object "Lorg/json/JSONStringer$Scope;" "NULL" "Lorg/json/JSONStringer$Scope;"
      (let
        ((%new-6 (dex-new-instance "Lorg/json/JSONStringer$Scope;")))
        (dex-invoke-direct %new-6 "Lorg/json/JSONStringer$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NULL")
          5)
        %new-6))
    (let
      ((%values (dex-new-array "[Lorg/json/JSONStringer$Scope;" 6)))
      (dex-aput-object %values 0
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "EMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;"))
      (dex-aput-object %values 1
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NONEMPTY_ARRAY" "Lorg/json/JSONStringer$Scope;"))
      (dex-aput-object %values 2
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "EMPTY_OBJECT" "Lorg/json/JSONStringer$Scope;"))
      (dex-aput-object %values 3
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "DANGLING_KEY" "Lorg/json/JSONStringer$Scope;"))
      (dex-aput-object %values 4
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NONEMPTY_OBJECT" "Lorg/json/JSONStringer$Scope;"))
      (dex-aput-object %values 5
        (dex-sget-object "Lorg/json/JSONStringer$Scope;" "NULL" "Lorg/json/JSONStringer$Scope;"))
      (dex-sput-object "Lorg/json/JSONStringer$Scope;" "$VALUES" "[Lorg/json/JSONStringer$Scope;" %values))))
(defjava-class "Lorg/json/JSONTokener;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "org/json/JSONTokener.java")
(defjava-field "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;" :type :jstring :access (:private :final))
(defjava-field "Lorg/json/JSONTokener;" "pos" "I" :type :jint :access (:private))
(defjava "Lorg/json/JSONTokener;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((in :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (and
        (dex-if-nez in)
        (dex-if-nez
          (dex-invoke-virtual in "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
            (dex-const-string (dex-utf16 65279)))))
      (setq in (dex-invoke-virtual in "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 1)))
    (dex-iput-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;" in)))
(defjava "Lorg/json/JSONTokener;" "nextValue" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((c (dex-invoke-direct this "Lorg/json/JSONTokener;" "nextCleanInternal" "()I")))
      (block break-1
        (let
          ((%switch-2 c))
          (tagbody
            (dex-sparse-switch %switch-2
              ((-1) case-3)
              ((123) case-4)
              ((91) case-5)
              ((39) case-6)
              ((34) case-7)
              (:default case-8))
            case-3
            (dex-throw
              (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
                "(Ljava/lang/String;)Lorg/json/JSONException;"
                (dex-const-string "End of input")))
            case-4
            (return-from method
              (dex-invoke-direct this "Lorg/json/JSONTokener;" "readObject" "()Lorg/json/JSONObject;"))
            case-5
            (return-from method
              (dex-invoke-direct this "Lorg/json/JSONTokener;" "readArray" "()Lorg/json/JSONArray;"))
            case-6
            case-7
            (return-from method
              (dex-invoke-virtual this "Lorg/json/JSONTokener;" "nextString" "(C)Ljava/lang/String;"
                (dex-int-to-char c)))
            case-8
            (dex-iput this "Lorg/json/JSONTokener;" "pos" "I"
              (dex-sub-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 1))
            (return-from method
              (dex-invoke-direct this "Lorg/json/JSONTokener;" "readLiteral" "()Ljava/lang/Object;"))))))))
(defjava "Lorg/json/JSONTokener;" "nextCleanInternal" "()I" :ret :jint :args
  ()
  :access (:private)
  (block method
    (block break-1
      (loop
        (unless
          (dex-if-lt
            (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")
            (dex-invoke-virtual
              (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
              "Ljava/lang/String;"
              "length"
              "()I"))
          (return-from break-1))
        (block continue-2
          (let
            ((c (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;") "Ljava/lang/String;" "charAt" "(I)C" (let* ((%old-3 (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")) (%new-4 (dex-add-int %old-3 1))) (dex-iput this "Lorg/json/JSONTokener;" "pos" "I" %new-4) %old-3))))
            (block break-5
              (let
                ((%switch-6 c))
                (tagbody
                  (dex-sparse-switch %switch-6
                    ((9) case-7)
                    ((32) case-8)
                    ((10) case-9)
                    ((13) case-10)
                    ((47) case-11)
                    ((35) case-13)
                    (:default case-14))
                  case-7
                  case-8
                  case-9
                  case-10
                  (return-from continue-2)
                  case-11
                  (when
                    (dex-if-eq
                      (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")
                      (dex-invoke-virtual
                        (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
                        "Ljava/lang/String;"
                        "length"
                        "()I"))
                    (return-from method c))
                  (let
                    ((peek (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;") "Ljava/lang/String;" "charAt" "(I)C" (dex-iget this "Lorg/json/JSONTokener;" "pos" "I"))))
                    (when
                      (dex-if-eq peek 42)
                      (let
                        ((end (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;") "Ljava/lang/String;" "indexOf" "(Ljava/lang/String;I)I" (dex-const-string "*/") (dex-add-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 1))))
                        (when
                          (dex-if-eq end -1)
                          (dex-throw
                            (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
                              "(Ljava/lang/String;)Lorg/json/JSONException;"
                              (dex-const-string "Unterminated comment"))))
                        (dex-iput this "Lorg/json/JSONTokener;" "pos" "I" (dex-add-int end 2))
                        (return-from continue-2)))
                    (when
                      (dex-if-eq peek 47)
                      (progn
                        (dex-iput this "Lorg/json/JSONTokener;" "pos" "I"
                          (dex-add-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 1))
                        (dex-invoke-direct this "Lorg/json/JSONTokener;" "skipToEndOfLine" "()V")
                        (return-from continue-2)))
                    (return-from method c))
                  case-13
                  (dex-invoke-direct this "Lorg/json/JSONTokener;" "skipToEndOfLine" "()V")
                  (return-from continue-2)
                  case-14
                  (return-from method c))))))))
    (return-from method -1)))
(defjava "Lorg/json/JSONTokener;" "skipToEndOfLine" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (block break-1
      (loop
        (unless
          (dex-if-lt
            (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")
            (dex-invoke-virtual
              (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
              "Ljava/lang/String;"
              "length"
              "()I"))
          (return-from break-1))
        (block continue-2
          (let
            ((c (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;") "Ljava/lang/String;" "charAt" "(I)C" (dex-iget this "Lorg/json/JSONTokener;" "pos" "I"))))
            (when
              (or (dex-if-eq c 13) (dex-if-eq c 10))
              (progn
                (dex-iput this "Lorg/json/JSONTokener;" "pos" "I"
                  (dex-add-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 1))
                (return-from break-1)))))
        (let*
          ((%old-4 (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")) (%new-5 (dex-add-int %old-4 1)))
          (dex-iput this "Lorg/json/JSONTokener;" "pos" "I" %new-5)
          %new-5)))))
(defjava "Lorg/json/JSONTokener;" "nextString" "(C)Ljava/lang/String;" :ret :jstring :args
  ((quote :jchar))
  :access (:public)
  (block method
    (let
      ((b 0))
      (let
        ((start (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")))
        (block break-1
          (loop
            (unless
              (dex-if-lt
                (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")
                (dex-invoke-virtual
                  (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "length"
                  "()I"))
              (return-from break-1))
            (block continue-2
              (let
                ((c (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;") "Ljava/lang/String;" "charAt" "(I)C" (let* ((%old-3 (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")) (%new-4 (dex-add-int %old-3 1))) (dex-iput this "Lorg/json/JSONTokener;" "pos" "I" %new-4) %old-3))))
                (when
                  (dex-if-eq c quote)
                  (progn
                    (when
                      (dex-if-eqz b)
                      (return-from method
                        (dex-invoke-virtual
                          (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
                          "Ljava/lang/String;"
                          "substring"
                          "(II)Ljava/lang/String;"
                          start
                          (dex-sub-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 1))))
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/CharSequence;II)Ljava/lang/StringBuilder;"
                      (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
                      start
                      (dex-sub-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 1))
                    (return-from method
                      (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
                (when
                  (dex-if-eq c 92)
                  (progn
                    (when
                      (dex-if-eq
                        (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")
                        (dex-invoke-virtual
                          (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
                          "Ljava/lang/String;"
                          "length"
                          "()I"))
                      (dex-throw
                        (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
                          "(Ljava/lang/String;)Lorg/json/JSONException;"
                          (dex-const-string "Unterminated escape sequence"))))
                    (when
                      (dex-if-eqz b)
                      (setq b
                        (let
                          ((%new-5 (dex-new-instance "Ljava/lang/StringBuilder;")))
                          (dex-invoke-direct %new-5 "Ljava/lang/StringBuilder;" "<init>" "()V")
                          %new-5)))
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/CharSequence;II)Ljava/lang/StringBuilder;"
                      (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
                      start
                      (dex-sub-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 1))
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;"
                      (dex-invoke-direct this "Lorg/json/JSONTokener;" "readEscape" "()C"))
                    (setq start (dex-iget this "Lorg/json/JSONTokener;" "pos" "I"))))))))
        (dex-throw
          (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
            "(Ljava/lang/String;)Lorg/json/JSONException;"
            (dex-const-string "Unterminated string")))))))
(defjava "Lorg/json/JSONTokener;" "readEscape" "()C" :ret :jchar :args
  ()
  :access (:private)
  (block method
    (let
      ((e (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;") "Ljava/lang/String;" "charAt" "(I)C" (let* ((%old-1 (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")) (%new-2 (dex-add-int %old-1 1))) (dex-iput this "Lorg/json/JSONTokener;" "pos" "I" %new-2) %old-1))))
      (block break-3
        (let
          ((%switch-4 e))
          (tagbody
            (dex-sparse-switch %switch-4
              ((117) case-5)
              ((116) case-7)
              ((98) case-8)
              ((110) case-9)
              ((114) case-10)
              ((102) case-11)
              (:default case-12))
            case-5
            (when
              (dex-if-gt
                (dex-add-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 4)
                (dex-invoke-virtual
                  (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "length"
                  "()I"))
              (dex-throw
                (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
                  "(Ljava/lang/String;)Lorg/json/JSONException;"
                  (dex-const-string "Unterminated escape sequence"))))
            (let
              ((hex (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;") "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") (dex-add-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 4))))
              (dex-iput this "Lorg/json/JSONTokener;" "pos" "I"
                (dex-add-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 4))
              (dex-try
                (return-from method
                  (dex-int-to-char
                    (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;I)I" hex 16)))
                (:catch
                  ("Ljava/lang/NumberFormatException;")
                  x
                  (dex-throw
                    (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
                      "(Ljava/lang/String;)Lorg/json/JSONException;"
                      (let
                        ((%builder-6 (dex-new-instance "Ljava/lang/StringBuilder;")))
                        (dex-invoke-direct %builder-6 "Ljava/lang/StringBuilder;" "<init>" "()V")
                        (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-const-string "Invalid escape sequence: "))
                        (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          hex)
                        (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "toString"
                          "()Ljava/lang/String;")))))))
            case-7
            (return-from method 9)
            case-8
            (return-from method 8)
            case-9
            (return-from method 10)
            case-10
            (return-from method 13)
            case-11
            (return-from method 12)
            case-12
            (return-from method e)))))))
(defjava "Lorg/json/JSONTokener;" "readLiteral" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (let
      ((literal (dex-invoke-direct this "Lorg/json/JSONTokener;" "nextToInternal" "(Ljava/lang/String;)Ljava/lang/String;" (dex-const-string (dex-utf16 123 125 91 93 47 92 58 44 61 59 35 32 9 12)))))
      (when
        (dex-if-nez (dex-invoke-virtual literal "Ljava/lang/String;" "isEmpty" "()Z"))
        (dex-throw
          (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
            "(Ljava/lang/String;)Lorg/json/JSONException;"
            (dex-const-string "Expected literal value"))))
      (when
        (dex-if-nez
          (dex-invoke-virtual
            (dex-const-string "null")
            "Ljava/lang/String;"
            "equalsIgnoreCase"
            "(Ljava/lang/String;)Z"
            literal))
        (return-from method (dex-sget-object "Lorg/json/JSONObject;" "NULL" "Ljava/lang/Object;")))
      (when
        (dex-if-nez
          (dex-invoke-virtual
            (dex-const-string "true")
            "Ljava/lang/String;"
            "equalsIgnoreCase"
            "(Ljava/lang/String;)Z"
            literal))
        (return-from method (dex-sget-object "Ljava/lang/Boolean;" "TRUE" "Ljava/lang/Boolean;")))
      (when
        (dex-if-nez
          (dex-invoke-virtual
            (dex-const-string "false")
            "Ljava/lang/String;"
            "equalsIgnoreCase"
            "(Ljava/lang/String;)Z"
            literal))
        (return-from method (dex-sget-object "Ljava/lang/Boolean;" "FALSE" "Ljava/lang/Boolean;")))
      (when
        (dex-if-eq (dex-invoke-virtual literal "Ljava/lang/String;" "indexOf" "(I)I" 46) -1)
        (let
          ((base 10))
          (let
            ((number literal))
            (if
              (or
                (dex-if-nez
                  (dex-invoke-virtual number "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                    (dex-const-string "0x")))
                (dex-if-nez
                  (dex-invoke-virtual number "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                    (dex-const-string "0X"))))
              (progn
                (setq number
                  (dex-invoke-virtual number "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 2))
                (setq base 16))
              (when
                (and
                  (dex-if-nez
                    (dex-invoke-virtual number "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                      (dex-const-string "0")))
                  (dex-if-gt (dex-invoke-virtual number "Ljava/lang/String;" "length" "()I") 1))
                (progn
                  (setq number
                    (dex-invoke-virtual number "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 1))
                  (setq base 8))))
            (dex-try
              (let
                ((v (dex-invoke-static "Ljava/lang/Long;" "parseLong" "(Ljava/lang/String;I)J" number base)))
                (return-from method
                  (if
                    (and
                      (dex-if-lez
                        (dex-cmp-long v (dex-int-to-long (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I"))))
                      (dex-if-gez
                        (dex-cmp-long v (dex-int-to-long (dex-sget "Ljava/lang/Integer;" "MIN_VALUE" "I")))))
                    (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
                      (dex-long-to-int v))
                    (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" v))))
              (:catch ("Ljava/lang/NumberFormatException;") ignored)))))
      (dex-try
        (return-from method
          (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(Ljava/lang/String;)Ljava/lang/Double;" literal))
        (:catch ("Ljava/lang/NumberFormatException;") ignored-2))
      (return-from method literal))))
(defjava "Lorg/json/JSONTokener;" "nextToInternal" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((excluded :jstring))
  :access (:private)
  (block method
    (let
      ((start (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")))
      (block break-1
        (loop
          (unless
            (dex-if-lt
              (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")
              (dex-invoke-virtual
                (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
                "Ljava/lang/String;"
                "length"
                "()I"))
            (return-from break-1))
          (block continue-2
            (let
              ((c (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;") "Ljava/lang/String;" "charAt" "(I)C" (dex-iget this "Lorg/json/JSONTokener;" "pos" "I"))))
              (when
                (or
                  (or (dex-if-eq c 13) (dex-if-eq c 10))
                  (dex-if-ne (dex-invoke-virtual excluded "Ljava/lang/String;" "indexOf" "(I)I" c) -1))
                (return-from method
                  (dex-invoke-virtual
                    (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
                    "Ljava/lang/String;"
                    "substring"
                    "(II)Ljava/lang/String;"
                    start
                    (dex-iget this "Lorg/json/JSONTokener;" "pos" "I"))))))
          (let*
            ((%old-3 (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")) (%new-4 (dex-add-int %old-3 1)))
            (dex-iput this "Lorg/json/JSONTokener;" "pos" "I" %new-4)
            %new-4)))
      (return-from method
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "substring"
          "(I)Ljava/lang/String;"
          start)))))
(defjava "Lorg/json/JSONTokener;" "readObject" "()Lorg/json/JSONObject;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (let
      ((result (let ((%new-1 (dex-new-instance "Lorg/json/JSONObject;"))) (dex-invoke-direct %new-1 "Lorg/json/JSONObject;" "<init>" "()V") %new-1)))
      (let
        ((first (dex-invoke-direct this "Lorg/json/JSONTokener;" "nextCleanInternal" "()I")))
        (when (dex-if-eq first 125) (return-from method result))
        (when
          (dex-if-ne first -1)
          (dex-iput this "Lorg/json/JSONTokener;" "pos" "I"
            (dex-sub-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 1)))
        (block break-3
          (loop
            (unless t (return-from break-3))
            (block continue-4
              (let
                ((name (dex-invoke-virtual this "Lorg/json/JSONTokener;" "nextValue" "()Ljava/lang/Object;")))
                (when
                  (not (dex-if-nez (dex-instance-of name "Ljava/lang/String;")))
                  (progn
                    (when
                      (dex-if-eqz name)
                      (dex-throw
                        (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
                          "(Ljava/lang/String;)Lorg/json/JSONException;"
                          (dex-const-string "Names cannot be null"))))
                    (dex-throw
                      (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
                        "(Ljava/lang/String;)Lorg/json/JSONException;"
                        (let
                          ((%builder-5 (dex-new-instance "Ljava/lang/StringBuilder;")))
                          (dex-invoke-direct %builder-5 "Ljava/lang/StringBuilder;" "<init>" "()V")
                          (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-const-string "Names must be strings, but "))
                          (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                            name)
                          (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-const-string " is of type "))
                          (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-invoke-virtual
                              (dex-invoke-virtual name "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")
                              "Ljava/lang/Class;"
                              "getName"
                              "()Ljava/lang/String;"))
                          (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "toString"
                            "()Ljava/lang/String;"))))))
                (let
                  ((separator (dex-invoke-direct this "Lorg/json/JSONTokener;" "nextCleanInternal" "()I")))
                  (when
                    (and (dex-if-ne separator 58) (dex-if-ne separator 61))
                    (dex-throw
                      (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
                        "(Ljava/lang/String;)Lorg/json/JSONException;"
                        (let
                          ((%builder-6 (dex-new-instance "Ljava/lang/StringBuilder;")))
                          (dex-invoke-direct %builder-6 "Ljava/lang/StringBuilder;" "<init>" "()V")
                          (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-const-string "Expected ':' after "))
                          (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                            name)
                          (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "toString"
                            "()Ljava/lang/String;")))))
                  (when
                    (and
                      (dex-if-lt
                        (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")
                        (dex-invoke-virtual
                          (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
                          "Ljava/lang/String;"
                          "length"
                          "()I"))
                      (dex-if-eq
                        (dex-invoke-virtual
                          (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
                          "Ljava/lang/String;"
                          "charAt"
                          "(I)C"
                          (dex-iget this "Lorg/json/JSONTokener;" "pos" "I"))
                        62))
                    (dex-iput this "Lorg/json/JSONTokener;" "pos" "I"
                      (dex-add-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 1)))
                  (dex-invoke-virtual result "Lorg/json/JSONObject;" "put"
                    "(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;"
                    (dex-check-cast "Ljava/lang/String;" name)
                    (dex-invoke-virtual this "Lorg/json/JSONTokener;" "nextValue" "()Ljava/lang/Object;"))
                  (block break-8
                    (let
                      ((%switch-9 (dex-invoke-direct this "Lorg/json/JSONTokener;" "nextCleanInternal" "()I")))
                      (tagbody
                        (dex-sparse-switch %switch-9
                          ((125) case-10)
                          ((59) case-11)
                          ((44) case-12)
                          (:default case-13))
                        case-10
                        (return-from method result)
                        case-11
                        case-12
                        (return-from continue-4)
                        case-13
                        (dex-throw
                          (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
                            "(Ljava/lang/String;)Lorg/json/JSONException;"
                            (dex-const-string "Unterminated object")))))))))))))))
(defjava "Lorg/json/JSONTokener;" "readArray" "()Lorg/json/JSONArray;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (let
      ((result (let ((%new-1 (dex-new-instance "Lorg/json/JSONArray;"))) (dex-invoke-direct %new-1 "Lorg/json/JSONArray;" "<init>" "()V") %new-1)))
      (let
        ((has-trailing-separator 0))
        (block break-2
          (loop
            (unless t (return-from break-2))
            (block continue-3
              (progn
                (block break-4
                  (let
                    ((%switch-5 (dex-invoke-direct this "Lorg/json/JSONTokener;" "nextCleanInternal" "()I")))
                    (tagbody
                      (dex-sparse-switch %switch-5
                        ((-1) case-6)
                        ((93) case-7)
                        ((44) case-8)
                        ((59) case-9)
                        (:default case-10))
                      case-6
                      (dex-throw
                        (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
                          "(Ljava/lang/String;)Lorg/json/JSONException;"
                          (dex-const-string "Unterminated array")))
                      case-7
                      (when
                        (dex-if-nez has-trailing-separator)
                        (dex-invoke-virtual result "Lorg/json/JSONArray;" "put"
                          "(Ljava/lang/Object;)Lorg/json/JSONArray;"
                          0))
                      (return-from method result)
                      case-8
                      case-9
                      (dex-invoke-virtual result "Lorg/json/JSONArray;" "put"
                        "(Ljava/lang/Object;)Lorg/json/JSONArray;"
                        0)
                      (setq has-trailing-separator 1)
                      (return-from continue-3)
                      case-10
                      (dex-iput this "Lorg/json/JSONTokener;" "pos" "I"
                        (dex-sub-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") 1)))))
                (dex-invoke-virtual result "Lorg/json/JSONArray;" "put"
                  "(Ljava/lang/Object;)Lorg/json/JSONArray;"
                  (dex-invoke-virtual this "Lorg/json/JSONTokener;" "nextValue" "()Ljava/lang/Object;"))
                (block break-12
                  (let
                    ((%switch-13 (dex-invoke-direct this "Lorg/json/JSONTokener;" "nextCleanInternal" "()I")))
                    (tagbody
                      (dex-sparse-switch %switch-13
                        ((93) case-14)
                        ((44) case-15)
                        ((59) case-16)
                        (:default case-17))
                      case-14
                      (return-from method result)
                      case-15
                      case-16
                      (setq has-trailing-separator 1)
                      (return-from continue-3)
                      case-17
                      (dex-throw
                        (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
                          "(Ljava/lang/String;)Lorg/json/JSONException;"
                          (dex-const-string "Unterminated array"))))))))))))))
(defjava "Lorg/json/JSONTokener;" "syntaxError" "(Ljava/lang/String;)Lorg/json/JSONException;" :ret :jobject
  :args ((message :jstring))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Lorg/json/JSONException;")))
        (dex-invoke-direct %new-2 "Lorg/json/JSONException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              message)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
              this)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Lorg/json/JSONTokener;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " at character "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Lorg/json/JSONTokener;" "pos" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " of "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Lorg/json/JSONTokener;" "more" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-lt
          (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "length"
            "()I"))))))
(defjava "Lorg/json/JSONTokener;" "next" "()C" :ret :jchar :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-lt
          (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "length"
            "()I"))
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "charAt"
          "(I)C"
          (let*
            ((%old-1 (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")) (%new-2 (dex-add-int %old-1 1)))
            (dex-iput this "Lorg/json/JSONTokener;" "pos" "I" %new-2)
            %old-1))
        0))))
(defjava "Lorg/json/JSONTokener;" "next" "(C)C" :ret :jchar :args
  ((c :jchar))
  :access (:public)
  (block method
    (let
      ((result (dex-invoke-virtual this "Lorg/json/JSONTokener;" "next" "()C")))
      (when
        (dex-if-ne result c)
        (dex-throw
          (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
            "(Ljava/lang/String;)Lorg/json/JSONException;"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Expected "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(C)Ljava/lang/StringBuilder;"
                c)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " but was "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(C)Ljava/lang/StringBuilder;"
                result)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
      (return-from method result))))
(defjava "Lorg/json/JSONTokener;" "nextClean" "()C" :ret :jchar :args
  ()
  :access (:public)
  (block method
    (let
      ((c (dex-invoke-direct this "Lorg/json/JSONTokener;" "nextCleanInternal" "()I")))
      (return-from method (if (dex-if-eq c -1) 0 (dex-int-to-char c))))))
(defjava "Lorg/json/JSONTokener;" "next" "(I)Ljava/lang/String;" :ret :jstring :args
  ((length :jint))
  :access (:public)
  (block method
    (when
      (dex-if-gt
        (dex-add-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") length)
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "length"
          "()I"))
      (dex-throw
        (dex-invoke-virtual this "Lorg/json/JSONTokener;" "syntaxError"
          "(Ljava/lang/String;)Lorg/json/JSONException;"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              length)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " is out of bounds"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
    (let
      ((result (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;") "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") (dex-add-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") length))))
      (dex-iput this "Lorg/json/JSONTokener;" "pos" "I"
        (dex-add-int (dex-iget this "Lorg/json/JSONTokener;" "pos" "I") length))
      (return-from method result))))
(defjava "Lorg/json/JSONTokener;" "nextTo" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((excluded :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-direct this "Lorg/json/JSONTokener;" "nextToInternal"
          "(Ljava/lang/String;)Ljava/lang/String;"
          excluded)
        "Ljava/lang/String;"
        "trim"
        "()Ljava/lang/String;"))))
(defjava "Lorg/json/JSONTokener;" "nextTo" "(C)Ljava/lang/String;" :ret :jstring :args
  ((excluded :jchar))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-direct this "Lorg/json/JSONTokener;" "nextToInternal"
          "(Ljava/lang/String;)Ljava/lang/String;"
          (dex-invoke-static "Ljava/lang/String;" "valueOf" "(C)Ljava/lang/String;" excluded))
        "Ljava/lang/String;"
        "trim"
        "()Ljava/lang/String;"))))
(defjava "Lorg/json/JSONTokener;" "skipPast" "(Ljava/lang/String;)V" :ret :void :args
  ((thru :jstring))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;") "Ljava/lang/String;" "indexOf" "(Ljava/lang/String;I)I" thru (dex-iget this "Lorg/json/JSONTokener;" "pos" "I"))))
      (dex-iput this "Lorg/json/JSONTokener;" "pos" "I"
        (if
          (dex-if-eq i -1)
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "length"
            "()I")
          (dex-add-int i (dex-invoke-virtual thru "Ljava/lang/String;" "length" "()I")))))))
(defjava "Lorg/json/JSONTokener;" "skipTo" "(C)C" :ret :jchar :args
  ((to :jchar))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-virtual (dex-iget-object this "Lorg/json/JSONTokener;" "in" "Ljava/lang/String;") "Ljava/lang/String;" "indexOf" "(II)I" to (dex-iget this "Lorg/json/JSONTokener;" "pos" "I"))))
      (when (dex-if-eq i -1) (return-from method 0))
      (dex-iput this "Lorg/json/JSONTokener;" "pos" "I" i)
      (return-from method to))))
(defjava "Lorg/json/JSONTokener;" "back" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-eq
        (let*
          ((%old-1 (dex-iget this "Lorg/json/JSONTokener;" "pos" "I")) (%new-2 (dex-sub-int %old-1 1)))
          (dex-iput this "Lorg/json/JSONTokener;" "pos" "I" %new-2)
          %new-2)
        -1)
      (dex-iput this "Lorg/json/JSONTokener;" "pos" "I" 0))))
(defjava "Lorg/json/JSONTokener;" "dehexchar" "(C)I" :ret :jint :args
  ((hex :jchar))
  :access (:public :static)
  (block method
    (when (and (dex-if-ge hex 48) (dex-if-le hex 57)) (return-from method (dex-sub-int hex 48)))
    (when
      (and (dex-if-ge hex 65) (dex-if-le hex 70))
      (return-from method (dex-add-int (dex-sub-int hex 65) 10)))
    (when
      (and (dex-if-ge hex 97) (dex-if-le hex 102))
      (return-from method (dex-add-int (dex-sub-int hex 97) 10)))
    (return-from method -1)))
