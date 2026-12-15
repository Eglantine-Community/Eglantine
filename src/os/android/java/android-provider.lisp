;;;; android-provider.lisp - Java classes of android-provider, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/provider/BaseColumns;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/provider/BaseColumns.java")
(defjava-field "Landroid/provider/BaseColumns;" "_ID" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "_id"))
(defjava-field "Landroid/provider/BaseColumns;" "_COUNT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "_count"))
(defjava-class "Landroid/provider/ContactsContract;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/provider/ContactsContract.java")
(defjava-field "Landroid/provider/ContactsContract;" "AUTHORITY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "com.android.contacts"))
(defjava-field "Landroid/provider/ContactsContract;" "AUTHORITY_URI" "Landroid/net/Uri;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/provider/ContactsContract;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/ContactsContract;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/ContactsContract;" "AUTHORITY_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-const-string "content://com.android.contacts")))))
(defjava-class "Landroid/provider/ContactsContract$Contacts;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/provider/BaseColumns;")
  :access (:public :static)
  :source "android/provider/ContactsContract.java"
  :outer "Landroid/provider/ContactsContract;")
(defjava-field "Landroid/provider/ContactsContract$Contacts;" "CONTENT_URI" "Landroid/net/Uri;" :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/provider/ContactsContract$Contacts;" "CONTENT_LOOKUP_URI" "Landroid/net/Uri;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Landroid/provider/ContactsContract$Contacts;" "CONTENT_FILTER_URI" "Landroid/net/Uri;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Landroid/provider/ContactsContract$Contacts;" "CONTENT_TYPE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "vnd.android.cursor.dir/contact"))
(defjava-field "Landroid/provider/ContactsContract$Contacts;" "CONTENT_ITEM_TYPE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "vnd.android.cursor.item/contact"))
(defjava-field "Landroid/provider/ContactsContract$Contacts;" "DISPLAY_NAME" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "display_name"))
(defjava-field "Landroid/provider/ContactsContract$Contacts;" "LOOKUP_KEY" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "lookup"))
(defjava-field "Landroid/provider/ContactsContract$Contacts;" "PHOTO_ID" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "photo_id"))
(defjava-field "Landroid/provider/ContactsContract$Contacts;" "PHOTO_URI" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "photo_uri"))
(defjava-field "Landroid/provider/ContactsContract$Contacts;" "PHOTO_THUMBNAIL_URI" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "photo_thumb_uri"))
(defjava-field "Landroid/provider/ContactsContract$Contacts;" "HAS_PHONE_NUMBER" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "has_phone_number"))
(defjava "Landroid/provider/ContactsContract$Contacts;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/ContactsContract$Contacts;" "lookupContact"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;)Landroid/net/Uri;"
  :ret :jobject
  :args ((resolver :jobject) (lookup-uri :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/provider/ContactsContract$Contacts;" "openContactPhotoInputStream"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;Z)Ljava/io/InputStream;"
  :ret :jobject
  :args ((cr :jobject) (contact-uri :jobject) (prefer-highres :jboolean))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/provider/ContactsContract$Contacts;" "openContactPhotoInputStream"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;)Ljava/io/InputStream;"
  :ret :jobject
  :args ((cr :jobject) (contact-uri :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/provider/ContactsContract$Contacts;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/ContactsContract$Contacts;" "CONTENT_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "withAppendedPath"
        "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/ContactsContract;" "AUTHORITY_URI" "Landroid/net/Uri;")
        (dex-const-string "contacts")))
    (dex-sput-object "Landroid/provider/ContactsContract$Contacts;" "CONTENT_LOOKUP_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "withAppendedPath"
        "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/ContactsContract$Contacts;" "CONTENT_URI" "Landroid/net/Uri;")
        (dex-const-string "lookup")))
    (dex-sput-object "Landroid/provider/ContactsContract$Contacts;" "CONTENT_FILTER_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "withAppendedPath"
        "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/ContactsContract$Contacts;" "CONTENT_URI" "Landroid/net/Uri;")
        (dex-const-string "filter")))))
(defjava-class "Landroid/provider/DocumentsContract;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/provider/DocumentsContract.java")
(defjava-field "Landroid/provider/DocumentsContract;" "EXTRA_INITIAL_URI" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.provider.extra.INITIAL_URI"))
(defjava-field "Landroid/provider/DocumentsContract;" "METHOD_CREATE_DOCUMENT" "Ljava/lang/String;" :type
  :jstring :access
  (:static :final)
  :value (dex-const-string "android:createDocument"))
(defjava-field "Landroid/provider/DocumentsContract;" "METHOD_RENAME_DOCUMENT" "Ljava/lang/String;" :type
  :jstring :access
  (:static :final)
  :value (dex-const-string "android:renameDocument"))
(defjava-field "Landroid/provider/DocumentsContract;" "METHOD_DELETE_DOCUMENT" "Ljava/lang/String;" :type
  :jstring :access
  (:static :final)
  :value (dex-const-string "android:deleteDocument"))
(defjava-field "Landroid/provider/DocumentsContract;" "METHOD_COPY_DOCUMENT" "Ljava/lang/String;" :type
  :jstring :access
  (:static :final)
  :value (dex-const-string "android:copyDocument"))
(defjava-field "Landroid/provider/DocumentsContract;" "METHOD_MOVE_DOCUMENT" "Ljava/lang/String;" :type
  :jstring :access
  (:static :final)
  :value (dex-const-string "android:moveDocument"))
(defjava-field "Landroid/provider/DocumentsContract;" "METHOD_REMOVE_DOCUMENT" "Ljava/lang/String;" :type
  :jstring :access
  (:static :final)
  :value (dex-const-string "android:removeDocument"))
(defjava-field "Landroid/provider/DocumentsContract;" "METHOD_IS_CHILD_DOCUMENT" "Ljava/lang/String;" :type
  :jstring :access
  (:static :final)
  :value (dex-const-string "android:isChildDocument"))
(defjava-field "Landroid/provider/DocumentsContract;" "EXTRA_URI" "Ljava/lang/String;" :type :jstring :access
  (:static :final)
  :value (dex-const-string "uri"))
(defjava-field "Landroid/provider/DocumentsContract;" "EXTRA_PARENT_URI" "Ljava/lang/String;" :type :jstring
  :access (:static :final)
  :value (dex-const-string "parentUri"))
(defjava-field "Landroid/provider/DocumentsContract;" "EXTRA_TARGET_URI" "Ljava/lang/String;" :type :jstring
  :access (:static :final)
  :value (dex-const-string "android.content.extra.TARGET_URI"))
(defjava-field "Landroid/provider/DocumentsContract;" "EXTRA_RESULT" "Ljava/lang/String;" :type :jstring
  :access (:static :final)
  :value (dex-const-string "result"))
(defjava "Landroid/provider/DocumentsContract;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/DocumentsContract;" "isDocumentUri" "(Landroid/content/Context;Landroid/net/Uri;)Z"
  :ret :jboolean
  :args ((context :jobject) (uri :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (dex-if-nez uri)
            (dex-if-ge
              (dex-invoke-interface
                (dex-invoke-virtual uri "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;")
                "Ljava/util/List;"
                "size"
                "()I")
              2))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-const-string "document")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              (dex-check-cast "Ljava/lang/String;"
                (dex-invoke-interface
                  (dex-invoke-virtual uri "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;")
                  "Ljava/util/List;"
                  "get"
                  "(I)Ljava/lang/Object;"
                  0)))))))))
(defjava "Landroid/provider/DocumentsContract;" "isTreeUri" "(Landroid/net/Uri;)Z" :ret :jboolean :args
  ((uri :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (dex-if-nez uri)
            (dex-if-ge
              (dex-invoke-interface
                (dex-invoke-virtual uri "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;")
                "Ljava/util/List;"
                "size"
                "()I")
              2))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-const-string "tree")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              (dex-check-cast "Ljava/lang/String;"
                (dex-invoke-interface
                  (dex-invoke-virtual uri "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;")
                  "Ljava/util/List;"
                  "get"
                  "(I)Ljava/lang/Object;"
                  0)))))))))
(defjava "Landroid/provider/DocumentsContract;" "getDocumentId" "(Landroid/net/Uri;)Ljava/lang/String;" :ret
  :jstring :args
  ((document-uri :jobject))
  :access (:public :static)
  (block method
    (let
      ((p (dex-invoke-virtual document-uri "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;")))
      (when
        (and
          (dex-if-ge (dex-invoke-interface p "Ljava/util/List;" "size" "()I") 2)
          (dex-if-nez
            (dex-invoke-virtual
              (dex-const-string "document")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              (dex-check-cast "Ljava/lang/String;"
                (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 0)))))
        (return-from method
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 1))))
      (when
        (and
          (and
            (dex-if-ge (dex-invoke-interface p "Ljava/util/List;" "size" "()I") 4)
            (dex-if-nez
              (dex-invoke-virtual
                (dex-const-string "tree")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-check-cast "Ljava/lang/String;"
                  (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 0)))))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-const-string "document")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              (dex-check-cast "Ljava/lang/String;"
                (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 2)))))
        (return-from method
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 3))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Invalid URI: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                document-uri)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/provider/DocumentsContract;" "getTreeDocumentId" "(Landroid/net/Uri;)Ljava/lang/String;"
  :ret :jstring
  :args ((document-uri :jobject))
  :access (:public :static)
  (block method
    (let
      ((p (dex-invoke-virtual document-uri "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;")))
      (return-from method
        (if
          (dex-if-ge (dex-invoke-interface p "Ljava/util/List;" "size" "()I") 2)
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 1))
          0)))))
(defjava "Landroid/provider/DocumentsContract;" "buildRootUri"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((authority :jstring) (root-id :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-invoke-virtual
                (let
                  ((%new-1 (dex-new-instance "Landroid/net/Uri$Builder;")))
                  (dex-invoke-direct %new-1 "Landroid/net/Uri$Builder;" "<init>" "()V")
                  %new-1)
                "Landroid/net/Uri$Builder;"
                "scheme"
                "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                (dex-const-string "content"))
              "Landroid/net/Uri$Builder;"
              "authority"
              "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
              authority)
            "Landroid/net/Uri$Builder;"
            "appendPath"
            "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
            (dex-const-string "root"))
          "Landroid/net/Uri$Builder;"
          "appendPath"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          root-id)
        "Landroid/net/Uri$Builder;"
        "build"
        "()Landroid/net/Uri;"))))
(defjava "Landroid/provider/DocumentsContract;" "buildDocumentUri"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((authority :jstring) (document-id :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-invoke-virtual
                (let
                  ((%new-1 (dex-new-instance "Landroid/net/Uri$Builder;")))
                  (dex-invoke-direct %new-1 "Landroid/net/Uri$Builder;" "<init>" "()V")
                  %new-1)
                "Landroid/net/Uri$Builder;"
                "scheme"
                "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                (dex-const-string "content"))
              "Landroid/net/Uri$Builder;"
              "authority"
              "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
              authority)
            "Landroid/net/Uri$Builder;"
            "appendPath"
            "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
            (dex-const-string "document"))
          "Landroid/net/Uri$Builder;"
          "appendPath"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          document-id)
        "Landroid/net/Uri$Builder;"
        "build"
        "()Landroid/net/Uri;"))))
(defjava "Landroid/provider/DocumentsContract;" "buildDocumentUriUsingTree"
  "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((tree-uri :jobject) (document-id :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-invoke-virtual
                (dex-invoke-virtual
                  (dex-invoke-virtual
                    (let
                      ((%new-1 (dex-new-instance "Landroid/net/Uri$Builder;")))
                      (dex-invoke-direct %new-1 "Landroid/net/Uri$Builder;" "<init>" "()V")
                      %new-1)
                    "Landroid/net/Uri$Builder;"
                    "scheme"
                    "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                    (dex-const-string "content"))
                  "Landroid/net/Uri$Builder;"
                  "authority"
                  "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                  (dex-invoke-virtual tree-uri "Landroid/net/Uri;" "getAuthority" "()Ljava/lang/String;"))
                "Landroid/net/Uri$Builder;"
                "appendPath"
                "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                (dex-const-string "tree"))
              "Landroid/net/Uri$Builder;"
              "appendPath"
              "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
              (dex-invoke-static "Landroid/provider/DocumentsContract;" "getTreeDocumentId"
                "(Landroid/net/Uri;)Ljava/lang/String;"
                tree-uri))
            "Landroid/net/Uri$Builder;"
            "appendPath"
            "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
            (dex-const-string "document"))
          "Landroid/net/Uri$Builder;"
          "appendPath"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          document-id)
        "Landroid/net/Uri$Builder;"
        "build"
        "()Landroid/net/Uri;"))))
(defjava "Landroid/provider/DocumentsContract;" "buildChildDocumentsUriUsingTree"
  "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((tree-uri :jobject) (parent-document-id :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-invoke-virtual
                (dex-invoke-virtual
                  (dex-invoke-virtual
                    (dex-invoke-virtual
                      (let
                        ((%new-1 (dex-new-instance "Landroid/net/Uri$Builder;")))
                        (dex-invoke-direct %new-1 "Landroid/net/Uri$Builder;" "<init>" "()V")
                        %new-1)
                      "Landroid/net/Uri$Builder;"
                      "scheme"
                      "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                      (dex-const-string "content"))
                    "Landroid/net/Uri$Builder;"
                    "authority"
                    "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                    (dex-invoke-virtual tree-uri "Landroid/net/Uri;" "getAuthority" "()Ljava/lang/String;"))
                  "Landroid/net/Uri$Builder;"
                  "appendPath"
                  "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                  (dex-const-string "tree"))
                "Landroid/net/Uri$Builder;"
                "appendPath"
                "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                (dex-invoke-static "Landroid/provider/DocumentsContract;" "getTreeDocumentId"
                  "(Landroid/net/Uri;)Ljava/lang/String;"
                  tree-uri))
              "Landroid/net/Uri$Builder;"
              "appendPath"
              "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
              (dex-const-string "document"))
            "Landroid/net/Uri$Builder;"
            "appendPath"
            "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
            parent-document-id)
          "Landroid/net/Uri$Builder;"
          "appendPath"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          (dex-const-string "children"))
        "Landroid/net/Uri$Builder;"
        "build"
        "()Landroid/net/Uri;"))))
(defjava "Landroid/provider/DocumentsContract;" "buildChildDocumentsUri"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((authority :jstring) (parent-document-id :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-invoke-virtual
                (dex-invoke-virtual
                  (let
                    ((%new-1 (dex-new-instance "Landroid/net/Uri$Builder;")))
                    (dex-invoke-direct %new-1 "Landroid/net/Uri$Builder;" "<init>" "()V")
                    %new-1)
                  "Landroid/net/Uri$Builder;"
                  "scheme"
                  "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                  (dex-const-string "content"))
                "Landroid/net/Uri$Builder;"
                "authority"
                "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                authority)
              "Landroid/net/Uri$Builder;"
              "appendPath"
              "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
              (dex-const-string "document"))
            "Landroid/net/Uri$Builder;"
            "appendPath"
            "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
            parent-document-id)
          "Landroid/net/Uri$Builder;"
          "appendPath"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          (dex-const-string "children"))
        "Landroid/net/Uri$Builder;"
        "build"
        "()Landroid/net/Uri;"))))
(defjava "Landroid/provider/DocumentsContract;" "buildTreeDocumentUri"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((authority :jstring) (document-id :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-invoke-virtual
                (let
                  ((%new-1 (dex-new-instance "Landroid/net/Uri$Builder;")))
                  (dex-invoke-direct %new-1 "Landroid/net/Uri$Builder;" "<init>" "()V")
                  %new-1)
                "Landroid/net/Uri$Builder;"
                "scheme"
                "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
                (dex-const-string "content"))
              "Landroid/net/Uri$Builder;"
              "authority"
              "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
              authority)
            "Landroid/net/Uri$Builder;"
            "appendPath"
            "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
            (dex-const-string "tree"))
          "Landroid/net/Uri$Builder;"
          "appendPath"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          document-id)
        "Landroid/net/Uri$Builder;"
        "build"
        "()Landroid/net/Uri;"))))
(defjava "Landroid/provider/DocumentsContract;" "call"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
  :ret :jobject
  :args ((content :jobject) (uri :jobject) (method :jstring) (in :jobject))
  :access (:private :static)
  (block method
    (dex-try
      (return-from method
        (dex-invoke-virtual content "Landroid/content/ContentResolver;" "call"
          "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
          (dex-invoke-virtual uri "Landroid/net/Uri;" "getAuthority" "()Ljava/lang/String;")
          method
          0
          in))
      (:catch
        ("Ljava/lang/IllegalArgumentException;" "Ljava/lang/UnsupportedOperationException;"
          "Ljava/lang/IllegalStateException;")
        e
        (dex-invoke-static "Landroid/util/Log;" "w"
          "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
          (dex-const-string "DocumentsContract")
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "Failed "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              method)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " on "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
              uri)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
          e)
        (return-from method 0)))))
(defjava "Landroid/provider/DocumentsContract;" "uriOf" "(Landroid/os/Bundle;)Landroid/net/Uri;" :ret :jobject
  :args ((out :jobject))
  :access (:private :static)
  (block method
    (return-from method
      (if
        (dex-if-nez out)
        (dex-check-cast "Landroid/net/Uri;"
          (dex-invoke-virtual out "Landroid/os/Bundle;" "getParcelable"
            "(Ljava/lang/String;)Landroid/os/Parcelable;"
            (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI" "Ljava/lang/String;")))
        0))))
(defjava "Landroid/provider/DocumentsContract;" "createDocument"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((content :jobject) (parent-document-uri :jobject) (mime-type :jstring) (display-name :jstring))
  :access (:public :static)
  (block method
    (let
      ((in (let ((%new-1 (dex-new-instance "Landroid/os/Bundle;"))) (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putParcelable"
        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI" "Ljava/lang/String;")
        parent-document-uri)
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putString" "(Ljava/lang/String;Ljava/lang/String;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract$Document;" "COLUMN_MIME_TYPE"
          "Ljava/lang/String;")
        mime-type)
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putString" "(Ljava/lang/String;Ljava/lang/String;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract$Document;" "COLUMN_DISPLAY_NAME"
          "Ljava/lang/String;")
        display-name)
      (return-from method
        (dex-invoke-static "Landroid/provider/DocumentsContract;" "uriOf"
          "(Landroid/os/Bundle;)Landroid/net/Uri;"
          (dex-invoke-static "Landroid/provider/DocumentsContract;" "call"
            "(Landroid/content/ContentResolver;Landroid/net/Uri;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
            content
            parent-document-uri
            (dex-sget-object "Landroid/provider/DocumentsContract;" "METHOD_CREATE_DOCUMENT"
              "Ljava/lang/String;")
            in))))))
(defjava "Landroid/provider/DocumentsContract;" "renameDocument"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((content :jobject) (document-uri :jobject) (display-name :jstring))
  :access (:public :static)
  (block method
    (let
      ((in (let ((%new-1 (dex-new-instance "Landroid/os/Bundle;"))) (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putParcelable"
        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI" "Ljava/lang/String;")
        document-uri)
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putString" "(Ljava/lang/String;Ljava/lang/String;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract$Document;" "COLUMN_DISPLAY_NAME"
          "Ljava/lang/String;")
        display-name)
      (let
        ((out (dex-invoke-static "Landroid/provider/DocumentsContract;" "call" "(Landroid/content/ContentResolver;Landroid/net/Uri;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;" content document-uri (dex-sget-object "Landroid/provider/DocumentsContract;" "METHOD_RENAME_DOCUMENT" "Ljava/lang/String;") in)))
        (when (dex-if-eqz out) (return-from method 0))
        (let
          ((renamed (dex-invoke-static "Landroid/provider/DocumentsContract;" "uriOf" "(Landroid/os/Bundle;)Landroid/net/Uri;" out)))
          (return-from method (if (dex-if-nez renamed) renamed document-uri)))))))
(defjava "Landroid/provider/DocumentsContract;" "deleteDocument"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;)Z"
  :ret :jboolean
  :args ((content :jobject) (document-uri :jobject))
  :access (:public :static)
  (block method
    (let
      ((in (let ((%new-1 (dex-new-instance "Landroid/os/Bundle;"))) (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putParcelable"
        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI" "Ljava/lang/String;")
        document-uri)
      (return-from method
        (b2i
          (dex-if-nez
            (dex-invoke-static "Landroid/provider/DocumentsContract;" "call"
              "(Landroid/content/ContentResolver;Landroid/net/Uri;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
              content
              document-uri
              (dex-sget-object "Landroid/provider/DocumentsContract;" "METHOD_DELETE_DOCUMENT"
                "Ljava/lang/String;")
              in)))))))
(defjava "Landroid/provider/DocumentsContract;" "removeDocument"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;Landroid/net/Uri;)Z"
  :ret :jboolean
  :args ((content :jobject) (document-uri :jobject) (parent-document-uri :jobject))
  :access (:public :static)
  (block method
    (let
      ((in (let ((%new-1 (dex-new-instance "Landroid/os/Bundle;"))) (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putParcelable"
        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI" "Ljava/lang/String;")
        document-uri)
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putParcelable"
        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_PARENT_URI" "Ljava/lang/String;")
        parent-document-uri)
      (return-from method
        (b2i
          (dex-if-nez
            (dex-invoke-static "Landroid/provider/DocumentsContract;" "call"
              "(Landroid/content/ContentResolver;Landroid/net/Uri;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
              content
              document-uri
              (dex-sget-object "Landroid/provider/DocumentsContract;" "METHOD_REMOVE_DOCUMENT"
                "Ljava/lang/String;")
              in)))))))
(defjava "Landroid/provider/DocumentsContract;" "copyDocument"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;Landroid/net/Uri;)Landroid/net/Uri;"
  :ret :jobject
  :args ((content :jobject) (source-document-uri :jobject) (target-parent-document-uri :jobject))
  :access (:public :static)
  (block method
    (let
      ((in (let ((%new-1 (dex-new-instance "Landroid/os/Bundle;"))) (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putParcelable"
        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI" "Ljava/lang/String;")
        source-document-uri)
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putParcelable"
        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_TARGET_URI" "Ljava/lang/String;")
        target-parent-document-uri)
      (return-from method
        (dex-invoke-static "Landroid/provider/DocumentsContract;" "uriOf"
          "(Landroid/os/Bundle;)Landroid/net/Uri;"
          (dex-invoke-static "Landroid/provider/DocumentsContract;" "call"
            "(Landroid/content/ContentResolver;Landroid/net/Uri;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
            content
            source-document-uri
            (dex-sget-object "Landroid/provider/DocumentsContract;" "METHOD_COPY_DOCUMENT" "Ljava/lang/String;")
            in))))))
(defjava "Landroid/provider/DocumentsContract;" "moveDocument"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;Landroid/net/Uri;Landroid/net/Uri;)Landroid/net/Uri;"
  :ret :jobject
  :args ((content :jobject)
          (source-document-uri :jobject)
          (source-parent-document-uri :jobject)
          (target-parent-document-uri :jobject))
  :access (:public :static)
  (block method
    (let
      ((in (let ((%new-1 (dex-new-instance "Landroid/os/Bundle;"))) (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putParcelable"
        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI" "Ljava/lang/String;")
        source-document-uri)
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putParcelable"
        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_PARENT_URI" "Ljava/lang/String;")
        source-parent-document-uri)
      (dex-invoke-virtual in "Landroid/os/Bundle;" "putParcelable"
        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
        (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_TARGET_URI" "Ljava/lang/String;")
        target-parent-document-uri)
      (return-from method
        (dex-invoke-static "Landroid/provider/DocumentsContract;" "uriOf"
          "(Landroid/os/Bundle;)Landroid/net/Uri;"
          (dex-invoke-static "Landroid/provider/DocumentsContract;" "call"
            "(Landroid/content/ContentResolver;Landroid/net/Uri;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
            content
            source-document-uri
            (dex-sget-object "Landroid/provider/DocumentsContract;" "METHOD_MOVE_DOCUMENT" "Ljava/lang/String;")
            in))))))
(defjava "Landroid/provider/DocumentsContract;" "buildDocumentUriMaybeUsingTree"
  "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((base :jobject) (document-id :jstring))
  :access (:static)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-static "Landroid/provider/DocumentsContract;" "isTreeUri" "(Landroid/net/Uri;)Z" base))
        (dex-invoke-static "Landroid/provider/DocumentsContract;" "buildDocumentUriUsingTree"
          "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
          base
          document-id)
        (dex-invoke-static "Landroid/provider/DocumentsContract;" "buildDocumentUri"
          "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
          (dex-invoke-virtual base "Landroid/net/Uri;" "getAuthority" "()Ljava/lang/String;")
          document-id)))))
(defjava-class "Landroid/provider/DocumentsContract$Document;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/provider/DocumentsContract.java"
  :outer "Landroid/provider/DocumentsContract;")
(defjava-field "Landroid/provider/DocumentsContract$Document;" "COLUMN_DOCUMENT_ID" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "document_id"))
(defjava-field "Landroid/provider/DocumentsContract$Document;" "COLUMN_MIME_TYPE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "mime_type"))
(defjava-field "Landroid/provider/DocumentsContract$Document;" "COLUMN_DISPLAY_NAME" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "_display_name"))
(defjava-field "Landroid/provider/DocumentsContract$Document;" "COLUMN_LAST_MODIFIED" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "last_modified"))
(defjava-field "Landroid/provider/DocumentsContract$Document;" "COLUMN_FLAGS" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "flags"))
(defjava-field "Landroid/provider/DocumentsContract$Document;" "COLUMN_SIZE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "_size"))
(defjava-field "Landroid/provider/DocumentsContract$Document;" "MIME_TYPE_DIR" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "vnd.android.document/directory"))
(defjava "Landroid/provider/DocumentsContract$Document;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/provider/DocumentsProvider;" :super "Landroid/content/ContentProvider;" :access
  (:public :abstract)
  :source "android/provider/DocumentsProvider.java")
(defjava "Landroid/provider/DocumentsProvider;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/content/ContentProvider;" "<init>" "()V")))
(defjava "Landroid/provider/DocumentsProvider;" "queryRoots" "([Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((projection :jarray))
  :access (:public :abstract))
(defjava "Landroid/provider/DocumentsProvider;" "queryDocument"
  "(Ljava/lang/String;[Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((document-id :jstring) (projection :jarray))
  :access (:public :abstract))
(defjava "Landroid/provider/DocumentsProvider;" "queryChildDocuments"
  "(Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((parent-document-id :jstring) (projection :jarray) (sort-order :jstring))
  :access (:public :abstract))
(defjava "Landroid/provider/DocumentsProvider;" "queryChildDocuments"
  "(Ljava/lang/String;[Ljava/lang/String;Landroid/os/Bundle;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((parent-document-id :jstring) (projection :jarray) (query-args :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "queryChildDocuments"
        "(Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
        parent-document-id
        projection
        (if
          (dex-if-nez query-args)
          (dex-invoke-virtual query-args "Landroid/os/Bundle;" "getString"
            "(Ljava/lang/String;)Ljava/lang/String;"
            (dex-const-string "android:query-arg-sql-sort-order"))
          0)))))
(defjava "Landroid/provider/DocumentsProvider;" "openDocument"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ((document-id :jstring) (mode :jstring) (signal :jobject))
  :access (:public :abstract))
(defjava "Landroid/provider/DocumentsProvider;" "queryRecentDocuments"
  "(Ljava/lang/String;[Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((root-id :jstring) (projection :jarray))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Recent not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "querySearchDocuments"
  "(Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((root-id :jstring) (query :jstring) (projection :jarray))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Search not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "isChildDocument" "(Ljava/lang/String;Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((parent-document-id :jstring) (document-id :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/provider/DocumentsProvider;" "createDocument"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((parent-document-id :jstring) (mime-type :jstring) (display-name :jstring))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Create not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "renameDocument"
  "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((document-id :jstring) (display-name :jstring))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Rename not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "deleteDocument" "(Ljava/lang/String;)V" :ret :void :args
  ((document-id :jstring))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Delete not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "copyDocument"
  "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((source-document-id :jstring) (target-parent-document-id :jstring))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Copy not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "moveDocument"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((source-document-id :jstring)
          (source-parent-document-id :jstring)
          (target-parent-document-id :jstring))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Move not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "removeDocument" "(Ljava/lang/String;Ljava/lang/String;)V" :ret
  :void :args
  ((document-id :jstring) (parent-document-id :jstring))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Remove not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "openDocumentThumbnail"
  "(Ljava/lang/String;Landroid/graphics/Point;Landroid/os/CancellationSignal;)Landroid/content/res/AssetFileDescriptor;"
  :ret :jobject
  :args ((document-id :jstring) (size-hint :jobject) (signal :jobject))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Thumbnails not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "getDocumentType" "(Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((document-id :jstring))
  :access (:public)
  (block method
    (dex-try-with
      ((c (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "queryDocument" "(Ljava/lang/String;[Ljava/lang/String;)Landroid/database/Cursor;" document-id 0)))
      (when
        (and
          (dex-if-nez c)
          (dex-if-nez (dex-invoke-interface c "Landroid/database/Cursor;" "moveToFirst" "()Z")))
        (let
          ((i (dex-invoke-interface c "Landroid/database/Cursor;" "getColumnIndex" "(Ljava/lang/String;)I" (dex-sget-object "Landroid/provider/DocumentsContract$Document;" "COLUMN_MIME_TYPE" "Ljava/lang/String;"))))
          (return-from method
            (if
              (dex-if-gez i)
              (dex-invoke-interface c "Landroid/database/Cursor;" "getString" "(I)Ljava/lang/String;" i)
              0)))))
    (return-from method 0)))
(defjava "Landroid/provider/DocumentsProvider;" "documentOf" "(Landroid/net/Uri;)Ljava/lang/String;" :ret
  :jstring :args
  ((uri :jobject))
  :access (:private :static)
  (block method
    (let
      ((p (dex-invoke-virtual uri "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;")))
      (when
        (and
          (dex-if-ge (dex-invoke-interface p "Ljava/util/List;" "size" "()I") 2)
          (dex-if-nez
            (dex-invoke-virtual
              (dex-const-string "document")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              (dex-check-cast "Ljava/lang/String;"
                (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 0)))))
        (return-from method
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 1))))
      (when
        (and
          (and
            (dex-if-ge (dex-invoke-interface p "Ljava/util/List;" "size" "()I") 4)
            (dex-if-nez
              (dex-invoke-virtual
                (dex-const-string "tree")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-check-cast "Ljava/lang/String;"
                  (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 0)))))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-const-string "document")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              (dex-check-cast "Ljava/lang/String;"
                (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 2)))))
        (return-from method
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 3))))
      (when
        (and
          (dex-if-eq (dex-invoke-interface p "Ljava/util/List;" "size" "()I") 2)
          (dex-if-nez
            (dex-invoke-virtual
              (dex-const-string "tree")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              (dex-check-cast "Ljava/lang/String;"
                (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 0)))))
        (return-from method
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 1))))
      (return-from method 0))))
(defjava "Landroid/provider/DocumentsProvider;" "children" "(Landroid/net/Uri;)Z" :ret :jboolean :args
  ((uri :jobject))
  :access (:private :static)
  (block method
    (let
      ((p (dex-invoke-virtual uri "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;")))
      (return-from method
        (b2i
          (and
            (not (dex-if-nez (dex-invoke-interface p "Ljava/util/List;" "isEmpty" "()Z")))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-const-string "children")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-check-cast "Ljava/lang/String;"
                  (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;"
                    (dex-sub-int (dex-invoke-interface p "Ljava/util/List;" "size" "()I") 1)))))))))))
(defjava "Landroid/provider/DocumentsProvider;" "query"
  "(Landroid/net/Uri;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((uri :jobject)
          (projection :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (sort-order :jstring))
  :access (:public :final)
  (block method
    (dex-try
      (let
        ((p (dex-invoke-virtual uri "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;")))
        (when
          (and
            (dex-if-eq (dex-invoke-interface p "Ljava/util/List;" "size" "()I") 1)
            (dex-if-nez
              (dex-invoke-virtual
                (dex-const-string "root")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-check-cast "Ljava/lang/String;"
                  (dex-invoke-interface p "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 0)))))
          (return-from method
            (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "queryRoots"
              "([Ljava/lang/String;)Landroid/database/Cursor;"
              projection)))
        (let
          ((document (dex-invoke-static "Landroid/provider/DocumentsProvider;" "documentOf" "(Landroid/net/Uri;)Ljava/lang/String;" uri)))
          (when
            (dex-if-eqz document)
            (dex-throw
              (let
                ((%new-2 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
                (dex-invoke-direct %new-2 "Ljava/lang/UnsupportedOperationException;" "<init>"
                  "(Ljava/lang/String;)V"
                  (let
                    ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "Unsupported Uri "))
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                      uri)
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;")))
                %new-2)))
          (return-from method
            (if
              (dex-if-nez
                (dex-invoke-static "Landroid/provider/DocumentsProvider;" "children" "(Landroid/net/Uri;)Z" uri))
              (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "queryChildDocuments"
                "(Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
                document
                projection
                sort-order)
              (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "queryDocument"
                "(Ljava/lang/String;[Ljava/lang/String;)Landroid/database/Cursor;"
                document
                projection)))))
      (:catch
        ("Ljava/io/FileNotFoundException;")
        e
        (dex-invoke-static "Landroid/util/Log;" "w"
          "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
          (dex-const-string "DocumentsProvider")
          (dex-const-string "Failed during query")
          e)
        (return-from method 0)))))
(defjava "Landroid/provider/DocumentsProvider;" "getType" "(Landroid/net/Uri;)Ljava/lang/String;" :ret :jstring
  :args ((uri :jobject))
  :access (:public :final)
  (block method
    (let
      ((document (dex-invoke-static "Landroid/provider/DocumentsProvider;" "documentOf" "(Landroid/net/Uri;)Ljava/lang/String;" uri)))
      (when
        (or
          (dex-if-eqz document)
          (dex-if-nez
            (dex-invoke-static "Landroid/provider/DocumentsProvider;" "children" "(Landroid/net/Uri;)Z" uri)))
        (return-from method 0))
      (dex-try
        (return-from method
          (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "getDocumentType"
            "(Ljava/lang/String;)Ljava/lang/String;"
            document))
        (:catch ("Ljava/io/FileNotFoundException;") e (return-from method 0))))))
(defjava "Landroid/provider/DocumentsProvider;" "call"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
  :ret :jobject
  :args ((method :jstring) (arg :jstring) (extras :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz method)
        (not
          (dex-if-nez
            (dex-invoke-virtual method "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "android:")))))
      (return-from method
        (dex-invoke-super this "Landroid/content/ContentProvider;" "call"
          "(Ljava/lang/String;Ljava/lang/String;Landroid/os/Bundle;)Landroid/os/Bundle;"
          method
          arg
          extras)))
    (dex-try
      (let
        ((uri (if (dex-if-nez extras) (dex-check-cast "Landroid/net/Uri;" (dex-invoke-virtual extras "Landroid/os/Bundle;" "getParcelable" "(Ljava/lang/String;)Landroid/os/Parcelable;" (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI" "Ljava/lang/String;"))) 0)))
        (let
          ((id (if (dex-if-nez uri) (dex-invoke-static "Landroid/provider/DocumentsProvider;" "documentOf" "(Landroid/net/Uri;)Ljava/lang/String;" uri) 0)))
          (let
            ((out (let ((%new-1 (dex-new-instance "Landroid/os/Bundle;"))) (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V") %new-1)))
            (block break-2
              (let
                ((%switch-3 method))
                (tagbody
                  (dex-string-switch %switch-3
                    (("android:createDocument") case-4)
                    (("android:renameDocument") case-5)
                    (("android:deleteDocument") case-6)
                    (("android:removeDocument") case-7)
                    (("android:copyDocument") case-8)
                    (("android:moveDocument") case-9)
                    (:default case-10))
                  case-4
                  (let
                    ((made (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "createDocument" "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" id (dex-invoke-virtual extras "Landroid/os/Bundle;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/provider/DocumentsContract$Document;" "COLUMN_MIME_TYPE" "Ljava/lang/String;")) (dex-invoke-virtual extras "Landroid/os/Bundle;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/provider/DocumentsContract$Document;" "COLUMN_DISPLAY_NAME" "Ljava/lang/String;")))))
                    (when (dex-if-eqz made) (return-from method 0))
                    (dex-invoke-virtual out "Landroid/os/Bundle;" "putParcelable"
                      "(Ljava/lang/String;Landroid/os/Parcelable;)V"
                      (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI" "Ljava/lang/String;")
                      (dex-invoke-static "Landroid/provider/DocumentsContract;"
                        "buildDocumentUriMaybeUsingTree"
                        "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
                        uri
                        made)))
                  (return-from break-2)
                  case-5
                  (let
                    ((renamed (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "renameDocument" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" id (dex-invoke-virtual extras "Landroid/os/Bundle;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/provider/DocumentsContract$Document;" "COLUMN_DISPLAY_NAME" "Ljava/lang/String;")))))
                    (when
                      (dex-if-nez renamed)
                      (dex-invoke-virtual out "Landroid/os/Bundle;" "putParcelable"
                        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
                        (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI"
                          "Ljava/lang/String;")
                        (dex-invoke-static "Landroid/provider/DocumentsContract;"
                          "buildDocumentUriMaybeUsingTree"
                          "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
                          uri
                          renamed))))
                  (return-from break-2)
                  case-6
                  (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "deleteDocument"
                    "(Ljava/lang/String;)V"
                    id)
                  (return-from break-2)
                  case-7
                  (let
                    ((parent (dex-check-cast "Landroid/net/Uri;" (dex-invoke-virtual extras "Landroid/os/Bundle;" "getParcelable" "(Ljava/lang/String;)Landroid/os/Parcelable;" (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_PARENT_URI" "Ljava/lang/String;")))))
                    (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "removeDocument"
                      "(Ljava/lang/String;Ljava/lang/String;)V"
                      id
                      (dex-invoke-static "Landroid/provider/DocumentsProvider;" "documentOf"
                        "(Landroid/net/Uri;)Ljava/lang/String;"
                        parent)))
                  (return-from break-2)
                  case-8
                  (let
                    ((target (dex-check-cast "Landroid/net/Uri;" (dex-invoke-virtual extras "Landroid/os/Bundle;" "getParcelable" "(Ljava/lang/String;)Landroid/os/Parcelable;" (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_TARGET_URI" "Ljava/lang/String;")))))
                    (let
                      ((copied (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "copyDocument" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" id (dex-invoke-static "Landroid/provider/DocumentsProvider;" "documentOf" "(Landroid/net/Uri;)Ljava/lang/String;" target))))
                      (when
                        (dex-if-nez copied)
                        (dex-invoke-virtual out "Landroid/os/Bundle;" "putParcelable"
                          "(Ljava/lang/String;Landroid/os/Parcelable;)V"
                          (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI"
                            "Ljava/lang/String;")
                          (dex-invoke-static "Landroid/provider/DocumentsContract;"
                            "buildDocumentUriMaybeUsingTree"
                            "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
                            target
                            copied)))))
                  (return-from break-2)
                  case-9
                  (let
                    ((parent-2 (dex-check-cast "Landroid/net/Uri;" (dex-invoke-virtual extras "Landroid/os/Bundle;" "getParcelable" "(Ljava/lang/String;)Landroid/os/Parcelable;" (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_PARENT_URI" "Ljava/lang/String;")))))
                    (let
                      ((target-2 (dex-check-cast "Landroid/net/Uri;" (dex-invoke-virtual extras "Landroid/os/Bundle;" "getParcelable" "(Ljava/lang/String;)Landroid/os/Parcelable;" (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_TARGET_URI" "Ljava/lang/String;")))))
                      (let
                        ((moved (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "moveDocument" "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" id (dex-invoke-static "Landroid/provider/DocumentsProvider;" "documentOf" "(Landroid/net/Uri;)Ljava/lang/String;" parent-2) (dex-invoke-static "Landroid/provider/DocumentsProvider;" "documentOf" "(Landroid/net/Uri;)Ljava/lang/String;" target-2))))
                        (when
                          (dex-if-nez moved)
                          (dex-invoke-virtual out "Landroid/os/Bundle;" "putParcelable"
                            "(Ljava/lang/String;Landroid/os/Parcelable;)V"
                            (dex-sget-object "Landroid/provider/DocumentsContract;" "EXTRA_URI"
                              "Ljava/lang/String;")
                            (dex-invoke-static "Landroid/provider/DocumentsContract;"
                              "buildDocumentUriMaybeUsingTree"
                              "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;"
                              target-2
                              moved))))))
                  (return-from break-2)
                  case-10
                  (dex-throw
                    (let
                      ((%new-12 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
                      (dex-invoke-direct %new-12 "Ljava/lang/UnsupportedOperationException;" "<init>"
                        "(Ljava/lang/String;)V"
                        (let
                          ((%builder-11 (dex-new-instance "Ljava/lang/StringBuilder;")))
                          (dex-invoke-direct %builder-11 "Ljava/lang/StringBuilder;" "<init>" "()V")
                          (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-const-string "Method not supported "))
                          (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            method)
                          (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "toString"
                            "()Ljava/lang/String;")))
                      %new-12))
                  (return-from break-2))))
            (return-from method out))))
      (:catch
        ("Ljava/io/FileNotFoundException;")
        e
        (dex-throw
          (let
            ((%new-14 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-14 "Ljava/lang/IllegalStateException;" "<init>"
              "(Ljava/lang/String;Ljava/lang/Throwable;)V"
              (let
                ((%builder-13 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-13 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-13 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Failed call "))
                (dex-invoke-virtual %builder-13 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  method)
                (dex-invoke-virtual %builder-13 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
              e)
            %new-14))))))
(defjava "Landroid/provider/DocumentsProvider;" "insert"
  "(Landroid/net/Uri;Landroid/content/ContentValues;)Landroid/net/Uri;"
  :ret :jobject
  :args ((uri :jobject) (values :jobject))
  :access (:public :final)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Insert not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "delete"
  "(Landroid/net/Uri;Ljava/lang/String;[Ljava/lang/String;)I"
  :ret :jint
  :args ((uri :jobject) (selection :jstring) (selection-args :jarray))
  :access (:public :final)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Delete not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "update"
  "(Landroid/net/Uri;Landroid/content/ContentValues;Ljava/lang/String;[Ljava/lang/String;)I"
  :ret :jint
  :args ((uri :jobject) (values :jobject) (selection :jstring) (selection-args :jarray))
  :access (:public :final)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Update not supported"))
        %new-1))))
(defjava "Landroid/provider/DocumentsProvider;" "openFile"
  "(Landroid/net/Uri;Ljava/lang/String;)Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ((uri :jobject) (mode :jstring))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "openFile"
        "(Landroid/net/Uri;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/os/ParcelFileDescriptor;"
        uri
        mode
        0))))
(defjava "Landroid/provider/DocumentsProvider;" "openFile"
  "(Landroid/net/Uri;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ((uri :jobject) (mode :jstring) (signal :jobject))
  :access (:public :final)
  (block method
    (let
      ((document (dex-invoke-static "Landroid/provider/DocumentsProvider;" "documentOf" "(Landroid/net/Uri;)Ljava/lang/String;" uri)))
      (when
        (dex-if-eqz document)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/io/FileNotFoundException;")))
            (dex-invoke-direct %new-2 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "No document in "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  uri)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-invoke-virtual this "Landroid/provider/DocumentsProvider;" "openDocument"
          "(Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/os/ParcelFileDescriptor;"
          document
          mode
          signal)))))
(defjava-class "Landroid/provider/MediaStore;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/provider/MediaStore.java")
(defjava-field "Landroid/provider/MediaStore;" "AUTHORITY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "media"))
(defjava-field "Landroid/provider/MediaStore;" "AUTHORITY_URI" "Landroid/net/Uri;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/provider/MediaStore;" "VOLUME_INTERNAL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "internal"))
(defjava-field "Landroid/provider/MediaStore;" "VOLUME_EXTERNAL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "external"))
(defjava-field "Landroid/provider/MediaStore;" "VOLUME_EXTERNAL_PRIMARY" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "external_primary"))
(defjava-field "Landroid/provider/MediaStore;" "ACTION_IMAGE_CAPTURE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.action.IMAGE_CAPTURE"))
(defjava-field "Landroid/provider/MediaStore;" "ACTION_VIDEO_CAPTURE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.media.action.VIDEO_CAPTURE"))
(defjava-field "Landroid/provider/MediaStore;" "ACTION_PICK_IMAGES" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.provider.action.PICK_IMAGES"))
(defjava-field "Landroid/provider/MediaStore;" "EXTRA_OUTPUT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "output"))
(defjava-field "Landroid/provider/MediaStore;" "EXTRA_PICK_IMAGES_MAX" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.provider.extra.PICK_IMAGES_MAX"))
(defjava "Landroid/provider/MediaStore;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/MediaStore;" "getExternalVolumeNames" "(Landroid/content/Context;)Ljava/util/Set;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Set;" "of" "(Ljava/lang/Object;)Ljava/util/Set;"
        (dex-sget-object "Landroid/provider/MediaStore;" "VOLUME_EXTERNAL_PRIMARY" "Ljava/lang/String;")))))
(defjava "Landroid/provider/MediaStore;" "getPickImagesMaxLimit" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method (return-from method 100)))
(defjava "Landroid/provider/MediaStore;" "setIncludePending" "(Landroid/net/Uri;)Landroid/net/Uri;" :ret
  :jobject :args
  ((uri :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual uri "Landroid/net/Uri;" "buildUpon" "()Landroid/net/Uri$Builder;")
          "Landroid/net/Uri$Builder;"
          "appendQueryParameter"
          "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri$Builder;"
          (dex-const-string "includePending")
          (dex-const-string "1"))
        "Landroid/net/Uri$Builder;"
        "build"
        "()Landroid/net/Uri;"))))
(defjava "Landroid/provider/MediaStore;" "uri" "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;" :ret
  :jobject :args
  ((volume :jstring) (path :jstring))
  :access (:private :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "content://media/"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            volume)
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "/"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            path)
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava "Landroid/provider/MediaStore;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/MediaStore;" "AUTHORITY_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-const-string "content://media")))))
(defjava-class "Landroid/provider/MediaStore$MediaColumns;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/provider/BaseColumns;")
  :access (:public :static :abstract :interface)
  :source "android/provider/MediaStore.java"
  :outer "Landroid/provider/MediaStore;")
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "DATA" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "_data"))
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "SIZE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "_size"))
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "DISPLAY_NAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "_display_name"))
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "TITLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "title"))
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "DATE_ADDED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "date_added"))
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "DATE_MODIFIED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "date_modified"))
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "MIME_TYPE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "mime_type"))
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "WIDTH" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "width"))
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "HEIGHT" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "height"))
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "RELATIVE_PATH" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "relative_path"))
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "IS_PENDING" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "is_pending"))
(defjava-field "Landroid/provider/MediaStore$MediaColumns;" "DURATION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "duration"))
(defjava-class "Landroid/provider/MediaStore$Files;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/provider/MediaStore.java"
  :outer "Landroid/provider/MediaStore;")
(defjava "Landroid/provider/MediaStore$Files;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/MediaStore$Files;" "getContentUri" "(Ljava/lang/String;)Landroid/net/Uri;" :ret
  :jobject :args
  ((volume-name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/MediaStore;" "uri"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
        volume-name
        (dex-const-string "file")))))
(defjava-class "Landroid/provider/MediaStore$Audio;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/provider/MediaStore.java"
  :outer "Landroid/provider/MediaStore;")
(defjava "Landroid/provider/MediaStore$Audio;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/provider/MediaStore$Audio$Media;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/provider/MediaStore$MediaColumns;")
  :access (:public :static :final)
  :source "android/provider/MediaStore.java"
  :outer "Landroid/provider/MediaStore$Audio;")
(defjava-field "Landroid/provider/MediaStore$Audio$Media;" "INTERNAL_CONTENT_URI" "Landroid/net/Uri;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Landroid/provider/MediaStore$Audio$Media;" "EXTERNAL_CONTENT_URI" "Landroid/net/Uri;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/provider/MediaStore$Audio$Media;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/MediaStore$Audio$Media;" "getContentUri" "(Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((volume-name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/MediaStore;" "uri"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
        volume-name
        (dex-const-string "audio/media")))))
(defjava "Landroid/provider/MediaStore$Audio$Media;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/MediaStore$Audio$Media;" "INTERNAL_CONTENT_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/provider/MediaStore$Audio$Media;" "getContentUri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/MediaStore;" "VOLUME_INTERNAL" "Ljava/lang/String;")))
    (dex-sput-object "Landroid/provider/MediaStore$Audio$Media;" "EXTERNAL_CONTENT_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/provider/MediaStore$Audio$Media;" "getContentUri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/MediaStore;" "VOLUME_EXTERNAL" "Ljava/lang/String;")))))
(defjava-class "Landroid/provider/MediaStore$Images;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/provider/MediaStore.java"
  :outer "Landroid/provider/MediaStore;")
(defjava "Landroid/provider/MediaStore$Images;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/provider/MediaStore$Images$Media;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/provider/MediaStore$MediaColumns;")
  :access (:public :static :final)
  :source "android/provider/MediaStore.java"
  :outer "Landroid/provider/MediaStore$Images;")
(defjava-field "Landroid/provider/MediaStore$Images$Media;" "INTERNAL_CONTENT_URI" "Landroid/net/Uri;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Landroid/provider/MediaStore$Images$Media;" "EXTERNAL_CONTENT_URI" "Landroid/net/Uri;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Landroid/provider/MediaStore$Images$Media;" "CONTENT_TYPE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "vnd.android.cursor.dir/image"))
(defjava "Landroid/provider/MediaStore$Images$Media;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/MediaStore$Images$Media;" "getContentUri" "(Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((volume-name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/MediaStore;" "uri"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
        volume-name
        (dex-const-string "images/media")))))
(defjava "Landroid/provider/MediaStore$Images$Media;" "getBitmap"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;)Landroid/graphics/Bitmap;"
  :ret :jobject
  :args ((cr :jobject) (url :jobject))
  :access (:public :static)
  (block method
    (dex-try-with
      ((in (dex-invoke-virtual cr "Landroid/content/ContentResolver;" "openInputStream" "(Landroid/net/Uri;)Ljava/io/InputStream;" url)))
      (return-from method
        (dex-invoke-static "Landroid/graphics/BitmapFactory;" "decodeStream"
          "(Ljava/io/InputStream;)Landroid/graphics/Bitmap;"
          in)))))
(defjava "Landroid/provider/MediaStore$Images$Media;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/MediaStore$Images$Media;" "INTERNAL_CONTENT_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/provider/MediaStore$Images$Media;" "getContentUri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/MediaStore;" "VOLUME_INTERNAL" "Ljava/lang/String;")))
    (dex-sput-object "Landroid/provider/MediaStore$Images$Media;" "EXTERNAL_CONTENT_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/provider/MediaStore$Images$Media;" "getContentUri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/MediaStore;" "VOLUME_EXTERNAL" "Ljava/lang/String;")))))
(defjava-class "Landroid/provider/MediaStore$Images$Thumbnails;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/provider/BaseColumns;")
  :access (:public :static)
  :source "android/provider/MediaStore.java"
  :outer "Landroid/provider/MediaStore$Images;")
(defjava-field "Landroid/provider/MediaStore$Images$Thumbnails;" "MINI_KIND" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/provider/MediaStore$Images$Thumbnails;" "FULL_SCREEN_KIND" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/provider/MediaStore$Images$Thumbnails;" "MICRO_KIND" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/provider/MediaStore$Images$Thumbnails;" "INTERNAL_CONTENT_URI" "Landroid/net/Uri;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/provider/MediaStore$Images$Thumbnails;" "EXTERNAL_CONTENT_URI" "Landroid/net/Uri;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/provider/MediaStore$Images$Thumbnails;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/MediaStore$Images$Thumbnails;" "getContentUri"
  "(Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((volume-name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/MediaStore;" "uri"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
        volume-name
        (dex-const-string "images/thumbnails")))))
(defjava "Landroid/provider/MediaStore$Images$Thumbnails;" "getThumbnail"
  "(Landroid/content/ContentResolver;JILandroid/graphics/BitmapFactory$Options;)Landroid/graphics/Bitmap;"
  :ret :jobject
  :args ((cr :jobject) (orig-id :jlong) (kind :jint) (options :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/provider/MediaStore$Images$Thumbnails;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/MediaStore$Images$Thumbnails;" "INTERNAL_CONTENT_URI"
      "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/provider/MediaStore$Images$Thumbnails;" "getContentUri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/MediaStore;" "VOLUME_INTERNAL" "Ljava/lang/String;")))
    (dex-sput-object "Landroid/provider/MediaStore$Images$Thumbnails;" "EXTERNAL_CONTENT_URI"
      "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/provider/MediaStore$Images$Thumbnails;" "getContentUri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/MediaStore;" "VOLUME_EXTERNAL" "Ljava/lang/String;")))))
(defjava-class "Landroid/provider/MediaStore$Video;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/provider/MediaStore.java"
  :outer "Landroid/provider/MediaStore;")
(defjava "Landroid/provider/MediaStore$Video;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/provider/MediaStore$Video$Media;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/provider/MediaStore$MediaColumns;")
  :access (:public :static :final)
  :source "android/provider/MediaStore.java"
  :outer "Landroid/provider/MediaStore$Video;")
(defjava-field "Landroid/provider/MediaStore$Video$Media;" "INTERNAL_CONTENT_URI" "Landroid/net/Uri;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Landroid/provider/MediaStore$Video$Media;" "EXTERNAL_CONTENT_URI" "Landroid/net/Uri;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/provider/MediaStore$Video$Media;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/MediaStore$Video$Media;" "getContentUri" "(Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((volume-name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/MediaStore;" "uri"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
        volume-name
        (dex-const-string "video/media")))))
(defjava "Landroid/provider/MediaStore$Video$Media;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/MediaStore$Video$Media;" "INTERNAL_CONTENT_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/provider/MediaStore$Video$Media;" "getContentUri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/MediaStore;" "VOLUME_INTERNAL" "Ljava/lang/String;")))
    (dex-sput-object "Landroid/provider/MediaStore$Video$Media;" "EXTERNAL_CONTENT_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/provider/MediaStore$Video$Media;" "getContentUri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/MediaStore;" "VOLUME_EXTERNAL" "Ljava/lang/String;")))))
(defjava-class "Landroid/provider/MediaStore$Video$Thumbnails;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/provider/BaseColumns;")
  :access (:public :static)
  :source "android/provider/MediaStore.java"
  :outer "Landroid/provider/MediaStore$Video;")
(defjava-field "Landroid/provider/MediaStore$Video$Thumbnails;" "MINI_KIND" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/provider/MediaStore$Video$Thumbnails;" "FULL_SCREEN_KIND" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/provider/MediaStore$Video$Thumbnails;" "MICRO_KIND" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/provider/MediaStore$Video$Thumbnails;" "INTERNAL_CONTENT_URI" "Landroid/net/Uri;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/provider/MediaStore$Video$Thumbnails;" "EXTERNAL_CONTENT_URI" "Landroid/net/Uri;"
  :type :jobject
  :access (:public :static :final))
(defjava "Landroid/provider/MediaStore$Video$Thumbnails;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/MediaStore$Video$Thumbnails;" "getContentUri"
  "(Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((volume-name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/MediaStore;" "uri"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
        volume-name
        (dex-const-string "video/thumbnails")))))
(defjava "Landroid/provider/MediaStore$Video$Thumbnails;" "getThumbnail"
  "(Landroid/content/ContentResolver;JILandroid/graphics/BitmapFactory$Options;)Landroid/graphics/Bitmap;"
  :ret :jobject
  :args ((cr :jobject) (orig-id :jlong) (kind :jint) (options :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/provider/MediaStore$Video$Thumbnails;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/MediaStore$Video$Thumbnails;" "INTERNAL_CONTENT_URI"
      "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/provider/MediaStore$Video$Thumbnails;" "getContentUri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/MediaStore;" "VOLUME_INTERNAL" "Ljava/lang/String;")))
    (dex-sput-object "Landroid/provider/MediaStore$Video$Thumbnails;" "EXTERNAL_CONTENT_URI"
      "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/provider/MediaStore$Video$Thumbnails;" "getContentUri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-sget-object "Landroid/provider/MediaStore;" "VOLUME_EXTERNAL" "Ljava/lang/String;")))))
(defjava-class "Landroid/provider/Settings;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/provider/Settings.java")
(defjava-field "Landroid/provider/Settings;" "ACTION_SETTINGS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.settings.SETTINGS"))
(defjava-field "Landroid/provider/Settings;" "ACTION_APPLICATION_DETAILS_SETTINGS" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.settings.APPLICATION_DETAILS_SETTINGS"))
(defjava-field "Landroid/provider/Settings;" "ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION"
  "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.settings.MANAGE_APP_ALL_FILES_ACCESS_PERMISSION"))
(defjava-field "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;" :type :jobject
  :access (:static :final))
(defjava-field "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;" :type :jobject
  :access (:static :final))
(defjava-field "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;" :type :jobject
  :access (:static :final))
(defjava "Landroid/provider/Settings;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/Settings;" "string"
  "(Landroid/provider/Settings$Table;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((t% :jobject) (name :jstring))
  :access (:static)
  (block method
    (return-from method
      (dex-invoke-virtual t% "Landroid/provider/Settings$Table;" "get" "(Ljava/lang/String;)Ljava/lang/String;"
        name))))
(defjava "Landroid/provider/Settings;" "integer" "(Landroid/provider/Settings$Table;Ljava/lang/String;I)I" :ret
  :jint :args
  ((t% :jobject) (name :jstring) (def :jint))
  :access (:static)
  (block method
    (dex-try
      (let
        ((v (dex-invoke-virtual t% "Landroid/provider/Settings$Table;" "get" "(Ljava/lang/String;)Ljava/lang/String;" name)))
        (return-from method
          (if
            (dex-if-nez v)
            (dex-double-to-int
              (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D" v))
            def)))
      (:catch ("Ljava/lang/NumberFormatException;") e (return-from method def)))))
(defjava "Landroid/provider/Settings;" "longValue" "(Landroid/provider/Settings$Table;Ljava/lang/String;J)J"
  :ret :jlong
  :args ((t% :jobject) (name :jstring) (def :jlong))
  :access (:static)
  (block method
    (dex-try
      (let
        ((v (dex-invoke-virtual t% "Landroid/provider/Settings$Table;" "get" "(Ljava/lang/String;)Ljava/lang/String;" name)))
        (return-from method
          (if
            (dex-if-nez v)
            (dex-double-to-long
              (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D" v))
            def)))
      (:catch ("Ljava/lang/NumberFormatException;") e (return-from method def)))))
(defjava "Landroid/provider/Settings;" "floatValue" "(Landroid/provider/Settings$Table;Ljava/lang/String;F)F"
  :ret :jfloat
  :args ((t% :jobject) (name :jstring) (def :jfloat))
  :access (:static)
  (block method
    (dex-try
      (let
        ((v (dex-invoke-virtual t% "Landroid/provider/Settings$Table;" "get" "(Ljava/lang/String;)Ljava/lang/String;" name)))
        (return-from method
          (if
            (dex-if-nez v)
            (dex-invoke-static "Ljava/lang/Float;" "parseFloat" "(Ljava/lang/String;)F" v)
            def)))
      (:catch ("Ljava/lang/NumberFormatException;") e (return-from method def)))))
(defjava "Landroid/provider/Settings;" "need"
  "(Landroid/provider/Settings$Table;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((t% :jobject) (name :jstring))
  :access (:static)
  (block method
    (let
      ((v (dex-invoke-virtual t% "Landroid/provider/Settings$Table;" "get" "(Ljava/lang/String;)Ljava/lang/String;" name)))
      (when
        (dex-if-eqz v)
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Landroid/provider/Settings$SettingNotFoundException;")))
            (dex-invoke-direct %new-1 "Landroid/provider/Settings$SettingNotFoundException;" "<init>"
              "(Ljava/lang/String;)V"
              name)
            %new-1)))
      (return-from method v))))
(defjava "Landroid/provider/Settings;" "canDrawOverlays" "(Landroid/content/Context;)Z" :ret :jboolean :args
  ((context :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/provider/Settings;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;"
      (let
        ((%new-1 (dex-new-instance "Landroid/provider/Settings$Table;")))
        (dex-invoke-direct %new-1 "Landroid/provider/Settings$Table;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "global"))
        %new-1))
    (dex-sput-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;"
      (let
        ((%new-2 (dex-new-instance "Landroid/provider/Settings$Table;")))
        (dex-invoke-direct %new-2 "Landroid/provider/Settings$Table;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "secure"))
        %new-2))
    (dex-sput-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;"
      (let
        ((%new-3 (dex-new-instance "Landroid/provider/Settings$Table;")))
        (dex-invoke-direct %new-3 "Landroid/provider/Settings$Table;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "system"))
        %new-3))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "animator_duration_scale")
      (dex-const-string "1.0"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "transition_animation_scale")
      (dex-const-string "1.0"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "window_animation_scale")
      (dex-const-string "1.0"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "auto_time")
      (dex-const-string "1"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "airplane_mode_on")
      (dex-const-string "0"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "development_settings_enabled")
      (dex-const-string "0"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "adb_enabled")
      (dex-const-string "0"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "device_provisioned")
      (dex-const-string "1"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "android_id")
      (dex-const-string "5ca71e7a5ca71e7a"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "accessibility_enabled")
      (dex-const-string "0"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "enabled_accessibility_services")
      (dex-const-string ""))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "default_input_method")
      (dex-const-string ""))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "font_scale")
      (dex-const-string "1.0"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "haptic_feedback_enabled")
      (dex-const-string "1"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "time_12_24")
      (dex-const-string "24"))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "screen_brightness")
      (dex-const-string "128"))))
(defjava-class "Landroid/provider/Settings$SettingNotFoundException;" :super "Landroid/util/AndroidException;"
  :access (:public :static)
  :source "android/provider/Settings.java"
  :outer "Landroid/provider/Settings;")
(defjava "Landroid/provider/Settings$SettingNotFoundException;" "<init>" "(Ljava/lang/String;)V" :ret :void
  :args ((msg :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V" msg)))
(defjava-class "Landroid/provider/Settings$Table;" :super "Ljava/lang/Object;" :access
  (:static)
  :source "android/provider/Settings.java"
  :outer "Landroid/provider/Settings;")
(defjava-field "Landroid/provider/Settings$Table;" "authority" "Ljava/lang/String;" :type :jstring :access
  (:final))
(defjava-field "Landroid/provider/Settings$Table;" "values" "Ljava/util/HashMap;" :type :jobject :access
  (:final))
(defjava "Landroid/provider/Settings$Table;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((authority :jstring))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/provider/Settings$Table;" "values" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/provider/Settings$Table;" "authority" "Ljava/lang/String;" authority)))
(defjava "Landroid/provider/Settings$Table;" "get" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((name :jstring))
  :access (:synchronized)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/provider/Settings$Table;" "values" "Ljava/util/HashMap;")
          "Ljava/util/HashMap;"
          "get"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          name)))))
(defjava "Landroid/provider/Settings$Table;" "put" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((name :jstring) (value :jstring))
  :access (:synchronized)
  (block method
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/provider/Settings$Table;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        name
        value))))
(defjava "Landroid/provider/Settings$Table;" "uri" "(Ljava/lang/String;)Landroid/net/Uri;" :ret :jobject :args
  ((name :jstring))
  (block method
    (return-from method
      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "content://settings/"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-iget-object this "Landroid/provider/Settings$Table;" "authority" "Ljava/lang/String;"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "/"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            name)
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava-class "Landroid/provider/Settings$Global;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/provider/Settings.java"
  :outer "Landroid/provider/Settings;")
(defjava-field "Landroid/provider/Settings$Global;" "ANIMATOR_DURATION_SCALE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "animator_duration_scale"))
(defjava-field "Landroid/provider/Settings$Global;" "TRANSITION_ANIMATION_SCALE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "transition_animation_scale"))
(defjava-field "Landroid/provider/Settings$Global;" "WINDOW_ANIMATION_SCALE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "window_animation_scale"))
(defjava-field "Landroid/provider/Settings$Global;" "AUTO_TIME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "auto_time"))
(defjava-field "Landroid/provider/Settings$Global;" "AIRPLANE_MODE_ON" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "airplane_mode_on"))
(defjava-field "Landroid/provider/Settings$Global;" "DEVELOPMENT_SETTINGS_ENABLED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "development_settings_enabled"))
(defjava-field "Landroid/provider/Settings$Global;" "ADB_ENABLED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "adb_enabled"))
(defjava-field "Landroid/provider/Settings$Global;" "DEVICE_PROVISIONED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "device_provisioned"))
(defjava-field "Landroid/provider/Settings$Global;" "DEVICE_NAME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "device_name"))
(defjava-field "Landroid/provider/Settings$Global;" "CONTENT_URI" "Landroid/net/Uri;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/provider/Settings$Global;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/Settings$Global;" "getUriFor" "(Ljava/lang/String;)Landroid/net/Uri;" :ret :jobject
  :args ((name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
        "Landroid/provider/Settings$Table;"
        "uri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        name))))
(defjava "Landroid/provider/Settings$Global;" "getString"
  "(Landroid/content/ContentResolver;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((resolver :jobject) (name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "string"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;)Ljava/lang/String;"
        (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
        name))))
(defjava "Landroid/provider/Settings$Global;" "putString"
  "(Landroid/content/ContentResolver;Ljava/lang/String;Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((resolver :jobject) (name :jstring) (value :jstring))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      name
      value)
    (return-from method 1)))
(defjava "Landroid/provider/Settings$Global;" "getInt"
  "(Landroid/content/ContentResolver;Ljava/lang/String;I)I"
  :ret :jint
  :args ((cr :jobject) (name :jstring) (def :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "integer"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;I)I"
        (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
        name
        def))))
(defjava "Landroid/provider/Settings$Global;" "getInt" "(Landroid/content/ContentResolver;Ljava/lang/String;)I"
  :ret :jint
  :args ((cr :jobject) (name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-double-to-int
        (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D"
          (dex-invoke-static "Landroid/provider/Settings;" "need"
            "(Landroid/provider/Settings$Table;Ljava/lang/String;)Ljava/lang/String;"
            (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
            name))))))
(defjava "Landroid/provider/Settings$Global;" "getLong"
  "(Landroid/content/ContentResolver;Ljava/lang/String;J)J"
  :ret :jlong
  :args ((cr :jobject) (name :jstring) (def :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "longValue"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;J)J"
        (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
        name
        def))))
(defjava "Landroid/provider/Settings$Global;" "getFloat"
  "(Landroid/content/ContentResolver;Ljava/lang/String;F)F"
  :ret :jfloat
  :args ((cr :jobject) (name :jstring) (def :jfloat))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "floatValue"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;F)F"
        (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
        name
        def))))
(defjava "Landroid/provider/Settings$Global;" "getFloat"
  "(Landroid/content/ContentResolver;Ljava/lang/String;)F"
  :ret :jfloat
  :args ((cr :jobject) (name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Float;" "parseFloat" "(Ljava/lang/String;)F"
        (dex-invoke-static "Landroid/provider/Settings;" "need"
          "(Landroid/provider/Settings$Table;Ljava/lang/String;)Ljava/lang/String;"
          (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
          name)))))
(defjava "Landroid/provider/Settings$Global;" "putInt"
  "(Landroid/content/ContentResolver;Ljava/lang/String;I)Z"
  :ret :jboolean
  :args ((cr :jobject) (name :jstring) (value :jint))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "GLOBAL" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      name
      (dex-invoke-static "Ljava/lang/Integer;" "toString" "(I)Ljava/lang/String;" value))
    (return-from method 1)))
(defjava "Landroid/provider/Settings$Global;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/Settings$Global;" "CONTENT_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-const-string "content://settings/global")))))
(defjava-class "Landroid/provider/Settings$Secure;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/provider/Settings.java"
  :outer "Landroid/provider/Settings;")
(defjava-field "Landroid/provider/Settings$Secure;" "ANDROID_ID" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android_id"))
(defjava-field "Landroid/provider/Settings$Secure;" "ACCESSIBILITY_ENABLED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "accessibility_enabled"))
(defjava-field "Landroid/provider/Settings$Secure;" "ENABLED_ACCESSIBILITY_SERVICES" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "enabled_accessibility_services"))
(defjava-field "Landroid/provider/Settings$Secure;" "DEFAULT_INPUT_METHOD" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "default_input_method"))
(defjava-field "Landroid/provider/Settings$Secure;" "LOCATION_MODE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "location_mode"))
(defjava-field "Landroid/provider/Settings$Secure;" "CONTENT_URI" "Landroid/net/Uri;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/provider/Settings$Secure;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/Settings$Secure;" "getUriFor" "(Ljava/lang/String;)Landroid/net/Uri;" :ret :jobject
  :args ((name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-sget-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;")
        "Landroid/provider/Settings$Table;"
        "uri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        name))))
(defjava "Landroid/provider/Settings$Secure;" "getString"
  "(Landroid/content/ContentResolver;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((resolver :jobject) (name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "string"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;)Ljava/lang/String;"
        (dex-sget-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;")
        name))))
(defjava "Landroid/provider/Settings$Secure;" "putString"
  "(Landroid/content/ContentResolver;Ljava/lang/String;Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((resolver :jobject) (name :jstring) (value :jstring))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      name
      value)
    (return-from method 1)))
(defjava "Landroid/provider/Settings$Secure;" "getInt"
  "(Landroid/content/ContentResolver;Ljava/lang/String;I)I"
  :ret :jint
  :args ((cr :jobject) (name :jstring) (def :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "integer"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;I)I"
        (dex-sget-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;")
        name
        def))))
(defjava "Landroid/provider/Settings$Secure;" "getInt" "(Landroid/content/ContentResolver;Ljava/lang/String;)I"
  :ret :jint
  :args ((cr :jobject) (name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-double-to-int
        (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D"
          (dex-invoke-static "Landroid/provider/Settings;" "need"
            "(Landroid/provider/Settings$Table;Ljava/lang/String;)Ljava/lang/String;"
            (dex-sget-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;")
            name))))))
(defjava "Landroid/provider/Settings$Secure;" "getLong"
  "(Landroid/content/ContentResolver;Ljava/lang/String;J)J"
  :ret :jlong
  :args ((cr :jobject) (name :jstring) (def :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "longValue"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;J)J"
        (dex-sget-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;")
        name
        def))))
(defjava "Landroid/provider/Settings$Secure;" "getFloat"
  "(Landroid/content/ContentResolver;Ljava/lang/String;F)F"
  :ret :jfloat
  :args ((cr :jobject) (name :jstring) (def :jfloat))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "floatValue"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;F)F"
        (dex-sget-object "Landroid/provider/Settings;" "SECURE" "Landroid/provider/Settings$Table;")
        name
        def))))
(defjava "Landroid/provider/Settings$Secure;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/Settings$Secure;" "CONTENT_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-const-string "content://settings/secure")))))
(defjava-class "Landroid/provider/Settings$System;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/provider/Settings.java"
  :outer "Landroid/provider/Settings;")
(defjava-field "Landroid/provider/Settings$System;" "FONT_SCALE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "font_scale"))
(defjava-field "Landroid/provider/Settings$System;" "HAPTIC_FEEDBACK_ENABLED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "haptic_feedback_enabled"))
(defjava-field "Landroid/provider/Settings$System;" "TIME_12_24" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "time_12_24"))
(defjava-field "Landroid/provider/Settings$System;" "SCREEN_BRIGHTNESS" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "screen_brightness"))
(defjava-field "Landroid/provider/Settings$System;" "ACCELEROMETER_ROTATION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "accelerometer_rotation"))
(defjava-field "Landroid/provider/Settings$System;" "CONTENT_URI" "Landroid/net/Uri;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/provider/Settings$System;" "RINGTONE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "ringtone"))
(defjava-field "Landroid/provider/Settings$System;" "NOTIFICATION_SOUND" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "notification_sound"))
(defjava-field "Landroid/provider/Settings$System;" "ALARM_ALERT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "alarm_alert"))
(defjava-field "Landroid/provider/Settings$System;" "DEFAULT_RINGTONE_URI" "Landroid/net/Uri;" :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/provider/Settings$System;" "DEFAULT_NOTIFICATION_URI" "Landroid/net/Uri;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Landroid/provider/Settings$System;" "DEFAULT_ALARM_ALERT_URI" "Landroid/net/Uri;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/provider/Settings$System;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/provider/Settings$System;" "getUriFor" "(Ljava/lang/String;)Landroid/net/Uri;" :ret :jobject
  :args ((name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-sget-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;")
        "Landroid/provider/Settings$Table;"
        "uri"
        "(Ljava/lang/String;)Landroid/net/Uri;"
        name))))
(defjava "Landroid/provider/Settings$System;" "getString"
  "(Landroid/content/ContentResolver;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((resolver :jobject) (name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "string"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;)Ljava/lang/String;"
        (dex-sget-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;")
        name))))
(defjava "Landroid/provider/Settings$System;" "putString"
  "(Landroid/content/ContentResolver;Ljava/lang/String;Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((resolver :jobject) (name :jstring) (value :jstring))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-sget-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;")
      "Landroid/provider/Settings$Table;"
      "put"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      name
      value)
    (return-from method 1)))
(defjava "Landroid/provider/Settings$System;" "getInt"
  "(Landroid/content/ContentResolver;Ljava/lang/String;I)I"
  :ret :jint
  :args ((cr :jobject) (name :jstring) (def :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "integer"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;I)I"
        (dex-sget-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;")
        name
        def))))
(defjava "Landroid/provider/Settings$System;" "getInt" "(Landroid/content/ContentResolver;Ljava/lang/String;)I"
  :ret :jint
  :args ((cr :jobject) (name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-double-to-int
        (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D"
          (dex-invoke-static "Landroid/provider/Settings;" "need"
            "(Landroid/provider/Settings$Table;Ljava/lang/String;)Ljava/lang/String;"
            (dex-sget-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;")
            name))))))
(defjava "Landroid/provider/Settings$System;" "getLong"
  "(Landroid/content/ContentResolver;Ljava/lang/String;J)J"
  :ret :jlong
  :args ((cr :jobject) (name :jstring) (def :jlong))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "longValue"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;J)J"
        (dex-sget-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;")
        name
        def))))
(defjava "Landroid/provider/Settings$System;" "getFloat"
  "(Landroid/content/ContentResolver;Ljava/lang/String;F)F"
  :ret :jfloat
  :args ((cr :jobject) (name :jstring) (def :jfloat))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/provider/Settings;" "floatValue"
        "(Landroid/provider/Settings$Table;Ljava/lang/String;F)F"
        (dex-sget-object "Landroid/provider/Settings;" "SYSTEM" "Landroid/provider/Settings$Table;")
        name
        def))))
(defjava "Landroid/provider/Settings$System;" "canWrite" "(Landroid/content/Context;)Z" :ret :jboolean :args
  ((context :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/provider/Settings$System;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/provider/Settings$System;" "CONTENT_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-const-string "content://settings/system")))
    (dex-sput-object "Landroid/provider/Settings$System;" "DEFAULT_RINGTONE_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-const-string "content://settings/system/ringtone")))
    (dex-sput-object "Landroid/provider/Settings$System;" "DEFAULT_NOTIFICATION_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-const-string "content://settings/system/notification_sound")))
    (dex-sput-object "Landroid/provider/Settings$System;" "DEFAULT_ALARM_ALERT_URI" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-const-string "content://settings/system/alarm_alert")))))
