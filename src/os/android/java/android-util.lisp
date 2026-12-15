;;;; android-util.lisp - Java classes of android-util, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/util/AndroidException;" :super "Ljava/lang/Exception;" :access
  (:public)
  :source "android/util/AndroidException.java")
(defjava "Landroid/util/AndroidException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "()V")))
(defjava "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;)V" name)))
(defjava "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret :void
  :args ((name :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" name
      cause)))
(defjava "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/Exception;)V" :ret :void :args
  ((cause :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/Throwable;)V" cause)))
(defjava-class "Landroid/util/AndroidRuntimeException;" :super "Ljava/lang/RuntimeException;" :access
  (:public)
  :source "android/util/AndroidRuntimeException.java")
(defjava "Landroid/util/AndroidRuntimeException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "()V")))
(defjava "Landroid/util/AndroidRuntimeException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V" name)))
(defjava "Landroid/util/AndroidRuntimeException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret
  :void :args
  ((name :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      name
      cause)))
(defjava "Landroid/util/AndroidRuntimeException;" "<init>" "(Ljava/lang/Exception;)V" :ret :void :args
  ((cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/Throwable;)V" cause)))
(defjava-class "Landroid/util/AtomicFile;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/util/AtomicFile.java")
(defjava-field "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/util/AtomicFile;" "legacyBackupName" "Ljava/io/File;" :type :jobject :access
  (:private :final))
(defjava "Landroid/util/AtomicFile;" "<init>" "(Ljava/io/File;)V" :ret :void :args
  ((base-name :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;" base-name)
    (dex-iput-object this "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;"
      (let
        ((%new-2 (dex-new-instance "Ljava/io/File;")))
        (dex-invoke-direct %new-2 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-invoke-virtual base-name "Ljava/io/File;" "getPath" "()Ljava/lang/String;"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string ".new"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))
    (dex-iput-object this "Landroid/util/AtomicFile;" "legacyBackupName" "Ljava/io/File;"
      (let
        ((%new-4 (dex-new-instance "Ljava/io/File;")))
        (dex-invoke-direct %new-4 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-invoke-virtual base-name "Ljava/io/File;" "getPath" "()Ljava/lang/String;"))
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string ".bak"))
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-4))))
(defjava "Landroid/util/AtomicFile;" "getBaseFile" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;"))))
(defjava "Landroid/util/AtomicFile;" "delete" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;")
      "Ljava/io/File;"
      "delete"
      "()Z")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;")
      "Ljava/io/File;"
      "delete"
      "()Z")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/AtomicFile;" "legacyBackupName" "Ljava/io/File;")
      "Ljava/io/File;"
      "delete"
      "()Z")))
(defjava "Landroid/util/AtomicFile;" "exists" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (or
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;")
              "Ljava/io/File;"
              "exists"
              "()Z"))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/AtomicFile;" "legacyBackupName" "Ljava/io/File;")
              "Ljava/io/File;"
              "exists"
              "()Z")))))))
(defjava "Landroid/util/AtomicFile;" "startWrite" "()Ljava/io/FileOutputStream;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/AtomicFile;" "legacyBackupName" "Ljava/io/File;")
          "Ljava/io/File;"
          "exists"
          "()Z"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/AtomicFile;" "legacyBackupName" "Ljava/io/File;")
        "Ljava/io/File;"
        "renameTo"
        "(Ljava/io/File;)Z"
        (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;")))
    (dex-try
      (return-from method
        (let
          ((%new-1 (dex-new-instance "Ljava/io/FileOutputStream;")))
          (dex-invoke-direct %new-1 "Ljava/io/FileOutputStream;" "<init>" "(Ljava/io/File;)V"
            (dex-iget-object this "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;"))
          %new-1))
      (:catch
        ("Ljava/io/FileNotFoundException;")
        e
        (let
          ((parent (dex-invoke-virtual (dex-iget-object this "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;") "Ljava/io/File;" "getParentFile" "()Ljava/io/File;")))
          (when
            (or
              (dex-if-eqz parent)
              (not (dex-if-nez (dex-invoke-virtual parent "Ljava/io/File;" "mkdirs" "()Z"))))
            (dex-throw
              (let
                ((%new-3 (dex-new-instance "Ljava/io/IOException;")))
                (dex-invoke-direct %new-3 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
                  (let
                    ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "Failed to create directory for "))
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                      (dex-iget-object this "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;"))
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;")))
                %new-3)))
          (return-from method
            (let
              ((%new-4 (dex-new-instance "Ljava/io/FileOutputStream;")))
              (dex-invoke-direct %new-4 "Ljava/io/FileOutputStream;" "<init>" "(Ljava/io/File;)V"
                (dex-iget-object this "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;"))
              %new-4)))))))
(defjava "Landroid/util/AtomicFile;" "finishWrite" "(Ljava/io/FileOutputStream;)V" :ret :void :args
  ((str :jobject))
  :access (:public)
  (block method
    (when (dex-if-eqz str) (return-from method))
    (dex-try
      (dex-invoke-virtual
        (dex-invoke-virtual str "Ljava/io/FileOutputStream;" "getFD" "()Ljava/io/FileDescriptor;")
        "Ljava/io/FileDescriptor;"
        "sync"
        "()V")
      (:catch ("Ljava/io/IOException;") e))
    (dex-try
      (dex-invoke-virtual str "Ljava/io/FileOutputStream;" "close" "()V")
      (:catch ("Ljava/io/IOException;") e-2))
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;")
            "Ljava/io/File;"
            "renameTo"
            "(Ljava/io/File;)Z"
            (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;"))))
      (progn
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;")
          "Ljava/io/File;"
          "delete"
          "()Z")
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;")
          "Ljava/io/File;"
          "renameTo"
          "(Ljava/io/File;)Z"
          (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;"))))))
(defjava "Landroid/util/AtomicFile;" "failWrite" "(Ljava/io/FileOutputStream;)V" :ret :void :args
  ((str :jobject))
  :access (:public)
  (block method
    (when (dex-if-eqz str) (return-from method))
    (dex-try
      (dex-invoke-virtual str "Ljava/io/FileOutputStream;" "close" "()V")
      (:catch ("Ljava/io/IOException;") e))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;")
      "Ljava/io/File;"
      "delete"
      "()Z")))
(defjava "Landroid/util/AtomicFile;" "openRead" "()Ljava/io/FileInputStream;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/AtomicFile;" "legacyBackupName" "Ljava/io/File;")
          "Ljava/io/File;"
          "exists"
          "()Z"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/AtomicFile;" "legacyBackupName" "Ljava/io/File;")
        "Ljava/io/File;"
        "renameTo"
        "(Ljava/io/File;)Z"
        (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;")))
    (when
      (and
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;")
            "Ljava/io/File;"
            "exists"
            "()Z"))
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;")
            "Ljava/io/File;"
            "exists"
            "()Z")))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/AtomicFile;" "newName" "Ljava/io/File;")
        "Ljava/io/File;"
        "delete"
        "()Z"))
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/io/FileInputStream;")))
        (dex-invoke-direct %new-1 "Ljava/io/FileInputStream;" "<init>" "(Ljava/io/File;)V"
          (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;"))
        %new-1))))
(defjava "Landroid/util/AtomicFile;" "getLastModifiedTime" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;")
        "Ljava/io/File;"
        "lastModified"
        "()J"))))
(defjava "Landroid/util/AtomicFile;" "readFully" "()[B" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (dex-try-with
      ((in (dex-invoke-virtual this "Landroid/util/AtomicFile;" "openRead" "()Ljava/io/FileInputStream;")))
      (return-from method (dex-invoke-virtual in "Ljava/io/FileInputStream;" "readAllBytes" "()[B")))))
(defjava "Landroid/util/AtomicFile;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "AtomicFile["))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/util/AtomicFile;" "baseName" "Ljava/io/File;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "]"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/util/AttributeSet;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/util/AttributeSet.java")
(defjava "Landroid/util/AttributeSet;" "getAttributeCount" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeNamespace" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/util/AttributeSet;" "getAttributeName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeValue" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeValue"
  "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((namespace :jstring) (name :jstring))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getPositionDescription" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeNameResource" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeListValue"
  "(Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;I)I"
  :ret :jint
  :args ((namespace :jstring) (attribute :jstring) (options :jarray) (default-value :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeBooleanValue" "(Ljava/lang/String;Ljava/lang/String;Z)Z"
  :ret :jboolean
  :args ((namespace :jstring) (attribute :jstring) (default-value :jboolean))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeResourceValue" "(Ljava/lang/String;Ljava/lang/String;I)I"
  :ret :jint
  :args ((namespace :jstring) (attribute :jstring) (default-value :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeIntValue" "(Ljava/lang/String;Ljava/lang/String;I)I" :ret
  :jint :args
  ((namespace :jstring) (attribute :jstring) (default-value :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeUnsignedIntValue"
  "(Ljava/lang/String;Ljava/lang/String;I)I"
  :ret :jint
  :args ((namespace :jstring) (attribute :jstring) (default-value :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeFloatValue" "(Ljava/lang/String;Ljava/lang/String;F)F" :ret
  :jfloat :args
  ((namespace :jstring) (attribute :jstring) (default-value :jfloat))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeListValue" "(I[Ljava/lang/String;I)I" :ret :jint :args
  ((index :jint) (options :jarray) (default-value :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeBooleanValue" "(IZ)Z" :ret :jboolean :args
  ((index :jint) (default-value :jboolean))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeResourceValue" "(II)I" :ret :jint :args
  ((index :jint) (default-value :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeIntValue" "(II)I" :ret :jint :args
  ((index :jint) (default-value :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeUnsignedIntValue" "(II)I" :ret :jint :args
  ((index :jint) (default-value :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getAttributeFloatValue" "(IF)F" :ret :jfloat :args
  ((index :jint) (default-value :jfloat))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getIdAttribute" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getClassAttribute" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getIdAttributeResourceValue" "(I)I" :ret :jint :args
  ((default-value :jint))
  :access (:public :abstract))
(defjava "Landroid/util/AttributeSet;" "getStyleAttribute" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/util/Base64;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/util/Base64.java")
(defjava-field "Landroid/util/Base64;" "DEFAULT" "I" :type :jint :access (:public :static :final) :value 0)
(defjava-field "Landroid/util/Base64;" "NO_PADDING" "I" :type :jint :access (:public :static :final) :value 1)
(defjava-field "Landroid/util/Base64;" "NO_WRAP" "I" :type :jint :access (:public :static :final) :value 2)
(defjava-field "Landroid/util/Base64;" "CRLF" "I" :type :jint :access (:public :static :final) :value 4)
(defjava-field "Landroid/util/Base64;" "URL_SAFE" "I" :type :jint :access (:public :static :final) :value 8)
(defjava-field "Landroid/util/Base64;" "NO_CLOSE" "I" :type :jint :access (:public :static :final) :value 16)
(defjava "Landroid/util/Base64;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/util/Base64;" "decode" "(Ljava/lang/String;I)[B" :ret :jarray :args
  ((str :jstring) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Base64;" "decode" "([BI)[B"
        (dex-invoke-virtual str "Ljava/lang/String;" "getBytes" "(Ljava/nio/charset/Charset;)[B"
          (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "US_ASCII" "Ljava/nio/charset/Charset;"))
        flags))))
(defjava "Landroid/util/Base64;" "decode" "([BI)[B" :ret :jarray :args
  ((input :jarray) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Base64;" "decode" "([BIII)[B" input 0 (dex-array-length input) flags))))
(defjava "Landroid/util/Base64;" "decode" "([BIII)[B" :ret :jarray :args
  ((input :jarray) (offset :jint) (len :jint) (flags :jint))
  :access (:public :static)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "(I)V" len) %new-1)))
      (let*
        ((i offset))
        (block break-2
          (loop
            (unless (dex-if-lt i (dex-add-int offset len)) (return-from break-2))
            (block continue-3
              (let
                ((c (dex-int-to-char (dex-and-int (dex-aget-byte input i) 255))))
                (when
                  (or (or (or (dex-if-eq c 10) (dex-if-eq c 13)) (dex-if-eq c 32)) (dex-if-eq c 9))
                  (return-from continue-3))
                (when
                  (dex-if-nez (dex-and-int flags (dex-sget "Landroid/util/Base64;" "URL_SAFE" "I")))
                  (setq c (if (dex-if-eq c 45) 43 (if (dex-if-eq c 95) 47 c))))
                (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" c)))
            (setq i (dex-add-int i 1)))))
      (block break-5
        (loop
          (unless
            (dex-if-nez (dex-rem-int (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "length" "()I") 4))
            (return-from break-5))
          (block continue-6
            (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 61))))
      (dex-try
        (return-from method
          (dex-invoke-virtual
            (dex-invoke-static "Ljava/util/Base64;" "getDecoder" "()Ljava/util/Base64$Decoder;")
            "Ljava/util/Base64$Decoder;"
            "decode"
            "(Ljava/lang/String;)[B"
            (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        (:catch
          ("Ljava/lang/IllegalArgumentException;")
          e
          (dex-throw
            (let
              ((%new-7 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
              (dex-invoke-direct %new-7 "Ljava/lang/IllegalArgumentException;" "<init>"
                "(Ljava/lang/String;Ljava/lang/Throwable;)V"
                (dex-const-string "bad base-64")
                e)
              %new-7)))))))
(defjava "Landroid/util/Base64;" "encodeToString" "([BI)Ljava/lang/String;" :ret :jstring :args
  ((input :jarray) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Base64;" "encodeToString" "([BIII)Ljava/lang/String;" input 0
        (dex-array-length input)
        flags))))
(defjava "Landroid/util/Base64;" "encodeToString" "([BIII)Ljava/lang/String;" :ret :jstring :args
  ((input :jarray) (offset :jint) (len :jint) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/String;")))
        (dex-invoke-direct %new-1 "Ljava/lang/String;" "<init>" "([BLjava/nio/charset/Charset;)V"
          (dex-invoke-static "Landroid/util/Base64;" "encode" "([BIII)[B" input offset len flags)
          (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "US_ASCII" "Ljava/nio/charset/Charset;"))
        %new-1))))
(defjava "Landroid/util/Base64;" "encode" "([BI)[B" :ret :jarray :args
  ((input :jarray) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Base64;" "encode" "([BIII)[B" input 0 (dex-array-length input) flags))))
(defjava "Landroid/util/Base64;" "encode" "([BIII)[B" :ret :jarray :args
  ((input :jarray) (offset :jint) (len :jint) (flags :jint))
  :access (:public :static)
  (block method
    (let
      ((part (dex-invoke-static "Ljava/util/Arrays;" "copyOfRange" "([BII)[B" input offset (dex-add-int offset len))))
      (let
        ((e (if (dex-if-nez (dex-and-int flags (dex-sget "Landroid/util/Base64;" "URL_SAFE" "I"))) (dex-invoke-static "Ljava/util/Base64;" "getUrlEncoder" "()Ljava/util/Base64$Encoder;") (dex-invoke-static "Ljava/util/Base64;" "getEncoder" "()Ljava/util/Base64$Encoder;"))))
        (when
          (dex-if-nez (dex-and-int flags (dex-sget "Landroid/util/Base64;" "NO_PADDING" "I")))
          (setq e
            (dex-invoke-virtual e "Ljava/util/Base64$Encoder;" "withoutPadding" "()Ljava/util/Base64$Encoder;")))
        (let
          ((s (dex-invoke-virtual e "Ljava/util/Base64$Encoder;" "encodeToString" "([B)Ljava/lang/String;" part)))
          (when
            (dex-if-eqz (dex-and-int flags (dex-sget "Landroid/util/Base64;" "NO_WRAP" "I")))
            (let
              ((nl (if (dex-if-nez (dex-and-int flags (dex-sget "Landroid/util/Base64;" "CRLF" "I"))) (dex-const-string (dex-utf16 13 10)) (dex-const-string (dex-utf16 10)))))
              (let
                ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
                (let*
                  ((i 0))
                  (block break-2
                    (loop
                      (unless
                        (dex-if-lt i (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I"))
                        (return-from break-2))
                      (block continue-3
                        (dex-invoke-virtual
                          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/CharSequence;II)Ljava/lang/StringBuilder;"
                            s
                            i
                            (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I"
                              (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I")
                              (dex-add-int i 76)))
                          "Ljava/lang/StringBuilder;"
                          "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          nl))
                      (setq i (dex-add-int i 76)))))
                (setq s (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
          (return-from method
            (dex-invoke-virtual s "Ljava/lang/String;" "getBytes" "(Ljava/nio/charset/Charset;)[B"
              (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "US_ASCII" "Ljava/nio/charset/Charset;"))))))))
(defjava-class "Landroid/util/Base64OutputStream;" :super "Ljava/io/FilterOutputStream;" :access
  (:public)
  :source "android/util/Base64OutputStream.java")
(defjava-field "Landroid/util/Base64OutputStream;" "flags" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/util/Base64OutputStream;" "pending" "Ljava/io/ByteArrayOutputStream;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/util/Base64OutputStream;" "closed" "Z" :type :jboolean :access (:private))
(defjava "Landroid/util/Base64OutputStream;" "<init>" "(Ljava/io/OutputStream;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/io/FilterOutputStream;" "<init>" "(Ljava/io/OutputStream;)V" out)
    (dex-iput-object this "Landroid/util/Base64OutputStream;" "pending" "Ljava/io/ByteArrayOutputStream;"
      (let
        ((%new-1 (dex-new-instance "Ljava/io/ByteArrayOutputStream;")))
        (dex-invoke-direct %new-1 "Ljava/io/ByteArrayOutputStream;" "<init>" "()V")
        %new-1))
    (dex-iput this "Landroid/util/Base64OutputStream;" "flags" "I" flags)))
(defjava "Landroid/util/Base64OutputStream;" "write" "(I)V" :ret :void :args
  ((b :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Base64OutputStream;" "pending" "Ljava/io/ByteArrayOutputStream;")
      "Ljava/io/ByteArrayOutputStream;"
      "write"
      "(I)V"
      b)))
(defjava "Landroid/util/Base64OutputStream;" "write" "([BII)V" :ret :void :args
  ((b :jarray) (off :jint) (len :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Base64OutputStream;" "pending" "Ljava/io/ByteArrayOutputStream;")
      "Ljava/io/ByteArrayOutputStream;"
      "write"
      "([BII)V"
      b
      off
      len)))
(defjava "Landroid/util/Base64OutputStream;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/util/Base64OutputStream;" "closed" "Z"))
      (return-from method))
    (dex-iput-boolean this "Landroid/util/Base64OutputStream;" "closed" "Z" 1)
    (dex-invoke-virtual
      (dex-iget-object this "Ljava/io/FilterOutputStream;" "out" "Ljava/io/OutputStream;")
      "Ljava/io/OutputStream;"
      "write"
      "([B)V"
      (dex-invoke-static "Landroid/util/Base64;" "encode" "([BI)[B"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/Base64OutputStream;" "pending" "Ljava/io/ByteArrayOutputStream;")
          "Ljava/io/ByteArrayOutputStream;"
          "toByteArray"
          "()[B")
        (dex-iget this "Landroid/util/Base64OutputStream;" "flags" "I")))
    (if
      (dex-if-nez
        (dex-and-int
          (dex-iget this "Landroid/util/Base64OutputStream;" "flags" "I")
          (dex-sget "Landroid/util/Base64;" "NO_CLOSE" "I")))
      (dex-invoke-virtual
        (dex-iget-object this "Ljava/io/FilterOutputStream;" "out" "Ljava/io/OutputStream;")
        "Ljava/io/OutputStream;"
        "flush"
        "()V")
      (dex-invoke-virtual
        (dex-iget-object this "Ljava/io/FilterOutputStream;" "out" "Ljava/io/OutputStream;")
        "Ljava/io/OutputStream;"
        "close"
        "()V"))))
(defjava-class "Landroid/util/DisplayMetrics;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/util/DisplayMetrics.java")
(defjava-field "Landroid/util/DisplayMetrics;" "DENSITY_LOW" "I" :type :jint :access
  (:public :static :final)
  :value 120)
(defjava-field "Landroid/util/DisplayMetrics;" "DENSITY_MEDIUM" "I" :type :jint :access
  (:public :static :final)
  :value 160)
(defjava-field "Landroid/util/DisplayMetrics;" "DENSITY_TV" "I" :type :jint :access
  (:public :static :final)
  :value 213)
(defjava-field "Landroid/util/DisplayMetrics;" "DENSITY_HIGH" "I" :type :jint :access
  (:public :static :final)
  :value 240)
(defjava-field "Landroid/util/DisplayMetrics;" "DENSITY_XHIGH" "I" :type :jint :access
  (:public :static :final)
  :value 320)
(defjava-field "Landroid/util/DisplayMetrics;" "DENSITY_400" "I" :type :jint :access
  (:public :static :final)
  :value 400)
(defjava-field "Landroid/util/DisplayMetrics;" "DENSITY_XXHIGH" "I" :type :jint :access
  (:public :static :final)
  :value 480)
(defjava-field "Landroid/util/DisplayMetrics;" "DENSITY_XXXHIGH" "I" :type :jint :access
  (:public :static :final)
  :value 640)
(defjava-field "Landroid/util/DisplayMetrics;" "DENSITY_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 160)
(defjava-field "Landroid/util/DisplayMetrics;" "DENSITY_DEFAULT_SCALE" "F" :type :jfloat :access
  (:public :static :final)
  :value (dex-const-float #x3BCCCCCD))
(defjava-field "Landroid/util/DisplayMetrics;" "DENSITY_DEVICE_STABLE" "I" :type :jint :access
  (:public :static))
(defjava-field "Landroid/util/DisplayMetrics;" "widthPixels" "I" :type :jint :access (:public))
(defjava-field "Landroid/util/DisplayMetrics;" "heightPixels" "I" :type :jint :access (:public))
(defjava-field "Landroid/util/DisplayMetrics;" "density" "F" :type :jfloat :access (:public))
(defjava-field "Landroid/util/DisplayMetrics;" "densityDpi" "I" :type :jint :access (:public))
(defjava-field "Landroid/util/DisplayMetrics;" "scaledDensity" "F" :type :jfloat :access (:public))
(defjava-field "Landroid/util/DisplayMetrics;" "xdpi" "F" :type :jfloat :access (:public))
(defjava-field "Landroid/util/DisplayMetrics;" "ydpi" "F" :type :jfloat :access (:public))
(defjava "Landroid/util/DisplayMetrics;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/util/DisplayMetrics;" "setTo" "(Landroid/util/DisplayMetrics;)V" :ret :void :args
  ((o :jobject))
  :access (:public)
  (block method
    (when (dex-if-eq this o) (return-from method))
    (dex-iput this "Landroid/util/DisplayMetrics;" "widthPixels" "I"
      (dex-iget o "Landroid/util/DisplayMetrics;" "widthPixels" "I"))
    (dex-iput this "Landroid/util/DisplayMetrics;" "heightPixels" "I"
      (dex-iget o "Landroid/util/DisplayMetrics;" "heightPixels" "I"))
    (dex-iput this "Landroid/util/DisplayMetrics;" "density" "F"
      (dex-iget o "Landroid/util/DisplayMetrics;" "density" "F"))
    (dex-iput this "Landroid/util/DisplayMetrics;" "densityDpi" "I"
      (dex-iget o "Landroid/util/DisplayMetrics;" "densityDpi" "I"))
    (dex-iput this "Landroid/util/DisplayMetrics;" "scaledDensity" "F"
      (dex-iget o "Landroid/util/DisplayMetrics;" "scaledDensity" "F"))
    (dex-iput this "Landroid/util/DisplayMetrics;" "xdpi" "F"
      (dex-iget o "Landroid/util/DisplayMetrics;" "xdpi" "F"))
    (dex-iput this "Landroid/util/DisplayMetrics;" "ydpi" "F"
      (dex-iget o "Landroid/util/DisplayMetrics;" "ydpi" "F"))))
(defjava "Landroid/util/DisplayMetrics;" "setToDefaults" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput this "Landroid/util/DisplayMetrics;" "widthPixels" "I" 0)
    (dex-iput this "Landroid/util/DisplayMetrics;" "heightPixels" "I" 0)
    (dex-iput this "Landroid/util/DisplayMetrics;" "density" "F"
      (dex-div-float
        (dex-int-to-float (dex-sget "Landroid/util/DisplayMetrics;" "DENSITY_DEVICE_STABLE" "I"))
        (dex-int-to-float (dex-sget "Landroid/util/DisplayMetrics;" "DENSITY_DEFAULT" "I"))))
    (dex-iput this "Landroid/util/DisplayMetrics;" "densityDpi" "I"
      (dex-sget "Landroid/util/DisplayMetrics;" "DENSITY_DEVICE_STABLE" "I"))
    (dex-iput this "Landroid/util/DisplayMetrics;" "scaledDensity" "F"
      (dex-iget this "Landroid/util/DisplayMetrics;" "density" "F"))
    (dex-iput this "Landroid/util/DisplayMetrics;" "xdpi" "F"
      (dex-int-to-float (dex-sget "Landroid/util/DisplayMetrics;" "DENSITY_DEVICE_STABLE" "I")))
    (dex-iput this "Landroid/util/DisplayMetrics;" "ydpi" "F"
      (dex-int-to-float (dex-sget "Landroid/util/DisplayMetrics;" "DENSITY_DEVICE_STABLE" "I")))))
(defjava "Landroid/util/DisplayMetrics;" "equals" "(Landroid/util/DisplayMetrics;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (and
              (and
                (and
                  (and
                    (and
                      (dex-if-nez o)
                      (dex-if-eq
                        (dex-iget this "Landroid/util/DisplayMetrics;" "widthPixels" "I")
                        (dex-iget o "Landroid/util/DisplayMetrics;" "widthPixels" "I")))
                    (dex-if-eq
                      (dex-iget this "Landroid/util/DisplayMetrics;" "heightPixels" "I")
                      (dex-iget o "Landroid/util/DisplayMetrics;" "heightPixels" "I")))
                  (dex-if-eqz
                    (dex-cmpl-float
                      (dex-iget this "Landroid/util/DisplayMetrics;" "density" "F")
                      (dex-iget o "Landroid/util/DisplayMetrics;" "density" "F"))))
                (dex-if-eq
                  (dex-iget this "Landroid/util/DisplayMetrics;" "densityDpi" "I")
                  (dex-iget o "Landroid/util/DisplayMetrics;" "densityDpi" "I")))
              (dex-if-eqz
                (dex-cmpl-float
                  (dex-iget this "Landroid/util/DisplayMetrics;" "scaledDensity" "F")
                  (dex-iget o "Landroid/util/DisplayMetrics;" "scaledDensity" "F"))))
            (dex-if-eqz
              (dex-cmpl-float
                (dex-iget this "Landroid/util/DisplayMetrics;" "xdpi" "F")
                (dex-iget o "Landroid/util/DisplayMetrics;" "xdpi" "F"))))
          (dex-if-eqz
            (dex-cmpl-float
              (dex-iget this "Landroid/util/DisplayMetrics;" "ydpi" "F")
              (dex-iget o "Landroid/util/DisplayMetrics;" "ydpi" "F"))))))))
(defjava "Landroid/util/DisplayMetrics;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((d 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/util/DisplayMetrics;"))
                (progn (setq d (dex-check-cast "Landroid/util/DisplayMetrics;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual this "Landroid/util/DisplayMetrics;" "equals"
                "(Landroid/util/DisplayMetrics;)Z"
                d))))))))
(defjava "Landroid/util/DisplayMetrics;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-mul-int
        (dex-mul-int
          (dex-iget this "Landroid/util/DisplayMetrics;" "widthPixels" "I")
          (dex-iget this "Landroid/util/DisplayMetrics;" "heightPixels" "I"))
        (dex-iget this "Landroid/util/DisplayMetrics;" "densityDpi" "I")))))
(defjava "Landroid/util/DisplayMetrics;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "DisplayMetrics{density="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(F)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/util/DisplayMetrics;" "density" "F"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", width="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/util/DisplayMetrics;" "widthPixels" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", height="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/util/DisplayMetrics;" "heightPixels" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", scaledDensity="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(F)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/util/DisplayMetrics;" "scaledDensity" "F"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", xdpi="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(F)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/util/DisplayMetrics;" "xdpi" "F"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", ydpi="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(F)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/util/DisplayMetrics;" "ydpi" "F"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/util/DisplayMetrics;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput "Landroid/util/DisplayMetrics;" "DENSITY_DEVICE_STABLE" "I"
      (dex-sget "Landroid/util/DisplayMetrics;" "DENSITY_XHIGH" "I"))))
(defjava-class "Landroid/util/EventLog;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/util/EventLog.java")
(defjava "Landroid/util/EventLog;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/util/EventLog;" "writeEvent" "(II)I" :ret :jint :args
  ((tag :jint) (value :jint))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/util/EventLog;" "writeEvent" "(IJ)I" :ret :jint :args
  ((tag :jint) (value :jlong))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/util/EventLog;" "writeEvent" "(IF)I" :ret :jint :args
  ((tag :jint) (value :jfloat))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/util/EventLog;" "writeEvent" "(ILjava/lang/String;)I" :ret :jint :args
  ((tag :jint) (str :jstring))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/util/EventLog;" "writeEvent" "(I[Ljava/lang/Object;)I" :ret :jint :args
  ((tag :jint) (list :jarray))
  :access (:public :static :varargs)
  (block method (return-from method 0)))
(defjava "Landroid/util/EventLog;" "getTagName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((tag :jint))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/util/EventLog;" "getTagCode" "(Ljava/lang/String;)I" :ret :jint :args
  ((name :jstring))
  :access (:public :static)
  (block method (return-from method -1)))
(defjava-class "Landroid/util/Half;" :super "Ljava/lang/Number;" :interfaces
  ("Ljava/lang/Comparable;")
  :access (:public :final)
  :source "android/util/Half.java")
(defjava-field "Landroid/util/Half;" "SIZE" "I" :type :jint :access (:public :static :final) :value 16)
(defjava-field "Landroid/util/Half;" "EPSILON" "S" :type :jshort :access (:public :static :final) :value 5120)
(defjava-field "Landroid/util/Half;" "LOWEST_VALUE" "S" :type :jshort :access
  (:public :static :final)
  :value -1025)
(defjava-field "Landroid/util/Half;" "MAX_VALUE" "S" :type :jshort :access
  (:public :static :final)
  :value 31743)
(defjava-field "Landroid/util/Half;" "MIN_NORMAL" "S" :type :jshort :access
  (:public :static :final)
  :value 1024)
(defjava-field "Landroid/util/Half;" "MIN_VALUE" "S" :type :jshort :access (:public :static :final) :value 1)
(defjava-field "Landroid/util/Half;" "NaN" "S" :type :jshort :access (:public :static :final) :value 32256)
(defjava-field "Landroid/util/Half;" "NEGATIVE_INFINITY" "S" :type :jshort :access
  (:public :static :final)
  :value -1024)
(defjava-field "Landroid/util/Half;" "NEGATIVE_ZERO" "S" :type :jshort :access
  (:public :static :final)
  :value -32768)
(defjava-field "Landroid/util/Half;" "POSITIVE_INFINITY" "S" :type :jshort :access
  (:public :static :final)
  :value 31744)
(defjava-field "Landroid/util/Half;" "POSITIVE_ZERO" "S" :type :jshort :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/util/Half;" "MAX_EXPONENT" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/util/Half;" "MIN_EXPONENT" "I" :type :jint :access
  (:public :static :final)
  :value -14)
(defjava-field "Landroid/util/Half;" "value" "S" :type :jshort :access (:private :final))
(defjava "Landroid/util/Half;" "<init>" "(S)V" :ret :void :args
  ((value :jshort))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Number;" "<init>" "()V")
    (dex-iput-short this "Landroid/util/Half;" "value" "S" value)))
(defjava "Landroid/util/Half;" "<init>" "(F)V" :ret :void :args
  ((value :jfloat))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Number;" "<init>" "()V")
    (dex-iput-short this "Landroid/util/Half;" "value" "S"
      (dex-invoke-static "Landroid/util/Half;" "toHalf" "(F)S" value))))
(defjava "Landroid/util/Half;" "<init>" "(D)V" :ret :void :args
  ((value :jdouble))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Number;" "<init>" "()V")
    (dex-iput-short this "Landroid/util/Half;" "value" "S"
      (dex-invoke-static "Landroid/util/Half;" "toHalf" "(F)S" (dex-double-to-float value)))))
(defjava "Landroid/util/Half;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((s :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Number;" "<init>" "()V")
    (dex-iput-short this "Landroid/util/Half;" "value" "S"
      (dex-invoke-static "Landroid/util/Half;" "toHalf" "(F)S"
        (dex-invoke-static "Ljava/lang/Float;" "parseFloat" "(Ljava/lang/String;)F" s)))))
(defjava "Landroid/util/Half;" "valueOf" "(S)Landroid/util/Half;" :ret :jobject :args
  ((h :jshort))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/util/Half;")))
        (dex-invoke-direct %new-1 "Landroid/util/Half;" "<init>" "(S)V" h)
        %new-1))))
(defjava "Landroid/util/Half;" "valueOf" "(F)Landroid/util/Half;" :ret :jobject :args
  ((f :jfloat))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/util/Half;")))
        (dex-invoke-direct %new-1 "Landroid/util/Half;" "<init>" "(F)V" f)
        %new-1))))
(defjava "Landroid/util/Half;" "valueOf" "(Ljava/lang/String;)Landroid/util/Half;" :ret :jobject :args
  ((s :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/util/Half;")))
        (dex-invoke-direct %new-1 "Landroid/util/Half;" "<init>" "(Ljava/lang/String;)V" s)
        %new-1))))
(defjava "Landroid/util/Half;" "halfValue" "()S" :ret :jshort :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-short this "Landroid/util/Half;" "value" "S"))))
(defjava "Landroid/util/Half;" "byteValue" "()B" :ret :jbyte :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-int-to-byte
        (dex-float-to-int
          (dex-invoke-static "Landroid/util/Half;" "toFloat" "(S)F"
            (dex-iget-short this "Landroid/util/Half;" "value" "S")))))))
(defjava "Landroid/util/Half;" "shortValue" "()S" :ret :jshort :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-int-to-short
        (dex-float-to-int
          (dex-invoke-static "Landroid/util/Half;" "toFloat" "(S)F"
            (dex-iget-short this "Landroid/util/Half;" "value" "S")))))))
(defjava "Landroid/util/Half;" "intValue" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-float-to-int
        (dex-invoke-static "Landroid/util/Half;" "toFloat" "(S)F"
          (dex-iget-short this "Landroid/util/Half;" "value" "S"))))))
(defjava "Landroid/util/Half;" "longValue" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-float-to-long
        (dex-invoke-static "Landroid/util/Half;" "toFloat" "(S)F"
          (dex-iget-short this "Landroid/util/Half;" "value" "S"))))))
(defjava "Landroid/util/Half;" "floatValue" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Half;" "toFloat" "(S)F"
        (dex-iget-short this "Landroid/util/Half;" "value" "S")))))
(defjava "Landroid/util/Half;" "doubleValue" "()D" :ret :jdouble :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-float-to-double
        (dex-invoke-static "Landroid/util/Half;" "toFloat" "(S)F"
          (dex-iget-short this "Landroid/util/Half;" "value" "S"))))))
(defjava "Landroid/util/Half;" "isNaN" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Half;" "isNaN" "(S)Z"
        (dex-iget-short this "Landroid/util/Half;" "value" "S")))))
(defjava "Landroid/util/Half;" "isNaN" "(S)Z" :ret :jboolean :args
  ((h :jshort))
  :access (:public :static)
  (block method (return-from method (b2i (dex-if-gt (dex-and-int h 32767) 31744)))))
(defjava "Landroid/util/Half;" "isInfinite" "(S)Z" :ret :jboolean :args
  ((h :jshort))
  :access (:public :static)
  (block method (return-from method (b2i (dex-if-eq (dex-and-int h 32767) 31744)))))
(defjava "Landroid/util/Half;" "halfToIntBits" "(S)I" :ret :jint :args
  ((h :jshort))
  :access (:public :static)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-invoke-static "Landroid/util/Half;" "isNaN" "(S)Z" h))
        (dex-sget-short "Landroid/util/Half;" "NaN" "S")
        (dex-and-int h 65535)))))
(defjava "Landroid/util/Half;" "halfToRawIntBits" "(S)I" :ret :jint :args
  ((h :jshort))
  :access (:public :static)
  (block method (return-from method (dex-and-int h 65535))))
(defjava "Landroid/util/Half;" "intBitsToHalf" "(I)S" :ret :jshort :args
  ((bits :jint))
  :access (:public :static)
  (block method (return-from method (dex-int-to-short bits))))
(defjava "Landroid/util/Half;" "toFloat" "(S)F" :ret :jfloat :args
  ((h :jshort))
  :access (:public :static)
  (block method
    (let
      ((bits (dex-and-int h 65535)))
      (let
        ((sign (dex-shl-int (dex-and-int bits 32768) 16)))
        (let
          ((exp (dex-and-int (dex-ushr-int bits 10) 31)))
          (let
            ((mant (dex-and-int bits 1023)))
            (when
              (dex-if-eqz exp)
              (let
                ((f (dex-invoke-static "Ljava/lang/Math;" "scalb" "(FI)F" (dex-int-to-float mant) -24)))
                (return-from method (if (dex-if-nez sign) (dex-neg-float f) f))))
            (when
              (dex-if-eq exp 31)
              (return-from method
                (dex-invoke-static "Ljava/lang/Float;" "intBitsToFloat" "(I)F"
                  (dex-or-int (dex-or-int sign 2139095040) (dex-shl-int mant 13)))))
            (return-from method
              (dex-invoke-static "Ljava/lang/Float;" "intBitsToFloat" "(I)F"
                (dex-or-int (dex-or-int sign (dex-shl-int (dex-add-int exp 112) 23)) (dex-shl-int mant 13))))))))))
(defjava "Landroid/util/Half;" "toHalf" "(F)S" :ret :jshort :args
  ((f :jfloat))
  :access (:public :static)
  (block method
    (let
      ((bits (dex-invoke-static "Ljava/lang/Float;" "floatToRawIntBits" "(F)I" f)))
      (let
        ((sign (dex-and-int (dex-ushr-int bits 16) 32768)))
        (let
          ((exp (dex-and-int (dex-ushr-int bits 23) 255)))
          (let
            ((mant (dex-and-int bits 8388607)))
            (when
              (dex-if-eq exp 255)
              (return-from method
                (dex-int-to-short (dex-or-int (dex-or-int sign 31744) (if (dex-if-nez mant) 512 0)))))
            (let
              ((e (dex-sub-int exp 112)))
              (when (dex-if-ge e 31) (return-from method (dex-int-to-short (dex-or-int sign 31744))))
              (when
                (dex-if-lez e)
                (progn
                  (when (dex-if-lt e -10) (return-from method (dex-int-to-short sign)))
                  (setq mant (dex-or-int mant 8388608))
                  (let
                    ((shift (dex-sub-int 14 e)))
                    (let
                      ((half (dex-shr-int mant shift)))
                      (let
                        ((rem (dex-and-int mant (dex-sub-int (dex-shl-int 1 shift) 1))))
                        (let
                          ((mid (dex-shl-int 1 (dex-sub-int shift 1))))
                          (when
                            (or
                              (dex-if-gt rem mid)
                              (and (dex-if-eq rem mid) (dex-if-nez (dex-and-int half 1))))
                            (setq half (dex-add-int half 1)))
                          (return-from method (dex-int-to-short (dex-or-int sign half)))))))))
              (let
                ((half-2 (dex-or-int (dex-shl-int e 10) (dex-shr-int mant 13))))
                (let
                  ((rem-2 (dex-and-int mant 8191)))
                  (when
                    (or
                      (dex-if-gt rem-2 4096)
                      (and (dex-if-eq rem-2 4096) (dex-if-nez (dex-and-int half-2 1))))
                    (setq half-2 (dex-add-int half-2 1)))
                  (return-from method (dex-int-to-short (dex-or-int sign half-2))))))))))))
(defjava "Landroid/util/Half;" "toString" "(S)Ljava/lang/String;" :ret :jstring :args
  ((h :jshort))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Lsnx/dalvik/Digits;" "toString" "(F)Ljava/lang/String;"
        (dex-invoke-static "Landroid/util/Half;" "toFloat" "(S)F" h)))))
(defjava "Landroid/util/Half;" "compare" "(SS)I" :ret :jint :args
  ((x :jshort) (y :jshort))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Float;" "compare" "(FF)I"
        (dex-invoke-static "Landroid/util/Half;" "toFloat" "(S)F" x)
        (dex-invoke-static "Landroid/util/Half;" "toFloat" "(S)F" y)))))
(defjava "Landroid/util/Half;" "compareTo" "(Landroid/util/Half;)I" :ret :jint :args
  ((h :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Half;" "compare" "(SS)I"
        (dex-iget-short this "Landroid/util/Half;" "value" "S")
        (dex-iget-short h "Landroid/util/Half;" "value" "S")))))
(defjava "Landroid/util/Half;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((h 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/util/Half;"))
                (progn (setq h (dex-check-cast "Landroid/util/Half;" %object-1)) t)))
            (dex-if-eq
              (dex-invoke-static "Landroid/util/Half;" "halfToIntBits" "(S)I"
                (dex-iget-short h "Landroid/util/Half;" "value" "S"))
              (dex-invoke-static "Landroid/util/Half;" "halfToIntBits" "(S)I"
                (dex-iget-short this "Landroid/util/Half;" "value" "S")))))))))
(defjava "Landroid/util/Half;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Half;" "halfToIntBits" "(S)I"
        (dex-iget-short this "Landroid/util/Half;" "value" "S")))))
(defjava "Landroid/util/Half;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Half;" "toString" "(S)Ljava/lang/String;"
        (dex-iget-short this "Landroid/util/Half;" "value" "S")))))
(defjava-class "Landroid/util/JsonReader;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/io/Closeable;")
  :access (:public :final)
  :source "android/util/JsonReader.java")
(defjava-field "Landroid/util/JsonReader;" "in" "Ljava/io/Reader;" :type :jobject :access (:private :final))
(defjava-field "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/util/JsonReader;" "lenient" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/util/JsonReader;" "lookahead" "I" :type :jint :access (:private))
(defjava-field "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;" :type :jobject :access
  (:private))
(defjava-field "Landroid/util/JsonReader;" "value" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava "Landroid/util/JsonReader;" "<init>" "(Ljava/io/Reader;)V" :ret :void :args
  ((in :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput this "Landroid/util/JsonReader;" "lookahead" "I" -2)
    (when
      (dex-if-eqz in)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "in == null"))
          %new-2)))
    (dex-iput-object this "Landroid/util/JsonReader;" "in" "Ljava/io/Reader;" in)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (dex-sget-object "Landroid/util/JsonReader$Scope;" "EMPTY_DOCUMENT" "Landroid/util/JsonReader$Scope;"))))
(defjava "Landroid/util/JsonReader;" "setLenient" "(Z)V" :ret :void :args
  ((lenient :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/util/JsonReader;" "lenient" "Z" lenient)))
(defjava "Landroid/util/JsonReader;" "isLenient" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z"))))
(defjava "Landroid/util/JsonReader;" "read" "()I" :ret :jint :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-ne (dex-iget this "Landroid/util/JsonReader;" "lookahead" "I") -2)
      (let
        ((c (dex-iget this "Landroid/util/JsonReader;" "lookahead" "I")))
        (dex-iput this "Landroid/util/JsonReader;" "lookahead" "I" -2)
        (return-from method c)))
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/JsonReader;" "in" "Ljava/io/Reader;")
        "Ljava/io/Reader;"
        "read"
        "()I"))))
(defjava "Landroid/util/JsonReader;" "unread" "(I)V" :ret :void :args
  ((c :jint))
  :access (:private)
  (block method (dex-iput this "Landroid/util/JsonReader;" "lookahead" "I" c)))
(defjava "Landroid/util/JsonReader;" "nextNonWhitespace" "()I" :ret :jint :args
  ()
  :access (:private)
  (block method
    (let*
      ((c 0))
      (block break-1
        (loop
          (unless
            (dex-if-ne (setq c (dex-invoke-direct this "Landroid/util/JsonReader;" "read" "()I")) -1)
            (return-from break-1))
          (block continue-2
            (progn
              (when
                (or (or (or (dex-if-eq c 32) (dex-if-eq c 10)) (dex-if-eq c 13)) (dex-if-eq c 9))
                (return-from continue-2))
              (when
                (and
                  (dex-if-eq c 47)
                  (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z")))
                (let
                  ((n (dex-invoke-direct this "Landroid/util/JsonReader;" "read" "()I")))
                  (when
                    (dex-if-eq n 42)
                    (progn
                      (dex-invoke-direct this "Landroid/util/JsonReader;" "skipComment" "()V")
                      (return-from continue-2)))
                  (when
                    (dex-if-eq n 47)
                    (progn
                      (dex-invoke-direct this "Landroid/util/JsonReader;" "skipLine" "()V")
                      (return-from continue-2)))
                  (dex-invoke-direct this "Landroid/util/JsonReader;" "unread" "(I)V" n)))
              (when
                (and
                  (dex-if-eq c 35)
                  (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z")))
                (progn
                  (dex-invoke-direct this "Landroid/util/JsonReader;" "skipLine" "()V")
                  (return-from continue-2)))
              (return-from method c))))))
    (return-from method -1)))
(defjava "Landroid/util/JsonReader;" "skipLine" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (let*
      ((c 0))
      (block break-1
        (loop
          (unless
            (and
              (dex-if-ne (setq c (dex-invoke-direct this "Landroid/util/JsonReader;" "read" "()I")) -1)
              (dex-if-ne c 10))
            (return-from break-1))
          (block continue-2 (progn)))))))
(defjava "Landroid/util/JsonReader;" "skipComment" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (let*
      ((c 0) (prev 0))
      (block break-1
        (loop
          (unless
            (dex-if-ne (setq c (dex-invoke-direct this "Landroid/util/JsonReader;" "read" "()I")) -1)
            (return-from break-1))
          (block continue-2 (when (and (dex-if-eq prev 42) (dex-if-eq c 47)) (return-from method)))
          (setq prev c))))
    (dex-throw
      (dex-invoke-direct this "Landroid/util/JsonReader;" "syntaxError"
        "(Ljava/lang/String;)Ljava/io/IOException;"
        (dex-const-string "Unterminated comment")))))
(defjava "Landroid/util/JsonReader;" "top" "()Landroid/util/JsonReader$Scope;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (return-from method
      (dex-check-cast "Landroid/util/JsonReader$Scope;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "get"
          "(I)Ljava/lang/Object;"
          (dex-sub-int
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "size"
              "()I")
            1))))))
(defjava "Landroid/util/JsonReader;" "replaceTop" "(Landroid/util/JsonReader$Scope;)V" :ret :void :args
  ((s :jobject))
  :access (:private)
  (block method
    (dex-check-cast "Landroid/util/JsonReader$Scope;"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "set"
        "(ILjava/lang/Object;)Ljava/lang/Object;"
        (dex-sub-int
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "size"
            "()I")
          1)
        s))))
(defjava "Landroid/util/JsonReader;" "syntaxError" "(Ljava/lang/String;)Ljava/io/IOException;" :ret :jobject
  :args ((message :jstring))
  :access (:private)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/util/MalformedJsonException;")))
        (dex-invoke-direct %new-1 "Landroid/util/MalformedJsonException;" "<init>" "(Ljava/lang/String;)V"
          message)
        %new-1))))
(defjava "Landroid/util/JsonReader;" "peek" "()Landroid/util/JsonToken;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;"))
      (return-from method
        (dex-iget-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;")))
    (block break-1
      (let
        ((%switch-2 (dex-invoke-virtual (dex-invoke-direct this "Landroid/util/JsonReader;" "top" "()Landroid/util/JsonReader$Scope;") "Landroid/util/JsonReader$Scope;" "ordinal" "()I")))
        (tagbody
          (dex-sparse-switch %switch-2
            ((5) case-3)
            ((0) case-5)
            ((1) case-7)
            ((2 4) case-9)
            ((3) case-12)
            ((6) case-13)
            (:default case-15))
          case-3
          (dex-invoke-direct this "Landroid/util/JsonReader;" "replaceTop" "(Landroid/util/JsonReader$Scope;)V"
            (dex-sget-object "Landroid/util/JsonReader$Scope;" "NONEMPTY_DOCUMENT"
              "Landroid/util/JsonReader$Scope;"))
          (let
            ((first (dex-invoke-direct this "Landroid/util/JsonReader;" "nextValue" "()Landroid/util/JsonToken;")))
            (when
              (and
                (and
                  (not (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z")))
                  (dex-if-ne first
                    (dex-sget-object "Landroid/util/JsonToken;" "BEGIN_ARRAY" "Landroid/util/JsonToken;")))
                (dex-if-ne first
                  (dex-sget-object "Landroid/util/JsonToken;" "BEGIN_OBJECT" "Landroid/util/JsonToken;")))
              (dex-throw
                (let
                  ((%new-4 (dex-new-instance "Ljava/io/IOException;")))
                  (dex-invoke-direct %new-4 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
                    (dex-const-string "Expected JSON document to start with '[' or '{'"))
                  %new-4)))
            (return-from method first))
          (return-from break-1)
          case-5
          (dex-invoke-direct this "Landroid/util/JsonReader;" "replaceTop" "(Landroid/util/JsonReader$Scope;)V"
            (dex-sget-object "Landroid/util/JsonReader$Scope;" "NONEMPTY_ARRAY"
              "Landroid/util/JsonReader$Scope;"))
          (let
            ((c (dex-invoke-direct this "Landroid/util/JsonReader;" "nextNonWhitespace" "()I")))
            (when
              (dex-if-eq c 93)
              (progn
                (dex-check-cast "Landroid/util/JsonReader$Scope;"
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "remove"
                    "(I)Ljava/lang/Object;"
                    (dex-sub-int
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "size"
                        "()I")
                      1)))
                (return-from method
                  (let
                    ((%value-6 (dex-sget-object "Landroid/util/JsonToken;" "END_ARRAY" "Landroid/util/JsonToken;")))
                    (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;"
                      %value-6)
                    %value-6))))
            (dex-invoke-direct this "Landroid/util/JsonReader;" "unread" "(I)V" c)
            (return-from method
              (dex-invoke-direct this "Landroid/util/JsonReader;" "nextValue" "()Landroid/util/JsonToken;")))
          (return-from break-1)
          case-7
          (let
            ((c-2 (dex-invoke-direct this "Landroid/util/JsonReader;" "nextNonWhitespace" "()I")))
            (when
              (dex-if-eq c-2 93)
              (progn
                (dex-check-cast "Landroid/util/JsonReader$Scope;"
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "remove"
                    "(I)Ljava/lang/Object;"
                    (dex-sub-int
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "size"
                        "()I")
                      1)))
                (return-from method
                  (let
                    ((%value-8 (dex-sget-object "Landroid/util/JsonToken;" "END_ARRAY" "Landroid/util/JsonToken;")))
                    (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;"
                      %value-8)
                    %value-8))))
            (when
              (and
                (dex-if-ne c-2 44)
                (not
                  (and
                    (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z"))
                    (dex-if-eq c-2 59))))
              (dex-throw
                (dex-invoke-direct this "Landroid/util/JsonReader;" "syntaxError"
                  "(Ljava/lang/String;)Ljava/io/IOException;"
                  (dex-const-string "Unterminated array"))))
            (return-from method
              (dex-invoke-direct this "Landroid/util/JsonReader;" "nextValue" "()Landroid/util/JsonToken;")))
          (return-from break-1)
          case-9
          (let
            ((c-3 (dex-invoke-direct this "Landroid/util/JsonReader;" "nextNonWhitespace" "()I")))
            (when
              (dex-if-eq c-3 125)
              (progn
                (dex-check-cast "Landroid/util/JsonReader$Scope;"
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "remove"
                    "(I)Ljava/lang/Object;"
                    (dex-sub-int
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "size"
                        "()I")
                      1)))
                (return-from method
                  (let
                    ((%value-10 (dex-sget-object "Landroid/util/JsonToken;" "END_OBJECT" "Landroid/util/JsonToken;")))
                    (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;"
                      %value-10)
                    %value-10))))
            (when
              (dex-if-eq
                (dex-invoke-direct this "Landroid/util/JsonReader;" "top" "()Landroid/util/JsonReader$Scope;")
                (dex-sget-object "Landroid/util/JsonReader$Scope;" "NONEMPTY_OBJECT"
                  "Landroid/util/JsonReader$Scope;"))
              (progn
                (when
                  (and
                    (dex-if-ne c-3 44)
                    (not
                      (and
                        (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z"))
                        (dex-if-eq c-3 59))))
                  (dex-throw
                    (dex-invoke-direct this "Landroid/util/JsonReader;" "syntaxError"
                      "(Ljava/lang/String;)Ljava/io/IOException;"
                      (dex-const-string "Unterminated object"))))
                (setq c-3 (dex-invoke-direct this "Landroid/util/JsonReader;" "nextNonWhitespace" "()I"))))
            (dex-invoke-direct this "Landroid/util/JsonReader;" "replaceTop"
              "(Landroid/util/JsonReader$Scope;)V"
              (dex-sget-object "Landroid/util/JsonReader$Scope;" "DANGLING_NAME"
                "Landroid/util/JsonReader$Scope;"))
            (if
              (or
                (dex-if-eq c-3 34)
                (and
                  (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z"))
                  (dex-if-eq c-3 39)))
              (dex-iput-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;"
                (dex-invoke-direct this "Landroid/util/JsonReader;" "readString" "(C)Ljava/lang/String;"
                  (dex-int-to-char c-3)))
              (if
                (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z"))
                (progn
                  (dex-invoke-direct this "Landroid/util/JsonReader;" "unread" "(I)V" c-3)
                  (dex-iput-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;"
                    (dex-invoke-direct this "Landroid/util/JsonReader;" "readLiteral" "()Ljava/lang/String;")))
                (dex-throw
                  (dex-invoke-direct this "Landroid/util/JsonReader;" "syntaxError"
                    "(Ljava/lang/String;)Ljava/io/IOException;"
                    (dex-const-string "Expected name")))))
            (return-from method
              (let
                ((%value-11 (dex-sget-object "Landroid/util/JsonToken;" "NAME" "Landroid/util/JsonToken;")))
                (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;" %value-11)
                %value-11)))
          (return-from break-1)
          case-12
          (let
            ((c-4 (dex-invoke-direct this "Landroid/util/JsonReader;" "nextNonWhitespace" "()I")))
            (if
              (and
                (dex-if-eq c-4 61)
                (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z")))
              (let
                ((n (dex-invoke-direct this "Landroid/util/JsonReader;" "read" "()I")))
                (when (dex-if-ne n 62) (dex-invoke-direct this "Landroid/util/JsonReader;" "unread" "(I)V" n)))
              (when
                (dex-if-ne c-4 58)
                (dex-throw
                  (dex-invoke-direct this "Landroid/util/JsonReader;" "syntaxError"
                    "(Ljava/lang/String;)Ljava/io/IOException;"
                    (dex-const-string "Expected ':'")))))
            (dex-invoke-direct this "Landroid/util/JsonReader;" "replaceTop"
              "(Landroid/util/JsonReader$Scope;)V"
              (dex-sget-object "Landroid/util/JsonReader$Scope;" "NONEMPTY_OBJECT"
                "Landroid/util/JsonReader$Scope;"))
            (return-from method
              (dex-invoke-direct this "Landroid/util/JsonReader;" "nextValue" "()Landroid/util/JsonToken;")))
          (return-from break-1)
          case-13
          (let
            ((c-5 (dex-invoke-direct this "Landroid/util/JsonReader;" "nextNonWhitespace" "()I")))
            (when
              (dex-if-eq c-5 -1)
              (return-from method
                (let
                  ((%value-14 (dex-sget-object "Landroid/util/JsonToken;" "END_DOCUMENT" "Landroid/util/JsonToken;")))
                  (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;"
                    %value-14)
                  %value-14)))
            (when
              (not (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z")))
              (dex-throw
                (dex-invoke-direct this "Landroid/util/JsonReader;" "syntaxError"
                  "(Ljava/lang/String;)Ljava/io/IOException;"
                  (dex-const-string "Expected EOF"))))
            (dex-invoke-direct this "Landroid/util/JsonReader;" "unread" "(I)V" c-5)
            (return-from method
              (dex-invoke-direct this "Landroid/util/JsonReader;" "nextValue" "()Landroid/util/JsonToken;")))
          (return-from break-1)
          case-15
          (dex-throw
            (let
              ((%new-16 (dex-new-instance "Ljava/lang/IllegalStateException;")))
              (dex-invoke-direct %new-16 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
                (dex-const-string "JsonReader is closed"))
              %new-16))
          (return-from break-1))))))
(defjava "Landroid/util/JsonReader;" "nextValue" "()Landroid/util/JsonToken;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (let
      ((c (dex-invoke-direct this "Landroid/util/JsonReader;" "nextNonWhitespace" "()I")))
      (block break-1
        (let
          ((%switch-2 c))
          (tagbody
            (dex-sparse-switch %switch-2
              ((-1) case-3)
              ((123) case-5)
              ((91) case-7)
              ((39) case-9)
              ((34) case-10)
              (:default case-12))
            case-3
            (dex-throw
              (let
                ((%new-4 (dex-new-instance "Ljava/io/EOFException;")))
                (dex-invoke-direct %new-4 "Ljava/io/EOFException;" "<init>" "(Ljava/lang/String;)V"
                  (dex-const-string "End of input"))
                %new-4))
            case-5
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "add"
              "(Ljava/lang/Object;)Z"
              (dex-sget-object "Landroid/util/JsonReader$Scope;" "EMPTY_OBJECT"
                "Landroid/util/JsonReader$Scope;"))
            (return-from method
              (let
                ((%value-6 (dex-sget-object "Landroid/util/JsonToken;" "BEGIN_OBJECT" "Landroid/util/JsonToken;")))
                (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;" %value-6)
                %value-6))
            case-7
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "add"
              "(Ljava/lang/Object;)Z"
              (dex-sget-object "Landroid/util/JsonReader$Scope;" "EMPTY_ARRAY"
                "Landroid/util/JsonReader$Scope;"))
            (return-from method
              (let
                ((%value-8 (dex-sget-object "Landroid/util/JsonToken;" "BEGIN_ARRAY" "Landroid/util/JsonToken;")))
                (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;" %value-8)
                %value-8))
            case-9
            (when
              (not (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z")))
              (dex-throw
                (dex-invoke-direct this "Landroid/util/JsonReader;" "syntaxError"
                  "(Ljava/lang/String;)Ljava/io/IOException;"
                  (dex-const-string "Unexpected '"))))
            case-10
            (dex-iput-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;"
              (dex-invoke-direct this "Landroid/util/JsonReader;" "readString" "(C)Ljava/lang/String;"
                (dex-int-to-char c)))
            (return-from method
              (let
                ((%value-11 (dex-sget-object "Landroid/util/JsonToken;" "STRING" "Landroid/util/JsonToken;")))
                (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;" %value-11)
                %value-11))
            case-12
            (dex-invoke-direct this "Landroid/util/JsonReader;" "unread" "(I)V" c)
            (dex-iput-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;"
              (dex-invoke-direct this "Landroid/util/JsonReader;" "readLiteral" "()Ljava/lang/String;"))
            (when
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "isEmpty"
                  "()Z"))
              (dex-throw
                (dex-invoke-direct this "Landroid/util/JsonReader;" "syntaxError"
                  "(Ljava/lang/String;)Ljava/io/IOException;"
                  (dex-const-string "Expected literal value"))))
            (when
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  (dex-const-string "null")))
              (return-from method
                (let
                  ((%value-13 (dex-sget-object "Landroid/util/JsonToken;" "NULL" "Landroid/util/JsonToken;")))
                  (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;"
                    %value-13)
                  %value-13)))
            (when
              (or
                (dex-if-nez
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;")
                    "Ljava/lang/String;"
                    "equals"
                    "(Ljava/lang/Object;)Z"
                    (dex-const-string "true")))
                (dex-if-nez
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;")
                    "Ljava/lang/String;"
                    "equals"
                    "(Ljava/lang/Object;)Z"
                    (dex-const-string "false"))))
              (return-from method
                (let
                  ((%value-14 (dex-sget-object "Landroid/util/JsonToken;" "BOOLEAN" "Landroid/util/JsonToken;")))
                  (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;"
                    %value-14)
                  %value-14)))
            (dex-try
              (progn
                (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D"
                  (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;"))
                (return-from method
                  (let
                    ((%value-15 (dex-sget-object "Landroid/util/JsonToken;" "NUMBER" "Landroid/util/JsonToken;")))
                    (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;"
                      %value-15)
                    %value-15)))
              (:catch
                ("Ljava/lang/NumberFormatException;")
                e
                (when
                  (not (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonReader;" "lenient" "Z")))
                  (dex-throw
                    (dex-invoke-direct this "Landroid/util/JsonReader;" "syntaxError"
                      "(Ljava/lang/String;)Ljava/io/IOException;"
                      (let
                        ((%builder-16 (dex-new-instance "Ljava/lang/StringBuilder;")))
                        (dex-invoke-direct %builder-16 "Ljava/lang/StringBuilder;" "<init>" "()V")
                        (dex-invoke-virtual %builder-16 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-const-string "Unexpected value "))
                        (dex-invoke-virtual %builder-16 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;"))
                        (dex-invoke-virtual %builder-16 "Ljava/lang/StringBuilder;" "toString"
                          "()Ljava/lang/String;")))))
                (return-from method
                  (let
                    ((%value-17 (dex-sget-object "Landroid/util/JsonToken;" "STRING" "Landroid/util/JsonToken;")))
                    (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;"
                      %value-17)
                    %value-17))))))))))
(defjava "Landroid/util/JsonReader;" "readString" "(C)Ljava/lang/String;" :ret :jstring :args
  ((quote :jchar))
  :access (:private)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (let*
        ((c 0))
        (block break-2
          (loop
            (unless
              (dex-if-ne (setq c (dex-invoke-direct this "Landroid/util/JsonReader;" "read" "()I")) -1)
              (return-from break-2))
            (block continue-3
              (progn
                (when
                  (dex-if-eq c quote)
                  (return-from method
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
                (if
                  (dex-if-eq c 92)
                  (let
                    ((e (dex-invoke-direct this "Landroid/util/JsonReader;" "read" "()I")))
                    (block break-4
                      (let
                        ((%switch-5 e))
                        (tagbody
                          (dex-sparse-switch %switch-5
                            ((117) case-6)
                            ((116) case-13)
                            ((98) case-14)
                            ((110) case-15)
                            ((114) case-16)
                            ((102) case-17)
                            ((-1) case-18)
                            (:default case-19))
                          case-6
                          (let
                            ((hex (dex-new-array "[C" 4)))
                            (let*
                              ((i 0))
                              (block break-7
                                (loop
                                  (unless (dex-if-lt i 4) (return-from break-7))
                                  (block continue-8
                                    (let*
                                      ((%array-9 hex) (%index-10 i))
                                      (dex-aput-char %array-9 %index-10
                                        (dex-int-to-char
                                          (dex-invoke-direct this "Landroid/util/JsonReader;" "read" "()I")))))
                                  (setq i (dex-add-int i 1)))))
                            (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                              "(C)Ljava/lang/StringBuilder;"
                              (dex-int-to-char
                                (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;I)I"
                                  (let
                                    ((%new-12 (dex-new-instance "Ljava/lang/String;")))
                                    (dex-invoke-direct %new-12 "Ljava/lang/String;" "<init>" "([C)V" hex)
                                    %new-12)
                                  16))))
                          (return-from break-4)
                          case-13
                          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                            "(C)Ljava/lang/StringBuilder;"
                            9)
                          (return-from break-4)
                          case-14
                          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                            "(C)Ljava/lang/StringBuilder;"
                            8)
                          (return-from break-4)
                          case-15
                          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                            "(C)Ljava/lang/StringBuilder;"
                            10)
                          (return-from break-4)
                          case-16
                          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                            "(C)Ljava/lang/StringBuilder;"
                            13)
                          (return-from break-4)
                          case-17
                          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                            "(C)Ljava/lang/StringBuilder;"
                            12)
                          (return-from break-4)
                          case-18
                          (dex-throw
                            (dex-invoke-direct this "Landroid/util/JsonReader;" "syntaxError"
                              "(Ljava/lang/String;)Ljava/io/IOException;"
                              (dex-const-string "Unterminated escape sequence")))
                          (return-from break-4)
                          case-19
                          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                            "(C)Ljava/lang/StringBuilder;"
                            (dex-int-to-char e))
                          (return-from break-4)))))
                  (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;"
                    (dex-int-to-char c))))))))
      (dex-throw
        (dex-invoke-direct this "Landroid/util/JsonReader;" "syntaxError"
          "(Ljava/lang/String;)Ljava/io/IOException;"
          (dex-const-string "Unterminated string"))))))
(defjava "Landroid/util/JsonReader;" "readLiteral" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:private)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (let*
        ((c 0))
        (block break-2
          (loop
            (unless
              (dex-if-ne (setq c (dex-invoke-direct this "Landroid/util/JsonReader;" "read" "()I")) -1)
              (return-from break-2))
            (block continue-3
              (progn
                (when
                  (dex-if-gez
                    (dex-invoke-virtual
                      (dex-const-string (dex-utf16 123 125 91 93 58 44 32 9 12 13 10 59 35 61 92 47 39 34))
                      "Ljava/lang/String;"
                      "indexOf"
                      "(I)I"
                      c))
                  (progn
                    (dex-invoke-direct this "Landroid/util/JsonReader;" "unread" "(I)V" c)
                    (return-from break-2)))
                (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;"
                  (dex-int-to-char c)))))))
      (return-from method
        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/util/JsonReader;" "expect" "(Landroid/util/JsonToken;)V" :ret :void :args
  ((t% :jobject))
  :access (:private)
  (block method
    (when
      (dex-if-ne (dex-invoke-virtual this "Landroid/util/JsonReader;" "peek" "()Landroid/util/JsonToken;") t%)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Expected "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                t%)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " but was "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-invoke-virtual this "Landroid/util/JsonReader;" "peek" "()Landroid/util/JsonToken;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;" 0)))
(defjava "Landroid/util/JsonReader;" "beginArray" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/JsonReader;" "expect" "(Landroid/util/JsonToken;)V"
      (dex-sget-object "Landroid/util/JsonToken;" "BEGIN_ARRAY" "Landroid/util/JsonToken;"))))
(defjava "Landroid/util/JsonReader;" "endArray" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/JsonReader;" "expect" "(Landroid/util/JsonToken;)V"
      (dex-sget-object "Landroid/util/JsonToken;" "END_ARRAY" "Landroid/util/JsonToken;"))))
(defjava "Landroid/util/JsonReader;" "beginObject" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/JsonReader;" "expect" "(Landroid/util/JsonToken;)V"
      (dex-sget-object "Landroid/util/JsonToken;" "BEGIN_OBJECT" "Landroid/util/JsonToken;"))))
(defjava "Landroid/util/JsonReader;" "endObject" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/JsonReader;" "expect" "(Landroid/util/JsonToken;)V"
      (dex-sget-object "Landroid/util/JsonToken;" "END_OBJECT" "Landroid/util/JsonToken;"))))
(defjava "Landroid/util/JsonReader;" "hasNext" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((t% (dex-invoke-virtual this "Landroid/util/JsonReader;" "peek" "()Landroid/util/JsonToken;")))
      (return-from method
        (b2i
          (and
            (dex-if-ne t%
              (dex-sget-object "Landroid/util/JsonToken;" "END_OBJECT" "Landroid/util/JsonToken;"))
            (dex-if-ne t% (dex-sget-object "Landroid/util/JsonToken;" "END_ARRAY" "Landroid/util/JsonToken;"))))))))
(defjava "Landroid/util/JsonReader;" "nextName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/JsonReader;" "expect" "(Landroid/util/JsonToken;)V"
      (dex-sget-object "Landroid/util/JsonToken;" "NAME" "Landroid/util/JsonToken;"))
    (return-from method (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;"))))
(defjava "Landroid/util/JsonReader;" "nextString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((t% (dex-invoke-virtual this "Landroid/util/JsonReader;" "peek" "()Landroid/util/JsonToken;")))
      (when
        (and
          (dex-if-ne t% (dex-sget-object "Landroid/util/JsonToken;" "STRING" "Landroid/util/JsonToken;"))
          (dex-if-ne t% (dex-sget-object "Landroid/util/JsonToken;" "NUMBER" "Landroid/util/JsonToken;")))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Expected a string but was "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  t%)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;" 0)
      (return-from method (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;")))))
(defjava "Landroid/util/JsonReader;" "nextBoolean" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/JsonReader;" "expect" "(Landroid/util/JsonToken;)V"
      (dex-sget-object "Landroid/util/JsonToken;" "BOOLEAN" "Landroid/util/JsonToken;"))
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "equals"
        "(Ljava/lang/Object;)Z"
        (dex-const-string "true")))))
(defjava "Landroid/util/JsonReader;" "nextNull" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/JsonReader;" "expect" "(Landroid/util/JsonToken;)V"
      (dex-sget-object "Landroid/util/JsonToken;" "NULL" "Landroid/util/JsonToken;"))))
(defjava "Landroid/util/JsonReader;" "nextDouble" "()D" :ret :jdouble :args
  ()
  :access (:public)
  (block method
    (let
      ((t% (dex-invoke-virtual this "Landroid/util/JsonReader;" "peek" "()Landroid/util/JsonToken;")))
      (when
        (and
          (dex-if-ne t% (dex-sget-object "Landroid/util/JsonToken;" "STRING" "Landroid/util/JsonToken;"))
          (dex-if-ne t% (dex-sget-object "Landroid/util/JsonToken;" "NUMBER" "Landroid/util/JsonToken;")))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Expected a double but was "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  t%)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (let
        ((d (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D" (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;"))))
        (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;" 0)
        (return-from method d)))))
(defjava "Landroid/util/JsonReader;" "nextLong" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (let
      ((t% (dex-invoke-virtual this "Landroid/util/JsonReader;" "peek" "()Landroid/util/JsonToken;")))
      (when
        (and
          (dex-if-ne t% (dex-sget-object "Landroid/util/JsonToken;" "STRING" "Landroid/util/JsonToken;"))
          (dex-if-ne t% (dex-sget-object "Landroid/util/JsonToken;" "NUMBER" "Landroid/util/JsonToken;")))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Expected a long but was "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  t%)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (let
        ((l 0))
        (dex-try
          (setq l
            (dex-invoke-static "Ljava/lang/Long;" "parseLong" "(Ljava/lang/String;)J"
              (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;")))
          (:catch
            ("Ljava/lang/NumberFormatException;")
            e
            (let
              ((d (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D" (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;"))))
              (setq l (dex-double-to-long d))
              (when
                (dex-if-nez (dex-cmpl-double (dex-long-to-double l) d))
                (dex-throw
                  (let
                    ((%new-3 (dex-new-instance "Ljava/lang/NumberFormatException;")))
                    (dex-invoke-direct %new-3 "Ljava/lang/NumberFormatException;" "<init>"
                      "(Ljava/lang/String;)V"
                      (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;"))
                    %new-3))))))
        (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;" 0)
        (return-from method l)))))
(defjava "Landroid/util/JsonReader;" "nextInt" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (let
      ((l (dex-invoke-virtual this "Landroid/util/JsonReader;" "nextLong" "()J")))
      (when
        (dex-if-nez (dex-cmp-long (dex-int-to-long (dex-long-to-int l)) l))
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/NumberFormatException;")))
            (dex-invoke-direct %new-1 "Ljava/lang/NumberFormatException;" "<init>" "(Ljava/lang/String;)V"
              (dex-iget-object this "Landroid/util/JsonReader;" "value" "Ljava/lang/String;"))
            %new-1)))
      (return-from method (dex-long-to-int l)))))
(defjava "Landroid/util/JsonReader;" "skipValue" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((depth 0))
      (block break-1
        (loop
          (block continue-2
            (let
              ((t% (dex-invoke-virtual this "Landroid/util/JsonReader;" "peek" "()Landroid/util/JsonToken;")))
              (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;" 0)
              (if
                (or
                  (dex-if-eq t%
                    (dex-sget-object "Landroid/util/JsonToken;" "BEGIN_ARRAY" "Landroid/util/JsonToken;"))
                  (dex-if-eq t%
                    (dex-sget-object "Landroid/util/JsonToken;" "BEGIN_OBJECT" "Landroid/util/JsonToken;")))
                (setq depth (dex-add-int depth 1))
                (when
                  (or
                    (dex-if-eq t%
                      (dex-sget-object "Landroid/util/JsonToken;" "END_ARRAY" "Landroid/util/JsonToken;"))
                    (dex-if-eq t%
                      (dex-sget-object "Landroid/util/JsonToken;" "END_OBJECT" "Landroid/util/JsonToken;")))
                  (setq depth (dex-sub-int depth 1))))))
          (unless (dex-if-gtz depth) (return-from break-1)))))))
(defjava "Landroid/util/JsonReader;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/util/JsonReader;" "token" "Landroid/util/JsonToken;" 0)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonReader;" "stack" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (dex-sget-object "Landroid/util/JsonReader$Scope;" "CLOSED" "Landroid/util/JsonReader$Scope;"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonReader;" "in" "Ljava/io/Reader;")
      "Ljava/io/Reader;"
      "close"
      "()V")))
(defjava-class "Landroid/util/JsonReader$Scope;" :super "Ljava/lang/Enum;" :access
  (:private :static :final :enum)
  :source "android/util/JsonReader.java"
  :outer "Landroid/util/JsonReader;")
(defjava-field "Landroid/util/JsonReader$Scope;" "EMPTY_ARRAY" "Landroid/util/JsonReader$Scope;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/util/JsonReader$Scope;" "NONEMPTY_ARRAY" "Landroid/util/JsonReader$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonReader$Scope;" "EMPTY_OBJECT" "Landroid/util/JsonReader$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonReader$Scope;" "DANGLING_NAME" "Landroid/util/JsonReader$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonReader$Scope;" "NONEMPTY_OBJECT" "Landroid/util/JsonReader$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonReader$Scope;" "EMPTY_DOCUMENT" "Landroid/util/JsonReader$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonReader$Scope;" "NONEMPTY_DOCUMENT" "Landroid/util/JsonReader$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonReader$Scope;" "CLOSED" "Landroid/util/JsonReader$Scope;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/util/JsonReader$Scope;" "$VALUES" "[Landroid/util/JsonReader$Scope;" :type :jarray
  :access (:private :static :final :synthetic))
(defjava "Landroid/util/JsonReader$Scope;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/util/JsonReader$Scope;" "values" "()[Landroid/util/JsonReader$Scope;" :ret :jarray :args
  ()
  :access (:public :static)
  (dex-check-cast "[Landroid/util/JsonReader$Scope;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/util/JsonReader$Scope;" "$VALUES" "[Landroid/util/JsonReader$Scope;")
      "[Landroid/util/JsonReader$Scope;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/util/JsonReader$Scope;" "valueOf" "(Ljava/lang/String;)Landroid/util/JsonReader$Scope;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/util/JsonReader$Scope;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/util/JsonReader$Scope;")
      name)))
(defjava "Landroid/util/JsonReader$Scope;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/util/JsonReader$Scope;" "EMPTY_ARRAY" "Landroid/util/JsonReader$Scope;"
      (let
        ((%new-1 (dex-new-instance "Landroid/util/JsonReader$Scope;")))
        (dex-invoke-direct %new-1 "Landroid/util/JsonReader$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "EMPTY_ARRAY")
          0)
        %new-1))
    (dex-sput-object "Landroid/util/JsonReader$Scope;" "NONEMPTY_ARRAY" "Landroid/util/JsonReader$Scope;"
      (let
        ((%new-2 (dex-new-instance "Landroid/util/JsonReader$Scope;")))
        (dex-invoke-direct %new-2 "Landroid/util/JsonReader$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NONEMPTY_ARRAY")
          1)
        %new-2))
    (dex-sput-object "Landroid/util/JsonReader$Scope;" "EMPTY_OBJECT" "Landroid/util/JsonReader$Scope;"
      (let
        ((%new-3 (dex-new-instance "Landroid/util/JsonReader$Scope;")))
        (dex-invoke-direct %new-3 "Landroid/util/JsonReader$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "EMPTY_OBJECT")
          2)
        %new-3))
    (dex-sput-object "Landroid/util/JsonReader$Scope;" "DANGLING_NAME" "Landroid/util/JsonReader$Scope;"
      (let
        ((%new-4 (dex-new-instance "Landroid/util/JsonReader$Scope;")))
        (dex-invoke-direct %new-4 "Landroid/util/JsonReader$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "DANGLING_NAME")
          3)
        %new-4))
    (dex-sput-object "Landroid/util/JsonReader$Scope;" "NONEMPTY_OBJECT" "Landroid/util/JsonReader$Scope;"
      (let
        ((%new-5 (dex-new-instance "Landroid/util/JsonReader$Scope;")))
        (dex-invoke-direct %new-5 "Landroid/util/JsonReader$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NONEMPTY_OBJECT")
          4)
        %new-5))
    (dex-sput-object "Landroid/util/JsonReader$Scope;" "EMPTY_DOCUMENT" "Landroid/util/JsonReader$Scope;"
      (let
        ((%new-6 (dex-new-instance "Landroid/util/JsonReader$Scope;")))
        (dex-invoke-direct %new-6 "Landroid/util/JsonReader$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "EMPTY_DOCUMENT")
          5)
        %new-6))
    (dex-sput-object "Landroid/util/JsonReader$Scope;" "NONEMPTY_DOCUMENT" "Landroid/util/JsonReader$Scope;"
      (let
        ((%new-7 (dex-new-instance "Landroid/util/JsonReader$Scope;")))
        (dex-invoke-direct %new-7 "Landroid/util/JsonReader$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NONEMPTY_DOCUMENT")
          6)
        %new-7))
    (dex-sput-object "Landroid/util/JsonReader$Scope;" "CLOSED" "Landroid/util/JsonReader$Scope;"
      (let
        ((%new-8 (dex-new-instance "Landroid/util/JsonReader$Scope;")))
        (dex-invoke-direct %new-8 "Landroid/util/JsonReader$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "CLOSED")
          7)
        %new-8))
    (let
      ((%values (dex-new-array "[Landroid/util/JsonReader$Scope;" 8)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/util/JsonReader$Scope;" "EMPTY_ARRAY" "Landroid/util/JsonReader$Scope;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/util/JsonReader$Scope;" "NONEMPTY_ARRAY" "Landroid/util/JsonReader$Scope;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/util/JsonReader$Scope;" "EMPTY_OBJECT" "Landroid/util/JsonReader$Scope;"))
      (dex-aput-object %values 3
        (dex-sget-object "Landroid/util/JsonReader$Scope;" "DANGLING_NAME" "Landroid/util/JsonReader$Scope;"))
      (dex-aput-object %values 4
        (dex-sget-object "Landroid/util/JsonReader$Scope;" "NONEMPTY_OBJECT" "Landroid/util/JsonReader$Scope;"))
      (dex-aput-object %values 5
        (dex-sget-object "Landroid/util/JsonReader$Scope;" "EMPTY_DOCUMENT" "Landroid/util/JsonReader$Scope;"))
      (dex-aput-object %values 6
        (dex-sget-object "Landroid/util/JsonReader$Scope;" "NONEMPTY_DOCUMENT"
          "Landroid/util/JsonReader$Scope;"))
      (dex-aput-object %values 7
        (dex-sget-object "Landroid/util/JsonReader$Scope;" "CLOSED" "Landroid/util/JsonReader$Scope;"))
      (dex-sput-object "Landroid/util/JsonReader$Scope;" "$VALUES" "[Landroid/util/JsonReader$Scope;" %values))))
(defjava-class "Landroid/util/JsonToken;" :super "Ljava/lang/Enum;" :access
  (:public :final :enum)
  :source "android/util/JsonToken.java")
(defjava-field "Landroid/util/JsonToken;" "BEGIN_ARRAY" "Landroid/util/JsonToken;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonToken;" "END_ARRAY" "Landroid/util/JsonToken;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonToken;" "BEGIN_OBJECT" "Landroid/util/JsonToken;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonToken;" "END_OBJECT" "Landroid/util/JsonToken;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonToken;" "NAME" "Landroid/util/JsonToken;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonToken;" "STRING" "Landroid/util/JsonToken;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonToken;" "NUMBER" "Landroid/util/JsonToken;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonToken;" "BOOLEAN" "Landroid/util/JsonToken;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonToken;" "NULL" "Landroid/util/JsonToken;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonToken;" "END_DOCUMENT" "Landroid/util/JsonToken;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonToken;" "$VALUES" "[Landroid/util/JsonToken;" :type :jarray :access
  (:private :static :final :synthetic))
(defjava "Landroid/util/JsonToken;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/util/JsonToken;" "values" "()[Landroid/util/JsonToken;" :ret :jarray :args
  ()
  :access (:public :static)
  (dex-check-cast "[Landroid/util/JsonToken;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/util/JsonToken;" "$VALUES" "[Landroid/util/JsonToken;")
      "[Landroid/util/JsonToken;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/util/JsonToken;" "valueOf" "(Ljava/lang/String;)Landroid/util/JsonToken;" :ret :jobject
  :args ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/util/JsonToken;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/util/JsonToken;")
      name)))
(defjava "Landroid/util/JsonToken;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/util/JsonToken;" "BEGIN_ARRAY" "Landroid/util/JsonToken;"
      (let
        ((%new-1 (dex-new-instance "Landroid/util/JsonToken;")))
        (dex-invoke-direct %new-1 "Landroid/util/JsonToken;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "BEGIN_ARRAY")
          0)
        %new-1))
    (dex-sput-object "Landroid/util/JsonToken;" "END_ARRAY" "Landroid/util/JsonToken;"
      (let
        ((%new-2 (dex-new-instance "Landroid/util/JsonToken;")))
        (dex-invoke-direct %new-2 "Landroid/util/JsonToken;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "END_ARRAY")
          1)
        %new-2))
    (dex-sput-object "Landroid/util/JsonToken;" "BEGIN_OBJECT" "Landroid/util/JsonToken;"
      (let
        ((%new-3 (dex-new-instance "Landroid/util/JsonToken;")))
        (dex-invoke-direct %new-3 "Landroid/util/JsonToken;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "BEGIN_OBJECT")
          2)
        %new-3))
    (dex-sput-object "Landroid/util/JsonToken;" "END_OBJECT" "Landroid/util/JsonToken;"
      (let
        ((%new-4 (dex-new-instance "Landroid/util/JsonToken;")))
        (dex-invoke-direct %new-4 "Landroid/util/JsonToken;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "END_OBJECT")
          3)
        %new-4))
    (dex-sput-object "Landroid/util/JsonToken;" "NAME" "Landroid/util/JsonToken;"
      (let
        ((%new-5 (dex-new-instance "Landroid/util/JsonToken;")))
        (dex-invoke-direct %new-5 "Landroid/util/JsonToken;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NAME")
          4)
        %new-5))
    (dex-sput-object "Landroid/util/JsonToken;" "STRING" "Landroid/util/JsonToken;"
      (let
        ((%new-6 (dex-new-instance "Landroid/util/JsonToken;")))
        (dex-invoke-direct %new-6 "Landroid/util/JsonToken;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "STRING")
          5)
        %new-6))
    (dex-sput-object "Landroid/util/JsonToken;" "NUMBER" "Landroid/util/JsonToken;"
      (let
        ((%new-7 (dex-new-instance "Landroid/util/JsonToken;")))
        (dex-invoke-direct %new-7 "Landroid/util/JsonToken;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NUMBER")
          6)
        %new-7))
    (dex-sput-object "Landroid/util/JsonToken;" "BOOLEAN" "Landroid/util/JsonToken;"
      (let
        ((%new-8 (dex-new-instance "Landroid/util/JsonToken;")))
        (dex-invoke-direct %new-8 "Landroid/util/JsonToken;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "BOOLEAN")
          7)
        %new-8))
    (dex-sput-object "Landroid/util/JsonToken;" "NULL" "Landroid/util/JsonToken;"
      (let
        ((%new-9 (dex-new-instance "Landroid/util/JsonToken;")))
        (dex-invoke-direct %new-9 "Landroid/util/JsonToken;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NULL")
          8)
        %new-9))
    (dex-sput-object "Landroid/util/JsonToken;" "END_DOCUMENT" "Landroid/util/JsonToken;"
      (let
        ((%new-10 (dex-new-instance "Landroid/util/JsonToken;")))
        (dex-invoke-direct %new-10 "Landroid/util/JsonToken;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "END_DOCUMENT")
          9)
        %new-10))
    (let
      ((%values (dex-new-array "[Landroid/util/JsonToken;" 10)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/util/JsonToken;" "BEGIN_ARRAY" "Landroid/util/JsonToken;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/util/JsonToken;" "END_ARRAY" "Landroid/util/JsonToken;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/util/JsonToken;" "BEGIN_OBJECT" "Landroid/util/JsonToken;"))
      (dex-aput-object %values 3
        (dex-sget-object "Landroid/util/JsonToken;" "END_OBJECT" "Landroid/util/JsonToken;"))
      (dex-aput-object %values 4
        (dex-sget-object "Landroid/util/JsonToken;" "NAME" "Landroid/util/JsonToken;"))
      (dex-aput-object %values 5
        (dex-sget-object "Landroid/util/JsonToken;" "STRING" "Landroid/util/JsonToken;"))
      (dex-aput-object %values 6
        (dex-sget-object "Landroid/util/JsonToken;" "NUMBER" "Landroid/util/JsonToken;"))
      (dex-aput-object %values 7
        (dex-sget-object "Landroid/util/JsonToken;" "BOOLEAN" "Landroid/util/JsonToken;"))
      (dex-aput-object %values 8
        (dex-sget-object "Landroid/util/JsonToken;" "NULL" "Landroid/util/JsonToken;"))
      (dex-aput-object %values 9
        (dex-sget-object "Landroid/util/JsonToken;" "END_DOCUMENT" "Landroid/util/JsonToken;"))
      (dex-sput-object "Landroid/util/JsonToken;" "$VALUES" "[Landroid/util/JsonToken;" %values))))
(defjava-class "Landroid/util/JsonWriter;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/io/Closeable;")
  :access (:public :final)
  :source "android/util/JsonWriter.java")
(defjava-field "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;" :type :jobject :access (:private :final))
(defjava-field "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/util/JsonWriter;" "indent" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/util/JsonWriter;" "separator" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/util/JsonWriter;" "lenient" "Z" :type :jboolean :access (:private))
(defjava "Landroid/util/JsonWriter;" "<init>" "(Ljava/io/Writer;)V" :ret :void :args
  ((out :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/util/JsonWriter;" "separator" "Ljava/lang/String;" (dex-const-string ":"))
    (when
      (dex-if-eqz out)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "out == null"))
          %new-2)))
    (dex-iput-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;" out)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (dex-sget-object "Landroid/util/JsonWriter$Scope;" "EMPTY_DOCUMENT" "Landroid/util/JsonWriter$Scope;"))))
(defjava "Landroid/util/JsonWriter;" "setIndent" "(Ljava/lang/String;)V" :ret :void :args
  ((indent :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/util/JsonWriter;" "indent" "Ljava/lang/String;"
      (if (dex-if-nez (dex-invoke-virtual indent "Ljava/lang/String;" "isEmpty" "()Z")) 0 indent))
    (dex-iput-object this "Landroid/util/JsonWriter;" "separator" "Ljava/lang/String;"
      (if
        (dex-if-nez (dex-invoke-virtual indent "Ljava/lang/String;" "isEmpty" "()Z"))
        (dex-const-string ":")
        (dex-const-string ": ")))))
(defjava "Landroid/util/JsonWriter;" "setLenient" "(Z)V" :ret :void :args
  ((lenient :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/util/JsonWriter;" "lenient" "Z" lenient)))
(defjava "Landroid/util/JsonWriter;" "isLenient" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/util/JsonWriter;" "lenient" "Z"))))
(defjava "Landroid/util/JsonWriter;" "beginArray" "()Landroid/util/JsonWriter;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/util/JsonWriter;" "open"
        "(Landroid/util/JsonWriter$Scope;Ljava/lang/String;)Landroid/util/JsonWriter;"
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "EMPTY_ARRAY" "Landroid/util/JsonWriter$Scope;")
        (dex-const-string "[")))))
(defjava "Landroid/util/JsonWriter;" "endArray" "()Landroid/util/JsonWriter;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/util/JsonWriter;" "close"
        "(Landroid/util/JsonWriter$Scope;Landroid/util/JsonWriter$Scope;Ljava/lang/String;)Landroid/util/JsonWriter;"
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "EMPTY_ARRAY" "Landroid/util/JsonWriter$Scope;")
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_ARRAY" "Landroid/util/JsonWriter$Scope;")
        (dex-const-string "]")))))
(defjava "Landroid/util/JsonWriter;" "beginObject" "()Landroid/util/JsonWriter;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/util/JsonWriter;" "open"
        "(Landroid/util/JsonWriter$Scope;Ljava/lang/String;)Landroid/util/JsonWriter;"
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "EMPTY_OBJECT" "Landroid/util/JsonWriter$Scope;")
        (dex-const-string "{")))))
(defjava "Landroid/util/JsonWriter;" "endObject" "()Landroid/util/JsonWriter;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/util/JsonWriter;" "close"
        "(Landroid/util/JsonWriter$Scope;Landroid/util/JsonWriter$Scope;Ljava/lang/String;)Landroid/util/JsonWriter;"
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "EMPTY_OBJECT" "Landroid/util/JsonWriter$Scope;")
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_OBJECT" "Landroid/util/JsonWriter$Scope;")
        (dex-const-string "}")))))
(defjava "Landroid/util/JsonWriter;" "open"
  "(Landroid/util/JsonWriter$Scope;Ljava/lang/String;)Landroid/util/JsonWriter;"
  :ret :jobject
  :args ((empty :jobject) (bracket :jstring))
  :access (:private)
  (block method
    (dex-invoke-direct this "Landroid/util/JsonWriter;" "beforeValue" "(Z)V" 1)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      empty)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      bracket)
    (return-from method this)))
(defjava "Landroid/util/JsonWriter;" "close"
  "(Landroid/util/JsonWriter$Scope;Landroid/util/JsonWriter$Scope;Ljava/lang/String;)Landroid/util/JsonWriter;"
  :ret :jobject
  :args ((empty :jobject) (nonempty :jobject) (bracket :jstring))
  :access (:private)
  (block method
    (let
      ((context (dex-invoke-direct this "Landroid/util/JsonWriter;" "peek" "()Landroid/util/JsonWriter$Scope;")))
      (when
        (and (dex-if-ne context nonempty) (dex-if-ne context empty))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Nesting problem: "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;"))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (dex-check-cast "Landroid/util/JsonWriter$Scope;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "remove"
          "(I)Ljava/lang/Object;"
          (dex-sub-int
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "size"
              "()I")
            1)))
      (when (dex-if-eq context nonempty) (dex-invoke-direct this "Landroid/util/JsonWriter;" "newline" "()V"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
        "Ljava/io/Writer;"
        "write"
        "(Ljava/lang/String;)V"
        bracket)
      (return-from method this))))
(defjava "Landroid/util/JsonWriter;" "peek" "()Landroid/util/JsonWriter$Scope;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "isEmpty"
          "()Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "JsonWriter is closed."))
          %new-1)))
    (return-from method
      (dex-check-cast "Landroid/util/JsonWriter$Scope;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "get"
          "(I)Ljava/lang/Object;"
          (dex-sub-int
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "size"
              "()I")
            1))))))
(defjava "Landroid/util/JsonWriter;" "replaceTop" "(Landroid/util/JsonWriter$Scope;)V" :ret :void :args
  ((s :jobject))
  :access (:private)
  (block method
    (dex-check-cast "Landroid/util/JsonWriter$Scope;"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "set"
        "(ILjava/lang/Object;)Ljava/lang/Object;"
        (dex-sub-int
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "size"
            "()I")
          1)
        s))))
(defjava "Landroid/util/JsonWriter;" "name" "(Ljava/lang/String;)Landroid/util/JsonWriter;" :ret :jobject :args
  ((name :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "name == null"))
          %new-1)))
    (let
      ((context (dex-invoke-direct this "Landroid/util/JsonWriter;" "peek" "()Landroid/util/JsonWriter$Scope;")))
      (if
        (dex-if-eq context
          (dex-sget-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_OBJECT"
            "Landroid/util/JsonWriter$Scope;"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
          "Ljava/io/Writer;"
          "write"
          "(I)V"
          44)
        (when
          (dex-if-ne context
            (dex-sget-object "Landroid/util/JsonWriter$Scope;" "EMPTY_OBJECT" "Landroid/util/JsonWriter$Scope;"))
          (dex-throw
            (let
              ((%new-3 (dex-new-instance "Ljava/lang/IllegalStateException;")))
              (dex-invoke-direct %new-3 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
                (let
                  ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "Nesting problem: "))
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                    (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;"))
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
              %new-3))))
      (dex-invoke-direct this "Landroid/util/JsonWriter;" "newline" "()V")
      (dex-invoke-direct this "Landroid/util/JsonWriter;" "replaceTop" "(Landroid/util/JsonWriter$Scope;)V"
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "DANGLING_NAME" "Landroid/util/JsonWriter$Scope;"))
      (dex-invoke-direct this "Landroid/util/JsonWriter;" "string" "(Ljava/lang/String;)V" name)
      (return-from method this))))
(defjava "Landroid/util/JsonWriter;" "value" "(Ljava/lang/String;)Landroid/util/JsonWriter;" :ret :jobject
  :args ((value :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz value)
      (return-from method
        (dex-invoke-virtual this "Landroid/util/JsonWriter;" "nullValue" "()Landroid/util/JsonWriter;")))
    (dex-invoke-direct this "Landroid/util/JsonWriter;" "beforeValue" "(Z)V" 0)
    (dex-invoke-direct this "Landroid/util/JsonWriter;" "string" "(Ljava/lang/String;)V" value)
    (return-from method this)))
(defjava "Landroid/util/JsonWriter;" "nullValue" "()Landroid/util/JsonWriter;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/JsonWriter;" "beforeValue" "(Z)V" 0)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      (dex-const-string "null"))
    (return-from method this)))
(defjava "Landroid/util/JsonWriter;" "value" "(Z)Landroid/util/JsonWriter;" :ret :jobject :args
  ((value :jboolean))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/JsonWriter;" "beforeValue" "(Z)V" 0)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      (if (dex-if-nez value) (dex-const-string "true") (dex-const-string "false")))
    (return-from method this)))
(defjava "Landroid/util/JsonWriter;" "value" "(D)Landroid/util/JsonWriter;" :ret :jobject :args
  ((value :jdouble))
  :access (:public)
  (block method
    (when
      (and
        (not (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonWriter;" "lenient" "Z")))
        (or
          (dex-if-nez (dex-invoke-static "Ljava/lang/Double;" "isNaN" "(D)Z" value))
          (dex-if-nez (dex-invoke-static "Ljava/lang/Double;" "isInfinite" "(D)Z" value))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Numeric values must be finite, but was "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(D)Ljava/lang/StringBuilder;"
                value)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-invoke-direct this "Landroid/util/JsonWriter;" "beforeValue" "(Z)V" 0)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "append"
      "(Ljava/lang/CharSequence;)Ljava/io/Writer;"
      (dex-invoke-static "Lsnx/dalvik/Digits;" "toString" "(D)Ljava/lang/String;" value))
    (return-from method this)))
(defjava "Landroid/util/JsonWriter;" "value" "(J)Landroid/util/JsonWriter;" :ret :jobject :args
  ((value :jlong))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/JsonWriter;" "beforeValue" "(Z)V" 0)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      (dex-invoke-static "Ljava/lang/Long;" "toString" "(J)Ljava/lang/String;" value))
    (return-from method this)))
(defjava "Landroid/util/JsonWriter;" "value" "(Ljava/lang/Number;)Landroid/util/JsonWriter;" :ret :jobject
  :args ((value :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz value)
      (return-from method
        (dex-invoke-virtual this "Landroid/util/JsonWriter;" "nullValue" "()Landroid/util/JsonWriter;")))
    (let
      ((string (dex-invoke-static "Lsnx/dalvik/Digits;" "valueOf" "(Ljava/lang/Object;)Ljava/lang/String;" value)))
      (when
        (and
          (not (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonWriter;" "lenient" "Z")))
          (or
            (or
              (dex-if-nez
                (dex-invoke-virtual string "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                  (dex-const-string "-Infinity")))
              (dex-if-nez
                (dex-invoke-virtual string "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                  (dex-const-string "Infinity"))))
            (dex-if-nez
              (dex-invoke-virtual string "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                (dex-const-string "NaN")))))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Numeric values must be finite, but was "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  value)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (dex-invoke-direct this "Landroid/util/JsonWriter;" "beforeValue" "(Z)V" 0)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
        "Ljava/io/Writer;"
        "append"
        "(Ljava/lang/CharSequence;)Ljava/io/Writer;"
        string)
      (return-from method this))))
(defjava "Landroid/util/JsonWriter;" "flush" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "flush"
      "()V")))
(defjava "Landroid/util/JsonWriter;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "close"
      "()V")
    (when
      (dex-if-ne
        (dex-invoke-direct this "Landroid/util/JsonWriter;" "peek" "()Landroid/util/JsonWriter$Scope;")
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_DOCUMENT"
          "Landroid/util/JsonWriter$Scope;"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/io/IOException;")))
          (dex-invoke-direct %new-1 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Incomplete document"))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")))
(defjava "Landroid/util/JsonWriter;" "string" "(Ljava/lang/String;)V" :ret :void :args
  ((value :jstring))
  :access (:private)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(I)V"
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
                      ((9) case-7)
                      ((8) case-8)
                      ((10) case-9)
                      ((13) case-10)
                      ((12) case-11)
                      ((8232) case-12)
                      ((8233) case-13)
                      (:default case-15))
                    case-5
                    case-6
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(I)V"
                      92)
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(I)V"
                      c)
                    (return-from break-3)
                    case-7
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(Ljava/lang/String;)V"
                      (dex-const-string "\\t"))
                    (return-from break-3)
                    case-8
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(Ljava/lang/String;)V"
                      (dex-const-string "\\b"))
                    (return-from break-3)
                    case-9
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(Ljava/lang/String;)V"
                      (dex-const-string "\\n"))
                    (return-from break-3)
                    case-10
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(Ljava/lang/String;)V"
                      (dex-const-string "\\r"))
                    (return-from break-3)
                    case-11
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(Ljava/lang/String;)V"
                      (dex-const-string "\\f"))
                    (return-from break-3)
                    case-12
                    case-13
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(Ljava/lang/String;)V"
                      (dex-invoke-static "Ljava/lang/String;" "format"
                        "(Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
                        (dex-const-string "\\u%04x")
                        (let
                          ((%varargs-14 (dex-new-array "[Ljava/lang/Object;" 1)))
                          (dex-aput-object %varargs-14 0
                            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" c))
                          %varargs-14)))
                    (return-from break-3)
                    case-15
                    (if
                      (dex-if-le c 31)
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
                        "Ljava/io/Writer;"
                        "write"
                        "(Ljava/lang/String;)V"
                        (dex-invoke-static "Ljava/lang/String;" "format"
                          "(Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
                          (dex-const-string "\\u%04x")
                          (let
                            ((%varargs-16 (dex-new-array "[Ljava/lang/Object;" 1)))
                            (dex-aput-object %varargs-16 0
                              (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" c))
                            %varargs-16)))
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
                        "Ljava/io/Writer;"
                        "write"
                        "(I)V"
                        c)))))))
          (setq i (dex-add-int i 1)))))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(I)V"
      34)))
(defjava "Landroid/util/JsonWriter;" "newline" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/util/JsonWriter;" "indent" "Ljava/lang/String;"))
      (return-from method))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      (dex-const-string (dex-utf16 10)))
    (let*
      ((i 1))
      (block break-1
        (loop
          (unless
            (dex-if-lt i
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "size"
                "()I"))
            (return-from break-1))
          (block continue-2
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
              "Ljava/io/Writer;"
              "write"
              "(Ljava/lang/String;)V"
              (dex-iget-object this "Landroid/util/JsonWriter;" "indent" "Ljava/lang/String;")))
          (setq i (dex-add-int i 1)))))))
(defjava "Landroid/util/JsonWriter;" "beforeValue" "(Z)V" :ret :void :args
  ((root :jboolean))
  :access (:private)
  (block method
    (block break-1
      (let
        ((%switch-2 (dex-invoke-virtual (dex-invoke-direct this "Landroid/util/JsonWriter;" "peek" "()Landroid/util/JsonWriter$Scope;") "Landroid/util/JsonWriter$Scope;" "ordinal" "()I")))
        (tagbody
          (dex-sparse-switch %switch-2
            ((5) case-3)
            ((0) case-5)
            ((1) case-6)
            ((3) case-7)
            ((6) case-8)
            (:default case-10))
          case-3
          (when
            (and
              (not (dex-if-nez (dex-iget-boolean this "Landroid/util/JsonWriter;" "lenient" "Z")))
              (not (dex-if-nez root)))
            (dex-throw
              (let
                ((%new-4 (dex-new-instance "Ljava/lang/IllegalStateException;")))
                (dex-invoke-direct %new-4 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
                  (dex-const-string "JSON must start with an array or an object."))
                %new-4)))
          (dex-invoke-direct this "Landroid/util/JsonWriter;" "replaceTop" "(Landroid/util/JsonWriter$Scope;)V"
            (dex-sget-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_DOCUMENT"
              "Landroid/util/JsonWriter$Scope;"))
          (return-from break-1)
          case-5
          (dex-invoke-direct this "Landroid/util/JsonWriter;" "replaceTop" "(Landroid/util/JsonWriter$Scope;)V"
            (dex-sget-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_ARRAY"
              "Landroid/util/JsonWriter$Scope;"))
          (dex-invoke-direct this "Landroid/util/JsonWriter;" "newline" "()V")
          (return-from break-1)
          case-6
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
            "Ljava/io/Writer;"
            "append"
            "(C)Ljava/io/Writer;"
            44)
          (dex-invoke-direct this "Landroid/util/JsonWriter;" "newline" "()V")
          (return-from break-1)
          case-7
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/JsonWriter;" "out" "Ljava/io/Writer;")
            "Ljava/io/Writer;"
            "append"
            "(Ljava/lang/CharSequence;)Ljava/io/Writer;"
            (dex-iget-object this "Landroid/util/JsonWriter;" "separator" "Ljava/lang/String;"))
          (dex-invoke-direct this "Landroid/util/JsonWriter;" "replaceTop" "(Landroid/util/JsonWriter$Scope;)V"
            (dex-sget-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_OBJECT"
              "Landroid/util/JsonWriter$Scope;"))
          (return-from break-1)
          case-8
          (dex-throw
            (let
              ((%new-9 (dex-new-instance "Ljava/lang/IllegalStateException;")))
              (dex-invoke-direct %new-9 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
                (dex-const-string "JSON must have only one top-level value."))
              %new-9))
          (return-from break-1)
          case-10
          (dex-throw
            (let
              ((%new-12 (dex-new-instance "Ljava/lang/IllegalStateException;")))
              (dex-invoke-direct %new-12 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
                (let
                  ((%builder-11 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-11 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "Nesting problem: "))
                  (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                    (dex-iget-object this "Landroid/util/JsonWriter;" "stack" "Ljava/util/ArrayList;"))
                  (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
              %new-12))
          (return-from break-1))))))
(defjava-class "Landroid/util/JsonWriter$Scope;" :super "Ljava/lang/Enum;" :access
  (:private :static :final :enum)
  :source "android/util/JsonWriter.java"
  :outer "Landroid/util/JsonWriter;")
(defjava-field "Landroid/util/JsonWriter$Scope;" "EMPTY_ARRAY" "Landroid/util/JsonWriter$Scope;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/util/JsonWriter$Scope;" "NONEMPTY_ARRAY" "Landroid/util/JsonWriter$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonWriter$Scope;" "EMPTY_OBJECT" "Landroid/util/JsonWriter$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonWriter$Scope;" "DANGLING_NAME" "Landroid/util/JsonWriter$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonWriter$Scope;" "NONEMPTY_OBJECT" "Landroid/util/JsonWriter$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonWriter$Scope;" "EMPTY_DOCUMENT" "Landroid/util/JsonWriter$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonWriter$Scope;" "NONEMPTY_DOCUMENT" "Landroid/util/JsonWriter$Scope;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/util/JsonWriter$Scope;" "CLOSED" "Landroid/util/JsonWriter$Scope;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/util/JsonWriter$Scope;" "$VALUES" "[Landroid/util/JsonWriter$Scope;" :type :jarray
  :access (:private :static :final :synthetic))
(defjava "Landroid/util/JsonWriter$Scope;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/util/JsonWriter$Scope;" "values" "()[Landroid/util/JsonWriter$Scope;" :ret :jarray :args
  ()
  :access (:public :static)
  (dex-check-cast "[Landroid/util/JsonWriter$Scope;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/util/JsonWriter$Scope;" "$VALUES" "[Landroid/util/JsonWriter$Scope;")
      "[Landroid/util/JsonWriter$Scope;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/util/JsonWriter$Scope;" "valueOf" "(Ljava/lang/String;)Landroid/util/JsonWriter$Scope;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/util/JsonWriter$Scope;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/util/JsonWriter$Scope;")
      name)))
(defjava "Landroid/util/JsonWriter$Scope;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/util/JsonWriter$Scope;" "EMPTY_ARRAY" "Landroid/util/JsonWriter$Scope;"
      (let
        ((%new-1 (dex-new-instance "Landroid/util/JsonWriter$Scope;")))
        (dex-invoke-direct %new-1 "Landroid/util/JsonWriter$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "EMPTY_ARRAY")
          0)
        %new-1))
    (dex-sput-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_ARRAY" "Landroid/util/JsonWriter$Scope;"
      (let
        ((%new-2 (dex-new-instance "Landroid/util/JsonWriter$Scope;")))
        (dex-invoke-direct %new-2 "Landroid/util/JsonWriter$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NONEMPTY_ARRAY")
          1)
        %new-2))
    (dex-sput-object "Landroid/util/JsonWriter$Scope;" "EMPTY_OBJECT" "Landroid/util/JsonWriter$Scope;"
      (let
        ((%new-3 (dex-new-instance "Landroid/util/JsonWriter$Scope;")))
        (dex-invoke-direct %new-3 "Landroid/util/JsonWriter$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "EMPTY_OBJECT")
          2)
        %new-3))
    (dex-sput-object "Landroid/util/JsonWriter$Scope;" "DANGLING_NAME" "Landroid/util/JsonWriter$Scope;"
      (let
        ((%new-4 (dex-new-instance "Landroid/util/JsonWriter$Scope;")))
        (dex-invoke-direct %new-4 "Landroid/util/JsonWriter$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "DANGLING_NAME")
          3)
        %new-4))
    (dex-sput-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_OBJECT" "Landroid/util/JsonWriter$Scope;"
      (let
        ((%new-5 (dex-new-instance "Landroid/util/JsonWriter$Scope;")))
        (dex-invoke-direct %new-5 "Landroid/util/JsonWriter$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NONEMPTY_OBJECT")
          4)
        %new-5))
    (dex-sput-object "Landroid/util/JsonWriter$Scope;" "EMPTY_DOCUMENT" "Landroid/util/JsonWriter$Scope;"
      (let
        ((%new-6 (dex-new-instance "Landroid/util/JsonWriter$Scope;")))
        (dex-invoke-direct %new-6 "Landroid/util/JsonWriter$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "EMPTY_DOCUMENT")
          5)
        %new-6))
    (dex-sput-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_DOCUMENT" "Landroid/util/JsonWriter$Scope;"
      (let
        ((%new-7 (dex-new-instance "Landroid/util/JsonWriter$Scope;")))
        (dex-invoke-direct %new-7 "Landroid/util/JsonWriter$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "NONEMPTY_DOCUMENT")
          6)
        %new-7))
    (dex-sput-object "Landroid/util/JsonWriter$Scope;" "CLOSED" "Landroid/util/JsonWriter$Scope;"
      (let
        ((%new-8 (dex-new-instance "Landroid/util/JsonWriter$Scope;")))
        (dex-invoke-direct %new-8 "Landroid/util/JsonWriter$Scope;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "CLOSED")
          7)
        %new-8))
    (let
      ((%values (dex-new-array "[Landroid/util/JsonWriter$Scope;" 8)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "EMPTY_ARRAY" "Landroid/util/JsonWriter$Scope;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_ARRAY" "Landroid/util/JsonWriter$Scope;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "EMPTY_OBJECT" "Landroid/util/JsonWriter$Scope;"))
      (dex-aput-object %values 3
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "DANGLING_NAME" "Landroid/util/JsonWriter$Scope;"))
      (dex-aput-object %values 4
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_OBJECT" "Landroid/util/JsonWriter$Scope;"))
      (dex-aput-object %values 5
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "EMPTY_DOCUMENT" "Landroid/util/JsonWriter$Scope;"))
      (dex-aput-object %values 6
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "NONEMPTY_DOCUMENT"
          "Landroid/util/JsonWriter$Scope;"))
      (dex-aput-object %values 7
        (dex-sget-object "Landroid/util/JsonWriter$Scope;" "CLOSED" "Landroid/util/JsonWriter$Scope;"))
      (dex-sput-object "Landroid/util/JsonWriter$Scope;" "$VALUES" "[Landroid/util/JsonWriter$Scope;" %values))))
(defjava-class "Landroid/util/Log;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/util/Log.java")
(defjava-field "Landroid/util/Log;" "VERBOSE" "I" :type :jint :access (:public :static :final) :value 2)
(defjava-field "Landroid/util/Log;" "DEBUG" "I" :type :jint :access (:public :static :final) :value 3)
(defjava-field "Landroid/util/Log;" "INFO" "I" :type :jint :access (:public :static :final) :value 4)
(defjava-field "Landroid/util/Log;" "WARN" "I" :type :jint :access (:public :static :final) :value 5)
(defjava-field "Landroid/util/Log;" "ERROR" "I" :type :jint :access (:public :static :final) :value 6)
(defjava-field "Landroid/util/Log;" "ASSERT" "I" :type :jint :access (:public :static :final) :value 7)
(defjava-field "Landroid/util/Log;" "LETTERS" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string "??VDIWEA"))
(defjava-field "Landroid/util/Log;" "LEVEL" "I" :type :jint :access (:private :static :final))
(defjava-field "Landroid/util/Log;" "LOGGABLE" "I" :type :jint :access (:private :static :final))
(defjava "Landroid/util/Log;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/util/Log;" "isLoggable" "(Ljava/lang/String;I)Z" :ret :jboolean :args
  ((tag :jstring) (level :jint))
  :access (:public :static)
  (block method (return-from method (b2i (dex-if-ge level (dex-sget "Landroid/util/Log;" "LOGGABLE" "I"))))))
(defjava "Landroid/util/Log;" "println" "(ILjava/lang/String;Ljava/lang/String;)I" :ret :jint :args
  ((priority :jint) (tag :jstring) (msg :jstring))
  :access (:public :static)
  (block method
    (when (dex-if-lt priority (dex-sget "Landroid/util/Log;" "LEVEL" "I")) (return-from method 0))
    (let
      ((line (let ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" (dex-invoke-virtual (dex-sget-object "Landroid/util/Log;" "LETTERS" "Ljava/lang/String;") "Ljava/lang/String;" "charAt" "(I)C" (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0 (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" priority 7)))) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "/")) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" tag) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string ": ")) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" msg) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
      (dex-invoke-virtual
        (dex-sget-object "Ljava/lang/System;" "err" "Ljava/io/PrintStream;")
        "Ljava/io/PrintStream;"
        "println"
        "(Ljava/lang/String;)V"
        line)
      (return-from method (dex-invoke-virtual line "Ljava/lang/String;" "length" "()I")))))
(defjava "Landroid/util/Log;" "log" "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I" :ret :jint
  :args ((priority :jint) (tag :jstring) (msg :jstring) (tr :jobject))
  :access (:private :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "println" "(ILjava/lang/String;Ljava/lang/String;)I" priority tag
        (if
          (dex-if-eqz tr)
          msg
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              msg)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;"
              10)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-invoke-static "Landroid/util/Log;" "getStackTraceString"
                "(Ljava/lang/Throwable;)Ljava/lang/String;"
                tr))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))))
(defjava "Landroid/util/Log;" "v" "(Ljava/lang/String;Ljava/lang/String;)I" :ret :jint :args
  ((tag :jstring) (msg :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "VERBOSE" "I")
        tag
        msg
        0))))
(defjava "Landroid/util/Log;" "v" "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I" :ret :jint
  :args ((tag :jstring) (msg :jstring) (tr :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "VERBOSE" "I")
        tag
        msg
        tr))))
(defjava "Landroid/util/Log;" "d" "(Ljava/lang/String;Ljava/lang/String;)I" :ret :jint :args
  ((tag :jstring) (msg :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "DEBUG" "I")
        tag
        msg
        0))))
(defjava "Landroid/util/Log;" "d" "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I" :ret :jint
  :args ((tag :jstring) (msg :jstring) (tr :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "DEBUG" "I")
        tag
        msg
        tr))))
(defjava "Landroid/util/Log;" "i" "(Ljava/lang/String;Ljava/lang/String;)I" :ret :jint :args
  ((tag :jstring) (msg :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "INFO" "I")
        tag
        msg
        0))))
(defjava "Landroid/util/Log;" "i" "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I" :ret :jint
  :args ((tag :jstring) (msg :jstring) (tr :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "INFO" "I")
        tag
        msg
        tr))))
(defjava "Landroid/util/Log;" "w" "(Ljava/lang/String;Ljava/lang/String;)I" :ret :jint :args
  ((tag :jstring) (msg :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "WARN" "I")
        tag
        msg
        0))))
(defjava "Landroid/util/Log;" "w" "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I" :ret :jint
  :args ((tag :jstring) (msg :jstring) (tr :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "WARN" "I")
        tag
        msg
        tr))))
(defjava "Landroid/util/Log;" "w" "(Ljava/lang/String;Ljava/lang/Throwable;)I" :ret :jint :args
  ((tag :jstring) (tr :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "WARN" "I")
        tag
        (dex-const-string "")
        tr))))
(defjava "Landroid/util/Log;" "e" "(Ljava/lang/String;Ljava/lang/String;)I" :ret :jint :args
  ((tag :jstring) (msg :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "ERROR" "I")
        tag
        msg
        0))))
(defjava "Landroid/util/Log;" "e" "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I" :ret :jint
  :args ((tag :jstring) (msg :jstring) (tr :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "ERROR" "I")
        tag
        msg
        tr))))
(defjava "Landroid/util/Log;" "wtf" "(Ljava/lang/String;Ljava/lang/String;)I" :ret :jint :args
  ((tag :jstring) (msg :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "ASSERT" "I")
        tag
        msg
        0))))
(defjava "Landroid/util/Log;" "wtf" "(Ljava/lang/String;Ljava/lang/Throwable;)I" :ret :jint :args
  ((tag :jstring) (tr :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "ASSERT" "I")
        tag
        (dex-invoke-static "Ljava/lang/String;" "valueOf" "(Ljava/lang/Object;)Ljava/lang/String;" tr)
        tr))))
(defjava "Landroid/util/Log;" "wtf" "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I" :ret :jint
  :args ((tag :jstring) (msg :jstring) (tr :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/Log;" "log"
        "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
        (dex-sget "Landroid/util/Log;" "ASSERT" "I")
        tag
        msg
        tr))))
(defjava "Landroid/util/Log;" "getStackTraceString" "(Ljava/lang/Throwable;)Ljava/lang/String;" :ret :jstring
  :args ((tr :jobject))
  :access (:public :static)
  (block method
    (when (dex-if-eqz tr) (return-from method (dex-const-string "")))
    (let
      ((sw (let ((%new-1 (dex-new-instance "Ljava/io/StringWriter;"))) (dex-invoke-direct %new-1 "Ljava/io/StringWriter;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual tr "Ljava/lang/Throwable;" "printStackTrace" "(Ljava/io/PrintWriter;)V"
        (let
          ((%new-2 (dex-new-instance "Ljava/io/PrintWriter;")))
          (dex-invoke-direct %new-2 "Ljava/io/PrintWriter;" "<init>" "(Ljava/io/Writer;)V" sw)
          %new-2))
      (return-from method (dex-invoke-virtual sw "Ljava/io/StringWriter;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/util/Log;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (let
      ((l (dex-invoke-static "Ljava/lang/System;" "getProperty" "(Ljava/lang/String;)Ljava/lang/String;" (dex-const-string "snx.android.log_level"))))
      (let
        ((level (dex-sget "Landroid/util/Log;" "DEBUG" "I")))
        (let
          ((loggable (dex-sget "Landroid/util/Log;" "INFO" "I")))
          (when
            (and
              (and (dex-if-nez l) (dex-if-eq (dex-invoke-virtual l "Ljava/lang/String;" "length" "()I") 1))
              (dex-if-ge
                (dex-invoke-virtual
                  (dex-sget-object "Landroid/util/Log;" "LETTERS" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "indexOf"
                  "(I)I"
                  (dex-invoke-virtual l "Ljava/lang/String;" "charAt" "(I)C" 0))
                (dex-sget "Landroid/util/Log;" "VERBOSE" "I")))
            (setq level
              (setq loggable
                (dex-invoke-virtual
                  (dex-sget-object "Landroid/util/Log;" "LETTERS" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "indexOf"
                  "(I)I"
                  (dex-invoke-virtual l "Ljava/lang/String;" "charAt" "(I)C" 0)))))
          (dex-sput "Landroid/util/Log;" "LEVEL" "I" level)
          (dex-sput "Landroid/util/Log;" "LOGGABLE" "I" loggable))))))
(defjava-class "Landroid/util/LongSparseArray;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public)
  :source "android/util/LongSparseArray.java")
(defjava-field "Landroid/util/LongSparseArray;" "keys" "[J" :type :jarray :access (:private))
(defjava-field "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;" :type :jarray :access
  (:private))
(defjava-field "Landroid/util/LongSparseArray;" "size" "I" :type :jint :access (:private))
(defjava "Landroid/util/LongSparseArray;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/LongSparseArray;" "keys" "[J" (dex-new-array "[J" 10))
    (dex-iput-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;"
      (dex-new-array "[Ljava/lang/Object;" 10))))
(defjava "Landroid/util/LongSparseArray;" "<init>" "(I)V" :ret :void :args
  ((capacity :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/LongSparseArray;" "keys" "[J" (dex-new-array "[J" 10))
    (dex-iput-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;"
      (dex-new-array "[Ljava/lang/Object;" 10))
    (dex-iput-object this "Landroid/util/LongSparseArray;" "keys" "[J"
      (dex-new-array "[J" (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" capacity 1)))
    (dex-iput-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;"
      (dex-new-array "[Ljava/lang/Object;"
        (dex-array-length (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J"))))))
(defjava "Landroid/util/LongSparseArray;" "get" "(J)Ljava/lang/Object;" :ret :jobject :args
  ((key :jlong))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/util/LongSparseArray;" "get" "(JLjava/lang/Object;)Ljava/lang/Object;"
        key
        0))))
(defjava "Landroid/util/LongSparseArray;" "get" "(JLjava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((key :jlong) (def :jobject))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([JIIJ)I" (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J") 0 (dex-iget this "Landroid/util/LongSparseArray;" "size" "I") key)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-aget-object
            (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;")
            i)
          def)))))
(defjava "Landroid/util/LongSparseArray;" "delete" "(J)V" :ret :void :args
  ((key :jlong))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([JIIJ)I" (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J") 0 (dex-iget this "Landroid/util/LongSparseArray;" "size" "I") key)))
      (when (dex-if-gez i) (dex-invoke-virtual this "Landroid/util/LongSparseArray;" "removeAt" "(I)V" i)))))
(defjava "Landroid/util/LongSparseArray;" "remove" "(J)V" :ret :void :args
  ((key :jlong))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/util/LongSparseArray;" "delete" "(J)V" key)))
(defjava "Landroid/util/LongSparseArray;" "removeAt" "(I)V" :ret :void :args
  ((index :jint))
  :access (:public)
  (block method
    (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
      (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J")
      (dex-add-int index 1)
      (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J")
      index
      (dex-sub-int (dex-sub-int (dex-iget this "Landroid/util/LongSparseArray;" "size" "I") index) 1))
    (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
      (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;")
      (dex-add-int index 1)
      (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;")
      index
      (dex-sub-int (dex-sub-int (dex-iget this "Landroid/util/LongSparseArray;" "size" "I") index) 1))
    (let*
      ((%array-1 (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;"))
        (%index-2
          (let*
            ((%old-3 (dex-iget this "Landroid/util/LongSparseArray;" "size" "I"))
              (%new-4 (dex-sub-int %old-3 1)))
            (dex-iput this "Landroid/util/LongSparseArray;" "size" "I" %new-4)
            %new-4)))
      (dex-aput-object %array-1 %index-2 0))))
(defjava "Landroid/util/LongSparseArray;" "put" "(JLjava/lang/Object;)V" :ret :void :args
  ((key :jlong) (value :jobject))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([JIIJ)I" (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J") 0 (dex-iget this "Landroid/util/LongSparseArray;" "size" "I") key)))
      (when
        (dex-if-gez i)
        (progn
          (let*
            ((%array-1 (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;"))
              (%index-2 i))
            (dex-aput-object %array-1 %index-2 value))
          (return-from method)))
      (setq i (dex-not-int i))
      (when
        (dex-if-eq
          (dex-iget this "Landroid/util/LongSparseArray;" "size" "I")
          (dex-array-length (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J")))
        (progn
          (dex-iput-object this "Landroid/util/LongSparseArray;" "keys" "[J"
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([JI)[J"
              (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J")
              (dex-mul-int (dex-iget this "Landroid/util/LongSparseArray;" "size" "I") 2)))
          (dex-iput-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;"
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([Ljava/lang/Object;I)[Ljava/lang/Object;"
              (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;")
              (dex-mul-int (dex-iget this "Landroid/util/LongSparseArray;" "size" "I") 2)))))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
        (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J")
        i
        (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J")
        (dex-add-int i 1)
        (dex-sub-int (dex-iget this "Landroid/util/LongSparseArray;" "size" "I") i))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
        (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;")
        i
        (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;")
        (dex-add-int i 1)
        (dex-sub-int (dex-iget this "Landroid/util/LongSparseArray;" "size" "I") i))
      (let*
        ((%array-3 (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J")) (%index-4 i))
        (dex-aput-wide %array-3 %index-4 key))
      (let*
        ((%array-5 (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;"))
          (%index-6 i))
        (dex-aput-object %array-5 %index-6 value))
      (dex-iput this "Landroid/util/LongSparseArray;" "size" "I"
        (dex-add-int (dex-iget this "Landroid/util/LongSparseArray;" "size" "I") 1)))))
(defjava "Landroid/util/LongSparseArray;" "size" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/LongSparseArray;" "size" "I"))))
(defjava "Landroid/util/LongSparseArray;" "keyAt" "(I)J" :ret :jlong :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget-wide (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J") index))))
(defjava "Landroid/util/LongSparseArray;" "valueAt" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget-object
        (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;")
        index))))
(defjava "Landroid/util/LongSparseArray;" "setValueAt" "(ILjava/lang/Object;)V" :ret :void :args
  ((index :jint) (value :jobject))
  :access (:public)
  (block method
    (let*
      ((%array-1 (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;"))
        (%index-2 index))
      (dex-aput-object %array-1 %index-2 value))))
(defjava "Landroid/util/LongSparseArray;" "indexOfValue" "(Ljava/lang/Object;)I" :ret :jint :args
  ((value :jobject))
  :access (:public)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-iget this "Landroid/util/LongSparseArray;" "size" "I"))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-eq
                (dex-aget-object
                  (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;")
                  i)
                value)
              (return-from method i)))
          (setq i (dex-add-int i 1)))))
    (return-from method -1)))
(defjava "Landroid/util/LongSparseArray;" "indexOfKey" "(J)I" :ret :jint :args
  ((key :jlong))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([JIIJ)I" (dex-iget-object this "Landroid/util/LongSparseArray;" "keys" "[J") 0 (dex-iget this "Landroid/util/LongSparseArray;" "size" "I") key)))
      (return-from method (if (dex-if-gez i) i -1)))))
(defjava "Landroid/util/LongSparseArray;" "clear" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-static "Ljava/util/Arrays;" "fill" "([Ljava/lang/Object;IILjava/lang/Object;)V"
      (dex-iget-object this "Landroid/util/LongSparseArray;" "values" "[Ljava/lang/Object;")
      0
      (dex-iget this "Landroid/util/LongSparseArray;" "size" "I")
      0)
    (dex-iput this "Landroid/util/LongSparseArray;" "size" "I" 0)))
(defjava "Landroid/util/LongSparseArray;" "append" "(JLjava/lang/Object;)V" :ret :void :args
  ((key :jlong) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/util/LongSparseArray;" "put" "(JLjava/lang/Object;)V" key value)))
(defjava-class "Landroid/util/LruCache;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/util/LruCache.java")
(defjava-field "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/util/LruCache;" "size" "I" :type :jint :access (:private))
(defjava-field "Landroid/util/LruCache;" "maxSize" "I" :type :jint :access (:private))
(defjava-field "Landroid/util/LruCache;" "putCount" "I" :type :jint :access (:private))
(defjava-field "Landroid/util/LruCache;" "createCount" "I" :type :jint :access (:private))
(defjava-field "Landroid/util/LruCache;" "evictionCount" "I" :type :jint :access (:private))
(defjava-field "Landroid/util/LruCache;" "hitCount" "I" :type :jint :access (:private))
(defjava-field "Landroid/util/LruCache;" "missCount" "I" :type :jint :access (:private))
(defjava "Landroid/util/LruCache;" "<init>" "(I)V" :ret :void :args
  ((max-size :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "(IFZ)V" 0
          (dex-const-float #x3F400000)
          1)
        %new-1))
    (when
      (dex-if-lez max-size)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "maxSize <= 0"))
          %new-2)))
    (dex-iput this "Landroid/util/LruCache;" "maxSize" "I" max-size)))
(defjava "Landroid/util/LruCache;" "resize" "(I)V" :ret :void :args
  ((max-size :jint))
  :access (:public)
  (block method
    (when
      (dex-if-lez max-size)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "maxSize <= 0"))
          %new-1)))
    (let
      ((%monitor-2 this))
      (dex-monitor-enter %monitor-2)
      (unwind-protect
        (dex-iput this "Landroid/util/LruCache;" "maxSize" "I" max-size)
        (dex-monitor-exit %monitor-2)))
    (dex-invoke-virtual this "Landroid/util/LruCache;" "trimToSize" "(I)V" max-size)))
(defjava "Landroid/util/LruCache;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((key :jobject))
  :access (:public :final)
  (block method
    (when
      (dex-if-eqz key)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "key == null"))
          %new-1)))
    (let
      ((map-value 0))
      (let
        ((%monitor-2 this))
        (dex-monitor-enter %monitor-2)
        (unwind-protect
          (progn
            (setq map-value
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;")
                "Ljava/util/LinkedHashMap;"
                "get"
                "(Ljava/lang/Object;)Ljava/lang/Object;"
                key))
            (when
              (dex-if-nez map-value)
              (progn
                (dex-iput this "Landroid/util/LruCache;" "hitCount" "I"
                  (dex-add-int (dex-iget this "Landroid/util/LruCache;" "hitCount" "I") 1))
                (return-from method map-value)))
            (dex-iput this "Landroid/util/LruCache;" "missCount" "I"
              (dex-add-int (dex-iget this "Landroid/util/LruCache;" "missCount" "I") 1)))
          (dex-monitor-exit %monitor-2)))
      (let
        ((created (dex-invoke-virtual this "Landroid/util/LruCache;" "create" "(Ljava/lang/Object;)Ljava/lang/Object;" key)))
        (when (dex-if-eqz created) (return-from method 0))
        (let
          ((%monitor-5 this))
          (dex-monitor-enter %monitor-5)
          (unwind-protect
            (progn
              (dex-iput this "Landroid/util/LruCache;" "createCount" "I"
                (dex-add-int (dex-iget this "Landroid/util/LruCache;" "createCount" "I") 1))
              (setq map-value
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;")
                  "Ljava/util/LinkedHashMap;"
                  "put"
                  "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                  key
                  created))
              (if
                (dex-if-nez map-value)
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;")
                  "Ljava/util/LinkedHashMap;"
                  "put"
                  "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                  key
                  map-value)
                (dex-iput this "Landroid/util/LruCache;" "size" "I"
                  (dex-add-int
                    (dex-iget this "Landroid/util/LruCache;" "size" "I")
                    (dex-invoke-direct this "Landroid/util/LruCache;" "safeSizeOf"
                      "(Ljava/lang/Object;Ljava/lang/Object;)I"
                      key
                      created)))))
            (dex-monitor-exit %monitor-5)))
        (when
          (dex-if-nez map-value)
          (progn
            (dex-invoke-virtual this "Landroid/util/LruCache;" "entryRemoved"
              "(ZLjava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;)V"
              0
              key
              created
              map-value)
            (return-from method map-value)))
        (dex-invoke-virtual this "Landroid/util/LruCache;" "trimToSize" "(I)V"
          (dex-iget this "Landroid/util/LruCache;" "maxSize" "I"))
        (return-from method created)))))
(defjava "Landroid/util/LruCache;" "put" "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;" :ret
  :jobject :args
  ((key :jobject) (value :jobject))
  :access (:public :final)
  (block method
    (when
      (or (dex-if-eqz key) (dex-if-eqz value))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "key == null || value == null"))
          %new-1)))
    (let
      ((previous 0))
      (let
        ((%monitor-2 this))
        (dex-monitor-enter %monitor-2)
        (unwind-protect
          (progn
            (dex-iput this "Landroid/util/LruCache;" "putCount" "I"
              (dex-add-int (dex-iget this "Landroid/util/LruCache;" "putCount" "I") 1))
            (dex-iput this "Landroid/util/LruCache;" "size" "I"
              (dex-add-int
                (dex-iget this "Landroid/util/LruCache;" "size" "I")
                (dex-invoke-direct this "Landroid/util/LruCache;" "safeSizeOf"
                  "(Ljava/lang/Object;Ljava/lang/Object;)I"
                  key
                  value)))
            (setq previous
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;")
                "Ljava/util/LinkedHashMap;"
                "put"
                "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                key
                value))
            (when
              (dex-if-nez previous)
              (dex-iput this "Landroid/util/LruCache;" "size" "I"
                (dex-sub-int
                  (dex-iget this "Landroid/util/LruCache;" "size" "I")
                  (dex-invoke-direct this "Landroid/util/LruCache;" "safeSizeOf"
                    "(Ljava/lang/Object;Ljava/lang/Object;)I"
                    key
                    previous)))))
          (dex-monitor-exit %monitor-2)))
      (when
        (dex-if-nez previous)
        (dex-invoke-virtual this "Landroid/util/LruCache;" "entryRemoved"
          "(ZLjava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;)V"
          0
          key
          previous
          value))
      (dex-invoke-virtual this "Landroid/util/LruCache;" "trimToSize" "(I)V"
        (dex-iget this "Landroid/util/LruCache;" "maxSize" "I"))
      (return-from method previous))))
(defjava "Landroid/util/LruCache;" "trimToSize" "(I)V" :ret :void :args
  ((max-size :jint))
  :access (:public)
  (block method
    (block break-1
      (loop
        (unless t (return-from break-1))
        (block continue-2
          (let
            ((key 0))
            (let
              ((value 0))
              (let
                ((%monitor-3 this))
                (dex-monitor-enter %monitor-3)
                (unwind-protect
                  (progn
                    (when
                      (or
                        (dex-if-ltz (dex-iget this "Landroid/util/LruCache;" "size" "I"))
                        (and
                          (dex-if-nez
                            (dex-invoke-virtual
                              (dex-iget-object this "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;")
                              "Ljava/util/LinkedHashMap;"
                              "isEmpty"
                              "()Z"))
                          (dex-if-nez (dex-iget this "Landroid/util/LruCache;" "size" "I"))))
                      (dex-throw
                        (let
                          ((%new-5 (dex-new-instance "Ljava/lang/IllegalStateException;")))
                          (dex-invoke-direct %new-5 "Ljava/lang/IllegalStateException;" "<init>"
                            "(Ljava/lang/String;)V"
                            (let
                              ((%builder-4 (dex-new-instance "Ljava/lang/StringBuilder;")))
                              (dex-invoke-direct %builder-4 "Ljava/lang/StringBuilder;" "<init>" "()V")
                              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                (dex-invoke-virtual
                                  (dex-invoke-virtual this "Landroid/util/LruCache;" "getClass"
                                    "()Ljava/lang/Class;")
                                  "Ljava/lang/Class;"
                                  "getName"
                                  "()Ljava/lang/String;"))
                              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                (dex-const-string ".sizeOf() is reporting inconsistent results!"))
                              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "toString"
                                "()Ljava/lang/String;")))
                          %new-5)))
                    (when
                      (or
                        (dex-if-le (dex-iget this "Landroid/util/LruCache;" "size" "I") max-size)
                        (dex-if-nez
                          (dex-invoke-virtual
                            (dex-iget-object this "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;")
                            "Ljava/util/LinkedHashMap;"
                            "isEmpty"
                            "()Z")))
                      (return-from break-1))
                    (let
                      ((eldest (dex-check-cast "Ljava/util/Map$Entry;" (dex-invoke-interface (dex-invoke-interface (dex-invoke-virtual (dex-iget-object this "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;") "Ljava/util/LinkedHashMap;" "entrySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;") "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))))
                      (setq key
                        (dex-invoke-interface eldest "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;"))
                      (setq value
                        (dex-invoke-interface eldest "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;"))
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;")
                        "Ljava/util/LinkedHashMap;"
                        "remove"
                        "(Ljava/lang/Object;)Ljava/lang/Object;"
                        key)
                      (dex-iput this "Landroid/util/LruCache;" "size" "I"
                        (dex-sub-int
                          (dex-iget this "Landroid/util/LruCache;" "size" "I")
                          (dex-invoke-direct this "Landroid/util/LruCache;" "safeSizeOf"
                            "(Ljava/lang/Object;Ljava/lang/Object;)I"
                            key
                            value)))
                      (dex-iput this "Landroid/util/LruCache;" "evictionCount" "I"
                        (dex-add-int (dex-iget this "Landroid/util/LruCache;" "evictionCount" "I") 1))))
                  (dex-monitor-exit %monitor-3)))
              (dex-invoke-virtual this "Landroid/util/LruCache;" "entryRemoved"
                "(ZLjava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;)V"
                1
                key
                value
                0))))))))
(defjava "Landroid/util/LruCache;" "remove" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((key :jobject))
  :access (:public :final)
  (block method
    (when
      (dex-if-eqz key)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "key == null"))
          %new-1)))
    (let
      ((previous 0))
      (let
        ((%monitor-2 this))
        (dex-monitor-enter %monitor-2)
        (unwind-protect
          (progn
            (setq previous
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;")
                "Ljava/util/LinkedHashMap;"
                "remove"
                "(Ljava/lang/Object;)Ljava/lang/Object;"
                key))
            (when
              (dex-if-nez previous)
              (dex-iput this "Landroid/util/LruCache;" "size" "I"
                (dex-sub-int
                  (dex-iget this "Landroid/util/LruCache;" "size" "I")
                  (dex-invoke-direct this "Landroid/util/LruCache;" "safeSizeOf"
                    "(Ljava/lang/Object;Ljava/lang/Object;)I"
                    key
                    previous)))))
          (dex-monitor-exit %monitor-2)))
      (when
        (dex-if-nez previous)
        (dex-invoke-virtual this "Landroid/util/LruCache;" "entryRemoved"
          "(ZLjava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;)V"
          0
          key
          previous
          0))
      (return-from method previous))))
(defjava "Landroid/util/LruCache;" "entryRemoved" "(ZLjava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;)V"
  :ret :void
  :args ((evicted :jboolean) (key :jobject) (old-value :jobject) (new-value :jobject))
  :access (:protected)
  (block method))
(defjava "Landroid/util/LruCache;" "create" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((key :jobject))
  :access (:protected)
  (block method (return-from method 0)))
(defjava "Landroid/util/LruCache;" "safeSizeOf" "(Ljava/lang/Object;Ljava/lang/Object;)I" :ret :jint :args
  ((key :jobject) (value :jobject))
  :access (:private)
  (block method
    (let
      ((result (dex-invoke-virtual this "Landroid/util/LruCache;" "sizeOf" "(Ljava/lang/Object;Ljava/lang/Object;)I" key value)))
      (when
        (dex-if-ltz result)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Negative size: "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  key)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "="))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  value)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method result))))
(defjava "Landroid/util/LruCache;" "sizeOf" "(Ljava/lang/Object;Ljava/lang/Object;)I" :ret :jint :args
  ((key :jobject) (value :jobject))
  :access (:protected)
  (block method (return-from method 1)))
(defjava "Landroid/util/LruCache;" "evictAll" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method (dex-invoke-virtual this "Landroid/util/LruCache;" "trimToSize" "(I)V" -1)))
(defjava "Landroid/util/LruCache;" "size" "()I" :ret :jint :args
  ()
  :access (:public :final :synchronized)
  (block method (return-from method (dex-iget this "Landroid/util/LruCache;" "size" "I"))))
(defjava "Landroid/util/LruCache;" "maxSize" "()I" :ret :jint :args
  ()
  :access (:public :final :synchronized)
  (block method (return-from method (dex-iget this "Landroid/util/LruCache;" "maxSize" "I"))))
(defjava "Landroid/util/LruCache;" "hitCount" "()I" :ret :jint :args
  ()
  :access (:public :final :synchronized)
  (block method (return-from method (dex-iget this "Landroid/util/LruCache;" "hitCount" "I"))))
(defjava "Landroid/util/LruCache;" "missCount" "()I" :ret :jint :args
  ()
  :access (:public :final :synchronized)
  (block method (return-from method (dex-iget this "Landroid/util/LruCache;" "missCount" "I"))))
(defjava "Landroid/util/LruCache;" "createCount" "()I" :ret :jint :args
  ()
  :access (:public :final :synchronized)
  (block method (return-from method (dex-iget this "Landroid/util/LruCache;" "createCount" "I"))))
(defjava "Landroid/util/LruCache;" "putCount" "()I" :ret :jint :args
  ()
  :access (:public :final :synchronized)
  (block method (return-from method (dex-iget this "Landroid/util/LruCache;" "putCount" "I"))))
(defjava "Landroid/util/LruCache;" "evictionCount" "()I" :ret :jint :args
  ()
  :access (:public :final :synchronized)
  (block method (return-from method (dex-iget this "Landroid/util/LruCache;" "evictionCount" "I"))))
(defjava "Landroid/util/LruCache;" "snapshot" "()Ljava/util/Map;" :ret :jobject :args
  ()
  :access (:public :final :synchronized)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "(Ljava/util/Map;)V"
          (dex-iget-object this "Landroid/util/LruCache;" "map" "Ljava/util/LinkedHashMap;"))
        %new-1))))
(defjava "Landroid/util/LruCache;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :final :synchronized)
  (block method
    (let
      ((accesses (dex-add-int (dex-iget this "Landroid/util/LruCache;" "hitCount" "I") (dex-iget this "Landroid/util/LruCache;" "missCount" "I"))))
      (let
        ((hit-percent (if (dex-if-nez accesses) (dex-div-int (dex-mul-int 100 (dex-iget this "Landroid/util/LruCache;" "hitCount" "I")) accesses) 0)))
        (return-from method
          (dex-invoke-static "Ljava/lang/String;" "format"
            "(Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
            (dex-const-string "LruCache[maxSize=%d,hits=%d,misses=%d,hitRate=%d%%]")
            (let
              ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 4)))
              (dex-aput-object %varargs-1 0
                (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
                  (dex-iget this "Landroid/util/LruCache;" "maxSize" "I")))
              (dex-aput-object %varargs-1 1
                (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
                  (dex-iget this "Landroid/util/LruCache;" "hitCount" "I")))
              (dex-aput-object %varargs-1 2
                (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
                  (dex-iget this "Landroid/util/LruCache;" "missCount" "I")))
              (dex-aput-object %varargs-1 3
                (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" hit-percent))
              %varargs-1)))))))
(defjava-class "Landroid/util/MalformedJsonException;" :super "Ljava/io/IOException;" :access
  (:public :final)
  :source "android/util/MalformedJsonException.java")
(defjava "Landroid/util/MalformedJsonException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava-class "Landroid/util/Pair;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/util/Pair.java")
(defjava-field "Landroid/util/Pair;" "first" "Ljava/lang/Object;" :type :jobject :access (:public :final))
(defjava-field "Landroid/util/Pair;" "second" "Ljava/lang/Object;" :type :jobject :access (:public :final))
(defjava "Landroid/util/Pair;" "<init>" "(Ljava/lang/Object;Ljava/lang/Object;)V" :ret :void :args
  ((first :jobject) (second :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/Pair;" "first" "Ljava/lang/Object;" first)
    (dex-iput-object this "Landroid/util/Pair;" "second" "Ljava/lang/Object;" second)))
(defjava "Landroid/util/Pair;" "create" "(Ljava/lang/Object;Ljava/lang/Object;)Landroid/util/Pair;" :ret
  :jobject :args
  ((a :jobject) (b :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/util/Pair;")))
        (dex-invoke-direct %new-1 "Landroid/util/Pair;" "<init>" "(Ljava/lang/Object;Ljava/lang/Object;)V" a b)
        %new-1))))
(defjava "Landroid/util/Pair;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((p 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (let
                ((%object-1 o))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/util/Pair;"))
                  (progn (setq p (dex-check-cast "Landroid/util/Pair;" %object-1)) t)))
              (dex-if-nez
                (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                  (dex-iget-object p "Landroid/util/Pair;" "first" "Ljava/lang/Object;")
                  (dex-iget-object this "Landroid/util/Pair;" "first" "Ljava/lang/Object;"))))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                (dex-iget-object p "Landroid/util/Pair;" "second" "Ljava/lang/Object;")
                (dex-iget-object this "Landroid/util/Pair;" "second" "Ljava/lang/Object;")))))))))
(defjava "Landroid/util/Pair;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-xor-int
        (dex-invoke-static "Ljava/util/Objects;" "hashCode" "(Ljava/lang/Object;)I"
          (dex-iget-object this "Landroid/util/Pair;" "first" "Ljava/lang/Object;"))
        (dex-invoke-static "Ljava/util/Objects;" "hashCode" "(Ljava/lang/Object;)I"
          (dex-iget-object this "Landroid/util/Pair;" "second" "Ljava/lang/Object;"))))))
(defjava "Landroid/util/Pair;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "Pair{"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/util/Pair;" "first" "Ljava/lang/Object;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/util/Pair;" "second" "Ljava/lang/Object;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/util/Patterns;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/util/Patterns.java")
(defjava-field "Landroid/util/Patterns;" "OCTET" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string "(?:25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])"))
(defjava-field "Landroid/util/Patterns;" "IPV4" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string
           "(?:25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])(?:\\.(?:25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])){3}"))
(defjava-field "Landroid/util/Patterns;" "LABEL" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string "[\\p{L}\\p{N}](?:[\\p{L}\\p{N}\\-]{0,61}[\\p{L}\\p{N}])?"))
(defjava-field "Landroid/util/Patterns;" "HOST" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string "(?:[\\p{L}\\p{N}](?:[\\p{L}\\p{N}\\-]{0,61}[\\p{L}\\p{N}])?\\.)+[\\p{L}]{2,63}"))
(defjava-field "Landroid/util/Patterns;" "IP_ADDRESS" "Ljava/util/regex/Pattern;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/util/Patterns;" "DOMAIN_NAME" "Ljava/util/regex/Pattern;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/util/Patterns;" "EMAIL_ADDRESS" "Ljava/util/regex/Pattern;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/util/Patterns;" "WEB_URL" "Ljava/util/regex/Pattern;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/util/Patterns;" "PHONE" "Ljava/util/regex/Pattern;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/util/Patterns;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/util/Patterns;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/util/Patterns;" "IP_ADDRESS" "Ljava/util/regex/Pattern;"
      (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;)Ljava/util/regex/Pattern;"
        (dex-sget-object "Landroid/util/Patterns;" "IPV4" "Ljava/lang/String;")))
    (dex-sput-object "Landroid/util/Patterns;" "DOMAIN_NAME" "Ljava/util/regex/Pattern;"
      (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;)Ljava/util/regex/Pattern;"
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "(?:"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-sget-object "Landroid/util/Patterns;" "HOST" "Ljava/lang/String;"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "|"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-sget-object "Landroid/util/Patterns;" "IPV4" "Ljava/lang/String;"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string ")"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
    (dex-sput-object "Landroid/util/Patterns;" "EMAIL_ADDRESS" "Ljava/util/regex/Pattern;"
      (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;)Ljava/util/regex/Pattern;"
        (dex-const-string
          "[A-Za-z0-9+._%\\-]{1,256}@[A-Za-z0-9][A-Za-z0-9\\-]{0,64}(?:\\.[A-Za-z0-9][A-Za-z0-9\\-]{0,25})+")))
    (dex-sput-object "Landroid/util/Patterns;" "WEB_URL" "Ljava/util/regex/Pattern;"
      (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;)Ljava/util/regex/Pattern;"
        (let
          ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "(?:(?i:https?|rtsp|ftp)://(?:[^\\s@/]{1,64}@)?)?(?:"))
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-sget-object "Landroid/util/Patterns;" "HOST" "Ljava/lang/String;"))
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "|"))
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-sget-object "Landroid/util/Patterns;" "IPV4" "Ljava/lang/String;"))
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string ")(?::\\d{1,5})?(?:[/?#][^\\s]*)?(?=\\b|$|\\s)"))
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
    (dex-sput-object "Landroid/util/Patterns;" "PHONE" "Ljava/util/regex/Pattern;"
      (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;)Ljava/util/regex/Pattern;"
        (dex-const-string "(?:\\+[0-9]+[\\- .]*)?(?:\\([0-9]+\\)[\\- .]*)?[0-9][0-9\\- .]{3,}[0-9]")))))
(defjava-class "Landroid/util/Printer;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/util/Printer.java")
(defjava "Landroid/util/Printer;" "println" "(Ljava/lang/String;)V" :ret :void :args
  ((x :jstring))
  :access (:public :abstract))
(defjava-class "Landroid/util/Property;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/util/Property.java")
(defjava-field "Landroid/util/Property;" "name" "Ljava/lang/String;" :type :jstring :access (:private :final))
(defjava-field "Landroid/util/Property;" "type" "Ljava/lang/Class;" :type :jclass :access (:private :final))
(defjava "Landroid/util/Property;" "<init>" "(Ljava/lang/Class;Ljava/lang/String;)V" :ret :void :args
  ((type :jclass) (name :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/Property;" "name" "Ljava/lang/String;" name)
    (dex-iput-object this "Landroid/util/Property;" "type" "Ljava/lang/Class;" type)))
(defjava "Landroid/util/Property;" "isReadOnly" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/util/Property;" "set" "(Ljava/lang/Object;Ljava/lang/Object;)V" :ret :void :args
  ((object :jobject) (value :jobject))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "Property "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-iget-object this "Landroid/util/Property;" "name" "Ljava/lang/String;"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " is read-only"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/util/Property;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((object :jobject))
  :access (:public :abstract))
(defjava "Landroid/util/Property;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/util/Property;" "name" "Ljava/lang/String;"))))
(defjava "Landroid/util/Property;" "getType" "()Ljava/lang/Class;" :ret :jclass :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/util/Property;" "type" "Ljava/lang/Class;"))))
(defjava "Landroid/util/Property;" "of"
  "(Ljava/lang/Class;Ljava/lang/Class;Ljava/lang/String;)Landroid/util/Property;"
  :ret :jobject
  :args ((host-type :jclass) (value-type :jclass) (name :jstring))
  :access (:public :static)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "snx: Property.of"))
        %new-1))))
(defjava-class "Landroid/util/Range;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/util/Range.java")
(defjava-field "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;" :type :jobject :access
  (:private :final))
(defjava "Landroid/util/Range;" "<init>" "(Ljava/lang/Comparable;Ljava/lang/Comparable;)V" :ret :void :args
  ((lower :jobject) (upper :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;"
      (dex-check-cast "Ljava/lang/Comparable;"
        (dex-invoke-static "Ljava/util/Objects;" "requireNonNull"
          "(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;"
          lower
          (dex-const-string "lower must not be null"))))
    (dex-iput-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;"
      (dex-check-cast "Ljava/lang/Comparable;"
        (dex-invoke-static "Ljava/util/Objects;" "requireNonNull"
          "(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;"
          upper
          (dex-const-string "upper must not be null"))))
    (when
      (dex-if-gtz
        (dex-invoke-interface lower "Ljava/lang/Comparable;" "compareTo" "(Ljava/lang/Object;)I" upper))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "lower must be less than or equal to upper"))
          %new-1)))))
(defjava "Landroid/util/Range;" "create" "(Ljava/lang/Comparable;Ljava/lang/Comparable;)Landroid/util/Range;"
  :ret :jobject
  :args ((lower :jobject) (upper :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/util/Range;")))
        (dex-invoke-direct %new-1 "Landroid/util/Range;" "<init>"
          "(Ljava/lang/Comparable;Ljava/lang/Comparable;)V"
          lower
          upper)
        %new-1))))
(defjava "Landroid/util/Range;" "getLower" "()Ljava/lang/Comparable;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;"))))
(defjava "Landroid/util/Range;" "getUpper" "()Ljava/lang/Comparable;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;"))))
(defjava "Landroid/util/Range;" "contains" "(Ljava/lang/Comparable;)Z" :ret :jboolean :args
  ((value :jobject))
  :access (:public)
  (block method
    (dex-check-cast "Ljava/lang/Comparable;"
      (dex-invoke-static "Ljava/util/Objects;" "requireNonNull"
        "(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;"
        value
        (dex-const-string "value must not be null")))
    (return-from method
      (b2i
        (and
          (dex-if-gez
            (dex-invoke-interface value "Ljava/lang/Comparable;" "compareTo" "(Ljava/lang/Object;)I"
              (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;")))
          (dex-if-lez
            (dex-invoke-interface value "Ljava/lang/Comparable;" "compareTo" "(Ljava/lang/Object;)I"
              (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;"))))))))
(defjava "Landroid/util/Range;" "contains" "(Landroid/util/Range;)Z" :ret :jboolean :args
  ((range :jobject))
  :access (:public)
  (block method
    (dex-check-cast "Landroid/util/Range;"
      (dex-invoke-static "Ljava/util/Objects;" "requireNonNull"
        "(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;"
        range
        (dex-const-string "value must not be null")))
    (return-from method
      (b2i
        (and
          (dex-if-gez
            (dex-invoke-interface
              (dex-iget-object range "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;")
              "Ljava/lang/Comparable;"
              "compareTo"
              "(Ljava/lang/Object;)I"
              (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;")))
          (dex-if-lez
            (dex-invoke-interface
              (dex-iget-object range "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;")
              "Ljava/lang/Comparable;"
              "compareTo"
              "(Ljava/lang/Object;)I"
              (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;"))))))))
(defjava "Landroid/util/Range;" "clamp" "(Ljava/lang/Comparable;)Ljava/lang/Comparable;" :ret :jobject :args
  ((value :jobject))
  :access (:public)
  (block method
    (dex-check-cast "Ljava/lang/Comparable;"
      (dex-invoke-static "Ljava/util/Objects;" "requireNonNull"
        "(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;"
        value
        (dex-const-string "value must not be null")))
    (when
      (dex-if-ltz
        (dex-invoke-interface value "Ljava/lang/Comparable;" "compareTo" "(Ljava/lang/Object;)I"
          (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;")))
      (return-from method (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;")))
    (when
      (dex-if-gtz
        (dex-invoke-interface value "Ljava/lang/Comparable;" "compareTo" "(Ljava/lang/Object;)I"
          (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;")))
      (return-from method (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;")))
    (return-from method value)))
(defjava "Landroid/util/Range;" "intersect" "(Landroid/util/Range;)Landroid/util/Range;" :ret :jobject :args
  ((range :jobject))
  :access (:public)
  (block method
    (dex-check-cast "Landroid/util/Range;"
      (dex-invoke-static "Ljava/util/Objects;" "requireNonNull"
        "(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;"
        range
        (dex-const-string "range must not be null")))
    (let
      ((cmp-lower (dex-invoke-interface (dex-iget-object range "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;") "Ljava/lang/Comparable;" "compareTo" "(Ljava/lang/Object;)I" (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;"))))
      (let
        ((cmp-upper (dex-invoke-interface (dex-iget-object range "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;") "Ljava/lang/Comparable;" "compareTo" "(Ljava/lang/Object;)I" (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;"))))
        (when (and (dex-if-lez cmp-lower) (dex-if-gez cmp-upper)) (return-from method this))
        (when (and (dex-if-gez cmp-lower) (dex-if-lez cmp-upper)) (return-from method range))
        (return-from method
          (dex-invoke-static "Landroid/util/Range;" "create"
            "(Ljava/lang/Comparable;Ljava/lang/Comparable;)Landroid/util/Range;"
            (if
              (dex-if-lez cmp-lower)
              (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;")
              (dex-iget-object range "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;"))
            (if
              (dex-if-gez cmp-upper)
              (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;")
              (dex-iget-object range "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;"))))))))
(defjava "Landroid/util/Range;" "intersect"
  "(Ljava/lang/Comparable;Ljava/lang/Comparable;)Landroid/util/Range;"
  :ret :jobject
  :args ((lower :jobject) (upper :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/util/Range;" "intersect" "(Landroid/util/Range;)Landroid/util/Range;"
        (dex-invoke-static "Landroid/util/Range;" "create"
          "(Ljava/lang/Comparable;Ljava/lang/Comparable;)Landroid/util/Range;"
          lower
          upper)))))
(defjava "Landroid/util/Range;" "extend" "(Landroid/util/Range;)Landroid/util/Range;" :ret :jobject :args
  ((range :jobject))
  :access (:public)
  (block method
    (dex-check-cast "Landroid/util/Range;"
      (dex-invoke-static "Ljava/util/Objects;" "requireNonNull"
        "(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;"
        range
        (dex-const-string "range must not be null")))
    (let
      ((cmp-lower (dex-invoke-interface (dex-iget-object range "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;") "Ljava/lang/Comparable;" "compareTo" "(Ljava/lang/Object;)I" (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;"))))
      (let
        ((cmp-upper (dex-invoke-interface (dex-iget-object range "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;") "Ljava/lang/Comparable;" "compareTo" "(Ljava/lang/Object;)I" (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;"))))
        (when (and (dex-if-lez cmp-lower) (dex-if-gez cmp-upper)) (return-from method range))
        (when (and (dex-if-gez cmp-lower) (dex-if-lez cmp-upper)) (return-from method this))
        (return-from method
          (dex-invoke-static "Landroid/util/Range;" "create"
            "(Ljava/lang/Comparable;Ljava/lang/Comparable;)Landroid/util/Range;"
            (if
              (dex-if-gez cmp-lower)
              (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;")
              (dex-iget-object range "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;"))
            (if
              (dex-if-lez cmp-upper)
              (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;")
              (dex-iget-object range "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;"))))))))
(defjava "Landroid/util/Range;" "extend" "(Ljava/lang/Comparable;Ljava/lang/Comparable;)Landroid/util/Range;"
  :ret :jobject
  :args ((lower :jobject) (upper :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/util/Range;" "extend" "(Landroid/util/Range;)Landroid/util/Range;"
        (dex-invoke-static "Landroid/util/Range;" "create"
          "(Ljava/lang/Comparable;Ljava/lang/Comparable;)Landroid/util/Range;"
          lower
          upper)))))
(defjava "Landroid/util/Range;" "extend" "(Ljava/lang/Comparable;)Landroid/util/Range;" :ret :jobject :args
  ((value :jobject))
  :access (:public)
  (block method
    (dex-check-cast "Ljava/lang/Comparable;"
      (dex-invoke-static "Ljava/util/Objects;" "requireNonNull"
        "(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;"
        value
        (dex-const-string "value must not be null")))
    (return-from method
      (dex-invoke-virtual this "Landroid/util/Range;" "extend" "(Landroid/util/Range;)Landroid/util/Range;"
        (dex-invoke-static "Landroid/util/Range;" "create"
          "(Ljava/lang/Comparable;Ljava/lang/Comparable;)Landroid/util/Range;"
          value
          value)))))
(defjava "Landroid/util/Range;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/util/Range;"))
                  (progn (setq r (dex-check-cast "Landroid/util/Range;" %object-1)) t)))
              (dex-if-nez
                (dex-invoke-interface
                  (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;")
                  "Ljava/lang/Comparable;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  (dex-iget-object r "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;"))))
            (dex-if-nez
              (dex-invoke-interface
                (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;")
                "Ljava/lang/Comparable;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object r "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;")))))))))
(defjava "Landroid/util/Range;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Objects;" "hash" "([Ljava/lang/Object;)I"
        (let
          ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 2)))
          (dex-aput-object %varargs-1 0
            (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;"))
          (dex-aput-object %varargs-1 1
            (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;"))
          %varargs-1)))))
(defjava "Landroid/util/Range;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "["))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/util/Range;" "lower" "Ljava/lang/Comparable;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/util/Range;" "upper" "Ljava/lang/Comparable;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "]"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/util/Rational;" :super "Ljava/lang/Number;" :interfaces
  ("Ljava/lang/Comparable;")
  :access (:public :final)
  :source "android/util/Rational.java")
(defjava-field "Landroid/util/Rational;" "numerator" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/util/Rational;" "denominator" "I" :type :jint :access (:private :final))
(defjava "Landroid/util/Rational;" "<init>" "(II)V" :ret :void :args
  ((numerator :jint) (denominator :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Number;" "<init>" "()V")
    (dex-iput this "Landroid/util/Rational;" "numerator" "I" numerator)
    (dex-iput this "Landroid/util/Rational;" "denominator" "I" denominator)))
(defjava "Landroid/util/Rational;" "getNumerator" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/Rational;" "numerator" "I"))))
(defjava "Landroid/util/Rational;" "getDenominator" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/Rational;" "denominator" "I"))))
(defjava "Landroid/util/Rational;" "doubleValue" "()D" :ret :jdouble :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-div-double
        (dex-int-to-double (dex-iget this "Landroid/util/Rational;" "numerator" "I"))
        (dex-int-to-double (dex-iget this "Landroid/util/Rational;" "denominator" "I"))))))
(defjava "Landroid/util/Rational;" "floatValue" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-div-float
        (dex-int-to-float (dex-iget this "Landroid/util/Rational;" "numerator" "I"))
        (dex-int-to-float (dex-iget this "Landroid/util/Rational;" "denominator" "I"))))))
(defjava "Landroid/util/Rational;" "intValue" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget this "Landroid/util/Rational;" "denominator" "I"))
        0
        (dex-div-int
          (dex-iget this "Landroid/util/Rational;" "numerator" "I")
          (dex-iget this "Landroid/util/Rational;" "denominator" "I"))))))
(defjava "Landroid/util/Rational;" "longValue" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-int-to-long (dex-invoke-virtual this "Landroid/util/Rational;" "intValue" "()I")))))
(defjava "Landroid/util/Rational;" "compareTo" "(Landroid/util/Rational;)I" :ret :jint :args
  ((o :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Double;" "compare" "(DD)I"
        (dex-invoke-virtual this "Landroid/util/Rational;" "doubleValue" "()D")
        (dex-invoke-virtual o "Landroid/util/Rational;" "doubleValue" "()D")))))
(defjava-class "Landroid/util/Size;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/util/Size.java")
(defjava-field "Landroid/util/Size;" "width" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/util/Size;" "height" "I" :type :jint :access (:private :final))
(defjava "Landroid/util/Size;" "<init>" "(II)V" :ret :void :args
  ((width :jint) (height :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/util/Size;" "width" "I" width)
    (dex-iput this "Landroid/util/Size;" "height" "I" height)))
(defjava "Landroid/util/Size;" "getWidth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/Size;" "width" "I"))))
(defjava "Landroid/util/Size;" "getHeight" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/Size;" "height" "I"))))
(defjava "Landroid/util/Size;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((s 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (let
                ((%object-1 o))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/util/Size;"))
                  (progn (setq s (dex-check-cast "Landroid/util/Size;" %object-1)) t)))
              (dex-if-eq
                (dex-iget s "Landroid/util/Size;" "width" "I")
                (dex-iget this "Landroid/util/Size;" "width" "I")))
            (dex-if-eq
              (dex-iget s "Landroid/util/Size;" "height" "I")
              (dex-iget this "Landroid/util/Size;" "height" "I"))))))))
(defjava "Landroid/util/Size;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-xor-int
        (dex-iget this "Landroid/util/Size;" "height" "I")
        (dex-or-int
          (dex-shl-int (dex-iget this "Landroid/util/Size;" "width" "I") 16)
          (dex-ushr-int (dex-iget this "Landroid/util/Size;" "width" "I") 16))))))
(defjava "Landroid/util/Size;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/util/Size;" "width" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "x"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/util/Size;" "height" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/util/Size;" "parseSize" "(Ljava/lang/String;)Landroid/util/Size;" :ret :jobject :args
  ((s :jstring))
  :access (:public :static)
  (block method
    (let
      ((x (if (dex-if-gez (dex-invoke-virtual s "Ljava/lang/String;" "indexOf" "(I)I" 120)) (dex-invoke-virtual s "Ljava/lang/String;" "indexOf" "(I)I" 120) (dex-invoke-virtual s "Ljava/lang/String;" "indexOf" "(I)I" 42))))
      (when
        (dex-if-ltz x)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/NumberFormatException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/NumberFormatException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Invalid Size: \""))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  s)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "\""))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (let
          ((%new-3 (dex-new-instance "Landroid/util/Size;")))
          (dex-invoke-direct %new-3 "Landroid/util/Size;" "<init>" "(II)V"
            (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I"
              (dex-invoke-virtual s "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 x))
            (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I"
              (dex-invoke-virtual s "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                (dex-add-int x 1))))
          %new-3)))))
(defjava-class "Landroid/util/SizeF;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/util/SizeF.java")
(defjava-field "Landroid/util/SizeF;" "width" "F" :type :jfloat :access (:private :final))
(defjava-field "Landroid/util/SizeF;" "height" "F" :type :jfloat :access (:private :final))
(defjava "Landroid/util/SizeF;" "<init>" "(FF)V" :ret :void :args
  ((width :jfloat) (height :jfloat))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/util/SizeF;" "width" "F" width)
    (dex-iput this "Landroid/util/SizeF;" "height" "F" height)))
(defjava "Landroid/util/SizeF;" "getWidth" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/SizeF;" "width" "F"))))
(defjava "Landroid/util/SizeF;" "getHeight" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/SizeF;" "height" "F"))))
(defjava "Landroid/util/SizeF;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((s 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (let
                ((%object-1 o))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/util/SizeF;"))
                  (progn (setq s (dex-check-cast "Landroid/util/SizeF;" %object-1)) t)))
              (dex-if-eqz
                (dex-cmpl-float
                  (dex-iget s "Landroid/util/SizeF;" "width" "F")
                  (dex-iget this "Landroid/util/SizeF;" "width" "F"))))
            (dex-if-eqz
              (dex-cmpl-float
                (dex-iget s "Landroid/util/SizeF;" "height" "F")
                (dex-iget this "Landroid/util/SizeF;" "height" "F")))))))))
(defjava "Landroid/util/SizeF;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-xor-int
        (dex-invoke-static "Ljava/lang/Float;" "floatToIntBits" "(F)I"
          (dex-iget this "Landroid/util/SizeF;" "width" "F"))
        (dex-invoke-static "Ljava/lang/Float;" "floatToIntBits" "(F)I"
          (dex-iget this "Landroid/util/SizeF;" "height" "F"))))))
(defjava "Landroid/util/SizeF;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(F)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/util/SizeF;" "width" "F"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "x"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(F)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/util/SizeF;" "height" "F"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/util/SparseArray;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public)
  :source "android/util/SparseArray.java")
(defjava-field "Landroid/util/SparseArray;" "keys" "[I" :type :jarray)
(defjava-field "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;" :type :jarray)
(defjava-field "Landroid/util/SparseArray;" "size" "I" :type :jint)
(defjava "Landroid/util/SparseArray;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/util/SparseArray;" "<init>" "(I)V" 10)))
(defjava "Landroid/util/SparseArray;" "<init>" "(I)V" :ret :void :args
  ((capacity :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/SparseArray;" "keys" "[I"
      (dex-new-array "[I" (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" capacity 1)))
    (dex-iput-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;"
      (dex-new-array "[Ljava/lang/Object;"
        (dex-array-length (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I"))))))
(defjava "Landroid/util/SparseArray;" "clone" "()Landroid/util/SparseArray;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (dex-try
      (let
        ((c (dex-check-cast "Landroid/util/SparseArray;" (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))))
        (dex-iput-object c "Landroid/util/SparseArray;" "keys" "[I"
          (dex-check-cast "[I"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I")
              "[I"
              "clone"
              "()Ljava/lang/Object;")))
        (dex-iput-object c "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;"
          (dex-check-cast "[Ljava/lang/Object;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
              "[Ljava/lang/Object;"
              "clone"
              "()Ljava/lang/Object;")))
        (return-from method c))
      (:catch
        ("Ljava/lang/CloneNotSupportedException;")
        e
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/AssertionError;")))
            (dex-invoke-direct %new-1 "Ljava/lang/AssertionError;" "<init>" "(Ljava/lang/Object;)V" e)
            %new-1))))))
(defjava "Landroid/util/SparseArray;" "contains" "(I)Z" :ret :jboolean :args
  ((key :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i (dex-if-gez (dex-invoke-virtual this "Landroid/util/SparseArray;" "indexOfKey" "(I)I" key))))))
(defjava "Landroid/util/SparseArray;" "get" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((key :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/util/SparseArray;" "get" "(ILjava/lang/Object;)Ljava/lang/Object;" key
        0))))
(defjava "Landroid/util/SparseArray;" "get" "(ILjava/lang/Object;)Ljava/lang/Object;" :ret :jobject :args
  ((key :jint) (def :jobject))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseArray;" "size" "I") key)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-aget-object
            (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
            i)
          def)))))
(defjava "Landroid/util/SparseArray;" "delete" "(I)V" :ret :void :args
  ((key :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseArray;" "size" "I") key)))
      (when (dex-if-gez i) (dex-invoke-virtual this "Landroid/util/SparseArray;" "removeAt" "(I)V" i)))))
(defjava "Landroid/util/SparseArray;" "remove" "(I)V" :ret :void :args
  ((key :jint))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/util/SparseArray;" "delete" "(I)V" key)))
(defjava "Landroid/util/SparseArray;" "removeAt" "(I)V" :ret :void :args
  ((index :jint))
  :access (:public)
  (block method
    (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
      (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I")
      (dex-add-int index 1)
      (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I")
      index
      (dex-sub-int (dex-sub-int (dex-iget this "Landroid/util/SparseArray;" "size" "I") index) 1))
    (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
      (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
      (dex-add-int index 1)
      (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
      index
      (dex-sub-int (dex-sub-int (dex-iget this "Landroid/util/SparseArray;" "size" "I") index) 1))
    (let*
      ((%array-1 (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;"))
        (%index-2
          (let*
            ((%old-3 (dex-iget this "Landroid/util/SparseArray;" "size" "I")) (%new-4 (dex-sub-int %old-3 1)))
            (dex-iput this "Landroid/util/SparseArray;" "size" "I" %new-4)
            %new-4)))
      (dex-aput-object %array-1 %index-2 0))))
(defjava "Landroid/util/SparseArray;" "removeAtRange" "(II)V" :ret :void :args
  ((index :jint) (count :jint))
  :access (:public)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (and
              (dex-if-lt i count)
              (dex-if-lt index (dex-iget this "Landroid/util/SparseArray;" "size" "I")))
            (return-from break-1))
          (block continue-2 (dex-invoke-virtual this "Landroid/util/SparseArray;" "removeAt" "(I)V" index))
          (setq i (dex-add-int i 1)))))))
(defjava "Landroid/util/SparseArray;" "removeReturnOld" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((key :jint))
  :access (:public)
  (block method
    (let
      ((old (dex-invoke-virtual this "Landroid/util/SparseArray;" "get" "(I)Ljava/lang/Object;" key)))
      (dex-invoke-virtual this "Landroid/util/SparseArray;" "delete" "(I)V" key)
      (return-from method old))))
(defjava "Landroid/util/SparseArray;" "set" "(ILjava/lang/Object;)V" :ret :void :args
  ((key :jint) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/util/SparseArray;" "put" "(ILjava/lang/Object;)V" key value)))
(defjava "Landroid/util/SparseArray;" "put" "(ILjava/lang/Object;)V" :ret :void :args
  ((key :jint) (value :jobject))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseArray;" "size" "I") key)))
      (when
        (dex-if-gez i)
        (progn
          (let*
            ((%array-1 (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;"))
              (%index-2 i))
            (dex-aput-object %array-1 %index-2 value))
          (return-from method)))
      (setq i (dex-not-int i))
      (when
        (dex-if-eq
          (dex-iget this "Landroid/util/SparseArray;" "size" "I")
          (dex-array-length (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I")))
        (progn
          (dex-iput-object this "Landroid/util/SparseArray;" "keys" "[I"
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
              (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I")
              (dex-mul-int (dex-iget this "Landroid/util/SparseArray;" "size" "I") 2)))
          (dex-iput-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;"
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([Ljava/lang/Object;I)[Ljava/lang/Object;"
              (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
              (dex-mul-int (dex-iget this "Landroid/util/SparseArray;" "size" "I") 2)))))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
        (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I")
        i
        (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I")
        (dex-add-int i 1)
        (dex-sub-int (dex-iget this "Landroid/util/SparseArray;" "size" "I") i))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
        (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
        i
        (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
        (dex-add-int i 1)
        (dex-sub-int (dex-iget this "Landroid/util/SparseArray;" "size" "I") i))
      (let*
        ((%array-3 (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I")) (%index-4 i))
        (dex-aput %array-3 %index-4 key))
      (let*
        ((%array-5 (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;"))
          (%index-6 i))
        (dex-aput-object %array-5 %index-6 value))
      (dex-iput this "Landroid/util/SparseArray;" "size" "I"
        (dex-add-int (dex-iget this "Landroid/util/SparseArray;" "size" "I") 1)))))
(defjava "Landroid/util/SparseArray;" "putAll" "(Landroid/util/SparseArray;)V" :ret :void :args
  ((other :jobject))
  :access (:public)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-invoke-virtual other "Landroid/util/SparseArray;" "size" "()I"))
            (return-from break-1))
          (block continue-2
            (dex-invoke-virtual this "Landroid/util/SparseArray;" "put" "(ILjava/lang/Object;)V"
              (dex-invoke-virtual other "Landroid/util/SparseArray;" "keyAt" "(I)I" i)
              (dex-invoke-virtual other "Landroid/util/SparseArray;" "valueAt" "(I)Ljava/lang/Object;" i)))
          (setq i (dex-add-int i 1)))))))
(defjava "Landroid/util/SparseArray;" "size" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/SparseArray;" "size" "I"))))
(defjava "Landroid/util/SparseArray;" "keyAt" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method (dex-aget (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I") index))))
(defjava "Landroid/util/SparseArray;" "valueAt" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget-object
        (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
        index))))
(defjava "Landroid/util/SparseArray;" "setValueAt" "(ILjava/lang/Object;)V" :ret :void :args
  ((index :jint) (value :jobject))
  :access (:public)
  (block method
    (let*
      ((%array-1 (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;"))
        (%index-2 index))
      (dex-aput-object %array-1 %index-2 value))))
(defjava "Landroid/util/SparseArray;" "indexOfKey" "(I)I" :ret :jint :args
  ((key :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-gez
          (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I"
            (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I")
            0
            (dex-iget this "Landroid/util/SparseArray;" "size" "I")
            key))
        (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I"
          (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I")
          0
          (dex-iget this "Landroid/util/SparseArray;" "size" "I")
          key)
        -1))))
(defjava "Landroid/util/SparseArray;" "indexOfValue" "(Ljava/lang/Object;)I" :ret :jint :args
  ((value :jobject))
  :access (:public)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless (dex-if-lt i (dex-iget this "Landroid/util/SparseArray;" "size" "I")) (return-from break-1))
          (block continue-2
            (when
              (dex-if-eq
                (dex-aget-object
                  (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
                  i)
                value)
              (return-from method i)))
          (setq i (dex-add-int i 1)))))
    (return-from method -1)))
(defjava "Landroid/util/SparseArray;" "clear" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-static "Ljava/util/Arrays;" "fill" "([Ljava/lang/Object;IILjava/lang/Object;)V"
      (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
      0
      (dex-iget this "Landroid/util/SparseArray;" "size" "I")
      0)
    (dex-iput this "Landroid/util/SparseArray;" "size" "I" 0)))
(defjava "Landroid/util/SparseArray;" "append" "(ILjava/lang/Object;)V" :ret :void :args
  ((key :jint) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/util/SparseArray;" "put" "(ILjava/lang/Object;)V" key value)))
(defjava "Landroid/util/SparseArray;" "contentEquals" "(Landroid/util/SparseArray;)Z" :ret :jboolean :args
  ((other :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz other)
        (dex-if-ne
          (dex-iget other "Landroid/util/SparseArray;" "size" "I")
          (dex-iget this "Landroid/util/SparseArray;" "size" "I")))
      (return-from method 0))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless (dex-if-lt i (dex-iget this "Landroid/util/SparseArray;" "size" "I")) (return-from break-1))
          (block continue-2
            (when
              (or
                (dex-if-ne
                  (dex-aget (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I") i)
                  (dex-aget (dex-iget-object other "Landroid/util/SparseArray;" "keys" "[I") i))
                (not
                  (dex-if-nez
                    (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                      (dex-aget-object
                        (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
                        i)
                      (dex-aget-object
                        (dex-iget-object other "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
                        i)))))
              (return-from method 0)))
          (setq i (dex-add-int i 1)))))
    (return-from method 1)))
(defjava "Landroid/util/SparseArray;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "(Ljava/lang/String;)V" (dex-const-string "{")) %new-1)))
      (let*
        ((i 0))
        (block break-2
          (loop
            (unless
              (dex-if-lt i (dex-iget this "Landroid/util/SparseArray;" "size" "I"))
              (return-from break-2))
            (block continue-3
              (dex-invoke-virtual
                (dex-invoke-virtual
                  (dex-invoke-virtual
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (if (dex-if-gtz i) (dex-const-string ", ") (dex-const-string "")))
                    "Ljava/lang/StringBuilder;"
                    "append"
                    "(I)Ljava/lang/StringBuilder;"
                    (dex-aget (dex-iget-object this "Landroid/util/SparseArray;" "keys" "[I") i))
                  "Ljava/lang/StringBuilder;"
                  "append"
                  "(C)Ljava/lang/StringBuilder;"
                  61)
                "Ljava/lang/StringBuilder;"
                "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-aget-object
                  (dex-iget-object this "Landroid/util/SparseArray;" "values" "[Ljava/lang/Object;")
                  i)))
            (setq i (dex-add-int i 1)))))
      (return-from method
        (dex-invoke-virtual
          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 125)
          "Ljava/lang/StringBuilder;"
          "toString"
          "()Ljava/lang/String;")))))
(defjava-class "Landroid/util/SparseBooleanArray;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public)
  :source "android/util/SparseBooleanArray.java")
(defjava-field "Landroid/util/SparseBooleanArray;" "keys" "[I" :type :jarray :access (:private))
(defjava-field "Landroid/util/SparseBooleanArray;" "values" "[Z" :type :jarray :access (:private))
(defjava-field "Landroid/util/SparseBooleanArray;" "size" "I" :type :jint :access (:private))
(defjava "Landroid/util/SparseBooleanArray;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/SparseBooleanArray;" "keys" "[I" (dex-new-array "[I" 10))
    (dex-iput-object this "Landroid/util/SparseBooleanArray;" "values" "[Z" (dex-new-array "[Z" 10))))
(defjava "Landroid/util/SparseBooleanArray;" "<init>" "(I)V" :ret :void :args
  ((capacity :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/SparseBooleanArray;" "keys" "[I" (dex-new-array "[I" 10))
    (dex-iput-object this "Landroid/util/SparseBooleanArray;" "values" "[Z" (dex-new-array "[Z" 10))
    (dex-iput-object this "Landroid/util/SparseBooleanArray;" "keys" "[I"
      (dex-new-array "[I" (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" capacity 1)))
    (dex-iput-object this "Landroid/util/SparseBooleanArray;" "values" "[Z"
      (dex-new-array "[Z"
        (dex-array-length (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I"))))))
(defjava "Landroid/util/SparseBooleanArray;" "clone" "()Landroid/util/SparseBooleanArray;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((c (let ((%new-1 (dex-new-instance "Landroid/util/SparseBooleanArray;"))) (dex-invoke-direct %new-1 "Landroid/util/SparseBooleanArray;" "<init>" "()V") %new-1)))
      (dex-iput-object c "Landroid/util/SparseBooleanArray;" "keys" "[I"
        (dex-check-cast "[I"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I")
            "[I"
            "clone"
            "()Ljava/lang/Object;")))
      (dex-iput-object c "Landroid/util/SparseBooleanArray;" "values" "[Z"
        (dex-check-cast "[Z"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z")
            "[Z"
            "clone"
            "()Ljava/lang/Object;")))
      (dex-iput c "Landroid/util/SparseBooleanArray;" "size" "I"
        (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I"))
      (return-from method c))))
(defjava "Landroid/util/SparseBooleanArray;" "get" "(I)Z" :ret :jboolean :args
  ((key :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/util/SparseBooleanArray;" "get" "(IZ)Z" key
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;"
          (dex-invoke-static "Landroid/util/SparseBooleanArray;" "defaultValue" "()Z"))))))
(defjava "Landroid/util/SparseBooleanArray;" "defaultValue" "()Z" :ret :jboolean :args
  ()
  :access (:private :static)
  (block method
    (return-from method (dex-sget-boolean "Landroid/util/SparseBooleanArray$booleanDefault;" "VALUE" "Z"))))
(defjava "Landroid/util/SparseBooleanArray;" "get" "(IZ)Z" :ret :jboolean :args
  ((key :jint) (def :jboolean))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") key)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-aget-boolean (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z") i)
          def)))))
(defjava "Landroid/util/SparseBooleanArray;" "delete" "(I)V" :ret :void :args
  ((key :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") key)))
      (when (dex-if-gez i) (dex-invoke-virtual this "Landroid/util/SparseBooleanArray;" "removeAt" "(I)V" i)))))
(defjava "Landroid/util/SparseBooleanArray;" "removeAt" "(I)V" :ret :void :args
  ((index :jint))
  :access (:public)
  (block method
    (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
      (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I")
      (dex-add-int index 1)
      (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I")
      index
      (dex-sub-int (dex-sub-int (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") index) 1))
    (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
      (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z")
      (dex-add-int index 1)
      (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z")
      index
      (dex-sub-int (dex-sub-int (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") index) 1))
    (dex-iput this "Landroid/util/SparseBooleanArray;" "size" "I"
      (dex-sub-int (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") 1))))
(defjava "Landroid/util/SparseBooleanArray;" "put" "(IZ)V" :ret :void :args
  ((key :jint) (value :jboolean))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") key)))
      (when
        (dex-if-gez i)
        (progn
          (let*
            ((%array-1 (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z")) (%index-2 i))
            (dex-aput-boolean %array-1 %index-2 value))
          (return-from method)))
      (setq i (dex-not-int i))
      (when
        (dex-if-eq
          (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I")
          (dex-array-length (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I")))
        (progn
          (dex-iput-object this "Landroid/util/SparseBooleanArray;" "keys" "[I"
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
              (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I")
              (dex-mul-int (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") 2)))
          (dex-iput-object this "Landroid/util/SparseBooleanArray;" "values" "[Z"
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([ZI)[Z"
              (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z")
              (dex-mul-int (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") 2)))))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
        (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I")
        i
        (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I")
        (dex-add-int i 1)
        (dex-sub-int (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") i))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
        (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z")
        i
        (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z")
        (dex-add-int i 1)
        (dex-sub-int (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") i))
      (let*
        ((%array-3 (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I")) (%index-4 i))
        (dex-aput %array-3 %index-4 key))
      (let*
        ((%array-5 (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z")) (%index-6 i))
        (dex-aput-boolean %array-5 %index-6 value))
      (dex-iput this "Landroid/util/SparseBooleanArray;" "size" "I"
        (dex-add-int (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") 1)))))
(defjava "Landroid/util/SparseBooleanArray;" "size" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I"))))
(defjava "Landroid/util/SparseBooleanArray;" "keyAt" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I") index))))
(defjava "Landroid/util/SparseBooleanArray;" "valueAt" "(I)Z" :ret :jboolean :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget-boolean (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z") index))))
(defjava "Landroid/util/SparseBooleanArray;" "setValueAt" "(IZ)V" :ret :void :args
  ((index :jint) (value :jboolean))
  :access (:public)
  (block method
    (let*
      ((%array-1 (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z")) (%index-2 index))
      (dex-aput-boolean %array-1 %index-2 value))))
(defjava "Landroid/util/SparseBooleanArray;" "indexOfKey" "(I)I" :ret :jint :args
  ((key :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I") key)))
      (return-from method (if (dex-if-gez i) i -1)))))
(defjava "Landroid/util/SparseBooleanArray;" "indexOfValue" "(Z)I" :ret :jint :args
  ((value :jboolean))
  :access (:public)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I"))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-eq
                (dex-aget-boolean (dex-iget-object this "Landroid/util/SparseBooleanArray;" "values" "[Z") i)
                value)
              (return-from method i)))
          (setq i (dex-add-int i 1)))))
    (return-from method -1)))
(defjava "Landroid/util/SparseBooleanArray;" "clear" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-iput this "Landroid/util/SparseBooleanArray;" "size" "I" 0)))
(defjava "Landroid/util/SparseBooleanArray;" "append" "(IZ)V" :ret :void :args
  ((key :jint) (value :jboolean))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/util/SparseBooleanArray;" "put" "(IZ)V" key value)))
(defjava "Landroid/util/SparseBooleanArray;" "copyKeys" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I"))
        0
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
          (dex-iget-object this "Landroid/util/SparseBooleanArray;" "keys" "[I")
          (dex-iget this "Landroid/util/SparseBooleanArray;" "size" "I"))))))
(defjava-class "Landroid/util/SparseBooleanArray$booleanDefault;" :super "Ljava/lang/Object;" :access
  (:private :static :final)
  :source "android/util/SparseBooleanArray.java"
  :outer "Landroid/util/SparseBooleanArray;")
(defjava-field "Landroid/util/SparseBooleanArray$booleanDefault;" "VALUE" "Z" :type :jboolean :access
  (:static :final)
  :value 0)
(defjava "Landroid/util/SparseBooleanArray$booleanDefault;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/util/SparseIntArray;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public)
  :source "android/util/SparseIntArray.java")
(defjava-field "Landroid/util/SparseIntArray;" "keys" "[I" :type :jarray :access (:private))
(defjava-field "Landroid/util/SparseIntArray;" "values" "[I" :type :jarray :access (:private))
(defjava-field "Landroid/util/SparseIntArray;" "size" "I" :type :jint :access (:private))
(defjava "Landroid/util/SparseIntArray;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/SparseIntArray;" "keys" "[I" (dex-new-array "[I" 10))
    (dex-iput-object this "Landroid/util/SparseIntArray;" "values" "[I" (dex-new-array "[I" 10))))
(defjava "Landroid/util/SparseIntArray;" "<init>" "(I)V" :ret :void :args
  ((capacity :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/SparseIntArray;" "keys" "[I" (dex-new-array "[I" 10))
    (dex-iput-object this "Landroid/util/SparseIntArray;" "values" "[I" (dex-new-array "[I" 10))
    (dex-iput-object this "Landroid/util/SparseIntArray;" "keys" "[I"
      (dex-new-array "[I" (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" capacity 1)))
    (dex-iput-object this "Landroid/util/SparseIntArray;" "values" "[I"
      (dex-new-array "[I"
        (dex-array-length (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I"))))))
(defjava "Landroid/util/SparseIntArray;" "clone" "()Landroid/util/SparseIntArray;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((c (let ((%new-1 (dex-new-instance "Landroid/util/SparseIntArray;"))) (dex-invoke-direct %new-1 "Landroid/util/SparseIntArray;" "<init>" "()V") %new-1)))
      (dex-iput-object c "Landroid/util/SparseIntArray;" "keys" "[I"
        (dex-check-cast "[I"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I")
            "[I"
            "clone"
            "()Ljava/lang/Object;")))
      (dex-iput-object c "Landroid/util/SparseIntArray;" "values" "[I"
        (dex-check-cast "[I"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I")
            "[I"
            "clone"
            "()Ljava/lang/Object;")))
      (dex-iput c "Landroid/util/SparseIntArray;" "size" "I"
        (dex-iget this "Landroid/util/SparseIntArray;" "size" "I"))
      (return-from method c))))
(defjava "Landroid/util/SparseIntArray;" "get" "(I)I" :ret :jint :args
  ((key :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/util/SparseIntArray;" "get" "(II)I" key
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
          (dex-invoke-static "Landroid/util/SparseIntArray;" "defaultValue" "()I"))))))
(defjava "Landroid/util/SparseIntArray;" "defaultValue" "()I" :ret :jint :args
  ()
  :access (:private :static)
  (block method (return-from method (dex-sget "Landroid/util/SparseIntArray$intDefault;" "VALUE" "I"))))
(defjava "Landroid/util/SparseIntArray;" "get" "(II)I" :ret :jint :args
  ((key :jint) (def :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") key)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-aget (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I") i)
          def)))))
(defjava "Landroid/util/SparseIntArray;" "delete" "(I)V" :ret :void :args
  ((key :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") key)))
      (when (dex-if-gez i) (dex-invoke-virtual this "Landroid/util/SparseIntArray;" "removeAt" "(I)V" i)))))
(defjava "Landroid/util/SparseIntArray;" "removeAt" "(I)V" :ret :void :args
  ((index :jint))
  :access (:public)
  (block method
    (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
      (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I")
      (dex-add-int index 1)
      (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I")
      index
      (dex-sub-int (dex-sub-int (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") index) 1))
    (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
      (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I")
      (dex-add-int index 1)
      (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I")
      index
      (dex-sub-int (dex-sub-int (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") index) 1))
    (dex-iput this "Landroid/util/SparseIntArray;" "size" "I"
      (dex-sub-int (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") 1))))
(defjava "Landroid/util/SparseIntArray;" "put" "(II)V" :ret :void :args
  ((key :jint) (value :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") key)))
      (when
        (dex-if-gez i)
        (progn
          (let*
            ((%array-1 (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I")) (%index-2 i))
            (dex-aput %array-1 %index-2 value))
          (return-from method)))
      (setq i (dex-not-int i))
      (when
        (dex-if-eq
          (dex-iget this "Landroid/util/SparseIntArray;" "size" "I")
          (dex-array-length (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I")))
        (progn
          (dex-iput-object this "Landroid/util/SparseIntArray;" "keys" "[I"
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
              (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I")
              (dex-mul-int (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") 2)))
          (dex-iput-object this "Landroid/util/SparseIntArray;" "values" "[I"
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
              (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I")
              (dex-mul-int (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") 2)))))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
        (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I")
        i
        (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I")
        (dex-add-int i 1)
        (dex-sub-int (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") i))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
        (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I")
        i
        (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I")
        (dex-add-int i 1)
        (dex-sub-int (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") i))
      (let*
        ((%array-3 (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I")) (%index-4 i))
        (dex-aput %array-3 %index-4 key))
      (let*
        ((%array-5 (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I")) (%index-6 i))
        (dex-aput %array-5 %index-6 value))
      (dex-iput this "Landroid/util/SparseIntArray;" "size" "I"
        (dex-add-int (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") 1)))))
(defjava "Landroid/util/SparseIntArray;" "size" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/SparseIntArray;" "size" "I"))))
(defjava "Landroid/util/SparseIntArray;" "keyAt" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method (dex-aget (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I") index))))
(defjava "Landroid/util/SparseIntArray;" "valueAt" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method (dex-aget (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I") index))))
(defjava "Landroid/util/SparseIntArray;" "setValueAt" "(II)V" :ret :void :args
  ((index :jint) (value :jint))
  :access (:public)
  (block method
    (let*
      ((%array-1 (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I")) (%index-2 index))
      (dex-aput %array-1 %index-2 value))))
(defjava "Landroid/util/SparseIntArray;" "indexOfKey" "(I)I" :ret :jint :args
  ((key :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseIntArray;" "size" "I") key)))
      (return-from method (if (dex-if-gez i) i -1)))))
(defjava "Landroid/util/SparseIntArray;" "indexOfValue" "(I)I" :ret :jint :args
  ((value :jint))
  :access (:public)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-iget this "Landroid/util/SparseIntArray;" "size" "I"))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-eq
                (dex-aget (dex-iget-object this "Landroid/util/SparseIntArray;" "values" "[I") i)
                value)
              (return-from method i)))
          (setq i (dex-add-int i 1)))))
    (return-from method -1)))
(defjava "Landroid/util/SparseIntArray;" "clear" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-iput this "Landroid/util/SparseIntArray;" "size" "I" 0)))
(defjava "Landroid/util/SparseIntArray;" "append" "(II)V" :ret :void :args
  ((key :jint) (value :jint))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/util/SparseIntArray;" "put" "(II)V" key value)))
(defjava "Landroid/util/SparseIntArray;" "copyKeys" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget this "Landroid/util/SparseIntArray;" "size" "I"))
        0
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
          (dex-iget-object this "Landroid/util/SparseIntArray;" "keys" "[I")
          (dex-iget this "Landroid/util/SparseIntArray;" "size" "I"))))))
(defjava-class "Landroid/util/SparseIntArray$intDefault;" :super "Ljava/lang/Object;" :access
  (:private :static :final)
  :source "android/util/SparseIntArray.java"
  :outer "Landroid/util/SparseIntArray;")
(defjava-field "Landroid/util/SparseIntArray$intDefault;" "VALUE" "I" :type :jint :access
  (:static :final)
  :value 0)
(defjava "Landroid/util/SparseIntArray$intDefault;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/util/SparseLongArray;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public)
  :source "android/util/SparseLongArray.java")
(defjava-field "Landroid/util/SparseLongArray;" "keys" "[I" :type :jarray :access (:private))
(defjava-field "Landroid/util/SparseLongArray;" "values" "[J" :type :jarray :access (:private))
(defjava-field "Landroid/util/SparseLongArray;" "size" "I" :type :jint :access (:private))
(defjava "Landroid/util/SparseLongArray;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/SparseLongArray;" "keys" "[I" (dex-new-array "[I" 10))
    (dex-iput-object this "Landroid/util/SparseLongArray;" "values" "[J" (dex-new-array "[J" 10))))
(defjava "Landroid/util/SparseLongArray;" "<init>" "(I)V" :ret :void :args
  ((capacity :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/SparseLongArray;" "keys" "[I" (dex-new-array "[I" 10))
    (dex-iput-object this "Landroid/util/SparseLongArray;" "values" "[J" (dex-new-array "[J" 10))
    (dex-iput-object this "Landroid/util/SparseLongArray;" "keys" "[I"
      (dex-new-array "[I" (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" capacity 1)))
    (dex-iput-object this "Landroid/util/SparseLongArray;" "values" "[J"
      (dex-new-array "[J"
        (dex-array-length (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I"))))))
(defjava "Landroid/util/SparseLongArray;" "clone" "()Landroid/util/SparseLongArray;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((c (let ((%new-1 (dex-new-instance "Landroid/util/SparseLongArray;"))) (dex-invoke-direct %new-1 "Landroid/util/SparseLongArray;" "<init>" "()V") %new-1)))
      (dex-iput-object c "Landroid/util/SparseLongArray;" "keys" "[I"
        (dex-check-cast "[I"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I")
            "[I"
            "clone"
            "()Ljava/lang/Object;")))
      (dex-iput-object c "Landroid/util/SparseLongArray;" "values" "[J"
        (dex-check-cast "[J"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J")
            "[J"
            "clone"
            "()Ljava/lang/Object;")))
      (dex-iput c "Landroid/util/SparseLongArray;" "size" "I"
        (dex-iget this "Landroid/util/SparseLongArray;" "size" "I"))
      (return-from method c))))
(defjava "Landroid/util/SparseLongArray;" "get" "(I)J" :ret :jlong :args
  ((key :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/util/SparseLongArray;" "get" "(IJ)J" key
        (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;"
          (dex-invoke-static "Landroid/util/SparseLongArray;" "defaultValue" "()J"))))))
(defjava "Landroid/util/SparseLongArray;" "defaultValue" "()J" :ret :jlong :args
  ()
  :access (:private :static)
  (block method (return-from method (dex-sget-wide "Landroid/util/SparseLongArray$longDefault;" "VALUE" "J"))))
(defjava "Landroid/util/SparseLongArray;" "get" "(IJ)J" :ret :jlong :args
  ((key :jint) (def :jlong))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") key)))
      (return-from method
        (if
          (dex-if-gez i)
          (dex-aget-wide (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J") i)
          def)))))
(defjava "Landroid/util/SparseLongArray;" "delete" "(I)V" :ret :void :args
  ((key :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") key)))
      (when (dex-if-gez i) (dex-invoke-virtual this "Landroid/util/SparseLongArray;" "removeAt" "(I)V" i)))))
(defjava "Landroid/util/SparseLongArray;" "removeAt" "(I)V" :ret :void :args
  ((index :jint))
  :access (:public)
  (block method
    (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
      (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I")
      (dex-add-int index 1)
      (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I")
      index
      (dex-sub-int (dex-sub-int (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") index) 1))
    (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
      (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J")
      (dex-add-int index 1)
      (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J")
      index
      (dex-sub-int (dex-sub-int (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") index) 1))
    (dex-iput this "Landroid/util/SparseLongArray;" "size" "I"
      (dex-sub-int (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") 1))))
(defjava "Landroid/util/SparseLongArray;" "put" "(IJ)V" :ret :void :args
  ((key :jint) (value :jlong))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") key)))
      (when
        (dex-if-gez i)
        (progn
          (let*
            ((%array-1 (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J")) (%index-2 i))
            (dex-aput-wide %array-1 %index-2 value))
          (return-from method)))
      (setq i (dex-not-int i))
      (when
        (dex-if-eq
          (dex-iget this "Landroid/util/SparseLongArray;" "size" "I")
          (dex-array-length (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I")))
        (progn
          (dex-iput-object this "Landroid/util/SparseLongArray;" "keys" "[I"
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
              (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I")
              (dex-mul-int (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") 2)))
          (dex-iput-object this "Landroid/util/SparseLongArray;" "values" "[J"
            (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([JI)[J"
              (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J")
              (dex-mul-int (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") 2)))))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
        (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I")
        i
        (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I")
        (dex-add-int i 1)
        (dex-sub-int (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") i))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
        (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J")
        i
        (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J")
        (dex-add-int i 1)
        (dex-sub-int (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") i))
      (let*
        ((%array-3 (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I")) (%index-4 i))
        (dex-aput %array-3 %index-4 key))
      (let*
        ((%array-5 (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J")) (%index-6 i))
        (dex-aput-wide %array-5 %index-6 value))
      (dex-iput this "Landroid/util/SparseLongArray;" "size" "I"
        (dex-add-int (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") 1)))))
(defjava "Landroid/util/SparseLongArray;" "size" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/SparseLongArray;" "size" "I"))))
(defjava "Landroid/util/SparseLongArray;" "keyAt" "(I)I" :ret :jint :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method (dex-aget (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I") index))))
(defjava "Landroid/util/SparseLongArray;" "valueAt" "(I)J" :ret :jlong :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget-wide (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J") index))))
(defjava "Landroid/util/SparseLongArray;" "setValueAt" "(IJ)V" :ret :void :args
  ((index :jint) (value :jlong))
  :access (:public)
  (block method
    (let*
      ((%array-1 (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J")) (%index-2 index))
      (dex-aput-wide %array-1 %index-2 value))))
(defjava "Landroid/util/SparseLongArray;" "indexOfKey" "(I)I" :ret :jint :args
  ((key :jint))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([IIII)I" (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I") 0 (dex-iget this "Landroid/util/SparseLongArray;" "size" "I") key)))
      (return-from method (if (dex-if-gez i) i -1)))))
(defjava "Landroid/util/SparseLongArray;" "indexOfValue" "(J)I" :ret :jint :args
  ((value :jlong))
  :access (:public)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-iget this "Landroid/util/SparseLongArray;" "size" "I"))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-eqz
                (dex-cmp-long
                  (dex-aget-wide (dex-iget-object this "Landroid/util/SparseLongArray;" "values" "[J") i)
                  value))
              (return-from method i)))
          (setq i (dex-add-int i 1)))))
    (return-from method -1)))
(defjava "Landroid/util/SparseLongArray;" "clear" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-iput this "Landroid/util/SparseLongArray;" "size" "I" 0)))
(defjava "Landroid/util/SparseLongArray;" "append" "(IJ)V" :ret :void :args
  ((key :jint) (value :jlong))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/util/SparseLongArray;" "put" "(IJ)V" key value)))
(defjava "Landroid/util/SparseLongArray;" "copyKeys" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz (dex-iget this "Landroid/util/SparseLongArray;" "size" "I"))
        0
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
          (dex-iget-object this "Landroid/util/SparseLongArray;" "keys" "[I")
          (dex-iget this "Landroid/util/SparseLongArray;" "size" "I"))))))
(defjava-class "Landroid/util/SparseLongArray$longDefault;" :super "Ljava/lang/Object;" :access
  (:private :static :final)
  :source "android/util/SparseLongArray.java"
  :outer "Landroid/util/SparseLongArray;")
(defjava-field "Landroid/util/SparseLongArray$longDefault;" "VALUE" "J" :type :jlong :access
  (:static :final)
  :value 0)
(defjava "Landroid/util/SparseLongArray$longDefault;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/util/StateSet;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/util/StateSet.java")
(defjava-field "Landroid/util/StateSet;" "WILD_CARD" "[I" :type :jarray :access (:public :static :final))
(defjava-field "Landroid/util/StateSet;" "NOTHING" "[I" :type :jarray :access (:public :static :final))
(defjava "Landroid/util/StateSet;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/util/StateSet;" "isWildCard" "([I)Z" :ret :jboolean :args
  ((state-set-or-spec :jarray))
  :access (:public :static)
  (block method
    (return-from method
      (b2i (or (dex-if-eqz (dex-array-length state-set-or-spec)) (dex-if-eqz (dex-aget state-set-or-spec 0)))))))
(defjava "Landroid/util/StateSet;" "stateSetMatches" "([I[I)Z" :ret :jboolean :args
  ((spec :jarray) (state-set :jarray))
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz state-set)
      (return-from method
        (b2i
          (or
            (dex-if-eqz spec)
            (dex-if-nez (dex-invoke-static "Landroid/util/StateSet;" "isWildCard" "([I)Z" spec))))))
    (let
      ((%array-7 spec) (%i-8 0) (s 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-8 (dex-array-length %array-7)) (return-from break-1))
          (setq s (dex-aget %array-7 %i-8))
          (block continue-2
            (progn
              (when (dex-if-eqz s) (return-from method 1))
              (let
                ((must-match (b2i (dex-if-gtz s))))
                (let
                  ((found 0))
                  (let
                    ((want (if (dex-if-nez must-match) s (dex-neg-int s))))
                    (let
                      ((%array-5 state-set) (%i-6 0) (t% 0))
                      (block break-3
                        (loop
                          (unless (dex-if-lt %i-6 (dex-array-length %array-5)) (return-from break-3))
                          (setq t% (dex-aget %array-5 %i-6))
                          (block continue-4
                            (progn
                              (when (dex-if-eqz t%) (return-from break-3))
                              (when (dex-if-eq t% want) (progn (setq found 1) (return-from break-3)))))
                          (setq %i-6 (dex-add-int %i-6 1)))))
                    (when (dex-if-ne found must-match) (return-from method 0)))))))
          (setq %i-8 (dex-add-int %i-8 1)))))
    (return-from method 1)))
(defjava "Landroid/util/StateSet;" "stateSetMatches" "([II)Z" :ret :jboolean :args
  ((spec :jarray) (state :jint))
  :access (:public :static)
  (block method
    (let
      ((%array-3 spec) (%i-4 0) (s 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq s (dex-aget %array-3 %i-4))
          (block continue-2
            (progn
              (when (dex-if-eqz s) (return-from method 1))
              (when
                (dex-if-nez
                  (if (dex-if-gtz s) (b2i (dex-if-ne state s)) (b2i (dex-if-eq state (dex-neg-int s)))))
                (return-from method 0))))
          (setq %i-4 (dex-add-int %i-4 1)))))
    (return-from method 1)))
(defjava "Landroid/util/StateSet;" "trimStateSet" "([II)[I" :ret :jarray :args
  ((states :jarray) (new-size :jint))
  :access (:public :static)
  (block method
    (when (dex-if-eq (dex-array-length states) new-size) (return-from method states))
    (return-from method (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I" states new-size))))
(defjava "Landroid/util/StateSet;" "dump" "([I)Ljava/lang/String;" :ret :jstring :args
  ((states :jarray))
  :access (:public :static)
  (block method
    (return-from method (dex-invoke-static "Ljava/util/Arrays;" "toString" "([I)Ljava/lang/String;" states))))
(defjava "Landroid/util/StateSet;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/util/StateSet;" "WILD_CARD" "[I" (dex-new-array "[I" 0))
    (dex-sput-object "Landroid/util/StateSet;" "NOTHING" "[I"
      (let ((%array-1 (dex-new-array "[I" 1))) (dex-aput %array-1 0 0) %array-1))))
(defjava-class "Landroid/util/TypedValue;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/util/TypedValue.java")
(defjava-field "Landroid/util/TypedValue;" "TYPE_NULL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/util/TypedValue;" "TYPE_REFERENCE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/util/TypedValue;" "TYPE_ATTRIBUTE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/util/TypedValue;" "TYPE_STRING" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/util/TypedValue;" "TYPE_FLOAT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/util/TypedValue;" "TYPE_DIMENSION" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/util/TypedValue;" "TYPE_FRACTION" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/util/TypedValue;" "TYPE_FIRST_INT" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/util/TypedValue;" "TYPE_INT_DEC" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/util/TypedValue;" "TYPE_INT_HEX" "I" :type :jint :access
  (:public :static :final)
  :value 17)
(defjava-field "Landroid/util/TypedValue;" "TYPE_INT_BOOLEAN" "I" :type :jint :access
  (:public :static :final)
  :value 18)
(defjava-field "Landroid/util/TypedValue;" "TYPE_FIRST_COLOR_INT" "I" :type :jint :access
  (:public :static :final)
  :value 28)
(defjava-field "Landroid/util/TypedValue;" "TYPE_INT_COLOR_ARGB8" "I" :type :jint :access
  (:public :static :final)
  :value 28)
(defjava-field "Landroid/util/TypedValue;" "TYPE_INT_COLOR_RGB8" "I" :type :jint :access
  (:public :static :final)
  :value 29)
(defjava-field "Landroid/util/TypedValue;" "TYPE_INT_COLOR_ARGB4" "I" :type :jint :access
  (:public :static :final)
  :value 30)
(defjava-field "Landroid/util/TypedValue;" "TYPE_INT_COLOR_RGB4" "I" :type :jint :access
  (:public :static :final)
  :value 31)
(defjava-field "Landroid/util/TypedValue;" "TYPE_LAST_COLOR_INT" "I" :type :jint :access
  (:public :static :final)
  :value 31)
(defjava-field "Landroid/util/TypedValue;" "TYPE_LAST_INT" "I" :type :jint :access
  (:public :static :final)
  :value 31)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_UNIT_SHIFT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_UNIT_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_UNIT_PX" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_UNIT_DIP" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_UNIT_SP" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_UNIT_PT" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_UNIT_IN" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_UNIT_MM" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_UNIT_FRACTION" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_UNIT_FRACTION_PARENT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_RADIX_SHIFT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_RADIX_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_RADIX_23p0" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_RADIX_16p7" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_RADIX_8p15" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_RADIX_0p23" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_MANTISSA_SHIFT" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/util/TypedValue;" "COMPLEX_MANTISSA_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 16777215)
(defjava-field "Landroid/util/TypedValue;" "DATA_NULL_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/util/TypedValue;" "DATA_NULL_EMPTY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/util/TypedValue;" "DENSITY_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/util/TypedValue;" "DENSITY_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 65535)
(defjava-field "Landroid/util/TypedValue;" "type" "I" :type :jint :access (:public))
(defjava-field "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;" :type :jobject :access
  (:public))
(defjava-field "Landroid/util/TypedValue;" "data" "I" :type :jint :access (:public))
(defjava-field "Landroid/util/TypedValue;" "assetCookie" "I" :type :jint :access (:public))
(defjava-field "Landroid/util/TypedValue;" "resourceId" "I" :type :jint :access (:public))
(defjava-field "Landroid/util/TypedValue;" "sourceResourceId" "I" :type :jint :access (:public))
(defjava-field "Landroid/util/TypedValue;" "changingConfigurations" "I" :type :jint :access (:public))
(defjava-field "Landroid/util/TypedValue;" "density" "I" :type :jint :access (:public))
(defjava-field "Landroid/util/TypedValue;" "MANTISSA_MULT" "F" :type :jfloat :access
  (:private :static :final)
  :value (dex-const-float #x3B800000))
(defjava-field "Landroid/util/TypedValue;" "RADIX_MULTS" "[F" :type :jarray :access (:private :static :final))
(defjava-field "Landroid/util/TypedValue;" "DIMENSION_UNITS" "[Ljava/lang/String;" :type :jarray :access
  (:private :static :final))
(defjava-field "Landroid/util/TypedValue;" "FRACTION_UNITS" "[Ljava/lang/String;" :type :jarray :access
  (:private :static :final))
(defjava "Landroid/util/TypedValue;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/util/TypedValue;" "changingConfigurations" "I" -1)))
(defjava "Landroid/util/TypedValue;" "getFloat" "()F" :ret :jfloat :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Float;" "intBitsToFloat" "(I)F"
        (dex-iget this "Landroid/util/TypedValue;" "data" "I")))))
(defjava "Landroid/util/TypedValue;" "isColorType" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-ge
            (dex-iget this "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_COLOR_INT" "I"))
          (dex-if-le
            (dex-iget this "Landroid/util/TypedValue;" "type" "I")
            (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_COLOR_INT" "I")))))))
(defjava "Landroid/util/TypedValue;" "complexToFloat" "(I)F" :ret :jfloat :args
  ((complex :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-mul-float
        (dex-int-to-float
          (dex-and-int complex
            (dex-shl-int
              (dex-sget "Landroid/util/TypedValue;" "COMPLEX_MANTISSA_MASK" "I")
              (dex-sget "Landroid/util/TypedValue;" "COMPLEX_MANTISSA_SHIFT" "I"))))
        (dex-aget
          (dex-sget-object "Landroid/util/TypedValue;" "RADIX_MULTS" "[F")
          (dex-and-int
            (dex-shr-int complex (dex-sget "Landroid/util/TypedValue;" "COMPLEX_RADIX_SHIFT" "I"))
            (dex-sget "Landroid/util/TypedValue;" "COMPLEX_RADIX_MASK" "I")))))))
(defjava "Landroid/util/TypedValue;" "complexToDimension" "(ILandroid/util/DisplayMetrics;)F" :ret :jfloat
  :args ((data :jint) (metrics :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/TypedValue;" "applyDimension" "(IFLandroid/util/DisplayMetrics;)F"
        (dex-and-int
          (dex-shr-int data (dex-sget "Landroid/util/TypedValue;" "COMPLEX_UNIT_SHIFT" "I"))
          (dex-sget "Landroid/util/TypedValue;" "COMPLEX_UNIT_MASK" "I"))
        (dex-invoke-static "Landroid/util/TypedValue;" "complexToFloat" "(I)F" data)
        metrics))))
(defjava "Landroid/util/TypedValue;" "complexToDimensionPixelOffset" "(ILandroid/util/DisplayMetrics;)I" :ret
  :jint :args
  ((data :jint) (metrics :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-float-to-int
        (dex-invoke-static "Landroid/util/TypedValue;" "complexToDimension" "(ILandroid/util/DisplayMetrics;)F"
          data
          metrics)))))
(defjava "Landroid/util/TypedValue;" "complexToDimensionPixelSize" "(ILandroid/util/DisplayMetrics;)I" :ret
  :jint :args
  ((data :jint) (metrics :jobject))
  :access (:public :static)
  (block method
    (let
      ((value (dex-invoke-static "Landroid/util/TypedValue;" "complexToDimension" "(ILandroid/util/DisplayMetrics;)F" data metrics)))
      (let
        ((res (dex-float-to-int (if (dex-if-gez (dex-cmpl-float value (dex-int-to-float 0))) (dex-add-float value (dex-const-float #x3F000000)) (dex-sub-float value (dex-const-float #x3F000000))))))
        (when (dex-if-nez res) (return-from method res))
        (when (dex-if-eqz (dex-cmpl-float value (dex-int-to-float 0))) (return-from method 0))
        (return-from method (if (dex-if-gtz (dex-cmpl-float value (dex-int-to-float 0))) 1 -1))))))
(defjava "Landroid/util/TypedValue;" "complexToFraction" "(IFF)F" :ret :jfloat :args
  ((data :jint) (base :jfloat) (pbase :jfloat))
  :access (:public :static)
  (block method
    (block break-1
      (let
        ((%switch-2 (dex-and-int (dex-shr-int data (dex-sget "Landroid/util/TypedValue;" "COMPLEX_UNIT_SHIFT" "I")) (dex-sget "Landroid/util/TypedValue;" "COMPLEX_UNIT_MASK" "I"))))
        (tagbody
          (dex-sparse-switch %switch-2 ((0) case-3) ((1) case-4) (:default case-5))
          case-3
          (return-from method
            (dex-mul-float (dex-invoke-static "Landroid/util/TypedValue;" "complexToFloat" "(I)F" data) base))
          case-4
          (return-from method
            (dex-mul-float (dex-invoke-static "Landroid/util/TypedValue;" "complexToFloat" "(I)F" data) pbase))
          case-5
          (return-from method (dex-int-to-float 0)))))))
(defjava "Landroid/util/TypedValue;" "applyDimension" "(IFLandroid/util/DisplayMetrics;)F" :ret :jfloat :args
  ((unit :jint) (value :jfloat) (metrics :jobject))
  :access (:public :static)
  (block method
    (block break-1
      (let
        ((%switch-2 unit))
        (tagbody
          (dex-sparse-switch %switch-2
            ((0) case-3)
            ((1) case-4)
            ((2) case-5)
            ((3) case-6)
            ((4) case-7)
            ((5) case-8)
            (:default case-9))
          case-3
          (return-from method value)
          case-4
          (return-from method
            (dex-mul-float value (dex-iget metrics "Landroid/util/DisplayMetrics;" "density" "F")))
          case-5
          (return-from method
            (dex-mul-float value (dex-iget metrics "Landroid/util/DisplayMetrics;" "scaledDensity" "F")))
          case-6
          (return-from method
            (dex-mul-float
              (dex-mul-float value (dex-iget metrics "Landroid/util/DisplayMetrics;" "xdpi" "F"))
              (dex-div-float (dex-const-float #x3F800000) (dex-int-to-float 72))))
          case-7
          (return-from method
            (dex-mul-float value (dex-iget metrics "Landroid/util/DisplayMetrics;" "xdpi" "F")))
          case-8
          (return-from method
            (dex-mul-float
              (dex-mul-float value (dex-iget metrics "Landroid/util/DisplayMetrics;" "xdpi" "F"))
              (dex-div-float (dex-const-float #x3F800000) (dex-const-float #x41CB3333))))
          case-9
          (return-from method (dex-int-to-float 0)))))))
(defjava "Landroid/util/TypedValue;" "deriveDimension" "(IFLandroid/util/DisplayMetrics;)F" :ret :jfloat :args
  ((unit :jint) (value :jfloat) (metrics :jobject))
  :access (:public :static)
  (block method
    (block break-1
      (let
        ((%switch-2 unit))
        (tagbody
          (dex-sparse-switch %switch-2
            ((0) case-3)
            ((1) case-4)
            ((2) case-5)
            ((3) case-6)
            ((4) case-7)
            ((5) case-8)
            (:default case-9))
          case-3
          (return-from method value)
          case-4
          (return-from method
            (if
              (dex-if-eqz
                (dex-cmpl-float
                  (dex-iget metrics "Landroid/util/DisplayMetrics;" "density" "F")
                  (dex-int-to-float 0)))
              (dex-int-to-float 0)
              (dex-div-float value (dex-iget metrics "Landroid/util/DisplayMetrics;" "density" "F"))))
          case-5
          (return-from method
            (if
              (dex-if-eqz
                (dex-cmpl-float
                  (dex-iget metrics "Landroid/util/DisplayMetrics;" "scaledDensity" "F")
                  (dex-int-to-float 0)))
              (dex-int-to-float 0)
              (dex-div-float value (dex-iget metrics "Landroid/util/DisplayMetrics;" "scaledDensity" "F"))))
          case-6
          (return-from method
            (if
              (dex-if-eqz
                (dex-cmpl-float
                  (dex-iget metrics "Landroid/util/DisplayMetrics;" "xdpi" "F")
                  (dex-int-to-float 0)))
              (dex-int-to-float 0)
              (dex-mul-float
                (dex-div-float value (dex-iget metrics "Landroid/util/DisplayMetrics;" "xdpi" "F"))
                (dex-int-to-float 72))))
          case-7
          (return-from method
            (if
              (dex-if-eqz
                (dex-cmpl-float
                  (dex-iget metrics "Landroid/util/DisplayMetrics;" "xdpi" "F")
                  (dex-int-to-float 0)))
              (dex-int-to-float 0)
              (dex-div-float value (dex-iget metrics "Landroid/util/DisplayMetrics;" "xdpi" "F"))))
          case-8
          (return-from method
            (if
              (dex-if-eqz
                (dex-cmpl-float
                  (dex-iget metrics "Landroid/util/DisplayMetrics;" "xdpi" "F")
                  (dex-int-to-float 0)))
              (dex-int-to-float 0)
              (dex-mul-float
                (dex-div-float value (dex-iget metrics "Landroid/util/DisplayMetrics;" "xdpi" "F"))
                (dex-const-float #x41CB3333))))
          case-9
          (dex-throw
            (let
              ((%new-11 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
              (dex-invoke-direct %new-11 "Ljava/lang/IllegalArgumentException;" "<init>"
                "(Ljava/lang/String;)V"
                (let
                  ((%builder-10 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-10 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "Invalid unitToConvertTo "))
                  (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "append"
                    "(I)Ljava/lang/StringBuilder;"
                    unit)
                  (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
              %new-11)))))))
(defjava "Landroid/util/TypedValue;" "convertPixelsToDimension" "(IFLandroid/util/DisplayMetrics;)F" :ret
  :jfloat :args
  ((unit :jint) (pixels :jfloat) (metrics :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/TypedValue;" "deriveDimension" "(IFLandroid/util/DisplayMetrics;)F"
        unit
        pixels
        metrics))))
(defjava "Landroid/util/TypedValue;" "convertDimensionToPixels" "(IFLandroid/util/DisplayMetrics;)F" :ret
  :jfloat :args
  ((unit :jint) (value :jfloat) (metrics :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/TypedValue;" "applyDimension" "(IFLandroid/util/DisplayMetrics;)F" unit
        value
        metrics))))
(defjava "Landroid/util/TypedValue;" "getDimension" "(Landroid/util/DisplayMetrics;)F" :ret :jfloat :args
  ((metrics :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/TypedValue;" "complexToDimension" "(ILandroid/util/DisplayMetrics;)F"
        (dex-iget this "Landroid/util/TypedValue;" "data" "I")
        metrics))))
(defjava "Landroid/util/TypedValue;" "getComplexUnit" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-and-int
        (dex-shr-int
          (dex-iget this "Landroid/util/TypedValue;" "data" "I")
          (dex-sget "Landroid/util/TypedValue;" "COMPLEX_UNIT_SHIFT" "I"))
        (dex-sget "Landroid/util/TypedValue;" "COMPLEX_UNIT_MASK" "I")))))
(defjava "Landroid/util/TypedValue;" "getFraction" "(FF)F" :ret :jfloat :args
  ((base :jfloat) (pbase :jfloat))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/util/TypedValue;" "complexToFraction" "(IFF)F"
        (dex-iget this "Landroid/util/TypedValue;" "data" "I")
        base
        pbase))))
(defjava "Landroid/util/TypedValue;" "coerceToString" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (if
        (dex-if-eq
          (dex-iget this "Landroid/util/TypedValue;" "type" "I")
          (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
        (dex-iget-object this "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;")
        (dex-invoke-static "Landroid/util/TypedValue;" "coerceToString" "(II)Ljava/lang/String;"
          (dex-iget this "Landroid/util/TypedValue;" "type" "I")
          (dex-iget this "Landroid/util/TypedValue;" "data" "I"))))))
(defjava "Landroid/util/TypedValue;" "coerceToString" "(II)Ljava/lang/String;" :ret :jstring :args
  ((type :jint) (data :jint))
  :access (:public :static :final)
  (block method
    (block break-1
      (let
        ((%switch-2 type))
        (tagbody
          (dex-sparse-switch %switch-2
            ((0) case-3)
            ((1) case-4)
            ((2) case-6)
            ((4) case-8)
            ((5) case-9)
            ((6) case-11)
            ((17) case-13)
            ((18) case-15)
            (:default case-16))
          case-3
          (return-from method 0)
          case-4
          (return-from method
            (let
              ((%builder-5 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-5 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "@"))
              (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                data)
              (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          case-6
          (return-from method
            (let
              ((%builder-7 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-7 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-7 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "?"))
              (dex-invoke-virtual %builder-7 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                data)
              (dex-invoke-virtual %builder-7 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          case-8
          (return-from method
            (dex-invoke-static "Lsnx/dalvik/Digits;" "toString" "(F)Ljava/lang/String;"
              (dex-invoke-static "Ljava/lang/Float;" "intBitsToFloat" "(I)F" data)))
          case-9
          (let
            ((unit (dex-and-int (dex-shr-int data (dex-sget "Landroid/util/TypedValue;" "COMPLEX_UNIT_SHIFT" "I")) (dex-sget "Landroid/util/TypedValue;" "COMPLEX_UNIT_MASK" "I"))))
            (return-from method
              (let
                ((%builder-10 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-10 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-invoke-static "Lsnx/dalvik/Digits;" "toString" "(F)Ljava/lang/String;"
                    (dex-invoke-static "Landroid/util/TypedValue;" "complexToFloat" "(I)F" data)))
                (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (if
                    (dex-if-lt unit
                      (dex-array-length
                        (dex-sget-object "Landroid/util/TypedValue;" "DIMENSION_UNITS" "[Ljava/lang/String;")))
                    (dex-aget-object
                      (dex-sget-object "Landroid/util/TypedValue;" "DIMENSION_UNITS" "[Ljava/lang/String;")
                      unit)
                    (dex-const-string "")))
                (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
          case-11
          (let
            ((unit-2 (dex-and-int (dex-shr-int data (dex-sget "Landroid/util/TypedValue;" "COMPLEX_UNIT_SHIFT" "I")) (dex-sget "Landroid/util/TypedValue;" "COMPLEX_UNIT_MASK" "I"))))
            (return-from method
              (let
                ((%builder-12 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-12 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-12 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-invoke-static "Lsnx/dalvik/Digits;" "toString" "(F)Ljava/lang/String;"
                    (dex-mul-float
                      (dex-invoke-static "Landroid/util/TypedValue;" "complexToFloat" "(I)F" data)
                      (dex-int-to-float 100))))
                (dex-invoke-virtual %builder-12 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (if
                    (dex-if-lt unit-2
                      (dex-array-length
                        (dex-sget-object "Landroid/util/TypedValue;" "FRACTION_UNITS" "[Ljava/lang/String;")))
                    (dex-aget-object
                      (dex-sget-object "Landroid/util/TypedValue;" "FRACTION_UNITS" "[Ljava/lang/String;")
                      unit-2)
                    (dex-const-string "")))
                (dex-invoke-virtual %builder-12 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
          case-13
          (return-from method
            (let
              ((%builder-14 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-14 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-14 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "0x"))
              (dex-invoke-virtual %builder-14 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" data))
              (dex-invoke-virtual %builder-14 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          case-15
          (return-from method (if (dex-if-nez data) (dex-const-string "true") (dex-const-string "false")))
          case-16
          (when
            (and
              (dex-if-ge type (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_COLOR_INT" "I"))
              (dex-if-le type (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_COLOR_INT" "I")))
            (return-from method
              (let
                ((%builder-17 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-17 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-17 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "#"))
                (dex-invoke-virtual %builder-17 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-invoke-static "Ljava/lang/String;" "format"
                    "(Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;"
                    (dex-const-string "%08x")
                    (let
                      ((%varargs-18 (dex-new-array "[Ljava/lang/Object;" 1)))
                      (dex-aput-object %varargs-18 0
                        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" data))
                      %varargs-18)))
                (dex-invoke-virtual %builder-17 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
          (when
            (and
              (dex-if-ge type (dex-sget "Landroid/util/TypedValue;" "TYPE_FIRST_INT" "I"))
              (dex-if-le type (dex-sget "Landroid/util/TypedValue;" "TYPE_LAST_INT" "I")))
            (return-from method
              (dex-invoke-static "Ljava/lang/Integer;" "toString" "(I)Ljava/lang/String;" data)))
          (return-from method 0))))))
(defjava "Landroid/util/TypedValue;" "setTo" "(Landroid/util/TypedValue;)V" :ret :void :args
  ((other :jobject))
  :access (:public)
  (block method
    (dex-iput this "Landroid/util/TypedValue;" "type" "I"
      (dex-iget other "Landroid/util/TypedValue;" "type" "I"))
    (dex-iput-object this "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;"
      (dex-iget-object other "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;"))
    (dex-iput this "Landroid/util/TypedValue;" "data" "I"
      (dex-iget other "Landroid/util/TypedValue;" "data" "I"))
    (dex-iput this "Landroid/util/TypedValue;" "assetCookie" "I"
      (dex-iget other "Landroid/util/TypedValue;" "assetCookie" "I"))
    (dex-iput this "Landroid/util/TypedValue;" "resourceId" "I"
      (dex-iget other "Landroid/util/TypedValue;" "resourceId" "I"))
    (dex-iput this "Landroid/util/TypedValue;" "sourceResourceId" "I"
      (dex-iget other "Landroid/util/TypedValue;" "sourceResourceId" "I"))
    (dex-iput this "Landroid/util/TypedValue;" "changingConfigurations" "I"
      (dex-iget other "Landroid/util/TypedValue;" "changingConfigurations" "I"))
    (dex-iput this "Landroid/util/TypedValue;" "density" "I"
      (dex-iget other "Landroid/util/TypedValue;" "density" "I"))))
(defjava "Landroid/util/TypedValue;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "TypedValue{t=0x"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
            (dex-iget this "Landroid/util/TypedValue;" "type" "I")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "/d=0x"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
            (dex-iget this "Landroid/util/TypedValue;" "data" "I")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-eq
              (dex-iget this "Landroid/util/TypedValue;" "type" "I")
              (dex-sget "Landroid/util/TypedValue;" "TYPE_STRING" "I"))
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " \""))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/CharSequence;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Landroid/util/TypedValue;" "string" "Ljava/lang/CharSequence;"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "\""))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez (dex-iget this "Landroid/util/TypedValue;" "assetCookie" "I"))
            (let
              ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " a="))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-iget this "Landroid/util/TypedValue;" "assetCookie" "I"))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez (dex-iget this "Landroid/util/TypedValue;" "resourceId" "I"))
            (let
              ((%builder-4 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-4 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " r=0x"))
              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
                  (dex-iget this "Landroid/util/TypedValue;" "resourceId" "I")))
              (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/util/TypedValue;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/util/TypedValue;" "RADIX_MULTS" "[F"
      (let
        ((%array-1 (dex-new-array "[F" 4)))
        (dex-aput %array-1 0
          (dex-mul-float
            (dex-const-float #x3F800000)
            (dex-sget "Landroid/util/TypedValue;" "MANTISSA_MULT" "F")))
        (dex-aput %array-1 1
          (dex-mul-float
            (dex-div-float (dex-const-float #x3F800000) (dex-int-to-float (dex-shl-int 1 7)))
            (dex-sget "Landroid/util/TypedValue;" "MANTISSA_MULT" "F")))
        (dex-aput %array-1 2
          (dex-mul-float
            (dex-div-float (dex-const-float #x3F800000) (dex-int-to-float (dex-shl-int 1 15)))
            (dex-sget "Landroid/util/TypedValue;" "MANTISSA_MULT" "F")))
        (dex-aput %array-1 3
          (dex-mul-float
            (dex-div-float (dex-const-float #x3F800000) (dex-int-to-float (dex-shl-int 1 23)))
            (dex-sget "Landroid/util/TypedValue;" "MANTISSA_MULT" "F")))
        %array-1))
    (dex-sput-object "Landroid/util/TypedValue;" "DIMENSION_UNITS" "[Ljava/lang/String;"
      (let
        ((%array-2 (dex-new-array "[Ljava/lang/String;" 6)))
        (dex-aput-object %array-2 0 (dex-const-string "px"))
        (dex-aput-object %array-2 1 (dex-const-string "dip"))
        (dex-aput-object %array-2 2 (dex-const-string "sp"))
        (dex-aput-object %array-2 3 (dex-const-string "pt"))
        (dex-aput-object %array-2 4 (dex-const-string "in"))
        (dex-aput-object %array-2 5 (dex-const-string "mm"))
        %array-2))
    (dex-sput-object "Landroid/util/TypedValue;" "FRACTION_UNITS" "[Ljava/lang/String;"
      (let
        ((%array-3 (dex-new-array "[Ljava/lang/String;" 2)))
        (dex-aput-object %array-3 0 (dex-const-string "%"))
        (dex-aput-object %array-3 1 (dex-const-string "%p"))
        %array-3))))
(defjava-class "Landroid/util/Xml;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/util/Xml.java")
(defjava-field "Landroid/util/Xml;" "FEATURE_RELAXED" "Ljava/lang/String;" :type :jstring :access
  (:public :static))
(defjava "Landroid/util/Xml;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/util/Xml;" "asAttributeSet" "(Lorg/xmlpull/v1/XmlPullParser;)Landroid/util/AttributeSet;"
  :ret :jobject
  :args ((parser :jobject))
  :access (:public :static)
  (let
    ((a 0))
    (block method
      (when
        (let
          ((%object-1 parser))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Landroid/util/AttributeSet;"))
            (progn (setq a (dex-check-cast "Landroid/util/AttributeSet;" %object-1)) t)))
        (return-from method a))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/UnsupportedOperationException;" "<init>"
            "(Ljava/lang/String;)V"
            (dex-const-string "snx: Xml.asAttributeSet of a text XML parser"))
          %new-2)))))
(defjava "Landroid/util/Xml;" "newPullParser" "()Lorg/xmlpull/v1/XmlPullParser;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/util/Xml$TextParser;")))
        (dex-invoke-direct %new-1 "Landroid/util/Xml$TextParser;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/util/Xml;" "newSerializer" "()Lorg/xmlpull/v1/XmlSerializer;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/util/Xml$TextSerializer;")))
        (dex-invoke-direct %new-1 "Landroid/util/Xml$TextSerializer;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/util/Xml;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/util/Xml;" "FEATURE_RELAXED" "Ljava/lang/String;"
      (dex-const-string "http://xmlpull.org/v1/doc/features.html#relaxed"))))
(defjava-class "Landroid/util/Xml$TextParser;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/xmlpull/v1/XmlPullParser;")
  :access (:private :static :final)
  :source "android/util/Xml.java"
  :outer "Landroid/util/Xml;")
(defjava-field "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;" :type :jobject
  :access (:private))
(defjava-field "Landroid/util/Xml$TextParser;" "encoding" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/util/Xml$TextParser;" "text" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/util/Xml$TextParser;" "event" "I" :type :jint :access (:private))
(defjava-field "Landroid/util/Xml$TextParser;" "depth" "I" :type :jint :access (:private))
(defjava-field "Landroid/util/Xml$TextParser;" "namespaces" "Z" :type :jboolean :access (:private))
(defjava "Landroid/util/Xml$TextParser;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/util/Xml$TextParser;" "event" "I"
      (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_DOCUMENT" "I"))
    (dex-iput-boolean this "Landroid/util/Xml$TextParser;" "namespaces" "Z" 1)))
(defjava "Landroid/util/Xml$TextParser;" "setFeature" "(Ljava/lang/String;Z)V" :ret :void :args
  ((name :jstring) (state :jboolean))
  :access (:public)
  (block method
    (if
      (dex-if-nez
        (dex-invoke-virtual
          (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_PROCESS_NAMESPACES" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "equals"
          "(Ljava/lang/Object;)Z"
          name))
      (progn
        (when
          (or
            (dex-if-ne
              (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
              (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_DOCUMENT" "I"))
            (dex-if-nez
              (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader"
                "Ljavax/xml/stream/XMLStreamReader;")))
          (dex-throw
            (let
              ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
              (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
                "(Ljava/lang/String;)V"
                (dex-const-string "namespace processing feature can only be changed before parsing"))
              %new-1)))
        (dex-iput-boolean this "Landroid/util/Xml$TextParser;" "namespaces" "Z" state))
      (when
        (and
          (dex-if-nez
            (dex-invoke-virtual
              (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_VALIDATION" "Ljava/lang/String;")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              name))
          (dex-if-nez state))
        (dex-throw
          (let
            ((%new-3 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
            (dex-invoke-direct %new-3 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
              "(Ljava/lang/String;)V"
              (let
                ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "unsupported feature: "))
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  name)
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-3))))))
(defjava "Landroid/util/Xml$TextParser;" "getFeature" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-virtual
            (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_PROCESS_NAMESPACES" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "equals"
            "(Ljava/lang/Object;)Z"
            name))
        (dex-iget-boolean this "Landroid/util/Xml$TextParser;" "namespaces" "Z")
        (dex-invoke-virtual
          (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "FEATURE_PROCESS_DOCDECL" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "equals"
          "(Ljava/lang/Object;)Z"
          name)))))
(defjava "Landroid/util/Xml$TextParser;" "setProperty" "(Ljava/lang/String;Ljava/lang/Object;)V" :ret :void
  :args ((name :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
        (dex-invoke-direct %new-2 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "unsupported property: "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              name)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/util/Xml$TextParser;" "getProperty" "(Ljava/lang/String;)Ljava/lang/Object;" :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/util/Xml$TextParser;" "factory" "()Ljavax/xml/stream/XMLInputFactory;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (let
      ((f (dex-invoke-static "Ljavax/xml/stream/XMLInputFactory;" "newFactory" "()Ljavax/xml/stream/XMLInputFactory;")))
      (dex-invoke-virtual f "Ljavax/xml/stream/XMLInputFactory;" "setProperty"
        "(Ljava/lang/String;Ljava/lang/Object;)V"
        (dex-sget-object "Ljavax/xml/stream/XMLInputFactory;" "IS_NAMESPACE_AWARE" "Ljava/lang/String;")
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;"
          (dex-iget-boolean this "Landroid/util/Xml$TextParser;" "namespaces" "Z")))
      (dex-invoke-virtual f "Ljavax/xml/stream/XMLInputFactory;" "setProperty"
        "(Ljava/lang/String;Ljava/lang/Object;)V"
        (dex-sget-object "Ljavax/xml/stream/XMLInputFactory;" "IS_COALESCING" "Ljava/lang/String;")
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 1))
      (dex-invoke-virtual f "Ljavax/xml/stream/XMLInputFactory;" "setProperty"
        "(Ljava/lang/String;Ljava/lang/Object;)V"
        (dex-sget-object "Ljavax/xml/stream/XMLInputFactory;" "IS_SUPPORTING_EXTERNAL_ENTITIES"
          "Ljava/lang/String;")
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 0))
      (dex-invoke-virtual f "Ljavax/xml/stream/XMLInputFactory;" "setProperty"
        "(Ljava/lang/String;Ljava/lang/Object;)V"
        (dex-sget-object "Ljavax/xml/stream/XMLInputFactory;" "IS_REPLACING_ENTITY_REFERENCES"
          "Ljava/lang/String;")
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 1))
      (return-from method f))))
(defjava "Landroid/util/Xml$TextParser;" "reset" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (dex-iput this "Landroid/util/Xml$TextParser;" "event" "I"
      (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_DOCUMENT" "I"))
    (dex-iput this "Landroid/util/Xml$TextParser;" "depth" "I" 0)
    (dex-iput-object this "Landroid/util/Xml$TextParser;" "text" "Ljava/lang/String;" 0)))
(defjava "Landroid/util/Xml$TextParser;" "setInput" "(Ljava/io/Reader;)V" :ret :void :args
  ((in :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/Xml$TextParser;" "reset" "()V")
    (dex-try
      (progn
        (dex-iput-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;"
          (if
            (dex-if-nez in)
            (dex-invoke-virtual
              (dex-invoke-direct this "Landroid/util/Xml$TextParser;" "factory"
                "()Ljavax/xml/stream/XMLInputFactory;")
              "Ljavax/xml/stream/XMLInputFactory;"
              "createXMLStreamReader"
              "(Ljava/io/Reader;)Ljavax/xml/stream/XMLStreamReader;"
              in)
            0))
        (dex-iput-object this "Landroid/util/Xml$TextParser;" "encoding" "Ljava/lang/String;" 0))
      (:catch
        ("Ljavax/xml/stream/XMLStreamException;")
        e
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
            (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
              "(Ljava/lang/String;Lorg/xmlpull/v1/XmlPullParser;Ljava/lang/Throwable;)V"
              (dex-invoke-virtual e "Ljavax/xml/stream/XMLStreamException;" "getMessage" "()Ljava/lang/String;")
              this
              e)
            %new-1))))))
(defjava "Landroid/util/Xml$TextParser;" "setInput" "(Ljava/io/InputStream;Ljava/lang/String;)V" :ret :void
  :args ((in :jobject) (input-encoding :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz in)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "input stream can not be null"))
          %new-1)))
    (dex-invoke-direct this "Landroid/util/Xml$TextParser;" "reset" "()V")
    (dex-try
      (progn
        (dex-iput-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;"
          (if
            (dex-if-nez input-encoding)
            (dex-invoke-virtual
              (dex-invoke-direct this "Landroid/util/Xml$TextParser;" "factory"
                "()Ljavax/xml/stream/XMLInputFactory;")
              "Ljavax/xml/stream/XMLInputFactory;"
              "createXMLStreamReader"
              "(Ljava/io/InputStream;Ljava/lang/String;)Ljavax/xml/stream/XMLStreamReader;"
              in
              input-encoding)
            (dex-invoke-virtual
              (dex-invoke-direct this "Landroid/util/Xml$TextParser;" "factory"
                "()Ljavax/xml/stream/XMLInputFactory;")
              "Ljavax/xml/stream/XMLInputFactory;"
              "createXMLStreamReader"
              "(Ljava/io/InputStream;)Ljavax/xml/stream/XMLStreamReader;"
              in)))
        (dex-iput-object this "Landroid/util/Xml$TextParser;" "encoding" "Ljava/lang/String;"
          (if
            (dex-if-nez input-encoding)
            input-encoding
            (dex-invoke-interface
              (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader"
                "Ljavax/xml/stream/XMLStreamReader;")
              "Ljavax/xml/stream/XMLStreamReader;"
              "getEncoding"
              "()Ljava/lang/String;"))))
      (:catch
        ("Ljavax/xml/stream/XMLStreamException;")
        e
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
            (dex-invoke-direct %new-2 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
              "(Ljava/lang/String;Lorg/xmlpull/v1/XmlPullParser;Ljava/lang/Throwable;)V"
              (dex-invoke-virtual e "Ljavax/xml/stream/XMLStreamException;" "getMessage" "()Ljava/lang/String;")
              this
              e)
            %new-2))))))
(defjava "Landroid/util/Xml$TextParser;" "getInputEncoding" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/util/Xml$TextParser;" "encoding" "Ljava/lang/String;"))))
(defjava "Landroid/util/Xml$TextParser;" "defineEntityReplacementText"
  "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((entity-name :jstring) (replacement-text :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/util/Xml$TextParser;" "onTag" "()Z" :ret :jboolean :args
  ()
  :access (:private)
  (block method
    (return-from method
      (b2i
        (or
          (dex-if-eq
            (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
            (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
          (dex-if-eq
            (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
            (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I")))))))
(defjava "Landroid/util/Xml$TextParser;" "getNamespaceCount" "(I)I" :ret :jint :args
  ((d :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-eq
            (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
            (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
          (dex-if-eq d (dex-iget this "Landroid/util/Xml$TextParser;" "depth" "I")))
        (dex-invoke-interface
          (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;")
          "Ljavax/xml/stream/XMLStreamReader;"
          "getNamespaceCount"
          "()I")
        0))))
(defjava "Landroid/util/Xml$TextParser;" "getNamespacePrefix" "(I)Ljava/lang/String;" :ret :jstring :args
  ((pos :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;")
        "Ljavax/xml/stream/XMLStreamReader;"
        "getNamespacePrefix"
        "(I)Ljava/lang/String;"
        pos))))
(defjava "Landroid/util/Xml$TextParser;" "getNamespaceUri" "(I)Ljava/lang/String;" :ret :jstring :args
  ((pos :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;")
        "Ljavax/xml/stream/XMLStreamReader;"
        "getNamespaceURI"
        "(I)Ljava/lang/String;"
        pos))))
(defjava "Landroid/util/Xml$TextParser;" "getNamespace" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((prefix :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-invoke-direct this "Landroid/util/Xml$TextParser;" "onTag" "()Z"))
        (dex-invoke-interface
          (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;")
          "Ljavax/xml/stream/XMLStreamReader;"
          "getNamespaceURI"
          "(Ljava/lang/String;)Ljava/lang/String;"
          prefix)
        0))))
(defjava "Landroid/util/Xml$TextParser;" "getDepth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/Xml$TextParser;" "depth" "I"))))
(defjava "Landroid/util/Xml$TextParser;" "getLineNumber" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;"))
        (dex-invoke-interface
          (dex-invoke-interface
            (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;")
            "Ljavax/xml/stream/XMLStreamReader;"
            "getLocation"
            "()Ljavax/xml/stream/Location;")
          "Ljavax/xml/stream/Location;"
          "getLineNumber"
          "()I")
        -1))))
(defjava "Landroid/util/Xml$TextParser;" "getColumnNumber" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;"))
        (dex-invoke-interface
          (dex-invoke-interface
            (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;")
            "Ljavax/xml/stream/XMLStreamReader;"
            "getLocation"
            "()Ljavax/xml/stream/Location;")
          "Ljavax/xml/stream/Location;"
          "getColumnNumber"
          "()I")
        -1))))
(defjava "Landroid/util/Xml$TextParser;" "getPositionDescription" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-aget-object
            (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "TYPES" "[Ljava/lang/String;")
            (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez (dex-invoke-direct this "Landroid/util/Xml$TextParser;" "onTag" "()Z"))
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " <"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "getName" "()Ljava/lang/String;"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ">"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " @"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "getLineNumber" "()I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ":"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "getColumnNumber" "()I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/util/Xml$TextParser;" "isWhitespace" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (when
      (and
        (and
          (dex-if-ne
            (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
            (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "TEXT" "I"))
          (dex-if-ne
            (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
            (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "IGNORABLE_WHITESPACE" "I")))
        (dex-if-ne
          (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
          (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "CDSECT" "I")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
          (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "no content available to check for whitespaces"))
          %new-1)))
    (let*
      ((i 0))
      (block break-2
        (loop
          (unless
            (dex-if-lt i
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/util/Xml$TextParser;" "text" "Ljava/lang/String;")
                "Ljava/lang/String;"
                "length"
                "()I"))
            (return-from break-2))
          (block continue-3
            (let
              ((c (dex-invoke-virtual (dex-iget-object this "Landroid/util/Xml$TextParser;" "text" "Ljava/lang/String;") "Ljava/lang/String;" "charAt" "(I)C" i)))
              (when
                (and (and (and (dex-if-ne c 32) (dex-if-ne c 9)) (dex-if-ne c 10)) (dex-if-ne c 13))
                (return-from method 0))))
          (setq i (dex-add-int i 1)))))
    (return-from method 1)))
(defjava "Landroid/util/Xml$TextParser;" "getText" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eq
          (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
          (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "TEXT" "I"))
        (dex-iget-object this "Landroid/util/Xml$TextParser;" "text" "Ljava/lang/String;")
        0))))
(defjava "Landroid/util/Xml$TextParser;" "getTextCharacters" "([I)[C" :ret :jarray :args
  ((holder :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
        (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "TEXT" "I"))
      (progn
        (let* ((%array-1 holder) (%index-2 0)) (dex-aput %array-1 %index-2 -1))
        (let* ((%array-3 holder) (%index-4 1)) (dex-aput %array-3 %index-4 -1))
        (return-from method 0)))
    (let* ((%array-5 holder) (%index-6 0)) (dex-aput %array-5 %index-6 0))
    (let*
      ((%array-7 holder) (%index-8 1))
      (dex-aput %array-7 %index-8
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/Xml$TextParser;" "text" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "length"
          "()I")))
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/Xml$TextParser;" "text" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "toCharArray"
        "()[C"))))
(defjava "Landroid/util/Xml$TextParser;" "getNamespace" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-invoke-direct this "Landroid/util/Xml$TextParser;" "onTag" "()Z")))
      (return-from method 0))
    (let
      ((ns (dex-invoke-interface (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;") "Ljavax/xml/stream/XMLStreamReader;" "getNamespaceURI" "()Ljava/lang/String;")))
      (return-from method
        (if
          (dex-if-nez ns)
          ns
          (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "NO_NAMESPACE" "Ljava/lang/String;"))))))
(defjava "Landroid/util/Xml$TextParser;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-invoke-direct this "Landroid/util/Xml$TextParser;" "onTag" "()Z")))
      (return-from method 0))
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/util/Xml$TextParser;" "namespaces" "Z"))
      (return-from method
        (dex-invoke-interface
          (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;")
          "Ljavax/xml/stream/XMLStreamReader;"
          "getLocalName"
          "()Ljava/lang/String;")))
    (let
      ((prefix (dex-invoke-interface (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;") "Ljavax/xml/stream/XMLStreamReader;" "getPrefix" "()Ljava/lang/String;")))
      (return-from method
        (if
          (and
            (dex-if-nez prefix)
            (not (dex-if-nez (dex-invoke-virtual prefix "Ljava/lang/String;" "isEmpty" "()Z"))))
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              prefix)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string ":"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-invoke-interface
                (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader"
                  "Ljavax/xml/stream/XMLStreamReader;")
                "Ljavax/xml/stream/XMLStreamReader;"
                "getLocalName"
                "()Ljava/lang/String;"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
          (dex-invoke-interface
            (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;")
            "Ljavax/xml/stream/XMLStreamReader;"
            "getLocalName"
            "()Ljava/lang/String;"))))))
(defjava "Landroid/util/Xml$TextParser;" "getPrefix" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-invoke-direct this "Landroid/util/Xml$TextParser;" "onTag" "()Z")))
      (return-from method 0))
    (let
      ((p (dex-invoke-interface (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;") "Ljavax/xml/stream/XMLStreamReader;" "getPrefix" "()Ljava/lang/String;")))
      (return-from method
        (if
          (and (dex-if-nez p) (not (dex-if-nez (dex-invoke-virtual p "Ljava/lang/String;" "isEmpty" "()Z"))))
          p
          0)))))
(defjava "Landroid/util/Xml$TextParser;" "isEmptyElementTag" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
        (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
          (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "parser must be on START_TAG to check for empty element"))
          %new-1)))
    (return-from method 0)))
(defjava "Landroid/util/Xml$TextParser;" "getAttributeCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eq
          (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
          (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
        (dex-invoke-interface
          (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;")
          "Ljavax/xml/stream/XMLStreamReader;"
          "getAttributeCount"
          "()I")
        -1))))
(defjava "Landroid/util/Xml$TextParser;" "getAttributeNamespace" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((ns (dex-invoke-interface (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;") "Ljavax/xml/stream/XMLStreamReader;" "getAttributeNamespace" "(I)Ljava/lang/String;" index)))
      (return-from method
        (if
          (dex-if-nez ns)
          ns
          (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "NO_NAMESPACE" "Ljava/lang/String;"))))))
(defjava "Landroid/util/Xml$TextParser;" "getAttributeName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;")
        "Ljavax/xml/stream/XMLStreamReader;"
        "getAttributeLocalName"
        "(I)Ljava/lang/String;"
        index))))
(defjava "Landroid/util/Xml$TextParser;" "getAttributePrefix" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((p (dex-invoke-interface (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;") "Ljavax/xml/stream/XMLStreamReader;" "getAttributePrefix" "(I)Ljava/lang/String;" index)))
      (return-from method
        (if
          (and (dex-if-nez p) (not (dex-if-nez (dex-invoke-virtual p "Ljava/lang/String;" "isEmpty" "()Z"))))
          p
          0)))))
(defjava "Landroid/util/Xml$TextParser;" "getAttributeType" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method (return-from method (dex-const-string "CDATA"))))
(defjava "Landroid/util/Xml$TextParser;" "isAttributeDefault" "(I)Z" :ret :jboolean :args
  ((index :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/util/Xml$TextParser;" "getAttributeValue" "(I)Ljava/lang/String;" :ret :jstring :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;")
        "Ljavax/xml/stream/XMLStreamReader;"
        "getAttributeValue"
        "(I)Ljava/lang/String;"
        index))))
(defjava "Landroid/util/Xml$TextParser;" "getAttributeValue"
  "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((namespace :jstring) (name :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
        (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IndexOutOfBoundsException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IndexOutOfBoundsException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "only START_TAG can have attributes"))
          %new-1)))
    (let*
      ((i 0))
      (block break-2
        (loop
          (unless
            (dex-if-lt i
              (dex-invoke-interface
                (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader"
                  "Ljavax/xml/stream/XMLStreamReader;")
                "Ljavax/xml/stream/XMLStreamReader;"
                "getAttributeCount"
                "()I"))
            (return-from break-2))
          (block continue-3
            (progn
              (when
                (not
                  (dex-if-nez
                    (dex-invoke-virtual name "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                      (dex-invoke-interface
                        (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader"
                          "Ljavax/xml/stream/XMLStreamReader;")
                        "Ljavax/xml/stream/XMLStreamReader;"
                        "getAttributeLocalName"
                        "(I)Ljava/lang/String;"
                        i))))
                (return-from continue-3))
              (when
                (or
                  (dex-if-eqz namespace)
                  (dex-if-nez
                    (dex-invoke-virtual namespace "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                      (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "getAttributeNamespace"
                        "(I)Ljava/lang/String;"
                        i))))
                (return-from method
                  (dex-invoke-interface
                    (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader"
                      "Ljavax/xml/stream/XMLStreamReader;")
                    "Ljavax/xml/stream/XMLStreamReader;"
                    "getAttributeValue"
                    "(I)Ljava/lang/String;"
                    i)))))
          (setq i (dex-add-int i 1)))))
    (return-from method 0)))
(defjava "Landroid/util/Xml$TextParser;" "getEventType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I"))))
(defjava "Landroid/util/Xml$TextParser;" "next" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
          (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "setInput() must be called first."))
          %new-1)))
    (when
      (dex-if-eq
        (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
        (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I"))
      (dex-iput this "Landroid/util/Xml$TextParser;" "depth" "I"
        (dex-sub-int (dex-iget this "Landroid/util/Xml$TextParser;" "depth" "I") 1)))
    (dex-iput-object this "Landroid/util/Xml$TextParser;" "text" "Ljava/lang/String;" 0)
    (dex-try
      (block break-3
        (loop
          (unless t (return-from break-3))
          (block continue-4
            (progn
              (when
                (not
                  (dex-if-nez
                    (dex-invoke-interface
                      (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader"
                        "Ljavax/xml/stream/XMLStreamReader;")
                      "Ljavax/xml/stream/XMLStreamReader;"
                      "hasNext"
                      "()Z")))
                (return-from method
                  (let
                    ((%value-5 (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I")))
                    (dex-iput this "Landroid/util/Xml$TextParser;" "event" "I" %value-5)
                    %value-5)))
              (block break-6
                (let
                  ((%switch-7 (dex-invoke-interface (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader" "Ljavax/xml/stream/XMLStreamReader;") "Ljavax/xml/stream/XMLStreamReader;" "next" "()I")))
                  (tagbody
                    (dex-sparse-switch %switch-7
                      ((1) case-8)
                      ((2) case-11)
                      ((4 12 6) case-13)
                      ((8) case-15)
                      (:default case-17))
                    case-8
                    (dex-iput this "Landroid/util/Xml$TextParser;" "depth" "I"
                      (dex-add-int (dex-iget this "Landroid/util/Xml$TextParser;" "depth" "I") 1))
                    (return-from method
                      (let
                        ((%value-10 (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I")))
                        (dex-iput this "Landroid/util/Xml$TextParser;" "event" "I" %value-10)
                        %value-10))
                    (return-from break-6)
                    case-11
                    (return-from method
                      (let
                        ((%value-12 (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I")))
                        (dex-iput this "Landroid/util/Xml$TextParser;" "event" "I" %value-12)
                        %value-12))
                    (return-from break-6)
                    case-13
                    (dex-iput-object this "Landroid/util/Xml$TextParser;" "text" "Ljava/lang/String;"
                      (dex-invoke-interface
                        (dex-iget-object this "Landroid/util/Xml$TextParser;" "reader"
                          "Ljavax/xml/stream/XMLStreamReader;")
                        "Ljavax/xml/stream/XMLStreamReader;"
                        "getText"
                        "()Ljava/lang/String;"))
                    (return-from method
                      (let
                        ((%value-14 (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "TEXT" "I")))
                        (dex-iput this "Landroid/util/Xml$TextParser;" "event" "I" %value-14)
                        %value-14))
                    (return-from break-6)
                    case-15
                    (return-from method
                      (let
                        ((%value-16 (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I")))
                        (dex-iput this "Landroid/util/Xml$TextParser;" "event" "I" %value-16)
                        %value-16))
                    (return-from break-6)
                    case-17
                    (return-from break-6))))))))
      (:catch
        ("Ljavax/xml/stream/XMLStreamException;")
        e
        (dex-throw
          (let
            ((%new-18 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
            (dex-invoke-direct %new-18 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
              "(Ljava/lang/String;Lorg/xmlpull/v1/XmlPullParser;Ljava/lang/Throwable;)V"
              (dex-invoke-virtual e "Ljavax/xml/stream/XMLStreamException;" "getMessage" "()Ljava/lang/String;")
              this
              e)
            %new-18))))))
(defjava "Landroid/util/Xml$TextParser;" "nextToken" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "next" "()I"))))
(defjava "Landroid/util/Xml$TextParser;" "require" "(ILjava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((type :jint) (namespace :jstring) (name :jstring))
  :access (:public)
  (block method
    (when
      (or
        (or
          (dex-if-ne type (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I"))
          (and
            (dex-if-nez namespace)
            (not
              (dex-if-nez
                (dex-invoke-virtual namespace "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                  (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "getNamespace"
                    "()Ljava/lang/String;"))))))
        (and
          (dex-if-nez name)
          (not
            (dex-if-nez
              (dex-invoke-virtual name "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "getName" "()Ljava/lang/String;"))))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
          (dex-invoke-direct %new-2 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "expected "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-aget-object
                  (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "TYPES" "[Ljava/lang/String;")
                  type))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "getPositionDescription"
                  "()Ljava/lang/String;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/util/Xml$TextParser;" "nextText" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
        (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
          (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
            "(Ljava/lang/String;Lorg/xmlpull/v1/XmlPullParser;Ljava/lang/Throwable;)V"
            (dex-const-string "parser must be on START_TAG to read next text")
            this
            0)
          %new-1)))
    (let
      ((e (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "next" "()I")))
      (when
        (dex-if-eq e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "TEXT" "I"))
        (let
          ((result (dex-iget-object this "Landroid/util/Xml$TextParser;" "text" "Ljava/lang/String;")))
          (when
            (dex-if-ne
              (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "next" "()I")
              (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I"))
            (dex-throw
              (let
                ((%new-3 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
                (dex-invoke-direct %new-3 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
                  "(Ljava/lang/String;Lorg/xmlpull/v1/XmlPullParser;Ljava/lang/Throwable;)V"
                  (let
                    ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "TEXT must be immediately followed by END_TAG and not "))
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-aget-object
                        (dex-sget-object "Lorg/xmlpull/v1/XmlPullParser;" "TYPES" "[Ljava/lang/String;")
                        (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")))
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;"))
                  this
                  0)
                %new-3)))
          (return-from method result)))
      (when
        (dex-if-eq e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I"))
        (return-from method (dex-const-string "")))
      (dex-throw
        (let
          ((%new-4 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
          (dex-invoke-direct %new-4 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
            "(Ljava/lang/String;Lorg/xmlpull/v1/XmlPullParser;Ljava/lang/Throwable;)V"
            (dex-const-string "parser must be on START_TAG or TEXT to read text")
            this
            0)
          %new-4)))))
(defjava "Landroid/util/Xml$TextParser;" "nextTag" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "next" "()I")
    (when
      (and
        (dex-if-eq
          (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
          (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "TEXT" "I"))
        (dex-if-nez (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "isWhitespace" "()Z")))
      (dex-invoke-virtual this "Landroid/util/Xml$TextParser;" "next" "()I"))
    (when
      (and
        (dex-if-ne
          (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
          (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
        (dex-if-ne
          (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I")
          (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Lorg/xmlpull/v1/XmlPullParserException;")))
          (dex-invoke-direct %new-1 "Lorg/xmlpull/v1/XmlPullParserException;" "<init>"
            "(Ljava/lang/String;Lorg/xmlpull/v1/XmlPullParser;Ljava/lang/Throwable;)V"
            (dex-const-string "expected start or end tag")
            this
            0)
          %new-1)))
    (return-from method (dex-iget this "Landroid/util/Xml$TextParser;" "event" "I"))))
(defjava-class "Landroid/util/Xml$TextSerializer;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/xmlpull/v1/XmlSerializer;")
  :access (:private :static :final)
  :source "android/util/Xml.java"
  :outer "Landroid/util/Xml;")
(defjava-field "Landroid/util/Xml$TextSerializer;" "INDENT" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string "http://xmlpull.org/v1/doc/features.html#indent-output"))
(defjava-field "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;" :type :jobject :access (:private))
(defjava-field "Landroid/util/Xml$TextSerializer;" "indent" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/util/Xml$TextSerializer;" "open" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/util/Xml$TextSerializer;" "afterText" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/util/Xml$TextSerializer;" "started" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/util/Xml$TextSerializer;" "depth" "I" :type :jint :access (:private))
(defjava-field "Landroid/util/Xml$TextSerializer;" "generated" "I" :type :jint :access (:private))
(defjava-field "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/util/Xml$TextSerializer;" "bindings" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/util/Xml$TextSerializer;" "pending" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/util/Xml$TextSerializer;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/util/Xml$TextSerializer;" "bindings" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/util/Xml$TextSerializer;" "pending" "Ljava/util/ArrayList;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))))
(defjava "Landroid/util/Xml$TextSerializer;" "setFeature" "(Ljava/lang/String;Z)V" :ret :void :args
  ((name :jstring) (state :jboolean))
  :access (:public)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-sget-object "Landroid/util/Xml$TextSerializer;" "INDENT" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "equals"
            "(Ljava/lang/Object;)Z"
            name)))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "unsupported feature: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                name)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "indent" "Z" state)))
(defjava "Landroid/util/Xml$TextSerializer;" "getFeature" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-nez
            (dex-invoke-virtual
              (dex-sget-object "Landroid/util/Xml$TextSerializer;" "INDENT" "Ljava/lang/String;")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              name))
          (dex-if-nez (dex-iget-boolean this "Landroid/util/Xml$TextSerializer;" "indent" "Z")))))))
(defjava "Landroid/util/Xml$TextSerializer;" "setProperty" "(Ljava/lang/String;Ljava/lang/Object;)V" :ret :void
  :args ((name :jstring) (value :jobject))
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
              (dex-const-string "unsupported property: "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              name)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/util/Xml$TextSerializer;" "getProperty" "(Ljava/lang/String;)Ljava/lang/Object;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/util/Xml$TextSerializer;" "setOutput" "(Ljava/io/OutputStream;Ljava/lang/String;)V" :ret
  :void :args
  ((os :jobject) (encoding :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz os)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "output stream can not be null"))
          %new-1)))
    (dex-invoke-virtual this "Landroid/util/Xml$TextSerializer;" "setOutput" "(Ljava/io/Writer;)V"
      (let
        ((%new-3 (dex-new-instance "Ljava/io/BufferedWriter;")))
        (dex-invoke-direct %new-3 "Ljava/io/BufferedWriter;" "<init>" "(Ljava/io/Writer;)V"
          (let
            ((%new-2 (dex-new-instance "Ljava/io/OutputStreamWriter;")))
            (dex-invoke-direct %new-2 "Ljava/io/OutputStreamWriter;" "<init>"
              "(Ljava/io/OutputStream;Ljava/nio/charset/Charset;)V"
              os
              (dex-invoke-static "Ljava/nio/charset/Charset;" "forName"
                "(Ljava/lang/String;)Ljava/nio/charset/Charset;"
                (if (dex-if-nez encoding) encoding (dex-const-string "UTF-8"))))
            %new-2))
        %new-3))))
(defjava "Landroid/util/Xml$TextSerializer;" "setOutput" "(Ljava/io/Writer;)V" :ret :void :args
  ((writer :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;" writer)
    (dex-iput this "Landroid/util/Xml$TextSerializer;" "depth" "I" 0)
    (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "open" "Z"
      (let
        ((%value-2 (let ((%value-1 0)) (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "started" "Z" %value-1) %value-1)))
        (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "afterText" "Z" %value-2)
        %value-2))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "bindings" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "pending" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")))
(defjava "Landroid/util/Xml$TextSerializer;" "startDocument" "(Ljava/lang/String;Ljava/lang/Boolean;)V" :ret
  :void :args
  ((encoding :jstring) (standalone :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "<?xml version='1.0' encoding='"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if (dex-if-nez encoding) encoding (dex-const-string "UTF-8")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "'"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez standalone)
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " standalone='"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (if (dex-if-nez standalone) (dex-const-string "yes") (dex-const-string "no")))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "'"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " ?>"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
    (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "started" "Z" 1)))
(defjava "Landroid/util/Xml$TextSerializer;" "endDocument" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (block break-1
      (loop
        (unless
          (not
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "isEmpty"
                "()Z")))
          (return-from break-1))
        (block continue-2
          (let
            ((e (dex-check-cast "[Ljava/lang/String;" (dex-invoke-virtual (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "get" "(I)Ljava/lang/Object;" (dex-sub-int (dex-invoke-virtual (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I") 1)))))
            (dex-invoke-virtual this "Landroid/util/Xml$TextSerializer;" "endTag"
              "(Ljava/lang/String;Ljava/lang/String;)Lorg/xmlpull/v1/XmlSerializer;"
              (dex-aget-object e 0)
              (dex-aget-object e 1))))))
    (dex-invoke-virtual this "Landroid/util/Xml$TextSerializer;" "flush" "()V")))
(defjava "Landroid/util/Xml$TextSerializer;" "setPrefix" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void
  :args ((prefix :jstring) (namespace :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "pending" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (let
        ((%array-1 (dex-new-array "[Ljava/lang/String;" 2)))
        (dex-aput-object %array-1 0 (if (dex-if-nez prefix) prefix (dex-const-string "")))
        (dex-aput-object %array-1 1 namespace)
        %array-1))))
(defjava "Landroid/util/Xml$TextSerializer;" "find" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((namespace :jstring))
  :access (:private)
  (block method
    (let*
      ((i (dex-sub-int (dex-invoke-virtual (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "pending" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I") 1)))
      (block break-1
        (loop
          (unless (dex-if-gez i) (return-from break-1))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-aget-object
                    (dex-check-cast "[Ljava/lang/String;"
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "pending"
                          "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "get"
                        "(I)Ljava/lang/Object;"
                        i))
                    1)
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  namespace))
              (return-from method
                (dex-aget-object
                  (dex-check-cast "[Ljava/lang/String;"
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "pending"
                        "Ljava/util/ArrayList;")
                      "Ljava/util/ArrayList;"
                      "get"
                      "(I)Ljava/lang/Object;"
                      i))
                  0))))
          (setq i (dex-sub-int i 1)))))
    (let*
      ((i-2 (dex-sub-int (dex-invoke-virtual (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "bindings" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I") 1)))
      (block break-4
        (loop
          (unless (dex-if-gez i-2) (return-from break-4))
          (block continue-5
            (when
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-aget-object
                    (dex-check-cast "[Ljava/lang/String;"
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "bindings"
                          "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "get"
                        "(I)Ljava/lang/Object;"
                        i-2))
                    1)
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  namespace))
              (return-from method
                (dex-aget-object
                  (dex-check-cast "[Ljava/lang/String;"
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "bindings"
                        "Ljava/util/ArrayList;")
                      "Ljava/util/ArrayList;"
                      "get"
                      "(I)Ljava/lang/Object;"
                      i-2))
                  0))))
          (setq i-2 (dex-sub-int i-2 1)))))
    (return-from method 0)))
(defjava "Landroid/util/Xml$TextSerializer;" "getPrefix" "(Ljava/lang/String;Z)Ljava/lang/String;" :ret
  :jstring :args
  ((namespace :jstring) (generate-prefix :jboolean))
  :access (:public)
  (block method
    (let
      ((p (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "find" "(Ljava/lang/String;)Ljava/lang/String;" namespace)))
      (when (or (dex-if-nez p) (not (dex-if-nez generate-prefix))) (return-from method p))
      (setq p
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "n"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
            (let*
              ((%old-2 (dex-iget this "Landroid/util/Xml$TextSerializer;" "generated" "I"))
                (%new-3 (dex-add-int %old-2 1)))
              (dex-iput this "Landroid/util/Xml$TextSerializer;" "generated" "I" %new-3)
              %old-2))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "pending" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        (let
          ((%array-4 (dex-new-array "[Ljava/lang/String;" 2)))
          (dex-aput-object %array-4 0 p)
          (dex-aput-object %array-4 1 namespace)
          %array-4))
      (return-from method p))))
(defjava "Landroid/util/Xml$TextSerializer;" "getDepth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/util/Xml$TextSerializer;" "depth" "I"))))
(defjava "Landroid/util/Xml$TextSerializer;" "getNamespace" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "isEmpty"
            "()Z"))
        0
        (dex-aget-object
          (dex-check-cast "[Ljava/lang/String;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "get"
              "(I)Ljava/lang/Object;"
              (dex-sub-int
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;")
                  "Ljava/util/ArrayList;"
                  "size"
                  "()I")
                1)))
          0)))))
(defjava "Landroid/util/Xml$TextSerializer;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "isEmpty"
            "()Z"))
        0
        (dex-aget-object
          (dex-check-cast "[Ljava/lang/String;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "get"
              "(I)Ljava/lang/Object;"
              (dex-sub-int
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;")
                  "Ljava/util/ArrayList;"
                  "size"
                  "()I")
                1)))
          1)))))
(defjava "Landroid/util/Xml$TextSerializer;" "qualify"
  "(Ljava/lang/String;Ljava/lang/String;Z)Ljava/lang/String;"
  :ret :jstring
  :args ((namespace :jstring) (name :jstring) (attribute :jboolean))
  :access (:private)
  (block method
    (when
      (or
        (dex-if-eqz namespace)
        (dex-if-nez (dex-invoke-virtual namespace "Ljava/lang/String;" "isEmpty" "()Z")))
      (return-from method name))
    (let
      ((p (dex-invoke-virtual this "Landroid/util/Xml$TextSerializer;" "getPrefix" "(Ljava/lang/String;Z)Ljava/lang/String;" namespace 1)))
      (when
        (and (dex-if-nez attribute) (dex-if-nez (dex-invoke-virtual p "Ljava/lang/String;" "isEmpty" "()Z")))
        (progn
          (setq p
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "n"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (let*
                  ((%old-2 (dex-iget this "Landroid/util/Xml$TextSerializer;" "generated" "I"))
                    (%new-3 (dex-add-int %old-2 1)))
                  (dex-iput this "Landroid/util/Xml$TextSerializer;" "generated" "I" %new-3)
                  %old-2))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "pending" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "add"
            "(Ljava/lang/Object;)Z"
            (let
              ((%array-4 (dex-new-array "[Ljava/lang/String;" 2)))
              (dex-aput-object %array-4 0 p)
              (dex-aput-object %array-4 1 namespace)
              %array-4))))
      (return-from method
        (if
          (dex-if-nez (dex-invoke-virtual p "Ljava/lang/String;" "isEmpty" "()Z"))
          name
          (let
            ((%builder-5 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-5 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              p)
            (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string ":"))
            (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              name)
            (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))))
(defjava "Landroid/util/Xml$TextSerializer;" "writeBindings" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (let
      ((%iterator-6 (dex-invoke-virtual (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "pending" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (b 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq b (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (progn
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
                "Ljava/io/Writer;"
                "write"
                "(Ljava/lang/String;)V"
                (let
                  ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string " xmlns"))
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (if
                      (dex-if-nez
                        (dex-invoke-virtual (dex-aget-object b 0) "Ljava/lang/String;" "isEmpty" "()Z"))
                      (dex-const-string "")
                      (let
                        ((%builder-4 (dex-new-instance "Ljava/lang/StringBuilder;")))
                        (dex-invoke-direct %builder-4 "Ljava/lang/StringBuilder;" "<init>" "()V")
                        (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-const-string ":"))
                        (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-aget-object b 0))
                        (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "toString"
                          "()Ljava/lang/String;"))))
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "=\""))
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
              (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "escape" "(Ljava/lang/String;Z)V"
                (dex-aget-object b 1)
                1)
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
                "Ljava/io/Writer;"
                "write"
                "(I)V"
                34)
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "bindings" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "add"
                "(Ljava/lang/Object;)Z"
                (let
                  ((%array-5 (dex-new-array "[Ljava/lang/String;" 3)))
                  (dex-aput-object %array-5 0 (dex-aget-object b 0))
                  (dex-aput-object %array-5 1 (dex-aget-object b 1))
                  (dex-aput-object %array-5 2
                    (dex-invoke-static "Ljava/lang/Integer;" "toString" "(I)Ljava/lang/String;"
                      (dex-iget this "Landroid/util/Xml$TextSerializer;" "depth" "I")))
                  %array-5)))))))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "pending" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")))
(defjava "Landroid/util/Xml$TextSerializer;" "closeStart" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/util/Xml$TextSerializer;" "open" "Z"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
        "Ljava/io/Writer;"
        "write"
        "(I)V"
        62))
    (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "open" "Z" 0)))
(defjava "Landroid/util/Xml$TextSerializer;" "newline" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (or
        (or
          (not (dex-if-nez (dex-iget-boolean this "Landroid/util/Xml$TextSerializer;" "indent" "Z")))
          (dex-if-nez (dex-iget-boolean this "Landroid/util/Xml$TextSerializer;" "afterText" "Z")))
        (and
          (not (dex-if-nez (dex-iget-boolean this "Landroid/util/Xml$TextSerializer;" "started" "Z")))
          (dex-if-eqz (dex-iget this "Landroid/util/Xml$TextSerializer;" "depth" "I"))))
      (return-from method))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(I)V"
      10)
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-iget this "Landroid/util/Xml$TextSerializer;" "depth" "I"))
            (return-from break-1))
          (block continue-2
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
              "Ljava/io/Writer;"
              "write"
              "(Ljava/lang/String;)V"
              (dex-const-string "  ")))
          (setq i (dex-add-int i 1)))))))
(defjava "Landroid/util/Xml$TextSerializer;" "startTag"
  "(Ljava/lang/String;Ljava/lang/String;)Lorg/xmlpull/v1/XmlSerializer;"
  :ret :jobject
  :args ((namespace :jstring) (name :jstring))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "closeStart" "()V")
    (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "newline" "()V")
    (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "started" "Z" 1)
    (let
      ((q (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "qualify" "(Ljava/lang/String;Ljava/lang/String;Z)Ljava/lang/String;" namespace name 0)))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
        "Ljava/io/Writer;"
        "write"
        "(I)V"
        60)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
        "Ljava/io/Writer;"
        "write"
        "(Ljava/lang/String;)V"
        q)
      (dex-iput this "Landroid/util/Xml$TextSerializer;" "depth" "I"
        (dex-add-int (dex-iget this "Landroid/util/Xml$TextSerializer;" "depth" "I") 1))
      (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "writeBindings" "()V")
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        (let
          ((%array-2 (dex-new-array "[Ljava/lang/String;" 3)))
          (dex-aput-object %array-2 0 namespace)
          (dex-aput-object %array-2 1 name)
          (dex-aput-object %array-2 2 q)
          %array-2))
      (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "open" "Z" 1)
      (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "afterText" "Z" 0)
      (return-from method this))))
(defjava "Landroid/util/Xml$TextSerializer;" "attribute"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Lorg/xmlpull/v1/XmlSerializer;"
  :ret :jobject
  :args ((namespace :jstring) (name :jstring) (value :jstring))
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/util/Xml$TextSerializer;" "open" "Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "illegal position for attribute"))
          %new-1)))
    (let
      ((q (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "qualify" "(Ljava/lang/String;Ljava/lang/String;Z)Ljava/lang/String;" namespace name 1)))
      (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "writeBindings" "()V")
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
        "Ljava/io/Writer;"
        "write"
        "(I)V"
        32)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
        "Ljava/io/Writer;"
        "write"
        "(Ljava/lang/String;)V"
        q)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
        "Ljava/io/Writer;"
        "write"
        "(Ljava/lang/String;)V"
        (dex-const-string "=\""))
      (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "escape" "(Ljava/lang/String;Z)V" value 1)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
        "Ljava/io/Writer;"
        "write"
        "(I)V"
        34)
      (return-from method this))))
(defjava "Landroid/util/Xml$TextSerializer;" "endTag"
  "(Ljava/lang/String;Ljava/lang/String;)Lorg/xmlpull/v1/XmlSerializer;"
  :ret :jobject
  :args ((namespace :jstring) (name :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "isEmpty"
          "()Z"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "</"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                name)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "> does not close any element"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (let
      ((e (dex-check-cast "[Ljava/lang/String;" (dex-invoke-virtual (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "remove" "(I)Ljava/lang/Object;" (dex-sub-int (dex-invoke-virtual (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "elements" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I") 1)))))
      (dex-iput this "Landroid/util/Xml$TextSerializer;" "depth" "I"
        (dex-sub-int (dex-iget this "Landroid/util/Xml$TextSerializer;" "depth" "I") 1))
      (if
        (dex-if-nez (dex-iget-boolean this "Landroid/util/Xml$TextSerializer;" "open" "Z"))
        (progn
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
            "Ljava/io/Writer;"
            "write"
            "(Ljava/lang/String;)V"
            (dex-const-string " />"))
          (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "open" "Z" 0))
        (progn
          (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "newline" "()V")
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
            "Ljava/io/Writer;"
            "write"
            "(Ljava/lang/String;)V"
            (dex-const-string "</"))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
            "Ljava/io/Writer;"
            "write"
            "(Ljava/lang/String;)V"
            (dex-aget-object e 2))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
            "Ljava/io/Writer;"
            "write"
            "(I)V"
            62)))
      (let
        ((d (dex-iget this "Landroid/util/Xml$TextSerializer;" "depth" "I")))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "bindings" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "removeIf"
          "(Ljava/util/function/Predicate;)Z"
          (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
            (:invoke-static "Landroid/util/Xml$TextSerializer;" "lambda$endTag$0" "(I[Ljava/lang/String;)Z")
            d))
        (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "afterText" "Z" 0)
        (return-from method this)))))
(defjava "Landroid/util/Xml$TextSerializer;" "text" "(Ljava/lang/String;)Lorg/xmlpull/v1/XmlSerializer;" :ret
  :jobject :args
  ((text :jstring))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "closeStart" "()V")
    (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "escape" "(Ljava/lang/String;Z)V" text 0)
    (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "afterText" "Z" 1)
    (return-from method this)))
(defjava "Landroid/util/Xml$TextSerializer;" "text" "([CII)Lorg/xmlpull/v1/XmlSerializer;" :ret :jobject :args
  ((buf :jarray) (start :jint) (len :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/util/Xml$TextSerializer;" "text"
        "(Ljava/lang/String;)Lorg/xmlpull/v1/XmlSerializer;"
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/String;")))
          (dex-invoke-direct %new-1 "Ljava/lang/String;" "<init>" "([CII)V" buf start len)
          %new-1)))))
(defjava "Landroid/util/Xml$TextSerializer;" "cdsect" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "closeStart" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "<![CDATA["))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          text)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "]]>"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
    (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "afterText" "Z" 1)))
(defjava "Landroid/util/Xml$TextSerializer;" "entityRef" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "closeStart" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "&"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          text)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ";"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
    (dex-iput-boolean this "Landroid/util/Xml$TextSerializer;" "afterText" "Z" 1)))
(defjava "Landroid/util/Xml$TextSerializer;" "processingInstruction" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "closeStart" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "<?"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          text)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "?>"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/util/Xml$TextSerializer;" "comment" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "closeStart" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "<!--"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          text)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "-->"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/util/Xml$TextSerializer;" "docdecl" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "<!DOCTYPE"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          text)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ">"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/util/Xml$TextSerializer;" "ignorableWhitespace" "(Ljava/lang/String;)V" :ret :void :args
  ((text :jstring))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "closeStart" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "write"
      "(Ljava/lang/String;)V"
      text)))
(defjava "Landroid/util/Xml$TextSerializer;" "flush" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/util/Xml$TextSerializer;" "closeStart" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
      "Ljava/io/Writer;"
      "flush"
      "()V")))
(defjava "Landroid/util/Xml$TextSerializer;" "escape" "(Ljava/lang/String;Z)V" :ret :void :args
  ((s :jstring) (attribute :jboolean))
  :access (:private)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I"))
            (return-from break-1))
          (block continue-2
            (let
              ((c (dex-invoke-virtual s "Ljava/lang/String;" "charAt" "(I)C" i)))
              (block break-3
                (let
                  ((%switch-4 c))
                  (tagbody
                    (dex-sparse-switch %switch-4
                      ((38) case-5)
                      ((60) case-6)
                      ((62) case-7)
                      ((34) case-8)
                      ((10 13 9) case-9)
                      (:default case-11))
                    case-5
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(Ljava/lang/String;)V"
                      (dex-const-string "&amp;"))
                    (return-from break-3)
                    case-6
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(Ljava/lang/String;)V"
                      (dex-const-string "&lt;"))
                    (return-from break-3)
                    case-7
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(Ljava/lang/String;)V"
                      (dex-const-string "&gt;"))
                    (return-from break-3)
                    case-8
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(Ljava/lang/String;)V"
                      (if (dex-if-nez attribute) (dex-const-string "&quot;") (dex-const-string "\"")))
                    (return-from break-3)
                    case-9
                    (if
                      (dex-if-nez attribute)
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
                        "Ljava/io/Writer;"
                        "write"
                        "(Ljava/lang/String;)V"
                        (let
                          ((%builder-10 (dex-new-instance "Ljava/lang/StringBuilder;")))
                          (dex-invoke-direct %builder-10 "Ljava/lang/StringBuilder;" "<init>" "()V")
                          (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-const-string "&#"))
                          (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "append"
                            "(I)Ljava/lang/StringBuilder;"
                            c)
                          (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-const-string ";"))
                          (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "toString"
                            "()Ljava/lang/String;")))
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
                        "Ljava/io/Writer;"
                        "write"
                        "(I)V"
                        c))
                    (return-from break-3)
                    case-11
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/util/Xml$TextSerializer;" "out" "Ljava/io/Writer;")
                      "Ljava/io/Writer;"
                      "write"
                      "(I)V"
                      c)
                    (return-from break-3))))))
          (setq i (dex-add-int i 1)))))))
(defjava "Landroid/util/Xml$TextSerializer;" "lambda$endTag$0" "(I[Ljava/lang/String;)Z" :ret :jboolean :args
  ((d :jint) (b :jarray))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (b2i
        (dex-if-gt
          (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I" (dex-aget-object b 2))
          d)))))
