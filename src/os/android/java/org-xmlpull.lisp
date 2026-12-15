;;;; org-xmlpull.lisp - Java classes of org-xmlpull, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Lorg/xmlpull/v1/XmlPullParser;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/xmlpull/v1/XmlPullParser.java")
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "NO_NAMESPACE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string ""))
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "START_DOCUMENT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "TEXT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "CDSECT" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "ENTITY_REF" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "IGNORABLE_WHITESPACE" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "PROCESSING_INSTRUCTION" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "COMMENT" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "DOCDECL" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "TYPES" "[Ljava/lang/String;" :type :jarray :access
  (:public :static :final))
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_PROCESS_NAMESPACES" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http://xmlpull.org/v1/doc/features.html#process-namespaces"))
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_REPORT_NAMESPACE_ATTRIBUTES" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http://xmlpull.org/v1/doc/features.html#report-namespace-prefixes"))
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_PROCESS_DOCDECL" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http://xmlpull.org/v1/doc/features.html#process-docdecl"))
(defjava-field "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_VALIDATION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http://xmlpull.org/v1/doc/features.html#validation"))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "setFeature" "(Ljava/lang/String;Z)V" :ret :void :args
  ((name :jstring) (state :jboolean))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getFeature" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "setProperty" "(Ljava/lang/String;Ljava/lang/Object;)V" :ret :void
  :args ((name :jstring) (value :jobject))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getProperty" "(Ljava/lang/String;)Ljava/lang/Object;" :ret :jobject
  :args ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "setInput" "(Ljava/io/Reader;)V" :ret :void :args
  ((in :jobject))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "setInput" "(Ljava/io/InputStream;Ljava/lang/String;)V" :ret :void
  :args ((input-stream :jobject) (input-encoding :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getInputEncoding" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "defineEntityReplacementText"
  "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((entity-name :jstring) (replacement-text :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getNamespaceCount" "(I)I" :ret :jint :args
  ((depth :jint))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getNamespacePrefix" "(I)Ljava/lang/String;" :ret :jstring :args
  ((pos :jint))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getNamespaceUri" "(I)Ljava/lang/String;" :ret :jstring :args
  ((pos :jint))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getNamespace" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((prefix :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getDepth" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getPositionDescription" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getLineNumber" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getColumnNumber" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "isWhitespace" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getText" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getTextCharacters" "([I)[C" :ret :jarray :args
  ((holder-for-start-and-length :jarray))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getNamespace" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getPrefix" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "isEmptyElementTag" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getAttributeCount" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getAttributeNamespace" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getAttributeName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getAttributePrefix" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getAttributeType" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "isAttributeDefault" "(I)Z" :ret :jboolean :args
  ((index :jint))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getAttributeValue" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getAttributeValue"
  "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((namespace :jstring) (name :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "getEventType" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "next" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "nextToken" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "require" "(ILjava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((type :jint) (namespace :jstring) (name :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "nextText" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "nextTag" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlPullParser;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Lorg/xmlpull/v1/XmlPullParser;" "TYPES" "[Ljava/lang/String;"
      (let
        ((%array-1 (dex-new-array "[Ljava/lang/String;" 11)))
        (dex-aput-object %array-1 0 (dex-const-string "START_DOCUMENT"))
        (dex-aput-object %array-1 1 (dex-const-string "END_DOCUMENT"))
        (dex-aput-object %array-1 2 (dex-const-string "START_TAG"))
        (dex-aput-object %array-1 3 (dex-const-string "END_TAG"))
        (dex-aput-object %array-1 4 (dex-const-string "TEXT"))
        (dex-aput-object %array-1 5 (dex-const-string "CDSECT"))
        (dex-aput-object %array-1 6 (dex-const-string "ENTITY_REF"))
        (dex-aput-object %array-1 7 (dex-const-string "IGNORABLE_WHITESPACE"))
        (dex-aput-object %array-1 8 (dex-const-string "PROCESSING_INSTRUCTION"))
        (dex-aput-object %array-1 9 (dex-const-string "COMMENT"))
        (dex-aput-object %array-1 10 (dex-const-string "DOCDECL"))
        %array-1))))
(defjava-class "Lorg/xmlpull/v1/XmlPullParserException;" :super "Ljava/lang/Exception;" :access
  (:public)
  :source "org/xmlpull/v1/XmlPullParserException.java")
(defjava-field "Lorg/xmlpull/v1/XmlPullParserException;" "detail" "Ljava/lang/Throwable;" :type :jobject
  :access (:protected))
(defjava-field "Lorg/xmlpull/v1/XmlPullParserException;" "row" "I" :type :jint :access (:protected))
(defjava-field "Lorg/xmlpull/v1/XmlPullParserException;" "column" "I" :type :jint :access (:protected))
(defjava "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((s :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;)V" s)
    (dex-iput this "Lorg/xmlpull/v1/XmlPullParserException;" "row" "I" -1)
    (dex-iput this "Lorg/xmlpull/v1/XmlPullParserException;" "column" "I" -1)))
(defjava "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
  "(Ljava/lang/String;Lorg/xmlpull/v1/XmlPullParser;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((msg :jstring) (parser :jobject) (chain :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-eqz msg)
            (dex-const-string "")
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                msg)
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " "))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-eqz parser)
            (dex-const-string "")
            (let
              ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "(position:"))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "getPositionDescription"
                  "()Ljava/lang/String;"))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ") "))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-eqz chain)
            (dex-const-string "")
            (let
              ((%builder-4 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-4 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "caused by: "))
              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                chain)
              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
      chain)
    (dex-iput this "Lorg/xmlpull/v1/XmlPullParserException;" "row" "I" -1)
    (dex-iput this "Lorg/xmlpull/v1/XmlPullParserException;" "column" "I" -1)
    (when
      (dex-if-nez parser)
      (progn
        (dex-iput this "Lorg/xmlpull/v1/XmlPullParserException;" "row" "I"
          (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "getLineNumber" "()I"))
        (dex-iput this "Lorg/xmlpull/v1/XmlPullParserException;" "column" "I"
          (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "getColumnNumber" "()I"))))
    (dex-iput-object this "Lorg/xmlpull/v1/XmlPullParserException;" "detail" "Ljava/lang/Throwable;" chain)))
(defjava "Lorg/xmlpull/v1/XmlPullParserException;" "getDetail" "()Ljava/lang/Throwable;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/xmlpull/v1/XmlPullParserException;" "detail" "Ljava/lang/Throwable;"))))
(defjava "Lorg/xmlpull/v1/XmlPullParserException;" "getLineNumber" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Lorg/xmlpull/v1/XmlPullParserException;" "row" "I"))))
(defjava "Lorg/xmlpull/v1/XmlPullParserException;" "getColumnNumber" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Lorg/xmlpull/v1/XmlPullParserException;" "column" "I"))))
(defjava-class "Lorg/xmlpull/v1/XmlPullParserFactory;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "org/xmlpull/v1/XmlPullParserFactory.java")
(defjava-field "Lorg/xmlpull/v1/XmlPullParserFactory;" "PROPERTY_NAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "org.xmlpull.v1.XmlPullParserFactory"))
(defjava-field "Lorg/xmlpull/v1/XmlPullParserFactory;" "features" "Ljava/util/Map;" :type :jobject :access
  (:protected :final))
(defjava "Lorg/xmlpull/v1/XmlPullParserFactory;" "<init>" "()V" :ret :void :args
  ()
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/xmlpull/v1/XmlPullParserFactory;" "features" "Ljava/util/Map;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/xmlpull/v1/XmlPullParserFactory;" "newInstance" "()Lorg/xmlpull/v1/XmlPullParserFactory;" :ret
  :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserFactory;")))
        (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserFactory;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/xmlpull/v1/XmlPullParserFactory;" "newInstance"
  "(Ljava/lang/String;Ljava/lang/Class;)Lorg/xmlpull/v1/XmlPullParserFactory;"
  :ret :jobject
  :args ((class-names :jstring) (context :jclass))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Lorg/xmlpull/v1/XmlPullParserFactory;" "newInstance"
        "()Lorg/xmlpull/v1/XmlPullParserFactory;"))))
(defjava "Lorg/xmlpull/v1/XmlPullParserFactory;" "setFeature" "(Ljava/lang/String;Z)V" :ret :void :args
  ((name :jstring) (state :jboolean))
  :access (:public)
  (block method
    (dex-check-cast "Ljava/lang/Boolean;"
      (dex-invoke-interface
        (dex-iget-object this "Lorg/xmlpull/v1/XmlPullParserFactory;" "features" "Ljava/util/Map;")
        "Ljava/util/Map;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        name
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" state)))))
(defjava "Lorg/xmlpull/v1/XmlPullParserFactory;" "getFeature" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (let
      ((value (dex-check-cast "Ljava/lang/Boolean;" (dex-invoke-interface (dex-iget-object this "Lorg/xmlpull/v1/XmlPullParserFactory;" "features" "Ljava/util/Map;") "Ljava/util/Map;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" name))))
      (return-from method (b2i (and (dex-if-nez value) (dex-if-nez value)))))))
(defjava "Lorg/xmlpull/v1/XmlPullParserFactory;" "setNamespaceAware" "(Z)V" :ret :void :args
  ((awareness :jboolean))
  :access (:public)
  (block method
    (dex-check-cast "Ljava/lang/Boolean;"
      (dex-invoke-interface
        (dex-iget-object this "Lorg/xmlpull/v1/XmlPullParserFactory;" "features" "Ljava/util/Map;")
        "Ljava/util/Map;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_PROCESS_NAMESPACES" "Ljava/lang/String;")
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" awareness)))))
(defjava "Lorg/xmlpull/v1/XmlPullParserFactory;" "isNamespaceAware" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/xmlpull/v1/XmlPullParserFactory;" "getFeature" "(Ljava/lang/String;)Z"
        (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_PROCESS_NAMESPACES" "Ljava/lang/String;")))))
(defjava "Lorg/xmlpull/v1/XmlPullParserFactory;" "setValidating" "(Z)V" :ret :void :args
  ((validating :jboolean))
  :access (:public)
  (block method
    (dex-check-cast "Ljava/lang/Boolean;"
      (dex-invoke-interface
        (dex-iget-object this "Lorg/xmlpull/v1/XmlPullParserFactory;" "features" "Ljava/util/Map;")
        "Ljava/util/Map;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_VALIDATION" "Ljava/lang/String;")
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" validating)))))
(defjava "Lorg/xmlpull/v1/XmlPullParserFactory;" "isValidating" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/xmlpull/v1/XmlPullParserFactory;" "getFeature" "(Ljava/lang/String;)Z"
        (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_VALIDATION" "Ljava/lang/String;")))))
(defjava "Lorg/xmlpull/v1/XmlPullParserFactory;" "newPullParser" "()Lorg/xmlpull/v1/XmlPullParser;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((parser (dex-invoke-static "Landroid/util/Xml;" "newPullParser" "()Lorg/xmlpull/v1/XmlPullParser;")))
      (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "setFeature" "(Ljava/lang/String;Z)V"
        (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_PROCESS_NAMESPACES" "Ljava/lang/String;")
        (dex-invoke-virtual this "Lorg/xmlpull/v1/XmlPullParserFactory;" "isNamespaceAware" "()Z"))
      (let
        ((%iterator-3 (dex-invoke-interface (dex-invoke-interface (dex-iget-object this "Lorg/xmlpull/v1/XmlPullParserFactory;" "features" "Ljava/util/Map;") "Ljava/util/Map;" "entrySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
          (e 0))
        (block break-1
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-1))
            (setq e (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-2
              (when
                (and
                  (dex-if-nez
                    (dex-check-cast "Ljava/lang/Boolean;"
                      (dex-invoke-interface e "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;")))
                  (not
                    (dex-if-nez
                      (dex-invoke-virtual
                        (dex-check-cast "Ljava/lang/String;"
                          (dex-invoke-interface e "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;"))
                        "Ljava/lang/String;"
                        "equals"
                        "(Ljava/lang/Object;)Z"
                        (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_PROCESS_NAMESPACES"
                          "Ljava/lang/String;")))))
                (dex-invoke-interface parser "Lorg/xmlpull/v1/XmlPullParser;" "setFeature"
                  "(Ljava/lang/String;Z)V"
                  (dex-check-cast "Ljava/lang/String;"
                    (dex-invoke-interface e "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;"))
                  1))))))
      (return-from method parser))))
(defjava "Lorg/xmlpull/v1/XmlPullParserFactory;" "newSerializer" "()Lorg/xmlpull/v1/XmlSerializer;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Xml;" "newSerializer" "()Lorg/xmlpull/v1/XmlSerializer;"))))
(defjava-class "Lorg/xmlpull/v1/XmlSerializer;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/xmlpull/v1/XmlSerializer.java")
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "setFeature" "(Ljava/lang/String;Z)V" :ret :void :args
  ((name :jstring) (state :jboolean))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "getFeature" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "setProperty" "(Ljava/lang/String;Ljava/lang/Object;)V" :ret :void
  :args ((name :jstring) (value :jobject))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "getProperty" "(Ljava/lang/String;)Ljava/lang/Object;" :ret :jobject
  :args ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "setOutput" "(Ljava/io/OutputStream;Ljava/lang/String;)V" :ret :void
  :args ((os :jobject) (encoding :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "setOutput" "(Ljava/io/Writer;)V" :ret :void :args
  ((writer :jobject))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "startDocument" "(Ljava/lang/String;Ljava/lang/Boolean;)V" :ret :void
  :args ((encoding :jstring) (standalone :jobject))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "endDocument" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "setPrefix" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void
  :args ((prefix :jstring) (namespace :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "getPrefix" "(Ljava/lang/String;Z)Ljava/lang/String;" :ret :jstring
  :args ((namespace :jstring) (generate-prefix :jboolean))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "getDepth" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "getNamespace" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "startTag"
  "(Ljava/lang/String;Ljava/lang/String;)Lorg/xmlpull/v1/XmlSerializer;"
  :ret :jobject
  :args ((namespace :jstring) (name :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "attribute"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Lorg/xmlpull/v1/XmlSerializer;"
  :ret :jobject
  :args ((namespace :jstring) (name :jstring) (value :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "endTag"
  "(Ljava/lang/String;Ljava/lang/String;)Lorg/xmlpull/v1/XmlSerializer;"
  :ret :jobject
  :args ((namespace :jstring) (name :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "text" "(Ljava/lang/String;)Lorg/xmlpull/v1/XmlSerializer;" :ret
  :jobject :args
  ((text :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "text" "([CII)Lorg/xmlpull/v1/XmlSerializer;" :ret :jobject :args
  ((buf :jarray) (start :jint) (len :jint))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "cdsect" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "entityRef" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "processingInstruction" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "comment" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "docdecl" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "ignorableWhitespace" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public :abstract))
(defjava "Lorg/xmlpull/v1/XmlSerializer;" "flush" "()V" :ret :void :args () :access (:public :abstract))
