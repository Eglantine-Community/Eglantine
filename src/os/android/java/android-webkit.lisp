;;;; android-webkit.lisp - Java classes of android-webkit, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/webkit/ConsoleMessage;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/ConsoleMessage.java")
(defjava-field "Landroid/webkit/ConsoleMessage;" "message" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/webkit/ConsoleMessage;" "sourceId" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/webkit/ConsoleMessage;" "line" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/webkit/ConsoleMessage;" "level" "Landroid/webkit/ConsoleMessage$MessageLevel;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/webkit/ConsoleMessage;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;ILandroid/webkit/ConsoleMessage$MessageLevel;)V"
  :ret :void
  :args ((message :jstring) (source-id :jstring) (line-number :jint) (level :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/webkit/ConsoleMessage;" "message" "Ljava/lang/String;" message)
    (dex-iput-object this "Landroid/webkit/ConsoleMessage;" "sourceId" "Ljava/lang/String;" source-id)
    (dex-iput this "Landroid/webkit/ConsoleMessage;" "line" "I" line-number)
    (dex-iput-object this "Landroid/webkit/ConsoleMessage;" "level"
      "Landroid/webkit/ConsoleMessage$MessageLevel;"
      level)))
(defjava "Landroid/webkit/ConsoleMessage;" "messageLevel" "()Landroid/webkit/ConsoleMessage$MessageLevel;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/ConsoleMessage;" "level"
        "Landroid/webkit/ConsoleMessage$MessageLevel;"))))
(defjava "Landroid/webkit/ConsoleMessage;" "message" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/ConsoleMessage;" "message" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/ConsoleMessage;" "sourceId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/ConsoleMessage;" "sourceId" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/ConsoleMessage;" "lineNumber" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/webkit/ConsoleMessage;" "line" "I"))))
(defjava-class "Landroid/webkit/ConsoleMessage$MessageLevel;" :super "Ljava/lang/Enum;" :access
  (:public :static :final :enum)
  :source "android/webkit/ConsoleMessage.java"
  :outer "Landroid/webkit/ConsoleMessage;")
(defjava-field "Landroid/webkit/ConsoleMessage$MessageLevel;" "TIP"
  "Landroid/webkit/ConsoleMessage$MessageLevel;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/ConsoleMessage$MessageLevel;" "LOG"
  "Landroid/webkit/ConsoleMessage$MessageLevel;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/ConsoleMessage$MessageLevel;" "WARNING"
  "Landroid/webkit/ConsoleMessage$MessageLevel;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/ConsoleMessage$MessageLevel;" "ERROR"
  "Landroid/webkit/ConsoleMessage$MessageLevel;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/ConsoleMessage$MessageLevel;" "DEBUG"
  "Landroid/webkit/ConsoleMessage$MessageLevel;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/ConsoleMessage$MessageLevel;" "$VALUES"
  "[Landroid/webkit/ConsoleMessage$MessageLevel;"
  :type :jarray
  :access (:private :static :final :synthetic))
(defjava "Landroid/webkit/ConsoleMessage$MessageLevel;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/webkit/ConsoleMessage$MessageLevel;" "values"
  "()[Landroid/webkit/ConsoleMessage$MessageLevel;"
  :ret :jarray
  :args ()
  :access (:public :static)
  (dex-check-cast "[Landroid/webkit/ConsoleMessage$MessageLevel;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "$VALUES"
        "[Landroid/webkit/ConsoleMessage$MessageLevel;")
      "[Landroid/webkit/ConsoleMessage$MessageLevel;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/webkit/ConsoleMessage$MessageLevel;" "valueOf"
  "(Ljava/lang/String;)Landroid/webkit/ConsoleMessage$MessageLevel;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/webkit/ConsoleMessage$MessageLevel;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/webkit/ConsoleMessage$MessageLevel;")
      name)))
(defjava "Landroid/webkit/ConsoleMessage$MessageLevel;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "TIP"
      "Landroid/webkit/ConsoleMessage$MessageLevel;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/ConsoleMessage$MessageLevel;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/ConsoleMessage$MessageLevel;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "TIP")
          0)
        %new-1))
    (dex-sput-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "LOG"
      "Landroid/webkit/ConsoleMessage$MessageLevel;"
      (let
        ((%new-2 (dex-new-instance "Landroid/webkit/ConsoleMessage$MessageLevel;")))
        (dex-invoke-direct %new-2 "Landroid/webkit/ConsoleMessage$MessageLevel;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "LOG")
          1)
        %new-2))
    (dex-sput-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "WARNING"
      "Landroid/webkit/ConsoleMessage$MessageLevel;"
      (let
        ((%new-3 (dex-new-instance "Landroid/webkit/ConsoleMessage$MessageLevel;")))
        (dex-invoke-direct %new-3 "Landroid/webkit/ConsoleMessage$MessageLevel;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "WARNING")
          2)
        %new-3))
    (dex-sput-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "ERROR"
      "Landroid/webkit/ConsoleMessage$MessageLevel;"
      (let
        ((%new-4 (dex-new-instance "Landroid/webkit/ConsoleMessage$MessageLevel;")))
        (dex-invoke-direct %new-4 "Landroid/webkit/ConsoleMessage$MessageLevel;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "ERROR")
          3)
        %new-4))
    (dex-sput-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "DEBUG"
      "Landroid/webkit/ConsoleMessage$MessageLevel;"
      (let
        ((%new-5 (dex-new-instance "Landroid/webkit/ConsoleMessage$MessageLevel;")))
        (dex-invoke-direct %new-5 "Landroid/webkit/ConsoleMessage$MessageLevel;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "DEBUG")
          4)
        %new-5))
    (let
      ((%values (dex-new-array "[Landroid/webkit/ConsoleMessage$MessageLevel;" 5)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "TIP"
          "Landroid/webkit/ConsoleMessage$MessageLevel;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "LOG"
          "Landroid/webkit/ConsoleMessage$MessageLevel;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "WARNING"
          "Landroid/webkit/ConsoleMessage$MessageLevel;"))
      (dex-aput-object %values 3
        (dex-sget-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "ERROR"
          "Landroid/webkit/ConsoleMessage$MessageLevel;"))
      (dex-aput-object %values 4
        (dex-sget-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "DEBUG"
          "Landroid/webkit/ConsoleMessage$MessageLevel;"))
      (dex-sput-object "Landroid/webkit/ConsoleMessage$MessageLevel;" "$VALUES"
        "[Landroid/webkit/ConsoleMessage$MessageLevel;"
        %values))))
(defjava-class "Landroid/webkit/CookieManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/CookieManager.java")
(defjava-field "Landroid/webkit/CookieManager;" "instance" "Landroid/webkit/CookieManager;" :type :jobject
  :access (:private :static :final))
(defjava-field "Landroid/webkit/CookieManager;" "cookies" "Ljava/util/Map;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/webkit/CookieManager;" "accept" "Z" :type :jboolean :access (:private))
(defjava "Landroid/webkit/CookieManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/webkit/CookieManager;" "cookies" "Ljava/util/Map;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "()V")
        %new-1))
    (dex-iput-boolean this "Landroid/webkit/CookieManager;" "accept" "Z" 1)))
(defjava "Landroid/webkit/CookieManager;" "getInstance" "()Landroid/webkit/CookieManager;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/webkit/CookieManager;" "instance" "Landroid/webkit/CookieManager;"))))
(defjava "Landroid/webkit/CookieManager;" "host" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((url :jstring))
  :access (:private :static)
  (block method
    (dex-try
      (let
        ((h (dex-invoke-virtual (dex-invoke-static "Ljava/net/URI;" "create" "(Ljava/lang/String;)Ljava/net/URI;" url) "Ljava/net/URI;" "getHost" "()Ljava/lang/String;")))
        (return-from method (if (dex-if-nez h) h url)))
      (:catch ("Ljava/lang/IllegalArgumentException;") e (return-from method url)))))
(defjava "Landroid/webkit/CookieManager;" "setAcceptCookie" "(Z)V" :ret :void :args
  ((accept :jboolean))
  :access (:public :synchronized)
  (block method (dex-iput-boolean this "Landroid/webkit/CookieManager;" "accept" "Z" accept)))
(defjava "Landroid/webkit/CookieManager;" "acceptCookie" "()Z" :ret :jboolean :args
  ()
  :access (:public :synchronized)
  (block method (return-from method (dex-iget-boolean this "Landroid/webkit/CookieManager;" "accept" "Z"))))
(defjava "Landroid/webkit/CookieManager;" "setAcceptThirdPartyCookies" "(Landroid/webkit/WebView;Z)V" :ret
  :void :args
  ((webview :jobject) (accept :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/CookieManager;" "acceptThirdPartyCookies" "(Landroid/webkit/WebView;)Z" :ret
  :jboolean :args
  ((webview :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/CookieManager;" "setCookie" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void
  :args ((url :jstring) (value :jstring))
  :access (:public :synchronized)
  (block method
    (let
      ((eq (dex-invoke-virtual value "Ljava/lang/String;" "indexOf" "(I)I" 61)))
      (let
        ((semi (dex-invoke-virtual value "Ljava/lang/String;" "indexOf" "(I)I" 59)))
        (when (dex-if-lez eq) (return-from method))
        (let
          ((name (dex-invoke-virtual (dex-invoke-virtual value "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 eq) "Ljava/lang/String;" "trim" "()Ljava/lang/String;")))
          (let
            ((v (dex-invoke-virtual (dex-invoke-virtual value "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" (dex-add-int eq 1) (if (dex-if-gt semi eq) semi (dex-invoke-virtual value "Ljava/lang/String;" "length" "()I"))) "Ljava/lang/String;" "trim" "()Ljava/lang/String;")))
            (dex-check-cast "Ljava/lang/String;"
              (dex-invoke-virtual
                (dex-check-cast "Ljava/util/LinkedHashMap;"
                  (dex-invoke-interface
                    (dex-iget-object this "Landroid/webkit/CookieManager;" "cookies" "Ljava/util/Map;")
                    "Ljava/util/Map;"
                    "computeIfAbsent"
                    "(Ljava/lang/Object;Ljava/util/function/Function;)Ljava/lang/Object;"
                    (dex-invoke-static "Landroid/webkit/CookieManager;" "host"
                      "(Ljava/lang/String;)Ljava/lang/String;"
                      url)
                    (dex-invoke-custom "Ljava/util/function/Function;" "apply"
                      "(Ljava/lang/Object;)Ljava/lang/Object;"
                      (:invoke-static "Landroid/webkit/CookieManager;" "lambda$setCookie$0"
                        "(Ljava/lang/String;)Ljava/util/LinkedHashMap;"))))
                "Ljava/util/LinkedHashMap;"
                "put"
                "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                name
                v))))))))
(defjava "Landroid/webkit/CookieManager;" "setCookie"
  "(Ljava/lang/String;Ljava/lang/String;Landroid/webkit/ValueCallback;)V"
  :ret :void
  :args ((url :jstring) (value :jstring) (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/CookieManager;" "setCookie"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      url
      value)
    (when
      (dex-if-nez callback)
      (dex-invoke-interface callback "Landroid/webkit/ValueCallback;" "onReceiveValue" "(Ljava/lang/Object;)V"
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 1)))))
(defjava "Landroid/webkit/CookieManager;" "getCookie" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((url :jstring))
  :access (:public :synchronized)
  (block method
    (let
      ((m (dex-check-cast "Ljava/util/LinkedHashMap;" (dex-invoke-interface (dex-iget-object this "Landroid/webkit/CookieManager;" "cookies" "Ljava/util/Map;") "Ljava/util/Map;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-invoke-static "Landroid/webkit/CookieManager;" "host" "(Ljava/lang/String;)Ljava/lang/String;" url)))))
      (when
        (or (dex-if-eqz m) (dex-if-nez (dex-invoke-virtual m "Ljava/util/LinkedHashMap;" "isEmpty" "()Z")))
        (return-from method 0))
      (let
        ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
        (let
          ((%iterator-4 (dex-invoke-interface (dex-invoke-virtual m "Ljava/util/LinkedHashMap;" "entrySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
            (e 0))
          (block break-2
            (loop
              (unless
                (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
                (return-from break-2))
              (setq e (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
              (block continue-3
                (progn
                  (when
                    (dex-if-gtz (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "length" "()I"))
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "; ")))
                  (dex-invoke-virtual
                    (dex-invoke-virtual
                      (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-check-cast "Ljava/lang/String;"
                          (dex-invoke-interface e "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;")))
                      "Ljava/lang/StringBuilder;"
                      "append"
                      "(C)Ljava/lang/StringBuilder;"
                      61)
                    "Ljava/lang/StringBuilder;"
                    "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-check-cast "Ljava/lang/String;"
                      (dex-invoke-interface e "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;"))))))))
        (return-from method
          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava "Landroid/webkit/CookieManager;" "removeAllCookie" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/webkit/CookieManager;" "cookies" "Ljava/util/Map;")
      "Ljava/util/Map;"
      "clear"
      "()V")))
(defjava "Landroid/webkit/CookieManager;" "removeAllCookies" "(Landroid/webkit/ValueCallback;)V" :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-interface
          (dex-iget-object this "Landroid/webkit/CookieManager;" "cookies" "Ljava/util/Map;")
          "Ljava/util/Map;"
          "clear"
          "()V")
        (dex-monitor-exit %monitor-1)))
    (when
      (dex-if-nez callback)
      (dex-invoke-interface callback "Landroid/webkit/ValueCallback;" "onReceiveValue" "(Ljava/lang/Object;)V"
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 1)))))
(defjava "Landroid/webkit/CookieManager;" "removeSessionCookie" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/CookieManager;" "removeSessionCookies" "(Landroid/webkit/ValueCallback;)V" :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez callback)
      (dex-invoke-interface callback "Landroid/webkit/ValueCallback;" "onReceiveValue" "(Ljava/lang/Object;)V"
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 1)))))
(defjava "Landroid/webkit/CookieManager;" "removeExpiredCookie" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/CookieManager;" "hasCookies" "()Z" :ret :jboolean :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (b2i
        (not
          (dex-if-nez
            (dex-invoke-interface
              (dex-iget-object this "Landroid/webkit/CookieManager;" "cookies" "Ljava/util/Map;")
              "Ljava/util/Map;"
              "isEmpty"
              "()Z")))))))
(defjava "Landroid/webkit/CookieManager;" "flush" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/CookieManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/CookieManager;" "instance" "Landroid/webkit/CookieManager;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/CookieManager;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/CookieManager;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/webkit/CookieManager;" "lambda$setCookie$0" "(Ljava/lang/String;)Ljava/util/LinkedHashMap;"
  :ret :jobject
  :args ((k :jstring))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/webkit/CookieSyncManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/webkit/CookieSyncManager.java")
(defjava-field "Landroid/webkit/CookieSyncManager;" "instance" "Landroid/webkit/CookieSyncManager;" :type
  :jobject :access
  (:private :static :final))
(defjava "Landroid/webkit/CookieSyncManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/CookieSyncManager;" "createInstance"
  "(Landroid/content/Context;)Landroid/webkit/CookieSyncManager;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/webkit/CookieSyncManager;" "instance" "Landroid/webkit/CookieSyncManager;"))))
(defjava "Landroid/webkit/CookieSyncManager;" "getInstance" "()Landroid/webkit/CookieSyncManager;" :ret
  :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/webkit/CookieSyncManager;" "instance" "Landroid/webkit/CookieSyncManager;"))))
(defjava "Landroid/webkit/CookieSyncManager;" "sync" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/CookieSyncManager;" "startSync" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/CookieSyncManager;" "stopSync" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/CookieSyncManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/CookieSyncManager;" "instance" "Landroid/webkit/CookieSyncManager;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/CookieSyncManager;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/CookieSyncManager;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/webkit/DownloadListener;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/webkit/DownloadListener.java")
(defjava "Landroid/webkit/DownloadListener;" "onDownloadStart"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;J)V"
  :ret :void
  :args ((url :jstring)
          (user-agent :jstring)
          (content-disposition :jstring)
          (mimetype :jstring)
          (content-length :jlong))
  :access (:public :abstract))
(defjava-class "Landroid/webkit/GeolocationPermissions;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/GeolocationPermissions.java")
(defjava-field "Landroid/webkit/GeolocationPermissions;" "INSTANCE" "Landroid/webkit/GeolocationPermissions;"
  :type :jobject
  :access (:private :static :final))
(defjava "Landroid/webkit/GeolocationPermissions;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/GeolocationPermissions;" "getInstance" "()Landroid/webkit/GeolocationPermissions;"
  :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/webkit/GeolocationPermissions;" "INSTANCE"
        "Landroid/webkit/GeolocationPermissions;"))))
(defjava "Landroid/webkit/GeolocationPermissions;" "getOrigins" "(Landroid/webkit/ValueCallback;)V" :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez callback)
      (dex-invoke-interface callback "Landroid/webkit/ValueCallback;" "onReceiveValue" "(Ljava/lang/Object;)V"
        (let
          ((%new-1 (dex-new-instance "Ljava/util/HashSet;")))
          (dex-invoke-direct %new-1 "Ljava/util/HashSet;" "<init>" "()V")
          %new-1)))))
(defjava "Landroid/webkit/GeolocationPermissions;" "getAllowed"
  "(Ljava/lang/String;Landroid/webkit/ValueCallback;)V"
  :ret :void
  :args ((origin :jstring) (callback :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez callback)
      (dex-invoke-interface callback "Landroid/webkit/ValueCallback;" "onReceiveValue" "(Ljava/lang/Object;)V"
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 0)))))
(defjava "Landroid/webkit/GeolocationPermissions;" "clear" "(Ljava/lang/String;)V" :ret :void :args
  ((origin :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/GeolocationPermissions;" "allow" "(Ljava/lang/String;)V" :ret :void :args
  ((origin :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/GeolocationPermissions;" "clearAll" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/GeolocationPermissions;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/GeolocationPermissions;" "INSTANCE"
      "Landroid/webkit/GeolocationPermissions;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/GeolocationPermissions;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/GeolocationPermissions;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/webkit/GeolocationPermissions$Callback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/webkit/GeolocationPermissions.java"
  :outer "Landroid/webkit/GeolocationPermissions;")
(defjava "Landroid/webkit/GeolocationPermissions$Callback;" "invoke" "(Ljava/lang/String;ZZ)V" :ret :void :args
  ((origin :jstring) (allow :jboolean) (retain :jboolean))
  :access (:public :abstract))
(defjava-class "Landroid/webkit/HttpAuthHandler;" :super "Landroid/os/Handler;" :access
  (:public)
  :source "android/webkit/HttpAuthHandler.java")
(defjava "Landroid/webkit/HttpAuthHandler;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Landroid/os/Handler;" "<init>" "()V")))
(defjava "Landroid/webkit/HttpAuthHandler;" "useHttpAuthUsernamePassword" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/HttpAuthHandler;" "cancel" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/HttpAuthHandler;" "proceed" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void
  :args ((username :jstring) (password :jstring))
  :access (:public)
  (block method))
(defjava-class "Landroid/webkit/JavascriptInterface;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/annotation/Annotation;")
  :access (:public :abstract :interface :annotation)
  :source "android/webkit/JavascriptInterface.java")
(defjava-class "Landroid/webkit/JsResult;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/JsResult.java")
(defjava "Landroid/webkit/JsResult;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/JsResult;" "cancel" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method))
(defjava "Landroid/webkit/JsResult;" "confirm" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method))
(defjava-class "Landroid/webkit/MimeTypeMap;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/MimeTypeMap.java")
(defjava-field "Landroid/webkit/MimeTypeMap;" "INSTANCE" "Landroid/webkit/MimeTypeMap;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/webkit/MimeTypeMap;" "TYPES" "Ljava/util/Map;" :type :jobject :access
  (:private :static :final))
(defjava "Landroid/webkit/MimeTypeMap;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/MimeTypeMap;" "getSingleton" "()Landroid/webkit/MimeTypeMap;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/webkit/MimeTypeMap;" "INSTANCE" "Landroid/webkit/MimeTypeMap;"))))
(defjava "Landroid/webkit/MimeTypeMap;" "getFileExtensionFromUrl" "(Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (when (dex-if-eqz url) (return-from method (dex-const-string "")))
    (let
      ((q (dex-invoke-virtual url "Ljava/lang/String;" "indexOf" "(I)I" 63)))
      (when
        (dex-if-gez q)
        (setq url (dex-invoke-virtual url "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 q)))
      (let
        ((slash (dex-invoke-virtual url "Ljava/lang/String;" "lastIndexOf" "(I)I" 47)))
        (let
          ((dot (dex-invoke-virtual url "Ljava/lang/String;" "lastIndexOf" "(I)I" 46)))
          (return-from method
            (if
              (dex-if-gt dot slash)
              (dex-invoke-virtual url "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                (dex-add-int dot 1))
              (dex-const-string ""))))))))
(defjava "Landroid/webkit/MimeTypeMap;" "hasMimeType" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((mime-type :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-sget-object "Landroid/webkit/MimeTypeMap;" "TYPES" "Ljava/util/Map;")
        "Ljava/util/Map;"
        "containsValue"
        "(Ljava/lang/Object;)Z"
        mime-type))))
(defjava "Landroid/webkit/MimeTypeMap;" "getMimeTypeFromExtension" "(Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((extension :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez extension)
        (dex-check-cast "Ljava/lang/String;"
          (dex-invoke-interface
            (dex-sget-object "Landroid/webkit/MimeTypeMap;" "TYPES" "Ljava/util/Map;")
            "Ljava/util/Map;"
            "get"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            (dex-invoke-virtual extension "Ljava/lang/String;" "toLowerCase"
              "(Ljava/util/Locale;)Ljava/lang/String;"
              (dex-sget-object "Ljava/util/Locale;" "ROOT" "Ljava/util/Locale;"))))
        0))))
(defjava "Landroid/webkit/MimeTypeMap;" "hasExtension" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((extension :jstring))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-invoke-virtual this "Landroid/webkit/MimeTypeMap;" "getMimeTypeFromExtension"
            "(Ljava/lang/String;)Ljava/lang/String;"
            extension))))))
(defjava "Landroid/webkit/MimeTypeMap;" "getExtensionFromMimeType" "(Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((mime-type :jstring))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-interface (dex-invoke-interface (dex-sget-object "Landroid/webkit/MimeTypeMap;" "TYPES" "Ljava/util/Map;") "Ljava/util/Map;" "entrySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
        (e 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq e (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-check-cast "Ljava/lang/String;"
                    (dex-invoke-interface e "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;"))
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  mime-type))
              (return-from method
                (dex-check-cast "Ljava/lang/String;"
                  (dex-invoke-interface e "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;"))))))))
    (return-from method 0)))
(defjava "Landroid/webkit/MimeTypeMap;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/MimeTypeMap;" "INSTANCE" "Landroid/webkit/MimeTypeMap;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/MimeTypeMap;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/MimeTypeMap;" "<init>" "()V")
        %new-1))
    (dex-sput-object "Landroid/webkit/MimeTypeMap;" "TYPES" "Ljava/util/Map;"
      (dex-invoke-static "Ljava/util/Map;" "ofEntries" "([Ljava/util/Map$Entry;)Ljava/util/Map;"
        (let
          ((%varargs-2 (dex-new-array "[Ljava/util/Map$Entry;" 20)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "txt")
              (dex-const-string "text/plain")))
          (dex-aput-object %varargs-2 1
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "html")
              (dex-const-string "text/html")))
          (dex-aput-object %varargs-2 2
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "htm")
              (dex-const-string "text/html")))
          (dex-aput-object %varargs-2 3
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "css")
              (dex-const-string "text/css")))
          (dex-aput-object %varargs-2 4
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "js")
              (dex-const-string "text/javascript")))
          (dex-aput-object %varargs-2 5
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "json")
              (dex-const-string "application/json")))
          (dex-aput-object %varargs-2 6
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "xml")
              (dex-const-string "text/xml")))
          (dex-aput-object %varargs-2 7
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "csv")
              (dex-const-string "text/csv")))
          (dex-aput-object %varargs-2 8
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "md")
              (dex-const-string "text/markdown")))
          (dex-aput-object %varargs-2 9
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "png")
              (dex-const-string "image/png")))
          (dex-aput-object %varargs-2 10
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "jpg")
              (dex-const-string "image/jpeg")))
          (dex-aput-object %varargs-2 11
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "jpeg")
              (dex-const-string "image/jpeg")))
          (dex-aput-object %varargs-2 12
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "gif")
              (dex-const-string "image/gif")))
          (dex-aput-object %varargs-2 13
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "webp")
              (dex-const-string "image/webp")))
          (dex-aput-object %varargs-2 14
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "svg")
              (dex-const-string "image/svg+xml")))
          (dex-aput-object %varargs-2 15
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "pdf")
              (dex-const-string "application/pdf")))
          (dex-aput-object %varargs-2 16
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "zip")
              (dex-const-string "application/zip")))
          (dex-aput-object %varargs-2 17
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "mp3")
              (dex-const-string "audio/mpeg")))
          (dex-aput-object %varargs-2 18
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "mp4")
              (dex-const-string "video/mp4")))
          (dex-aput-object %varargs-2 19
            (dex-invoke-static "Ljava/util/Map;" "entry"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Map$Entry;"
              (dex-const-string "apk")
              (dex-const-string "application/vnd.android.package-archive")))
          %varargs-2)))))
(defjava-class "Landroid/webkit/PermissionRequest;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/webkit/PermissionRequest.java")
(defjava-field "Landroid/webkit/PermissionRequest;" "RESOURCE_VIDEO_CAPTURE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.webkit.resource.VIDEO_CAPTURE"))
(defjava-field "Landroid/webkit/PermissionRequest;" "RESOURCE_AUDIO_CAPTURE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.webkit.resource.AUDIO_CAPTURE"))
(defjava "Landroid/webkit/PermissionRequest;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/PermissionRequest;" "getOrigin" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/PermissionRequest;" "getResources" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/PermissionRequest;" "grant" "([Ljava/lang/String;)V" :ret :void :args
  ((resources :jarray))
  :access (:public :abstract))
(defjava "Landroid/webkit/PermissionRequest;" "deny" "()V" :ret :void :args () :access (:public :abstract))
(defjava-class "Landroid/webkit/RenderProcessGoneDetail;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/webkit/RenderProcessGoneDetail.java")
(defjava "Landroid/webkit/RenderProcessGoneDetail;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/RenderProcessGoneDetail;" "didCrash" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/RenderProcessGoneDetail;" "rendererPriorityAtExit" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/webkit/ServiceWorkerClient;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/ServiceWorkerClient.java")
(defjava "Landroid/webkit/ServiceWorkerClient;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/ServiceWorkerClient;" "shouldInterceptRequest"
  "(Landroid/webkit/WebResourceRequest;)Landroid/webkit/WebResourceResponse;"
  :ret :jobject
  :args ((request :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/webkit/ServiceWorkerController;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/webkit/ServiceWorkerController.java")
(defjava-field "Landroid/webkit/ServiceWorkerController;" "INSTANCE" "Landroid/webkit/ServiceWorkerController;"
  :type :jobject
  :access (:private :static :final))
(defjava "Landroid/webkit/ServiceWorkerController;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/ServiceWorkerController;" "getInstance" "()Landroid/webkit/ServiceWorkerController;"
  :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/webkit/ServiceWorkerController;" "INSTANCE"
        "Landroid/webkit/ServiceWorkerController;"))))
(defjava "Landroid/webkit/ServiceWorkerController;" "getServiceWorkerWebSettings"
  "()Landroid/webkit/ServiceWorkerWebSettings;"
  :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Landroid/webkit/ServiceWorkerController;" "setServiceWorkerClient"
  "(Landroid/webkit/ServiceWorkerClient;)V"
  :ret :void
  :args ((client :jobject))
  :access (:public :abstract))
(defjava "Landroid/webkit/ServiceWorkerController;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/ServiceWorkerController;" "INSTANCE"
      "Landroid/webkit/ServiceWorkerController;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/ServiceWorkerController$1;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/ServiceWorkerController$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/webkit/ServiceWorkerController$1;" :super "Landroid/webkit/ServiceWorkerController;"
  :source "android/webkit/ServiceWorkerController.java")
(defjava-field "Landroid/webkit/ServiceWorkerController$1;" "settings"
  "Landroid/webkit/ServiceWorkerWebSettings;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/webkit/ServiceWorkerController$1;" "client" "Landroid/webkit/ServiceWorkerClient;"
  :type :jobject
  :access (:private))
(defjava "Landroid/webkit/ServiceWorkerController$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/webkit/ServiceWorkerController;" "<init>" "()V")
    (dex-iput-object this "Landroid/webkit/ServiceWorkerController$1;" "settings"
      "Landroid/webkit/ServiceWorkerWebSettings;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/ServiceWorkerWebSettings$Values;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/ServiceWorkerWebSettings$Values;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/webkit/ServiceWorkerController$1;" "getServiceWorkerWebSettings"
  "()Landroid/webkit/ServiceWorkerWebSettings;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/ServiceWorkerController$1;" "settings"
        "Landroid/webkit/ServiceWorkerWebSettings;"))))
(defjava "Landroid/webkit/ServiceWorkerController$1;" "setServiceWorkerClient"
  "(Landroid/webkit/ServiceWorkerClient;)V"
  :ret :void
  :args ((client :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/webkit/ServiceWorkerController$1;" "client"
      "Landroid/webkit/ServiceWorkerClient;"
      client)))
(defjava-class "Landroid/webkit/ServiceWorkerWebSettings;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/webkit/ServiceWorkerWebSettings.java")
(defjava "Landroid/webkit/ServiceWorkerWebSettings;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/ServiceWorkerWebSettings;" "setCacheMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public :abstract))
(defjava "Landroid/webkit/ServiceWorkerWebSettings;" "getCacheMode" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/ServiceWorkerWebSettings;" "setAllowContentAccess" "(Z)V" :ret :void :args
  ((allow :jboolean))
  :access (:public :abstract))
(defjava "Landroid/webkit/ServiceWorkerWebSettings;" "getAllowContentAccess" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/ServiceWorkerWebSettings;" "setAllowFileAccess" "(Z)V" :ret :void :args
  ((allow :jboolean))
  :access (:public :abstract))
(defjava "Landroid/webkit/ServiceWorkerWebSettings;" "getAllowFileAccess" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/ServiceWorkerWebSettings;" "setBlockNetworkLoads" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public :abstract))
(defjava "Landroid/webkit/ServiceWorkerWebSettings;" "getBlockNetworkLoads" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/webkit/ServiceWorkerWebSettings$Values;" :super
  "Landroid/webkit/ServiceWorkerWebSettings;"
  :access (:static :final)
  :source "android/webkit/ServiceWorkerWebSettings.java"
  :outer "Landroid/webkit/ServiceWorkerWebSettings;")
(defjava-field "Landroid/webkit/ServiceWorkerWebSettings$Values;" "cacheMode" "I" :type :jint :access
  (:private))
(defjava-field "Landroid/webkit/ServiceWorkerWebSettings$Values;" "content" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/webkit/ServiceWorkerWebSettings$Values;" "file" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/webkit/ServiceWorkerWebSettings$Values;" "block" "Z" :type :jboolean :access
  (:private))
(defjava "Landroid/webkit/ServiceWorkerWebSettings$Values;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/webkit/ServiceWorkerWebSettings;" "<init>" "()V")
    (dex-iput this "Landroid/webkit/ServiceWorkerWebSettings$Values;" "cacheMode" "I"
      (dex-sget "Landroid/webkit/WebSettings;" "LOAD_DEFAULT" "I"))
    (dex-iput-boolean this "Landroid/webkit/ServiceWorkerWebSettings$Values;" "content" "Z" 1)))
(defjava "Landroid/webkit/ServiceWorkerWebSettings$Values;" "setCacheMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/webkit/ServiceWorkerWebSettings$Values;" "cacheMode" "I" mode)))
(defjava "Landroid/webkit/ServiceWorkerWebSettings$Values;" "getCacheMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/webkit/ServiceWorkerWebSettings$Values;" "cacheMode" "I"))))
(defjava "Landroid/webkit/ServiceWorkerWebSettings$Values;" "setAllowContentAccess" "(Z)V" :ret :void :args
  ((allow :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/webkit/ServiceWorkerWebSettings$Values;" "content" "Z" allow)))
(defjava "Landroid/webkit/ServiceWorkerWebSettings$Values;" "getAllowContentAccess" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/webkit/ServiceWorkerWebSettings$Values;" "content" "Z"))))
(defjava "Landroid/webkit/ServiceWorkerWebSettings$Values;" "setAllowFileAccess" "(Z)V" :ret :void :args
  ((allow :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/webkit/ServiceWorkerWebSettings$Values;" "file" "Z" allow)))
(defjava "Landroid/webkit/ServiceWorkerWebSettings$Values;" "getAllowFileAccess" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/webkit/ServiceWorkerWebSettings$Values;" "file" "Z"))))
(defjava "Landroid/webkit/ServiceWorkerWebSettings$Values;" "setBlockNetworkLoads" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/webkit/ServiceWorkerWebSettings$Values;" "block" "Z" flag)))
(defjava "Landroid/webkit/ServiceWorkerWebSettings$Values;" "getBlockNetworkLoads" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/webkit/ServiceWorkerWebSettings$Values;" "block" "Z"))))
(defjava-class "Landroid/webkit/SslErrorHandler;" :super "Landroid/os/Handler;" :access
  (:public)
  :source "android/webkit/SslErrorHandler.java")
(defjava "Landroid/webkit/SslErrorHandler;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/os/Handler;" "<init>" "()V")))
(defjava "Landroid/webkit/SslErrorHandler;" "proceed" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/SslErrorHandler;" "cancel" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/webkit/URLUtil;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/webkit/URLUtil.java")
(defjava "Landroid/webkit/URLUtil;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/URLUtil;" "starts" "(Ljava/lang/String;Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring) (prefix :jstring))
  :access (:private :static)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (dex-if-nez url)
            (dex-if-ge
              (dex-invoke-virtual url "Ljava/lang/String;" "length" "()I")
              (dex-invoke-virtual prefix "Ljava/lang/String;" "length" "()I")))
          (dex-if-nez
            (dex-invoke-virtual url "Ljava/lang/String;" "regionMatches" "(ZILjava/lang/String;II)Z" 1 0 prefix
              0
              (dex-invoke-virtual prefix "Ljava/lang/String;" "length" "()I"))))))))
(defjava "Landroid/webkit/URLUtil;" "isAssetUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-nez url)
          (dex-if-nez
            (dex-invoke-virtual url "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "file:///android_asset/"))))))))
(defjava "Landroid/webkit/URLUtil;" "isResourceUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-nez url)
          (dex-if-nez
            (dex-invoke-virtual url "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "file:///android_res/"))))))))
(defjava "Landroid/webkit/URLUtil;" "isCookielessProxyUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-nez url)
          (dex-if-nez
            (dex-invoke-virtual url "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "file:///cookieless_proxy/"))))))))
(defjava "Landroid/webkit/URLUtil;" "isFileUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (and
              (dex-if-nez url)
              (dex-if-nez
                (dex-invoke-virtual url "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                  (dex-const-string "file://"))))
            (not
              (dex-if-nez
                (dex-invoke-virtual url "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                  (dex-const-string "file:///android_asset/")))))
          (not
            (dex-if-nez
              (dex-invoke-virtual url "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                (dex-const-string "file:///cookieless_proxy/")))))))))
(defjava "Landroid/webkit/URLUtil;" "isAboutUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/webkit/URLUtil;" "starts" "(Ljava/lang/String;Ljava/lang/String;)Z" url
        (dex-const-string "about:")))))
(defjava "Landroid/webkit/URLUtil;" "isDataUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/webkit/URLUtil;" "starts" "(Ljava/lang/String;Ljava/lang/String;)Z" url
        (dex-const-string "data:")))))
(defjava "Landroid/webkit/URLUtil;" "isJavaScriptUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/webkit/URLUtil;" "starts" "(Ljava/lang/String;Ljava/lang/String;)Z" url
        (dex-const-string "javascript:")))))
(defjava "Landroid/webkit/URLUtil;" "isHttpUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (and
          (and (dex-if-nez url) (dex-if-gt (dex-invoke-virtual url "Ljava/lang/String;" "length" "()I") 6))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-invoke-virtual url "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 7)
              "Ljava/lang/String;"
              "equalsIgnoreCase"
              "(Ljava/lang/String;)Z"
              (dex-const-string "http://"))))))))
(defjava "Landroid/webkit/URLUtil;" "isHttpsUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (and
          (and (dex-if-nez url) (dex-if-gt (dex-invoke-virtual url "Ljava/lang/String;" "length" "()I") 7))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-invoke-virtual url "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 8)
              "Ljava/lang/String;"
              "equalsIgnoreCase"
              "(Ljava/lang/String;)Z"
              (dex-const-string "https://"))))))))
(defjava "Landroid/webkit/URLUtil;" "isNetworkUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (dex-if-nez url)
            (not (dex-if-nez (dex-invoke-virtual url "Ljava/lang/String;" "isEmpty" "()Z"))))
          (or
            (dex-if-nez
              (dex-invoke-static "Landroid/webkit/URLUtil;" "isHttpUrl" "(Ljava/lang/String;)Z" url))
            (dex-if-nez
              (dex-invoke-static "Landroid/webkit/URLUtil;" "isHttpsUrl" "(Ljava/lang/String;)Z" url))))))))
(defjava "Landroid/webkit/URLUtil;" "isContentUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/webkit/URLUtil;" "starts" "(Ljava/lang/String;Ljava/lang/String;)Z" url
        (dex-const-string "content:")))))
(defjava "Landroid/webkit/URLUtil;" "isValidUrl" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (dex-if-nez url)
            (not (dex-if-nez (dex-invoke-virtual url "Ljava/lang/String;" "isEmpty" "()Z"))))
          (or
            (or
              (or
                (or
                  (or
                    (or
                      (or
                        (dex-if-nez
                          (dex-invoke-static "Landroid/webkit/URLUtil;" "isAssetUrl" "(Ljava/lang/String;)Z"
                            url))
                        (dex-if-nez
                          (dex-invoke-static "Landroid/webkit/URLUtil;" "isResourceUrl" "(Ljava/lang/String;)Z"
                            url)))
                      (dex-if-nez
                        (dex-invoke-static "Landroid/webkit/URLUtil;" "isFileUrl" "(Ljava/lang/String;)Z" url)))
                    (dex-if-nez
                      (dex-invoke-static "Landroid/webkit/URLUtil;" "isAboutUrl" "(Ljava/lang/String;)Z" url)))
                  (dex-if-nez
                    (dex-invoke-static "Landroid/webkit/URLUtil;" "isHttpUrl" "(Ljava/lang/String;)Z" url)))
                (dex-if-nez
                  (dex-invoke-static "Landroid/webkit/URLUtil;" "isHttpsUrl" "(Ljava/lang/String;)Z" url)))
              (dex-if-nez
                (dex-invoke-static "Landroid/webkit/URLUtil;" "isJavaScriptUrl" "(Ljava/lang/String;)Z" url)))
            (dex-if-nez
              (dex-invoke-static "Landroid/webkit/URLUtil;" "isContentUrl" "(Ljava/lang/String;)Z" url))))))))
(defjava "Landroid/webkit/URLUtil;" "stripAnchor" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((url :jstring))
  :access (:public :static)
  (block method
    (let
      ((anchor (dex-invoke-virtual url "Ljava/lang/String;" "indexOf" "(I)I" 35)))
      (return-from method
        (if
          (dex-if-ne anchor -1)
          (dex-invoke-virtual url "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 anchor)
          url)))))
(defjava "Landroid/webkit/URLUtil;" "guessUrl" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((in-url :jstring))
  :access (:public :static)
  (block method
    (let
      ((url (dex-invoke-virtual in-url "Ljava/lang/String;" "trim" "()Ljava/lang/String;")))
      (when
        (or
          (or
            (or
              (or
                (dex-if-nez (dex-invoke-virtual url "Ljava/lang/String;" "isEmpty" "()Z"))
                (dex-if-nez
                  (dex-invoke-virtual url "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                    (dex-const-string "about:"))))
              (dex-if-nez
                (dex-invoke-virtual url "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                  (dex-const-string "data:"))))
            (dex-if-nez
              (dex-invoke-virtual url "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                (dex-const-string "file:"))))
          (dex-if-nez
            (dex-invoke-virtual url "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "javascript:"))))
        (return-from method url))
      (when
        (dex-if-nez
          (dex-invoke-virtual url "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z"
            (dex-const-string ".")))
        (setq url
          (dex-invoke-virtual url "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0
            (dex-sub-int (dex-invoke-virtual url "Ljava/lang/String;" "length" "()I") 1))))
      (dex-try
        (let
          ((u (let ((%new-1 (dex-new-instance "Ljava/net/URI;"))) (dex-invoke-direct %new-1 "Ljava/net/URI;" "<init>" "(Ljava/lang/String;)V" url) %new-1)))
          (when
            (dex-if-eqz (dex-invoke-virtual u "Ljava/net/URI;" "getScheme" "()Ljava/lang/String;"))
            (setq url
              (let
                ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "http://"))
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  url)
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
        (:catch
          ("Ljava/net/URISyntaxException;")
          e
          (setq url
            (let
              ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "http://"))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                url)
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
      (return-from method url))))
(defjava "Landroid/webkit/URLUtil;" "guessFileName"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((url :jstring) (content-disposition :jstring) (mime-type :jstring))
  :access (:public :static)
  (block method
    (let
      ((name 0))
      (when
        (dex-if-nez content-disposition)
        (let
          ((m (dex-invoke-virtual (dex-invoke-static "Ljava/util/regex/Pattern;" "compile" "(Ljava/lang/String;I)Ljava/util/regex/Pattern;" (dex-const-string "attachment;\\s*filename\\s*=\\s*(\"?)([^\"]*)\\1\\s*$") (dex-sget "Ljava/util/regex/Pattern;" "CASE_INSENSITIVE" "I")) "Ljava/util/regex/Pattern;" "matcher" "(Ljava/lang/CharSequence;)Ljava/util/regex/Matcher;" content-disposition)))
          (when
            (dex-if-nez (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "find" "()Z"))
            (setq name (dex-invoke-virtual m "Ljava/util/regex/Matcher;" "group" "(I)Ljava/lang/String;" 2)))
          (when
            (dex-if-nez name)
            (setq name
              (dex-invoke-virtual name "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                (dex-add-int (dex-invoke-virtual name "Ljava/lang/String;" "lastIndexOf" "(I)I" 47) 1))))))
      (when
        (dex-if-eqz name)
        (let
          ((decoded (dex-invoke-static "Landroid/net/Uri;" "decode" "(Ljava/lang/String;)Ljava/lang/String;" url)))
          (when
            (dex-if-nez decoded)
            (let
              ((q (dex-invoke-virtual decoded "Ljava/lang/String;" "indexOf" "(I)I" 63)))
              (when
                (dex-if-gtz q)
                (setq decoded
                  (dex-invoke-virtual decoded "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 q)))
              (when
                (not
                  (dex-if-nez
                    (dex-invoke-virtual decoded "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z"
                      (dex-const-string "/"))))
                (let
                  ((slash (dex-add-int (dex-invoke-virtual decoded "Ljava/lang/String;" "lastIndexOf" "(I)I" 47) 1)))
                  (when
                    (dex-if-gtz slash)
                    (setq name
                      (dex-invoke-virtual decoded "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                        slash)))))))))
      (when
        (or (dex-if-eqz name) (dex-if-nez (dex-invoke-virtual name "Ljava/lang/String;" "isEmpty" "()Z")))
        (setq name (dex-const-string "downloadfile")))
      (when
        (dex-if-ltz (dex-invoke-virtual name "Ljava/lang/String;" "indexOf" "(I)I" 46))
        (let
          ((ext (if (dex-if-nez mime-type) (dex-invoke-virtual (dex-invoke-static "Landroid/webkit/MimeTypeMap;" "getSingleton" "()Landroid/webkit/MimeTypeMap;") "Landroid/webkit/MimeTypeMap;" "getExtensionFromMimeType" "(Ljava/lang/String;)Ljava/lang/String;" mime-type) 0)))
          (setq name
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                name)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (if
                  (dex-if-nez ext)
                  (let
                    ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "."))
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      ext)
                    (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;"))
                  (if
                    (and
                      (dex-if-nez mime-type)
                      (dex-if-nez
                        (dex-invoke-virtual
                          (dex-invoke-virtual mime-type "Ljava/lang/String;" "toLowerCase"
                            "()Ljava/lang/String;")
                          "Ljava/lang/String;"
                          "startsWith"
                          "(Ljava/lang/String;)Z"
                          (dex-const-string "text/"))))
                    (if
                      (dex-if-nez
                        (dex-invoke-virtual mime-type "Ljava/lang/String;" "equalsIgnoreCase"
                          "(Ljava/lang/String;)Z"
                          (dex-const-string "text/html")))
                      (dex-const-string ".html")
                      (dex-const-string ".txt"))
                    (dex-const-string ".bin"))))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
      (return-from method name))))
(defjava-class "Landroid/webkit/ValueCallback;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/webkit/ValueCallback.java")
(defjava "Landroid/webkit/ValueCallback;" "onReceiveValue" "(Ljava/lang/Object;)V" :ret :void :args
  ((value :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/webkit/WebBackForwardList;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;" "Ljava/io/Serializable;")
  :access (:public)
  :source "android/webkit/WebBackForwardList.java")
(defjava-field "Landroid/webkit/WebBackForwardList;" "items" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/webkit/WebBackForwardList;" "current" "I" :type :jint :access (:private :final))
(defjava "Landroid/webkit/WebBackForwardList;" "<init>" "(Ljava/util/List;I)V" :ret :void :args
  ((items :jobject) (current :jint))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/webkit/WebBackForwardList;" "items" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" items)
        %new-1))
    (dex-iput this "Landroid/webkit/WebBackForwardList;" "current" "I" current)))
(defjava "Landroid/webkit/WebBackForwardList;" "getCurrentItem" "()Landroid/webkit/WebHistoryItem;" :ret
  :jobject :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (if
        (and
          (dex-if-gez (dex-iget this "Landroid/webkit/WebBackForwardList;" "current" "I"))
          (dex-if-lt
            (dex-iget this "Landroid/webkit/WebBackForwardList;" "current" "I")
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/webkit/WebBackForwardList;" "items" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "size"
              "()I")))
        (dex-check-cast "Landroid/webkit/WebHistoryItem;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/webkit/WebBackForwardList;" "items" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "get"
            "(I)Ljava/lang/Object;"
            (dex-iget this "Landroid/webkit/WebBackForwardList;" "current" "I")))
        0))))
(defjava "Landroid/webkit/WebBackForwardList;" "getCurrentIndex" "()I" :ret :jint :args
  ()
  :access (:public :synchronized)
  (block method (return-from method (dex-iget this "Landroid/webkit/WebBackForwardList;" "current" "I"))))
(defjava "Landroid/webkit/WebBackForwardList;" "getItemAtIndex" "(I)Landroid/webkit/WebHistoryItem;" :ret
  :jobject :args
  ((index :jint))
  :access (:public :synchronized)
  (block method
    (return-from method
      (if
        (and
          (dex-if-gez index)
          (dex-if-lt index
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/webkit/WebBackForwardList;" "items" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "size"
              "()I")))
        (dex-check-cast "Landroid/webkit/WebHistoryItem;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/webkit/WebBackForwardList;" "items" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "get"
            "(I)Ljava/lang/Object;"
            index))
        0))))
(defjava "Landroid/webkit/WebBackForwardList;" "getSize" "()I" :ret :jint :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/webkit/WebBackForwardList;" "items" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/webkit/WebBackForwardList;" "clone" "()Landroid/webkit/WebBackForwardList;" :ret :jobject
  :args ()
  :access (:protected :synchronized)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/WebBackForwardList;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/WebBackForwardList;" "<init>" "(Ljava/util/List;I)V"
          (dex-iget-object this "Landroid/webkit/WebBackForwardList;" "items" "Ljava/util/ArrayList;")
          (dex-iget this "Landroid/webkit/WebBackForwardList;" "current" "I"))
        %new-1))))
(defjava-class "Landroid/webkit/WebChromeClient;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/WebChromeClient.java")
(defjava "Landroid/webkit/WebChromeClient;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/WebChromeClient;" "onProgressChanged" "(Landroid/webkit/WebView;I)V" :ret :void :args
  ((view :jobject) (new-progress :jint))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebChromeClient;" "onReceivedTitle" "(Landroid/webkit/WebView;Ljava/lang/String;)V"
  :ret :void
  :args ((view :jobject) (title :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebChromeClient;" "onReceivedIcon"
  "(Landroid/webkit/WebView;Landroid/graphics/Bitmap;)V"
  :ret :void
  :args ((view :jobject) (icon :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebChromeClient;" "onShowCustomView"
  "(Landroid/view/View;Landroid/webkit/WebChromeClient$CustomViewCallback;)V"
  :ret :void
  :args ((view :jobject) (callback :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebChromeClient;" "onHideCustomView" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebChromeClient;" "onCreateWindow"
  "(Landroid/webkit/WebView;ZZLandroid/os/Message;)Z"
  :ret :jboolean
  :args ((view :jobject) (is-dialog :jboolean) (is-user-gesture :jboolean) (result-msg :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebChromeClient;" "onCloseWindow" "(Landroid/webkit/WebView;)V" :ret :void :args
  ((window :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebChromeClient;" "onJsAlert"
  "(Landroid/webkit/WebView;Ljava/lang/String;Ljava/lang/String;Landroid/webkit/JsResult;)Z"
  :ret :jboolean
  :args ((view :jobject) (url :jstring) (message :jstring) (result :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebChromeClient;" "onJsConfirm"
  "(Landroid/webkit/WebView;Ljava/lang/String;Ljava/lang/String;Landroid/webkit/JsResult;)Z"
  :ret :jboolean
  :args ((view :jobject) (url :jstring) (message :jstring) (result :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebChromeClient;" "onPermissionRequest" "(Landroid/webkit/PermissionRequest;)V" :ret
  :void :args
  ((request :jobject))
  :access (:public)
  (block method (dex-invoke-virtual request "Landroid/webkit/PermissionRequest;" "deny" "()V")))
(defjava "Landroid/webkit/WebChromeClient;" "onPermissionRequestCanceled"
  "(Landroid/webkit/PermissionRequest;)V"
  :ret :void
  :args ((request :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebChromeClient;" "onConsoleMessage" "(Landroid/webkit/ConsoleMessage;)Z" :ret
  :jboolean :args
  ((console-message :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebChromeClient;" "getDefaultVideoPoster" "()Landroid/graphics/Bitmap;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebChromeClient;" "getVideoLoadingProgressView" "()Landroid/view/View;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebChromeClient;" "onShowFileChooser"
  "(Landroid/webkit/WebView;Landroid/webkit/ValueCallback;Landroid/webkit/WebChromeClient$FileChooserParams;)Z"
  :ret :jboolean
  :args ((web-view :jobject) (file-path-callback :jobject) (file-chooser-params :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebChromeClient;" "onReceivedTouchIconUrl"
  "(Landroid/webkit/WebView;Ljava/lang/String;Z)V"
  :ret :void
  :args ((view :jobject) (url :jstring) (precomposed :jboolean))
  :access (:public)
  (block method))
(defjava-class "Landroid/webkit/WebChromeClient$CustomViewCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/webkit/WebChromeClient.java"
  :outer "Landroid/webkit/WebChromeClient;")
(defjava "Landroid/webkit/WebChromeClient$CustomViewCallback;" "onCustomViewHidden" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/webkit/WebChromeClient$FileChooserParams;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/webkit/WebChromeClient.java"
  :outer "Landroid/webkit/WebChromeClient;")
(defjava-field "Landroid/webkit/WebChromeClient$FileChooserParams;" "MODE_OPEN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/webkit/WebChromeClient$FileChooserParams;" "MODE_OPEN_MULTIPLE" "I" :type :jint
  :access (:public :static :final)
  :value 1)
(defjava-field "Landroid/webkit/WebChromeClient$FileChooserParams;" "MODE_SAVE" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava "Landroid/webkit/WebChromeClient$FileChooserParams;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/WebChromeClient$FileChooserParams;" "getMode" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebChromeClient$FileChooserParams;" "getAcceptTypes" "()[Ljava/lang/String;" :ret
  :jarray :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebChromeClient$FileChooserParams;" "isCaptureEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebChromeClient$FileChooserParams;" "getTitle" "()Ljava/lang/CharSequence;" :ret
  :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebChromeClient$FileChooserParams;" "getFilenameHint" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebChromeClient$FileChooserParams;" "createIntent" "()Landroid/content/Intent;" :ret
  :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebChromeClient$FileChooserParams;" "parseResult"
  "(ILandroid/content/Intent;)[Landroid/net/Uri;"
  :ret :jarray
  :args ((result-code :jint) (data :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava-class "Landroid/webkit/WebHistoryItem;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public)
  :source "android/webkit/WebHistoryItem.java")
(defjava-field "Landroid/webkit/WebHistoryItem;" "url" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/webkit/WebHistoryItem;" "originalUrl" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/webkit/WebHistoryItem;" "title" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/webkit/WebHistoryItem;" "<init>" "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((url :jstring) (original-url :jstring) (title :jstring))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/webkit/WebHistoryItem;" "url" "Ljava/lang/String;" url)
    (dex-iput-object this "Landroid/webkit/WebHistoryItem;" "originalUrl" "Ljava/lang/String;" original-url)
    (dex-iput-object this "Landroid/webkit/WebHistoryItem;" "title" "Ljava/lang/String;" title)))
(defjava "Landroid/webkit/WebHistoryItem;" "getId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/System;" "identityHashCode" "(Ljava/lang/Object;)I" this))))
(defjava "Landroid/webkit/WebHistoryItem;" "getUrl" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/webkit/WebHistoryItem;" "url" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/WebHistoryItem;" "getOriginalUrl" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebHistoryItem;" "originalUrl" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/WebHistoryItem;" "getTitle" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/webkit/WebHistoryItem;" "title" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/WebHistoryItem;" "getFavicon" "()Landroid/graphics/Bitmap;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebHistoryItem;" "clone" "()Landroid/webkit/WebHistoryItem;" :ret :jobject :args
  ()
  :access (:protected)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/WebHistoryItem;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/WebHistoryItem;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V"
          (dex-iget-object this "Landroid/webkit/WebHistoryItem;" "url" "Ljava/lang/String;")
          (dex-iget-object this "Landroid/webkit/WebHistoryItem;" "originalUrl" "Ljava/lang/String;")
          (dex-iget-object this "Landroid/webkit/WebHistoryItem;" "title" "Ljava/lang/String;"))
        %new-1))))
(defjava-class "Landroid/webkit/WebMessage;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/WebMessage.java")
(defjava-field "Landroid/webkit/WebMessage;" "data" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/webkit/WebMessage;" "ports" "[Landroid/webkit/WebMessagePort;" :type :jarray :access
  (:private :final))
(defjava "Landroid/webkit/WebMessage;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((data :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/webkit/WebMessage;" "<init>"
      "(Ljava/lang/String;[Landroid/webkit/WebMessagePort;)V"
      data
      0)))
(defjava "Landroid/webkit/WebMessage;" "<init>" "(Ljava/lang/String;[Landroid/webkit/WebMessagePort;)V" :ret
  :void :args
  ((data :jstring) (ports :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/webkit/WebMessage;" "data" "Ljava/lang/String;" data)
    (dex-iput-object this "Landroid/webkit/WebMessage;" "ports" "[Landroid/webkit/WebMessagePort;" ports)))
(defjava "Landroid/webkit/WebMessage;" "getData" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/webkit/WebMessage;" "data" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/WebMessage;" "getPorts" "()[Landroid/webkit/WebMessagePort;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebMessage;" "ports" "[Landroid/webkit/WebMessagePort;"))))
(defjava-class "Landroid/webkit/WebMessagePort;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/webkit/WebMessagePort.java")
(defjava "Landroid/webkit/WebMessagePort;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/WebMessagePort;" "postMessage" "(Landroid/webkit/WebMessage;)V" :ret :void :args
  ((message :jobject))
  :access (:public :abstract))
(defjava "Landroid/webkit/WebMessagePort;" "close" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Landroid/webkit/WebMessagePort;" "setWebMessageCallback"
  "(Landroid/webkit/WebMessagePort$WebMessageCallback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public :abstract))
(defjava "Landroid/webkit/WebMessagePort;" "setWebMessageCallback"
  "(Landroid/webkit/WebMessagePort$WebMessageCallback;Landroid/os/Handler;)V"
  :ret :void
  :args ((callback :jobject) (handler :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/webkit/WebMessagePort$WebMessageCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/webkit/WebMessagePort.java"
  :outer "Landroid/webkit/WebMessagePort;")
(defjava "Landroid/webkit/WebMessagePort$WebMessageCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/WebMessagePort$WebMessageCallback;" "onMessage"
  "(Landroid/webkit/WebMessagePort;Landroid/webkit/WebMessage;)V"
  :ret :void
  :args ((port :jobject) (message :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/webkit/WebResourceError;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/webkit/WebResourceError.java")
(defjava "Landroid/webkit/WebResourceError;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/WebResourceError;" "getErrorCode" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebResourceError;" "getDescription" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/webkit/WebResourceRequest;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/webkit/WebResourceRequest.java")
(defjava "Landroid/webkit/WebResourceRequest;" "getUrl" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebResourceRequest;" "isForMainFrame" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebResourceRequest;" "isRedirect" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebResourceRequest;" "hasGesture" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebResourceRequest;" "getMethod" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebResourceRequest;" "getRequestHeaders" "()Ljava/util/Map;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/webkit/WebResourceResponse;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/WebResourceResponse.java")
(defjava-field "Landroid/webkit/WebResourceResponse;" "mimeType" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/webkit/WebResourceResponse;" "encoding" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/webkit/WebResourceResponse;" "reason" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/webkit/WebResourceResponse;" "status" "I" :type :jint :access (:private))
(defjava-field "Landroid/webkit/WebResourceResponse;" "headers" "Ljava/util/Map;" :type :jobject :access
  (:private))
(defjava-field "Landroid/webkit/WebResourceResponse;" "data" "Ljava/io/InputStream;" :type :jobject :access
  (:private))
(defjava "Landroid/webkit/WebResourceResponse;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/io/InputStream;)V"
  :ret :void
  :args ((mime-type :jstring) (encoding :jstring) (data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/webkit/WebResourceResponse;" "status" "I" 200)
    (dex-iput-object this "Landroid/webkit/WebResourceResponse;" "mimeType" "Ljava/lang/String;" mime-type)
    (dex-iput-object this "Landroid/webkit/WebResourceResponse;" "encoding" "Ljava/lang/String;" encoding)
    (dex-iput-object this "Landroid/webkit/WebResourceResponse;" "data" "Ljava/io/InputStream;" data)))
(defjava "Landroid/webkit/WebResourceResponse;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;ILjava/lang/String;Ljava/util/Map;Ljava/io/InputStream;)V"
  :ret :void
  :args ((mime-type :jstring)
          (encoding :jstring)
          (status-code :jint)
          (reason-phrase :jstring)
          (response-headers :jobject)
          (data :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/webkit/WebResourceResponse;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/io/InputStream;)V"
      mime-type
      encoding
      data)
    (dex-iput this "Landroid/webkit/WebResourceResponse;" "status" "I" status-code)
    (dex-iput-object this "Landroid/webkit/WebResourceResponse;" "reason" "Ljava/lang/String;" reason-phrase)
    (dex-iput-object this "Landroid/webkit/WebResourceResponse;" "headers" "Ljava/util/Map;" response-headers)))
(defjava "Landroid/webkit/WebResourceResponse;" "setMimeType" "(Ljava/lang/String;)V" :ret :void :args
  ((mime-type :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/webkit/WebResourceResponse;" "mimeType" "Ljava/lang/String;" mime-type)))
(defjava "Landroid/webkit/WebResourceResponse;" "getMimeType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebResourceResponse;" "mimeType" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/WebResourceResponse;" "setEncoding" "(Ljava/lang/String;)V" :ret :void :args
  ((encoding :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/webkit/WebResourceResponse;" "encoding" "Ljava/lang/String;" encoding)))
(defjava "Landroid/webkit/WebResourceResponse;" "getEncoding" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebResourceResponse;" "encoding" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/WebResourceResponse;" "setStatusCodeAndReasonPhrase" "(ILjava/lang/String;)V" :ret
  :void :args
  ((status-code :jint) (reason-phrase :jstring))
  :access (:public)
  (block method
    (dex-iput this "Landroid/webkit/WebResourceResponse;" "status" "I" status-code)
    (dex-iput-object this "Landroid/webkit/WebResourceResponse;" "reason" "Ljava/lang/String;" reason-phrase)))
(defjava "Landroid/webkit/WebResourceResponse;" "getStatusCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/webkit/WebResourceResponse;" "status" "I"))))
(defjava "Landroid/webkit/WebResourceResponse;" "getReasonPhrase" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebResourceResponse;" "reason" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/WebResourceResponse;" "setResponseHeaders" "(Ljava/util/Map;)V" :ret :void :args
  ((headers :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/webkit/WebResourceResponse;" "headers" "Ljava/util/Map;" headers)))
(defjava "Landroid/webkit/WebResourceResponse;" "getResponseHeaders" "()Ljava/util/Map;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebResourceResponse;" "headers" "Ljava/util/Map;"))))
(defjava "Landroid/webkit/WebResourceResponse;" "setData" "(Ljava/io/InputStream;)V" :ret :void :args
  ((data :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/webkit/WebResourceResponse;" "data" "Ljava/io/InputStream;" data)))
(defjava "Landroid/webkit/WebResourceResponse;" "getData" "()Ljava/io/InputStream;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebResourceResponse;" "data" "Ljava/io/InputStream;"))))
(defjava-class "Landroid/webkit/WebSettings;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/webkit/WebSettings.java")
(defjava-field "Landroid/webkit/WebSettings;" "LOAD_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/webkit/WebSettings;" "LOAD_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/webkit/WebSettings;" "LOAD_CACHE_ELSE_NETWORK" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/webkit/WebSettings;" "LOAD_NO_CACHE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/webkit/WebSettings;" "LOAD_CACHE_ONLY" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/webkit/WebSettings;" "MIXED_CONTENT_ALWAYS_ALLOW" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/webkit/WebSettings;" "MIXED_CONTENT_NEVER_ALLOW" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/webkit/WebSettings;" "MIXED_CONTENT_COMPATIBILITY_MODE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava "Landroid/webkit/WebSettings;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/WebSettings;" "getDefaultUserAgent" "(Landroid/content/Context;)Ljava/lang/String;"
  :ret :jstring
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-const-string
        "Mozilla/5.0 (Linux; Android 16; ScarletNX) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Mobile Safari/537.36"))))
(defjava "Landroid/webkit/WebSettings;" "setJavaScriptEnabled" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "getJavaScriptEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "setDomStorageEnabled" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "getDomStorageEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "setUserAgentString" "(Ljava/lang/String;)V" :ret :void :args
  ((ua :jstring))
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "getUserAgentString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "setCacheMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "getCacheMode" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "setTextZoom" "(I)V" :ret :void :args
  ((text-zoom :jint))
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "getTextZoom" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "setMixedContentMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "getMixedContentMode" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "setLayoutAlgorithm" "(Landroid/webkit/WebSettings$LayoutAlgorithm;)V"
  :ret :void
  :args ((l :jobject))
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "getLayoutAlgorithm" "()Landroid/webkit/WebSettings$LayoutAlgorithm;"
  :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "setPluginState" "(Landroid/webkit/WebSettings$PluginState;)V" :ret
  :void :args
  ((state :jobject))
  :access (:public :abstract))
(defjava "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V" :ret :void :args
  ((name :jstring) (flag :jboolean))
  :access (:abstract))
(defjava "Landroid/webkit/WebSettings;" "setValue" "(Ljava/lang/String;I)V" :ret :void :args
  ((name :jstring) (value :jint))
  :access (:abstract))
(defjava "Landroid/webkit/WebSettings;" "setSupportZoom" "(Z)V" :ret :void :args
  ((support :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "supportZoom")
      support)))
(defjava "Landroid/webkit/WebSettings;" "setBuiltInZoomControls" "(Z)V" :ret :void :args
  ((enabled :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "builtInZoom")
      enabled)))
(defjava "Landroid/webkit/WebSettings;" "setDisplayZoomControls" "(Z)V" :ret :void :args
  ((enabled :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "displayZoom")
      enabled)))
(defjava "Landroid/webkit/WebSettings;" "setAllowFileAccess" "(Z)V" :ret :void :args
  ((allow :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "fileAccess")
      allow)))
(defjava "Landroid/webkit/WebSettings;" "setAllowContentAccess" "(Z)V" :ret :void :args
  ((allow :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "contentAccess")
      allow)))
(defjava "Landroid/webkit/WebSettings;" "setLoadWithOverviewMode" "(Z)V" :ret :void :args
  ((overview :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "overview")
      overview)))
(defjava "Landroid/webkit/WebSettings;" "setUseWideViewPort" "(Z)V" :ret :void :args
  ((use :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "wideViewPort")
      use)))
(defjava "Landroid/webkit/WebSettings;" "setSupportMultipleWindows" "(Z)V" :ret :void :args
  ((support :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "multipleWindows")
      support)))
(defjava "Landroid/webkit/WebSettings;" "setLoadsImagesAutomatically" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "images")
      flag)))
(defjava "Landroid/webkit/WebSettings;" "setBlockNetworkImage" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "blockImages")
      flag)))
(defjava "Landroid/webkit/WebSettings;" "setBlockNetworkLoads" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "blockLoads")
      flag)))
(defjava "Landroid/webkit/WebSettings;" "setDatabaseEnabled" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "database")
      flag)))
(defjava "Landroid/webkit/WebSettings;" "setAppCacheEnabled" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "appCache")
      flag)))
(defjava "Landroid/webkit/WebSettings;" "setAppCachePath" "(Ljava/lang/String;)V" :ret :void :args
  ((path :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebSettings;" "setSavePassword" "(Z)V" :ret :void :args
  ((save :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebSettings;" "setSaveFormData" "(Z)V" :ret :void :args
  ((save :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebSettings;" "setGeolocationEnabled" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "geolocation")
      flag)))
(defjava "Landroid/webkit/WebSettings;" "setAllowFileAccessFromFileURLs" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "fileFromFile")
      flag)))
(defjava "Landroid/webkit/WebSettings;" "setAllowUniversalAccessFromFileURLs" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "universal")
      flag)))
(defjava "Landroid/webkit/WebSettings;" "setJavaScriptCanOpenWindowsAutomatically" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "jsWindows")
      flag)))
(defjava "Landroid/webkit/WebSettings;" "setMediaPlaybackRequiresUserGesture" "(Z)V" :ret :void :args
  ((require :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "mediaGesture")
      require)))
(defjava "Landroid/webkit/WebSettings;" "setNeedInitialFocus" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "initialFocus")
      flag)))
(defjava "Landroid/webkit/WebSettings;" "setDefaultTextEncodingName" "(Ljava/lang/String;)V" :ret :void :args
  ((encoding :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebSettings;" "setDefaultFontSize" "(I)V" :ret :void :args
  ((size :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setValue" "(Ljava/lang/String;I)V"
      (dex-const-string "fontSize")
      size)))
(defjava "Landroid/webkit/WebSettings;" "setMinimumFontSize" "(I)V" :ret :void :args
  ((size :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setValue" "(Ljava/lang/String;I)V"
      (dex-const-string "minFontSize")
      size)))
(defjava "Landroid/webkit/WebSettings;" "setRenderPriority" "(Landroid/webkit/WebSettings$RenderPriority;)V"
  :ret :void
  :args ((priority :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebSettings;" "setDefaultZoom" "(Landroid/webkit/WebSettings$ZoomDensity;)V" :ret
  :void :args
  ((zoom :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebSettings;" "setOffscreenPreRaster" "(Z)V" :ret :void :args
  ((enabled :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "preRaster")
      enabled)))
(defjava "Landroid/webkit/WebSettings;" "setSafeBrowsingEnabled" "(Z)V" :ret :void :args
  ((enabled :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "safeBrowsing")
      enabled)))
(defjava "Landroid/webkit/WebSettings;" "setForceDark" "(I)V" :ret :void :args
  ((force-dark :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setValue" "(Ljava/lang/String;I)V"
      (dex-const-string "forceDark")
      force-dark)))
(defjava "Landroid/webkit/WebSettings;" "setAlgorithmicDarkeningAllowed" "(Z)V" :ret :void :args
  ((allow :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebSettings;" "setFlag" "(Ljava/lang/String;Z)V"
      (dex-const-string "darkening")
      allow)))
(defjava-class "Landroid/webkit/WebSettings$LayoutAlgorithm;" :super "Ljava/lang/Enum;" :access
  (:public :static :final :enum)
  :source "android/webkit/WebSettings.java"
  :outer "Landroid/webkit/WebSettings;")
(defjava-field "Landroid/webkit/WebSettings$LayoutAlgorithm;" "NORMAL"
  "Landroid/webkit/WebSettings$LayoutAlgorithm;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$LayoutAlgorithm;" "SINGLE_COLUMN"
  "Landroid/webkit/WebSettings$LayoutAlgorithm;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$LayoutAlgorithm;" "NARROW_COLUMNS"
  "Landroid/webkit/WebSettings$LayoutAlgorithm;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$LayoutAlgorithm;" "TEXT_AUTOSIZING"
  "Landroid/webkit/WebSettings$LayoutAlgorithm;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$LayoutAlgorithm;" "$VALUES"
  "[Landroid/webkit/WebSettings$LayoutAlgorithm;"
  :type :jarray
  :access (:private :static :final :synthetic))
(defjava "Landroid/webkit/WebSettings$LayoutAlgorithm;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/webkit/WebSettings$LayoutAlgorithm;" "values"
  "()[Landroid/webkit/WebSettings$LayoutAlgorithm;"
  :ret :jarray
  :args ()
  :access (:public :static)
  (dex-check-cast "[Landroid/webkit/WebSettings$LayoutAlgorithm;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/webkit/WebSettings$LayoutAlgorithm;" "$VALUES"
        "[Landroid/webkit/WebSettings$LayoutAlgorithm;")
      "[Landroid/webkit/WebSettings$LayoutAlgorithm;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/webkit/WebSettings$LayoutAlgorithm;" "valueOf"
  "(Ljava/lang/String;)Landroid/webkit/WebSettings$LayoutAlgorithm;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/webkit/WebSettings$LayoutAlgorithm;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/webkit/WebSettings$LayoutAlgorithm;")
      name)))
(defjava "Landroid/webkit/WebSettings$LayoutAlgorithm;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/WebSettings$LayoutAlgorithm;" "NORMAL"
      "Landroid/webkit/WebSettings$LayoutAlgorithm;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/WebSettings$LayoutAlgorithm;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/WebSettings$LayoutAlgorithm;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "NORMAL")
          0)
        %new-1))
    (dex-sput-object "Landroid/webkit/WebSettings$LayoutAlgorithm;" "SINGLE_COLUMN"
      "Landroid/webkit/WebSettings$LayoutAlgorithm;"
      (let
        ((%new-2 (dex-new-instance "Landroid/webkit/WebSettings$LayoutAlgorithm;")))
        (dex-invoke-direct %new-2 "Landroid/webkit/WebSettings$LayoutAlgorithm;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "SINGLE_COLUMN")
          1)
        %new-2))
    (dex-sput-object "Landroid/webkit/WebSettings$LayoutAlgorithm;" "NARROW_COLUMNS"
      "Landroid/webkit/WebSettings$LayoutAlgorithm;"
      (let
        ((%new-3 (dex-new-instance "Landroid/webkit/WebSettings$LayoutAlgorithm;")))
        (dex-invoke-direct %new-3 "Landroid/webkit/WebSettings$LayoutAlgorithm;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "NARROW_COLUMNS")
          2)
        %new-3))
    (dex-sput-object "Landroid/webkit/WebSettings$LayoutAlgorithm;" "TEXT_AUTOSIZING"
      "Landroid/webkit/WebSettings$LayoutAlgorithm;"
      (let
        ((%new-4 (dex-new-instance "Landroid/webkit/WebSettings$LayoutAlgorithm;")))
        (dex-invoke-direct %new-4 "Landroid/webkit/WebSettings$LayoutAlgorithm;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "TEXT_AUTOSIZING")
          3)
        %new-4))
    (let
      ((%values (dex-new-array "[Landroid/webkit/WebSettings$LayoutAlgorithm;" 4)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/webkit/WebSettings$LayoutAlgorithm;" "NORMAL"
          "Landroid/webkit/WebSettings$LayoutAlgorithm;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/webkit/WebSettings$LayoutAlgorithm;" "SINGLE_COLUMN"
          "Landroid/webkit/WebSettings$LayoutAlgorithm;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/webkit/WebSettings$LayoutAlgorithm;" "NARROW_COLUMNS"
          "Landroid/webkit/WebSettings$LayoutAlgorithm;"))
      (dex-aput-object %values 3
        (dex-sget-object "Landroid/webkit/WebSettings$LayoutAlgorithm;" "TEXT_AUTOSIZING"
          "Landroid/webkit/WebSettings$LayoutAlgorithm;"))
      (dex-sput-object "Landroid/webkit/WebSettings$LayoutAlgorithm;" "$VALUES"
        "[Landroid/webkit/WebSettings$LayoutAlgorithm;"
        %values))))
(defjava-class "Landroid/webkit/WebSettings$PluginState;" :super "Ljava/lang/Enum;" :access
  (:public :static :final :enum)
  :source "android/webkit/WebSettings.java"
  :outer "Landroid/webkit/WebSettings;")
(defjava-field "Landroid/webkit/WebSettings$PluginState;" "ON" "Landroid/webkit/WebSettings$PluginState;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$PluginState;" "ON_DEMAND"
  "Landroid/webkit/WebSettings$PluginState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$PluginState;" "OFF" "Landroid/webkit/WebSettings$PluginState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$PluginState;" "$VALUES" "[Landroid/webkit/WebSettings$PluginState;"
  :type :jarray
  :access (:private :static :final :synthetic))
(defjava "Landroid/webkit/WebSettings$PluginState;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/webkit/WebSettings$PluginState;" "values" "()[Landroid/webkit/WebSettings$PluginState;" :ret
  :jarray :args
  ()
  :access (:public :static)
  (dex-check-cast "[Landroid/webkit/WebSettings$PluginState;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/webkit/WebSettings$PluginState;" "$VALUES"
        "[Landroid/webkit/WebSettings$PluginState;")
      "[Landroid/webkit/WebSettings$PluginState;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/webkit/WebSettings$PluginState;" "valueOf"
  "(Ljava/lang/String;)Landroid/webkit/WebSettings$PluginState;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/webkit/WebSettings$PluginState;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/webkit/WebSettings$PluginState;")
      name)))
(defjava "Landroid/webkit/WebSettings$PluginState;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/WebSettings$PluginState;" "ON" "Landroid/webkit/WebSettings$PluginState;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/WebSettings$PluginState;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/WebSettings$PluginState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "ON")
          0)
        %new-1))
    (dex-sput-object "Landroid/webkit/WebSettings$PluginState;" "ON_DEMAND"
      "Landroid/webkit/WebSettings$PluginState;"
      (let
        ((%new-2 (dex-new-instance "Landroid/webkit/WebSettings$PluginState;")))
        (dex-invoke-direct %new-2 "Landroid/webkit/WebSettings$PluginState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "ON_DEMAND")
          1)
        %new-2))
    (dex-sput-object "Landroid/webkit/WebSettings$PluginState;" "OFF"
      "Landroid/webkit/WebSettings$PluginState;"
      (let
        ((%new-3 (dex-new-instance "Landroid/webkit/WebSettings$PluginState;")))
        (dex-invoke-direct %new-3 "Landroid/webkit/WebSettings$PluginState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "OFF")
          2)
        %new-3))
    (let
      ((%values (dex-new-array "[Landroid/webkit/WebSettings$PluginState;" 3)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/webkit/WebSettings$PluginState;" "ON"
          "Landroid/webkit/WebSettings$PluginState;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/webkit/WebSettings$PluginState;" "ON_DEMAND"
          "Landroid/webkit/WebSettings$PluginState;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/webkit/WebSettings$PluginState;" "OFF"
          "Landroid/webkit/WebSettings$PluginState;"))
      (dex-sput-object "Landroid/webkit/WebSettings$PluginState;" "$VALUES"
        "[Landroid/webkit/WebSettings$PluginState;"
        %values))))
(defjava-class "Landroid/webkit/WebSettings$RenderPriority;" :super "Ljava/lang/Enum;" :access
  (:public :static :final :enum)
  :source "android/webkit/WebSettings.java"
  :outer "Landroid/webkit/WebSettings;")
(defjava-field "Landroid/webkit/WebSettings$RenderPriority;" "NORMAL"
  "Landroid/webkit/WebSettings$RenderPriority;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$RenderPriority;" "HIGH"
  "Landroid/webkit/WebSettings$RenderPriority;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$RenderPriority;" "LOW"
  "Landroid/webkit/WebSettings$RenderPriority;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$RenderPriority;" "$VALUES"
  "[Landroid/webkit/WebSettings$RenderPriority;"
  :type :jarray
  :access (:private :static :final :synthetic))
(defjava "Landroid/webkit/WebSettings$RenderPriority;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/webkit/WebSettings$RenderPriority;" "values"
  "()[Landroid/webkit/WebSettings$RenderPriority;"
  :ret :jarray
  :args ()
  :access (:public :static)
  (dex-check-cast "[Landroid/webkit/WebSettings$RenderPriority;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/webkit/WebSettings$RenderPriority;" "$VALUES"
        "[Landroid/webkit/WebSettings$RenderPriority;")
      "[Landroid/webkit/WebSettings$RenderPriority;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/webkit/WebSettings$RenderPriority;" "valueOf"
  "(Ljava/lang/String;)Landroid/webkit/WebSettings$RenderPriority;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/webkit/WebSettings$RenderPriority;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/webkit/WebSettings$RenderPriority;")
      name)))
(defjava "Landroid/webkit/WebSettings$RenderPriority;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/WebSettings$RenderPriority;" "NORMAL"
      "Landroid/webkit/WebSettings$RenderPriority;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/WebSettings$RenderPriority;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/WebSettings$RenderPriority;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "NORMAL")
          0)
        %new-1))
    (dex-sput-object "Landroid/webkit/WebSettings$RenderPriority;" "HIGH"
      "Landroid/webkit/WebSettings$RenderPriority;"
      (let
        ((%new-2 (dex-new-instance "Landroid/webkit/WebSettings$RenderPriority;")))
        (dex-invoke-direct %new-2 "Landroid/webkit/WebSettings$RenderPriority;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "HIGH")
          1)
        %new-2))
    (dex-sput-object "Landroid/webkit/WebSettings$RenderPriority;" "LOW"
      "Landroid/webkit/WebSettings$RenderPriority;"
      (let
        ((%new-3 (dex-new-instance "Landroid/webkit/WebSettings$RenderPriority;")))
        (dex-invoke-direct %new-3 "Landroid/webkit/WebSettings$RenderPriority;" "<init>"
          "(Ljava/lang/String;I)V"
          (dex-const-string "LOW")
          2)
        %new-3))
    (let
      ((%values (dex-new-array "[Landroid/webkit/WebSettings$RenderPriority;" 3)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/webkit/WebSettings$RenderPriority;" "NORMAL"
          "Landroid/webkit/WebSettings$RenderPriority;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/webkit/WebSettings$RenderPriority;" "HIGH"
          "Landroid/webkit/WebSettings$RenderPriority;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/webkit/WebSettings$RenderPriority;" "LOW"
          "Landroid/webkit/WebSettings$RenderPriority;"))
      (dex-sput-object "Landroid/webkit/WebSettings$RenderPriority;" "$VALUES"
        "[Landroid/webkit/WebSettings$RenderPriority;"
        %values))))
(defjava-class "Landroid/webkit/WebSettings$ZoomDensity;" :super "Ljava/lang/Enum;" :access
  (:public :static :final :enum)
  :source "android/webkit/WebSettings.java"
  :outer "Landroid/webkit/WebSettings;")
(defjava-field "Landroid/webkit/WebSettings$ZoomDensity;" "FAR" "Landroid/webkit/WebSettings$ZoomDensity;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$ZoomDensity;" "MEDIUM" "Landroid/webkit/WebSettings$ZoomDensity;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$ZoomDensity;" "CLOSE" "Landroid/webkit/WebSettings$ZoomDensity;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/webkit/WebSettings$ZoomDensity;" "$VALUES" "[Landroid/webkit/WebSettings$ZoomDensity;"
  :type :jarray
  :access (:private :static :final :synthetic))
(defjava "Landroid/webkit/WebSettings$ZoomDensity;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/webkit/WebSettings$ZoomDensity;" "values" "()[Landroid/webkit/WebSettings$ZoomDensity;" :ret
  :jarray :args
  ()
  :access (:public :static)
  (dex-check-cast "[Landroid/webkit/WebSettings$ZoomDensity;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/webkit/WebSettings$ZoomDensity;" "$VALUES"
        "[Landroid/webkit/WebSettings$ZoomDensity;")
      "[Landroid/webkit/WebSettings$ZoomDensity;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/webkit/WebSettings$ZoomDensity;" "valueOf"
  "(Ljava/lang/String;)Landroid/webkit/WebSettings$ZoomDensity;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/webkit/WebSettings$ZoomDensity;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/webkit/WebSettings$ZoomDensity;")
      name)))
(defjava "Landroid/webkit/WebSettings$ZoomDensity;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/WebSettings$ZoomDensity;" "FAR"
      "Landroid/webkit/WebSettings$ZoomDensity;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/WebSettings$ZoomDensity;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/WebSettings$ZoomDensity;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "FAR")
          0)
        %new-1))
    (dex-sput-object "Landroid/webkit/WebSettings$ZoomDensity;" "MEDIUM"
      "Landroid/webkit/WebSettings$ZoomDensity;"
      (let
        ((%new-2 (dex-new-instance "Landroid/webkit/WebSettings$ZoomDensity;")))
        (dex-invoke-direct %new-2 "Landroid/webkit/WebSettings$ZoomDensity;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "MEDIUM")
          1)
        %new-2))
    (dex-sput-object "Landroid/webkit/WebSettings$ZoomDensity;" "CLOSE"
      "Landroid/webkit/WebSettings$ZoomDensity;"
      (let
        ((%new-3 (dex-new-instance "Landroid/webkit/WebSettings$ZoomDensity;")))
        (dex-invoke-direct %new-3 "Landroid/webkit/WebSettings$ZoomDensity;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "CLOSE")
          2)
        %new-3))
    (let
      ((%values (dex-new-array "[Landroid/webkit/WebSettings$ZoomDensity;" 3)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/webkit/WebSettings$ZoomDensity;" "FAR"
          "Landroid/webkit/WebSettings$ZoomDensity;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/webkit/WebSettings$ZoomDensity;" "MEDIUM"
          "Landroid/webkit/WebSettings$ZoomDensity;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/webkit/WebSettings$ZoomDensity;" "CLOSE"
          "Landroid/webkit/WebSettings$ZoomDensity;"))
      (dex-sput-object "Landroid/webkit/WebSettings$ZoomDensity;" "$VALUES"
        "[Landroid/webkit/WebSettings$ZoomDensity;"
        %values))))
(defjava-class "Landroid/webkit/WebSettings$Values;" :super "Landroid/webkit/WebSettings;" :access
  (:static :final)
  :source "android/webkit/WebSettings.java"
  :outer "Landroid/webkit/WebSettings;")
(defjava-field "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/webkit/WebSettings$Values;" "userAgent" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava "Landroid/webkit/WebSettings$Values;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/webkit/WebSettings;" "<init>" "()V")
    (dex-iput-object this "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/webkit/WebSettings$Values;" "userAgent" "Ljava/lang/String;"
      (dex-invoke-static "Landroid/webkit/WebSettings;" "getDefaultUserAgent"
        "(Landroid/content/Context;)Ljava/lang/String;"
        0))))
(defjava "Landroid/webkit/WebSettings$Values;" "get" "(Ljava/lang/String;Ljava/lang/Object;)Ljava/lang/Object;"
  :ret :jobject
  :args ((key :jstring) (fallback :jobject))
  :access (:private)
  (block method
    (let
      ((v (dex-invoke-virtual (dex-iget-object this "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" key)))
      (return-from method (if (dex-if-nez v) v fallback)))))
(defjava "Landroid/webkit/WebSettings$Values;" "setJavaScriptEnabled" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-const-string "js")
      (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" flag))))
(defjava "Landroid/webkit/WebSettings$Values;" "getJavaScriptEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Boolean;"
          (dex-invoke-direct this "Landroid/webkit/WebSettings$Values;" "get"
            "(Ljava/lang/String;Ljava/lang/Object;)Ljava/lang/Object;"
            (dex-const-string "js")
            (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 0)))
        "Ljava/lang/Boolean;"
        "booleanValue"
        "()Z"))))
(defjava "Landroid/webkit/WebSettings$Values;" "setDomStorageEnabled" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-const-string "dom")
      (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" flag))))
(defjava "Landroid/webkit/WebSettings$Values;" "getDomStorageEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Boolean;"
          (dex-invoke-direct this "Landroid/webkit/WebSettings$Values;" "get"
            "(Ljava/lang/String;Ljava/lang/Object;)Ljava/lang/Object;"
            (dex-const-string "dom")
            (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 0)))
        "Ljava/lang/Boolean;"
        "booleanValue"
        "()Z"))))
(defjava "Landroid/webkit/WebSettings$Values;" "setUserAgentString" "(Ljava/lang/String;)V" :ret :void :args
  ((ua :jstring))
  :access (:public :synchronized)
  (block method
    (dex-iput-object this "Landroid/webkit/WebSettings$Values;" "userAgent" "Ljava/lang/String;"
      (if
        (dex-if-nez ua)
        ua
        (dex-invoke-static "Landroid/webkit/WebSettings;" "getDefaultUserAgent"
          "(Landroid/content/Context;)Ljava/lang/String;"
          0)))))
(defjava "Landroid/webkit/WebSettings$Values;" "getUserAgentString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebSettings$Values;" "userAgent" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/WebSettings$Values;" "setCacheMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-const-string "cache")
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" mode))))
(defjava "Landroid/webkit/WebSettings$Values;" "getCacheMode" "()I" :ret :jint :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Integer;"
          (dex-invoke-direct this "Landroid/webkit/WebSettings$Values;" "get"
            "(Ljava/lang/String;Ljava/lang/Object;)Ljava/lang/Object;"
            (dex-const-string "cache")
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-sget "Landroid/webkit/WebSettings;" "LOAD_DEFAULT" "I"))))
        "Ljava/lang/Integer;"
        "intValue"
        "()I"))))
(defjava "Landroid/webkit/WebSettings$Values;" "setTextZoom" "(I)V" :ret :void :args
  ((text-zoom :jint))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-const-string "zoom")
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" text-zoom))))
(defjava "Landroid/webkit/WebSettings$Values;" "getTextZoom" "()I" :ret :jint :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Integer;"
          (dex-invoke-direct this "Landroid/webkit/WebSettings$Values;" "get"
            "(Ljava/lang/String;Ljava/lang/Object;)Ljava/lang/Object;"
            (dex-const-string "zoom")
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 100)))
        "Ljava/lang/Integer;"
        "intValue"
        "()I"))))
(defjava "Landroid/webkit/WebSettings$Values;" "setMixedContentMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-const-string "mixed")
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" mode))))
(defjava "Landroid/webkit/WebSettings$Values;" "getMixedContentMode" "()I" :ret :jint :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Integer;"
          (dex-invoke-direct this "Landroid/webkit/WebSettings$Values;" "get"
            "(Ljava/lang/String;Ljava/lang/Object;)Ljava/lang/Object;"
            (dex-const-string "mixed")
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-sget "Landroid/webkit/WebSettings;" "MIXED_CONTENT_NEVER_ALLOW" "I"))))
        "Ljava/lang/Integer;"
        "intValue"
        "()I"))))
(defjava "Landroid/webkit/WebSettings$Values;" "setLayoutAlgorithm"
  "(Landroid/webkit/WebSettings$LayoutAlgorithm;)V"
  :ret :void
  :args ((l :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-const-string "layout")
      l)))
(defjava "Landroid/webkit/WebSettings$Values;" "getLayoutAlgorithm"
  "()Landroid/webkit/WebSettings$LayoutAlgorithm;"
  :ret :jobject
  :args ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-check-cast "Landroid/webkit/WebSettings$LayoutAlgorithm;"
        (dex-invoke-direct this "Landroid/webkit/WebSettings$Values;" "get"
          "(Ljava/lang/String;Ljava/lang/Object;)Ljava/lang/Object;"
          (dex-const-string "layout")
          (dex-sget-object "Landroid/webkit/WebSettings$LayoutAlgorithm;" "NARROW_COLUMNS"
            "Landroid/webkit/WebSettings$LayoutAlgorithm;"))))))
(defjava "Landroid/webkit/WebSettings$Values;" "setPluginState" "(Landroid/webkit/WebSettings$PluginState;)V"
  :ret :void
  :args ((state :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      (dex-const-string "plugins")
      state)))
(defjava "Landroid/webkit/WebSettings$Values;" "setFlag" "(Ljava/lang/String;Z)V" :ret :void :args
  ((name :jstring) (flag :jboolean))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      name
      (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" flag))))
(defjava "Landroid/webkit/WebSettings$Values;" "setValue" "(Ljava/lang/String;I)V" :ret :void :args
  ((name :jstring) (value :jint))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebSettings$Values;" "values" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      name
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" value))))
(defjava-class "Landroid/webkit/WebStorage;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/WebStorage.java")
(defjava-field "Landroid/webkit/WebStorage;" "INSTANCE" "Landroid/webkit/WebStorage;" :type :jobject :access
  (:private :static :final))
(defjava "Landroid/webkit/WebStorage;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/WebStorage;" "getInstance" "()Landroid/webkit/WebStorage;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/webkit/WebStorage;" "INSTANCE" "Landroid/webkit/WebStorage;"))))
(defjava "Landroid/webkit/WebStorage;" "getOrigins" "(Landroid/webkit/ValueCallback;)V" :ret :void :args
  ((callback :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez callback)
      (dex-invoke-interface callback "Landroid/webkit/ValueCallback;" "onReceiveValue" "(Ljava/lang/Object;)V"
        (let
          ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
          (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
          %new-1)))))
(defjava "Landroid/webkit/WebStorage;" "getUsageForOrigin"
  "(Ljava/lang/String;Landroid/webkit/ValueCallback;)V"
  :ret :void
  :args ((origin :jstring) (callback :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez callback)
      (dex-invoke-interface callback "Landroid/webkit/ValueCallback;" "onReceiveValue" "(Ljava/lang/Object;)V"
        (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" 0)))))
(defjava "Landroid/webkit/WebStorage;" "getQuotaForOrigin"
  "(Ljava/lang/String;Landroid/webkit/ValueCallback;)V"
  :ret :void
  :args ((origin :jstring) (callback :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez callback)
      (dex-invoke-interface callback "Landroid/webkit/ValueCallback;" "onReceiveValue" "(Ljava/lang/Object;)V"
        (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" 0)))))
(defjava "Landroid/webkit/WebStorage;" "deleteOrigin" "(Ljava/lang/String;)V" :ret :void :args
  ((origin :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebStorage;" "deleteAllData" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebStorage;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/WebStorage;" "INSTANCE" "Landroid/webkit/WebStorage;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/WebStorage;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/WebStorage;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/webkit/WebStorage$QuotaUpdater;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/webkit/WebStorage.java"
  :outer "Landroid/webkit/WebStorage;")
(defjava "Landroid/webkit/WebStorage$QuotaUpdater;" "updateQuota" "(J)V" :ret :void :args
  ((new-quota :jlong))
  :access (:public :abstract))
(defjava-class "Landroid/webkit/WebStorage$Origin;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/webkit/WebStorage.java"
  :outer "Landroid/webkit/WebStorage;")
(defjava "Landroid/webkit/WebStorage$Origin;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/WebStorage$Origin;" "getOrigin" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebStorage$Origin;" "getQuota" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/webkit/WebStorage$Origin;" "getUsage" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long 0))))
(defjava-class "Landroid/webkit/WebView;" :super "Landroid/widget/FrameLayout;" :access
  (:public)
  :source "android/webkit/WebView.java")
(defjava-field "Landroid/webkit/WebView;" "RENDERER_PRIORITY_WAIVED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/webkit/WebView;" "RENDERER_PRIORITY_BOUND" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/webkit/WebView;" "RENDERER_PRIORITY_IMPORTANT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/webkit/WebView;" "settings" "Landroid/webkit/WebSettings;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/webkit/WebView;" "client" "Landroid/webkit/WebViewClient;" :type :jobject :access
  (:private))
(defjava-field "Landroid/webkit/WebView;" "chrome" "Landroid/webkit/WebChromeClient;" :type :jobject :access
  (:private))
(defjava-field "Landroid/webkit/WebView;" "url" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/webkit/WebView;" "title" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/webkit/WebView;" "main" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava "Landroid/webkit/WebView;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/webkit/WebView;" "<init>"
      "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
      context
      0)))
(defjava "Landroid/webkit/WebView;" "<init>" "(Landroid/content/Context;Landroid/util/AttributeSet;)V" :ret
  :void :args
  ((context :jobject) (attrs :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/webkit/WebView;" "<init>"
      "(Landroid/content/Context;Landroid/util/AttributeSet;I)V"
      context
      attrs
      0)))
(defjava "Landroid/webkit/WebView;" "<init>" "(Landroid/content/Context;Landroid/util/AttributeSet;I)V" :ret
  :void :args
  ((context :jobject) (attrs :jobject) (def-style-attr :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/webkit/WebView;" "<init>"
      "(Landroid/content/Context;Landroid/util/AttributeSet;II)V"
      context
      attrs
      def-style-attr
      0)))
(defjava "Landroid/webkit/WebView;" "<init>" "(Landroid/content/Context;Landroid/util/AttributeSet;II)V" :ret
  :void :args
  ((context :jobject) (attrs :jobject) (def-style-attr :jint) (def-style-res :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/widget/FrameLayout;" "<init>"
      "(Landroid/content/Context;Landroid/util/AttributeSet;II)V"
      context
      attrs
      def-style-attr
      def-style-res)
    (dex-iput-object this "Landroid/webkit/WebView;" "settings" "Landroid/webkit/WebSettings;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/WebSettings$Values;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/WebSettings$Values;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/webkit/WebView;" "client" "Landroid/webkit/WebViewClient;"
      (let
        ((%new-2 (dex-new-instance "Landroid/webkit/WebViewClient;")))
        (dex-invoke-direct %new-2 "Landroid/webkit/WebViewClient;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/webkit/WebView;" "main" "Landroid/os/Handler;"
      (let
        ((%new-3 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-3 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
          (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
        %new-3))))
(defjava "Landroid/webkit/WebView;" "setWebContentsDebuggingEnabled" "(Z)V" :ret :void :args
  ((enabled :jboolean))
  :access (:public :static)
  (block method))
(defjava "Landroid/webkit/WebView;" "setDataDirectorySuffix" "(Ljava/lang/String;)V" :ret :void :args
  ((suffix :jstring))
  :access (:public :static)
  (block method))
(defjava "Landroid/webkit/WebView;" "findAddress" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((addr :jstring))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "getCurrentWebViewPackage" "()Landroid/content/pm/PackageInfo;" :ret
  :jobject :args
  ()
  :access (:public :static)
  (block method
    (let
      ((info (let ((%new-1 (dex-new-instance "Landroid/content/pm/PackageInfo;"))) (dex-invoke-direct %new-1 "Landroid/content/pm/PackageInfo;" "<init>" "()V") %new-1)))
      (dex-iput-object info "Landroid/content/pm/PackageInfo;" "packageName" "Ljava/lang/String;"
        (dex-const-string "com.android.webview"))
      (dex-iput-object info "Landroid/content/pm/PackageInfo;" "versionName" "Ljava/lang/String;"
        (dex-const-string "136.0.0.0"))
      (dex-invoke-virtual info "Landroid/content/pm/PackageInfo;" "setLongVersionCode" "(J)V" 713600000)
      (return-from method info))))
(defjava "Landroid/webkit/WebView;" "clearClientCertPreferences" "(Ljava/lang/Runnable;)V" :ret :void :args
  ((on-cleared :jobject))
  :access (:public :static)
  (block method
    (when (dex-if-nez on-cleared) (dex-invoke-interface on-cleared "Ljava/lang/Runnable;" "run" "()V"))))
(defjava "Landroid/webkit/WebView;" "getSettings" "()Landroid/webkit/WebSettings;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebView;" "settings" "Landroid/webkit/WebSettings;"))))
(defjava "Landroid/webkit/WebView;" "setWebViewClient" "(Landroid/webkit/WebViewClient;)V" :ret :void :args
  ((client :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/webkit/WebView;" "client" "Landroid/webkit/WebViewClient;"
      (if
        (dex-if-nez client)
        client
        (let
          ((%new-1 (dex-new-instance "Landroid/webkit/WebViewClient;")))
          (dex-invoke-direct %new-1 "Landroid/webkit/WebViewClient;" "<init>" "()V")
          %new-1)))))
(defjava "Landroid/webkit/WebView;" "getWebViewClient" "()Landroid/webkit/WebViewClient;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebView;" "client" "Landroid/webkit/WebViewClient;"))))
(defjava "Landroid/webkit/WebView;" "setWebChromeClient" "(Landroid/webkit/WebChromeClient;)V" :ret :void :args
  ((client :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/webkit/WebView;" "chrome" "Landroid/webkit/WebChromeClient;" client)))
(defjava "Landroid/webkit/WebView;" "getWebChromeClient" "()Landroid/webkit/WebChromeClient;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebView;" "chrome" "Landroid/webkit/WebChromeClient;"))))
(defjava "Landroid/webkit/WebView;" "loadUrl" "(Ljava/lang/String;)V" :ret :void :args
  ((url :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/webkit/WebView;" "url" "Ljava/lang/String;" url)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebView;" "main" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "post"
      "(Ljava/lang/Runnable;)Z"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-direct "Landroid/webkit/WebView;" "lambda$loadUrl$0" "(Ljava/lang/String;)V")
        this
        url))))
(defjava "Landroid/webkit/WebView;" "loadUrl" "(Ljava/lang/String;Ljava/util/Map;)V" :ret :void :args
  ((url :jstring) (additional-http-headers :jobject))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/webkit/WebView;" "loadUrl" "(Ljava/lang/String;)V" url)))
(defjava "Landroid/webkit/WebView;" "copyBackForwardList" "()Landroid/webkit/WebBackForwardList;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/WebBackForwardList;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/WebBackForwardList;" "<init>" "(Ljava/util/List;I)V"
          (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;")
          -1)
        %new-1))))
(defjava "Landroid/webkit/WebView;" "canGoBackOrForward" "(I)Z" :ret :jboolean :args
  ((steps :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "goBackOrForward" "(I)V" :ret :void :args
  ((steps :jint))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "saveState" "(Landroid/os/Bundle;)Landroid/webkit/WebBackForwardList;" :ret
  :jobject :args
  ((out-state :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "restoreState" "(Landroid/os/Bundle;)Landroid/webkit/WebBackForwardList;"
  :ret :jobject
  :args ((in-state :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "findAllAsync" "(Ljava/lang/String;)V" :ret :void :args
  ((find :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "findNext" "(Z)V" :ret :void :args
  ((forward :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "clearMatches" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/WebView;" "postWebMessage" "(Landroid/webkit/WebMessage;Landroid/net/Uri;)V" :ret
  :void :args
  ((message :jobject) (target-origin :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "createWebMessageChannel" "()[Landroid/webkit/WebMessagePort;" :ret :jarray
  :args ()
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/webkit/WebMessagePort;" 0))))
(defjava "Landroid/webkit/WebView;" "getCertificate" "()Landroid/net/http/SslCertificate;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "getScale" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget
        (dex-invoke-virtual
          (dex-invoke-virtual this "Landroid/webkit/WebView;" "getResources"
            "()Landroid/content/res/Resources;")
          "Landroid/content/res/Resources;"
          "getDisplayMetrics"
          "()Landroid/util/DisplayMetrics;")
        "Landroid/util/DisplayMetrics;"
        "density"
        "F"))))
(defjava "Landroid/webkit/WebView;" "getWebViewClassLoader" "()Ljava/lang/ClassLoader;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-const-class "Landroid/webkit/WebView;")
        "Ljava/lang/Class;"
        "getClassLoader"
        "()Ljava/lang/ClassLoader;"))))
(defjava "Landroid/webkit/WebView;" "getWebViewLooper" "()Landroid/os/Looper;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))))
(defjava "Landroid/webkit/WebView;" "createPrintDocumentAdapter"
  "(Ljava/lang/String;)Landroid/print/PrintDocumentAdapter;"
  :ret :jobject
  :args ((document-name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "loadData" "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V" :ret
  :void :args
  ((data :jstring) (mime-type :jstring) (encoding :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebView;" "loadUrl" "(Ljava/lang/String;)V"
      (dex-const-string "about:blank"))))
(defjava "Landroid/webkit/WebView;" "loadDataWithBaseURL"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((base-url :jstring) (data :jstring) (mime-type :jstring) (encoding :jstring) (history-url :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/webkit/WebView;" "loadUrl" "(Ljava/lang/String;)V"
      (if (dex-if-nez base-url) base-url (dex-const-string "about:blank")))))
(defjava "Landroid/webkit/WebView;" "postUrl" "(Ljava/lang/String;[B)V" :ret :void :args
  ((url :jstring) (post-data :jarray))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/webkit/WebView;" "loadUrl" "(Ljava/lang/String;)V" url)))
(defjava "Landroid/webkit/WebView;" "reload" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/webkit/WebView;" "url" "Ljava/lang/String;"))
      (dex-invoke-virtual this "Landroid/webkit/WebView;" "loadUrl" "(Ljava/lang/String;)V"
        (dex-iget-object this "Landroid/webkit/WebView;" "url" "Ljava/lang/String;")))))
(defjava "Landroid/webkit/WebView;" "stopLoading" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/WebView;" "canGoBack" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "canGoForward" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "goBack" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/WebView;" "goForward" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/WebView;" "getUrl" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/webkit/WebView;" "url" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/WebView;" "getOriginalUrl" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/webkit/WebView;" "url" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/WebView;" "getTitle" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/webkit/WebView;" "title" "Ljava/lang/String;"))))
(defjava "Landroid/webkit/WebView;" "getProgress" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 100)))
(defjava "Landroid/webkit/WebView;" "getContentHeight" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "evaluateJavascript" "(Ljava/lang/String;Landroid/webkit/ValueCallback;)V"
  :ret :void
  :args ((script :jstring) (result-callback :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez result-callback)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/webkit/WebView;" "main" "Landroid/os/Handler;")
        "Landroid/os/Handler;"
        "post"
        "(Ljava/lang/Runnable;)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-static "Landroid/webkit/WebView;" "lambda$evaluateJavascript$1"
            "(Landroid/webkit/ValueCallback;)V")
          result-callback)))))
(defjava "Landroid/webkit/WebView;" "addJavascriptInterface" "(Ljava/lang/Object;Ljava/lang/String;)V" :ret
  :void :args
  ((object :jobject) (name :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "removeJavascriptInterface" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "clearCache" "(Z)V" :ret :void :args
  ((include-disk-files :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "clearHistory" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/WebView;" "clearFormData" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "clearSslPreferences" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "onPause" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/WebView;" "onResume" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/WebView;" "pauseTimers" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/WebView;" "resumeTimers" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/WebView;" "destroy" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/WebView;" "setInitialScale" "(I)V" :ret :void :args
  ((scale-in-percent :jint))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "setNetworkAvailable" "(Z)V" :ret :void :args
  ((network-up :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "setDownloadListener" "(Landroid/webkit/DownloadListener;)V" :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "setFindListener" "(Landroid/webkit/WebView$FindListener;)V" :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "setRendererPriorityPolicy" "(IZ)V" :ret :void :args
  ((renderer-requested-priority :jint) (waived-when-not-visible :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "getHitTestResult" "()Landroid/webkit/WebView$HitTestResult;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/WebView$HitTestResult;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/WebView$HitTestResult;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/webkit/WebView;" "requestFocusNodeHref" "(Landroid/os/Message;)V" :ret :void :args
  ((href-msg :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "zoomIn" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "zoomOut" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "flingScroll" "(II)V" :ret :void :args
  ((vx :jint) (vy :jint))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "pageUp" "(Z)Z" :ret :jboolean :args
  ((top :jboolean))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "pageDown" "(Z)Z" :ret :jboolean :args
  ((bottom :jboolean))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebView;" "startSafeBrowsing"
  "(Landroid/content/Context;Landroid/webkit/ValueCallback;)V"
  :ret :void
  :args ((context :jobject) (callback :jobject))
  :access (:public :static)
  (block method
    (when
      (dex-if-nez callback)
      (dex-invoke-interface callback "Landroid/webkit/ValueCallback;" "onReceiveValue" "(Ljava/lang/Object;)V"
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 0)))))
(defjava "Landroid/webkit/WebView;" "buildLayer" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/webkit/WebView;" "setScrollContainer" "(Z)V" :ret :void :args
  ((is-scroll-container :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebView;" "onOverScrolled" "(IIZZ)V" :ret :void :args
  ((scroll-x :jint) (scroll-y :jint) (clamped-x :jboolean) (clamped-y :jboolean))
  :access (:protected)
  (block method (dex-invoke-virtual this "Landroid/webkit/WebView;" "scrollTo" "(II)V" scroll-x scroll-y)))
(defjava "Landroid/webkit/WebView;" "onDraw" "(Landroid/graphics/Canvas;)V" :ret :void :args
  ((canvas :jobject))
  :access (:protected)
  (block method))
(defjava "Landroid/webkit/WebView;" "lambda$loadUrl$0" "(Ljava/lang/String;)V" :ret :void :args
  ((url :jstring))
  :access (:private :synthetic)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebView;" "client" "Landroid/webkit/WebViewClient;")
      "Landroid/webkit/WebViewClient;"
      "onPageStarted"
      "(Landroid/webkit/WebView;Ljava/lang/String;Landroid/graphics/Bitmap;)V"
      this
      url
      0)
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/webkit/WebView;" "chrome" "Landroid/webkit/WebChromeClient;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/webkit/WebView;" "chrome" "Landroid/webkit/WebChromeClient;")
        "Landroid/webkit/WebChromeClient;"
        "onProgressChanged"
        "(Landroid/webkit/WebView;I)V"
        this
        100))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebView;" "client" "Landroid/webkit/WebViewClient;")
      "Landroid/webkit/WebViewClient;"
      "onPageFinished"
      "(Landroid/webkit/WebView;Ljava/lang/String;)V"
      this
      url)))
(defjava "Landroid/webkit/WebView;" "lambda$evaluateJavascript$1" "(Landroid/webkit/ValueCallback;)V" :ret
  :void :args
  ((result-callback :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface result-callback "Landroid/webkit/ValueCallback;" "onReceiveValue"
      "(Ljava/lang/Object;)V"
      (dex-const-string "null"))))
(defjava-class "Landroid/webkit/WebView$WebViewTransport;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/WebView.java"
  :outer "Landroid/webkit/WebView;")
(defjava-field "Landroid/webkit/WebView$WebViewTransport;" "this$0" "Landroid/webkit/WebView;" :type :jobject
  :access (:final :synthetic))
(defjava-field "Landroid/webkit/WebView$WebViewTransport;" "view" "Landroid/webkit/WebView;" :type :jobject
  :access (:private))
(defjava "Landroid/webkit/WebView$WebViewTransport;" "<init>" "(Landroid/webkit/WebView;)V" :ret :void :args
  ((%outer :jobject))
  :access (:public :constructor)
  (block method
    (dex-iput-object this "Landroid/webkit/WebView$WebViewTransport;" "this$0" "Landroid/webkit/WebView;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/WebView$WebViewTransport;" "setWebView" "(Landroid/webkit/WebView;)V" :ret :void
  :args ((webview :jobject))
  :access (:public :synchronized)
  (block method
    (dex-iput-object this "Landroid/webkit/WebView$WebViewTransport;" "view" "Landroid/webkit/WebView;" webview)))
(defjava "Landroid/webkit/WebView$WebViewTransport;" "getWebView" "()Landroid/webkit/WebView;" :ret :jobject
  :args ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/webkit/WebView$WebViewTransport;" "view" "Landroid/webkit/WebView;"))))
(defjava-class "Landroid/webkit/WebView$HitTestResult;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/webkit/WebView.java"
  :outer "Landroid/webkit/WebView;")
(defjava-field "Landroid/webkit/WebView$HitTestResult;" "UNKNOWN_TYPE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava "Landroid/webkit/WebView$HitTestResult;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/WebView$HitTestResult;" "getType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/webkit/WebView$HitTestResult;" "UNKNOWN_TYPE" "I"))))
(defjava "Landroid/webkit/WebView$HitTestResult;" "getExtra" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/webkit/WebView$FindListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/webkit/WebView.java"
  :outer "Landroid/webkit/WebView;")
(defjava "Landroid/webkit/WebView$FindListener;" "onFindResultReceived" "(IIZ)V" :ret :void :args
  ((active-match-ordinal :jint) (number-of-matches :jint) (is-done-counting :jboolean))
  :access (:public :abstract))
(defjava-class "Landroid/webkit/WebViewClient;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/WebViewClient.java")
(defjava-field "Landroid/webkit/WebViewClient;" "ERROR_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/webkit/WebViewClient;" "ERROR_HOST_LOOKUP" "I" :type :jint :access
  (:public :static :final)
  :value -2)
(defjava-field "Landroid/webkit/WebViewClient;" "ERROR_CONNECT" "I" :type :jint :access
  (:public :static :final)
  :value -6)
(defjava-field "Landroid/webkit/WebViewClient;" "ERROR_TIMEOUT" "I" :type :jint :access
  (:public :static :final)
  :value -8)
(defjava "Landroid/webkit/WebViewClient;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/webkit/WebViewClient;" "shouldOverrideUrlLoading"
  "(Landroid/webkit/WebView;Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((view :jobject) (url :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebViewClient;" "shouldOverrideUrlLoading"
  "(Landroid/webkit/WebView;Landroid/webkit/WebResourceRequest;)Z"
  :ret :jboolean
  :args ((view :jobject) (request :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/webkit/WebViewClient;" "shouldOverrideUrlLoading"
        "(Landroid/webkit/WebView;Ljava/lang/String;)Z"
        view
        (dex-invoke-virtual
          (dex-invoke-interface request "Landroid/webkit/WebResourceRequest;" "getUrl" "()Landroid/net/Uri;")
          "Landroid/net/Uri;"
          "toString"
          "()Ljava/lang/String;")))))
(defjava "Landroid/webkit/WebViewClient;" "onPageStarted"
  "(Landroid/webkit/WebView;Ljava/lang/String;Landroid/graphics/Bitmap;)V"
  :ret :void
  :args ((view :jobject) (url :jstring) (favicon :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewClient;" "onPageFinished" "(Landroid/webkit/WebView;Ljava/lang/String;)V" :ret
  :void :args
  ((view :jobject) (url :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewClient;" "onLoadResource" "(Landroid/webkit/WebView;Ljava/lang/String;)V" :ret
  :void :args
  ((view :jobject) (url :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewClient;" "onPageCommitVisible" "(Landroid/webkit/WebView;Ljava/lang/String;)V"
  :ret :void
  :args ((view :jobject) (url :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewClient;" "shouldInterceptRequest"
  "(Landroid/webkit/WebView;Ljava/lang/String;)Landroid/webkit/WebResourceResponse;"
  :ret :jobject
  :args ((view :jobject) (url :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebViewClient;" "shouldInterceptRequest"
  "(Landroid/webkit/WebView;Landroid/webkit/WebResourceRequest;)Landroid/webkit/WebResourceResponse;"
  :ret :jobject
  :args ((view :jobject) (request :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/webkit/WebViewClient;" "shouldInterceptRequest"
        "(Landroid/webkit/WebView;Ljava/lang/String;)Landroid/webkit/WebResourceResponse;"
        view
        (dex-invoke-virtual
          (dex-invoke-interface request "Landroid/webkit/WebResourceRequest;" "getUrl" "()Landroid/net/Uri;")
          "Landroid/net/Uri;"
          "toString"
          "()Ljava/lang/String;")))))
(defjava "Landroid/webkit/WebViewClient;" "onReceivedError"
  "(Landroid/webkit/WebView;ILjava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((view :jobject) (error-code :jint) (description :jstring) (failing-url :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewClient;" "onReceivedError"
  "(Landroid/webkit/WebView;Landroid/webkit/WebResourceRequest;Landroid/webkit/WebResourceError;)V"
  :ret :void
  :args ((view :jobject) (request :jobject) (error :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewClient;" "onReceivedHttpError"
  "(Landroid/webkit/WebView;Landroid/webkit/WebResourceRequest;Landroid/webkit/WebResourceResponse;)V"
  :ret :void
  :args ((view :jobject) (request :jobject) (error-response :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewClient;" "onReceivedSslError"
  "(Landroid/webkit/WebView;Landroid/webkit/SslErrorHandler;Landroid/net/http/SslError;)V"
  :ret :void
  :args ((view :jobject) (handler :jobject) (error :jobject))
  :access (:public)
  (block method (dex-invoke-virtual handler "Landroid/webkit/SslErrorHandler;" "cancel" "()V")))
(defjava "Landroid/webkit/WebViewClient;" "onUnhandledKeyEvent"
  "(Landroid/webkit/WebView;Landroid/view/KeyEvent;)V"
  :ret :void
  :args ((view :jobject) (event :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewClient;" "shouldOverrideKeyEvent"
  "(Landroid/webkit/WebView;Landroid/view/KeyEvent;)Z"
  :ret :jboolean
  :args ((view :jobject) (event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebViewClient;" "doUpdateVisitedHistory"
  "(Landroid/webkit/WebView;Ljava/lang/String;Z)V"
  :ret :void
  :args ((view :jobject) (url :jstring) (is-reload :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewClient;" "onScaleChanged" "(Landroid/webkit/WebView;FF)V" :ret :void :args
  ((view :jobject) (old-scale :jfloat) (new-scale :jfloat))
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewClient;" "onRenderProcessGone"
  "(Landroid/webkit/WebView;Landroid/webkit/RenderProcessGoneDetail;)Z"
  :ret :jboolean
  :args ((view :jobject) (detail :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebViewClient;" "onReceivedHttpAuthRequest"
  "(Landroid/webkit/WebView;Landroid/webkit/HttpAuthHandler;Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((view :jobject) (handler :jobject) (host :jstring) (realm :jstring))
  :access (:public)
  (block method (dex-invoke-virtual handler "Landroid/webkit/HttpAuthHandler;" "cancel" "()V")))
(defjava-class "Landroid/webkit/WebViewDatabase;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/webkit/WebViewDatabase.java")
(defjava-field "Landroid/webkit/WebViewDatabase;" "INSTANCE" "Landroid/webkit/WebViewDatabase;" :type :jobject
  :access (:private :static :final))
(defjava-field "Landroid/webkit/WebViewDatabase;" "auth" "Ljava/util/HashMap;" :type :jobject :access
  (:private :final))
(defjava "Landroid/webkit/WebViewDatabase;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/webkit/WebViewDatabase;" "auth" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/webkit/WebViewDatabase;" "getInstance"
  "(Landroid/content/Context;)Landroid/webkit/WebViewDatabase;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/webkit/WebViewDatabase;" "INSTANCE" "Landroid/webkit/WebViewDatabase;"))))
(defjava "Landroid/webkit/WebViewDatabase;" "hasUsernamePassword" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebViewDatabase;" "clearUsernamePassword" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewDatabase;" "hasHttpAuthUsernamePassword" "()Z" :ret :jboolean :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (b2i
        (not
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/webkit/WebViewDatabase;" "auth" "Ljava/util/HashMap;")
              "Ljava/util/HashMap;"
              "isEmpty"
              "()Z")))))))
(defjava "Landroid/webkit/WebViewDatabase;" "clearHttpAuthUsernamePassword" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/webkit/WebViewDatabase;" "auth" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "clear"
      "()V")))
(defjava "Landroid/webkit/WebViewDatabase;" "setHttpAuthUsernamePassword"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((host :jstring) (realm :jstring) (username :jstring) (password :jstring))
  :access (:public :synchronized)
  (block method
    (dex-check-cast "[Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/webkit/WebViewDatabase;" "auth" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            host)
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string (dex-utf16 10)))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            realm)
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
        (let
          ((%array-2 (dex-new-array "[Ljava/lang/String;" 2)))
          (dex-aput-object %array-2 0 username)
          (dex-aput-object %array-2 1 password)
          %array-2)))))
(defjava "Landroid/webkit/WebViewDatabase;" "getHttpAuthUsernamePassword"
  "(Ljava/lang/String;Ljava/lang/String;)[Ljava/lang/String;"
  :ret :jarray
  :args ((host :jstring) (realm :jstring))
  :access (:public :synchronized)
  (block method
    (let
      ((v (dex-check-cast "[Ljava/lang/String;" (dex-invoke-virtual (dex-iget-object this "Landroid/webkit/WebViewDatabase;" "auth" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (let ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" host) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string (dex-utf16 10))) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" realm) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
      (return-from method
        (if
          (dex-if-nez v)
          (dex-check-cast "[Ljava/lang/String;"
            (dex-invoke-virtual v "[Ljava/lang/String;" "clone" "()Ljava/lang/Object;"))
          0)))))
(defjava "Landroid/webkit/WebViewDatabase;" "hasFormData" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/webkit/WebViewDatabase;" "clearFormData" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/webkit/WebViewDatabase;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/webkit/WebViewDatabase;" "INSTANCE" "Landroid/webkit/WebViewDatabase;"
      (let
        ((%new-1 (dex-new-instance "Landroid/webkit/WebViewDatabase;")))
        (dex-invoke-direct %new-1 "Landroid/webkit/WebViewDatabase;" "<init>" "()V")
        %new-1))))
