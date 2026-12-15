;;;; android-database.lisp - Java classes of android-database, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/database/AbstractCursor;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/database/Cursor;")
  :access (:public :abstract)
  :source "android/database/AbstractCursor.java")
(defjava-field "Landroid/database/AbstractCursor;" "mPos" "I" :type :jint :access (:protected))
(defjava-field "Landroid/database/AbstractCursor;" "mClosed" "Z" :type :jboolean :access (:protected))
(defjava-field "Landroid/database/AbstractCursor;" "contentObservers" "Ljava/util/ArrayList;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/database/AbstractCursor;" "dataSetObservers" "Ljava/util/ArrayList;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/database/AbstractCursor;" "notifyUri" "Landroid/net/Uri;" :type :jobject :access
  (:private))
(defjava-field "Landroid/database/AbstractCursor;" "extras" "Landroid/os/Bundle;" :type :jobject :access
  (:private))
(defjava "Landroid/database/AbstractCursor;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/database/AbstractCursor;" "mPos" "I" -1)
    (dex-iput-object this "Landroid/database/AbstractCursor;" "contentObservers" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/database/AbstractCursor;" "dataSetObservers" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/database/AbstractCursor;" "extras" "Landroid/os/Bundle;"
      (dex-sget-object "Landroid/os/Bundle;" "EMPTY" "Landroid/os/Bundle;"))))
(defjava "Landroid/database/AbstractCursor;" "getCount" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/database/AbstractCursor;" "getColumnNames" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/AbstractCursor;" "getString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((column :jint))
  :access (:public :abstract))
(defjava "Landroid/database/AbstractCursor;" "getShort" "(I)S" :ret :jshort :args
  ((column :jint))
  :access (:public :abstract))
(defjava "Landroid/database/AbstractCursor;" "getInt" "(I)I" :ret :jint :args
  ((column :jint))
  :access (:public :abstract))
(defjava "Landroid/database/AbstractCursor;" "getLong" "(I)J" :ret :jlong :args
  ((column :jint))
  :access (:public :abstract))
(defjava "Landroid/database/AbstractCursor;" "getFloat" "(I)F" :ret :jfloat :args
  ((column :jint))
  :access (:public :abstract))
(defjava "Landroid/database/AbstractCursor;" "getDouble" "(I)D" :ret :jdouble :args
  ((column :jint))
  :access (:public :abstract))
(defjava "Landroid/database/AbstractCursor;" "isNull" "(I)Z" :ret :jboolean :args
  ((column :jint))
  :access (:public :abstract))
(defjava "Landroid/database/AbstractCursor;" "getType" "(I)I" :ret :jint :args
  ((column :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_STRING" "I"))))
(defjava "Landroid/database/AbstractCursor;" "getBlob" "(I)[B" :ret :jarray :args
  ((column :jint))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "getBlob is not supported"))
        %new-1))))
(defjava "Landroid/database/AbstractCursor;" "onMove" "(II)Z" :ret :jboolean :args
  ((old-position :jint) (new-position :jint))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/database/AbstractCursor;" "getColumnCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-array-length
        (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getColumnNames" "()[Ljava/lang/String;")))))
(defjava "Landroid/database/AbstractCursor;" "deactivate" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/database/AbstractCursor;" "requery" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/database/AbstractCursor;" "isClosed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/database/AbstractCursor;" "mClosed" "Z"))))
(defjava "Landroid/database/AbstractCursor;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/database/AbstractCursor;" "mClosed" "Z" 1)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/AbstractCursor;" "contentObservers" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")))
(defjava "Landroid/database/AbstractCursor;" "copyStringToBuffer" "(ILandroid/database/CharArrayBuffer;)V" :ret
  :void :args
  ((column-index :jint) (buffer :jobject))
  :access (:public)
  (block method
    (let
      ((s (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getString" "(I)Ljava/lang/String;" column-index)))
      (let
        ((c (if (dex-if-nez s) (dex-invoke-virtual s "Ljava/lang/String;" "toCharArray" "()[C") (dex-new-array "[C" 0))))
        (if
          (or
            (dex-if-eqz (dex-iget-object buffer "Landroid/database/CharArrayBuffer;" "data" "[C"))
            (dex-if-lt
              (dex-array-length (dex-iget-object buffer "Landroid/database/CharArrayBuffer;" "data" "[C"))
              (dex-array-length c)))
          (dex-iput-object buffer "Landroid/database/CharArrayBuffer;" "data" "[C" c)
          (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V" c 0
            (dex-iget-object buffer "Landroid/database/CharArrayBuffer;" "data" "[C")
            0
            (dex-array-length c)))
        (dex-iput buffer "Landroid/database/CharArrayBuffer;" "sizeCopied" "I" (dex-array-length c))))))
(defjava "Landroid/database/AbstractCursor;" "getPosition" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I"))))
(defjava "Landroid/database/AbstractCursor;" "moveToPosition" "(I)Z" :ret :jboolean :args
  ((position :jint))
  :access (:public :final)
  (block method
    (let
      ((count (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getCount" "()I")))
      (when
        (dex-if-ge position count)
        (progn (dex-iput this "Landroid/database/AbstractCursor;" "mPos" "I" count) (return-from method 0)))
      (when
        (dex-if-ltz position)
        (progn (dex-iput this "Landroid/database/AbstractCursor;" "mPos" "I" -1) (return-from method 0)))
      (when
        (dex-if-eq position (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I"))
        (return-from method 1))
      (let
        ((ok (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "onMove" "(II)Z" (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I") position)))
        (dex-iput this "Landroid/database/AbstractCursor;" "mPos" "I" (if (dex-if-nez ok) position -1))
        (return-from method ok)))))
(defjava "Landroid/database/AbstractCursor;" "move" "(I)Z" :ret :jboolean :args
  ((offset :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "moveToPosition" "(I)Z"
        (dex-add-int (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I") offset)))))
(defjava "Landroid/database/AbstractCursor;" "moveToFirst" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "moveToPosition" "(I)Z" 0))))
(defjava "Landroid/database/AbstractCursor;" "moveToLast" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "moveToPosition" "(I)Z"
        (dex-sub-int (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getCount" "()I") 1)))))
(defjava "Landroid/database/AbstractCursor;" "moveToNext" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "moveToPosition" "(I)Z"
        (dex-add-int (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I") 1)))))
(defjava "Landroid/database/AbstractCursor;" "moveToPrevious" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "moveToPosition" "(I)Z"
        (dex-sub-int (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I") 1)))))
(defjava "Landroid/database/AbstractCursor;" "isFirst" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-eqz (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I"))
          (dex-if-nez (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getCount" "()I")))))))
(defjava "Landroid/database/AbstractCursor;" "isLast" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (let
      ((c (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getCount" "()I")))
      (return-from method
        (b2i
          (and
            (dex-if-eq (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I") (dex-sub-int c 1))
            (dex-if-nez c)))))))
(defjava "Landroid/database/AbstractCursor;" "isBeforeFirst" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (b2i
        (or
          (dex-if-eqz (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getCount" "()I"))
          (dex-if-eq (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I") -1))))))
(defjava "Landroid/database/AbstractCursor;" "isAfterLast" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (b2i
        (or
          (dex-if-eqz (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getCount" "()I"))
          (dex-if-eq
            (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
            (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getCount" "()I")))))))
(defjava "Landroid/database/AbstractCursor;" "getColumnIndex" "(Ljava/lang/String;)I" :ret :jint :args
  ((column-name :jstring))
  :access (:public)
  (block method
    (let
      ((period (dex-invoke-virtual column-name "Ljava/lang/String;" "lastIndexOf" "(I)I" 46)))
      (when
        (dex-if-ne period -1)
        (setq column-name
          (dex-invoke-virtual column-name "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
            (dex-add-int period 1))))
      (let
        ((names (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getColumnNames" "()[Ljava/lang/String;")))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i (dex-array-length names)) (return-from break-1))
              (block continue-2
                (when
                  (dex-if-nez
                    (dex-invoke-virtual
                      (dex-aget-object names i)
                      "Ljava/lang/String;"
                      "equalsIgnoreCase"
                      "(Ljava/lang/String;)Z"
                      column-name))
                  (return-from method i)))
              (setq i (dex-add-int i 1)))))
        (return-from method -1)))))
(defjava "Landroid/database/AbstractCursor;" "getColumnIndexOrThrow" "(Ljava/lang/String;)I" :ret :jint :args
  ((column-name :jstring))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getColumnIndex" "(Ljava/lang/String;)I" column-name)))
      (when
        (dex-if-ltz i)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "column '"))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  column-name)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "' does not exist. Available columns: "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-invoke-static "Ljava/util/Arrays;" "toString" "([Ljava/lang/Object;)Ljava/lang/String;"
                    (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getColumnNames"
                      "()[Ljava/lang/String;")))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method i))))
(defjava "Landroid/database/AbstractCursor;" "getColumnName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((column-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget-object
        (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getColumnNames" "()[Ljava/lang/String;")
        column-index))))
(defjava "Landroid/database/AbstractCursor;" "registerContentObserver" "(Landroid/database/ContentObserver;)V"
  :ret :void
  :args ((observer :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/AbstractCursor;" "contentObservers" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      observer)))
(defjava "Landroid/database/AbstractCursor;" "unregisterContentObserver"
  "(Landroid/database/ContentObserver;)V"
  :ret :void
  :args ((observer :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/AbstractCursor;" "contentObservers" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      observer)))
(defjava "Landroid/database/AbstractCursor;" "registerDataSetObserver" "(Landroid/database/DataSetObserver;)V"
  :ret :void
  :args ((observer :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/AbstractCursor;" "dataSetObservers" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      observer)))
(defjava "Landroid/database/AbstractCursor;" "unregisterDataSetObserver"
  "(Landroid/database/DataSetObserver;)V"
  :ret :void
  :args ((observer :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/AbstractCursor;" "dataSetObservers" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      observer)))
(defjava "Landroid/database/AbstractCursor;" "onChange" "(Z)V" :ret :void :args
  ((self-change :jboolean))
  :access (:protected)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (let ((%new-4 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/database/AbstractCursor;" "contentObservers" "Ljava/util/ArrayList;")) %new-4) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (o 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq o (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual o "Landroid/database/ContentObserver;" "dispatchChange" "(ZLandroid/net/Uri;)V"
              self-change
              0)))))))
(defjava "Landroid/database/AbstractCursor;" "setNotificationUri"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;)V"
  :ret :void
  :args ((cr :jobject) (notify-uri :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/database/AbstractCursor;" "notifyUri" "Landroid/net/Uri;" notify-uri)))
(defjava "Landroid/database/AbstractCursor;" "getNotificationUri" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/AbstractCursor;" "notifyUri" "Landroid/net/Uri;"))))
(defjava "Landroid/database/AbstractCursor;" "getWantsAllOnMoveCalls" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/database/AbstractCursor;" "setExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/database/AbstractCursor;" "extras" "Landroid/os/Bundle;"
      (if (dex-if-nez extras) extras (dex-sget-object "Landroid/os/Bundle;" "EMPTY" "Landroid/os/Bundle;")))))
(defjava "Landroid/database/AbstractCursor;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/AbstractCursor;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/database/AbstractCursor;" "respond" "(Landroid/os/Bundle;)Landroid/os/Bundle;" :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method (return-from method (dex-sget-object "Landroid/os/Bundle;" "EMPTY" "Landroid/os/Bundle;"))))
(defjava "Landroid/database/AbstractCursor;" "checkPosition" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (when
      (or
        (dex-if-eq (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I") -1)
        (dex-if-eq
          (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
          (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getCount" "()I")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Landroid/database/CursorIndexOutOfBoundsException;")))
          (dex-invoke-direct %new-1 "Landroid/database/CursorIndexOutOfBoundsException;" "<init>" "(II)V"
            (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
            (dex-invoke-virtual this "Landroid/database/AbstractCursor;" "getCount" "()I"))
          %new-1)))))
(defjava-class "Landroid/database/AbstractWindowedCursor;" :super "Landroid/database/AbstractCursor;"
  :interfaces ("Landroid/database/CrossProcessCursor;")
  :access (:public :abstract)
  :source "android/database/AbstractWindowedCursor.java")
(defjava-field "Landroid/database/AbstractWindowedCursor;" "mWindow" "Landroid/database/CursorWindow;" :type
  :jobject :access
  (:protected))
(defjava "Landroid/database/AbstractWindowedCursor;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/AbstractCursor;" "<init>" "()V")))
(defjava "Landroid/database/AbstractWindowedCursor;" "getCount" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/AbstractWindowedCursor;" "getBlob" "(I)[B" :ret :jarray :args
  ((column-index :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "checkPosition" "()V")
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;")
        "Landroid/database/CursorWindow;"
        "getBlob"
        "(II)[B"
        (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
        column-index))))
(defjava "Landroid/database/AbstractWindowedCursor;" "getString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((column-index :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "checkPosition" "()V")
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;")
        "Landroid/database/CursorWindow;"
        "getString"
        "(II)Ljava/lang/String;"
        (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
        column-index))))
(defjava "Landroid/database/AbstractWindowedCursor;" "copyStringToBuffer"
  "(ILandroid/database/CharArrayBuffer;)V"
  :ret :void
  :args ((column-index :jint) (buffer :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "checkPosition" "()V")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
        "Landroid/database/CursorWindow;")
      "Landroid/database/CursorWindow;"
      "copyStringToBuffer"
      "(IILandroid/database/CharArrayBuffer;)V"
      (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
      column-index
      buffer)))
(defjava "Landroid/database/AbstractWindowedCursor;" "getShort" "(I)S" :ret :jshort :args
  ((column-index :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "checkPosition" "()V")
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;")
        "Landroid/database/CursorWindow;"
        "getShort"
        "(II)S"
        (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
        column-index))))
(defjava "Landroid/database/AbstractWindowedCursor;" "getInt" "(I)I" :ret :jint :args
  ((column-index :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "checkPosition" "()V")
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;")
        "Landroid/database/CursorWindow;"
        "getInt"
        "(II)I"
        (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
        column-index))))
(defjava "Landroid/database/AbstractWindowedCursor;" "getLong" "(I)J" :ret :jlong :args
  ((column-index :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "checkPosition" "()V")
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;")
        "Landroid/database/CursorWindow;"
        "getLong"
        "(II)J"
        (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
        column-index))))
(defjava "Landroid/database/AbstractWindowedCursor;" "getFloat" "(I)F" :ret :jfloat :args
  ((column-index :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "checkPosition" "()V")
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;")
        "Landroid/database/CursorWindow;"
        "getFloat"
        "(II)F"
        (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
        column-index))))
(defjava "Landroid/database/AbstractWindowedCursor;" "getDouble" "(I)D" :ret :jdouble :args
  ((column-index :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "checkPosition" "()V")
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;")
        "Landroid/database/CursorWindow;"
        "getDouble"
        "(II)D"
        (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
        column-index))))
(defjava "Landroid/database/AbstractWindowedCursor;" "isNull" "(I)Z" :ret :jboolean :args
  ((column-index :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "checkPosition" "()V")
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;")
        "Landroid/database/CursorWindow;"
        "isNull"
        "(II)Z"
        (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
        column-index))))
(defjava "Landroid/database/AbstractWindowedCursor;" "getType" "(I)I" :ret :jint :args
  ((column-index :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "checkPosition" "()V")
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;")
        "Landroid/database/CursorWindow;"
        "getType"
        "(II)I"
        (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
        column-index))))
(defjava "Landroid/database/AbstractWindowedCursor;" "checkPosition" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-super this "Landroid/database/AbstractCursor;" "checkPosition" "()V")
    (when
      (dex-if-eqz
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Landroid/database/StaleDataException;")))
          (dex-invoke-direct %new-1 "Landroid/database/StaleDataException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Attempting to access a closed CursorWindow."))
          %new-1)))))
(defjava "Landroid/database/AbstractWindowedCursor;" "getWindow" "()Landroid/database/CursorWindow;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
        "Landroid/database/CursorWindow;"))))
(defjava "Landroid/database/AbstractWindowedCursor;" "setWindow" "(Landroid/database/CursorWindow;)V" :ret
  :void :args
  ((window :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eq window
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;"))
      (return-from method))
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
          "Landroid/database/CursorWindow;")
        "Landroid/database/CursorWindow;"
        "close"
        "()V"))
    (dex-iput-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
      "Landroid/database/CursorWindow;"
      window)))
(defjava "Landroid/database/AbstractWindowedCursor;" "hasWindow" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-iget-object this "Landroid/database/AbstractWindowedCursor;" "mWindow"
            "Landroid/database/CursorWindow;"))))))
(defjava "Landroid/database/AbstractWindowedCursor;" "onMove" "(II)Z" :ret :jboolean :args
  ((old-position :jint) (new-position :jint))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/database/AbstractWindowedCursor;" "fillWindow" "(ILandroid/database/CursorWindow;)V" :ret
  :void :args
  ((position :jint) (window :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-ltz position)
        (dex-if-ge position
          (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "getCount" "()I")))
      (return-from method))
    (let
      ((old-pos (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "getPosition" "()I")))
      (let
        ((columns (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "getColumnCount" "()I")))
        (dex-invoke-virtual window "Landroid/database/CursorWindow;" "clear" "()V")
        (dex-invoke-virtual window "Landroid/database/CursorWindow;" "setStartPosition" "(I)V" position)
        (dex-invoke-virtual window "Landroid/database/CursorWindow;" "setNumColumns" "(I)Z" columns)
        (when
          (dex-if-nez
            (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "moveToPosition" "(I)Z"
              position))
          (block break-1
            (loop
              (block continue-2
                (progn
                  (when
                    (not
                      (dex-if-nez
                        (dex-invoke-virtual window "Landroid/database/CursorWindow;" "allocRow" "()Z")))
                    (return-from break-1))
                  (let
                    ((row (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "getPosition" "()I")))
                    (let
                      ((ok 1))
                      (let*
                        ((i 0))
                        (block break-3
                          (loop
                            (unless (and (dex-if-lt i columns) (dex-if-nez ok)) (return-from break-3))
                            (block continue-4
                              (block break-5
                                (let
                                  ((%switch-6 (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "getType" "(I)I" i)))
                                  (tagbody
                                    (dex-sparse-switch %switch-6
                                      ((0) case-7)
                                      ((1) case-8)
                                      ((2) case-9)
                                      ((4) case-10)
                                      (:default case-11))
                                    case-7
                                    (setq ok
                                      (dex-invoke-virtual window "Landroid/database/CursorWindow;" "putNull"
                                        "(II)Z"
                                        row
                                        i))
                                    (return-from break-5)
                                    case-8
                                    (setq ok
                                      (dex-invoke-virtual window "Landroid/database/CursorWindow;" "putLong"
                                        "(JII)Z"
                                        (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;"
                                          "getLong"
                                          "(I)J"
                                          i)
                                        row
                                        i))
                                    (return-from break-5)
                                    case-9
                                    (setq ok
                                      (dex-invoke-virtual window "Landroid/database/CursorWindow;" "putDouble"
                                        "(DII)Z"
                                        (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;"
                                          "getDouble"
                                          "(I)D"
                                          i)
                                        row
                                        i))
                                    (return-from break-5)
                                    case-10
                                    (let
                                      ((b (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "getBlob" "(I)[B" i)))
                                      (setq ok
                                        (if
                                          (dex-if-nez b)
                                          (dex-invoke-virtual window "Landroid/database/CursorWindow;"
                                            "putBlob"
                                            "([BII)Z"
                                            b
                                            row
                                            i)
                                          (dex-invoke-virtual window "Landroid/database/CursorWindow;"
                                            "putNull"
                                            "(II)Z"
                                            row
                                            i))))
                                    (return-from break-5)
                                    case-11
                                    (let
                                      ((s (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "getString" "(I)Ljava/lang/String;" i)))
                                      (setq ok
                                        (if
                                          (dex-if-nez s)
                                          (dex-invoke-virtual window "Landroid/database/CursorWindow;"
                                            "putString"
                                            "(Ljava/lang/String;II)Z"
                                            s
                                            row
                                            i)
                                          (dex-invoke-virtual window "Landroid/database/CursorWindow;"
                                            "putNull"
                                            "(II)Z"
                                            row
                                            i))))
                                    (return-from break-5)))))
                            (setq i (dex-add-int i 1)))))
                      (when
                        (not (dex-if-nez ok))
                        (progn
                          (dex-invoke-virtual window "Landroid/database/CursorWindow;" "freeLastRow" "()V")
                          (return-from break-1)))))))
              (unless
                (dex-if-nez
                  (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "moveToNext" "()Z"))
                (return-from break-1)))))
        (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "moveToPosition" "(I)Z" old-pos)))))
(defjava "Landroid/database/AbstractWindowedCursor;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/database/AbstractCursor;" "close" "()V")
    (dex-invoke-virtual this "Landroid/database/AbstractWindowedCursor;" "setWindow"
      "(Landroid/database/CursorWindow;)V"
      0)))
(defjava-class "Landroid/database/CharArrayBuffer;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/database/CharArrayBuffer.java")
(defjava-field "Landroid/database/CharArrayBuffer;" "data" "[C" :type :jarray :access (:public))
(defjava-field "Landroid/database/CharArrayBuffer;" "sizeCopied" "I" :type :jint :access (:public))
(defjava "Landroid/database/CharArrayBuffer;" "<init>" "(I)V" :ret :void :args
  ((size :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/database/CharArrayBuffer;" "data" "[C" (dex-new-array "[C" size))))
(defjava "Landroid/database/CharArrayBuffer;" "<init>" "([C)V" :ret :void :args
  ((buf :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/database/CharArrayBuffer;" "data" "[C" buf)))
(defjava-class "Landroid/database/ContentObserver;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/database/ContentObserver.java")
(defjava-field "Landroid/database/ContentObserver;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava "Landroid/database/ContentObserver;" "<init>" "(Landroid/os/Handler;)V" :ret :void :args
  ((handler :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/database/ContentObserver;" "handler" "Landroid/os/Handler;" handler)))
(defjava "Landroid/database/ContentObserver;" "deliverSelfNotifications" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/database/ContentObserver;" "onChange" "(Z)V" :ret :void :args
  ((self-change :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/database/ContentObserver;" "onChange" "(ZLandroid/net/Uri;)V" :ret :void :args
  ((self-change :jboolean) (uri :jobject))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/database/ContentObserver;" "onChange" "(Z)V" self-change)))
(defjava "Landroid/database/ContentObserver;" "onChange" "(ZLandroid/net/Uri;I)V" :ret :void :args
  ((self-change :jboolean) (uri :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/ContentObserver;" "onChange" "(ZLandroid/net/Uri;)V"
      self-change
      uri)))
(defjava "Landroid/database/ContentObserver;" "onChange" "(ZLjava/util/Collection;I)V" :ret :void :args
  ((self-change :jboolean) (uris :jobject) (flags :jint))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-interface uris "Ljava/util/Collection;" "iterator" "()Ljava/util/Iterator;"))
        (u 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq u (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual this "Landroid/database/ContentObserver;" "onChange" "(ZLandroid/net/Uri;I)V"
              self-change
              u
              flags)))))))
(defjava "Landroid/database/ContentObserver;" "dispatchChange" "(Z)V" :ret :void :args
  ((self-change :jboolean))
  :access (:public :final)
  (block method
    (dex-invoke-virtual this "Landroid/database/ContentObserver;" "dispatchChange" "(ZLandroid/net/Uri;)V"
      self-change
      0)))
(defjava "Landroid/database/ContentObserver;" "dispatchChange" "(ZLandroid/net/Uri;)V" :ret :void :args
  ((self-change :jboolean) (uri :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-virtual this "Landroid/database/ContentObserver;" "dispatchChange" "(ZLandroid/net/Uri;I)V"
      self-change
      uri
      0)))
(defjava "Landroid/database/ContentObserver;" "dispatchChange" "(ZLandroid/net/Uri;I)V" :ret :void :args
  ((self-change :jboolean) (uri :jobject) (flags :jint))
  :access (:public :final)
  (block method
    (if
      (dex-if-eqz
        (dex-iget-object this "Landroid/database/ContentObserver;" "handler" "Landroid/os/Handler;"))
      (dex-invoke-virtual this "Landroid/database/ContentObserver;" "onChange" "(ZLandroid/net/Uri;I)V"
        self-change
        uri
        flags)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/ContentObserver;" "handler" "Landroid/os/Handler;")
        "Landroid/os/Handler;"
        "post"
        "(Ljava/lang/Runnable;)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-direct "Landroid/database/ContentObserver;" "lambda$dispatchChange$0"
            "(ZLandroid/net/Uri;I)V")
          this
          self-change
          uri
          flags)))))
(defjava "Landroid/database/ContentObserver;" "lambda$dispatchChange$0" "(ZLandroid/net/Uri;I)V" :ret :void
  :args ((self-change :jboolean) (uri :jobject) (flags :jint))
  :access (:private :synthetic)
  (block method
    (dex-invoke-virtual this "Landroid/database/ContentObserver;" "onChange" "(ZLandroid/net/Uri;I)V"
      self-change
      uri
      flags)))
(defjava-class "Landroid/database/CrossProcessCursor;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/database/Cursor;")
  :access (:public :abstract :interface)
  :source "android/database/CrossProcessCursor.java")
(defjava "Landroid/database/CrossProcessCursor;" "getWindow" "()Landroid/database/CursorWindow;" :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Landroid/database/CrossProcessCursor;" "fillWindow" "(ILandroid/database/CursorWindow;)V" :ret :void
  :args ((position :jint) (window :jobject))
  :access (:public :abstract))
(defjava "Landroid/database/CrossProcessCursor;" "onMove" "(II)Z" :ret :jboolean :args
  ((old-position :jint) (new-position :jint))
  :access (:public :abstract))
(defjava-class "Landroid/database/Cursor;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/io/Closeable;")
  :access (:public :abstract :interface)
  :source "android/database/Cursor.java")
(defjava-field "Landroid/database/Cursor;" "FIELD_TYPE_NULL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/database/Cursor;" "FIELD_TYPE_INTEGER" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/database/Cursor;" "FIELD_TYPE_FLOAT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/database/Cursor;" "FIELD_TYPE_STRING" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/database/Cursor;" "FIELD_TYPE_BLOB" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava "Landroid/database/Cursor;" "getCount" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getPosition" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "move" "(I)Z" :ret :jboolean :args
  ((offset :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "moveToPosition" "(I)Z" :ret :jboolean :args
  ((position :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "moveToFirst" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "moveToLast" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "moveToNext" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "moveToPrevious" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "isFirst" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "isLast" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "isBeforeFirst" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "isAfterLast" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getColumnIndex" "(Ljava/lang/String;)I" :ret :jint :args
  ((column-name :jstring))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getColumnIndexOrThrow" "(Ljava/lang/String;)I" :ret :jint :args
  ((column-name :jstring))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getColumnName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((column-index :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getColumnNames" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getColumnCount" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getBlob" "(I)[B" :ret :jarray :args
  ((column-index :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((column-index :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "copyStringToBuffer" "(ILandroid/database/CharArrayBuffer;)V" :ret :void
  :args ((column-index :jint) (buffer :jobject))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getShort" "(I)S" :ret :jshort :args
  ((column-index :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getInt" "(I)I" :ret :jint :args
  ((column-index :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getLong" "(I)J" :ret :jlong :args
  ((column-index :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getFloat" "(I)F" :ret :jfloat :args
  ((column-index :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getDouble" "(I)D" :ret :jdouble :args
  ((column-index :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getType" "(I)I" :ret :jint :args
  ((column-index :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "isNull" "(I)Z" :ret :jboolean :args
  ((column-index :jint))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "deactivate" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "requery" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "close" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "isClosed" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "registerContentObserver" "(Landroid/database/ContentObserver;)V" :ret
  :void :args
  ((observer :jobject))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "unregisterContentObserver" "(Landroid/database/ContentObserver;)V" :ret
  :void :args
  ((observer :jobject))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "registerDataSetObserver" "(Landroid/database/DataSetObserver;)V" :ret
  :void :args
  ((observer :jobject))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "unregisterDataSetObserver" "(Landroid/database/DataSetObserver;)V" :ret
  :void :args
  ((observer :jobject))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "setNotificationUri"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;)V"
  :ret :void
  :args ((cr :jobject) (uri :jobject))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "setNotificationUris"
  "(Landroid/content/ContentResolver;Ljava/util/List;)V"
  :ret :void
  :args ((cr :jobject) (uris :jobject))
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-invoke-interface uris "Ljava/util/List;" "isEmpty" "()Z")))
      (dex-invoke-interface this "Landroid/database/Cursor;" "setNotificationUri"
        "(Landroid/content/ContentResolver;Landroid/net/Uri;)V"
        cr
        (dex-check-cast "Landroid/net/Uri;"
          (dex-invoke-interface uris "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 0))))))
(defjava "Landroid/database/Cursor;" "getNotificationUri" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getNotificationUris" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((u (dex-invoke-interface this "Landroid/database/Cursor;" "getNotificationUri" "()Landroid/net/Uri;")))
      (return-from method
        (if
          (dex-if-nez u)
          (dex-invoke-static "Ljava/util/List;" "of" "(Ljava/lang/Object;)Ljava/util/List;" u)
          0)))))
(defjava "Landroid/database/Cursor;" "getWantsAllOnMoveCalls" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "setExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/Cursor;" "respond" "(Landroid/os/Bundle;)Landroid/os/Bundle;" :ret :jobject :args
  ((extras :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/database/CursorIndexOutOfBoundsException;" :super
  "Ljava/lang/IndexOutOfBoundsException;"
  :access (:public)
  :source "android/database/CursorIndexOutOfBoundsException.java")
(defjava "Landroid/database/CursorIndexOutOfBoundsException;" "<init>" "(II)V" :ret :void :args
  ((index :jint) (size :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/IndexOutOfBoundsException;" "<init>" "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "Index "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          index)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " requested, with a size of "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;" size)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/database/CursorIndexOutOfBoundsException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((desc :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/IndexOutOfBoundsException;" "<init>" "(Ljava/lang/String;)V" desc)))
(defjava-class "Landroid/database/CursorWindow;" :super "Landroid/database/sqlite/SQLiteClosable;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/database/CursorWindow.java")
(defjava-field "Landroid/database/CursorWindow;" "DEFAULT_SIZE" "J" :type :jlong :access
  (:private :static :final)
  :value 2097152)
(defjava-field "Landroid/database/CursorWindow;" "name" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/database/CursorWindow;" "capacity" "J" :type :jlong :access (:private :final))
(defjava-field "Landroid/database/CursorWindow;" "used" "J" :type :jlong :access (:private))
(defjava-field "Landroid/database/CursorWindow;" "startPos" "I" :type :jint :access (:private))
(defjava-field "Landroid/database/CursorWindow;" "numColumns" "I" :type :jint :access (:private))
(defjava-field "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/database/CursorWindow;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/database/CursorWindow;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/CursorWindow;" "<init>" "(Ljava/lang/String;J)V" name
      (dex-sget-wide "Landroid/database/CursorWindow;" "DEFAULT_SIZE" "J"))))
(defjava "Landroid/database/CursorWindow;" "<init>" "(Ljava/lang/String;J)V" :ret :void :args
  ((name :jstring) (window-size-bytes :jlong))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteClosable;" "<init>" "()V")
    (dex-iput-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (when
      (dex-if-ltz (dex-cmp-long window-size-bytes (dex-int-to-long 0)))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Window size cannot be less than 0"))
          %new-2)))
    (dex-iput-object this "Landroid/database/CursorWindow;" "name" "Ljava/lang/String;"
      (if
        (and
          (dex-if-nez name)
          (not (dex-if-nez (dex-invoke-virtual name "Ljava/lang/String;" "isEmpty" "()Z"))))
        name
        (dex-const-string "<unnamed>")))
    (dex-iput-wide this "Landroid/database/CursorWindow;" "capacity" "J" window-size-bytes)))
(defjava "Landroid/database/CursorWindow;" "<init>" "(Z)V" :ret :void :args
  ((local-window :jboolean))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/CursorWindow;" "<init>" "(Ljava/lang/String;)V" 0)))
(defjava "Landroid/database/CursorWindow;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/database/CursorWindow;" "name" "Ljava/lang/String;"))))
(defjava "Landroid/database/CursorWindow;" "getStartPosition" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/database/CursorWindow;" "startPos" "I"))))
(defjava "Landroid/database/CursorWindow;" "setStartPosition" "(I)V" :ret :void :args
  ((pos :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/database/CursorWindow;" "startPos" "I" pos)))
(defjava "Landroid/database/CursorWindow;" "getNumRows" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/database/CursorWindow;" "clear" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput this "Landroid/database/CursorWindow;" "startPos" "I" 0)
    (dex-iput this "Landroid/database/CursorWindow;" "numColumns" "I" 0)
    (dex-iput-wide this "Landroid/database/CursorWindow;" "used" "J" (dex-int-to-long 0))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")))
(defjava "Landroid/database/CursorWindow;" "setNumColumns" "(I)Z" :ret :jboolean :args
  ((column-num :jint))
  :access (:public)
  (block method
    (when
      (and
        (not
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "isEmpty"
              "()Z")))
        (dex-if-ne column-num (dex-iget this "Landroid/database/CursorWindow;" "numColumns" "I")))
      (return-from method 0))
    (dex-iput this "Landroid/database/CursorWindow;" "numColumns" "I" column-num)
    (return-from method 1)))
(defjava "Landroid/database/CursorWindow;" "allocRow" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((size (dex-mul-long 8 (dex-int-to-long (dex-iget this "Landroid/database/CursorWindow;" "numColumns" "I")))))
      (when
        (dex-if-gtz
          (dex-cmp-long
            (dex-add-long (dex-iget-wide this "Landroid/database/CursorWindow;" "used" "J") size)
            (dex-iget-wide this "Landroid/database/CursorWindow;" "capacity" "J")))
        (return-from method 0))
      (dex-iput-wide this "Landroid/database/CursorWindow;" "used" "J"
        (dex-add-long (dex-iget-wide this "Landroid/database/CursorWindow;" "used" "J") size))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        (dex-new-array "[Ljava/lang/Object;"
          (dex-iget this "Landroid/database/CursorWindow;" "numColumns" "I")))
      (return-from method 1))))
(defjava "Landroid/database/CursorWindow;" "freeLastRow" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "isEmpty"
          "()Z"))
      (return-from method))
    (let
      ((row (dex-check-cast "[Ljava/lang/Object;" (dex-invoke-virtual (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "remove" "(I)Ljava/lang/Object;" (dex-sub-int (dex-invoke-virtual (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I") 1)))))
      (dex-iput-wide this "Landroid/database/CursorWindow;" "used" "J"
        (dex-sub-long
          (dex-iget-wide this "Landroid/database/CursorWindow;" "used" "J")
          (dex-mul-long 8
            (dex-int-to-long (dex-iget this "Landroid/database/CursorWindow;" "numColumns" "I")))))
      (let
        ((%array-3 row) (%i-4 0) (v 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
            (setq v (dex-aget-object %array-3 %i-4))
            (block continue-2
              (dex-iput-wide this "Landroid/database/CursorWindow;" "used" "J"
                (dex-sub-long
                  (dex-iget-wide this "Landroid/database/CursorWindow;" "used" "J")
                  (dex-invoke-static "Landroid/database/CursorWindow;" "sizeOf" "(Ljava/lang/Object;)J" v))))
            (setq %i-4 (dex-add-int %i-4 1))))))))
(defjava "Landroid/database/CursorWindow;" "sizeOf" "(Ljava/lang/Object;)J" :ret :jlong :args
  ((v :jobject))
  :access (:private :static)
  (let
    ((b 0) (s 0))
    (block method
      (when
        (let
          ((%object-1 v))
          (and
            (dex-if-nez (dex-instance-of %object-1 "[B"))
            (progn (setq b (dex-check-cast "[B" %object-1)) t)))
        (return-from method (dex-int-to-long (dex-array-length b))))
      (when
        (let
          ((%object-2 v))
          (and
            (dex-if-nez (dex-instance-of %object-2 "Ljava/lang/String;"))
            (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-2)) t)))
        (return-from method
          (dex-add-long
            (dex-mul-long 2 (dex-int-to-long (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I")))
            (dex-int-to-long 1))))
      (return-from method (dex-int-to-long 0)))))
(defjava "Landroid/database/CursorWindow;" "row" "(I)[Ljava/lang/Object;" :ret :jarray :args
  ((row :jint))
  :access (:private)
  (block method
    (let
      ((r (dex-sub-int row (dex-iget this "Landroid/database/CursorWindow;" "startPos" "I"))))
      (when
        (or
          (dex-if-ltz r)
          (dex-if-ge r
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "size"
              "()I")))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Couldn't read row "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  row)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string " from CursorWindow."))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-check-cast "[Ljava/lang/Object;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "get"
            "(I)Ljava/lang/Object;"
            r))))))
(defjava "Landroid/database/CursorWindow;" "value" "(II)Ljava/lang/Object;" :ret :jobject :args
  ((row :jint) (column :jint))
  :access (:private)
  (block method
    (let
      ((r (dex-invoke-direct this "Landroid/database/CursorWindow;" "row" "(I)[Ljava/lang/Object;" row)))
      (when
        (or (dex-if-ltz column) (dex-if-ge column (dex-array-length r)))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Couldn't read row "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  row)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string ", col "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  column)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string " from CursorWindow."))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method (dex-aget-object r column)))))
(defjava "Landroid/database/CursorWindow;" "put" "(Ljava/lang/Object;II)Z" :ret :jboolean :args
  ((v :jobject) (row :jint) (column :jint))
  :access (:private)
  (block method
    (let
      ((r (dex-sub-int row (dex-iget this "Landroid/database/CursorWindow;" "startPos" "I"))))
      (when
        (or
          (or
            (or
              (dex-if-ltz r)
              (dex-if-ge r
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;")
                  "Ljava/util/ArrayList;"
                  "size"
                  "()I")))
            (dex-if-ltz column))
          (dex-if-ge column (dex-iget this "Landroid/database/CursorWindow;" "numColumns" "I")))
        (return-from method 0))
      (let
        ((values (dex-check-cast "[Ljava/lang/Object;" (dex-invoke-virtual (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "get" "(I)Ljava/lang/Object;" r))))
        (let
          ((grow (dex-sub-long (dex-invoke-static "Landroid/database/CursorWindow;" "sizeOf" "(Ljava/lang/Object;)J" v) (dex-invoke-static "Landroid/database/CursorWindow;" "sizeOf" "(Ljava/lang/Object;)J" (dex-aget-object values column)))))
          (when
            (dex-if-gtz
              (dex-cmp-long
                (dex-add-long (dex-iget-wide this "Landroid/database/CursorWindow;" "used" "J") grow)
                (dex-iget-wide this "Landroid/database/CursorWindow;" "capacity" "J")))
            (return-from method 0))
          (dex-iput-wide this "Landroid/database/CursorWindow;" "used" "J"
            (dex-add-long (dex-iget-wide this "Landroid/database/CursorWindow;" "used" "J") grow))
          (let* ((%array-1 values) (%index-2 column)) (dex-aput-object %array-1 %index-2 v))
          (return-from method 1))))))
(defjava "Landroid/database/CursorWindow;" "getType" "(II)I" :ret :jint :args
  ((row :jint) (column :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-direct this "Landroid/database/CursorWindow;" "value" "(II)Ljava/lang/Object;" row column)))
      (when (dex-if-eqz v) (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_NULL" "I")))
      (when
        (dex-if-nez (dex-instance-of v "Ljava/lang/Long;"))
        (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_INTEGER" "I")))
      (when
        (dex-if-nez (dex-instance-of v "Ljava/lang/Double;"))
        (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_FLOAT" "I")))
      (when
        (dex-if-nez (dex-instance-of v "Ljava/lang/String;"))
        (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_STRING" "I")))
      (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_BLOB" "I")))))
(defjava "Landroid/database/CursorWindow;" "isNull" "(II)Z" :ret :jboolean :args
  ((row :jint) (column :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-eqz
          (dex-invoke-direct this "Landroid/database/CursorWindow;" "value" "(II)Ljava/lang/Object;" row column))))))
(defjava "Landroid/database/CursorWindow;" "getBlob" "(II)[B" :ret :jarray :args
  ((row :jint) (column :jint))
  :access (:public)
  (let
    ((s 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/CursorWindow;" "value" "(II)Ljava/lang/Object;" row column)))
        (when
          (or (dex-if-eqz v) (dex-if-nez (dex-instance-of v "[B")))
          (return-from method (dex-check-cast "[B" v)))
        (when
          (let
            ((%object-1 v))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/String;"))
              (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-1)) t)))
          (return-from method
            (dex-invoke-virtual s "Ljava/lang/String;" "getBytes" "(Ljava/nio/charset/Charset;)[B"
              (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "UTF_8" "Ljava/nio/charset/Charset;"))))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Landroid/database/sqlite/SQLiteException;")))
            (dex-invoke-direct %new-2 "Landroid/database/sqlite/SQLiteException;" "<init>"
              "(Ljava/lang/String;)V"
              (dex-const-string "INTEGER data in getBlob "))
            %new-2))))))
(defjava "Landroid/database/CursorWindow;" "getString" "(II)Ljava/lang/String;" :ret :jstring :args
  ((row :jint) (column :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-direct this "Landroid/database/CursorWindow;" "value" "(II)Ljava/lang/Object;" row column)))
      (when
        (or (dex-if-eqz v) (dex-if-nez (dex-instance-of v "Ljava/lang/String;")))
        (return-from method (dex-check-cast "Ljava/lang/String;" v)))
      (when
        (or
          (dex-if-nez (dex-instance-of v "Ljava/lang/Long;"))
          (dex-if-nez (dex-instance-of v "Ljava/lang/Double;")))
        (return-from method (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Landroid/database/sqlite/SQLiteException;")))
          (dex-invoke-direct %new-1 "Landroid/database/sqlite/SQLiteException;" "<init>"
            "(Ljava/lang/String;)V"
            (dex-const-string "Unable to convert BLOB to string"))
          %new-1)))))
(defjava "Landroid/database/CursorWindow;" "copyStringToBuffer" "(IILandroid/database/CharArrayBuffer;)V" :ret
  :void :args
  ((row :jint) (column :jint) (buffer :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz buffer)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "CharArrayBuffer should not be null"))
          %new-1)))
    (let
      ((s (dex-invoke-virtual this "Landroid/database/CursorWindow;" "getString" "(II)Ljava/lang/String;" row column)))
      (let
        ((c (if (dex-if-nez s) (dex-invoke-virtual s "Ljava/lang/String;" "toCharArray" "()[C") (dex-new-array "[C" 0))))
        (if
          (or
            (dex-if-eqz (dex-iget-object buffer "Landroid/database/CharArrayBuffer;" "data" "[C"))
            (dex-if-lt
              (dex-array-length (dex-iget-object buffer "Landroid/database/CharArrayBuffer;" "data" "[C"))
              (dex-array-length c)))
          (dex-iput-object buffer "Landroid/database/CharArrayBuffer;" "data" "[C" c)
          (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V" c 0
            (dex-iget-object buffer "Landroid/database/CharArrayBuffer;" "data" "[C")
            0
            (dex-array-length c)))
        (dex-iput buffer "Landroid/database/CharArrayBuffer;" "sizeCopied" "I" (dex-array-length c))))))
(defjava "Landroid/database/CursorWindow;" "getLong" "(II)J" :ret :jlong :args
  ((row :jint) (column :jint))
  :access (:public)
  (let
    ((l 0) (d 0) (s 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/CursorWindow;" "value" "(II)Ljava/lang/Object;" row column)))
        (when (dex-if-eqz v) (return-from method (dex-int-to-long 0)))
        (when
          (let
            ((%object-1 v))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Long;"))
              (progn (setq l (dex-check-cast "Ljava/lang/Long;" %object-1)) t)))
          (return-from method (dex-invoke-virtual l "Ljava/lang/Long;" "longValue" "()J")))
        (when
          (let
            ((%object-2 v))
            (and
              (dex-if-nez (dex-instance-of %object-2 "Ljava/lang/Double;"))
              (progn (setq d (dex-check-cast "Ljava/lang/Double;" %object-2)) t)))
          (return-from method (dex-invoke-virtual d "Ljava/lang/Double;" "longValue" "()J")))
        (when
          (let
            ((%object-3 v))
            (and
              (dex-if-nez (dex-instance-of %object-3 "Ljava/lang/String;"))
              (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-3)) t)))
          (dex-try
            (return-from method
              (dex-invoke-static "Ljava/lang/Long;" "parseLong" "(Ljava/lang/String;)J"
                (dex-invoke-virtual s "Ljava/lang/String;" "trim" "()Ljava/lang/String;")))
            (:catch ("Ljava/lang/NumberFormatException;") e (return-from method (dex-int-to-long 0)))))
        (dex-throw
          (let
            ((%new-4 (dex-new-instance "Landroid/database/sqlite/SQLiteException;")))
            (dex-invoke-direct %new-4 "Landroid/database/sqlite/SQLiteException;" "<init>"
              "(Ljava/lang/String;)V"
              (dex-const-string "Unable to convert BLOB to long"))
            %new-4))))))
(defjava "Landroid/database/CursorWindow;" "getDouble" "(II)D" :ret :jdouble :args
  ((row :jint) (column :jint))
  :access (:public)
  (let
    ((l 0) (d 0) (s 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/CursorWindow;" "value" "(II)Ljava/lang/Object;" row column)))
        (when (dex-if-eqz v) (return-from method (dex-int-to-double 0)))
        (when
          (let
            ((%object-1 v))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Long;"))
              (progn (setq l (dex-check-cast "Ljava/lang/Long;" %object-1)) t)))
          (return-from method
            (dex-long-to-double (dex-invoke-virtual l "Ljava/lang/Long;" "longValue" "()J"))))
        (when
          (let
            ((%object-2 v))
            (and
              (dex-if-nez (dex-instance-of %object-2 "Ljava/lang/Double;"))
              (progn (setq d (dex-check-cast "Ljava/lang/Double;" %object-2)) t)))
          (return-from method (dex-invoke-virtual d "Ljava/lang/Double;" "doubleValue" "()D")))
        (when
          (let
            ((%object-3 v))
            (and
              (dex-if-nez (dex-instance-of %object-3 "Ljava/lang/String;"))
              (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-3)) t)))
          (dex-try
            (return-from method
              (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D"
                (dex-invoke-virtual s "Ljava/lang/String;" "trim" "()Ljava/lang/String;")))
            (:catch ("Ljava/lang/NumberFormatException;") e (return-from method (dex-int-to-double 0)))))
        (dex-throw
          (let
            ((%new-4 (dex-new-instance "Landroid/database/sqlite/SQLiteException;")))
            (dex-invoke-direct %new-4 "Landroid/database/sqlite/SQLiteException;" "<init>"
              "(Ljava/lang/String;)V"
              (dex-const-string "Unable to convert BLOB to double"))
            %new-4))))))
(defjava "Landroid/database/CursorWindow;" "getShort" "(II)S" :ret :jshort :args
  ((row :jint) (column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-int-to-short
        (dex-long-to-int
          (dex-invoke-virtual this "Landroid/database/CursorWindow;" "getLong" "(II)J" row column))))))
(defjava "Landroid/database/CursorWindow;" "getInt" "(II)I" :ret :jint :args
  ((row :jint) (column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-virtual this "Landroid/database/CursorWindow;" "getLong" "(II)J" row column)))))
(defjava "Landroid/database/CursorWindow;" "getFloat" "(II)F" :ret :jfloat :args
  ((row :jint) (column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-double-to-float
        (dex-invoke-virtual this "Landroid/database/CursorWindow;" "getDouble" "(II)D" row column)))))
(defjava "Landroid/database/CursorWindow;" "putBlob" "([BII)Z" :ret :jboolean :args
  ((value :jarray) (row :jint) (column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/database/CursorWindow;" "put" "(Ljava/lang/Object;II)Z"
        (dex-check-cast "[B" (dex-invoke-virtual value "[B" "clone" "()Ljava/lang/Object;"))
        row
        column))))
(defjava "Landroid/database/CursorWindow;" "putString" "(Ljava/lang/String;II)Z" :ret :jboolean :args
  ((value :jstring) (row :jint) (column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/database/CursorWindow;" "put" "(Ljava/lang/Object;II)Z" value row
        column))))
(defjava "Landroid/database/CursorWindow;" "putLong" "(JII)Z" :ret :jboolean :args
  ((value :jlong) (row :jint) (column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/database/CursorWindow;" "put" "(Ljava/lang/Object;II)Z"
        (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" value)
        row
        column))))
(defjava "Landroid/database/CursorWindow;" "putDouble" "(DII)Z" :ret :jboolean :args
  ((value :jdouble) (row :jint) (column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/database/CursorWindow;" "put" "(Ljava/lang/Object;II)Z"
        (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" value)
        row
        column))))
(defjava "Landroid/database/CursorWindow;" "putNull" "(II)Z" :ret :jboolean :args
  ((row :jint) (column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/database/CursorWindow;" "put" "(Ljava/lang/Object;II)Z" 0 row column))))
(defjava "Landroid/database/CursorWindow;" "onAllReferencesReleased" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method (dex-invoke-virtual this "Landroid/database/CursorWindow;" "clear" "()V")))
(defjava "Landroid/database/CursorWindow;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual this "Landroid/database/CursorWindow;" "getName" "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " {"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/CursorWindow;" "rows" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "size"
            "()I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " rows}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/database/CursorWindow;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/database/CursorWindow;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/CursorWindow;" "acquireReference" "()V")
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/database/CursorWindow;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/database/CursorWindow;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/database/CursorWindow$1;")))
        (dex-invoke-direct %new-1 "Landroid/database/CursorWindow$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/database/CursorWindow$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/database/CursorWindow.java")
(defjava "Landroid/database/CursorWindow$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/database/CursorWindow$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/database/CursorWindow;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/database/CursorWindow;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/database/CursorWindow$1;" "newArray" "(I)[Landroid/database/CursorWindow;" :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/database/CursorWindow;" size))))
(defjava-class "Landroid/database/CursorWrapper;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/database/Cursor;")
  :access (:public)
  :source "android/database/CursorWrapper.java")
(defjava-field "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;" :type :jobject :access
  (:protected :final))
(defjava "Landroid/database/CursorWrapper;" "<init>" "(Landroid/database/Cursor;)V" :ret :void :args
  ((cursor :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;" cursor)))
(defjava "Landroid/database/CursorWrapper;" "getWrappedCursor" "()Landroid/database/Cursor;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;"))))
(defjava "Landroid/database/CursorWrapper;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
      "Landroid/database/Cursor;"
      "close"
      "()V")))
(defjava "Landroid/database/CursorWrapper;" "isClosed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "isClosed"
        "()Z"))))
(defjava "Landroid/database/CursorWrapper;" "getCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getCount"
        "()I"))))
(defjava "Landroid/database/CursorWrapper;" "deactivate" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
      "Landroid/database/Cursor;"
      "deactivate"
      "()V")))
(defjava "Landroid/database/CursorWrapper;" "moveToFirst" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "moveToFirst"
        "()Z"))))
(defjava "Landroid/database/CursorWrapper;" "getColumnCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getColumnCount"
        "()I"))))
(defjava "Landroid/database/CursorWrapper;" "getColumnIndex" "(Ljava/lang/String;)I" :ret :jint :args
  ((column-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getColumnIndex"
        "(Ljava/lang/String;)I"
        column-name))))
(defjava "Landroid/database/CursorWrapper;" "getColumnIndexOrThrow" "(Ljava/lang/String;)I" :ret :jint :args
  ((column-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getColumnIndexOrThrow"
        "(Ljava/lang/String;)I"
        column-name))))
(defjava "Landroid/database/CursorWrapper;" "getColumnName" "(I)Ljava/lang/String;" :ret :jstring :args
  ((column-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getColumnName"
        "(I)Ljava/lang/String;"
        column-index))))
(defjava "Landroid/database/CursorWrapper;" "getColumnNames" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getColumnNames"
        "()[Ljava/lang/String;"))))
(defjava "Landroid/database/CursorWrapper;" "getDouble" "(I)D" :ret :jdouble :args
  ((column-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getDouble"
        "(I)D"
        column-index))))
(defjava "Landroid/database/CursorWrapper;" "setExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
      "Landroid/database/Cursor;"
      "setExtras"
      "(Landroid/os/Bundle;)V"
      extras)))
(defjava "Landroid/database/CursorWrapper;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getExtras"
        "()Landroid/os/Bundle;"))))
(defjava "Landroid/database/CursorWrapper;" "getFloat" "(I)F" :ret :jfloat :args
  ((column-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getFloat"
        "(I)F"
        column-index))))
(defjava "Landroid/database/CursorWrapper;" "getInt" "(I)I" :ret :jint :args
  ((column-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getInt"
        "(I)I"
        column-index))))
(defjava "Landroid/database/CursorWrapper;" "getLong" "(I)J" :ret :jlong :args
  ((column-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getLong"
        "(I)J"
        column-index))))
(defjava "Landroid/database/CursorWrapper;" "getShort" "(I)S" :ret :jshort :args
  ((column-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getShort"
        "(I)S"
        column-index))))
(defjava "Landroid/database/CursorWrapper;" "getString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((column-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getString"
        "(I)Ljava/lang/String;"
        column-index))))
(defjava "Landroid/database/CursorWrapper;" "copyStringToBuffer" "(ILandroid/database/CharArrayBuffer;)V" :ret
  :void :args
  ((column-index :jint) (buffer :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
      "Landroid/database/Cursor;"
      "copyStringToBuffer"
      "(ILandroid/database/CharArrayBuffer;)V"
      column-index
      buffer)))
(defjava "Landroid/database/CursorWrapper;" "getBlob" "(I)[B" :ret :jarray :args
  ((column-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getBlob"
        "(I)[B"
        column-index))))
(defjava "Landroid/database/CursorWrapper;" "getWantsAllOnMoveCalls" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getWantsAllOnMoveCalls"
        "()Z"))))
(defjava "Landroid/database/CursorWrapper;" "isAfterLast" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "isAfterLast"
        "()Z"))))
(defjava "Landroid/database/CursorWrapper;" "isBeforeFirst" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "isBeforeFirst"
        "()Z"))))
(defjava "Landroid/database/CursorWrapper;" "isFirst" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "isFirst"
        "()Z"))))
(defjava "Landroid/database/CursorWrapper;" "isLast" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "isLast"
        "()Z"))))
(defjava "Landroid/database/CursorWrapper;" "getType" "(I)I" :ret :jint :args
  ((column-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getType"
        "(I)I"
        column-index))))
(defjava "Landroid/database/CursorWrapper;" "isNull" "(I)Z" :ret :jboolean :args
  ((column-index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "isNull"
        "(I)Z"
        column-index))))
(defjava "Landroid/database/CursorWrapper;" "moveToLast" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "moveToLast"
        "()Z"))))
(defjava "Landroid/database/CursorWrapper;" "move" "(I)Z" :ret :jboolean :args
  ((offset :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "move"
        "(I)Z"
        offset))))
(defjava "Landroid/database/CursorWrapper;" "moveToPosition" "(I)Z" :ret :jboolean :args
  ((position :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "moveToPosition"
        "(I)Z"
        position))))
(defjava "Landroid/database/CursorWrapper;" "moveToNext" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "moveToNext"
        "()Z"))))
(defjava "Landroid/database/CursorWrapper;" "getPosition" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getPosition"
        "()I"))))
(defjava "Landroid/database/CursorWrapper;" "moveToPrevious" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "moveToPrevious"
        "()Z"))))
(defjava "Landroid/database/CursorWrapper;" "registerContentObserver" "(Landroid/database/ContentObserver;)V"
  :ret :void
  :args ((observer :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
      "Landroid/database/Cursor;"
      "registerContentObserver"
      "(Landroid/database/ContentObserver;)V"
      observer)))
(defjava "Landroid/database/CursorWrapper;" "registerDataSetObserver" "(Landroid/database/DataSetObserver;)V"
  :ret :void
  :args ((observer :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
      "Landroid/database/Cursor;"
      "registerDataSetObserver"
      "(Landroid/database/DataSetObserver;)V"
      observer)))
(defjava "Landroid/database/CursorWrapper;" "requery" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "requery"
        "()Z"))))
(defjava "Landroid/database/CursorWrapper;" "respond" "(Landroid/os/Bundle;)Landroid/os/Bundle;" :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "respond"
        "(Landroid/os/Bundle;)Landroid/os/Bundle;"
        extras))))
(defjava "Landroid/database/CursorWrapper;" "setNotificationUri"
  "(Landroid/content/ContentResolver;Landroid/net/Uri;)V"
  :ret :void
  :args ((cr :jobject) (uri :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
      "Landroid/database/Cursor;"
      "setNotificationUri"
      "(Landroid/content/ContentResolver;Landroid/net/Uri;)V"
      cr
      uri)))
(defjava "Landroid/database/CursorWrapper;" "setNotificationUris"
  "(Landroid/content/ContentResolver;Ljava/util/List;)V"
  :ret :void
  :args ((cr :jobject) (uris :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
      "Landroid/database/Cursor;"
      "setNotificationUris"
      "(Landroid/content/ContentResolver;Ljava/util/List;)V"
      cr
      uris)))
(defjava "Landroid/database/CursorWrapper;" "getNotificationUri" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getNotificationUri"
        "()Landroid/net/Uri;"))))
(defjava "Landroid/database/CursorWrapper;" "getNotificationUris" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
        "Landroid/database/Cursor;"
        "getNotificationUris"
        "()Ljava/util/List;"))))
(defjava "Landroid/database/CursorWrapper;" "unregisterContentObserver" "(Landroid/database/ContentObserver;)V"
  :ret :void
  :args ((observer :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
      "Landroid/database/Cursor;"
      "unregisterContentObserver"
      "(Landroid/database/ContentObserver;)V"
      observer)))
(defjava "Landroid/database/CursorWrapper;" "unregisterDataSetObserver" "(Landroid/database/DataSetObserver;)V"
  :ret :void
  :args ((observer :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/database/CursorWrapper;" "mCursor" "Landroid/database/Cursor;")
      "Landroid/database/Cursor;"
      "unregisterDataSetObserver"
      "(Landroid/database/DataSetObserver;)V"
      observer)))
(defjava-class "Landroid/database/DataSetObservable;" :super "Landroid/database/Observable;" :access
  (:public)
  :source "android/database/DataSetObservable.java")
(defjava "Landroid/database/DataSetObservable;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/Observable;" "<init>" "()V")))
(defjava "Landroid/database/DataSetObservable;" "notifyChanged" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let*
          ((i (dex-sub-int (dex-invoke-virtual (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I") 1)))
          (block break-2
            (loop
              (unless (dex-if-gez i) (return-from break-2))
              (block continue-3
                (dex-invoke-virtual
                  (dex-check-cast "Landroid/database/DataSetObserver;"
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/database/Observable;" "mObservers"
                        "Ljava/util/ArrayList;")
                      "Ljava/util/ArrayList;"
                      "get"
                      "(I)Ljava/lang/Object;"
                      i))
                  "Landroid/database/DataSetObserver;"
                  "onChanged"
                  "()V"))
              (setq i (dex-sub-int i 1)))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/database/DataSetObservable;" "notifyInvalidated" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let*
          ((i (dex-sub-int (dex-invoke-virtual (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I") 1)))
          (block break-2
            (loop
              (unless (dex-if-gez i) (return-from break-2))
              (block continue-3
                (dex-invoke-virtual
                  (dex-check-cast "Landroid/database/DataSetObserver;"
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/database/Observable;" "mObservers"
                        "Ljava/util/ArrayList;")
                      "Ljava/util/ArrayList;"
                      "get"
                      "(I)Ljava/lang/Object;"
                      i))
                  "Landroid/database/DataSetObserver;"
                  "onInvalidated"
                  "()V"))
              (setq i (dex-sub-int i 1)))))
        (dex-monitor-exit %monitor-1)))))
(defjava-class "Landroid/database/DataSetObserver;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/database/DataSetObserver.java")
(defjava "Landroid/database/DataSetObserver;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/database/DataSetObserver;" "onChanged" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/database/DataSetObserver;" "onInvalidated" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/database/DatabaseErrorHandler;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/database/DatabaseErrorHandler.java")
(defjava "Landroid/database/DatabaseErrorHandler;" "onCorruption" "(Landroid/database/sqlite/SQLiteDatabase;)V"
  :ret :void
  :args ((db-obj :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/database/DatabaseUtils;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/database/DatabaseUtils.java")
(defjava-field "Landroid/database/DatabaseUtils;" "STATEMENT_SELECT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/database/DatabaseUtils;" "STATEMENT_UPDATE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/database/DatabaseUtils;" "STATEMENT_ATTACH" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/database/DatabaseUtils;" "STATEMENT_BEGIN" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/database/DatabaseUtils;" "STATEMENT_COMMIT" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/database/DatabaseUtils;" "STATEMENT_ABORT" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/database/DatabaseUtils;" "STATEMENT_PRAGMA" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/database/DatabaseUtils;" "STATEMENT_DDL" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/database/DatabaseUtils;" "STATEMENT_UNPREPARED" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/database/DatabaseUtils;" "STATEMENT_OTHER" "I" :type :jint :access
  (:public :static :final)
  :value 99)
(defjava "Landroid/database/DatabaseUtils;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/database/DatabaseUtils;" "getSqlStatementType" "(Ljava/lang/String;)I" :ret :jint :args
  ((sql :jstring))
  :access (:public :static)
  (block method
    (let
      ((s (dex-invoke-virtual sql "Ljava/lang/String;" "trim" "()Ljava/lang/String;")))
      (when
        (dex-if-lt (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I") 3)
        (return-from method (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_OTHER" "I")))
      (let
        ((p (dex-invoke-virtual (dex-invoke-virtual s "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 3) "Ljava/lang/String;" "toUpperCase" "(Ljava/util/Locale;)Ljava/lang/String;" (dex-sget-object "Ljava/util/Locale;" "ROOT" "Ljava/util/Locale;"))))
        (block break-1
          (let
            ((%switch-2 p))
            (tagbody
              (dex-string-switch %switch-2
                (("SEL") case-3)
                (("INS") case-4)
                (("UPD") case-5)
                (("REP") case-6)
                (("DEL") case-7)
                (("ATT") case-8)
                (("COM") case-9)
                (("END") case-10)
                (("ROL") case-11)
                (("BEG") case-12)
                (("PRA") case-13)
                (("CRE") case-14)
                (("DRO") case-15)
                (("ALT") case-16)
                (("ANA") case-17)
                (("DET") case-18)
                (:default case-19))
              case-3
              (return-from method (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_SELECT" "I"))
              case-4
              case-5
              case-6
              case-7
              (return-from method (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_UPDATE" "I"))
              case-8
              (return-from method (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_ATTACH" "I"))
              case-9
              case-10
              (return-from method (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_COMMIT" "I"))
              case-11
              (return-from method
                (if
                  (dex-if-nez
                    (dex-invoke-virtual
                      (dex-invoke-virtual s "Ljava/lang/String;" "toUpperCase"
                        "(Ljava/util/Locale;)Ljava/lang/String;"
                        (dex-sget-object "Ljava/util/Locale;" "ROOT" "Ljava/util/Locale;"))
                      "Ljava/lang/String;"
                      "contains"
                      "(Ljava/lang/CharSequence;)Z"
                      (dex-const-string " TO ")))
                  (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_OTHER" "I")
                  (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_ABORT" "I")))
              case-12
              (return-from method (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_BEGIN" "I"))
              case-13
              (return-from method (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_PRAGMA" "I"))
              case-14
              case-15
              case-16
              (return-from method (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_DDL" "I"))
              case-17
              case-18
              (return-from method (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_UNPREPARED" "I"))
              case-19
              (return-from method (dex-sget "Landroid/database/DatabaseUtils;" "STATEMENT_OTHER" "I")))))))))
(defjava "Landroid/database/DatabaseUtils;" "queryNumEntries"
  "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;)J"
  :ret :jlong
  :args ((db :jobject) (table :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/database/DatabaseUtils;" "longForQuery"
        "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/String;)J"
        db
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "SELECT COUNT(*) FROM "))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            table)
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
        0))))
(defjava "Landroid/database/DatabaseUtils;" "longForQuery"
  "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/String;)J"
  :ret :jlong
  :args ((db :jobject) (query :jstring) (selection-args :jarray))
  :access (:public :static)
  (block method
    (dex-try-with
      ((s (dex-invoke-virtual db "Landroid/database/sqlite/SQLiteDatabase;" "compileStatement" "(Ljava/lang/String;)Landroid/database/sqlite/SQLiteStatement;" query)))
      (progn
        (when
          (dex-if-nez selection-args)
          (let*
            ((i 0))
            (block break-1
              (loop
                (unless (dex-if-lt i (dex-array-length selection-args)) (return-from break-1))
                (block continue-2
                  (dex-invoke-virtual s "Landroid/database/sqlite/SQLiteStatement;" "bindString"
                    "(ILjava/lang/String;)V"
                    (dex-add-int i 1)
                    (dex-aget-object selection-args i)))
                (setq i (dex-add-int i 1))))))
        (return-from method
          (dex-invoke-virtual s "Landroid/database/sqlite/SQLiteStatement;" "simpleQueryForLong" "()J"))))))
(defjava "Landroid/database/DatabaseUtils;" "stringForQuery"
  "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((db :jobject) (query :jstring) (selection-args :jarray))
  :access (:public :static)
  (block method
    (dex-try-with
      ((s (dex-invoke-virtual db "Landroid/database/sqlite/SQLiteDatabase;" "compileStatement" "(Ljava/lang/String;)Landroid/database/sqlite/SQLiteStatement;" query)))
      (progn
        (when
          (dex-if-nez selection-args)
          (let*
            ((i 0))
            (block break-1
              (loop
                (unless (dex-if-lt i (dex-array-length selection-args)) (return-from break-1))
                (block continue-2
                  (dex-invoke-virtual s "Landroid/database/sqlite/SQLiteStatement;" "bindString"
                    "(ILjava/lang/String;)V"
                    (dex-add-int i 1)
                    (dex-aget-object selection-args i)))
                (setq i (dex-add-int i 1))))))
        (return-from method
          (dex-invoke-virtual s "Landroid/database/sqlite/SQLiteStatement;" "simpleQueryForString"
            "()Ljava/lang/String;"))))))
(defjava "Landroid/database/DatabaseUtils;" "appendEscapedSQLString"
  "(Ljava/lang/StringBuilder;Ljava/lang/String;)V"
  :ret :void
  :args ((sb :jobject) (sql-string :jstring))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-invoke-virtual
        (dex-invoke-virtual sb "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 39)
        "Ljava/lang/StringBuilder;"
        "append"
        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
        (dex-invoke-virtual sql-string "Ljava/lang/String;" "replace"
          "(Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Ljava/lang/String;"
          (dex-const-string "'")
          (dex-const-string "''")))
      "Ljava/lang/StringBuilder;"
      "append"
      "(C)Ljava/lang/StringBuilder;"
      39)))
(defjava "Landroid/database/DatabaseUtils;" "sqlEscapeString" "(Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((value :jstring))
  :access (:public :static)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (dex-invoke-static "Landroid/database/DatabaseUtils;" "appendEscapedSQLString"
        "(Ljava/lang/StringBuilder;Ljava/lang/String;)V"
        b
        value)
      (return-from method
        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/database/DatabaseUtils;" "cursorRowToContentValues"
  "(Landroid/database/Cursor;Landroid/content/ContentValues;)V"
  :ret :void
  :args ((cursor :jobject) (values :jobject))
  :access (:public :static)
  (block method
    (let
      ((columns (dex-invoke-interface cursor "Landroid/database/Cursor;" "getColumnNames" "()[Ljava/lang/String;")))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless (dex-if-lt i (dex-array-length columns)) (return-from break-1))
            (block continue-2
              (dex-invoke-virtual values "Landroid/content/ContentValues;" "put"
                "(Ljava/lang/String;Ljava/lang/String;)V"
                (dex-aget-object columns i)
                (dex-invoke-interface cursor "Landroid/database/Cursor;" "getString" "(I)Ljava/lang/String;" i)))
            (setq i (dex-add-int i 1))))))))
(defjava-class "Landroid/database/DefaultDatabaseErrorHandler;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/database/DatabaseErrorHandler;")
  :access (:public :final)
  :source "android/database/DefaultDatabaseErrorHandler.java")
(defjava "Landroid/database/DefaultDatabaseErrorHandler;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/database/DefaultDatabaseErrorHandler;" "onCorruption"
  "(Landroid/database/sqlite/SQLiteDatabase;)V"
  :ret :void
  :args ((db-obj :jobject))
  :access (:public)
  (block method
    (let
      ((path (dex-invoke-virtual db-obj "Landroid/database/sqlite/SQLiteDatabase;" "getPath" "()Ljava/lang/String;")))
      (when
        (and
          (dex-if-nez path)
          (not
            (dex-if-nez
              (dex-invoke-virtual path "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                (dex-const-string ":memory:")))))
        (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "deleteDatabase" "(Ljava/io/File;)Z"
          (let
            ((%new-1 (dex-new-instance "Ljava/io/File;")))
            (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" path)
            %new-1))))))
(defjava-class "Landroid/database/MatrixCursor;" :super "Landroid/database/AbstractCursor;" :access
  (:public)
  :source "android/database/MatrixCursor.java")
(defjava-field "Landroid/database/MatrixCursor;" "columns" "[Ljava/lang/String;" :type :jarray :access
  (:private :final))
(defjava-field "Landroid/database/MatrixCursor;" "rows" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/database/MatrixCursor;" "<init>" "([Ljava/lang/String;)V" :ret :void :args
  ((column-names :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/MatrixCursor;" "<init>" "([Ljava/lang/String;I)V" column-names
      16)))
(defjava "Landroid/database/MatrixCursor;" "<init>" "([Ljava/lang/String;I)V" :ret :void :args
  ((column-names :jarray) (initial-capacity :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/AbstractCursor;" "<init>" "()V")
    (dex-iput-object this "Landroid/database/MatrixCursor;" "rows" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/database/MatrixCursor;" "columns" "[Ljava/lang/String;" column-names)))
(defjava "Landroid/database/MatrixCursor;" "newRow" "()Landroid/database/MatrixCursor$RowBuilder;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((r (dex-new-array "[Ljava/lang/Object;" (dex-array-length (dex-iget-object this "Landroid/database/MatrixCursor;" "columns" "[Ljava/lang/String;")))))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/MatrixCursor;" "rows" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        r)
      (return-from method
        (let
          ((%new-1 (dex-new-instance "Landroid/database/MatrixCursor$RowBuilder;")))
          (dex-invoke-direct %new-1 "Landroid/database/MatrixCursor$RowBuilder;" "<init>"
            "(Landroid/database/MatrixCursor;[Ljava/lang/Object;)V"
            this
            r)
          %new-1)))))
(defjava "Landroid/database/MatrixCursor;" "addRow" "([Ljava/lang/Object;)V" :ret :void :args
  ((column-values :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-array-length column-values)
        (dex-array-length
          (dex-iget-object this "Landroid/database/MatrixCursor;" "columns" "[Ljava/lang/String;")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "columnNames.length = "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-array-length
                  (dex-iget-object this "Landroid/database/MatrixCursor;" "columns" "[Ljava/lang/String;")))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ", columnValues.length = "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-array-length column-values))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/MatrixCursor;" "rows" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (dex-check-cast "[Ljava/lang/Object;"
        (dex-invoke-virtual column-values "[Ljava/lang/Object;" "clone" "()Ljava/lang/Object;")))))
(defjava "Landroid/database/MatrixCursor;" "addRow" "(Ljava/lang/Iterable;)V" :ret :void :args
  ((column-values :jobject))
  :access (:public)
  (block method
    (let
      ((v (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (let
        ((%iterator-4 (dex-invoke-interface column-values "Ljava/lang/Iterable;" "iterator" "()Ljava/util/Iterator;"))
          (o 0))
        (block break-2
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-2))
            (setq o (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-3 (dex-invoke-virtual v "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" o)))))
      (dex-invoke-virtual this "Landroid/database/MatrixCursor;" "addRow" "([Ljava/lang/Object;)V"
        (dex-invoke-virtual v "Ljava/util/ArrayList;" "toArray" "()[Ljava/lang/Object;")))))
(defjava "Landroid/database/MatrixCursor;" "get" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((column :jint))
  :access (:private)
  (block method
    (when
      (or
        (dex-if-ltz column)
        (dex-if-ge column
          (dex-array-length
            (dex-iget-object this "Landroid/database/MatrixCursor;" "columns" "[Ljava/lang/String;"))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/database/CursorIndexOutOfBoundsException;")))
          (dex-invoke-direct %new-2 "Landroid/database/CursorIndexOutOfBoundsException;" "<init>"
            "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Requested column: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                column)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ", # of columns: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-array-length
                  (dex-iget-object this "Landroid/database/MatrixCursor;" "columns" "[Ljava/lang/String;")))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-invoke-virtual this "Landroid/database/MatrixCursor;" "checkPosition" "()V")
    (return-from method
      (dex-aget-object
        (dex-check-cast "[Ljava/lang/Object;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/MatrixCursor;" "rows" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "get"
            "(I)Ljava/lang/Object;"
            (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")))
        column))))
(defjava "Landroid/database/MatrixCursor;" "getCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/MatrixCursor;" "rows" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/database/MatrixCursor;" "getColumnNames" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/MatrixCursor;" "columns" "[Ljava/lang/String;"))))
(defjava "Landroid/database/MatrixCursor;" "getString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((column :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-direct this "Landroid/database/MatrixCursor;" "get" "(I)Ljava/lang/Object;" column)))
      (return-from method
        (if (dex-if-nez v) (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;") 0)))))
(defjava "Landroid/database/MatrixCursor;" "getShort" "(I)S" :ret :jshort :args
  ((column :jint))
  :access (:public)
  (let
    ((n 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/MatrixCursor;" "get" "(I)Ljava/lang/Object;" column)))
        (return-from method
          (if
            (dex-if-eqz v)
            0
            (if
              (let
                ((%object-1 v))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
                  (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
              (dex-invoke-virtual n "Ljava/lang/Number;" "shortValue" "()S")
              (dex-invoke-static "Ljava/lang/Short;" "parseShort" "(Ljava/lang/String;)S"
                (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;")))))))))
(defjava "Landroid/database/MatrixCursor;" "getInt" "(I)I" :ret :jint :args
  ((column :jint))
  :access (:public)
  (let
    ((n 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/MatrixCursor;" "get" "(I)Ljava/lang/Object;" column)))
        (return-from method
          (if
            (dex-if-eqz v)
            0
            (if
              (let
                ((%object-1 v))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
                  (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
              (dex-invoke-virtual n "Ljava/lang/Number;" "intValue" "()I")
              (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I"
                (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;")))))))))
(defjava "Landroid/database/MatrixCursor;" "getLong" "(I)J" :ret :jlong :args
  ((column :jint))
  :access (:public)
  (let
    ((n 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/MatrixCursor;" "get" "(I)Ljava/lang/Object;" column)))
        (return-from method
          (if
            (dex-if-eqz v)
            (dex-int-to-long 0)
            (if
              (let
                ((%object-1 v))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
                  (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
              (dex-invoke-virtual n "Ljava/lang/Number;" "longValue" "()J")
              (dex-invoke-static "Ljava/lang/Long;" "parseLong" "(Ljava/lang/String;)J"
                (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;")))))))))
(defjava "Landroid/database/MatrixCursor;" "getFloat" "(I)F" :ret :jfloat :args
  ((column :jint))
  :access (:public)
  (let
    ((n 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/MatrixCursor;" "get" "(I)Ljava/lang/Object;" column)))
        (return-from method
          (if
            (dex-if-eqz v)
            (dex-int-to-float 0)
            (if
              (let
                ((%object-1 v))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
                  (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
              (dex-invoke-virtual n "Ljava/lang/Number;" "floatValue" "()F")
              (dex-invoke-static "Ljava/lang/Float;" "parseFloat" "(Ljava/lang/String;)F"
                (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;")))))))))
(defjava "Landroid/database/MatrixCursor;" "getDouble" "(I)D" :ret :jdouble :args
  ((column :jint))
  :access (:public)
  (let
    ((n 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/MatrixCursor;" "get" "(I)Ljava/lang/Object;" column)))
        (return-from method
          (if
            (dex-if-eqz v)
            (dex-int-to-double 0)
            (if
              (let
                ((%object-1 v))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
                  (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
              (dex-invoke-virtual n "Ljava/lang/Number;" "doubleValue" "()D")
              (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D"
                (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;")))))))))
(defjava "Landroid/database/MatrixCursor;" "getBlob" "(I)[B" :ret :jarray :args
  ((column :jint))
  :access (:public)
  (let
    ((b 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/MatrixCursor;" "get" "(I)Ljava/lang/Object;" column)))
        (return-from method
          (if
            (let
              ((%object-1 v))
              (and
                (dex-if-nez (dex-instance-of %object-1 "[B"))
                (progn (setq b (dex-check-cast "[B" %object-1)) t)))
            b
            0))))))
(defjava "Landroid/database/MatrixCursor;" "getType" "(I)I" :ret :jint :args
  ((column :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-direct this "Landroid/database/MatrixCursor;" "get" "(I)Ljava/lang/Object;" column)))
      (when (dex-if-eqz v) (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_NULL" "I")))
      (when
        (dex-if-nez (dex-instance-of v "[B"))
        (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_BLOB" "I")))
      (when
        (or
          (dex-if-nez (dex-instance-of v "Ljava/lang/Float;"))
          (dex-if-nez (dex-instance-of v "Ljava/lang/Double;")))
        (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_FLOAT" "I")))
      (when
        (dex-if-nez (dex-instance-of v "Ljava/lang/Number;"))
        (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_INTEGER" "I")))
      (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_STRING" "I")))))
(defjava "Landroid/database/MatrixCursor;" "isNull" "(I)Z" :ret :jboolean :args
  ((column :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-eqz
          (dex-invoke-direct this "Landroid/database/MatrixCursor;" "get" "(I)Ljava/lang/Object;" column))))))
(defjava-class "Landroid/database/MatrixCursor$RowBuilder;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/database/MatrixCursor.java"
  :outer "Landroid/database/MatrixCursor;")
(defjava-field "Landroid/database/MatrixCursor$RowBuilder;" "this$0" "Landroid/database/MatrixCursor;" :type
  :jobject :access
  (:final :synthetic))
(defjava-field "Landroid/database/MatrixCursor$RowBuilder;" "row" "[Ljava/lang/Object;" :type :jarray :access
  (:private :final))
(defjava-field "Landroid/database/MatrixCursor$RowBuilder;" "index" "I" :type :jint :access (:private))
(defjava "Landroid/database/MatrixCursor$RowBuilder;" "<init>"
  "(Landroid/database/MatrixCursor;[Ljava/lang/Object;)V"
  :ret :void
  :args ((%outer :jobject) (row :jarray))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/database/MatrixCursor$RowBuilder;" "this$0"
      "Landroid/database/MatrixCursor;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/database/MatrixCursor$RowBuilder;" "row" "[Ljava/lang/Object;" row)))
(defjava "Landroid/database/MatrixCursor$RowBuilder;" "add"
  "(Ljava/lang/Object;)Landroid/database/MatrixCursor$RowBuilder;"
  :ret :jobject
  :args ((column-value :jobject))
  :access (:public)
  (block method
    (let*
      ((%array-1 (dex-iget-object this "Landroid/database/MatrixCursor$RowBuilder;" "row" "[Ljava/lang/Object;"))
        (%index-2
          (let*
            ((%old-3 (dex-iget this "Landroid/database/MatrixCursor$RowBuilder;" "index" "I"))
              (%new-4 (dex-add-int %old-3 1)))
            (dex-iput this "Landroid/database/MatrixCursor$RowBuilder;" "index" "I" %new-4)
            %old-3)))
      (dex-aput-object %array-1 %index-2 column-value))
    (return-from method this)))
(defjava "Landroid/database/MatrixCursor$RowBuilder;" "add"
  "(Ljava/lang/String;Ljava/lang/Object;)Landroid/database/MatrixCursor$RowBuilder;"
  :ret :jobject
  :args ((column-name :jstring) (value :jobject))
  :access (:public)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i
              (dex-array-length
                (dex-iget-object
                  (dex-iget-object this "Landroid/database/MatrixCursor$RowBuilder;" "this$0"
                    "Landroid/database/MatrixCursor;")
                  "Landroid/database/MatrixCursor;"
                  "columns"
                  "[Ljava/lang/String;")))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-aget-object
                    (dex-iget-object
                      (dex-iget-object this "Landroid/database/MatrixCursor$RowBuilder;" "this$0"
                        "Landroid/database/MatrixCursor;")
                      "Landroid/database/MatrixCursor;"
                      "columns"
                      "[Ljava/lang/String;")
                    i)
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  column-name))
              (let*
                ((%array-3 (dex-iget-object this "Landroid/database/MatrixCursor$RowBuilder;" "row" "[Ljava/lang/Object;"))
                  (%index-4 i))
                (dex-aput-object %array-3 %index-4 value))))
          (setq i (dex-add-int i 1)))))
    (return-from method this)))
(defjava-class "Landroid/database/Observable;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/database/Observable.java")
(defjava-field "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;" :type :jobject :access
  (:protected :final))
(defjava "Landroid/database/Observable;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/database/Observable;" "registerObserver" "(Ljava/lang/Object;)V" :ret :void :args
  ((observer :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz observer)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "The observer is null."))
          %new-1)))
    (let
      ((%monitor-2 (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-2)
      (unwind-protect
        (progn
          (when
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "contains"
                "(Ljava/lang/Object;)Z"
                observer))
            (dex-throw
              (let
                ((%new-4 (dex-new-instance "Ljava/lang/IllegalStateException;")))
                (dex-invoke-direct %new-4 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
                  (let
                    ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "Observer "))
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                      observer)
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string " is already registered."))
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;")))
                %new-4)))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "add"
            "(Ljava/lang/Object;)Z"
            observer))
        (dex-monitor-exit %monitor-2)))))
(defjava "Landroid/database/Observable;" "unregisterObserver" "(Ljava/lang/Object;)V" :ret :void :args
  ((observer :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz observer)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "The observer is null."))
          %new-1)))
    (let
      ((%monitor-2 (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-2)
      (unwind-protect
        (let
          ((index (dex-invoke-virtual (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "indexOf" "(Ljava/lang/Object;)I" observer)))
          (when
            (dex-if-eq index -1)
            (dex-throw
              (let
                ((%new-4 (dex-new-instance "Ljava/lang/IllegalStateException;")))
                (dex-invoke-direct %new-4 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
                  (let
                    ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "Observer "))
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                      observer)
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string " was not registered."))
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;")))
                %new-4)))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "remove"
            "(I)Ljava/lang/Object;"
            index))
        (dex-monitor-exit %monitor-2)))))
(defjava "Landroid/database/Observable;" "unregisterAll" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/database/Observable;" "mObservers" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "clear"
          "()V")
        (dex-monitor-exit %monitor-1)))))
(defjava-class "Landroid/database/SQLException;" :super "Ljava/lang/RuntimeException;" :access
  (:public)
  :source "android/database/SQLException.java")
(defjava "Landroid/database/SQLException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "()V")))
(defjava "Landroid/database/SQLException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/SQLException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/StaleDataException;" :super "Ljava/lang/RuntimeException;" :access
  (:public)
  :source "android/database/StaleDataException.java")
(defjava "Landroid/database/StaleDataException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "()V")))
(defjava "Landroid/database/StaleDataException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((description :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V" description)))
(defjava-class "Landroid/database/sqlite/SQLiteAbortException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteAbortException.java")
(defjava "Landroid/database/sqlite/SQLiteAbortException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteAbortException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteAbortException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteAccessPermException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteAccessPermException.java")
(defjava "Landroid/database/sqlite/SQLiteAccessPermException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteAccessPermException;" "<init>" "(Ljava/lang/String;)V" :ret :void
  :args ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteAccessPermException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteBindOrColumnIndexOutOfRangeException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteBindOrColumnIndexOutOfRangeException.java")
(defjava "Landroid/database/sqlite/SQLiteBindOrColumnIndexOutOfRangeException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteBindOrColumnIndexOutOfRangeException;" "<init>"
  "(Ljava/lang/String;)V"
  :ret :void
  :args ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteBindOrColumnIndexOutOfRangeException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteBlobTooBigException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteBlobTooBigException.java")
(defjava "Landroid/database/sqlite/SQLiteBlobTooBigException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteBlobTooBigException;" "<init>" "(Ljava/lang/String;)V" :ret :void
  :args ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteBlobTooBigException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteCantOpenDatabaseException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteCantOpenDatabaseException.java")
(defjava "Landroid/database/sqlite/SQLiteCantOpenDatabaseException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteCantOpenDatabaseException;" "<init>" "(Ljava/lang/String;)V" :ret
  :void :args
  ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteCantOpenDatabaseException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteClosable;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/io/Closeable;")
  :access (:public :abstract)
  :source "android/database/sqlite/SQLiteClosable.java")
(defjava-field "Landroid/database/sqlite/SQLiteClosable;" "references" "I" :type :jint :access (:private))
(defjava "Landroid/database/sqlite/SQLiteClosable;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/database/sqlite/SQLiteClosable;" "references" "I" 1)))
(defjava "Landroid/database/sqlite/SQLiteClosable;" "onAllReferencesReleased" "()V" :ret :void :args
  ()
  :access (:protected :abstract))
(defjava "Landroid/database/sqlite/SQLiteClosable;" "acquireReference" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (when
            (dex-if-lez (dex-iget this "Landroid/database/sqlite/SQLiteClosable;" "references" "I"))
            (dex-throw
              (let
                ((%new-3 (dex-new-instance "Ljava/lang/IllegalStateException;")))
                (dex-invoke-direct %new-3 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
                  (let
                    ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "attempt to re-open an already-closed object: "))
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                      this)
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;")))
                %new-3)))
          (dex-iput this "Landroid/database/sqlite/SQLiteClosable;" "references" "I"
            (dex-add-int (dex-iget this "Landroid/database/sqlite/SQLiteClosable;" "references" "I") 1)))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/database/sqlite/SQLiteClosable;" "releaseReference" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((last 0))
      (let
        ((%monitor-1 this))
        (dex-monitor-enter %monitor-1)
        (unwind-protect
          (setq last
            (b2i
              (dex-if-eqz
                (let*
                  ((%old-2 (dex-iget this "Landroid/database/sqlite/SQLiteClosable;" "references" "I"))
                    (%new-3 (dex-sub-int %old-2 1)))
                  (dex-iput this "Landroid/database/sqlite/SQLiteClosable;" "references" "I" %new-3)
                  %new-3))))
          (dex-monitor-exit %monitor-1)))
      (when
        (dex-if-nez last)
        (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteClosable;" "onAllReferencesReleased" "()V")))))
(defjava "Landroid/database/sqlite/SQLiteClosable;" "releaseReferenceFromContainer" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteClosable;" "releaseReference" "()V")))
(defjava "Landroid/database/sqlite/SQLiteClosable;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteClosable;" "releaseReference" "()V")))
(defjava-class "Landroid/database/sqlite/SQLiteConstraintException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteConstraintException.java")
(defjava "Landroid/database/sqlite/SQLiteConstraintException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteConstraintException;" "<init>" "(Ljava/lang/String;)V" :ret :void
  :args ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteConstraintException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteCursor;" :super "Landroid/database/AbstractCursor;" :access
  (:public)
  :source "android/database/sqlite/SQLiteCursor.java")
(defjava-field "Landroid/database/sqlite/SQLiteCursor;" "query" "Landroid/database/sqlite/SQLiteQuery;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteCursor;" "driver" "Landroid/database/sqlite/SQLiteCursorDriver;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteCursor;" "columns" "[Ljava/lang/String;" :type :jarray :access
  (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteCursor;" "rows" "Ljava/util/ArrayList;" :type :jobject :access
  (:private))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "<init>"
  "(Landroid/database/sqlite/SQLiteCursorDriver;Ljava/lang/String;Landroid/database/sqlite/SQLiteQuery;)V"
  :ret :void
  :args ((driver :jobject) (edit-table :jstring) (query :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/AbstractCursor;" "<init>" "()V")
    (dex-iput-object this "Landroid/database/sqlite/SQLiteCursor;" "driver"
      "Landroid/database/sqlite/SQLiteCursorDriver;"
      driver)
    (dex-iput-object this "Landroid/database/sqlite/SQLiteCursor;" "query"
      "Landroid/database/sqlite/SQLiteQuery;"
      query)
    (dex-iput-object this "Landroid/database/sqlite/SQLiteCursor;" "columns" "[Ljava/lang/String;"
      (dex-invoke-virtual query "Landroid/database/sqlite/SQLiteQuery;" "getColumnNames"
        "()[Ljava/lang/String;"))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "<init>"
  "(Landroid/database/sqlite/SQLiteDatabase;Landroid/database/sqlite/SQLiteCursorDriver;Ljava/lang/String;Landroid/database/sqlite/SQLiteQuery;)V"
  :ret :void
  :args ((db :jobject) (driver :jobject) (edit-table :jstring) (query :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "<init>"
      "(Landroid/database/sqlite/SQLiteCursorDriver;Ljava/lang/String;Landroid/database/sqlite/SQLiteQuery;)V"
      driver
      edit-table
      query)))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "rows" "()Ljava/util/ArrayList;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Landroid/database/sqlite/SQLiteCursor;" "rows" "Ljava/util/ArrayList;"))
      (dex-iput-object this "Landroid/database/sqlite/SQLiteCursor;" "rows" "Ljava/util/ArrayList;"
        (dex-check-cast "Ljava/util/ArrayList;"
          (dex-invoke-virtual
            (dex-iget-object
              (dex-iget-object this "Landroid/database/sqlite/SQLiteCursor;" "query"
                "Landroid/database/sqlite/SQLiteQuery;")
              "Landroid/database/sqlite/SQLiteProgram;"
              "database"
              "Landroid/database/sqlite/SQLiteDatabase;")
            "Landroid/database/sqlite/SQLiteDatabase;"
            "withStatement"
            "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
            (dex-iget-object
              (dex-iget-object this "Landroid/database/sqlite/SQLiteCursor;" "query"
                "Landroid/database/sqlite/SQLiteQuery;")
              "Landroid/database/sqlite/SQLiteProgram;"
              "sql"
              "Ljava/lang/String;")
            (dex-iget-object
              (dex-iget-object this "Landroid/database/sqlite/SQLiteCursor;" "query"
                "Landroid/database/sqlite/SQLiteQuery;")
              "Landroid/database/sqlite/SQLiteProgram;"
              "args"
              "[Ljava/lang/Object;")
            (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
              (:invoke-static "Landroid/database/sqlite/SQLiteCursor;" "lambda$rows$0"
                "(J)Ljava/util/ArrayList;"))))))
    (return-from method
      (dex-iget-object this "Landroid/database/sqlite/SQLiteCursor;" "rows" "Ljava/util/ArrayList;"))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "get" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((column :jint))
  :access (:private)
  (block method
    (when
      (or
        (dex-if-ltz column)
        (dex-if-ge column
          (dex-array-length
            (dex-iget-object this "Landroid/database/sqlite/SQLiteCursor;" "columns" "[Ljava/lang/String;"))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Couldn't read row "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ", col "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                column)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " from CursorWindow."))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (when
      (or
        (dex-if-ltz (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I"))
        (dex-if-ge
          (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
          (dex-invoke-virtual
            (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "rows" "()Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "size"
            "()I")))
      (dex-throw
        (let
          ((%new-3 (dex-new-instance "Landroid/database/CursorIndexOutOfBoundsException;")))
          (dex-invoke-direct %new-3 "Landroid/database/CursorIndexOutOfBoundsException;" "<init>" "(II)V"
            (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")
            (dex-invoke-virtual
              (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "rows" "()Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "size"
              "()I"))
          %new-3)))
    (return-from method
      (dex-aget-object
        (dex-check-cast "[Ljava/lang/Object;"
          (dex-invoke-virtual
            (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "rows" "()Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "get"
            "(I)Ljava/lang/Object;"
            (dex-iget this "Landroid/database/AbstractCursor;" "mPos" "I")))
        column))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "getDatabase" "()Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/database/sqlite/SQLiteCursor;" "query"
          "Landroid/database/sqlite/SQLiteQuery;")
        "Landroid/database/sqlite/SQLiteProgram;"
        "database"
        "Landroid/database/sqlite/SQLiteDatabase;"))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "getCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "rows" "()Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "getColumnNames" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/sqlite/SQLiteCursor;" "columns" "[Ljava/lang/String;"))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "getString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((column :jint))
  :access (:public)
  (let
    ((b 0) (d 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "get" "(I)Ljava/lang/Object;" column)))
        (when
          (let
            ((%object-1 v))
            (and
              (dex-if-nez (dex-instance-of %object-1 "[B"))
              (progn (setq b (dex-check-cast "[B" %object-1)) t)))
          (return-from method
            (let
              ((%new-2 (dex-new-instance "Ljava/lang/String;")))
              (dex-invoke-direct %new-2 "Ljava/lang/String;" "<init>" "([BLjava/nio/charset/Charset;)V" b
                (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "UTF_8" "Ljava/nio/charset/Charset;"))
              %new-2)))
        (when
          (and
            (and
              (let
                ((%object-3 v))
                (and
                  (dex-if-nez (dex-instance-of %object-3 "Ljava/lang/Double;"))
                  (progn (setq d (dex-check-cast "Ljava/lang/Double;" %object-3)) t)))
              (dex-if-eqz
                (dex-cmpl-double
                  (dex-invoke-virtual d "Ljava/lang/Double;" "doubleValue" "()D")
                  (dex-invoke-static "Ljava/lang/Math;" "rint" "(D)D"
                    (dex-invoke-virtual d "Ljava/lang/Double;" "doubleValue" "()D")))))
            (not
              (dex-if-nez
                (dex-invoke-static "Ljava/lang/Double;" "isInfinite" "(D)Z"
                  (dex-invoke-virtual d "Ljava/lang/Double;" "doubleValue" "()D")))))
          (return-from method
            (dex-invoke-static "Ljava/lang/Double;" "toString" "(D)Ljava/lang/String;"
              (dex-invoke-virtual d "Ljava/lang/Double;" "doubleValue" "()D"))))
        (return-from method
          (if (dex-if-nez v) (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;") 0))))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "num" "(Ljava/lang/Object;)D" :ret :jdouble :args
  ((v :jobject))
  :access (:private :static)
  (let
    ((n 0))
    (block method
      (when (dex-if-eqz v) (return-from method (dex-int-to-double 0)))
      (when
        (let
          ((%object-1 v))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
            (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
        (return-from method (dex-invoke-virtual n "Ljava/lang/Number;" "doubleValue" "()D")))
      (dex-try
        (return-from method
          (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D"
            (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;")))
        (:catch ("Ljava/lang/NumberFormatException;") e (return-from method (dex-int-to-double 0)))))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "getShort" "(I)S" :ret :jshort :args
  ((column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-int-to-short
        (dex-long-to-int
          (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteCursor;" "getLong" "(I)J" column))))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "getInt" "(I)I" :ret :jint :args
  ((column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteCursor;" "getLong" "(I)J" column)))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "getLong" "(I)J" :ret :jlong :args
  ((column :jint))
  :access (:public)
  (let
    ((l 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "get" "(I)Ljava/lang/Object;" column)))
        (return-from method
          (if
            (let
              ((%object-1 v))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Long;"))
                (progn (setq l (dex-check-cast "Ljava/lang/Long;" %object-1)) t)))
            (dex-invoke-virtual l "Ljava/lang/Long;" "longValue" "()J")
            (dex-double-to-long
              (dex-invoke-static "Landroid/database/sqlite/SQLiteCursor;" "num" "(Ljava/lang/Object;)D" v))))))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "getFloat" "(I)F" :ret :jfloat :args
  ((column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-double-to-float
        (dex-invoke-static "Landroid/database/sqlite/SQLiteCursor;" "num" "(Ljava/lang/Object;)D"
          (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "get" "(I)Ljava/lang/Object;" column))))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "getDouble" "(I)D" :ret :jdouble :args
  ((column :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/database/sqlite/SQLiteCursor;" "num" "(Ljava/lang/Object;)D"
        (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "get" "(I)Ljava/lang/Object;" column)))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "getBlob" "(I)[B" :ret :jarray :args
  ((column :jint))
  :access (:public)
  (let
    ((b 0))
    (block method
      (let
        ((v (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "get" "(I)Ljava/lang/Object;" column)))
        (return-from method
          (if
            (let
              ((%object-1 v))
              (and
                (dex-if-nez (dex-instance-of %object-1 "[B"))
                (progn (setq b (dex-check-cast "[B" %object-1)) t)))
            b
            (if
              (dex-if-nez v)
              (dex-invoke-virtual
                (dex-invoke-virtual v "Ljava/lang/Object;" "toString" "()Ljava/lang/String;")
                "Ljava/lang/String;"
                "getBytes"
                "(Ljava/nio/charset/Charset;)[B"
                (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "UTF_8" "Ljava/nio/charset/Charset;"))
              0)))))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "getType" "(I)I" :ret :jint :args
  ((column :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "get" "(I)Ljava/lang/Object;" column)))
      (when (dex-if-eqz v) (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_NULL" "I")))
      (when
        (dex-if-nez (dex-instance-of v "Ljava/lang/Long;"))
        (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_INTEGER" "I")))
      (when
        (dex-if-nez (dex-instance-of v "Ljava/lang/Double;"))
        (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_FLOAT" "I")))
      (when
        (dex-if-nez (dex-instance-of v "[B"))
        (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_BLOB" "I")))
      (return-from method (dex-sget "Landroid/database/Cursor;" "FIELD_TYPE_STRING" "I")))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "isNull" "(I)Z" :ret :jboolean :args
  ((column :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-eqz
          (dex-invoke-direct this "Landroid/database/sqlite/SQLiteCursor;" "get" "(I)Ljava/lang/Object;" column))))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "requery" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/database/sqlite/SQLiteCursor;" "rows" "Ljava/util/ArrayList;" 0)
    (return-from method 1)))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/database/AbstractCursor;" "close" "()V")
    (dex-iput-object this "Landroid/database/sqlite/SQLiteCursor;" "rows" "Ljava/util/ArrayList;" 0)
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/database/sqlite/SQLiteCursor;" "driver"
          "Landroid/database/sqlite/SQLiteCursorDriver;"))
      (dex-invoke-interface
        (dex-iget-object this "Landroid/database/sqlite/SQLiteCursor;" "driver"
          "Landroid/database/sqlite/SQLiteCursorDriver;")
        "Landroid/database/sqlite/SQLiteCursorDriver;"
        "cursorClosed"
        "()V"))))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "setSelectionArguments" "([Ljava/lang/String;)V" :ret :void
  :args ((selection-args :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/sqlite/SQLiteCursor;" "query"
        "Landroid/database/sqlite/SQLiteQuery;")
      "Landroid/database/sqlite/SQLiteQuery;"
      "bindAllArgsAsStrings"
      "([Ljava/lang/String;)V"
      selection-args)
    (dex-iput-object this "Landroid/database/sqlite/SQLiteCursor;" "rows" "Ljava/util/ArrayList;" 0)))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "setWindow" "(Ljava/lang/Object;)V" :ret :void :args
  ((window :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "setFillWindowForwardOnly" "(Z)V" :ret :void :args
  ((fill-window-forward-only :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/database/sqlite/SQLiteCursor;" "lambda$rows$0" "(J)Ljava/util/ArrayList;" :ret :jobject
  :args ((s :jlong))
  :access (:private :static :synthetic)
  (block method
    (let
      ((out (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (let
        ((n (dex-invoke-static "Lsnx/android/db/SQLite;" "columnCount" "(J)I" s)))
        (block break-2
          (loop
            (unless
              (dex-if-eq
                (dex-invoke-static "Lsnx/android/db/SQLite;" "step" "(J)I" s)
                (dex-sget "Lsnx/android/db/SQLite;" "ROW" "I"))
              (return-from break-2))
            (block continue-3
              (let
                ((row (dex-new-array "[Ljava/lang/Object;" n)))
                (let*
                  ((i 0))
                  (block break-4
                    (loop
                      (unless (dex-if-lt i n) (return-from break-4))
                      (block continue-5
                        (block break-6
                          (let
                            ((%switch-7 (dex-invoke-static "Lsnx/android/db/SQLite;" "columnType" "(JI)I" s i)))
                            (tagbody
                              (dex-sparse-switch %switch-7
                                ((1) case-8)
                                ((2) case-11)
                                ((3) case-14)
                                ((4) case-17)
                                (:default case-20))
                              case-8
                              (let*
                                ((%array-9 row) (%index-10 i))
                                (dex-aput-object %array-9 %index-10
                                  (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;"
                                    (dex-invoke-static "Lsnx/android/db/SQLite;" "columnLong" "(JI)J" s i))))
                              (return-from break-6)
                              case-11
                              (let*
                                ((%array-12 row) (%index-13 i))
                                (dex-aput-object %array-12 %index-13
                                  (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;"
                                    (dex-invoke-static "Lsnx/android/db/SQLite;" "columnDouble" "(JI)D" s i))))
                              (return-from break-6)
                              case-14
                              (let*
                                ((%array-15 row) (%index-16 i))
                                (dex-aput-object %array-15 %index-16
                                  (dex-invoke-static "Lsnx/android/db/SQLite;" "columnString"
                                    "(JI)Ljava/lang/String;"
                                    s
                                    i)))
                              (return-from break-6)
                              case-17
                              (let*
                                ((%array-18 row) (%index-19 i))
                                (dex-aput-object %array-18 %index-19
                                  (dex-invoke-static "Lsnx/android/db/SQLite;" "columnBlob" "(JI)[B" s i)))
                              (return-from break-6)
                              case-20
                              (let* ((%array-21 row) (%index-22 i)) (dex-aput-object %array-21 %index-22 0))
                              (return-from break-6)))))
                      (setq i (dex-add-int i 1)))))
                (dex-invoke-virtual out "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" row)))))
        (return-from method out)))))
(defjava-class "Landroid/database/sqlite/SQLiteCursorDriver;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/database/sqlite/SQLiteCursorDriver.java")
(defjava "Landroid/database/sqlite/SQLiteCursorDriver;" "query"
  "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;[Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((factory :jobject) (bind-args :jarray))
  :access (:public :abstract))
(defjava "Landroid/database/sqlite/SQLiteCursorDriver;" "cursorDeactivated" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/sqlite/SQLiteCursorDriver;" "cursorRequeried" "(Landroid/database/Cursor;)V" :ret
  :void :args
  ((cursor :jobject))
  :access (:public :abstract))
(defjava "Landroid/database/sqlite/SQLiteCursorDriver;" "cursorClosed" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/sqlite/SQLiteCursorDriver;" "setBindArguments" "([Ljava/lang/String;)V" :ret :void
  :args ((bind-args :jarray))
  :access (:public :abstract))
(defjava-class "Landroid/database/sqlite/SQLiteDatabase;" :super "Landroid/database/sqlite/SQLiteClosable;"
  :access (:public :final)
  :source "android/database/sqlite/SQLiteDatabase.java")
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT_ROLLBACK" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT_ABORT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT_FAIL" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT_IGNORE" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT_REPLACE" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "OPEN_READWRITE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "OPEN_READONLY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "NO_LOCALIZED_COLLATORS" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "CREATE_IF_NECESSARY" "I" :type :jint :access
  (:public :static :final)
  :value 268435456)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "ENABLE_WRITE_AHEAD_LOGGING" "I" :type :jint :access
  (:public :static :final)
  :value 536870912)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "MAX_SQL_CACHE_SIZE" "I" :type :jint :access
  (:public :static :final)
  :value 100)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "SQLITE_MAX_LIKE_PATTERN_LENGTH" "I" :type :jint
  :access (:public :static :final)
  :value 50000)
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "JOURNAL_MODE_WAL" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "WAL"))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "JOURNAL_MODE_DELETE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "DELETE"))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "SYNC_MODE_NORMAL" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "NORMAL"))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "SYNC_MODE_FULL" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "FULL"))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT" "[Ljava/lang/String;" :type :jarray
  :access (:private :static :final))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "path" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "flags" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "errorHandler"
  "Landroid/database/DatabaseErrorHandler;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "handle" "J" :type :jlong :access (:private))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "lock" "Ljava/util/concurrent/locks/ReentrantLock;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "depth" "I" :type :jint :access (:private))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "markedSuccessful" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "childFailed" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "listeners" "Ljava/util/ArrayList;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase;" "wal" "Z" :type :jboolean :access (:private))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "<init>"
  "(Ljava/lang/String;ILandroid/database/DatabaseErrorHandler;)V"
  :ret :void
  :args ((path :jstring) (flags :jint) (error-handler :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteClosable;" "<init>" "()V")
    (dex-iput-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
      "Ljava/util/concurrent/locks/ReentrantLock;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/concurrent/locks/ReentrantLock;")))
        (dex-invoke-direct %new-1 "Ljava/util/concurrent/locks/ReentrantLock;" "<init>" "(Z)V" 1)
        %new-1))
    (dex-iput-object this "Landroid/database/sqlite/SQLiteDatabase;" "listeners" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/database/sqlite/SQLiteDatabase;" "path" "Ljava/lang/String;" path)
    (dex-iput this "Landroid/database/sqlite/SQLiteDatabase;" "flags" "I" flags)
    (dex-iput-object this "Landroid/database/sqlite/SQLiteDatabase;" "errorHandler"
      "Landroid/database/DatabaseErrorHandler;"
      (if
        (dex-if-nez error-handler)
        error-handler
        (let
          ((%new-3 (dex-new-instance "Landroid/database/DefaultDatabaseErrorHandler;")))
          (dex-invoke-direct %new-3 "Landroid/database/DefaultDatabaseErrorHandler;" "<init>" "()V")
          %new-3)))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "open" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (let
      ((f (if (dex-if-nez (dex-and-int (dex-iget this "Landroid/database/sqlite/SQLiteDatabase;" "flags" "I") (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "OPEN_READONLY" "I"))) (dex-sget "Lsnx/android/db/SQLite;" "OPEN_READONLY" "I") (dex-sget "Lsnx/android/db/SQLite;" "OPEN_READWRITE" "I"))))
      (when
        (dex-if-nez
          (dex-and-int
            (dex-iget this "Landroid/database/sqlite/SQLiteDatabase;" "flags" "I")
            (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CREATE_IF_NECESSARY" "I")))
        (setq f (dex-or-int f (dex-sget "Lsnx/android/db/SQLite;" "OPEN_CREATE" "I"))))
      (when
        (not
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "path" "Ljava/lang/String;")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              (dex-const-string ":memory:"))))
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-virtual
              (let
                ((%new-1 (dex-new-instance "Ljava/io/File;")))
                (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V"
                  (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "path" "Ljava/lang/String;"))
                %new-1)
              "Ljava/io/File;"
              "getAbsoluteFile"
              "()Ljava/io/File;")
            "Ljava/io/File;"
            "getParentFile"
            "()Ljava/io/File;")
          "Ljava/io/File;"
          "mkdirs"
          "()Z"))
      (dex-try
        (dex-iput-wide this "Landroid/database/sqlite/SQLiteDatabase;" "handle" "J"
          (dex-invoke-static "Lsnx/android/db/SQLite;" "open" "(Ljava/lang/String;I)J"
            (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "path" "Ljava/lang/String;")
            f))
        (:catch
          ("Ljava/lang/RuntimeException;")
          e
          (dex-throw
            (let
              ((%new-3 (dex-new-instance "Landroid/database/sqlite/SQLiteCantOpenDatabaseException;")))
              (dex-invoke-direct %new-3 "Landroid/database/sqlite/SQLiteCantOpenDatabaseException;" "<init>"
                "(Ljava/lang/String;Ljava/lang/Throwable;)V"
                (let
                  ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "Cannot open database '"))
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "path"
                      "Ljava/lang/String;"))
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "': "))
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-invoke-virtual e "Ljava/lang/RuntimeException;" "getMessage" "()Ljava/lang/String;"))
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
                e)
              %new-3)))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "handle" "()J" :ret :jlong :args
  ()
  (block method
    (when
      (dex-if-eqz
        (dex-cmp-long
          (dex-iget-wide this "Landroid/database/sqlite/SQLiteDatabase;" "handle" "J")
          (dex-int-to-long 0)))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "attempt to re-open an already-closed object: SQLiteDatabase: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "path" "Ljava/lang/String;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (return-from method (dex-iget-wide this "Landroid/database/sqlite/SQLiteDatabase;" "handle" "J"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "withStatement"
  "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
  :ret :jobject
  :args ((sql :jstring) (args :jarray) (use :jobject))
  (let
    ((b 0) (n 0) (b-2 0))
    (block method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
          "Ljava/util/concurrent/locks/ReentrantLock;")
        "Ljava/util/concurrent/locks/ReentrantLock;"
        "lock"
        "()V")
      (dex-try
        (let
          ((s 0))
          (dex-try
            (setq s
              (dex-invoke-static "Lsnx/android/db/SQLite;" "prepare" "(JLjava/lang/String;)J"
                (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "handle" "()J")
                sql))
            (:catch
              ("Ljava/lang/RuntimeException;")
              e
              (dex-throw
                (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "translate"
                  "(Ljava/lang/RuntimeException;Ljava/lang/String;)Landroid/database/sqlite/SQLiteException;"
                  e
                  sql))))
          (dex-try
            (progn
              (when
                (dex-if-nez args)
                (let*
                  ((i 0))
                  (block break-1
                    (loop
                      (unless (dex-if-lt i (dex-array-length args)) (return-from break-1))
                      (block continue-2
                        (let
                          ((a (dex-aget-object args i)))
                          (if
                            (dex-if-eqz a)
                            (dex-invoke-static "Lsnx/android/db/SQLite;" "bindNull" "(JI)V" s
                              (dex-add-int i 1))
                            (if
                              (let
                                ((%object-3 a))
                                (and
                                  (dex-if-nez (dex-instance-of %object-3 "[B"))
                                  (progn (setq b (dex-check-cast "[B" %object-3)) t)))
                              (dex-invoke-static "Lsnx/android/db/SQLite;" "bindBlob" "(JI[B)V" s
                                (dex-add-int i 1)
                                b)
                              (if
                                (or
                                  (dex-if-nez (dex-instance-of a "Ljava/lang/Double;"))
                                  (dex-if-nez (dex-instance-of a "Ljava/lang/Float;")))
                                (dex-invoke-static "Lsnx/android/db/SQLite;" "bindDouble" "(JID)V" s
                                  (dex-add-int i 1)
                                  (dex-invoke-virtual
                                    (dex-check-cast "Ljava/lang/Number;" a)
                                    "Ljava/lang/Number;"
                                    "doubleValue"
                                    "()D"))
                                (if
                                  (let
                                    ((%object-4 a))
                                    (and
                                      (dex-if-nez (dex-instance-of %object-4 "Ljava/lang/Number;"))
                                      (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-4)) t)))
                                  (dex-invoke-static "Lsnx/android/db/SQLite;" "bindLong" "(JIJ)V" s
                                    (dex-add-int i 1)
                                    (dex-invoke-virtual n "Ljava/lang/Number;" "longValue" "()J"))
                                  (if
                                    (let
                                      ((%object-5 a))
                                      (and
                                        (dex-if-nez (dex-instance-of %object-5 "Ljava/lang/Boolean;"))
                                        (progn (setq b-2 (dex-check-cast "Ljava/lang/Boolean;" %object-5)) t)))
                                    (dex-invoke-static "Lsnx/android/db/SQLite;" "bindLong" "(JIJ)V" s
                                      (dex-add-int i 1)
                                      (dex-int-to-long (if (dex-if-nez b-2) 1 0)))
                                    (dex-invoke-static "Lsnx/android/db/SQLite;" "bindString"
                                      "(JILjava/lang/String;)V"
                                      s
                                      (dex-add-int i 1)
                                      (dex-invoke-virtual a "Ljava/lang/Object;" "toString"
                                        "()Ljava/lang/String;")))))))))
                      (setq i (dex-add-int i 1))))))
              (return-from method
                (dex-invoke-interface use "Landroid/database/sqlite/SQLiteDatabase$Use;" "on"
                  "(J)Ljava/lang/Object;"
                  s)))
            (:catch ("Landroid/database/sqlite/SQLiteException;") e-2 (dex-throw e-2))
            (:catch
              ("Ljava/lang/RuntimeException;")
              e-3
              (dex-throw
                (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "translate"
                  "(Ljava/lang/RuntimeException;Ljava/lang/String;)Landroid/database/sqlite/SQLiteException;"
                  e-3
                  sql)))
            (:finally (dex-invoke-static "Lsnx/android/db/SQLite;" "finalizeStatement" "(J)V" s))))
        (:finally
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
              "Ljava/util/concurrent/locks/ReentrantLock;")
            "Ljava/util/concurrent/locks/ReentrantLock;"
            "unlock"
            "()V"))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "run"
  "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
  :ret :jobject
  :args ((sql :jstring) (args :jarray) (use :jobject))
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "withStatement"
        "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
        sql
        args
        (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
          (:invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "lambda$run$0"
            "(Landroid/database/sqlite/SQLiteDatabase$Use;J)Ljava/lang/Object;")
          use)))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "translate"
  "(Ljava/lang/RuntimeException;Ljava/lang/String;)Landroid/database/sqlite/SQLiteException;"
  :ret :jobject
  :args ((e :jobject) (sql :jstring))
  :access (:private :static)
  (block method
    (let
      ((m (dex-invoke-static "Ljava/lang/String;" "valueOf" "(Ljava/lang/Object;)Ljava/lang/String;" (dex-invoke-virtual e "Ljava/lang/RuntimeException;" "getMessage" "()Ljava/lang/String;"))))
      (let
        ((msg (let ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" m) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string ", while compiling: ")) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" sql) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
        (when
          (or
            (or
              (dex-if-nez
                (dex-invoke-virtual m "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
                  (dex-const-string "constraint failed")))
              (dex-if-nez
                (dex-invoke-virtual m "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
                  (dex-const-string "UNIQUE"))))
            (dex-if-nez
              (dex-invoke-virtual m "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
                (dex-const-string "FOREIGN KEY"))))
          (return-from method
            (let
              ((%new-2 (dex-new-instance "Landroid/database/sqlite/SQLiteConstraintException;")))
              (dex-invoke-direct %new-2 "Landroid/database/sqlite/SQLiteConstraintException;" "<init>"
                "(Ljava/lang/String;)V"
                msg)
              %new-2)))
        (when
          (dex-if-nez
            (dex-invoke-virtual m "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
              (dex-const-string "database is locked")))
          (return-from method
            (let
              ((%new-3 (dex-new-instance "Landroid/database/sqlite/SQLiteDatabaseLockedException;")))
              (dex-invoke-direct %new-3 "Landroid/database/sqlite/SQLiteDatabaseLockedException;" "<init>"
                "(Ljava/lang/String;)V"
                msg)
              %new-3)))
        (when
          (dex-if-nez
            (dex-invoke-virtual m "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
              (dex-const-string "disk I/O")))
          (return-from method
            (let
              ((%new-4 (dex-new-instance "Landroid/database/sqlite/SQLiteDiskIOException;")))
              (dex-invoke-direct %new-4 "Landroid/database/sqlite/SQLiteDiskIOException;" "<init>"
                "(Ljava/lang/String;)V"
                msg)
              %new-4)))
        (when
          (or
            (dex-if-nez
              (dex-invoke-virtual m "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
                (dex-const-string "malformed")))
            (dex-if-nez
              (dex-invoke-virtual m "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
                (dex-const-string "not a database"))))
          (return-from method
            (let
              ((%new-5 (dex-new-instance "Landroid/database/sqlite/SQLiteDatabaseCorruptException;")))
              (dex-invoke-direct %new-5 "Landroid/database/sqlite/SQLiteDatabaseCorruptException;" "<init>"
                "(Ljava/lang/String;)V"
                msg)
              %new-5)))
        (when
          (dex-if-nez
            (dex-invoke-virtual m "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
              (dex-const-string "readonly")))
          (return-from method
            (let
              ((%new-6 (dex-new-instance "Landroid/database/sqlite/SQLiteReadOnlyDatabaseException;")))
              (dex-invoke-direct %new-6 "Landroid/database/sqlite/SQLiteReadOnlyDatabaseException;" "<init>"
                "(Ljava/lang/String;)V"
                msg)
              %new-6)))
        (when
          (dex-if-nez
            (dex-invoke-virtual m "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
              (dex-const-string "full")))
          (return-from method
            (let
              ((%new-7 (dex-new-instance "Landroid/database/sqlite/SQLiteFullException;")))
              (dex-invoke-direct %new-7 "Landroid/database/sqlite/SQLiteFullException;" "<init>"
                "(Ljava/lang/String;)V"
                msg)
              %new-7)))
        (return-from method
          (let
            ((%new-8 (dex-new-instance "Landroid/database/sqlite/SQLiteException;")))
            (dex-invoke-direct %new-8 "Landroid/database/sqlite/SQLiteException;" "<init>"
              "(Ljava/lang/String;Ljava/lang/Throwable;)V"
              msg
              e)
            %new-8))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "openDatabase"
  "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;I)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((path :jstring) (factory :jobject) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "openDatabase"
        "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;ILandroid/database/DatabaseErrorHandler;)Landroid/database/sqlite/SQLiteDatabase;"
        path
        factory
        flags
        0))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "openDatabase"
  "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;ILandroid/database/DatabaseErrorHandler;)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((path :jstring) (factory :jobject) (flags :jint) (error-handler :jobject))
  :access (:public :static)
  (block method
    (let
      ((db (let ((%new-1 (dex-new-instance "Landroid/database/sqlite/SQLiteDatabase;"))) (dex-invoke-direct %new-1 "Landroid/database/sqlite/SQLiteDatabase;" "<init>" "(Ljava/lang/String;ILandroid/database/DatabaseErrorHandler;)V" path flags error-handler) %new-1)))
      (dex-invoke-direct db "Landroid/database/sqlite/SQLiteDatabase;" "open" "()V")
      (return-from method db))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "openDatabase"
  "(Ljava/io/File;Landroid/database/sqlite/SQLiteDatabase$OpenParams;)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((path :jobject) (open-params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "openDatabase"
        "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;ILandroid/database/DatabaseErrorHandler;)Landroid/database/sqlite/SQLiteDatabase;"
        (dex-invoke-virtual path "Ljava/io/File;" "getPath" "()Ljava/lang/String;")
        0
        (dex-or-int
          (dex-iget open-params "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "openFlags" "I")
          (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CREATE_IF_NECESSARY" "I"))
        (dex-iget-object open-params "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "errorHandler"
          "Landroid/database/DatabaseErrorHandler;")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "openOrCreateDatabase"
  "(Ljava/io/File;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((file :jobject) (factory :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "openOrCreateDatabase"
        "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;)Landroid/database/sqlite/SQLiteDatabase;"
        (dex-invoke-virtual file "Ljava/io/File;" "getPath" "()Ljava/lang/String;")
        factory))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "openOrCreateDatabase"
  "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((path :jstring) (factory :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "openDatabase"
        "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;I)Landroid/database/sqlite/SQLiteDatabase;"
        path
        factory
        (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CREATE_IF_NECESSARY" "I")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "openOrCreateDatabase"
  "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;Landroid/database/DatabaseErrorHandler;)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((path :jstring) (factory :jobject) (error-handler :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "openDatabase"
        "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;ILandroid/database/DatabaseErrorHandler;)Landroid/database/sqlite/SQLiteDatabase;"
        path
        factory
        (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CREATE_IF_NECESSARY" "I")
        error-handler))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "create"
  "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((factory :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "openDatabase"
        "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;I)Landroid/database/sqlite/SQLiteDatabase;"
        (dex-const-string ":memory:")
        factory
        (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CREATE_IF_NECESSARY" "I")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "createInMemory"
  "(Landroid/database/sqlite/SQLiteDatabase$OpenParams;)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((open-params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "openDatabase"
        "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;I)Landroid/database/sqlite/SQLiteDatabase;"
        (dex-const-string ":memory:")
        0
        (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CREATE_IF_NECESSARY" "I")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "deleteDatabase" "(Ljava/io/File;)Z" :ret :jboolean :args
  ((file :jobject))
  :access (:public :static)
  (block method
    (let
      ((deleted (dex-invoke-virtual file "Ljava/io/File;" "delete" "()Z")))
      (let
        ((%array-5 (let ((%array-7 (dex-new-array "[Ljava/lang/String;" 3))) (dex-aput-object %array-7 0 (dex-const-string "-journal")) (dex-aput-object %array-7 1 (dex-const-string "-shm")) (dex-aput-object %array-7 2 (dex-const-string "-wal")) %array-7))
          (%i-6 0)
          (suffix 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-6 (dex-array-length %array-5)) (return-from break-1))
            (setq suffix (dex-aget-object %array-5 %i-6))
            (block continue-2
              (setq deleted
                (dex-or-int deleted
                  (dex-invoke-virtual
                    (let
                      ((%new-4 (dex-new-instance "Ljava/io/File;")))
                      (dex-invoke-direct %new-4 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V"
                        (let
                          ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                          (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                          (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (dex-invoke-virtual file "Ljava/io/File;" "getPath" "()Ljava/lang/String;"))
                          (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            suffix)
                          (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString"
                            "()Ljava/lang/String;")))
                      %new-4)
                    "Ljava/io/File;"
                    "delete"
                    "()Z"))))
            (setq %i-6 (dex-add-int %i-6 1)))))
      (return-from method deleted))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "releaseMemory" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "getPath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "path" "Ljava/lang/String;"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "isOpen" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-cmp-long
            (dex-iget-wide this "Landroid/database/sqlite/SQLiteDatabase;" "handle" "J")
            (dex-int-to-long 0)))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "isReadOnly" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-and-int
            (dex-iget this "Landroid/database/sqlite/SQLiteDatabase;" "flags" "I")
            (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "OPEN_READONLY" "I")))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "isInMemoryDatabase" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "path" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "equals"
        "(Ljava/lang/Object;)Z"
        (dex-const-string ":memory:")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "getVersion" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-direct this "Landroid/database/sqlite/SQLiteDatabase;" "longForQuery"
          "(Ljava/lang/String;)J"
          (dex-const-string "PRAGMA user_version;"))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "setVersion" "(I)V" :ret :void :args
  ((version :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "execSQL" "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "PRAGMA user_version = "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          version)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "getMaximumSize" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-mul-long
        (dex-invoke-direct this "Landroid/database/sqlite/SQLiteDatabase;" "longForQuery"
          "(Ljava/lang/String;)J"
          (dex-const-string "PRAGMA max_page_count;"))
        (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "getPageSize" "()J")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "setMaximumSize" "(J)J" :ret :jlong :args
  ((num-bytes :jlong))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "getMaximumSize" "()J"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "getPageSize" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/database/sqlite/SQLiteDatabase;" "longForQuery" "(Ljava/lang/String;)J"
        (dex-const-string "PRAGMA page_size;")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "setPageSize" "(J)V" :ret :void :args
  ((num-bytes :jlong))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "execSQL" "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "PRAGMA page_size = "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(J)Ljava/lang/StringBuilder;"
          num-bytes)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "needUpgrade" "(I)Z" :ret :jboolean :args
  ((new-version :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-gt new-version
          (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "getVersion" "()I"))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "setLocale" "(Ljava/util/Locale;)V" :ret :void :args
  ((locale :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "setMaxSqlCacheSize" "(I)V" :ret :void :args
  ((cache-size :jint))
  :access (:public)
  (block method))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "setForeignKeyConstraintsEnabled" "(Z)V" :ret :void :args
  ((enable :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "execSQL" "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "PRAGMA foreign_keys = "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (if (dex-if-nez enable) 1 0))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "enableWriteAheadLogging" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (when
      (or
        (dex-if-nez
          (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "isInMemoryDatabase" "()Z"))
        (dex-if-nez (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "isReadOnly" "()Z")))
      (return-from method 0))
    (dex-try-with
      ((c (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "rawQuery" "(Ljava/lang/String;[Ljava/lang/String;)Landroid/database/Cursor;" (dex-const-string "PRAGMA journal_mode = WAL") 0)))
      (dex-iput-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "wal" "Z"
        (b2i
          (and
            (dex-if-nez (dex-invoke-interface c "Landroid/database/Cursor;" "moveToFirst" "()Z"))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-const-string "wal")
                "Ljava/lang/String;"
                "equalsIgnoreCase"
                "(Ljava/lang/String;)Z"
                (dex-invoke-interface c "Landroid/database/Cursor;" "getString" "(I)Ljava/lang/String;" 0)))))))
    (return-from method (dex-iget-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "wal" "Z"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "disableWriteAheadLogging" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-try-with
      ((c (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "rawQuery" "(Ljava/lang/String;[Ljava/lang/String;)Landroid/database/Cursor;" (dex-const-string "PRAGMA journal_mode = DELETE") 0)))
      (dex-invoke-interface c "Landroid/database/Cursor;" "moveToFirst" "()Z"))
    (dex-iput-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "wal" "Z" 0)))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "isWriteAheadLoggingEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "wal" "Z"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "getAttachedDbs" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((out (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (dex-try-with
        ((c (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "rawQuery" "(Ljava/lang/String;[Ljava/lang/String;)Landroid/database/Cursor;" (dex-const-string "PRAGMA database_list;") 0)))
        (block break-2
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface c "Landroid/database/Cursor;" "moveToNext" "()Z"))
              (return-from break-2))
            (block continue-3
              (dex-invoke-virtual out "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
                (let
                  ((%new-4 (dex-new-instance "Landroid/util/Pair;")))
                  (dex-invoke-direct %new-4 "Landroid/util/Pair;" "<init>"
                    "(Ljava/lang/Object;Ljava/lang/Object;)V"
                    (dex-invoke-interface c "Landroid/database/Cursor;" "getString" "(I)Ljava/lang/String;" 1)
                    (dex-invoke-interface c "Landroid/database/Cursor;" "getString" "(I)Ljava/lang/String;" 2))
                  %new-4))))))
      (return-from method out))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "isDatabaseIntegrityOk" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (dex-try-with
      ((c (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "rawQuery" "(Ljava/lang/String;[Ljava/lang/String;)Landroid/database/Cursor;" (dex-const-string "PRAGMA integrity_check(1);") 0)))
      (return-from method
        (b2i
          (and
            (dex-if-nez (dex-invoke-interface c "Landroid/database/Cursor;" "moveToFirst" "()Z"))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-const-string "ok")
                "Ljava/lang/String;"
                "equalsIgnoreCase"
                "(Ljava/lang/String;)Z"
                (dex-invoke-interface c "Landroid/database/Cursor;" "getString" "(I)Ljava/lang/String;" 0)))))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "isDbLockedByCurrentThread" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
          "Ljava/util/concurrent/locks/ReentrantLock;")
        "Ljava/util/concurrent/locks/ReentrantLock;"
        "isHeldByCurrentThread"
        "()Z"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "isDbLockedByOtherThreads" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
                "Ljava/util/concurrent/locks/ReentrantLock;")
              "Ljava/util/concurrent/locks/ReentrantLock;"
              "isLocked"
              "()Z"))
          (not
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
                  "Ljava/util/concurrent/locks/ReentrantLock;")
                "Ljava/util/concurrent/locks/ReentrantLock;"
                "isHeldByCurrentThread"
                "()Z"))))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "longForQuery" "(Ljava/lang/String;)J" :ret :jlong :args
  ((sql :jstring))
  :access (:private)
  (block method
    (return-from method
      (dex-invoke-virtual
        (let
          ((%new-1 (dex-new-instance "Landroid/database/sqlite/SQLiteStatement;")))
          (dex-invoke-direct %new-1 "Landroid/database/sqlite/SQLiteStatement;" "<init>"
            "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/Object;)V"
            this
            sql
            0)
          %new-1)
        "Landroid/database/sqlite/SQLiteStatement;"
        "simpleQueryForLong"
        "()J"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "onAllReferencesReleased" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
        "Ljava/util/concurrent/locks/ReentrantLock;")
      "Ljava/util/concurrent/locks/ReentrantLock;"
      "lock"
      "()V")
    (dex-try
      (progn
        (when
          (dex-if-nez
            (dex-cmp-long
              (dex-iget-wide this "Landroid/database/sqlite/SQLiteDatabase;" "handle" "J")
              (dex-int-to-long 0)))
          (dex-invoke-static "Lsnx/android/db/SQLite;" "close" "(J)V"
            (dex-iget-wide this "Landroid/database/sqlite/SQLiteDatabase;" "handle" "J")))
        (dex-iput-wide this "Landroid/database/sqlite/SQLiteDatabase;" "handle" "J" (dex-int-to-long 0)))
      (:finally
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
            "Ljava/util/concurrent/locks/ReentrantLock;")
          "Ljava/util/concurrent/locks/ReentrantLock;"
          "unlock"
          "()V")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "beginTransaction" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteDatabase;" "begin"
      "(Landroid/database/sqlite/SQLiteTransactionListener;Ljava/lang/String;)V"
      0
      (dex-const-string "BEGIN EXCLUSIVE;"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "beginTransactionNonExclusive" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteDatabase;" "begin"
      "(Landroid/database/sqlite/SQLiteTransactionListener;Ljava/lang/String;)V"
      0
      (dex-const-string "BEGIN IMMEDIATE;"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "beginTransactionReadOnly" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteDatabase;" "begin"
      "(Landroid/database/sqlite/SQLiteTransactionListener;Ljava/lang/String;)V"
      0
      (dex-const-string "BEGIN DEFERRED;"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "beginTransactionWithListener"
  "(Landroid/database/sqlite/SQLiteTransactionListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteDatabase;" "begin"
      "(Landroid/database/sqlite/SQLiteTransactionListener;Ljava/lang/String;)V"
      listener
      (dex-const-string "BEGIN EXCLUSIVE;"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "beginTransactionWithListenerNonExclusive"
  "(Landroid/database/sqlite/SQLiteTransactionListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteDatabase;" "begin"
      "(Landroid/database/sqlite/SQLiteTransactionListener;Ljava/lang/String;)V"
      listener
      (dex-const-string "BEGIN IMMEDIATE;"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "beginTransactionWithListenerReadOnly"
  "(Landroid/database/sqlite/SQLiteTransactionListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteDatabase;" "begin"
      "(Landroid/database/sqlite/SQLiteTransactionListener;Ljava/lang/String;)V"
      listener
      (dex-const-string "BEGIN DEFERRED;"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "begin"
  "(Landroid/database/sqlite/SQLiteTransactionListener;Ljava/lang/String;)V"
  :ret :void
  :args ((listener :jobject) (sql :jstring))
  :access (:private)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
        "Ljava/util/concurrent/locks/ReentrantLock;")
      "Ljava/util/concurrent/locks/ReentrantLock;"
      "lock"
      "()V")
    (let
      ((ok 0))
      (dex-try
        (progn
          (when
            (dex-if-eqz (dex-iget this "Landroid/database/sqlite/SQLiteDatabase;" "depth" "I"))
            (progn
              (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "run"
                "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
                sql
                0
                (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
                  (:invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "lambda$begin$1"
                    "(J)Ljava/lang/Object;")))
              (dex-iput-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "markedSuccessful" "Z" 0)
              (dex-iput-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "childFailed" "Z" 0)))
          (dex-iput-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "markedSuccessful" "Z" 0)
          (dex-iput this "Landroid/database/sqlite/SQLiteDatabase;" "depth" "I"
            (dex-add-int (dex-iget this "Landroid/database/sqlite/SQLiteDatabase;" "depth" "I") 1))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "listeners"
              "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "add"
            "(Ljava/lang/Object;)Z"
            listener)
          (when
            (dex-if-nez listener)
            (dex-invoke-interface listener "Landroid/database/sqlite/SQLiteTransactionListener;" "onBegin"
              "()V"))
          (setq ok 1))
        (:finally
          (when
            (not (dex-if-nez ok))
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
                "Ljava/util/concurrent/locks/ReentrantLock;")
              "Ljava/util/concurrent/locks/ReentrantLock;"
              "unlock"
              "()V")))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "setTransactionSuccessful" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-eqz (dex-iget this "Landroid/database/sqlite/SQLiteDatabase;" "depth" "I"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Cannot perform this operation because there is no current transaction."))
          %new-1)))
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "markedSuccessful" "Z"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string
              "Cannot perform this operation because the transaction has already been marked successful."))
          %new-2)))
    (dex-iput-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "markedSuccessful" "Z" 1)))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "endTransaction" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz (dex-iget this "Landroid/database/sqlite/SQLiteDatabase;" "depth" "I"))
        (not
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
                "Ljava/util/concurrent/locks/ReentrantLock;")
              "Ljava/util/concurrent/locks/ReentrantLock;"
              "isHeldByCurrentThread"
              "()Z"))))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Cannot perform this operation because there is no current transaction."))
          %new-1)))
    (dex-try
      (let
        ((listener (dex-check-cast "Landroid/database/sqlite/SQLiteTransactionListener;" (dex-invoke-virtual (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "listeners" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "remove" "(I)Ljava/lang/Object;" (dex-sub-int (dex-invoke-virtual (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "listeners" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I") 1)))))
        (let
          ((success (b2i (and (dex-if-nez (dex-iget-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "markedSuccessful" "Z")) (not (dex-if-nez (dex-iget-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "childFailed" "Z")))))))
          (when
            (dex-if-nez listener)
            (if
              (dex-if-nez success)
              (dex-invoke-interface listener "Landroid/database/sqlite/SQLiteTransactionListener;" "onCommit"
                "()V")
              (dex-invoke-interface listener "Landroid/database/sqlite/SQLiteTransactionListener;" "onRollback"
                "()V")))
          (when
            (not
              (dex-if-nez
                (dex-iget-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "markedSuccessful" "Z")))
            (dex-iput-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "childFailed" "Z" 1))
          (dex-iput-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "markedSuccessful" "Z" 0)
          (if
            (dex-if-eqz
              (let*
                ((%old-2 (dex-iget this "Landroid/database/sqlite/SQLiteDatabase;" "depth" "I"))
                  (%new-3 (dex-sub-int %old-2 1)))
                (dex-iput this "Landroid/database/sqlite/SQLiteDatabase;" "depth" "I" %new-3)
                %new-3))
            (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "run"
              "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
              (if (dex-if-nez success) (dex-const-string "COMMIT;") (dex-const-string "ROLLBACK;"))
              0
              (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
                (:invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "lambda$endTransaction$2"
                  "(J)Ljava/lang/Object;")))
            (dex-iput-boolean this "Landroid/database/sqlite/SQLiteDatabase;" "markedSuccessful" "Z" 0))))
      (:finally
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
            "Ljava/util/concurrent/locks/ReentrantLock;")
          "Ljava/util/concurrent/locks/ReentrantLock;"
          "unlock"
          "()V")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "inTransaction" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-gtz (dex-iget this "Landroid/database/sqlite/SQLiteDatabase;" "depth" "I"))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "lock"
                "Ljava/util/concurrent/locks/ReentrantLock;")
              "Ljava/util/concurrent/locks/ReentrantLock;"
              "isHeldByCurrentThread"
              "()Z")))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "yieldIfContended" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "yieldIfContendedSafely" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "yieldIfContendedSafely" "(J)Z" :ret :jboolean :args
  ((sleep-after-yield-delay :jlong))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "compileStatement"
  "(Ljava/lang/String;)Landroid/database/sqlite/SQLiteStatement;"
  :ret :jobject
  :args ((sql :jstring))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/database/sqlite/SQLiteStatement;")))
        (dex-invoke-direct %new-1 "Landroid/database/sqlite/SQLiteStatement;" "<init>"
          "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/Object;)V"
          this
          sql
          0)
        %new-1))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "execSQL" "(Ljava/lang/String;)V" :ret :void :args
  ((sql :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "run"
      "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
      sql
      0
      (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
        (:invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "lambda$execSQL$3" "(J)Ljava/lang/Object;")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "execSQL" "(Ljava/lang/String;[Ljava/lang/Object;)V" :ret
  :void :args
  ((sql :jstring) (bind-args :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "run"
      "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
      sql
      bind-args
      (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
        (:invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "lambda$execSQL$4" "(J)Ljava/lang/Object;")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "execPerConnectionSQL"
  "(Ljava/lang/String;[Ljava/lang/Object;)V"
  :ret :void
  :args ((sql :jstring) (bind-args :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "execSQL"
      "(Ljava/lang/String;[Ljava/lang/Object;)V"
      sql
      bind-args)))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "validateSql"
  "(Ljava/lang/String;Landroid/os/CancellationSignal;)V"
  :ret :void
  :args ((sql :jstring) (cancellation-signal :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "withStatement"
      "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
      sql
      0
      (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
        (:invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "lambda$validateSql$5"
          "(J)Ljava/lang/Object;")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "rawQuery"
  "(Ljava/lang/String;[Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((sql :jstring) (selection-args :jarray))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "rawQueryWithFactory"
        "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
        0
        sql
        selection-args
        0
        0))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "rawQuery"
  "(Ljava/lang/String;[Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((sql :jstring) (selection-args :jarray) (cancellation-signal :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "rawQueryWithFactory"
        "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
        0
        sql
        selection-args
        0
        cancellation-signal))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "rawQueryWithFactory"
  "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((factory :jobject) (sql :jstring) (selection-args :jarray) (edit-table :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "rawQueryWithFactory"
        "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
        factory
        sql
        selection-args
        edit-table
        0))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "rawQueryWithFactory"
  "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((factory :jobject)
          (sql :jstring)
          (selection-args :jarray)
          (edit-table :jstring)
          (cancellation-signal :jobject))
  :access (:public)
  (block method
    (let
      ((query (let ((%new-1 (dex-new-instance "Landroid/database/sqlite/SQLiteQuery;"))) (dex-invoke-direct %new-1 "Landroid/database/sqlite/SQLiteQuery;" "<init>" "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/Object;)V" this sql selection-args) %new-1)))
      (let
        ((driver (let ((%new-2 (dex-new-instance "Landroid/database/sqlite/SQLiteDatabase$1;"))) (dex-invoke-direct %new-2 "Landroid/database/sqlite/SQLiteDatabase$1;" "<init>" "(Landroid/database/sqlite/SQLiteDatabase;)V" this) %new-2)))
        (return-from method
          (if
            (dex-if-nez factory)
            (dex-invoke-interface factory "Landroid/database/sqlite/SQLiteDatabase$CursorFactory;" "newCursor"
              "(Landroid/database/sqlite/SQLiteDatabase;Landroid/database/sqlite/SQLiteCursorDriver;Ljava/lang/String;Landroid/database/sqlite/SQLiteQuery;)Landroid/database/Cursor;"
              this
              driver
              edit-table
              query)
            (let
              ((%new-3 (dex-new-instance "Landroid/database/sqlite/SQLiteCursor;")))
              (dex-invoke-direct %new-3 "Landroid/database/sqlite/SQLiteCursor;" "<init>"
                "(Landroid/database/sqlite/SQLiteCursorDriver;Ljava/lang/String;Landroid/database/sqlite/SQLiteQuery;)V"
                driver
                edit-table
                query)
              %new-3)))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "query"
  "(ZLjava/lang/String;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((distinct :jboolean)
          (table :jstring)
          (columns :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (group-by :jstring)
          (having :jstring)
          (order-by :jstring)
          (limit :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "rawQuery"
        "(Ljava/lang/String;[Ljava/lang/String;)Landroid/database/Cursor;"
        (dex-invoke-static "Landroid/database/sqlite/SQLiteQueryBuilder;" "buildQueryString"
          "(ZLjava/lang/String;[Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
          distinct
          table
          columns
          selection
          group-by
          having
          order-by
          limit)
        selection-args))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "query"
  "(ZLjava/lang/String;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Landroid/os/CancellationSignal;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((distinct :jboolean)
          (table :jstring)
          (columns :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (group-by :jstring)
          (having :jstring)
          (order-by :jstring)
          (limit :jstring)
          (cancellation-signal :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "query"
        "(ZLjava/lang/String;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
        distinct
        table
        columns
        selection
        selection-args
        group-by
        having
        order-by
        limit))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "queryWithFactory"
  "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;ZLjava/lang/String;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((cursor-factory :jobject)
          (distinct :jboolean)
          (table :jstring)
          (columns :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (group-by :jstring)
          (having :jstring)
          (order-by :jstring)
          (limit :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "rawQueryWithFactory"
        "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
        cursor-factory
        (dex-invoke-static "Landroid/database/sqlite/SQLiteQueryBuilder;" "buildQueryString"
          "(ZLjava/lang/String;[Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
          distinct
          table
          columns
          selection
          group-by
          having
          order-by
          limit)
        selection-args
        table))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "query"
  "(Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((table :jstring)
          (columns :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (group-by :jstring)
          (having :jstring)
          (order-by :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "query"
        "(ZLjava/lang/String;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
        0
        table
        columns
        selection
        selection-args
        group-by
        having
        order-by
        0))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "query"
  "(Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((table :jstring)
          (columns :jarray)
          (selection :jstring)
          (selection-args :jarray)
          (group-by :jstring)
          (having :jstring)
          (order-by :jstring)
          (limit :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "query"
        "(ZLjava/lang/String;[Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Landroid/database/Cursor;"
        0
        table
        columns
        selection
        selection-args
        group-by
        having
        order-by
        limit))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "insert"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/content/ContentValues;)J"
  :ret :jlong
  :args ((table :jstring) (null-column-hack :jstring) (values :jobject))
  :access (:public)
  (block method
    (dex-try
      (return-from method
        (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "insertWithOnConflict"
          "(Ljava/lang/String;Ljava/lang/String;Landroid/content/ContentValues;I)J"
          table
          null-column-hack
          values
          (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT_NONE" "I")))
      (:catch ("Landroid/database/SQLException;") e (return-from method (dex-int-to-long -1))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "insertOrThrow"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/content/ContentValues;)J"
  :ret :jlong
  :args ((table :jstring) (null-column-hack :jstring) (values :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "insertWithOnConflict"
        "(Ljava/lang/String;Ljava/lang/String;Landroid/content/ContentValues;I)J"
        table
        null-column-hack
        values
        (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT_NONE" "I")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "replace"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/content/ContentValues;)J"
  :ret :jlong
  :args ((table :jstring) (null-column-hack :jstring) (initial-values :jobject))
  :access (:public)
  (block method
    (dex-try
      (return-from method
        (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "insertWithOnConflict"
          "(Ljava/lang/String;Ljava/lang/String;Landroid/content/ContentValues;I)J"
          table
          null-column-hack
          initial-values
          (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT_REPLACE" "I")))
      (:catch ("Landroid/database/SQLException;") e (return-from method (dex-int-to-long -1))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "replaceOrThrow"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/content/ContentValues;)J"
  :ret :jlong
  :args ((table :jstring) (null-column-hack :jstring) (initial-values :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "insertWithOnConflict"
        "(Ljava/lang/String;Ljava/lang/String;Landroid/content/ContentValues;I)J"
        table
        null-column-hack
        initial-values
        (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT_REPLACE" "I")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "insertWithOnConflict"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/content/ContentValues;I)J"
  :ret :jlong
  :args ((table :jstring) (null-column-hack :jstring) (initial-values :jobject) (conflict-algorithm :jint))
  :access (:public)
  (block method
    (let
      ((sql (dex-invoke-virtual (dex-invoke-virtual (dex-invoke-virtual (dex-invoke-virtual (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "(Ljava/lang/String;)V" (dex-const-string "INSERT")) %new-1) "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-aget-object (dex-sget-object "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT" "[Ljava/lang/String;") conflict-algorithm)) "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string " INTO ")) "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" table) "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 40)))
      (let
        ((size (if (dex-if-nez initial-values) (dex-invoke-virtual initial-values "Landroid/content/ContentValues;" "size" "()I") 0)))
        (let
          ((args 0))
          (if
            (dex-if-gtz size)
            (progn
              (setq args (dex-new-array "[Ljava/lang/Object;" size))
              (let
                ((i 0))
                (let
                  ((%iterator-8 (dex-invoke-interface (dex-invoke-virtual initial-values "Landroid/content/ContentValues;" "keySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
                    (col 0))
                  (block break-2
                    (loop
                      (unless
                        (dex-if-nez (dex-invoke-interface %iterator-8 "Ljava/util/Iterator;" "hasNext" "()Z"))
                        (return-from break-2))
                      (setq col
                        (dex-invoke-interface %iterator-8 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                      (block continue-3
                        (progn
                          (dex-invoke-virtual
                            (dex-invoke-virtual sql "Ljava/lang/StringBuilder;" "append"
                              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                              (if (dex-if-gtz i) (dex-const-string ",") (dex-const-string "")))
                            "Ljava/lang/StringBuilder;"
                            "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            col)
                          (let*
                            ((%array-4 args)
                              (%index-5
                                (let* ((%old-6 i) (%new-7 (dex-add-int %old-6 1))) (setq i %new-7) %old-6)))
                            (dex-aput-object %array-4 %index-5
                              (dex-invoke-virtual initial-values "Landroid/content/ContentValues;" "get"
                                "(Ljava/lang/String;)Ljava/lang/Object;"
                                col))))))))
                (dex-invoke-virtual
                  (dex-invoke-virtual sql "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;"
                    41)
                  "Ljava/lang/StringBuilder;"
                  "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string " VALUES ("))
                (progn
                  (setq i 0)
                  (block break-9
                    (loop
                      (unless (dex-if-lt i size) (return-from break-9))
                      (block continue-10
                        (dex-invoke-virtual sql "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (if (dex-if-gtz i) (dex-const-string ",?") (dex-const-string "?"))))
                      (setq i (dex-add-int i 1)))))))
            (dex-invoke-virtual
              (dex-invoke-virtual sql "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                null-column-hack)
              "Ljava/lang/StringBuilder;"
              "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string ") VALUES (NULL")))
          (dex-invoke-virtual sql "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 41)
          (return-from method
            (dex-invoke-virtual
              (let
                ((%new-12 (dex-new-instance "Landroid/database/sqlite/SQLiteStatement;")))
                (dex-invoke-direct %new-12 "Landroid/database/sqlite/SQLiteStatement;" "<init>"
                  "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/Object;)V"
                  this
                  (dex-invoke-virtual sql "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")
                  args)
                %new-12)
              "Landroid/database/sqlite/SQLiteStatement;"
              "executeInsert"
              "()J")))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "delete"
  "(Ljava/lang/String;Ljava/lang/String;[Ljava/lang/String;)I"
  :ret :jint
  :args ((table :jstring) (where-clause :jstring) (where-args :jarray))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (let
          ((%new-3 (dex-new-instance "Landroid/database/sqlite/SQLiteStatement;")))
          (dex-invoke-direct %new-3 "Landroid/database/sqlite/SQLiteStatement;" "<init>"
            "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/Object;)V"
            this
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "DELETE FROM "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                table)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (if
                  (and
                    (dex-if-nez where-clause)
                    (not (dex-if-nez (dex-invoke-virtual where-clause "Ljava/lang/String;" "isEmpty" "()Z"))))
                  (let
                    ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string " WHERE "))
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      where-clause)
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;"))
                  (dex-const-string "")))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            where-args)
          %new-3)
        "Landroid/database/sqlite/SQLiteStatement;"
        "executeUpdateDelete"
        "()I"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "update"
  "(Ljava/lang/String;Landroid/content/ContentValues;Ljava/lang/String;[Ljava/lang/String;)I"
  :ret :jint
  :args ((table :jstring) (values :jobject) (where-clause :jstring) (where-args :jarray))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteDatabase;" "updateWithOnConflict"
        "(Ljava/lang/String;Landroid/content/ContentValues;Ljava/lang/String;[Ljava/lang/String;I)I"
        table
        values
        where-clause
        where-args
        (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT_NONE" "I")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "updateWithOnConflict"
  "(Ljava/lang/String;Landroid/content/ContentValues;Ljava/lang/String;[Ljava/lang/String;I)I"
  :ret :jint
  :args ((table :jstring)
          (values :jobject)
          (where-clause :jstring)
          (where-args :jarray)
          (conflict-algorithm :jint))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz values)
        (dex-if-nez (dex-invoke-virtual values "Landroid/content/ContentValues;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Empty values"))
          %new-1)))
    (let
      ((sql (dex-invoke-virtual (dex-invoke-virtual (dex-invoke-virtual (dex-invoke-virtual (let ((%new-2 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-2 "Ljava/lang/StringBuilder;" "<init>" "(Ljava/lang/String;)V" (dex-const-string "UPDATE")) %new-2) "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-aget-object (dex-sget-object "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT" "[Ljava/lang/String;") conflict-algorithm)) "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 32) "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" table) "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string " SET "))))
      (let
        ((set-values-size (dex-invoke-virtual values "Landroid/content/ContentValues;" "size" "()I")))
        (let
          ((bind-args-size (if (dex-if-eqz where-args) set-values-size (dex-add-int set-values-size (dex-array-length where-args)))))
          (let
            ((args (dex-new-array "[Ljava/lang/Object;" bind-args-size)))
            (let
              ((i 0))
              (let
                ((%iterator-9 (dex-invoke-interface (dex-invoke-virtual values "Landroid/content/ContentValues;" "keySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
                  (col 0))
                (block break-3
                  (loop
                    (unless
                      (dex-if-nez (dex-invoke-interface %iterator-9 "Ljava/util/Iterator;" "hasNext" "()Z"))
                      (return-from break-3))
                    (setq col
                      (dex-invoke-interface %iterator-9 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                    (block continue-4
                      (progn
                        (dex-invoke-virtual
                          (dex-invoke-virtual sql "Ljava/lang/StringBuilder;" "append"
                            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                            (if (dex-if-gtz i) (dex-const-string ",") (dex-const-string "")))
                          "Ljava/lang/StringBuilder;"
                          "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          col)
                        (let*
                          ((%array-5 args)
                            (%index-6
                              (let* ((%old-7 i) (%new-8 (dex-add-int %old-7 1))) (setq i %new-8) %old-7)))
                          (dex-aput-object %array-5 %index-6
                            (dex-invoke-virtual values "Landroid/content/ContentValues;" "get"
                              "(Ljava/lang/String;)Ljava/lang/Object;"
                              col)))
                        (dex-invoke-virtual sql "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-const-string "=?")))))))
              (when
                (dex-if-nez where-args)
                (progn
                  (setq i set-values-size)
                  (block break-10
                    (loop
                      (unless (dex-if-lt i bind-args-size) (return-from break-10))
                      (block continue-11
                        (let*
                          ((%array-12 args) (%index-13 i))
                          (dex-aput-object %array-12 %index-13
                            (dex-aget-object where-args (dex-sub-int i set-values-size)))))
                      (setq i (dex-add-int i 1))))))
              (when
                (and
                  (dex-if-nez where-clause)
                  (not (dex-if-nez (dex-invoke-virtual where-clause "Ljava/lang/String;" "isEmpty" "()Z"))))
                (dex-invoke-virtual
                  (dex-invoke-virtual sql "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string " WHERE "))
                  "Ljava/lang/StringBuilder;"
                  "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  where-clause))
              (return-from method
                (dex-invoke-virtual
                  (let
                    ((%new-15 (dex-new-instance "Landroid/database/sqlite/SQLiteStatement;")))
                    (dex-invoke-direct %new-15 "Landroid/database/sqlite/SQLiteStatement;" "<init>"
                      "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/Object;)V"
                      this
                      (dex-invoke-virtual sql "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")
                      args)
                    %new-15)
                  "Landroid/database/sqlite/SQLiteStatement;"
                  "executeUpdateDelete"
                  "()I")))))))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "findEditTable" "(Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((tables :jstring))
  :access (:public :static)
  (block method
    (let
      ((spacepos (dex-invoke-virtual tables "Ljava/lang/String;" "indexOf" "(I)I" 32)))
      (let
        ((commapos (dex-invoke-virtual tables "Ljava/lang/String;" "indexOf" "(I)I" 44)))
        (when
          (and (dex-if-gtz spacepos) (or (dex-if-lt spacepos commapos) (dex-if-ltz commapos)))
          (return-from method
            (dex-invoke-virtual tables "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 spacepos)))
        (when
          (and (dex-if-gtz commapos) (or (dex-if-lt commapos spacepos) (dex-if-ltz spacepos)))
          (return-from method
            (dex-invoke-virtual tables "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 commapos)))
        (return-from method tables)))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "SQLiteDatabase: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase;" "path" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/database/sqlite/SQLiteDatabase;" "CONFLICT" "[Ljava/lang/String;"
      (let
        ((%array-1 (dex-new-array "[Ljava/lang/String;" 6)))
        (dex-aput-object %array-1 0 (dex-const-string ""))
        (dex-aput-object %array-1 1 (dex-const-string " OR ROLLBACK "))
        (dex-aput-object %array-1 2 (dex-const-string " OR ABORT "))
        (dex-aput-object %array-1 3 (dex-const-string " OR FAIL "))
        (dex-aput-object %array-1 4 (dex-const-string " OR IGNORE "))
        (dex-aput-object %array-1 5 (dex-const-string " OR REPLACE "))
        %array-1))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "lambda$run$0"
  "(Landroid/database/sqlite/SQLiteDatabase$Use;J)Ljava/lang/Object;"
  :ret :jobject
  :args ((use :jobject) (s :jlong))
  :access (:private :static :synthetic)
  (block method
    (block break-1
      (loop
        (unless
          (dex-if-eq
            (dex-invoke-static "Lsnx/android/db/SQLite;" "step" "(J)I" s)
            (dex-sget "Lsnx/android/db/SQLite;" "ROW" "I"))
          (return-from break-1))
        (block continue-2 (progn))))
    (return-from method
      (dex-invoke-interface use "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;" s))))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "lambda$begin$1" "(J)Ljava/lang/Object;" :ret :jobject
  :args ((s :jlong))
  :access (:private :static :synthetic)
  (block method (return-from method 0)))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "lambda$endTransaction$2" "(J)Ljava/lang/Object;" :ret
  :jobject :args
  ((s :jlong))
  :access (:private :static :synthetic)
  (block method (return-from method 0)))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "lambda$execSQL$3" "(J)Ljava/lang/Object;" :ret :jobject
  :args ((s :jlong))
  :access (:private :static :synthetic)
  (block method (return-from method 0)))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "lambda$execSQL$4" "(J)Ljava/lang/Object;" :ret :jobject
  :args ((s :jlong))
  :access (:private :static :synthetic)
  (block method (return-from method 0)))
(defjava "Landroid/database/sqlite/SQLiteDatabase;" "lambda$validateSql$5" "(J)Ljava/lang/Object;" :ret
  :jobject :args
  ((s :jlong))
  :access (:private :static :synthetic)
  (block method (return-from method 0)))
(defjava-class "Landroid/database/sqlite/SQLiteDatabase$CursorFactory;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/database/sqlite/SQLiteDatabase.java"
  :outer "Landroid/database/sqlite/SQLiteDatabase;")
(defjava "Landroid/database/sqlite/SQLiteDatabase$CursorFactory;" "newCursor"
  "(Landroid/database/sqlite/SQLiteDatabase;Landroid/database/sqlite/SQLiteCursorDriver;Ljava/lang/String;Landroid/database/sqlite/SQLiteQuery;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((db :jobject) (master-query :jobject) (edit-table :jstring) (query :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/database/sqlite/SQLiteDatabase$Use;" :super "Ljava/lang/Object;" :access
  (:static :abstract :interface)
  :source "android/database/sqlite/SQLiteDatabase.java"
  :outer "Landroid/database/sqlite/SQLiteDatabase;")
(defjava "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;" :ret :jobject :args
  ((statement :jlong))
  :access (:public :abstract))
(defjava-class "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/database/sqlite/SQLiteDatabase.java"
  :outer "Landroid/database/sqlite/SQLiteDatabase;")
(defjava-field "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "openFlags" "I" :type :jint :access
  (:final))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "errorHandler"
  "Landroid/database/DatabaseErrorHandler;"
  :type :jobject
  :access (:final))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "<init>"
  "(Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;)V"
  :ret :void
  :args ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "openFlags" "I"
      (dex-iget b "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "flags" "I"))
    (dex-iput-object this "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "errorHandler"
      "Landroid/database/DatabaseErrorHandler;"
      (dex-iget-object b "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "errorHandler"
        "Landroid/database/DatabaseErrorHandler;"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "getOpenFlags" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "openFlags" "I"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "getErrorHandler"
  "()Landroid/database/DatabaseErrorHandler;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "errorHandler"
        "Landroid/database/DatabaseErrorHandler;"))))
(defjava-class "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" :super "Ljava/lang/Object;"
  :access (:public :static :final)
  :source "android/database/sqlite/SQLiteDatabase.java"
  :outer "Landroid/database/sqlite/SQLiteDatabase$OpenParams;")
(defjava-field "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "flags" "I" :type :jint :access
  (:private))
(defjava-field "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "errorHandler"
  "Landroid/database/DatabaseErrorHandler;"
  :type :jobject
  :access (:private))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "<init>"
  "(Landroid/database/sqlite/SQLiteDatabase$OpenParams;)V"
  :ret :void
  :args ((params :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "flags" "I"
      (dex-iget params "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "openFlags" "I"))
    (dex-iput-object this "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "errorHandler"
      "Landroid/database/DatabaseErrorHandler;"
      (dex-iget-object params "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "errorHandler"
        "Landroid/database/DatabaseErrorHandler;"))))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "setOpenFlags"
  "(I)Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;"
  :ret :jobject
  :args ((open-flags :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "flags" "I" open-flags)
    (return-from method this)))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "addOpenFlags"
  "(I)Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;"
  :ret :jobject
  :args ((open-flags :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "flags" "I"
      (dex-or-int
        (dex-iget this "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "flags" "I")
        open-flags))
    (return-from method this)))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "removeOpenFlags"
  "(I)Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;"
  :ret :jobject
  :args ((open-flags :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "flags" "I"
      (dex-and-int
        (dex-iget this "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "flags" "I")
        (dex-not-int open-flags)))
    (return-from method this)))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "setErrorHandler"
  "(Landroid/database/DatabaseErrorHandler;)Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;"
  :ret :jobject
  :args ((error-handler :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "errorHandler"
      "Landroid/database/DatabaseErrorHandler;"
      error-handler)
    (return-from method this)))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "setCursorFactory"
  "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;)Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;"
  :ret :jobject
  :args ((cursor-factory :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "setLookasideConfig"
  "(II)Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;"
  :ret :jobject
  :args ((slot-size :jint) (slot-count :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "setIdleConnectionTimeout"
  "(J)Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;"
  :ret :jobject
  :args ((idle-connection-timeout-ms :jlong))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "setJournalMode"
  "(Ljava/lang/String;)Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;"
  :ret :jobject
  :args ((journal-mode :jstring))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "setSynchronousMode"
  "(Ljava/lang/String;)Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;"
  :ret :jobject
  :args ((sync-mode :jstring))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;" "build"
  "()Landroid/database/sqlite/SQLiteDatabase$OpenParams;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/database/sqlite/SQLiteDatabase$OpenParams;")))
        (dex-invoke-direct %new-1 "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "<init>"
          "(Landroid/database/sqlite/SQLiteDatabase$OpenParams$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/database/sqlite/SQLiteDatabase$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/database/sqlite/SQLiteCursorDriver;")
  :source "android/database/sqlite/SQLiteDatabase.java")
(defjava-field "Landroid/database/sqlite/SQLiteDatabase$1;" "this$0" "Landroid/database/sqlite/SQLiteDatabase;"
  :type :jobject
  :access (:final :synthetic))
(defjava "Landroid/database/sqlite/SQLiteDatabase$1;" "<init>" "(Landroid/database/sqlite/SQLiteDatabase;)V"
  :ret :void
  :args ((%outer :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/database/sqlite/SQLiteDatabase$1;" "this$0"
      "Landroid/database/sqlite/SQLiteDatabase;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteDatabase$1;" "query"
  "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;[Ljava/lang/String;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((f :jobject) (bind-args :jarray))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/database/sqlite/SQLiteDatabase$1;" "cursorDeactivated" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/database/sqlite/SQLiteDatabase$1;" "cursorRequeried" "(Landroid/database/Cursor;)V" :ret
  :void :args
  ((cursor :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/database/sqlite/SQLiteDatabase$1;" "cursorClosed" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/database/sqlite/SQLiteDatabase$1;" "setBindArguments" "([Ljava/lang/String;)V" :ret :void
  :args ((bind-args :jarray))
  :access (:public)
  (block method))
(defjava-class "Landroid/database/sqlite/SQLiteDatabaseCorruptException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteDatabaseCorruptException.java")
(defjava "Landroid/database/sqlite/SQLiteDatabaseCorruptException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteDatabaseCorruptException;" "<init>" "(Ljava/lang/String;)V" :ret :void
  :args ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteDatabaseCorruptException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteDatabaseLockedException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteDatabaseLockedException.java")
(defjava "Landroid/database/sqlite/SQLiteDatabaseLockedException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteDatabaseLockedException;" "<init>" "(Ljava/lang/String;)V" :ret :void
  :args ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteDatabaseLockedException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteDatatypeMismatchException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteDatatypeMismatchException.java")
(defjava "Landroid/database/sqlite/SQLiteDatatypeMismatchException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteDatatypeMismatchException;" "<init>" "(Ljava/lang/String;)V" :ret
  :void :args
  ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteDatatypeMismatchException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteDiskIOException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteDiskIOException.java")
(defjava "Landroid/database/sqlite/SQLiteDiskIOException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteDiskIOException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteDiskIOException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteDoneException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteDoneException.java")
(defjava "Landroid/database/sqlite/SQLiteDoneException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteDoneException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteDoneException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteException;" :super "Landroid/database/SQLException;" :access
  (:public)
  :source "android/database/sqlite/SQLiteException.java")
(defjava "Landroid/database/sqlite/SQLiteException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/SQLException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/SQLException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret
  :void :args
  ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/SQLException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteFullException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteFullException.java")
(defjava "Landroid/database/sqlite/SQLiteFullException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteFullException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteFullException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteMisuseException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteMisuseException.java")
(defjava "Landroid/database/sqlite/SQLiteMisuseException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteMisuseException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteMisuseException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteOpenHelper;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/AutoCloseable;")
  :access (:public :abstract)
  :source "android/database/sqlite/SQLiteOpenHelper.java")
(defjava-field "Landroid/database/sqlite/SQLiteOpenHelper;" "context" "Landroid/content/Context;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteOpenHelper;" "name" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteOpenHelper;" "version" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteOpenHelper;" "minimumSupportedVersion" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteOpenHelper;" "factory"
  "Landroid/database/sqlite/SQLiteDatabase$CursorFactory;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteOpenHelper;" "errorHandler"
  "Landroid/database/DatabaseErrorHandler;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
  "Landroid/database/sqlite/SQLiteDatabase;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/database/sqlite/SQLiteOpenHelper;" "initializing" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/database/sqlite/SQLiteOpenHelper;" "wal" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/database/sqlite/SQLiteOpenHelper;" "params"
  "Landroid/database/sqlite/SQLiteDatabase$OpenParams;"
  :type :jobject
  :access (:private))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "<init>"
  "(Landroid/content/Context;Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;I)V"
  :ret :void
  :args ((context :jobject) (name :jstring) (factory :jobject) (version :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteOpenHelper;" "<init>"
      "(Landroid/content/Context;Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;ILandroid/database/DatabaseErrorHandler;)V"
      context
      name
      factory
      version
      0)))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "<init>"
  "(Landroid/content/Context;Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;ILandroid/database/DatabaseErrorHandler;)V"
  :ret :void
  :args ((context :jobject) (name :jstring) (factory :jobject) (version :jint) (error-handler :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteOpenHelper;" "<init>"
      "(Landroid/content/Context;Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;IILandroid/database/DatabaseErrorHandler;)V"
      context
      name
      factory
      version
      0
      error-handler)))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "<init>"
  "(Landroid/content/Context;Ljava/lang/String;ILandroid/database/sqlite/SQLiteDatabase$OpenParams;)V"
  :ret :void
  :args ((context :jobject) (name :jstring) (version :jint) (open-params :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteOpenHelper;" "<init>"
      "(Landroid/content/Context;Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;IILandroid/database/DatabaseErrorHandler;)V"
      context
      name
      0
      version
      0
      (dex-invoke-virtual open-params "Landroid/database/sqlite/SQLiteDatabase$OpenParams;" "getErrorHandler"
        "()Landroid/database/DatabaseErrorHandler;"))
    (dex-iput-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "params"
      "Landroid/database/sqlite/SQLiteDatabase$OpenParams;"
      open-params)))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "<init>"
  "(Landroid/content/Context;Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;IILandroid/database/DatabaseErrorHandler;)V"
  :ret :void
  :args ((context :jobject)
          (name :jstring)
          (factory :jobject)
          (version :jint)
          (minimum-supported-version :jint)
          (error-handler :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-lt version 1)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Version must be >= 1, was "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                version)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "context" "Landroid/content/Context;"
      context)
    (dex-iput-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "name" "Ljava/lang/String;" name)
    (dex-iput-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "factory"
      "Landroid/database/sqlite/SQLiteDatabase$CursorFactory;"
      factory)
    (dex-iput this "Landroid/database/sqlite/SQLiteOpenHelper;" "version" "I" version)
    (dex-iput this "Landroid/database/sqlite/SQLiteOpenHelper;" "minimumSupportedVersion" "I"
      (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0 minimum-supported-version))
    (dex-iput-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "errorHandler"
      "Landroid/database/DatabaseErrorHandler;"
      error-handler)))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "getDatabaseName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "name" "Ljava/lang/String;"))))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "setWriteAheadLoggingEnabled" "(Z)V" :ret :void :args
  ((enabled :jboolean))
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-iput-boolean this "Landroid/database/sqlite/SQLiteOpenHelper;" "wal" "Z" enabled)
          (when
            (and
              (dex-if-nez
                (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
                  "Landroid/database/sqlite/SQLiteDatabase;"))
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
                    "Landroid/database/sqlite/SQLiteDatabase;")
                  "Landroid/database/sqlite/SQLiteDatabase;"
                  "isOpen"
                  "()Z")))
            (if
              (dex-if-nez enabled)
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
                  "Landroid/database/sqlite/SQLiteDatabase;")
                "Landroid/database/sqlite/SQLiteDatabase;"
                "enableWriteAheadLogging"
                "()Z")
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
                  "Landroid/database/sqlite/SQLiteDatabase;")
                "Landroid/database/sqlite/SQLiteDatabase;"
                "disableWriteAheadLogging"
                "()V"))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "setLookasideConfig" "(II)V" :ret :void :args
  ((slot-size :jint) (slot-count :jint))
  :access (:public)
  (block method))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "setOpenParams"
  "(Landroid/database/sqlite/SQLiteDatabase$OpenParams;)V"
  :ret :void
  :args ((open-params :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "params"
      "Landroid/database/sqlite/SQLiteDatabase$OpenParams;"
      open-params)))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "setIdleConnectionTimeout" "(J)V" :ret :void :args
  ((idle-connection-timeout-ms :jlong))
  :access (:public)
  (block method))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "getWritableDatabase"
  "()Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (dex-invoke-direct this "Landroid/database/sqlite/SQLiteOpenHelper;" "getDatabaseLocked"
            "(Z)Landroid/database/sqlite/SQLiteDatabase;"
            1))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "getReadableDatabase"
  "()Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (dex-invoke-direct this "Landroid/database/sqlite/SQLiteOpenHelper;" "getDatabaseLocked"
            "(Z)Landroid/database/sqlite/SQLiteDatabase;"
            0))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "getDatabaseLocked"
  "(Z)Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ((writable :jboolean))
  :access (:private)
  (block method
    (when
      (and
        (dex-if-nez
          (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
            "Landroid/database/sqlite/SQLiteDatabase;"))
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
              "Landroid/database/sqlite/SQLiteDatabase;")
            "Landroid/database/sqlite/SQLiteDatabase;"
            "isOpen"
            "()Z")))
      (return-from method
        (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
          "Landroid/database/sqlite/SQLiteDatabase;")))
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/database/sqlite/SQLiteOpenHelper;" "initializing" "Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "getDatabase called recursively"))
          %new-1)))
    (let
      ((db 0))
      (dex-try
        (progn
          (dex-iput-boolean this "Landroid/database/sqlite/SQLiteOpenHelper;" "initializing" "Z" 1)
          (if
            (dex-if-eqz
              (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "name" "Ljava/lang/String;"))
            (setq db
              (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "create"
                "(Landroid/database/sqlite/SQLiteDatabase$CursorFactory;)Landroid/database/sqlite/SQLiteDatabase;"
                0))
            (let
              ((path (dex-invoke-virtual (dex-invoke-virtual (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "context" "Landroid/content/Context;") "Landroid/content/Context;" "getDatabasePath" "(Ljava/lang/String;)Ljava/io/File;" (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "name" "Ljava/lang/String;")) "Ljava/io/File;" "getPath" "()Ljava/lang/String;")))
              (setq db
                (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "openDatabase"
                  "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;ILandroid/database/DatabaseErrorHandler;)Landroid/database/sqlite/SQLiteDatabase;"
                  path
                  (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "factory"
                    "Landroid/database/sqlite/SQLiteDatabase$CursorFactory;")
                  (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CREATE_IF_NECESSARY" "I")
                  (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "errorHandler"
                    "Landroid/database/DatabaseErrorHandler;")))))
          (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteOpenHelper;" "onConfigure"
            "(Landroid/database/sqlite/SQLiteDatabase;)V"
            db)
          (when
            (dex-if-nez (dex-iget-boolean this "Landroid/database/sqlite/SQLiteOpenHelper;" "wal" "Z"))
            (dex-invoke-virtual db "Landroid/database/sqlite/SQLiteDatabase;" "enableWriteAheadLogging" "()Z"))
          (let
            ((current (dex-invoke-virtual db "Landroid/database/sqlite/SQLiteDatabase;" "getVersion" "()I")))
            (when
              (dex-if-ne current (dex-iget this "Landroid/database/sqlite/SQLiteOpenHelper;" "version" "I"))
              (progn
                (when
                  (and
                    (dex-if-gtz current)
                    (dex-if-lt current
                      (dex-iget this "Landroid/database/sqlite/SQLiteOpenHelper;" "minimumSupportedVersion" "I")))
                  (progn
                    (dex-invoke-virtual db "Landroid/database/sqlite/SQLiteDatabase;" "close" "()V")
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "context"
                        "Landroid/content/Context;")
                      "Landroid/content/Context;"
                      "deleteDatabase"
                      "(Ljava/lang/String;)Z"
                      (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "name"
                        "Ljava/lang/String;"))
                    (setq db
                      (dex-invoke-static "Landroid/database/sqlite/SQLiteDatabase;" "openDatabase"
                        "(Ljava/lang/String;Landroid/database/sqlite/SQLiteDatabase$CursorFactory;ILandroid/database/DatabaseErrorHandler;)Landroid/database/sqlite/SQLiteDatabase;"
                        (dex-invoke-virtual
                          (dex-invoke-virtual
                            (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "context"
                              "Landroid/content/Context;")
                            "Landroid/content/Context;"
                            "getDatabasePath"
                            "(Ljava/lang/String;)Ljava/io/File;"
                            (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "name"
                              "Ljava/lang/String;"))
                          "Ljava/io/File;"
                          "getPath"
                          "()Ljava/lang/String;")
                        (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "factory"
                          "Landroid/database/sqlite/SQLiteDatabase$CursorFactory;")
                        (dex-sget "Landroid/database/sqlite/SQLiteDatabase;" "CREATE_IF_NECESSARY" "I")
                        (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "errorHandler"
                          "Landroid/database/DatabaseErrorHandler;")))
                    (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteOpenHelper;" "onConfigure"
                      "(Landroid/database/sqlite/SQLiteDatabase;)V"
                      db)
                    (setq current 0)))
                (dex-invoke-virtual db "Landroid/database/sqlite/SQLiteDatabase;" "beginTransaction" "()V")
                (dex-try
                  (progn
                    (if
                      (dex-if-eqz current)
                      (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteOpenHelper;" "onCreate"
                        "(Landroid/database/sqlite/SQLiteDatabase;)V"
                        db)
                      (if
                        (dex-if-gt current
                          (dex-iget this "Landroid/database/sqlite/SQLiteOpenHelper;" "version" "I"))
                        (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteOpenHelper;" "onDowngrade"
                          "(Landroid/database/sqlite/SQLiteDatabase;II)V"
                          db
                          current
                          (dex-iget this "Landroid/database/sqlite/SQLiteOpenHelper;" "version" "I"))
                        (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteOpenHelper;" "onUpgrade"
                          "(Landroid/database/sqlite/SQLiteDatabase;II)V"
                          db
                          current
                          (dex-iget this "Landroid/database/sqlite/SQLiteOpenHelper;" "version" "I"))))
                    (dex-invoke-virtual db "Landroid/database/sqlite/SQLiteDatabase;" "setVersion" "(I)V"
                      (dex-iget this "Landroid/database/sqlite/SQLiteOpenHelper;" "version" "I"))
                    (dex-invoke-virtual db "Landroid/database/sqlite/SQLiteDatabase;"
                      "setTransactionSuccessful"
                      "()V"))
                  (:finally
                    (dex-invoke-virtual db "Landroid/database/sqlite/SQLiteDatabase;" "endTransaction" "()V")))))
            (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteOpenHelper;" "onOpen"
              "(Landroid/database/sqlite/SQLiteDatabase;)V"
              db)
            (dex-iput-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
              "Landroid/database/sqlite/SQLiteDatabase;"
              db)
            (return-from method db)))
        (:finally
          (dex-iput-boolean this "Landroid/database/sqlite/SQLiteOpenHelper;" "initializing" "Z" 0)
          (when
            (and
              (dex-if-nez db)
              (dex-if-ne db
                (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
                  "Landroid/database/sqlite/SQLiteDatabase;")))
            (dex-invoke-virtual db "Landroid/database/sqlite/SQLiteDatabase;" "close" "()V")))))))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "close" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/database/sqlite/SQLiteOpenHelper;" "initializing" "Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Closed during initialization"))
          %new-1)))
    (when
      (and
        (dex-if-nez
          (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
            "Landroid/database/sqlite/SQLiteDatabase;"))
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
              "Landroid/database/sqlite/SQLiteDatabase;")
            "Landroid/database/sqlite/SQLiteDatabase;"
            "isOpen"
            "()Z")))
      (progn
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
            "Landroid/database/sqlite/SQLiteDatabase;")
          "Landroid/database/sqlite/SQLiteDatabase;"
          "close"
          "()V")
        (dex-iput-object this "Landroid/database/sqlite/SQLiteOpenHelper;" "database"
          "Landroid/database/sqlite/SQLiteDatabase;"
          0)))))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "onConfigure"
  "(Landroid/database/sqlite/SQLiteDatabase;)V"
  :ret :void
  :args ((db :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "onBeforeDelete"
  "(Landroid/database/sqlite/SQLiteDatabase;)V"
  :ret :void
  :args ((db :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "onCreate" "(Landroid/database/sqlite/SQLiteDatabase;)V"
  :ret :void
  :args ((db :jobject))
  :access (:public :abstract))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "onUpgrade"
  "(Landroid/database/sqlite/SQLiteDatabase;II)V"
  :ret :void
  :args ((db :jobject) (old-version :jint) (new-version :jint))
  :access (:public :abstract))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "onDowngrade"
  "(Landroid/database/sqlite/SQLiteDatabase;II)V"
  :ret :void
  :args ((db :jobject) (old-version :jint) (new-version :jint))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Landroid/database/sqlite/SQLiteException;")))
        (dex-invoke-direct %new-2 "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "Can't downgrade database from version "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              old-version)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " to "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              new-version)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/database/sqlite/SQLiteOpenHelper;" "onOpen" "(Landroid/database/sqlite/SQLiteDatabase;)V"
  :ret :void
  :args ((db :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/database/sqlite/SQLiteOutOfMemoryException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteOutOfMemoryException.java")
(defjava "Landroid/database/sqlite/SQLiteOutOfMemoryException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteOutOfMemoryException;" "<init>" "(Ljava/lang/String;)V" :ret :void
  :args ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteOutOfMemoryException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteProgram;" :super "Landroid/database/sqlite/SQLiteClosable;"
  :access (:public :abstract)
  :source "android/database/sqlite/SQLiteProgram.java")
(defjava-field "Landroid/database/sqlite/SQLiteProgram;" "database" "Landroid/database/sqlite/SQLiteDatabase;"
  :type :jobject
  :access (:final))
(defjava-field "Landroid/database/sqlite/SQLiteProgram;" "sql" "Ljava/lang/String;" :type :jstring :access
  (:final))
(defjava-field "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;" :type :jarray :access
  (:final))
(defjava-field "Landroid/database/sqlite/SQLiteProgram;" "readOnly" "Z" :type :jboolean :access (:final))
(defjava-field "Landroid/database/sqlite/SQLiteProgram;" "columns" "[Ljava/lang/String;" :type :jarray :access
  (:private :final))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "<init>"
  "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/Object;)V"
  :ret :void
  :args ((db :jobject) (sql :jstring) (bind-args :jarray))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteClosable;" "<init>" "()V")
    (dex-iput-object this "Landroid/database/sqlite/SQLiteProgram;" "database"
      "Landroid/database/sqlite/SQLiteDatabase;"
      db)
    (dex-iput-object this "Landroid/database/sqlite/SQLiteProgram;" "sql" "Ljava/lang/String;"
      (dex-invoke-virtual sql "Ljava/lang/String;" "trim" "()Ljava/lang/String;"))
    (let
      ((count (dex-new-array "[I" 1)))
      (let
        ((ro (dex-new-array "[Z" 1)))
        (let
          ((names (dex-new-array "[[Ljava/lang/String;" 1)))
          (dex-invoke-virtual db "Landroid/database/sqlite/SQLiteDatabase;" "withStatement"
            "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "sql" "Ljava/lang/String;")
            0
            (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
              (:invoke-static "Landroid/database/sqlite/SQLiteProgram;" "lambda$new$0"
                "([I[Z[[Ljava/lang/String;J)Ljava/lang/Object;")
              count
              ro
              names))
          (dex-iput-object this "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;"
            (dex-new-array "[Ljava/lang/Object;" (dex-aget count 0)))
          (dex-iput-boolean this "Landroid/database/sqlite/SQLiteProgram;" "readOnly" "Z"
            (dex-aget-boolean ro 0))
          (dex-iput-object this "Landroid/database/sqlite/SQLiteProgram;" "columns" "[Ljava/lang/String;"
            (dex-aget-object names 0))
          (when
            (dex-if-nez bind-args)
            (progn
              (when
                (dex-if-gt
                  (dex-array-length bind-args)
                  (dex-array-length
                    (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args"
                      "[Ljava/lang/Object;")))
                (dex-throw
                  (let
                    ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
                    (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>"
                      "(Ljava/lang/String;)V"
                      (let
                        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-const-string "Too many bind arguments.  "))
                        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                          "(I)Ljava/lang/StringBuilder;"
                          (dex-array-length bind-args))
                        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-const-string " arguments were provided but the statement needs "))
                        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                          "(I)Ljava/lang/StringBuilder;"
                          (dex-array-length
                            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args"
                              "[Ljava/lang/Object;")))
                        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-const-string " arguments."))
                        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString"
                          "()Ljava/lang/String;")))
                    %new-2)))
              (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
                bind-args
                0
                (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;")
                0
                (dex-array-length bind-args)))))))))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "getDatabase" "()Landroid/database/sqlite/SQLiteDatabase;"
  :ret :jobject
  :args ()
  :access (:final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "database"
        "Landroid/database/sqlite/SQLiteDatabase;"))))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "getSql" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "sql" "Ljava/lang/String;"))))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "getColumnNames" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "columns" "[Ljava/lang/String;"))))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "getUniqueId" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method -1)))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "bind" "(ILjava/lang/Object;)V" :ret :void :args
  ((index :jint) (value :jobject))
  :access (:private)
  (block method
    (when
      (or
        (dex-if-lt index 1)
        (dex-if-gt index
          (dex-array-length
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;"))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Cannot bind argument at index "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                index)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " because the index is out of range.  The statement has "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-array-length
                  (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;")))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " parameters."))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (let*
      ((%array-3 (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;"))
        (%index-4 (dex-sub-int index 1)))
      (dex-aput-object %array-3 %index-4 value))))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "bindNull" "(I)V" :ret :void :args
  ((index :jint))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteProgram;" "bind" "(ILjava/lang/Object;)V" index 0)))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "bindLong" "(IJ)V" :ret :void :args
  ((index :jint) (value :jlong))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteProgram;" "bind" "(ILjava/lang/Object;)V" index
      (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" value))))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "bindDouble" "(ID)V" :ret :void :args
  ((index :jint) (value :jdouble))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteProgram;" "bind" "(ILjava/lang/Object;)V" index
      (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" value))))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "bindString" "(ILjava/lang/String;)V" :ret :void :args
  ((index :jint) (value :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz value)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "the bind value at index "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                index)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " is null"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteProgram;" "bind" "(ILjava/lang/Object;)V" index
      value)))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "bindBlob" "(I[B)V" :ret :void :args
  ((index :jint) (value :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-eqz value)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "the bind value at index "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                index)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " is null"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteProgram;" "bind" "(ILjava/lang/Object;)V" index
      value)))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "clearBindings" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-static "Ljava/util/Arrays;" "fill" "([Ljava/lang/Object;Ljava/lang/Object;)V"
      (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;")
      0)))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "bindAllArgsAsStrings" "([Ljava/lang/String;)V" :ret :void
  :args ((bind-args :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-nez bind-args)
      (let*
        ((i (dex-array-length bind-args)))
        (block break-1
          (loop
            (unless (dex-if-nez i) (return-from break-1))
            (block continue-2
              (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteProgram;" "bindString"
                "(ILjava/lang/String;)V"
                i
                (dex-aget-object bind-args (dex-sub-int i 1))))
            (setq i (dex-sub-int i 1))))))))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "onAllReferencesReleased" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method (dex-invoke-virtual this "Landroid/database/sqlite/SQLiteProgram;" "clearBindings" "()V")))
(defjava "Landroid/database/sqlite/SQLiteProgram;" "lambda$new$0"
  "([I[Z[[Ljava/lang/String;J)Ljava/lang/Object;"
  :ret :jobject
  :args ((count :jarray) (ro :jarray) (names :jarray) (statement :jlong))
  :access (:private :static :synthetic)
  (block method
    (let*
      ((%array-1 count) (%index-2 0))
      (dex-aput %array-1 %index-2
        (dex-invoke-static "Lsnx/android/db/SQLite;" "parameterCount" "(J)I" statement)))
    (let*
      ((%array-3 ro) (%index-4 0))
      (dex-aput-boolean %array-3 %index-4
        (dex-invoke-static "Lsnx/android/db/SQLite;" "readOnly" "(J)Z" statement)))
    (let
      ((n (dex-invoke-static "Lsnx/android/db/SQLite;" "columnCount" "(J)I" statement)))
      (let*
        ((%array-5 names) (%index-6 0))
        (dex-aput-object %array-5 %index-6 (dex-new-array "[Ljava/lang/String;" n)))
      (let*
        ((i 0))
        (block break-7
          (loop
            (unless (dex-if-lt i n) (return-from break-7))
            (block continue-8
              (let*
                ((%array-9 (dex-aget-object names 0)) (%index-10 i))
                (dex-aput-object %array-9 %index-10
                  (dex-invoke-static "Lsnx/android/db/SQLite;" "columnName" "(JI)Ljava/lang/String;" statement
                    i))))
            (setq i (dex-add-int i 1)))))
      (return-from method 0))))
(defjava-class "Landroid/database/sqlite/SQLiteQuery;" :super "Landroid/database/sqlite/SQLiteProgram;" :access
  (:public :final)
  :source "android/database/sqlite/SQLiteQuery.java")
(defjava "Landroid/database/sqlite/SQLiteQuery;" "<init>"
  "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/Object;)V"
  :ret :void
  :args ((db :jobject) (query :jstring) (args :jarray))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteProgram;" "<init>"
      "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/Object;)V"
      db
      query
      args)))
(defjava "Landroid/database/sqlite/SQLiteQuery;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "SQLiteQuery: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "sql" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/database/sqlite/SQLiteQueryBuilder;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/database/sqlite/SQLiteQueryBuilder.java")
(defjava "Landroid/database/sqlite/SQLiteQueryBuilder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteQueryBuilder;" "buildQueryString"
  "(ZLjava/lang/String;[Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((distinct :jboolean)
          (tables :jstring)
          (columns :jarray)
          (where :jstring)
          (group-by :jstring)
          (having :jstring)
          (order-by :jstring)
          (limit :jstring))
  :access (:public :static)
  (block method
    (when
      (and
        (and
          (or
            (dex-if-eqz group-by)
            (dex-if-nez (dex-invoke-virtual group-by "Ljava/lang/String;" "isEmpty" "()Z")))
          (dex-if-nez having))
        (not (dex-if-nez (dex-invoke-virtual having "Ljava/lang/String;" "isEmpty" "()Z"))))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "HAVING clauses are only permitted when using a groupBy clause"))
          %new-1)))
    (let
      ((q (dex-invoke-virtual (let ((%new-2 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-2 "Ljava/lang/StringBuilder;" "<init>" "(I)V" 120) %new-2) "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "SELECT "))))
      (when
        (dex-if-nez distinct)
        (dex-invoke-virtual q "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "DISTINCT ")))
      (if
        (and (dex-if-nez columns) (dex-if-nez (dex-array-length columns)))
        (progn
          (let*
            ((i 0))
            (block break-3
              (loop
                (unless (dex-if-lt i (dex-array-length columns)) (return-from break-3))
                (block continue-4
                  (dex-invoke-virtual
                    (dex-invoke-virtual q "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (if (dex-if-gtz i) (dex-const-string ", ") (dex-const-string "")))
                    "Ljava/lang/StringBuilder;"
                    "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-aget-object columns i)))
                (setq i (dex-add-int i 1)))))
          (dex-invoke-virtual q "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 32))
        (dex-invoke-virtual q "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "* ")))
      (dex-invoke-virtual
        (dex-invoke-virtual q "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "FROM "))
        "Ljava/lang/StringBuilder;"
        "append"
        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
        tables)
      (when
        (and
          (dex-if-nez where)
          (not (dex-if-nez (dex-invoke-virtual where "Ljava/lang/String;" "isEmpty" "()Z"))))
        (dex-invoke-virtual
          (dex-invoke-virtual q "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string " WHERE "))
          "Ljava/lang/StringBuilder;"
          "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          where))
      (when
        (and
          (dex-if-nez group-by)
          (not (dex-if-nez (dex-invoke-virtual group-by "Ljava/lang/String;" "isEmpty" "()Z"))))
        (dex-invoke-virtual
          (dex-invoke-virtual q "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string " GROUP BY "))
          "Ljava/lang/StringBuilder;"
          "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          group-by))
      (when
        (and
          (dex-if-nez having)
          (not (dex-if-nez (dex-invoke-virtual having "Ljava/lang/String;" "isEmpty" "()Z"))))
        (dex-invoke-virtual
          (dex-invoke-virtual q "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string " HAVING "))
          "Ljava/lang/StringBuilder;"
          "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          having))
      (when
        (and
          (dex-if-nez order-by)
          (not (dex-if-nez (dex-invoke-virtual order-by "Ljava/lang/String;" "isEmpty" "()Z"))))
        (dex-invoke-virtual
          (dex-invoke-virtual q "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string " ORDER BY "))
          "Ljava/lang/StringBuilder;"
          "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          order-by))
      (when
        (and
          (dex-if-nez limit)
          (not (dex-if-nez (dex-invoke-virtual limit "Ljava/lang/String;" "isEmpty" "()Z"))))
        (dex-invoke-virtual
          (dex-invoke-virtual q "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string " LIMIT "))
          "Ljava/lang/StringBuilder;"
          "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          limit))
      (return-from method
        (dex-invoke-virtual q "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/database/sqlite/SQLiteReadOnlyDatabaseException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteReadOnlyDatabaseException.java")
(defjava "Landroid/database/sqlite/SQLiteReadOnlyDatabaseException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteReadOnlyDatabaseException;" "<init>" "(Ljava/lang/String;)V" :ret
  :void :args
  ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteReadOnlyDatabaseException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteStatement;" :super "Landroid/database/sqlite/SQLiteProgram;"
  :access (:public :final)
  :source "android/database/sqlite/SQLiteStatement.java")
(defjava "Landroid/database/sqlite/SQLiteStatement;" "<init>"
  "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/Object;)V"
  :ret :void
  :args ((db :jobject) (sql :jstring) (bind-args :jarray))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteProgram;" "<init>"
      "(Landroid/database/sqlite/SQLiteDatabase;Ljava/lang/String;[Ljava/lang/Object;)V"
      db
      sql
      bind-args)))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "execute" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "database"
        "Landroid/database/sqlite/SQLiteDatabase;")
      "Landroid/database/sqlite/SQLiteDatabase;"
      "run"
      "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
      (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "sql" "Ljava/lang/String;")
      (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;")
      (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
        (:invoke-static "Landroid/database/sqlite/SQLiteStatement;" "lambda$execute$0" "(J)Ljava/lang/Object;")))))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "executeUpdateDelete" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Integer;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "database"
              "Landroid/database/sqlite/SQLiteDatabase;")
            "Landroid/database/sqlite/SQLiteDatabase;"
            "run"
            "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "sql" "Ljava/lang/String;")
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;")
            (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
              (:invoke-direct "Landroid/database/sqlite/SQLiteStatement;" "lambda$executeUpdateDelete$1"
                "(J)Ljava/lang/Integer;")
              this)))
        "Ljava/lang/Integer;"
        "intValue"
        "()I"))))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "executeInsert" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Long;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "database"
              "Landroid/database/sqlite/SQLiteDatabase;")
            "Landroid/database/sqlite/SQLiteDatabase;"
            "run"
            "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "sql" "Ljava/lang/String;")
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;")
            (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
              (:invoke-direct "Landroid/database/sqlite/SQLiteStatement;" "lambda$executeInsert$2"
                "(J)Ljava/lang/Long;")
              this)))
        "Ljava/lang/Long;"
        "longValue"
        "()J"))))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "simpleQueryForLong" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Long;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "database"
              "Landroid/database/sqlite/SQLiteDatabase;")
            "Landroid/database/sqlite/SQLiteDatabase;"
            "withStatement"
            "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "sql" "Ljava/lang/String;")
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;")
            (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
              (:invoke-static "Landroid/database/sqlite/SQLiteStatement;" "lambda$simpleQueryForLong$3"
                "(J)Ljava/lang/Long;"))))
        "Ljava/lang/Long;"
        "longValue"
        "()J"))))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "simpleQueryForString" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "database"
            "Landroid/database/sqlite/SQLiteDatabase;")
          "Landroid/database/sqlite/SQLiteDatabase;"
          "withStatement"
          "(Ljava/lang/String;[Ljava/lang/Object;Landroid/database/sqlite/SQLiteDatabase$Use;)Ljava/lang/Object;"
          (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "sql" "Ljava/lang/String;")
          (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "args" "[Ljava/lang/Object;")
          (dex-invoke-custom "Landroid/database/sqlite/SQLiteDatabase$Use;" "on" "(J)Ljava/lang/Object;"
            (:invoke-static "Landroid/database/sqlite/SQLiteStatement;" "lambda$simpleQueryForString$4"
              "(J)Ljava/lang/String;")))))))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "simpleQueryForBlobFileDescriptor"
  "()Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "snx: blob file descriptors"))
        %new-1))))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "SQLiteProgram: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "sql" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "lambda$execute$0" "(J)Ljava/lang/Object;" :ret :jobject
  :args ((s :jlong))
  :access (:private :static :synthetic)
  (block method (return-from method 0)))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "lambda$executeUpdateDelete$1" "(J)Ljava/lang/Integer;"
  :ret :jobject
  :args ((s :jlong))
  :access (:private :synthetic)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
        (dex-invoke-static "Lsnx/android/db/SQLite;" "changes" "(J)I"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "database"
              "Landroid/database/sqlite/SQLiteDatabase;")
            "Landroid/database/sqlite/SQLiteDatabase;"
            "handle"
            "()J"))))))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "lambda$executeInsert$2" "(J)Ljava/lang/Long;" :ret
  :jobject :args
  ((s :jlong))
  :access (:private :synthetic)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;"
        (if
          (dex-if-gtz
            (dex-invoke-static "Lsnx/android/db/SQLite;" "changes" "(J)I"
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "database"
                  "Landroid/database/sqlite/SQLiteDatabase;")
                "Landroid/database/sqlite/SQLiteDatabase;"
                "handle"
                "()J")))
          (dex-invoke-static "Lsnx/android/db/SQLite;" "lastInsertRowId" "(J)J"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/database/sqlite/SQLiteProgram;" "database"
                "Landroid/database/sqlite/SQLiteDatabase;")
              "Landroid/database/sqlite/SQLiteDatabase;"
              "handle"
              "()J"))
          -1)))))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "lambda$simpleQueryForLong$3" "(J)Ljava/lang/Long;" :ret
  :jobject :args
  ((s :jlong))
  :access (:private :static :synthetic)
  (block method
    (when
      (dex-if-ne
        (dex-invoke-static "Lsnx/android/db/SQLite;" "step" "(J)I" s)
        (dex-sget "Lsnx/android/db/SQLite;" "ROW" "I"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Landroid/database/sqlite/SQLiteDoneException;")))
          (dex-invoke-direct %new-1 "Landroid/database/sqlite/SQLiteDoneException;" "<init>" "()V")
          %new-1)))
    (return-from method
      (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;"
        (dex-invoke-static "Lsnx/android/db/SQLite;" "columnLong" "(JI)J" s 0)))))
(defjava "Landroid/database/sqlite/SQLiteStatement;" "lambda$simpleQueryForString$4" "(J)Ljava/lang/String;"
  :ret :jstring
  :args ((s :jlong))
  :access (:private :static :synthetic)
  (block method
    (when
      (dex-if-ne
        (dex-invoke-static "Lsnx/android/db/SQLite;" "step" "(J)I" s)
        (dex-sget "Lsnx/android/db/SQLite;" "ROW" "I"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Landroid/database/sqlite/SQLiteDoneException;")))
          (dex-invoke-direct %new-1 "Landroid/database/sqlite/SQLiteDoneException;" "<init>" "()V")
          %new-1)))
    (return-from method
      (dex-invoke-static "Lsnx/android/db/SQLite;" "columnString" "(JI)Ljava/lang/String;" s 0))))
(defjava-class "Landroid/database/sqlite/SQLiteTableLockedException;" :super
  "Landroid/database/sqlite/SQLiteException;"
  :access (:public)
  :source "android/database/sqlite/SQLiteTableLockedException.java")
(defjava "Landroid/database/sqlite/SQLiteTableLockedException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "()V")))
(defjava "Landroid/database/sqlite/SQLiteTableLockedException;" "<init>" "(Ljava/lang/String;)V" :ret :void
  :args ((error :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>" "(Ljava/lang/String;)V" error)))
(defjava "Landroid/database/sqlite/SQLiteTableLockedException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((error :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/database/sqlite/SQLiteException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      error
      cause)))
(defjava-class "Landroid/database/sqlite/SQLiteTransactionListener;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/database/sqlite/SQLiteTransactionListener.java")
(defjava "Landroid/database/sqlite/SQLiteTransactionListener;" "onBegin" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/sqlite/SQLiteTransactionListener;" "onCommit" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Landroid/database/sqlite/SQLiteTransactionListener;" "onRollback" "()V" :ret :void :args
  ()
  :access (:public :abstract))
