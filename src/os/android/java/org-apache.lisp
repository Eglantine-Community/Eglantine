;;;; org-apache.lisp - Java classes of org-apache, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Lorg/apache/http/Header;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/Header.java")
(defjava "Lorg/apache/http/Header;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/Header;" "getValue" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/Header;" "getElements" "()[Lorg/apache/http/HeaderElement;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/HeaderElement;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/HeaderElement.java")
(defjava "Lorg/apache/http/HeaderElement;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HeaderElement;" "getValue" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HeaderElement;" "getParameters" "()[Lorg/apache/http/NameValuePair;" :ret :jarray
  :args ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HeaderElement;" "getParameterByName"
  "(Ljava/lang/String;)Lorg/apache/http/NameValuePair;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HeaderElement;" "getParameterCount" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HeaderElement;" "getParameter" "(I)Lorg/apache/http/NameValuePair;" :ret :jobject
  :args ((index :jint))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/HeaderIterator;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/util/Iterator;")
  :access (:public :abstract :interface)
  :source "org/apache/http/HeaderIterator.java")
(defjava "Lorg/apache/http/HeaderIterator;" "hasNext" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HeaderIterator;" "nextHeader" "()Lorg/apache/http/Header;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/HttpEntity;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/HttpEntity.java")
(defjava "Lorg/apache/http/HttpEntity;" "isRepeatable" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpEntity;" "isChunked" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Lorg/apache/http/HttpEntity;" "getContentLength" "()J" :ret :jlong :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpEntity;" "getContentType" "()Lorg/apache/http/Header;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpEntity;" "getContentEncoding" "()Lorg/apache/http/Header;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpEntity;" "getContent" "()Ljava/io/InputStream;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpEntity;" "writeTo" "(Ljava/io/OutputStream;)V" :ret :void :args
  ((outstream :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpEntity;" "isStreaming" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpEntity;" "consumeContent" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/HttpEntityEnclosingRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/HttpRequest;")
  :access (:public :abstract :interface)
  :source "org/apache/http/HttpEntityEnclosingRequest.java")
(defjava "Lorg/apache/http/HttpEntityEnclosingRequest;" "expectContinue" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpEntityEnclosingRequest;" "setEntity" "(Lorg/apache/http/HttpEntity;)V" :ret
  :void :args
  ((entity :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpEntityEnclosingRequest;" "getEntity" "()Lorg/apache/http/HttpEntity;" :ret
  :jobject :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/HttpException;" :super "Ljava/lang/Exception;" :access
  (:public)
  :source "org/apache/http/HttpException.java")
(defjava "Lorg/apache/http/HttpException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "()V")))
(defjava "Lorg/apache/http/HttpException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava "Lorg/apache/http/HttpException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret :void
  :args ((message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      message
      cause)))
(defjava-class "Lorg/apache/http/HttpHost;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public :final)
  :source "org/apache/http/HttpHost.java")
(defjava-field "Lorg/apache/http/HttpHost;" "DEFAULT_SCHEME_NAME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "http"))
(defjava-field "Lorg/apache/http/HttpHost;" "hostname" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Lorg/apache/http/HttpHost;" "schemeName" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Lorg/apache/http/HttpHost;" "port" "I" :type :jint :access (:private :final))
(defjava "Lorg/apache/http/HttpHost;" "<init>" "(Ljava/lang/String;ILjava/lang/String;)V" :ret :void :args
  ((hostname :jstring) (port :jint) (scheme :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz hostname)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Host name may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/HttpHost;" "hostname" "Ljava/lang/String;" hostname)
    (dex-iput this "Lorg/apache/http/HttpHost;" "port" "I" port)
    (dex-iput-object this "Lorg/apache/http/HttpHost;" "schemeName" "Ljava/lang/String;"
      (if
        (dex-if-nez scheme)
        (dex-invoke-virtual scheme "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;"
          (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))
        (dex-sget-object "Lorg/apache/http/HttpHost;" "DEFAULT_SCHEME_NAME" "Ljava/lang/String;")))))
(defjava "Lorg/apache/http/HttpHost;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((hostname :jstring) (port :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/HttpHost;" "<init>" "(Ljava/lang/String;ILjava/lang/String;)V"
      hostname
      port
      0)))
(defjava "Lorg/apache/http/HttpHost;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((hostname :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/HttpHost;" "<init>" "(Ljava/lang/String;ILjava/lang/String;)V"
      hostname
      -1
      0)))
(defjava "Lorg/apache/http/HttpHost;" "<init>" "(Lorg/apache/http/HttpHost;)V" :ret :void :args
  ((httphost :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/HttpHost;" "<init>" "(Ljava/lang/String;ILjava/lang/String;)V"
      (dex-iget-object httphost "Lorg/apache/http/HttpHost;" "hostname" "Ljava/lang/String;")
      (dex-iget httphost "Lorg/apache/http/HttpHost;" "port" "I")
      (dex-iget-object httphost "Lorg/apache/http/HttpHost;" "schemeName" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/HttpHost;" "getHostName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Lorg/apache/http/HttpHost;" "hostname" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/HttpHost;" "getPort" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Lorg/apache/http/HttpHost;" "port" "I"))))
(defjava "Lorg/apache/http/HttpHost;" "getSchemeName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Lorg/apache/http/HttpHost;" "schemeName" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/HttpHost;" "toURI" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Lorg/apache/http/HttpHost;" "schemeName" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "://"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual this "Lorg/apache/http/HttpHost;" "toHostString" "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Lorg/apache/http/HttpHost;" "toHostString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-ne (dex-iget this "Lorg/apache/http/HttpHost;" "port" "I") -1)
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-iget-object this "Lorg/apache/http/HttpHost;" "hostname" "Ljava/lang/String;"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string ":"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
            (dex-iget this "Lorg/apache/http/HttpHost;" "port" "I"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
        (dex-iget-object this "Lorg/apache/http/HttpHost;" "hostname" "Ljava/lang/String;")))))
(defjava "Lorg/apache/http/HttpHost;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Lorg/apache/http/HttpHost;" "toURI" "()Ljava/lang/String;"))))
(defjava "Lorg/apache/http/HttpHost;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((h 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (and
                (let
                  ((%object-1 o))
                  (and
                    (dex-if-nez (dex-instance-of %object-1 "Lorg/apache/http/HttpHost;"))
                    (progn (setq h (dex-check-cast "Lorg/apache/http/HttpHost;" %object-1)) t)))
                (dex-if-nez
                  (dex-invoke-virtual
                    (dex-iget-object this "Lorg/apache/http/HttpHost;" "hostname" "Ljava/lang/String;")
                    "Ljava/lang/String;"
                    "equalsIgnoreCase"
                    "(Ljava/lang/String;)Z"
                    (dex-iget-object h "Lorg/apache/http/HttpHost;" "hostname" "Ljava/lang/String;"))))
              (dex-if-eq
                (dex-iget this "Lorg/apache/http/HttpHost;" "port" "I")
                (dex-iget h "Lorg/apache/http/HttpHost;" "port" "I")))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Lorg/apache/http/HttpHost;" "schemeName" "Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object h "Lorg/apache/http/HttpHost;" "schemeName" "Ljava/lang/String;")))))))))
(defjava "Lorg/apache/http/HttpHost;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-xor-int
        (dex-xor-int
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-iget-object this "Lorg/apache/http/HttpHost;" "hostname" "Ljava/lang/String;")
              "Ljava/lang/String;"
              "toLowerCase"
              "(Ljava/util/Locale;)Ljava/lang/String;"
              (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))
            "Ljava/lang/String;"
            "hashCode"
            "()I")
          (dex-iget this "Lorg/apache/http/HttpHost;" "port" "I"))
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/apache/http/HttpHost;" "schemeName" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "hashCode"
          "()I")))))
(defjava "Lorg/apache/http/HttpHost;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))))
(defjava-class "Lorg/apache/http/HttpMessage;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/HttpMessage.java")
(defjava "Lorg/apache/http/HttpMessage;" "getProtocolVersion" "()Lorg/apache/http/ProtocolVersion;" :ret
  :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "containsHeader" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "getHeaders" "(Ljava/lang/String;)[Lorg/apache/http/Header;" :ret
  :jarray :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "getFirstHeader" "(Ljava/lang/String;)Lorg/apache/http/Header;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "getLastHeader" "(Ljava/lang/String;)Lorg/apache/http/Header;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "getAllHeaders" "()[Lorg/apache/http/Header;" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "addHeader" "(Lorg/apache/http/Header;)V" :ret :void :args
  ((header :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "addHeader" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((name :jstring) (value :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "setHeader" "(Lorg/apache/http/Header;)V" :ret :void :args
  ((header :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "setHeader" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((name :jstring) (value :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "setHeaders" "([Lorg/apache/http/Header;)V" :ret :void :args
  ((headers :jarray))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "removeHeader" "(Lorg/apache/http/Header;)V" :ret :void :args
  ((header :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "removeHeaders" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "headerIterator" "()Lorg/apache/http/HeaderIterator;" :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "headerIterator"
  "(Ljava/lang/String;)Lorg/apache/http/HeaderIterator;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "getParams" "()Lorg/apache/http/params/HttpParams;" :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpMessage;" "setParams" "(Lorg/apache/http/params/HttpParams;)V" :ret :void :args
  ((params :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/HttpRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/HttpMessage;")
  :access (:public :abstract :interface)
  :source "org/apache/http/HttpRequest.java")
(defjava "Lorg/apache/http/HttpRequest;" "getRequestLine" "()Lorg/apache/http/RequestLine;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/HttpRequestInterceptor;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/HttpRequestInterceptor.java")
(defjava "Lorg/apache/http/HttpRequestInterceptor;" "process"
  "(Lorg/apache/http/HttpRequest;Lorg/apache/http/protocol/HttpContext;)V"
  :ret :void
  :args ((request :jobject) (context :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/HttpResponse;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/HttpMessage;")
  :access (:public :abstract :interface)
  :source "org/apache/http/HttpResponse.java")
(defjava "Lorg/apache/http/HttpResponse;" "getStatusLine" "()Lorg/apache/http/StatusLine;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpResponse;" "setStatusLine" "(Lorg/apache/http/StatusLine;)V" :ret :void :args
  ((statusline :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpResponse;" "setStatusLine" "(Lorg/apache/http/ProtocolVersion;I)V" :ret :void
  :args ((ver :jobject) (code :jint))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpResponse;" "setStatusLine"
  "(Lorg/apache/http/ProtocolVersion;ILjava/lang/String;)V"
  :ret :void
  :args ((ver :jobject) (code :jint) (reason :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpResponse;" "setStatusCode" "(I)V" :ret :void :args
  ((code :jint))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpResponse;" "setReasonPhrase" "(Ljava/lang/String;)V" :ret :void :args
  ((reason :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpResponse;" "getEntity" "()Lorg/apache/http/HttpEntity;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpResponse;" "setEntity" "(Lorg/apache/http/HttpEntity;)V" :ret :void :args
  ((entity :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpResponse;" "getLocale" "()Ljava/util/Locale;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/HttpResponse;" "setLocale" "(Ljava/util/Locale;)V" :ret :void :args
  ((loc :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/HttpResponseInterceptor;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/HttpResponseInterceptor.java")
(defjava "Lorg/apache/http/HttpResponseInterceptor;" "process"
  "(Lorg/apache/http/HttpResponse;Lorg/apache/http/protocol/HttpContext;)V"
  :ret :void
  :args ((response :jobject) (context :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/HttpStatus;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/HttpStatus.java")
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_CONTINUE" "I" :type :jint :access
  (:public :static :final)
  :value 100)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_OK" "I" :type :jint :access
  (:public :static :final)
  :value 200)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_CREATED" "I" :type :jint :access
  (:public :static :final)
  :value 201)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_ACCEPTED" "I" :type :jint :access
  (:public :static :final)
  :value 202)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_NO_CONTENT" "I" :type :jint :access
  (:public :static :final)
  :value 204)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_PARTIAL_CONTENT" "I" :type :jint :access
  (:public :static :final)
  :value 206)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_MULTIPLE_CHOICES" "I" :type :jint :access
  (:public :static :final)
  :value 300)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_MOVED_PERMANENTLY" "I" :type :jint :access
  (:public :static :final)
  :value 301)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_MOVED_TEMPORARILY" "I" :type :jint :access
  (:public :static :final)
  :value 302)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_SEE_OTHER" "I" :type :jint :access
  (:public :static :final)
  :value 303)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_NOT_MODIFIED" "I" :type :jint :access
  (:public :static :final)
  :value 304)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_TEMPORARY_REDIRECT" "I" :type :jint :access
  (:public :static :final)
  :value 307)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_BAD_REQUEST" "I" :type :jint :access
  (:public :static :final)
  :value 400)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_UNAUTHORIZED" "I" :type :jint :access
  (:public :static :final)
  :value 401)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_FORBIDDEN" "I" :type :jint :access
  (:public :static :final)
  :value 403)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_NOT_FOUND" "I" :type :jint :access
  (:public :static :final)
  :value 404)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_REQUEST_TIMEOUT" "I" :type :jint :access
  (:public :static :final)
  :value 408)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_INTERNAL_SERVER_ERROR" "I" :type :jint :access
  (:public :static :final)
  :value 500)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_NOT_IMPLEMENTED" "I" :type :jint :access
  (:public :static :final)
  :value 501)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_BAD_GATEWAY" "I" :type :jint :access
  (:public :static :final)
  :value 502)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_SERVICE_UNAVAILABLE" "I" :type :jint :access
  (:public :static :final)
  :value 503)
(defjava-field "Lorg/apache/http/HttpStatus;" "SC_GATEWAY_TIMEOUT" "I" :type :jint :access
  (:public :static :final)
  :value 504)
(defjava-class "Lorg/apache/http/HttpVersion;" :super "Lorg/apache/http/ProtocolVersion;" :access
  (:public :final)
  :source "org/apache/http/HttpVersion.java")
(defjava-field "Lorg/apache/http/HttpVersion;" "HTTP" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "HTTP"))
(defjava-field "Lorg/apache/http/HttpVersion;" "HTTP_0_9" "Lorg/apache/http/HttpVersion;" :type :jobject
  :access (:public :static :final))
(defjava-field "Lorg/apache/http/HttpVersion;" "HTTP_1_0" "Lorg/apache/http/HttpVersion;" :type :jobject
  :access (:public :static :final))
(defjava-field "Lorg/apache/http/HttpVersion;" "HTTP_1_1" "Lorg/apache/http/HttpVersion;" :type :jobject
  :access (:public :static :final))
(defjava "Lorg/apache/http/HttpVersion;" "<init>" "(II)V" :ret :void :args
  ((major :jint) (minor :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/ProtocolVersion;" "<init>" "(Ljava/lang/String;II)V"
      (dex-sget-object "Lorg/apache/http/HttpVersion;" "HTTP" "Ljava/lang/String;")
      major
      minor)))
(defjava "Lorg/apache/http/HttpVersion;" "forVersion" "(II)Lorg/apache/http/ProtocolVersion;" :ret :jobject
  :args ((major :jint) (minor :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-eq major (dex-iget this "Lorg/apache/http/ProtocolVersion;" "major" "I"))
          (dex-if-eq minor (dex-iget this "Lorg/apache/http/ProtocolVersion;" "minor" "I")))
        this
        (let
          ((%new-1 (dex-new-instance "Lorg/apache/http/HttpVersion;")))
          (dex-invoke-direct %new-1 "Lorg/apache/http/HttpVersion;" "<init>" "(II)V" major minor)
          %new-1)))))
(defjava "Lorg/apache/http/HttpVersion;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Lorg/apache/http/HttpVersion;" "HTTP_0_9" "Lorg/apache/http/HttpVersion;"
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/HttpVersion;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/HttpVersion;" "<init>" "(II)V" 0 9)
        %new-1))
    (dex-sput-object "Lorg/apache/http/HttpVersion;" "HTTP_1_0" "Lorg/apache/http/HttpVersion;"
      (let
        ((%new-2 (dex-new-instance "Lorg/apache/http/HttpVersion;")))
        (dex-invoke-direct %new-2 "Lorg/apache/http/HttpVersion;" "<init>" "(II)V" 1 0)
        %new-2))
    (dex-sput-object "Lorg/apache/http/HttpVersion;" "HTTP_1_1" "Lorg/apache/http/HttpVersion;"
      (let
        ((%new-3 (dex-new-instance "Lorg/apache/http/HttpVersion;")))
        (dex-invoke-direct %new-3 "Lorg/apache/http/HttpVersion;" "<init>" "(II)V" 1 1)
        %new-3))))
(defjava-class "Lorg/apache/http/NameValuePair;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/NameValuePair.java")
(defjava "Lorg/apache/http/NameValuePair;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/NameValuePair;" "getValue" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/NoHttpResponseException;" :super "Ljava/io/IOException;" :access
  (:public)
  :source "org/apache/http/NoHttpResponseException.java")
(defjava "Lorg/apache/http/NoHttpResponseException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava-class "Lorg/apache/http/ParseException;" :super "Ljava/lang/RuntimeException;" :access
  (:public)
  :source "org/apache/http/ParseException.java")
(defjava "Lorg/apache/http/ParseException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "()V")))
(defjava "Lorg/apache/http/ParseException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava-class "Lorg/apache/http/ProtocolException;" :super "Lorg/apache/http/HttpException;" :access
  (:public)
  :source "org/apache/http/ProtocolException.java")
(defjava "Lorg/apache/http/ProtocolException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/HttpException;" "<init>" "()V")))
(defjava "Lorg/apache/http/ProtocolException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/HttpException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava "Lorg/apache/http/ProtocolException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret :void
  :args ((message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/HttpException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      message
      cause)))
(defjava-class "Lorg/apache/http/ProtocolVersion;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/io/Serializable;" "Ljava/lang/Cloneable;")
  :access (:public)
  :source "org/apache/http/ProtocolVersion.java")
(defjava-field "Lorg/apache/http/ProtocolVersion;" "protocol" "Ljava/lang/String;" :type :jstring :access
  (:protected :final))
(defjava-field "Lorg/apache/http/ProtocolVersion;" "major" "I" :type :jint :access (:protected :final))
(defjava-field "Lorg/apache/http/ProtocolVersion;" "minor" "I" :type :jint :access (:protected :final))
(defjava "Lorg/apache/http/ProtocolVersion;" "<init>" "(Ljava/lang/String;II)V" :ret :void :args
  ((protocol :jstring) (major :jint) (minor :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz protocol)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Protocol name may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/ProtocolVersion;" "protocol" "Ljava/lang/String;" protocol)
    (dex-iput this "Lorg/apache/http/ProtocolVersion;" "major" "I" major)
    (dex-iput this "Lorg/apache/http/ProtocolVersion;" "minor" "I" minor)))
(defjava "Lorg/apache/http/ProtocolVersion;" "getProtocol" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/ProtocolVersion;" "protocol" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/ProtocolVersion;" "getMajor" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Lorg/apache/http/ProtocolVersion;" "major" "I"))))
(defjava "Lorg/apache/http/ProtocolVersion;" "getMinor" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Lorg/apache/http/ProtocolVersion;" "minor" "I"))))
(defjava "Lorg/apache/http/ProtocolVersion;" "forVersion" "(II)Lorg/apache/http/ProtocolVersion;" :ret :jobject
  :args ((major :jint) (minor :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-eq major (dex-iget this "Lorg/apache/http/ProtocolVersion;" "major" "I"))
          (dex-if-eq minor (dex-iget this "Lorg/apache/http/ProtocolVersion;" "minor" "I")))
        this
        (let
          ((%new-1 (dex-new-instance "Lorg/apache/http/ProtocolVersion;")))
          (dex-invoke-direct %new-1 "Lorg/apache/http/ProtocolVersion;" "<init>" "(Ljava/lang/String;II)V"
            (dex-iget-object this "Lorg/apache/http/ProtocolVersion;" "protocol" "Ljava/lang/String;")
            major
            minor)
          %new-1)))))
(defjava "Lorg/apache/http/ProtocolVersion;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-xor-int
        (dex-xor-int
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/apache/http/ProtocolVersion;" "protocol" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "hashCode"
            "()I")
          (dex-mul-int (dex-iget this "Lorg/apache/http/ProtocolVersion;" "major" "I") 100000))
        (dex-iget this "Lorg/apache/http/ProtocolVersion;" "minor" "I")))))
(defjava "Lorg/apache/http/ProtocolVersion;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((v 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (and
                (let
                  ((%object-1 o))
                  (and
                    (dex-if-nez (dex-instance-of %object-1 "Lorg/apache/http/ProtocolVersion;"))
                    (progn (setq v (dex-check-cast "Lorg/apache/http/ProtocolVersion;" %object-1)) t)))
                (dex-if-nez
                  (dex-invoke-virtual
                    (dex-iget-object this "Lorg/apache/http/ProtocolVersion;" "protocol" "Ljava/lang/String;")
                    "Ljava/lang/String;"
                    "equals"
                    "(Ljava/lang/Object;)Z"
                    (dex-iget-object v "Lorg/apache/http/ProtocolVersion;" "protocol" "Ljava/lang/String;"))))
              (dex-if-eq
                (dex-iget this "Lorg/apache/http/ProtocolVersion;" "major" "I")
                (dex-iget v "Lorg/apache/http/ProtocolVersion;" "major" "I")))
            (dex-if-eq
              (dex-iget this "Lorg/apache/http/ProtocolVersion;" "minor" "I")
              (dex-iget v "Lorg/apache/http/ProtocolVersion;" "minor" "I"))))))))
(defjava "Lorg/apache/http/ProtocolVersion;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Lorg/apache/http/ProtocolVersion;" "protocol" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 47)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Lorg/apache/http/ProtocolVersion;" "major" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 46)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Lorg/apache/http/ProtocolVersion;" "minor" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Lorg/apache/http/ProtocolVersion;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))))
(defjava-class "Lorg/apache/http/RequestLine;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/RequestLine.java")
(defjava "Lorg/apache/http/RequestLine;" "getMethod" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/RequestLine;" "getProtocolVersion" "()Lorg/apache/http/ProtocolVersion;" :ret
  :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/RequestLine;" "getUri" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/StatusLine;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/StatusLine.java")
(defjava "Lorg/apache/http/StatusLine;" "getProtocolVersion" "()Lorg/apache/http/ProtocolVersion;" :ret
  :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/StatusLine;" "getStatusCode" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Lorg/apache/http/StatusLine;" "getReasonPhrase" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/auth/AuthScope;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "org/apache/http/auth/AuthScope.java")
(defjava-field "Lorg/apache/http/auth/AuthScope;" "ANY_HOST" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final))
(defjava-field "Lorg/apache/http/auth/AuthScope;" "ANY_REALM" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final))
(defjava-field "Lorg/apache/http/auth/AuthScope;" "ANY_SCHEME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final))
(defjava-field "Lorg/apache/http/auth/AuthScope;" "ANY_PORT" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Lorg/apache/http/auth/AuthScope;" "ANY" "Lorg/apache/http/auth/AuthScope;" :type :jobject
  :access (:public :static :final))
(defjava-field "Lorg/apache/http/auth/AuthScope;" "scheme" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Lorg/apache/http/auth/AuthScope;" "realm" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Lorg/apache/http/auth/AuthScope;" "host" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Lorg/apache/http/auth/AuthScope;" "port" "I" :type :jint :access (:private :final))
(defjava "Lorg/apache/http/auth/AuthScope;" "<init>"
  "(Ljava/lang/String;ILjava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((host :jstring) (port :jint) (realm :jstring) (scheme :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/auth/AuthScope;" "host" "Ljava/lang/String;"
      (if
        (dex-if-nez host)
        (dex-invoke-virtual host "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;"
          (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))
        0))
    (dex-iput this "Lorg/apache/http/auth/AuthScope;" "port" "I"
      (if (dex-if-ltz port) (dex-sget "Lorg/apache/http/auth/AuthScope;" "ANY_PORT" "I") port))
    (dex-iput-object this "Lorg/apache/http/auth/AuthScope;" "realm" "Ljava/lang/String;" realm)
    (dex-iput-object this "Lorg/apache/http/auth/AuthScope;" "scheme" "Ljava/lang/String;"
      (if
        (dex-if-nez scheme)
        (dex-invoke-virtual scheme "Ljava/lang/String;" "toUpperCase" "(Ljava/util/Locale;)Ljava/lang/String;"
          (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))
        0))))
(defjava "Lorg/apache/http/auth/AuthScope;" "<init>" "(Ljava/lang/String;ILjava/lang/String;)V" :ret :void
  :args ((host :jstring) (port :jint) (realm :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/auth/AuthScope;" "<init>"
      "(Ljava/lang/String;ILjava/lang/String;Ljava/lang/String;)V"
      host
      port
      realm
      (dex-sget-object "Lorg/apache/http/auth/AuthScope;" "ANY_SCHEME" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/auth/AuthScope;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((host :jstring) (port :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/auth/AuthScope;" "<init>"
      "(Ljava/lang/String;ILjava/lang/String;Ljava/lang/String;)V"
      host
      port
      (dex-sget-object "Lorg/apache/http/auth/AuthScope;" "ANY_REALM" "Ljava/lang/String;")
      (dex-sget-object "Lorg/apache/http/auth/AuthScope;" "ANY_SCHEME" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/auth/AuthScope;" "<init>" "(Lorg/apache/http/auth/AuthScope;)V" :ret :void :args
  ((authscope :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/auth/AuthScope;" "<init>"
      "(Ljava/lang/String;ILjava/lang/String;Ljava/lang/String;)V"
      (dex-iget-object authscope "Lorg/apache/http/auth/AuthScope;" "host" "Ljava/lang/String;")
      (dex-iget authscope "Lorg/apache/http/auth/AuthScope;" "port" "I")
      (dex-iget-object authscope "Lorg/apache/http/auth/AuthScope;" "realm" "Ljava/lang/String;")
      (dex-iget-object authscope "Lorg/apache/http/auth/AuthScope;" "scheme" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/auth/AuthScope;" "getHost" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "host" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/auth/AuthScope;" "getPort" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Lorg/apache/http/auth/AuthScope;" "port" "I"))))
(defjava "Lorg/apache/http/auth/AuthScope;" "getRealm" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "realm" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/auth/AuthScope;" "getScheme" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "scheme" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/auth/AuthScope;" "match" "(Lorg/apache/http/auth/AuthScope;)I" :ret :jint :args
  ((that :jobject))
  :access (:public)
  (block method
    (let
      ((factor 0))
      (if
        (dex-if-nez
          (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
            (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "scheme" "Ljava/lang/String;")
            (dex-iget-object that "Lorg/apache/http/auth/AuthScope;" "scheme" "Ljava/lang/String;")))
        (setq factor (dex-add-int factor 1))
        (when
          (and
            (dex-if-nez
              (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "scheme" "Ljava/lang/String;"))
            (dex-if-nez
              (dex-iget-object that "Lorg/apache/http/auth/AuthScope;" "scheme" "Ljava/lang/String;")))
          (return-from method -1)))
      (if
        (dex-if-nez
          (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
            (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "realm" "Ljava/lang/String;")
            (dex-iget-object that "Lorg/apache/http/auth/AuthScope;" "realm" "Ljava/lang/String;")))
        (setq factor (dex-add-int factor 2))
        (when
          (and
            (dex-if-nez
              (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "realm" "Ljava/lang/String;"))
            (dex-if-nez
              (dex-iget-object that "Lorg/apache/http/auth/AuthScope;" "realm" "Ljava/lang/String;")))
          (return-from method -1)))
      (if
        (dex-if-eq
          (dex-iget this "Lorg/apache/http/auth/AuthScope;" "port" "I")
          (dex-iget that "Lorg/apache/http/auth/AuthScope;" "port" "I"))
        (setq factor (dex-add-int factor 4))
        (when
          (and
            (dex-if-ne
              (dex-iget this "Lorg/apache/http/auth/AuthScope;" "port" "I")
              (dex-sget "Lorg/apache/http/auth/AuthScope;" "ANY_PORT" "I"))
            (dex-if-ne
              (dex-iget that "Lorg/apache/http/auth/AuthScope;" "port" "I")
              (dex-sget "Lorg/apache/http/auth/AuthScope;" "ANY_PORT" "I")))
          (return-from method -1)))
      (if
        (dex-if-nez
          (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
            (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "host" "Ljava/lang/String;")
            (dex-iget-object that "Lorg/apache/http/auth/AuthScope;" "host" "Ljava/lang/String;")))
        (setq factor (dex-add-int factor 8))
        (when
          (and
            (dex-if-nez (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "host" "Ljava/lang/String;"))
            (dex-if-nez (dex-iget-object that "Lorg/apache/http/auth/AuthScope;" "host" "Ljava/lang/String;")))
          (return-from method -1)))
      (return-from method factor))))
(defjava "Lorg/apache/http/auth/AuthScope;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                  (let
                    ((%object-1 o))
                    (and
                      (dex-if-nez (dex-instance-of %object-1 "Lorg/apache/http/auth/AuthScope;"))
                      (progn (setq a (dex-check-cast "Lorg/apache/http/auth/AuthScope;" %object-1)) t)))
                  (dex-if-nez
                    (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                      (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "host" "Ljava/lang/String;")
                      (dex-iget-object a "Lorg/apache/http/auth/AuthScope;" "host" "Ljava/lang/String;"))))
                (dex-if-eq
                  (dex-iget this "Lorg/apache/http/auth/AuthScope;" "port" "I")
                  (dex-iget a "Lorg/apache/http/auth/AuthScope;" "port" "I")))
              (dex-if-nez
                (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                  (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "realm" "Ljava/lang/String;")
                  (dex-iget-object a "Lorg/apache/http/auth/AuthScope;" "realm" "Ljava/lang/String;"))))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "scheme" "Ljava/lang/String;")
                (dex-iget-object a "Lorg/apache/http/auth/AuthScope;" "scheme" "Ljava/lang/String;")))))))))
(defjava "Lorg/apache/http/auth/AuthScope;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Objects;" "hash" "([Ljava/lang/Object;)I"
        (let
          ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 4)))
          (dex-aput-object %varargs-1 0
            (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "host" "Ljava/lang/String;"))
          (dex-aput-object %varargs-1 1
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-iget this "Lorg/apache/http/auth/AuthScope;" "port" "I")))
          (dex-aput-object %varargs-1 2
            (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "realm" "Ljava/lang/String;"))
          (dex-aput-object %varargs-1 3
            (dex-iget-object this "Lorg/apache/http/auth/AuthScope;" "scheme" "Ljava/lang/String;"))
          %varargs-1)))))
(defjava "Lorg/apache/http/auth/AuthScope;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Lorg/apache/http/auth/AuthScope;" "ANY_HOST" "Ljava/lang/String;" 0)
    (dex-sput-object "Lorg/apache/http/auth/AuthScope;" "ANY_REALM" "Ljava/lang/String;" 0)
    (dex-sput-object "Lorg/apache/http/auth/AuthScope;" "ANY_SCHEME" "Ljava/lang/String;" 0)
    (dex-sput-object "Lorg/apache/http/auth/AuthScope;" "ANY" "Lorg/apache/http/auth/AuthScope;"
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/auth/AuthScope;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/auth/AuthScope;" "<init>"
          "(Ljava/lang/String;ILjava/lang/String;Ljava/lang/String;)V"
          (dex-sget-object "Lorg/apache/http/auth/AuthScope;" "ANY_HOST" "Ljava/lang/String;")
          (dex-sget "Lorg/apache/http/auth/AuthScope;" "ANY_PORT" "I")
          (dex-sget-object "Lorg/apache/http/auth/AuthScope;" "ANY_REALM" "Ljava/lang/String;")
          (dex-sget-object "Lorg/apache/http/auth/AuthScope;" "ANY_SCHEME" "Ljava/lang/String;"))
        %new-1))))
(defjava-class "Lorg/apache/http/auth/Credentials;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/auth/Credentials.java")
(defjava "Lorg/apache/http/auth/Credentials;" "getUserPrincipal" "()Ljava/security/Principal;" :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/auth/Credentials;" "getPassword" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/auth/UsernamePasswordCredentials;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/auth/Credentials;")
  :access (:public)
  :source "org/apache/http/auth/UsernamePasswordCredentials.java")
(defjava-field "Lorg/apache/http/auth/UsernamePasswordCredentials;" "userName" "Ljava/lang/String;" :type
  :jstring :access
  (:private :final))
(defjava-field "Lorg/apache/http/auth/UsernamePasswordCredentials;" "password" "Ljava/lang/String;" :type
  :jstring :access
  (:private :final))
(defjava "Lorg/apache/http/auth/UsernamePasswordCredentials;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((user-name :jstring) (password :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz user-name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Username may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/auth/UsernamePasswordCredentials;" "userName" "Ljava/lang/String;"
      user-name)
    (dex-iput-object this "Lorg/apache/http/auth/UsernamePasswordCredentials;" "password" "Ljava/lang/String;"
      password)))
(defjava "Lorg/apache/http/auth/UsernamePasswordCredentials;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((username-password :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (let
      ((colon (dex-invoke-virtual username-password "Ljava/lang/String;" "indexOf" "(I)I" 58)))
      (dex-iput-object this "Lorg/apache/http/auth/UsernamePasswordCredentials;" "userName"
        "Ljava/lang/String;"
        (if
          (dex-if-gez colon)
          (dex-invoke-virtual username-password "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0
            colon)
          username-password))
      (dex-iput-object this "Lorg/apache/http/auth/UsernamePasswordCredentials;" "password"
        "Ljava/lang/String;"
        (if
          (dex-if-gez colon)
          (dex-invoke-virtual username-password "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
            (dex-add-int colon 1))
          0)))))
(defjava "Lorg/apache/http/auth/UsernamePasswordCredentials;" "getUserName" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/auth/UsernamePasswordCredentials;" "userName"
        "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/auth/UsernamePasswordCredentials;" "getUserPrincipal" "()Ljava/security/Principal;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-custom "Ljava/security/Principal;" "getName" "()Ljava/lang/String;"
        (:invoke-direct "Lorg/apache/http/auth/UsernamePasswordCredentials;" "lambda$getUserPrincipal$0"
          "()Ljava/lang/String;")
        this))))
(defjava "Lorg/apache/http/auth/UsernamePasswordCredentials;" "getPassword" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/auth/UsernamePasswordCredentials;" "password"
        "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/auth/UsernamePasswordCredentials;" "lambda$getUserPrincipal$0"
  "()Ljava/lang/String;"
  :ret :jstring
  :args ()
  :access (:private :synthetic)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/auth/UsernamePasswordCredentials;" "userName"
        "Ljava/lang/String;"))))
(defjava-class "Lorg/apache/http/client/ClientProtocolException;" :super "Ljava/io/IOException;" :access
  (:public)
  :source "org/apache/http/client/ClientProtocolException.java")
(defjava "Lorg/apache/http/client/ClientProtocolException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/io/IOException;" "<init>" "()V")))
(defjava "Lorg/apache/http/client/ClientProtocolException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((s :jstring))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V" s)))
(defjava "Lorg/apache/http/client/ClientProtocolException;" "<init>" "(Ljava/lang/Throwable;)V" :ret :void
  :args ((cause :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/io/IOException;" "<init>" "(Ljava/lang/Throwable;)V" cause)))
(defjava "Lorg/apache/http/client/ClientProtocolException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      message
      cause)))
(defjava-class "Lorg/apache/http/client/CookieStore;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/client/CookieStore.java")
(defjava "Lorg/apache/http/client/CookieStore;" "addCookie" "(Lorg/apache/http/cookie/Cookie;)V" :ret :void
  :args ((cookie :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/CookieStore;" "getCookies" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/CookieStore;" "clearExpired" "(Ljava/util/Date;)Z" :ret :jboolean :args
  ((date :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/CookieStore;" "clear" "()V" :ret :void :args () :access (:public :abstract))
(defjava-class "Lorg/apache/http/client/CredentialsProvider;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/client/CredentialsProvider.java")
(defjava "Lorg/apache/http/client/CredentialsProvider;" "setCredentials"
  "(Lorg/apache/http/auth/AuthScope;Lorg/apache/http/auth/Credentials;)V"
  :ret :void
  :args ((authscope :jobject) (credentials :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/CredentialsProvider;" "getCredentials"
  "(Lorg/apache/http/auth/AuthScope;)Lorg/apache/http/auth/Credentials;"
  :ret :jobject
  :args ((authscope :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/CredentialsProvider;" "clear" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/client/HttpClient;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/client/HttpClient.java")
(defjava "Lorg/apache/http/client/HttpClient;" "getParams" "()Lorg/apache/http/params/HttpParams;" :ret
  :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/HttpClient;" "getConnectionManager"
  "()Lorg/apache/http/conn/ClientConnectionManager;"
  :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/HttpClient;" "execute"
  "(Lorg/apache/http/client/methods/HttpUriRequest;)Lorg/apache/http/HttpResponse;"
  :ret :jobject
  :args ((request :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/HttpClient;" "execute"
  "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/protocol/HttpContext;)Lorg/apache/http/HttpResponse;"
  :ret :jobject
  :args ((request :jobject) (context :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/HttpClient;" "execute"
  "(Lorg/apache/http/HttpHost;Lorg/apache/http/HttpRequest;)Lorg/apache/http/HttpResponse;"
  :ret :jobject
  :args ((target :jobject) (request :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/HttpClient;" "execute"
  "(Lorg/apache/http/HttpHost;Lorg/apache/http/HttpRequest;Lorg/apache/http/protocol/HttpContext;)Lorg/apache/http/HttpResponse;"
  :ret :jobject
  :args ((target :jobject) (request :jobject) (context :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/HttpClient;" "execute"
  "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/client/ResponseHandler;)Ljava/lang/Object;"
  :ret :jobject
  :args ((request :jobject) (response-handler :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/HttpClient;" "execute"
  "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/client/ResponseHandler;Lorg/apache/http/protocol/HttpContext;)Ljava/lang/Object;"
  :ret :jobject
  :args ((request :jobject) (response-handler :jobject) (context :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/client/HttpRequestRetryHandler;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/client/HttpRequestRetryHandler.java")
(defjava "Lorg/apache/http/client/HttpRequestRetryHandler;" "retryRequest"
  "(Ljava/io/IOException;ILorg/apache/http/protocol/HttpContext;)Z"
  :ret :jboolean
  :args ((exception :jobject) (execution-count :jint) (context :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/client/HttpResponseException;" :super
  "Lorg/apache/http/client/ClientProtocolException;"
  :access (:public)
  :source "org/apache/http/client/HttpResponseException.java")
(defjava-field "Lorg/apache/http/client/HttpResponseException;" "statusCode" "I" :type :jint :access
  (:private :final))
(defjava "Lorg/apache/http/client/HttpResponseException;" "<init>" "(ILjava/lang/String;)V" :ret :void :args
  ((status-code :jint) (s :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/ClientProtocolException;" "<init>" "(Ljava/lang/String;)V"
      s)
    (dex-iput this "Lorg/apache/http/client/HttpResponseException;" "statusCode" "I" status-code)))
(defjava "Lorg/apache/http/client/HttpResponseException;" "getStatusCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Lorg/apache/http/client/HttpResponseException;" "statusCode" "I"))))
(defjava-class "Lorg/apache/http/client/RedirectHandler;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/client/RedirectHandler.java")
(defjava "Lorg/apache/http/client/RedirectHandler;" "isRedirectRequested"
  "(Lorg/apache/http/HttpResponse;Lorg/apache/http/protocol/HttpContext;)Z"
  :ret :jboolean
  :args ((response :jobject) (context :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/RedirectHandler;" "getLocationURI"
  "(Lorg/apache/http/HttpResponse;Lorg/apache/http/protocol/HttpContext;)Ljava/net/URI;"
  :ret :jobject
  :args ((response :jobject) (context :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/client/ResponseHandler;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/client/ResponseHandler.java")
(defjava "Lorg/apache/http/client/ResponseHandler;" "handleResponse"
  "(Lorg/apache/http/HttpResponse;)Ljava/lang/Object;"
  :ret :jobject
  :args ((response :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/client/entity/UrlEncodedFormEntity;" :super
  "Lorg/apache/http/entity/StringEntity;"
  :access (:public)
  :source "org/apache/http/client/entity/UrlEncodedFormEntity.java")
(defjava "Lorg/apache/http/client/entity/UrlEncodedFormEntity;" "<init>"
  "(Ljava/util/List;Ljava/lang/String;)V"
  :ret :void
  :args ((parameters :jobject) (encoding :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/entity/StringEntity;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-invoke-static "Lorg/apache/http/client/utils/URLEncodedUtils;" "format"
        "(Ljava/util/List;Ljava/lang/String;)Ljava/lang/String;"
        parameters
        encoding)
      encoding)
    (dex-invoke-virtual this "Lorg/apache/http/client/entity/UrlEncodedFormEntity;" "setContentType"
      "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "application/x-www-form-urlencoded"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez encoding)
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "; charset="))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                encoding)
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Lorg/apache/http/client/entity/UrlEncodedFormEntity;" "<init>" "(Ljava/util/List;)V" :ret :void :args
  ((parameters :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/entity/UrlEncodedFormEntity;" "<init>"
      "(Ljava/util/List;Ljava/lang/String;)V"
      parameters
      (dex-const-string "ISO-8859-1"))))
(defjava-class "Lorg/apache/http/client/methods/AbortableHttpRequest;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/client/methods/AbortableHttpRequest.java")
(defjava "Lorg/apache/http/client/methods/AbortableHttpRequest;" "abort" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/client/methods/HttpDelete;" :super
  "Lorg/apache/http/client/methods/HttpRequestBase;"
  :access (:public)
  :source "org/apache/http/client/methods/HttpDelete.java")
(defjava-field "Lorg/apache/http/client/methods/HttpDelete;" "METHOD_NAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "DELETE"))
(defjava "Lorg/apache/http/client/methods/HttpDelete;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")))
(defjava "Lorg/apache/http/client/methods/HttpDelete;" "<init>" "(Ljava/net/URI;)V" :ret :void :args
  ((uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpDelete;" "setURI" "(Ljava/net/URI;)V" uri)))
(defjava "Lorg/apache/http/client/methods/HttpDelete;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((uri :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpDelete;" "setURI" "(Ljava/net/URI;)V"
      (dex-invoke-static "Ljava/net/URI;" "create" "(Ljava/lang/String;)Ljava/net/URI;" uri))))
(defjava "Lorg/apache/http/client/methods/HttpDelete;" "getMethod" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Lorg/apache/http/client/methods/HttpDelete;" "METHOD_NAME" "Ljava/lang/String;"))))
(defjava-class "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" :super
  "Lorg/apache/http/client/methods/HttpRequestBase;"
  :interfaces ("Lorg/apache/http/HttpEntityEnclosingRequest;")
  :access (:public :abstract)
  :source "org/apache/http/client/methods/HttpEntityEnclosingRequestBase.java")
(defjava-field "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "entity"
  "Lorg/apache/http/HttpEntity;"
  :type :jobject
  :access (:private))
(defjava "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")))
(defjava "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "getEntity"
  "()Lorg/apache/http/HttpEntity;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "entity"
        "Lorg/apache/http/HttpEntity;"))))
(defjava "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "setEntity"
  "(Lorg/apache/http/HttpEntity;)V"
  :ret :void
  :args ((entity :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "entity"
      "Lorg/apache/http/HttpEntity;"
      entity)))
(defjava "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "expectContinue" "()Z" :ret
  :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((expect (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "getFirstHeader" "(Ljava/lang/String;)Lorg/apache/http/Header;" (dex-const-string "Expect"))))
      (return-from method
        (b2i
          (and
            (dex-if-nez expect)
            (dex-if-nez
              (dex-invoke-virtual
                (dex-const-string "100-continue")
                "Ljava/lang/String;"
                "equalsIgnoreCase"
                "(Ljava/lang/String;)Z"
                (dex-invoke-interface expect "Lorg/apache/http/Header;" "getValue" "()Ljava/lang/String;")))))))))
(defjava-class "Lorg/apache/http/client/methods/HttpGet;" :super
  "Lorg/apache/http/client/methods/HttpRequestBase;"
  :access (:public)
  :source "org/apache/http/client/methods/HttpGet.java")
(defjava-field "Lorg/apache/http/client/methods/HttpGet;" "METHOD_NAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "GET"))
(defjava "Lorg/apache/http/client/methods/HttpGet;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")))
(defjava "Lorg/apache/http/client/methods/HttpGet;" "<init>" "(Ljava/net/URI;)V" :ret :void :args
  ((uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpGet;" "setURI" "(Ljava/net/URI;)V" uri)))
(defjava "Lorg/apache/http/client/methods/HttpGet;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((uri :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpGet;" "setURI" "(Ljava/net/URI;)V"
      (dex-invoke-static "Ljava/net/URI;" "create" "(Ljava/lang/String;)Ljava/net/URI;" uri))))
(defjava "Lorg/apache/http/client/methods/HttpGet;" "getMethod" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Lorg/apache/http/client/methods/HttpGet;" "METHOD_NAME" "Ljava/lang/String;"))))
(defjava-class "Lorg/apache/http/client/methods/HttpHead;" :super
  "Lorg/apache/http/client/methods/HttpRequestBase;"
  :access (:public)
  :source "org/apache/http/client/methods/HttpHead.java")
(defjava-field "Lorg/apache/http/client/methods/HttpHead;" "METHOD_NAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "HEAD"))
(defjava "Lorg/apache/http/client/methods/HttpHead;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")))
(defjava "Lorg/apache/http/client/methods/HttpHead;" "<init>" "(Ljava/net/URI;)V" :ret :void :args
  ((uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpHead;" "setURI" "(Ljava/net/URI;)V" uri)))
(defjava "Lorg/apache/http/client/methods/HttpHead;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((uri :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpHead;" "setURI" "(Ljava/net/URI;)V"
      (dex-invoke-static "Ljava/net/URI;" "create" "(Ljava/lang/String;)Ljava/net/URI;" uri))))
(defjava "Lorg/apache/http/client/methods/HttpHead;" "getMethod" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Lorg/apache/http/client/methods/HttpHead;" "METHOD_NAME" "Ljava/lang/String;"))))
(defjava-class "Lorg/apache/http/client/methods/HttpOptions;" :super
  "Lorg/apache/http/client/methods/HttpRequestBase;"
  :access (:public)
  :source "org/apache/http/client/methods/HttpOptions.java")
(defjava-field "Lorg/apache/http/client/methods/HttpOptions;" "METHOD_NAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "OPTIONS"))
(defjava "Lorg/apache/http/client/methods/HttpOptions;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")))
(defjava "Lorg/apache/http/client/methods/HttpOptions;" "<init>" "(Ljava/net/URI;)V" :ret :void :args
  ((uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpOptions;" "setURI" "(Ljava/net/URI;)V" uri)))
(defjava "Lorg/apache/http/client/methods/HttpOptions;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((uri :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpOptions;" "setURI" "(Ljava/net/URI;)V"
      (dex-invoke-static "Ljava/net/URI;" "create" "(Ljava/lang/String;)Ljava/net/URI;" uri))))
(defjava "Lorg/apache/http/client/methods/HttpOptions;" "getMethod" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Lorg/apache/http/client/methods/HttpOptions;" "METHOD_NAME" "Ljava/lang/String;"))))
(defjava-class "Lorg/apache/http/client/methods/HttpPost;" :super
  "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;"
  :access (:public)
  :source "org/apache/http/client/methods/HttpPost.java")
(defjava-field "Lorg/apache/http/client/methods/HttpPost;" "METHOD_NAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "POST"))
(defjava "Lorg/apache/http/client/methods/HttpPost;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "<init>" "()V")))
(defjava "Lorg/apache/http/client/methods/HttpPost;" "<init>" "(Ljava/net/URI;)V" :ret :void :args
  ((uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpPost;" "setURI" "(Ljava/net/URI;)V" uri)))
(defjava "Lorg/apache/http/client/methods/HttpPost;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((uri :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpPost;" "setURI" "(Ljava/net/URI;)V"
      (dex-invoke-static "Ljava/net/URI;" "create" "(Ljava/lang/String;)Ljava/net/URI;" uri))))
(defjava "Lorg/apache/http/client/methods/HttpPost;" "getMethod" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Lorg/apache/http/client/methods/HttpPost;" "METHOD_NAME" "Ljava/lang/String;"))))
(defjava-class "Lorg/apache/http/client/methods/HttpPut;" :super
  "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;"
  :access (:public)
  :source "org/apache/http/client/methods/HttpPut.java")
(defjava-field "Lorg/apache/http/client/methods/HttpPut;" "METHOD_NAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "PUT"))
(defjava "Lorg/apache/http/client/methods/HttpPut;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "<init>" "()V")))
(defjava "Lorg/apache/http/client/methods/HttpPut;" "<init>" "(Ljava/net/URI;)V" :ret :void :args
  ((uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpPut;" "setURI" "(Ljava/net/URI;)V" uri)))
(defjava "Lorg/apache/http/client/methods/HttpPut;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((uri :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpEntityEnclosingRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpPut;" "setURI" "(Ljava/net/URI;)V"
      (dex-invoke-static "Ljava/net/URI;" "create" "(Ljava/lang/String;)Ljava/net/URI;" uri))))
(defjava "Lorg/apache/http/client/methods/HttpPut;" "getMethod" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Lorg/apache/http/client/methods/HttpPut;" "METHOD_NAME" "Ljava/lang/String;"))))
(defjava-class "Lorg/apache/http/client/methods/HttpRequestBase;" :super
  "Lorg/apache/http/message/AbstractHttpMessage;"
  :interfaces ("Lorg/apache/http/client/methods/HttpUriRequest;"
                "Lorg/apache/http/client/methods/AbortableHttpRequest;"
                "Ljava/lang/Cloneable;")
  :access (:public :abstract)
  :source "org/apache/http/client/methods/HttpRequestBase.java")
(defjava-field "Lorg/apache/http/client/methods/HttpRequestBase;" "uri" "Ljava/net/URI;" :type :jobject :access
  (:private))
(defjava-field "Lorg/apache/http/client/methods/HttpRequestBase;" "aborted" "Z" :type :jboolean :access
  (:private :volatile))
(defjava "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/message/AbstractHttpMessage;" "<init>" "()V")))
(defjava "Lorg/apache/http/client/methods/HttpRequestBase;" "getMethod" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/methods/HttpRequestBase;" "getProtocolVersion"
  "()Lorg/apache/http/ProtocolVersion;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Lorg/apache/http/params/HttpProtocolParams;" "getVersion"
        "(Lorg/apache/http/params/HttpParams;)Lorg/apache/http/ProtocolVersion;"
        (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpRequestBase;" "getParams"
          "()Lorg/apache/http/params/HttpParams;")))))
(defjava "Lorg/apache/http/client/methods/HttpRequestBase;" "getURI" "()Ljava/net/URI;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/client/methods/HttpRequestBase;" "uri" "Ljava/net/URI;"))))
(defjava "Lorg/apache/http/client/methods/HttpRequestBase;" "setURI" "(Ljava/net/URI;)V" :ret :void :args
  ((uri :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/client/methods/HttpRequestBase;" "uri" "Ljava/net/URI;" uri)))
(defjava "Lorg/apache/http/client/methods/HttpRequestBase;" "getRequestLine" "()Lorg/apache/http/RequestLine;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (let
      ((path (if (dex-if-nez (dex-iget-object this "Lorg/apache/http/client/methods/HttpRequestBase;" "uri" "Ljava/net/URI;")) (dex-invoke-virtual (dex-iget-object this "Lorg/apache/http/client/methods/HttpRequestBase;" "uri" "Ljava/net/URI;") "Ljava/net/URI;" "toASCIIString" "()Ljava/lang/String;") 0)))
      (return-from method
        (let
          ((%new-1 (dex-new-instance "Lorg/apache/http/message/BasicRequestLine;")))
          (dex-invoke-direct %new-1 "Lorg/apache/http/message/BasicRequestLine;" "<init>"
            "(Ljava/lang/String;Ljava/lang/String;Lorg/apache/http/ProtocolVersion;)V"
            (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpRequestBase;" "getMethod"
              "()Ljava/lang/String;")
            (if
              (or
                (dex-if-eqz path)
                (dex-if-nez (dex-invoke-virtual path "Ljava/lang/String;" "isEmpty" "()Z")))
              (dex-const-string "/")
              path)
            (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpRequestBase;" "getProtocolVersion"
              "()Lorg/apache/http/ProtocolVersion;"))
          %new-1)))))
(defjava "Lorg/apache/http/client/methods/HttpRequestBase;" "abort" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-iput-boolean this "Lorg/apache/http/client/methods/HttpRequestBase;" "aborted" "Z" 1)))
(defjava "Lorg/apache/http/client/methods/HttpRequestBase;" "isAborted" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Lorg/apache/http/client/methods/HttpRequestBase;" "aborted" "Z"))))
(defjava "Lorg/apache/http/client/methods/HttpRequestBase;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-super this "Lorg/apache/http/message/AbstractHttpMessage;" "clone" "()Ljava/lang/Object;"))))
(defjava-class "Lorg/apache/http/client/methods/HttpTrace;" :super
  "Lorg/apache/http/client/methods/HttpRequestBase;"
  :access (:public)
  :source "org/apache/http/client/methods/HttpTrace.java")
(defjava-field "Lorg/apache/http/client/methods/HttpTrace;" "METHOD_NAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "TRACE"))
(defjava "Lorg/apache/http/client/methods/HttpTrace;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")))
(defjava "Lorg/apache/http/client/methods/HttpTrace;" "<init>" "(Ljava/net/URI;)V" :ret :void :args
  ((uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpTrace;" "setURI" "(Ljava/net/URI;)V" uri)))
(defjava "Lorg/apache/http/client/methods/HttpTrace;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((uri :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/client/methods/HttpRequestBase;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/client/methods/HttpTrace;" "setURI" "(Ljava/net/URI;)V"
      (dex-invoke-static "Ljava/net/URI;" "create" "(Ljava/lang/String;)Ljava/net/URI;" uri))))
(defjava "Lorg/apache/http/client/methods/HttpTrace;" "getMethod" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Lorg/apache/http/client/methods/HttpTrace;" "METHOD_NAME" "Ljava/lang/String;"))))
(defjava-class "Lorg/apache/http/client/methods/HttpUriRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/HttpRequest;")
  :access (:public :abstract :interface)
  :source "org/apache/http/client/methods/HttpUriRequest.java")
(defjava "Lorg/apache/http/client/methods/HttpUriRequest;" "getMethod" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/methods/HttpUriRequest;" "getURI" "()Ljava/net/URI;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/methods/HttpUriRequest;" "abort" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/client/methods/HttpUriRequest;" "isAborted" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/client/params/ClientPNames;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/client/params/ClientPNames.java")
(defjava-field "Lorg/apache/http/client/params/ClientPNames;" "CONNECTION_MANAGER_FACTORY_CLASS_NAME"
  "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.connection-manager.factory-class-name"))
(defjava-field "Lorg/apache/http/client/params/ClientPNames;" "CONNECTION_MANAGER_FACTORY" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.connection-manager.factory-object"))
(defjava-field "Lorg/apache/http/client/params/ClientPNames;" "HANDLE_REDIRECTS" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.protocol.handle-redirects"))
(defjava-field "Lorg/apache/http/client/params/ClientPNames;" "REJECT_RELATIVE_REDIRECT" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.protocol.reject-relative-redirect"))
(defjava-field "Lorg/apache/http/client/params/ClientPNames;" "MAX_REDIRECTS" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.protocol.max-redirects"))
(defjava-field "Lorg/apache/http/client/params/ClientPNames;" "ALLOW_CIRCULAR_REDIRECTS" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.protocol.allow-circular-redirects"))
(defjava-field "Lorg/apache/http/client/params/ClientPNames;" "HANDLE_AUTHENTICATION" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.protocol.handle-authentication"))
(defjava-field "Lorg/apache/http/client/params/ClientPNames;" "COOKIE_POLICY" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.protocol.cookie-policy"))
(defjava-field "Lorg/apache/http/client/params/ClientPNames;" "VIRTUAL_HOST" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.virtual-host"))
(defjava-field "Lorg/apache/http/client/params/ClientPNames;" "DEFAULT_HEADERS" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.default-headers"))
(defjava-field "Lorg/apache/http/client/params/ClientPNames;" "DEFAULT_HOST" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.default-host"))
(defjava-class "Lorg/apache/http/client/protocol/ClientContext;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/client/protocol/ClientContext.java")
(defjava-field "Lorg/apache/http/client/protocol/ClientContext;" "COOKIESPEC_REGISTRY" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.cookiespec-registry"))
(defjava-field "Lorg/apache/http/client/protocol/ClientContext;" "AUTHSCHEME_REGISTRY" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.authscheme-registry"))
(defjava-field "Lorg/apache/http/client/protocol/ClientContext;" "COOKIE_STORE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.cookie-store"))
(defjava-field "Lorg/apache/http/client/protocol/ClientContext;" "COOKIE_SPEC" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.cookie-spec"))
(defjava-field "Lorg/apache/http/client/protocol/ClientContext;" "COOKIE_ORIGIN" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.cookie-origin"))
(defjava-field "Lorg/apache/http/client/protocol/ClientContext;" "CREDS_PROVIDER" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.auth.credentials-provider"))
(defjava-field "Lorg/apache/http/client/protocol/ClientContext;" "TARGET_AUTH_STATE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.auth.target-scope"))
(defjava-field "Lorg/apache/http/client/protocol/ClientContext;" "PROXY_AUTH_STATE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.auth.proxy-scope"))
(defjava-field "Lorg/apache/http/client/protocol/ClientContext;" "AUTH_SCHEME_PREF" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.auth.scheme-pref"))
(defjava-field "Lorg/apache/http/client/protocol/ClientContext;" "USER_TOKEN" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.user-token"))
(defjava-class "Lorg/apache/http/client/utils/URLEncodedUtils;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "org/apache/http/client/utils/URLEncodedUtils.java")
(defjava-field "Lorg/apache/http/client/utils/URLEncodedUtils;" "CONTENT_TYPE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "application/x-www-form-urlencoded"))
(defjava "Lorg/apache/http/client/utils/URLEncodedUtils;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/client/utils/URLEncodedUtils;" "format"
  "(Ljava/util/List;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((parameters :jobject) (encoding :jstring))
  :access (:public :static)
  (block method
    (let
      ((charset (if (dex-if-nez encoding) encoding (dex-const-string "ISO-8859-1"))))
      (let
        ((result (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
        (dex-try
          (let
            ((%iterator-4 (dex-invoke-interface parameters "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
              (p 0))
            (block break-2
              (loop
                (unless
                  (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
                  (return-from break-2))
                (setq p
                  (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                (block continue-3
                  (progn
                    (when
                      (dex-if-gtz (dex-invoke-virtual result "Ljava/lang/StringBuilder;" "length" "()I"))
                      (dex-invoke-virtual result "Ljava/lang/StringBuilder;" "append"
                        "(C)Ljava/lang/StringBuilder;"
                        38))
                    (dex-invoke-virtual result "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-invoke-static "Ljava/net/URLEncoder;" "encode"
                        "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
                        (dex-invoke-interface p "Lorg/apache/http/NameValuePair;" "getName"
                          "()Ljava/lang/String;")
                        charset))
                    (when
                      (dex-if-nez
                        (dex-invoke-interface p "Lorg/apache/http/NameValuePair;" "getValue"
                          "()Ljava/lang/String;"))
                      (dex-invoke-virtual
                        (dex-invoke-virtual result "Ljava/lang/StringBuilder;" "append"
                          "(C)Ljava/lang/StringBuilder;"
                          61)
                        "Ljava/lang/StringBuilder;"
                        "append"
                        "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                        (dex-invoke-static "Ljava/net/URLEncoder;" "encode"
                          "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
                          (dex-invoke-interface p "Lorg/apache/http/NameValuePair;" "getValue"
                            "()Ljava/lang/String;")
                          charset))))))))
          (:catch
            ("Ljava/io/UnsupportedEncodingException;")
            e
            (dex-throw
              (let
                ((%new-5 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
                (dex-invoke-direct %new-5 "Ljava/lang/IllegalArgumentException;" "<init>"
                  "(Ljava/lang/Throwable;)V"
                  e)
                %new-5))))
        (return-from method
          (dex-invoke-virtual result "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava "Lorg/apache/http/client/utils/URLEncodedUtils;" "parse"
  "(Ljava/net/URI;Ljava/lang/String;)Ljava/util/List;"
  :ret :jobject
  :args ((uri :jobject) (encoding :jstring))
  :access (:public :static)
  (block method
    (let
      ((result (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (let
        ((query (dex-invoke-virtual uri "Ljava/net/URI;" "getRawQuery" "()Ljava/lang/String;")))
        (when
          (or (dex-if-eqz query) (dex-if-nez (dex-invoke-virtual query "Ljava/lang/String;" "isEmpty" "()Z")))
          (return-from method result))
        (let
          ((charset (if (dex-if-nez encoding) encoding (dex-const-string "ISO-8859-1"))))
          (dex-try
            (let
              ((%array-5 (dex-invoke-virtual query "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string "&")))
                (%i-6 0)
                (part 0))
              (block break-2
                (loop
                  (unless (dex-if-lt %i-6 (dex-array-length %array-5)) (return-from break-2))
                  (setq part (dex-aget-object %array-5 %i-6))
                  (block continue-3
                    (let
                      ((eq (dex-invoke-virtual part "Ljava/lang/String;" "indexOf" "(I)I" 61)))
                      (let
                        ((name (dex-invoke-static "Ljava/net/URLDecoder;" "decode" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" (if (dex-if-gez eq) (dex-invoke-virtual part "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 eq) part) charset)))
                        (let
                          ((value (if (dex-if-gez eq) (dex-invoke-static "Ljava/net/URLDecoder;" "decode" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" (dex-invoke-virtual part "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" (dex-add-int eq 1)) charset) 0)))
                          (dex-invoke-interface result "Ljava/util/List;" "add" "(Ljava/lang/Object;)Z"
                            (let
                              ((%new-4 (dex-new-instance "Lorg/apache/http/message/BasicNameValuePair;")))
                              (dex-invoke-direct %new-4 "Lorg/apache/http/message/BasicNameValuePair;" "<init>"
                                "(Ljava/lang/String;Ljava/lang/String;)V"
                                name
                                value)
                              %new-4))))))
                  (setq %i-6 (dex-add-int %i-6 1)))))
            (:catch
              ("Ljava/io/UnsupportedEncodingException;")
              e
              (dex-throw
                (let
                  ((%new-7 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
                  (dex-invoke-direct %new-7 "Ljava/lang/IllegalArgumentException;" "<init>"
                    "(Ljava/lang/Throwable;)V"
                    e)
                  %new-7))))
          (return-from method result))))))
(defjava-class "Lorg/apache/http/conn/ClientConnectionManager;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/conn/ClientConnectionManager.java")
(defjava "Lorg/apache/http/conn/ClientConnectionManager;" "getSchemeRegistry"
  "()Lorg/apache/http/conn/scheme/SchemeRegistry;"
  :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/conn/ClientConnectionManager;" "closeIdleConnections"
  "(JLjava/util/concurrent/TimeUnit;)V"
  :ret :void
  :args ((idletime :jlong) (tunit :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/conn/ClientConnectionManager;" "closeExpiredConnections" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/conn/ClientConnectionManager;" "shutdown" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/conn/ConnectTimeoutException;" :super "Ljava/io/InterruptedIOException;"
  :access (:public)
  :source "org/apache/http/conn/ConnectTimeoutException.java")
(defjava "Lorg/apache/http/conn/ConnectTimeoutException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/io/InterruptedIOException;" "<init>" "()V")))
(defjava "Lorg/apache/http/conn/ConnectTimeoutException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/io/InterruptedIOException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava-class "Lorg/apache/http/conn/EofSensorInputStream;" :super "Ljava/io/FilterInputStream;" :access
  (:public)
  :source "org/apache/http/conn/EofSensorInputStream.java")
(defjava "Lorg/apache/http/conn/EofSensorInputStream;" "<init>" "(Ljava/io/InputStream;)V" :ret :void :args
  ((in :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/io/FilterInputStream;" "<init>" "(Ljava/io/InputStream;)V" in)))
(defjava "Lorg/apache/http/conn/EofSensorInputStream;" "releaseConnection" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Lorg/apache/http/conn/EofSensorInputStream;" "close" "()V")))
(defjava "Lorg/apache/http/conn/EofSensorInputStream;" "abortConnection" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Lorg/apache/http/conn/EofSensorInputStream;" "close" "()V")))
(defjava-class "Lorg/apache/http/conn/params/ConnManagerParams;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "org/apache/http/conn/params/ConnManagerParams.java")
(defjava-field "Lorg/apache/http/conn/params/ConnManagerParams;" "TIMEOUT" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.conn-manager.timeout"))
(defjava-field "Lorg/apache/http/conn/params/ConnManagerParams;" "MAX_CONNECTIONS_PER_ROUTE"
  "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.conn-manager.max-per-route"))
(defjava-field "Lorg/apache/http/conn/params/ConnManagerParams;" "MAX_TOTAL_CONNECTIONS" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.conn-manager.max-total"))
(defjava-field "Lorg/apache/http/conn/params/ConnManagerParams;" "DEFAULT_MAX_TOTAL_CONNECTIONS" "I" :type
  :jint :access
  (:public :static :final)
  :value 20)
(defjava "Lorg/apache/http/conn/params/ConnManagerParams;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/conn/params/ConnManagerParams;" "getTimeout"
  "(Lorg/apache/http/params/HttpParams;)J"
  :ret :jlong
  :args ((params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getLongParameter"
        "(Ljava/lang/String;J)J"
        (dex-sget-object "Lorg/apache/http/conn/params/ConnManagerParams;" "TIMEOUT" "Ljava/lang/String;")
        (dex-int-to-long 0)))))
(defjava "Lorg/apache/http/conn/params/ConnManagerParams;" "setTimeout"
  "(Lorg/apache/http/params/HttpParams;J)V"
  :ret :void
  :args ((params :jobject) (timeout :jlong))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setLongParameter"
      "(Ljava/lang/String;J)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/conn/params/ConnManagerParams;" "TIMEOUT" "Ljava/lang/String;")
      timeout)))
(defjava "Lorg/apache/http/conn/params/ConnManagerParams;" "setMaxConnectionsPerRoute"
  "(Lorg/apache/http/params/HttpParams;Lorg/apache/http/conn/params/ConnPerRoute;)V"
  :ret :void
  :args ((params :jobject) (conn-per-route :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setParameter"
      "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/conn/params/ConnManagerParams;" "MAX_CONNECTIONS_PER_ROUTE"
        "Ljava/lang/String;")
      conn-per-route)))
(defjava "Lorg/apache/http/conn/params/ConnManagerParams;" "getMaxConnectionsPerRoute"
  "(Lorg/apache/http/params/HttpParams;)Lorg/apache/http/conn/params/ConnPerRoute;"
  :ret :jobject
  :args ((params :jobject))
  :access (:public :static)
  (let
    ((c 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getParameter" "(Ljava/lang/String;)Ljava/lang/Object;" (dex-sget-object "Lorg/apache/http/conn/params/ConnManagerParams;" "MAX_CONNECTIONS_PER_ROUTE" "Ljava/lang/String;"))))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Lorg/apache/http/conn/params/ConnPerRoute;"))
              (progn (setq c (dex-check-cast "Lorg/apache/http/conn/params/ConnPerRoute;" %object-1)) t)))
          c
          (let
            ((%new-2 (dex-new-instance "Lorg/apache/http/conn/params/ConnPerRouteBean;")))
            (dex-invoke-direct %new-2 "Lorg/apache/http/conn/params/ConnPerRouteBean;" "<init>" "()V")
            %new-2))))))
(defjava "Lorg/apache/http/conn/params/ConnManagerParams;" "setMaxTotalConnections"
  "(Lorg/apache/http/params/HttpParams;I)V"
  :ret :void
  :args ((params :jobject) (max-total-connections :jint))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setIntParameter"
      "(Ljava/lang/String;I)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/conn/params/ConnManagerParams;" "MAX_TOTAL_CONNECTIONS"
        "Ljava/lang/String;")
      max-total-connections)))
(defjava "Lorg/apache/http/conn/params/ConnManagerParams;" "getMaxTotalConnections"
  "(Lorg/apache/http/params/HttpParams;)I"
  :ret :jint
  :args ((params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getIntParameter"
        "(Ljava/lang/String;I)I"
        (dex-sget-object "Lorg/apache/http/conn/params/ConnManagerParams;" "MAX_TOTAL_CONNECTIONS"
          "Ljava/lang/String;")
        (dex-sget "Lorg/apache/http/conn/params/ConnManagerParams;" "DEFAULT_MAX_TOTAL_CONNECTIONS" "I")))))
(defjava-class "Lorg/apache/http/conn/params/ConnPerRoute;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/conn/params/ConnPerRoute.java")
(defjava "Lorg/apache/http/conn/params/ConnPerRoute;" "getMaxForRoute" "(Ljava/lang/Object;)I" :ret :jint :args
  ((route :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/conn/params/ConnPerRouteBean;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/conn/params/ConnPerRoute;")
  :access (:public :final)
  :source "org/apache/http/conn/params/ConnPerRouteBean.java")
(defjava-field "Lorg/apache/http/conn/params/ConnPerRouteBean;" "DEFAULT_MAX_CONNECTIONS_PER_ROUTE" "I" :type
  :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Lorg/apache/http/conn/params/ConnPerRouteBean;" "defaultMax" "I" :type :jint :access
  (:private))
(defjava "Lorg/apache/http/conn/params/ConnPerRouteBean;" "<init>" "(I)V" :ret :void :args
  ((default-max :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-invoke-virtual this "Lorg/apache/http/conn/params/ConnPerRouteBean;" "setDefaultMaxPerRoute" "(I)V"
      default-max)))
(defjava "Lorg/apache/http/conn/params/ConnPerRouteBean;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/conn/params/ConnPerRouteBean;" "<init>" "(I)V"
      (dex-sget "Lorg/apache/http/conn/params/ConnPerRouteBean;" "DEFAULT_MAX_CONNECTIONS_PER_ROUTE" "I"))))
(defjava "Lorg/apache/http/conn/params/ConnPerRouteBean;" "getDefaultMax" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Lorg/apache/http/conn/params/ConnPerRouteBean;" "defaultMax" "I"))))
(defjava "Lorg/apache/http/conn/params/ConnPerRouteBean;" "setDefaultMaxPerRoute" "(I)V" :ret :void :args
  ((max :jint))
  :access (:public)
  (block method
    (when
      (dex-if-lt max 1)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "The maximum must be greater than 0."))
          %new-1)))
    (dex-iput this "Lorg/apache/http/conn/params/ConnPerRouteBean;" "defaultMax" "I" max)))
(defjava "Lorg/apache/http/conn/params/ConnPerRouteBean;" "getMaxForRoute" "(Ljava/lang/Object;)I" :ret :jint
  :args ((route :jobject))
  :access (:public)
  (block method
    (return-from method (dex-iget this "Lorg/apache/http/conn/params/ConnPerRouteBean;" "defaultMax" "I"))))
(defjava-class "Lorg/apache/http/conn/scheme/HostNameResolver;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/conn/scheme/HostNameResolver.java")
(defjava "Lorg/apache/http/conn/scheme/HostNameResolver;" "resolve"
  "(Ljava/lang/String;)Ljava/net/InetAddress;"
  :ret :jobject
  :args ((hostname :jstring))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/conn/scheme/LayeredSocketFactory;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/conn/scheme/SocketFactory;")
  :access (:public :abstract :interface)
  :source "org/apache/http/conn/scheme/LayeredSocketFactory.java")
(defjava "Lorg/apache/http/conn/scheme/LayeredSocketFactory;" "createSocket"
  "(Ljava/net/Socket;Ljava/lang/String;IZ)Ljava/net/Socket;"
  :ret :jobject
  :args ((socket :jobject) (host :jstring) (port :jint) (auto-close :jboolean))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/conn/scheme/PlainSocketFactory;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/conn/scheme/SocketFactory;")
  :access (:public :final)
  :source "org/apache/http/conn/scheme/PlainSocketFactory.java")
(defjava-field "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "DEFAULT_FACTORY"
  "Lorg/apache/http/conn/scheme/PlainSocketFactory;"
  :type :jobject
  :access (:private :static :final))
(defjava "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "getSocketFactory"
  "()Lorg/apache/http/conn/scheme/PlainSocketFactory;"
  :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "DEFAULT_FACTORY"
        "Lorg/apache/http/conn/scheme/PlainSocketFactory;"))))
(defjava "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "createSocket" "()Ljava/net/Socket;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/net/Socket;")))
        (dex-invoke-direct %new-1 "Ljava/net/Socket;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "connectSocket"
  "(Ljava/net/Socket;Ljava/lang/String;ILjava/net/InetAddress;ILorg/apache/http/params/HttpParams;)Ljava/net/Socket;"
  :ret :jobject
  :args ((sock :jobject)
          (host :jstring)
          (port :jint)
          (local-address :jobject)
          (local-port :jint)
          (params :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz sock)
      (setq sock
        (dex-invoke-virtual this "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "createSocket"
          "()Ljava/net/Socket;")))
    (when
      (or (dex-if-nez local-address) (dex-if-gtz local-port))
      (dex-invoke-virtual sock "Ljava/net/Socket;" "bind" "(Ljava/net/SocketAddress;)V"
        (let
          ((%new-1 (dex-new-instance "Ljava/net/InetSocketAddress;")))
          (dex-invoke-direct %new-1 "Ljava/net/InetSocketAddress;" "<init>" "(Ljava/net/InetAddress;I)V"
            local-address
            (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" local-port 0))
          %new-1)))
    (dex-invoke-virtual sock "Ljava/net/Socket;" "connect" "(Ljava/net/SocketAddress;I)V"
      (let
        ((%new-2 (dex-new-instance "Ljava/net/InetSocketAddress;")))
        (dex-invoke-direct %new-2 "Ljava/net/InetSocketAddress;" "<init>" "(Ljava/lang/String;I)V" host port)
        %new-2)
      (if
        (dex-if-nez params)
        (dex-invoke-static "Lorg/apache/http/params/HttpConnectionParams;" "getConnectionTimeout"
          "(Lorg/apache/http/params/HttpParams;)I"
          params)
        0))
    (return-from method sock)))
(defjava "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "isSecure" "(Ljava/net/Socket;)Z" :ret :jboolean
  :args ((sock :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "DEFAULT_FACTORY"
      "Lorg/apache/http/conn/scheme/PlainSocketFactory;"
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/conn/scheme/PlainSocketFactory;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "<init>" "()V")
        %new-1))))
(defjava-class "Lorg/apache/http/conn/scheme/Scheme;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "org/apache/http/conn/scheme/Scheme.java")
(defjava-field "Lorg/apache/http/conn/scheme/Scheme;" "name" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Lorg/apache/http/conn/scheme/Scheme;" "socketFactory"
  "Lorg/apache/http/conn/scheme/SocketFactory;"
  :type :jobject
  :access (:private :final))
(defjava-field "Lorg/apache/http/conn/scheme/Scheme;" "defaultPort" "I" :type :jint :access (:private :final))
(defjava-field "Lorg/apache/http/conn/scheme/Scheme;" "layered" "Z" :type :jboolean :access (:private :final))
(defjava "Lorg/apache/http/conn/scheme/Scheme;" "<init>"
  "(Ljava/lang/String;Lorg/apache/http/conn/scheme/SocketFactory;I)V"
  :ret :void
  :args ((name :jstring) (factory :jobject) (port :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Scheme name may not be null"))
          %new-1)))
    (when
      (dex-if-eqz factory)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Socket factory may not be null"))
          %new-2)))
    (when
      (or (dex-if-lez port) (dex-if-gt port 65535))
      (dex-throw
        (let
          ((%new-4 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-4 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Port is invalid: "))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                port)
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-4)))
    (dex-iput-object this "Lorg/apache/http/conn/scheme/Scheme;" "name" "Ljava/lang/String;"
      (dex-invoke-virtual name "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;"
        (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;")))
    (dex-iput-object this "Lorg/apache/http/conn/scheme/Scheme;" "socketFactory"
      "Lorg/apache/http/conn/scheme/SocketFactory;"
      factory)
    (dex-iput this "Lorg/apache/http/conn/scheme/Scheme;" "defaultPort" "I" port)
    (dex-iput-boolean this "Lorg/apache/http/conn/scheme/Scheme;" "layered" "Z"
      (b2i (dex-if-nez (dex-instance-of factory "Lorg/apache/http/conn/scheme/LayeredSocketFactory;"))))))
(defjava "Lorg/apache/http/conn/scheme/Scheme;" "getDefaultPort" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Lorg/apache/http/conn/scheme/Scheme;" "defaultPort" "I"))))
(defjava "Lorg/apache/http/conn/scheme/Scheme;" "getSocketFactory"
  "()Lorg/apache/http/conn/scheme/SocketFactory;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/conn/scheme/Scheme;" "socketFactory"
        "Lorg/apache/http/conn/scheme/SocketFactory;"))))
(defjava "Lorg/apache/http/conn/scheme/Scheme;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/conn/scheme/Scheme;" "name" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/conn/scheme/Scheme;" "isLayered" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Lorg/apache/http/conn/scheme/Scheme;" "layered" "Z"))))
(defjava "Lorg/apache/http/conn/scheme/Scheme;" "resolvePort" "(I)I" :ret :jint :args
  ((port :jint))
  :access (:public)
  (block method
    (return-from method
      (if (dex-if-lez port) (dex-iget this "Lorg/apache/http/conn/scheme/Scheme;" "defaultPort" "I") port))))
(defjava "Lorg/apache/http/conn/scheme/Scheme;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Lorg/apache/http/conn/scheme/Scheme;" "name" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 58)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Lorg/apache/http/conn/scheme/Scheme;" "defaultPort" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Lorg/apache/http/conn/scheme/SchemeRegistry;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "org/apache/http/conn/scheme/SchemeRegistry.java")
(defjava-field "Lorg/apache/http/conn/scheme/SchemeRegistry;" "registeredSchemes" "Ljava/util/LinkedHashMap;"
  :type :jobject
  :access (:private :final))
(defjava "Lorg/apache/http/conn/scheme/SchemeRegistry;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/conn/scheme/SchemeRegistry;" "registeredSchemes"
      "Ljava/util/LinkedHashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/apache/http/conn/scheme/SchemeRegistry;" "getScheme"
  "(Ljava/lang/String;)Lorg/apache/http/conn/scheme/Scheme;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :synchronized)
  (block method
    (let
      ((s (dex-invoke-virtual this "Lorg/apache/http/conn/scheme/SchemeRegistry;" "get" "(Ljava/lang/String;)Lorg/apache/http/conn/scheme/Scheme;" name)))
      (when
        (dex-if-eqz s)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Scheme '"))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  name)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "' not registered."))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method s))))
(defjava "Lorg/apache/http/conn/scheme/SchemeRegistry;" "getScheme"
  "(Lorg/apache/http/HttpHost;)Lorg/apache/http/conn/scheme/Scheme;"
  :ret :jobject
  :args ((host :jobject))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/apache/http/conn/scheme/SchemeRegistry;" "getScheme"
        "(Ljava/lang/String;)Lorg/apache/http/conn/scheme/Scheme;"
        (dex-invoke-virtual host "Lorg/apache/http/HttpHost;" "getSchemeName" "()Ljava/lang/String;")))))
(defjava "Lorg/apache/http/conn/scheme/SchemeRegistry;" "get"
  "(Ljava/lang/String;)Lorg/apache/http/conn/scheme/Scheme;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-check-cast "Lorg/apache/http/conn/scheme/Scheme;"
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/apache/http/conn/scheme/SchemeRegistry;" "registeredSchemes"
            "Ljava/util/LinkedHashMap;")
          "Ljava/util/LinkedHashMap;"
          "get"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          name)))))
(defjava "Lorg/apache/http/conn/scheme/SchemeRegistry;" "register"
  "(Lorg/apache/http/conn/scheme/Scheme;)Lorg/apache/http/conn/scheme/Scheme;"
  :ret :jobject
  :args ((sch :jobject))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-check-cast "Lorg/apache/http/conn/scheme/Scheme;"
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/apache/http/conn/scheme/SchemeRegistry;" "registeredSchemes"
            "Ljava/util/LinkedHashMap;")
          "Ljava/util/LinkedHashMap;"
          "put"
          "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
          (dex-invoke-virtual sch "Lorg/apache/http/conn/scheme/Scheme;" "getName" "()Ljava/lang/String;")
          sch)))))
(defjava "Lorg/apache/http/conn/scheme/SchemeRegistry;" "unregister"
  "(Ljava/lang/String;)Lorg/apache/http/conn/scheme/Scheme;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-check-cast "Lorg/apache/http/conn/scheme/Scheme;"
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/apache/http/conn/scheme/SchemeRegistry;" "registeredSchemes"
            "Ljava/util/LinkedHashMap;")
          "Ljava/util/LinkedHashMap;"
          "remove"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          name)))))
(defjava "Lorg/apache/http/conn/scheme/SchemeRegistry;" "getSchemeNames" "()Ljava/util/List;" :ret :jobject
  :args ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/apache/http/conn/scheme/SchemeRegistry;" "registeredSchemes"
              "Ljava/util/LinkedHashMap;")
            "Ljava/util/LinkedHashMap;"
            "keySet"
            "()Ljava/util/Set;"))
        %new-1))))
(defjava-class "Lorg/apache/http/conn/scheme/SocketFactory;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/conn/scheme/SocketFactory.java")
(defjava "Lorg/apache/http/conn/scheme/SocketFactory;" "createSocket" "()Ljava/net/Socket;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/conn/scheme/SocketFactory;" "connectSocket"
  "(Ljava/net/Socket;Ljava/lang/String;ILjava/net/InetAddress;ILorg/apache/http/params/HttpParams;)Ljava/net/Socket;"
  :ret :jobject
  :args ((sock :jobject)
          (host :jstring)
          (port :jint)
          (local-address :jobject)
          (local-port :jint)
          (params :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/conn/scheme/SocketFactory;" "isSecure" "(Ljava/net/Socket;)Z" :ret :jboolean :args
  ((sock :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/conn/ssl/AbstractVerifier;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/conn/ssl/X509HostnameVerifier;")
  :access (:public :abstract)
  :source "org/apache/http/conn/ssl/AbstractVerifier.java")
(defjava "Lorg/apache/http/conn/ssl/AbstractVerifier;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/conn/ssl/AbstractVerifier;" "verify"
  "(Ljava/lang/String;Ljavax/net/ssl/SSLSocket;)V"
  :ret :void
  :args ((host :jstring) (ssl :jobject))
  :access (:public :final)
  (block method
    (when
      (dex-if-eqz host)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "host to verify is null"))
          %new-1)))
    (let
      ((session (dex-invoke-virtual ssl "Ljavax/net/ssl/SSLSocket;" "getSession" "()Ljavax/net/ssl/SSLSession;")))
      (let
        ((certs (dex-invoke-interface session "Ljavax/net/ssl/SSLSession;" "getPeerCertificates" "()[Ljava/security/cert/Certificate;")))
        (dex-invoke-virtual this "Lorg/apache/http/conn/ssl/AbstractVerifier;" "verify"
          "(Ljava/lang/String;Ljava/security/cert/X509Certificate;)V"
          host
          (dex-check-cast "Ljava/security/cert/X509Certificate;" (dex-aget-object certs 0)))))))
(defjava "Lorg/apache/http/conn/ssl/AbstractVerifier;" "verify"
  "(Ljava/lang/String;Ljavax/net/ssl/SSLSession;)Z"
  :ret :jboolean
  :args ((host :jstring) (session :jobject))
  :access (:public :final)
  (block method
    (dex-try
      (progn
        (dex-invoke-virtual this "Lorg/apache/http/conn/ssl/AbstractVerifier;" "verify"
          "(Ljava/lang/String;Ljava/security/cert/X509Certificate;)V"
          host
          (dex-check-cast "Ljava/security/cert/X509Certificate;"
            (dex-aget-object
              (dex-invoke-interface session "Ljavax/net/ssl/SSLSession;" "getPeerCertificates"
                "()[Ljava/security/cert/Certificate;")
              0)))
        (return-from method 1))
      (:catch ("Ljavax/net/ssl/SSLException;") e (return-from method 0)))))
(defjava "Lorg/apache/http/conn/ssl/AbstractVerifier;" "verify"
  "(Ljava/lang/String;Ljava/security/cert/X509Certificate;)V"
  :ret :void
  :args ((host :jstring) (cert :jobject))
  :access (:public :final)
  (let
    ((s 0))
    (block method
      (let
        ((alts (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
        (dex-try
          (when
            (dex-if-nez
              (dex-invoke-virtual cert "Ljava/security/cert/X509Certificate;" "getSubjectAlternativeNames"
                "()Ljava/util/Collection;"))
            (let
              ((%iterator-5 (dex-invoke-interface (dex-invoke-virtual cert "Ljava/security/cert/X509Certificate;" "getSubjectAlternativeNames" "()Ljava/util/Collection;") "Ljava/util/Collection;" "iterator" "()Ljava/util/Iterator;"))
                (alt 0))
              (block break-2
                (loop
                  (unless
                    (dex-if-nez (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
                    (return-from break-2))
                  (setq alt
                    (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                  (block continue-3
                    (when
                      (and
                        (dex-if-ge (dex-invoke-interface alt "Ljava/util/List;" "size" "()I") 2)
                        (let
                          ((%object-4 (dex-invoke-interface alt "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 1)))
                          (and
                            (dex-if-nez (dex-instance-of %object-4 "Ljava/lang/String;"))
                            (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-4)) t))))
                      (dex-invoke-virtual alts "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" s)))))))
          (:catch ("Ljava/security/cert/CertificateParsingException;") e))
        (let
          ((cn 0))
          (let
            ((%array-8 (dex-invoke-virtual (dex-invoke-virtual (dex-invoke-virtual cert "Ljava/security/cert/X509Certificate;" "getSubjectX500Principal" "()Ljavax/security/auth/x500/X500Principal;") "Ljavax/security/auth/x500/X500Principal;" "getName" "()Ljava/lang/String;") "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string ",")))
              (%i-9 0)
              (part 0))
            (block break-6
              (loop
                (unless (dex-if-lt %i-9 (dex-array-length %array-8)) (return-from break-6))
                (setq part (dex-aget-object %array-8 %i-9))
                (block continue-7
                  (when
                    (dex-if-nez
                      (dex-invoke-virtual
                        (dex-invoke-virtual part "Ljava/lang/String;" "trim" "()Ljava/lang/String;")
                        "Ljava/lang/String;"
                        "startsWith"
                        "(Ljava/lang/String;)Z"
                        (dex-const-string "CN=")))
                    (setq cn
                      (dex-invoke-virtual
                        (dex-invoke-virtual part "Ljava/lang/String;" "trim" "()Ljava/lang/String;")
                        "Ljava/lang/String;"
                        "substring"
                        "(I)Ljava/lang/String;"
                        3))))
                (setq %i-9 (dex-add-int %i-9 1)))))
          (dex-invoke-virtual this "Lorg/apache/http/conn/ssl/AbstractVerifier;" "verify"
            "(Ljava/lang/String;[Ljava/lang/String;[Ljava/lang/String;)V"
            host
            (if
              (dex-if-nez cn)
              (let
                ((%array-10 (dex-new-array "[Ljava/lang/String;" 1)))
                (dex-aput-object %array-10 0 cn)
                %array-10)
              0)
            (dex-check-cast "[Ljava/lang/String;"
              (dex-invoke-virtual alts "Ljava/util/ArrayList;" "toArray"
                "([Ljava/lang/Object;)[Ljava/lang/Object;"
                (dex-new-array "[Ljava/lang/String;" 0)))))))))
(defjava "Lorg/apache/http/conn/ssl/AbstractVerifier;" "verify"
  "(Ljava/lang/String;[Ljava/lang/String;[Ljava/lang/String;Z)V"
  :ret :void
  :args ((host :jstring) (cns :jarray) (subject-alts :jarray) (strict-with-sub-domains :jboolean))
  :access (:public :final)
  (block method
    (let
      ((names (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (when
        (and (and (dex-if-nez cns) (dex-if-gtz (dex-array-length cns))) (dex-if-nez (dex-aget-object cns 0)))
        (dex-invoke-virtual names "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
          (dex-aget-object cns 0)))
      (when
        (dex-if-nez subject-alts)
        (dex-invoke-static "Ljava/util/Collections;" "addAll" "(Ljava/util/Collection;[Ljava/lang/Object;)Z"
          names
          subject-alts))
      (let
        ((h (dex-invoke-virtual (dex-invoke-virtual host "Ljava/lang/String;" "trim" "()Ljava/lang/String;") "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;" (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))))
        (let
          ((%iterator-4 (dex-invoke-virtual names "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
            (name 0))
          (block break-2
            (loop
              (unless
                (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
                (return-from break-2))
              (setq name
                (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
              (block continue-3
                (let
                  ((n (dex-invoke-virtual name "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;" (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))))
                  (when
                    (dex-if-nez
                      (dex-invoke-virtual n "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z" h))
                    (return-from method))
                  (when
                    (and
                      (and
                        (dex-if-nez
                          (dex-invoke-virtual n "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                            (dex-const-string "*.")))
                        (dex-if-nez
                          (dex-invoke-virtual h "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z"
                            (dex-invoke-virtual n "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 1))))
                      (or
                        (not (dex-if-nez strict-with-sub-domains))
                        (dex-if-eq
                          (dex-invoke-virtual h "Ljava/lang/String;" "indexOf" "(I)I" 46)
                          (dex-add-int
                            (dex-sub-int
                              (dex-invoke-virtual h "Ljava/lang/String;" "length" "()I")
                              (dex-invoke-virtual n "Ljava/lang/String;" "length" "()I"))
                            1))))
                    (return-from method)))))))
        (dex-throw
          (let
            ((%new-6 (dex-new-instance "Ljavax/net/ssl/SSLException;")))
            (dex-invoke-direct %new-6 "Ljavax/net/ssl/SSLException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-5 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-5 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "hostname in certificate didn't match: <"))
                (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  host)
                (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "> != "))
                (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  names)
                (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-6))))))
(defjava-class "Lorg/apache/http/conn/ssl/AllowAllHostnameVerifier;" :super
  "Lorg/apache/http/conn/ssl/AbstractVerifier;"
  :access (:public)
  :source "org/apache/http/conn/ssl/AllowAllHostnameVerifier.java")
(defjava "Lorg/apache/http/conn/ssl/AllowAllHostnameVerifier;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/conn/ssl/AbstractVerifier;" "<init>" "()V")))
(defjava "Lorg/apache/http/conn/ssl/AllowAllHostnameVerifier;" "verify"
  "(Ljava/lang/String;[Ljava/lang/String;[Ljava/lang/String;)V"
  :ret :void
  :args ((host :jstring) (cns :jarray) (subject-alts :jarray))
  :access (:public :final)
  (block method))
(defjava "Lorg/apache/http/conn/ssl/AllowAllHostnameVerifier;" "toString" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public :final)
  (block method (return-from method (dex-const-string "ALLOW_ALL"))))
(defjava-class "Lorg/apache/http/conn/ssl/BrowserCompatHostnameVerifier;" :super
  "Lorg/apache/http/conn/ssl/AbstractVerifier;"
  :access (:public)
  :source "org/apache/http/conn/ssl/BrowserCompatHostnameVerifier.java")
(defjava "Lorg/apache/http/conn/ssl/BrowserCompatHostnameVerifier;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/conn/ssl/AbstractVerifier;" "<init>" "()V")))
(defjava "Lorg/apache/http/conn/ssl/BrowserCompatHostnameVerifier;" "verify"
  "(Ljava/lang/String;[Ljava/lang/String;[Ljava/lang/String;)V"
  :ret :void
  :args ((host :jstring) (cns :jarray) (subject-alts :jarray))
  :access (:public :final)
  (block method
    (dex-invoke-virtual this "Lorg/apache/http/conn/ssl/BrowserCompatHostnameVerifier;" "verify"
      "(Ljava/lang/String;[Ljava/lang/String;[Ljava/lang/String;Z)V"
      host
      cns
      subject-alts
      0)))
(defjava "Lorg/apache/http/conn/ssl/BrowserCompatHostnameVerifier;" "toString" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-const-string "BROWSER_COMPATIBLE"))))
(defjava-class "Lorg/apache/http/conn/ssl/SSLSocketFactory;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/conn/scheme/LayeredSocketFactory;")
  :access (:public)
  :source "org/apache/http/conn/ssl/SSLSocketFactory.java")
(defjava-field "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "TLS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "TLS"))
(defjava-field "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "SSL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "SSL"))
(defjava-field "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "SSLV2" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "SSLv2"))
(defjava-field "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "ALLOW_ALL_HOSTNAME_VERIFIER"
  "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "BROWSER_COMPATIBLE_HOSTNAME_VERIFIER"
  "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "STRICT_HOSTNAME_VERIFIER"
  "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
  :type :jobject
  :access (:public :static :final))
(defjava-field "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "DEFAULT_FACTORY"
  "Lorg/apache/http/conn/ssl/SSLSocketFactory;"
  :type :jobject
  :access (:private :static :final))
(defjava-field "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "socketfactory" "Ljavax/net/ssl/SSLSocketFactory;"
  :type :jobject
  :access (:private :final))
(defjava-field "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "hostnameVerifier"
  "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
  :type :jobject
  :access (:private))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "getSocketFactory"
  "()Lorg/apache/http/conn/ssl/SSLSocketFactory;"
  :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "DEFAULT_FACTORY"
        "Lorg/apache/http/conn/ssl/SSLSocketFactory;"))))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "<init>"
  "(Ljava/lang/String;Ljava/security/KeyStore;Ljava/lang/String;Ljava/security/KeyStore;Ljava/security/SecureRandom;Lorg/apache/http/conn/scheme/HostNameResolver;)V"
  :ret :void
  :args ((algorithm :jstring)
          (keystore :jobject)
          (keystore-password :jstring)
          (truststore :jobject)
          (random :jobject)
          (name-resolver :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "hostnameVerifier"
      "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
      (dex-sget-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "BROWSER_COMPATIBLE_HOSTNAME_VERIFIER"
        "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"))
    (let
      ((context (dex-invoke-static "Ljavax/net/ssl/SSLContext;" "getInstance" "(Ljava/lang/String;)Ljavax/net/ssl/SSLContext;" (if (dex-if-nez algorithm) algorithm (dex-sget-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "TLS" "Ljava/lang/String;")))))
      (let
        ((keys 0))
        (when
          (dex-if-nez keystore)
          (let
            ((kmf (dex-invoke-static "Ljavax/net/ssl/KeyManagerFactory;" "getInstance" "(Ljava/lang/String;)Ljavax/net/ssl/KeyManagerFactory;" (dex-invoke-static "Ljavax/net/ssl/KeyManagerFactory;" "getDefaultAlgorithm" "()Ljava/lang/String;"))))
            (dex-invoke-virtual kmf "Ljavax/net/ssl/KeyManagerFactory;" "init" "(Ljava/security/KeyStore;[C)V"
              keystore
              (if
                (dex-if-nez keystore-password)
                (dex-invoke-virtual keystore-password "Ljava/lang/String;" "toCharArray" "()[C")
                0))
            (setq keys
              (dex-invoke-virtual kmf "Ljavax/net/ssl/KeyManagerFactory;" "getKeyManagers"
                "()[Ljavax/net/ssl/KeyManager;"))))
        (let
          ((trust 0))
          (when
            (dex-if-nez truststore)
            (let
              ((tmf (dex-invoke-static "Ljavax/net/ssl/TrustManagerFactory;" "getInstance" "(Ljava/lang/String;)Ljavax/net/ssl/TrustManagerFactory;" (dex-invoke-static "Ljavax/net/ssl/TrustManagerFactory;" "getDefaultAlgorithm" "()Ljava/lang/String;"))))
              (dex-invoke-virtual tmf "Ljavax/net/ssl/TrustManagerFactory;" "init"
                "(Ljava/security/KeyStore;)V"
                truststore)
              (setq trust
                (dex-invoke-virtual tmf "Ljavax/net/ssl/TrustManagerFactory;" "getTrustManagers"
                  "()[Ljavax/net/ssl/TrustManager;"))))
          (dex-invoke-virtual context "Ljavax/net/ssl/SSLContext;" "init"
            "([Ljavax/net/ssl/KeyManager;[Ljavax/net/ssl/TrustManager;Ljava/security/SecureRandom;)V"
            keys
            trust
            random)
          (dex-iput-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "socketfactory"
            "Ljavax/net/ssl/SSLSocketFactory;"
            (dex-invoke-virtual context "Ljavax/net/ssl/SSLContext;" "getSocketFactory"
              "()Ljavax/net/ssl/SSLSocketFactory;")))))))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "<init>"
  "(Ljava/security/KeyStore;Ljava/lang/String;Ljava/security/KeyStore;)V"
  :ret :void
  :args ((keystore :jobject) (keystore-password :jstring) (truststore :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "<init>"
      "(Ljava/lang/String;Ljava/security/KeyStore;Ljava/lang/String;Ljava/security/KeyStore;Ljava/security/SecureRandom;Lorg/apache/http/conn/scheme/HostNameResolver;)V"
      (dex-sget-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "TLS" "Ljava/lang/String;")
      keystore
      keystore-password
      truststore
      0
      0)))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "<init>" "(Ljava/security/KeyStore;Ljava/lang/String;)V"
  :ret :void
  :args ((keystore :jobject) (keystore-password :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "<init>"
      "(Ljava/lang/String;Ljava/security/KeyStore;Ljava/lang/String;Ljava/security/KeyStore;Ljava/security/SecureRandom;Lorg/apache/http/conn/scheme/HostNameResolver;)V"
      (dex-sget-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "TLS" "Ljava/lang/String;")
      keystore
      keystore-password
      0
      0
      0)))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "<init>" "(Ljava/security/KeyStore;)V" :ret :void :args
  ((truststore :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "<init>"
      "(Ljava/lang/String;Ljava/security/KeyStore;Ljava/lang/String;Ljava/security/KeyStore;Ljava/security/SecureRandom;Lorg/apache/http/conn/scheme/HostNameResolver;)V"
      (dex-sget-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "TLS" "Ljava/lang/String;")
      0
      0
      truststore
      0
      0)))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "<init>" "(Ljavax/net/ssl/SSLSocketFactory;)V" :ret
  :void :args
  ((socketfactory :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "hostnameVerifier"
      "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
      (dex-sget-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "BROWSER_COMPATIBLE_HOSTNAME_VERIFIER"
        "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"))
    (dex-iput-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "socketfactory"
      "Ljavax/net/ssl/SSLSocketFactory;"
      socketfactory)))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "hostnameVerifier"
      "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
      (dex-sget-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "BROWSER_COMPATIBLE_HOSTNAME_VERIFIER"
        "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"))
    (dex-iput-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "socketfactory"
      "Ljavax/net/ssl/SSLSocketFactory;"
      (dex-check-cast "Ljavax/net/ssl/SSLSocketFactory;"
        (dex-invoke-static "Ljavax/net/ssl/SSLSocketFactory;" "getDefault" "()Ljavax/net/SocketFactory;")))))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "createSocket" "()Ljava/net/Socket;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "socketfactory"
          "Ljavax/net/ssl/SSLSocketFactory;")
        "Ljavax/net/ssl/SSLSocketFactory;"
        "createSocket"
        "()Ljava/net/Socket;"))))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "connectSocket"
  "(Ljava/net/Socket;Ljava/lang/String;ILjava/net/InetAddress;ILorg/apache/http/params/HttpParams;)Ljava/net/Socket;"
  :ret :jobject
  :args ((sock :jobject)
          (host :jstring)
          (port :jint)
          (local-address :jobject)
          (local-port :jint)
          (params :jobject))
  :access (:public)
  (block method
    (let
      ((ssl (dex-check-cast "Ljavax/net/ssl/SSLSocket;" (if (dex-if-nez sock) sock (dex-invoke-virtual this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "createSocket" "()Ljava/net/Socket;")))))
      (when
        (or (dex-if-nez local-address) (dex-if-gtz local-port))
        (dex-invoke-virtual ssl "Ljavax/net/ssl/SSLSocket;" "bind" "(Ljava/net/SocketAddress;)V"
          (let
            ((%new-1 (dex-new-instance "Ljava/net/InetSocketAddress;")))
            (dex-invoke-direct %new-1 "Ljava/net/InetSocketAddress;" "<init>" "(Ljava/net/InetAddress;I)V"
              local-address
              (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" local-port 0))
            %new-1)))
      (dex-invoke-virtual ssl "Ljavax/net/ssl/SSLSocket;" "connect" "(Ljava/net/SocketAddress;I)V"
        (let
          ((%new-2 (dex-new-instance "Ljava/net/InetSocketAddress;")))
          (dex-invoke-direct %new-2 "Ljava/net/InetSocketAddress;" "<init>" "(Ljava/lang/String;I)V" host port)
          %new-2)
        (if
          (dex-if-nez params)
          (dex-invoke-static "Lorg/apache/http/params/HttpConnectionParams;" "getConnectionTimeout"
            "(Lorg/apache/http/params/HttpParams;)I"
            params)
          0))
      (when
        (dex-if-nez params)
        (dex-invoke-virtual ssl "Ljavax/net/ssl/SSLSocket;" "setSoTimeout" "(I)V"
          (dex-invoke-static "Lorg/apache/http/params/HttpConnectionParams;" "getSoTimeout"
            "(Lorg/apache/http/params/HttpParams;)I"
            params)))
      (dex-invoke-interface
        (dex-iget-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "hostnameVerifier"
          "Lorg/apache/http/conn/ssl/X509HostnameVerifier;")
        "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
        "verify"
        "(Ljava/lang/String;Ljavax/net/ssl/SSLSocket;)V"
        host
        ssl)
      (return-from method ssl))))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "isSecure" "(Ljava/net/Socket;)Z" :ret :jboolean :args
  ((sock :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz sock)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Socket may not be null."))
          %new-1)))
    (return-from method
      (b2i
        (and
          (dex-if-nez (dex-instance-of sock "Ljavax/net/ssl/SSLSocket;"))
          (not (dex-if-nez (dex-invoke-virtual sock "Ljava/net/Socket;" "isClosed" "()Z"))))))))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "createSocket"
  "(Ljava/net/Socket;Ljava/lang/String;IZ)Ljava/net/Socket;"
  :ret :jobject
  :args ((socket :jobject) (host :jstring) (port :jint) (auto-close :jboolean))
  :access (:public)
  (block method
    (let
      ((ssl (dex-check-cast "Ljavax/net/ssl/SSLSocket;" (dex-invoke-virtual (dex-iget-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "socketfactory" "Ljavax/net/ssl/SSLSocketFactory;") "Ljavax/net/ssl/SSLSocketFactory;" "createSocket" "(Ljava/net/Socket;Ljava/lang/String;IZ)Ljava/net/Socket;" socket host port auto-close))))
      (dex-invoke-interface
        (dex-iget-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "hostnameVerifier"
          "Lorg/apache/http/conn/ssl/X509HostnameVerifier;")
        "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
        "verify"
        "(Ljava/lang/String;Ljavax/net/ssl/SSLSocket;)V"
        host
        ssl)
      (return-from method ssl))))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "setHostnameVerifier"
  "(Lorg/apache/http/conn/ssl/X509HostnameVerifier;)V"
  :ret :void
  :args ((hostname-verifier :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz hostname-verifier)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Hostname verifier may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "hostnameVerifier"
      "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
      hostname-verifier)))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "getHostnameVerifier"
  "()Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "hostnameVerifier"
        "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"))))
(defjava "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "ALLOW_ALL_HOSTNAME_VERIFIER"
      "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/conn/ssl/AllowAllHostnameVerifier;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/conn/ssl/AllowAllHostnameVerifier;" "<init>" "()V")
        %new-1))
    (dex-sput-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "BROWSER_COMPATIBLE_HOSTNAME_VERIFIER"
      "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
      (let
        ((%new-2 (dex-new-instance "Lorg/apache/http/conn/ssl/BrowserCompatHostnameVerifier;")))
        (dex-invoke-direct %new-2 "Lorg/apache/http/conn/ssl/BrowserCompatHostnameVerifier;" "<init>" "()V")
        %new-2))
    (dex-sput-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "STRICT_HOSTNAME_VERIFIER"
      "Lorg/apache/http/conn/ssl/X509HostnameVerifier;"
      (let
        ((%new-3 (dex-new-instance "Lorg/apache/http/conn/ssl/StrictHostnameVerifier;")))
        (dex-invoke-direct %new-3 "Lorg/apache/http/conn/ssl/StrictHostnameVerifier;" "<init>" "()V")
        %new-3))
    (dex-sput-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "DEFAULT_FACTORY"
      "Lorg/apache/http/conn/ssl/SSLSocketFactory;"
      (let
        ((%new-4 (dex-new-instance "Lorg/apache/http/conn/ssl/SSLSocketFactory;")))
        (dex-invoke-direct %new-4 "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "<init>" "()V")
        %new-4))))
(defjava-class "Lorg/apache/http/conn/ssl/StrictHostnameVerifier;" :super
  "Lorg/apache/http/conn/ssl/AbstractVerifier;"
  :access (:public)
  :source "org/apache/http/conn/ssl/StrictHostnameVerifier.java")
(defjava "Lorg/apache/http/conn/ssl/StrictHostnameVerifier;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/conn/ssl/AbstractVerifier;" "<init>" "()V")))
(defjava "Lorg/apache/http/conn/ssl/StrictHostnameVerifier;" "verify"
  "(Ljava/lang/String;[Ljava/lang/String;[Ljava/lang/String;)V"
  :ret :void
  :args ((host :jstring) (cns :jarray) (subject-alts :jarray))
  :access (:public :final)
  (block method
    (dex-invoke-virtual this "Lorg/apache/http/conn/ssl/StrictHostnameVerifier;" "verify"
      "(Ljava/lang/String;[Ljava/lang/String;[Ljava/lang/String;Z)V"
      host
      cns
      subject-alts
      1)))
(defjava "Lorg/apache/http/conn/ssl/StrictHostnameVerifier;" "toString" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public :final)
  (block method (return-from method (dex-const-string "STRICT"))))
(defjava-class "Lorg/apache/http/conn/ssl/X509HostnameVerifier;" :super "Ljava/lang/Object;" :interfaces
  ("Ljavax/net/ssl/HostnameVerifier;")
  :access (:public :abstract :interface)
  :source "org/apache/http/conn/ssl/X509HostnameVerifier.java")
(defjava "Lorg/apache/http/conn/ssl/X509HostnameVerifier;" "verify"
  "(Ljava/lang/String;Ljavax/net/ssl/SSLSocket;)V"
  :ret :void
  :args ((host :jstring) (ssl :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/conn/ssl/X509HostnameVerifier;" "verify"
  "(Ljava/lang/String;Ljava/security/cert/X509Certificate;)V"
  :ret :void
  :args ((host :jstring) (cert :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/conn/ssl/X509HostnameVerifier;" "verify"
  "(Ljava/lang/String;[Ljava/lang/String;[Ljava/lang/String;)V"
  :ret :void
  :args ((host :jstring) (cns :jarray) (subject-alts :jarray))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/cookie/Cookie;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/cookie/Cookie.java")
(defjava "Lorg/apache/http/cookie/Cookie;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/Cookie;" "getValue" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/Cookie;" "getComment" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/Cookie;" "getCommentURL" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/Cookie;" "getExpiryDate" "()Ljava/util/Date;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/Cookie;" "isPersistent" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/Cookie;" "getDomain" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/Cookie;" "getPath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/Cookie;" "getPorts" "()[I" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/Cookie;" "isSecure" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/Cookie;" "getVersion" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/Cookie;" "isExpired" "(Ljava/util/Date;)Z" :ret :jboolean :args
  ((date :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/cookie/CookieOrigin;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "org/apache/http/cookie/CookieOrigin.java")
(defjava-field "Lorg/apache/http/cookie/CookieOrigin;" "host" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Lorg/apache/http/cookie/CookieOrigin;" "path" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Lorg/apache/http/cookie/CookieOrigin;" "port" "I" :type :jint :access (:private :final))
(defjava-field "Lorg/apache/http/cookie/CookieOrigin;" "secure" "Z" :type :jboolean :access (:private :final))
(defjava "Lorg/apache/http/cookie/CookieOrigin;" "<init>" "(Ljava/lang/String;ILjava/lang/String;Z)V" :ret
  :void :args
  ((host :jstring) (port :jint) (path :jstring) (secure :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz host)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Host of origin may not be null"))
          %new-1)))
    (when
      (dex-if-eqz path)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Path of origin may not be null"))
          %new-2)))
    (when
      (dex-if-ltz port)
      (dex-throw
        (let
          ((%new-4 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-4 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Invalid port: "))
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                port)
              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-4)))
    (dex-iput-object this "Lorg/apache/http/cookie/CookieOrigin;" "host" "Ljava/lang/String;"
      (dex-invoke-virtual host "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;"
        (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;")))
    (dex-iput this "Lorg/apache/http/cookie/CookieOrigin;" "port" "I" port)
    (dex-iput-object this "Lorg/apache/http/cookie/CookieOrigin;" "path" "Ljava/lang/String;"
      (if
        (dex-if-nez
          (dex-invoke-virtual
            (dex-invoke-virtual path "Ljava/lang/String;" "trim" "()Ljava/lang/String;")
            "Ljava/lang/String;"
            "isEmpty"
            "()Z"))
        (dex-const-string "/")
        path))
    (dex-iput-boolean this "Lorg/apache/http/cookie/CookieOrigin;" "secure" "Z" secure)))
(defjava "Lorg/apache/http/cookie/CookieOrigin;" "getHost" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/cookie/CookieOrigin;" "host" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/cookie/CookieOrigin;" "getPath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/cookie/CookieOrigin;" "path" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/cookie/CookieOrigin;" "getPort" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Lorg/apache/http/cookie/CookieOrigin;" "port" "I"))))
(defjava "Lorg/apache/http/cookie/CookieOrigin;" "isSecure" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Lorg/apache/http/cookie/CookieOrigin;" "secure" "Z"))))
(defjava-class "Lorg/apache/http/cookie/CookieSpec;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/cookie/CookieSpec.java")
(defjava "Lorg/apache/http/cookie/CookieSpec;" "getVersion" "()I" :ret :jint :args
  ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/CookieSpec;" "parse"
  "(Lorg/apache/http/Header;Lorg/apache/http/cookie/CookieOrigin;)Ljava/util/List;"
  :ret :jobject
  :args ((header :jobject) (origin :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/CookieSpec;" "validate"
  "(Lorg/apache/http/cookie/Cookie;Lorg/apache/http/cookie/CookieOrigin;)V"
  :ret :void
  :args ((cookie :jobject) (origin :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/CookieSpec;" "match"
  "(Lorg/apache/http/cookie/Cookie;Lorg/apache/http/cookie/CookieOrigin;)Z"
  :ret :jboolean
  :args ((cookie :jobject) (origin :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/CookieSpec;" "formatCookies" "(Ljava/util/List;)Ljava/util/List;" :ret
  :jobject :args
  ((cookies :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/CookieSpec;" "getVersionHeader" "()Lorg/apache/http/Header;" :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/cookie/CookieSpecFactory;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/cookie/CookieSpecFactory.java")
(defjava "Lorg/apache/http/cookie/CookieSpecFactory;" "newInstance"
  "(Lorg/apache/http/params/HttpParams;)Lorg/apache/http/cookie/CookieSpec;"
  :ret :jobject
  :args ((params :jobject))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/cookie/CookieSpecRegistry;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "org/apache/http/cookie/CookieSpecRegistry.java")
(defjava-field "Lorg/apache/http/cookie/CookieSpecRegistry;" "registeredSpecs" "Ljava/util/LinkedHashMap;"
  :type :jobject
  :access (:private :final))
(defjava "Lorg/apache/http/cookie/CookieSpecRegistry;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/cookie/CookieSpecRegistry;" "registeredSpecs"
      "Ljava/util/LinkedHashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/apache/http/cookie/CookieSpecRegistry;" "register"
  "(Ljava/lang/String;Lorg/apache/http/cookie/CookieSpecFactory;)V"
  :ret :void
  :args ((name :jstring) (factory :jobject))
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-eqz name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Name may not be null"))
          %new-1)))
    (when
      (dex-if-eqz factory)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Cookie spec factory may not be null"))
          %new-2)))
    (dex-check-cast "Lorg/apache/http/cookie/CookieSpecFactory;"
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/cookie/CookieSpecRegistry;" "registeredSpecs"
          "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-virtual name "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;"
          (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))
        factory))))
(defjava "Lorg/apache/http/cookie/CookieSpecRegistry;" "unregister" "(Ljava/lang/String;)V" :ret :void :args
  ((id :jstring))
  :access (:public :synchronized)
  (block method
    (dex-check-cast "Lorg/apache/http/cookie/CookieSpecFactory;"
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/cookie/CookieSpecRegistry;" "registeredSpecs"
          "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "remove"
        "(Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-virtual id "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;"
          (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))))))
(defjava "Lorg/apache/http/cookie/CookieSpecRegistry;" "getCookieSpec"
  "(Ljava/lang/String;Lorg/apache/http/params/HttpParams;)Lorg/apache/http/cookie/CookieSpec;"
  :ret :jobject
  :args ((name :jstring) (params :jobject))
  :access (:public :synchronized)
  (block method
    (let
      ((factory (dex-check-cast "Lorg/apache/http/cookie/CookieSpecFactory;" (dex-invoke-virtual (dex-iget-object this "Lorg/apache/http/cookie/CookieSpecRegistry;" "registeredSpecs" "Ljava/util/LinkedHashMap;") "Ljava/util/LinkedHashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" (dex-invoke-virtual name "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;" (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))))))
      (when
        (dex-if-eqz factory)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Unsupported cookie spec: "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  name)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-invoke-interface factory "Lorg/apache/http/cookie/CookieSpecFactory;" "newInstance"
          "(Lorg/apache/http/params/HttpParams;)Lorg/apache/http/cookie/CookieSpec;"
          params)))))
(defjava "Lorg/apache/http/cookie/CookieSpecRegistry;" "getCookieSpec"
  "(Ljava/lang/String;)Lorg/apache/http/cookie/CookieSpec;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/apache/http/cookie/CookieSpecRegistry;" "getCookieSpec"
        "(Ljava/lang/String;Lorg/apache/http/params/HttpParams;)Lorg/apache/http/cookie/CookieSpec;"
        name
        0))))
(defjava "Lorg/apache/http/cookie/CookieSpecRegistry;" "getSpecNames" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/apache/http/cookie/CookieSpecRegistry;" "registeredSpecs"
              "Ljava/util/LinkedHashMap;")
            "Ljava/util/LinkedHashMap;"
            "keySet"
            "()Ljava/util/Set;"))
        %new-1))))
(defjava-class "Lorg/apache/http/cookie/MalformedCookieException;" :super "Lorg/apache/http/ProtocolException;"
  :access (:public)
  :source "org/apache/http/cookie/MalformedCookieException.java")
(defjava "Lorg/apache/http/cookie/MalformedCookieException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Lorg/apache/http/ProtocolException;" "<init>" "()V")))
(defjava "Lorg/apache/http/cookie/MalformedCookieException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/ProtocolException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava "Lorg/apache/http/cookie/MalformedCookieException;" "<init>"
  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
  :ret :void
  :args ((message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/ProtocolException;" "<init>"
      "(Ljava/lang/String;Ljava/lang/Throwable;)V"
      message
      cause)))
(defjava-class "Lorg/apache/http/cookie/SetCookie;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/cookie/Cookie;")
  :access (:public :abstract :interface)
  :source "org/apache/http/cookie/SetCookie.java")
(defjava "Lorg/apache/http/cookie/SetCookie;" "setValue" "(Ljava/lang/String;)V" :ret :void :args
  ((value :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/SetCookie;" "setComment" "(Ljava/lang/String;)V" :ret :void :args
  ((comment :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/SetCookie;" "setExpiryDate" "(Ljava/util/Date;)V" :ret :void :args
  ((expiry-date :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/SetCookie;" "setDomain" "(Ljava/lang/String;)V" :ret :void :args
  ((domain :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/SetCookie;" "setPath" "(Ljava/lang/String;)V" :ret :void :args
  ((path :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/SetCookie;" "setSecure" "(Z)V" :ret :void :args
  ((secure :jboolean))
  :access (:public :abstract))
(defjava "Lorg/apache/http/cookie/SetCookie;" "setVersion" "(I)V" :ret :void :args
  ((version :jint))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/entity/AbstractHttpEntity;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/HttpEntity;")
  :access (:public :abstract)
  :source "org/apache/http/entity/AbstractHttpEntity.java")
(defjava-field "Lorg/apache/http/entity/AbstractHttpEntity;" "contentType" "Lorg/apache/http/Header;" :type
  :jobject :access
  (:protected))
(defjava-field "Lorg/apache/http/entity/AbstractHttpEntity;" "contentEncoding" "Lorg/apache/http/Header;" :type
  :jobject :access
  (:protected))
(defjava-field "Lorg/apache/http/entity/AbstractHttpEntity;" "chunked" "Z" :type :jboolean :access
  (:protected))
(defjava "Lorg/apache/http/entity/AbstractHttpEntity;" "<init>" "()V" :ret :void :args
  ()
  :access (:protected :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/entity/AbstractHttpEntity;" "getContentType" "()Lorg/apache/http/Header;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/entity/AbstractHttpEntity;" "contentType"
        "Lorg/apache/http/Header;"))))
(defjava "Lorg/apache/http/entity/AbstractHttpEntity;" "getContentEncoding" "()Lorg/apache/http/Header;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/entity/AbstractHttpEntity;" "contentEncoding"
        "Lorg/apache/http/Header;"))))
(defjava "Lorg/apache/http/entity/AbstractHttpEntity;" "isChunked" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Lorg/apache/http/entity/AbstractHttpEntity;" "chunked" "Z"))))
(defjava "Lorg/apache/http/entity/AbstractHttpEntity;" "setContentType" "(Lorg/apache/http/Header;)V" :ret
  :void :args
  ((content-type :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/entity/AbstractHttpEntity;" "contentType"
      "Lorg/apache/http/Header;"
      content-type)))
(defjava "Lorg/apache/http/entity/AbstractHttpEntity;" "setContentType" "(Ljava/lang/String;)V" :ret :void
  :args ((ct-string :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/entity/AbstractHttpEntity;" "contentType"
      "Lorg/apache/http/Header;"
      (if
        (dex-if-nez ct-string)
        (let
          ((%new-1 (dex-new-instance "Lorg/apache/http/message/BasicHeader;")))
          (dex-invoke-direct %new-1 "Lorg/apache/http/message/BasicHeader;" "<init>"
            "(Ljava/lang/String;Ljava/lang/String;)V"
            (dex-const-string "Content-Type")
            ct-string)
          %new-1)
        0))))
(defjava "Lorg/apache/http/entity/AbstractHttpEntity;" "setContentEncoding" "(Lorg/apache/http/Header;)V" :ret
  :void :args
  ((content-encoding :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/entity/AbstractHttpEntity;" "contentEncoding"
      "Lorg/apache/http/Header;"
      content-encoding)))
(defjava "Lorg/apache/http/entity/AbstractHttpEntity;" "setContentEncoding" "(Ljava/lang/String;)V" :ret :void
  :args ((ce-string :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/entity/AbstractHttpEntity;" "contentEncoding"
      "Lorg/apache/http/Header;"
      (if
        (dex-if-nez ce-string)
        (let
          ((%new-1 (dex-new-instance "Lorg/apache/http/message/BasicHeader;")))
          (dex-invoke-direct %new-1 "Lorg/apache/http/message/BasicHeader;" "<init>"
            "(Ljava/lang/String;Ljava/lang/String;)V"
            (dex-const-string "Content-Encoding")
            ce-string)
          %new-1)
        0))))
(defjava "Lorg/apache/http/entity/AbstractHttpEntity;" "setChunked" "(Z)V" :ret :void :args
  ((b :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Lorg/apache/http/entity/AbstractHttpEntity;" "chunked" "Z" b)))
(defjava "Lorg/apache/http/entity/AbstractHttpEntity;" "consumeContent" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-invoke-virtual this "Lorg/apache/http/entity/AbstractHttpEntity;" "isStreaming" "()Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>"
            "(Ljava/lang/String;)V"
            (dex-const-string "streaming entity does not implement consumeContent()"))
          %new-1)))))
(defjava-class "Lorg/apache/http/entity/BasicHttpEntity;" :super "Lorg/apache/http/entity/AbstractHttpEntity;"
  :access (:public)
  :source "org/apache/http/entity/BasicHttpEntity.java")
(defjava-field "Lorg/apache/http/entity/BasicHttpEntity;" "content" "Ljava/io/InputStream;" :type :jobject
  :access (:private))
(defjava-field "Lorg/apache/http/entity/BasicHttpEntity;" "contentObtained" "Z" :type :jboolean :access
  (:private))
(defjava-field "Lorg/apache/http/entity/BasicHttpEntity;" "length" "J" :type :jlong :access (:private))
(defjava "Lorg/apache/http/entity/BasicHttpEntity;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/entity/AbstractHttpEntity;" "<init>" "()V")
    (dex-iput-wide this "Lorg/apache/http/entity/BasicHttpEntity;" "length" "J" (dex-int-to-long -1))))
(defjava "Lorg/apache/http/entity/BasicHttpEntity;" "getContentLength" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Lorg/apache/http/entity/BasicHttpEntity;" "length" "J"))))
(defjava "Lorg/apache/http/entity/BasicHttpEntity;" "getContent" "()Ljava/io/InputStream;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Lorg/apache/http/entity/BasicHttpEntity;" "content" "Ljava/io/InputStream;"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Content has not been provided"))
          %new-1)))
    (when
      (dex-if-nez (dex-iget-boolean this "Lorg/apache/http/entity/BasicHttpEntity;" "contentObtained" "Z"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Content has been consumed"))
          %new-2)))
    (dex-iput-boolean this "Lorg/apache/http/entity/BasicHttpEntity;" "contentObtained" "Z" 1)
    (return-from method
      (dex-iget-object this "Lorg/apache/http/entity/BasicHttpEntity;" "content" "Ljava/io/InputStream;"))))
(defjava "Lorg/apache/http/entity/BasicHttpEntity;" "isRepeatable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Lorg/apache/http/entity/BasicHttpEntity;" "setContentLength" "(J)V" :ret :void :args
  ((len :jlong))
  :access (:public)
  (block method (dex-iput-wide this "Lorg/apache/http/entity/BasicHttpEntity;" "length" "J" len)))
(defjava "Lorg/apache/http/entity/BasicHttpEntity;" "setContent" "(Ljava/io/InputStream;)V" :ret :void :args
  ((instream :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/entity/BasicHttpEntity;" "content" "Ljava/io/InputStream;" instream)
    (dex-iput-boolean this "Lorg/apache/http/entity/BasicHttpEntity;" "contentObtained" "Z" 0)))
(defjava "Lorg/apache/http/entity/BasicHttpEntity;" "writeTo" "(Ljava/io/OutputStream;)V" :ret :void :args
  ((outstream :jobject))
  :access (:public)
  (block method
    (dex-try-with
      ((in (dex-invoke-virtual this "Lorg/apache/http/entity/BasicHttpEntity;" "getContent" "()Ljava/io/InputStream;")))
      (dex-invoke-virtual in "Ljava/io/InputStream;" "transferTo" "(Ljava/io/OutputStream;)J" outstream))))
(defjava "Lorg/apache/http/entity/BasicHttpEntity;" "isStreaming" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (not
            (dex-if-nez
              (dex-iget-boolean this "Lorg/apache/http/entity/BasicHttpEntity;" "contentObtained" "Z")))
          (dex-if-nez
            (dex-iget-object this "Lorg/apache/http/entity/BasicHttpEntity;" "content" "Ljava/io/InputStream;")))))))
(defjava "Lorg/apache/http/entity/BasicHttpEntity;" "consumeContent" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Lorg/apache/http/entity/BasicHttpEntity;" "content" "Ljava/io/InputStream;"))
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/entity/BasicHttpEntity;" "content" "Ljava/io/InputStream;")
        "Ljava/io/InputStream;"
        "close"
        "()V"))))
(defjava-class "Lorg/apache/http/entity/ByteArrayEntity;" :super "Lorg/apache/http/entity/AbstractHttpEntity;"
  :interfaces ("Ljava/lang/Cloneable;")
  :access (:public)
  :source "org/apache/http/entity/ByteArrayEntity.java")
(defjava-field "Lorg/apache/http/entity/ByteArrayEntity;" "content" "[B" :type :jarray :access
  (:protected :final))
(defjava "Lorg/apache/http/entity/ByteArrayEntity;" "<init>" "([B)V" :ret :void :args
  ((b :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/entity/AbstractHttpEntity;" "<init>" "()V")
    (when
      (dex-if-eqz b)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Source byte array may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/entity/ByteArrayEntity;" "content" "[B" b)))
(defjava "Lorg/apache/http/entity/ByteArrayEntity;" "isRepeatable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Lorg/apache/http/entity/ByteArrayEntity;" "getContentLength" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-int-to-long
        (dex-array-length (dex-iget-object this "Lorg/apache/http/entity/ByteArrayEntity;" "content" "[B"))))))
(defjava "Lorg/apache/http/entity/ByteArrayEntity;" "getContent" "()Ljava/io/InputStream;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/io/ByteArrayInputStream;")))
        (dex-invoke-direct %new-1 "Ljava/io/ByteArrayInputStream;" "<init>" "([B)V"
          (dex-iget-object this "Lorg/apache/http/entity/ByteArrayEntity;" "content" "[B"))
        %new-1))))
(defjava "Lorg/apache/http/entity/ByteArrayEntity;" "writeTo" "(Ljava/io/OutputStream;)V" :ret :void :args
  ((outstream :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual outstream "Ljava/io/OutputStream;" "write" "([B)V"
      (dex-iget-object this "Lorg/apache/http/entity/ByteArrayEntity;" "content" "[B"))))
(defjava "Lorg/apache/http/entity/ByteArrayEntity;" "isStreaming" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Lorg/apache/http/entity/ByteArrayEntity;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-super this "Lorg/apache/http/entity/AbstractHttpEntity;" "clone" "()Ljava/lang/Object;"))))
(defjava-class "Lorg/apache/http/entity/HttpEntityWrapper;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/HttpEntity;")
  :access (:public)
  :source "org/apache/http/entity/HttpEntityWrapper.java")
(defjava-field "Lorg/apache/http/entity/HttpEntityWrapper;" "wrappedEntity" "Lorg/apache/http/HttpEntity;"
  :type :jobject
  :access (:protected))
(defjava "Lorg/apache/http/entity/HttpEntityWrapper;" "<init>" "(Lorg/apache/http/HttpEntity;)V" :ret :void
  :args ((wrapped :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz wrapped)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "wrapped entity must not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/entity/HttpEntityWrapper;" "wrappedEntity"
      "Lorg/apache/http/HttpEntity;"
      wrapped)))
(defjava "Lorg/apache/http/entity/HttpEntityWrapper;" "isRepeatable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Lorg/apache/http/entity/HttpEntityWrapper;" "wrappedEntity"
          "Lorg/apache/http/HttpEntity;")
        "Lorg/apache/http/HttpEntity;"
        "isRepeatable"
        "()Z"))))
(defjava "Lorg/apache/http/entity/HttpEntityWrapper;" "isChunked" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Lorg/apache/http/entity/HttpEntityWrapper;" "wrappedEntity"
          "Lorg/apache/http/HttpEntity;")
        "Lorg/apache/http/HttpEntity;"
        "isChunked"
        "()Z"))))
(defjava "Lorg/apache/http/entity/HttpEntityWrapper;" "getContentLength" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Lorg/apache/http/entity/HttpEntityWrapper;" "wrappedEntity"
          "Lorg/apache/http/HttpEntity;")
        "Lorg/apache/http/HttpEntity;"
        "getContentLength"
        "()J"))))
(defjava "Lorg/apache/http/entity/HttpEntityWrapper;" "getContentType" "()Lorg/apache/http/Header;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Lorg/apache/http/entity/HttpEntityWrapper;" "wrappedEntity"
          "Lorg/apache/http/HttpEntity;")
        "Lorg/apache/http/HttpEntity;"
        "getContentType"
        "()Lorg/apache/http/Header;"))))
(defjava "Lorg/apache/http/entity/HttpEntityWrapper;" "getContentEncoding" "()Lorg/apache/http/Header;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Lorg/apache/http/entity/HttpEntityWrapper;" "wrappedEntity"
          "Lorg/apache/http/HttpEntity;")
        "Lorg/apache/http/HttpEntity;"
        "getContentEncoding"
        "()Lorg/apache/http/Header;"))))
(defjava "Lorg/apache/http/entity/HttpEntityWrapper;" "getContent" "()Ljava/io/InputStream;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Lorg/apache/http/entity/HttpEntityWrapper;" "wrappedEntity"
          "Lorg/apache/http/HttpEntity;")
        "Lorg/apache/http/HttpEntity;"
        "getContent"
        "()Ljava/io/InputStream;"))))
(defjava "Lorg/apache/http/entity/HttpEntityWrapper;" "writeTo" "(Ljava/io/OutputStream;)V" :ret :void :args
  ((outstream :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Lorg/apache/http/entity/HttpEntityWrapper;" "wrappedEntity"
        "Lorg/apache/http/HttpEntity;")
      "Lorg/apache/http/HttpEntity;"
      "writeTo"
      "(Ljava/io/OutputStream;)V"
      outstream)))
(defjava "Lorg/apache/http/entity/HttpEntityWrapper;" "isStreaming" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Lorg/apache/http/entity/HttpEntityWrapper;" "wrappedEntity"
          "Lorg/apache/http/HttpEntity;")
        "Lorg/apache/http/HttpEntity;"
        "isStreaming"
        "()Z"))))
(defjava "Lorg/apache/http/entity/HttpEntityWrapper;" "consumeContent" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Lorg/apache/http/entity/HttpEntityWrapper;" "wrappedEntity"
        "Lorg/apache/http/HttpEntity;")
      "Lorg/apache/http/HttpEntity;"
      "consumeContent"
      "()V")))
(defjava "Lorg/apache/http/entity/HttpEntityWrapper;" "finalize" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method (dex-invoke-super this "Ljava/lang/Object;" "finalize" "()V")))
(defjava-class "Lorg/apache/http/entity/InputStreamEntity;" :super
  "Lorg/apache/http/entity/AbstractHttpEntity;"
  :access (:public)
  :source "org/apache/http/entity/InputStreamEntity.java")
(defjava-field "Lorg/apache/http/entity/InputStreamEntity;" "content" "Ljava/io/InputStream;" :type :jobject
  :access (:private :final))
(defjava-field "Lorg/apache/http/entity/InputStreamEntity;" "length" "J" :type :jlong :access
  (:private :final))
(defjava-field "Lorg/apache/http/entity/InputStreamEntity;" "consumed" "Z" :type :jboolean :access (:private))
(defjava "Lorg/apache/http/entity/InputStreamEntity;" "<init>" "(Ljava/io/InputStream;J)V" :ret :void :args
  ((instream :jobject) (length :jlong))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/entity/AbstractHttpEntity;" "<init>" "()V")
    (when
      (dex-if-eqz instream)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Source input stream may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/entity/InputStreamEntity;" "content" "Ljava/io/InputStream;"
      instream)
    (dex-iput-wide this "Lorg/apache/http/entity/InputStreamEntity;" "length" "J" length)))
(defjava "Lorg/apache/http/entity/InputStreamEntity;" "isRepeatable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Lorg/apache/http/entity/InputStreamEntity;" "getContentLength" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Lorg/apache/http/entity/InputStreamEntity;" "length" "J"))))
(defjava "Lorg/apache/http/entity/InputStreamEntity;" "getContent" "()Ljava/io/InputStream;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/entity/InputStreamEntity;" "content" "Ljava/io/InputStream;"))))
(defjava "Lorg/apache/http/entity/InputStreamEntity;" "writeTo" "(Ljava/io/OutputStream;)V" :ret :void :args
  ((outstream :jobject))
  :access (:public)
  (block method
    (let
      ((buffer (dex-new-array "[B" 4096)))
      (let
        ((remaining (dex-iget-wide this "Lorg/apache/http/entity/InputStreamEntity;" "length" "J")))
        (let
          ((n 0))
          (block break-1
            (loop
              (unless
                (and
                  (or
                    (dex-if-ltz
                      (dex-cmp-long
                        (dex-iget-wide this "Lorg/apache/http/entity/InputStreamEntity;" "length" "J")
                        (dex-int-to-long 0)))
                    (dex-if-gtz (dex-cmp-long remaining (dex-int-to-long 0))))
                  (dex-if-ne
                    (setq n
                      (dex-invoke-virtual
                        (dex-iget-object this "Lorg/apache/http/entity/InputStreamEntity;" "content"
                          "Ljava/io/InputStream;")
                        "Ljava/io/InputStream;"
                        "read"
                        "([BII)I"
                        buffer
                        0
                        (if
                          (dex-if-ltz
                            (dex-cmp-long
                              (dex-iget-wide this "Lorg/apache/http/entity/InputStreamEntity;" "length" "J")
                              (dex-int-to-long 0)))
                          (dex-array-length buffer)
                          (dex-long-to-int
                            (dex-invoke-static "Ljava/lang/Math;" "min" "(JJ)J"
                              (dex-int-to-long (dex-array-length buffer))
                              remaining)))))
                    -1))
                (return-from break-1))
              (block continue-2
                (progn
                  (dex-invoke-virtual outstream "Ljava/io/OutputStream;" "write" "([BII)V" buffer 0 n)
                  (setq remaining (dex-sub-long remaining (dex-int-to-long n)))))))
          (dex-iput-boolean this "Lorg/apache/http/entity/InputStreamEntity;" "consumed" "Z" 1))))))
(defjava "Lorg/apache/http/entity/InputStreamEntity;" "isStreaming" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (not (dex-if-nez (dex-iget-boolean this "Lorg/apache/http/entity/InputStreamEntity;" "consumed" "Z")))))))
(defjava "Lorg/apache/http/entity/InputStreamEntity;" "consumeContent" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput-boolean this "Lorg/apache/http/entity/InputStreamEntity;" "consumed" "Z" 1)
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/entity/InputStreamEntity;" "content" "Ljava/io/InputStream;")
      "Ljava/io/InputStream;"
      "close"
      "()V")))
(defjava-class "Lorg/apache/http/entity/StringEntity;" :super "Lorg/apache/http/entity/AbstractHttpEntity;"
  :interfaces ("Ljava/lang/Cloneable;")
  :access (:public)
  :source "org/apache/http/entity/StringEntity.java")
(defjava-field "Lorg/apache/http/entity/StringEntity;" "content" "[B" :type :jarray :access
  (:protected :final))
(defjava "Lorg/apache/http/entity/StringEntity;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void
  :args ((s :jstring) (charset :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/entity/AbstractHttpEntity;" "<init>" "()V")
    (when
      (dex-if-eqz s)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Source string may not be null"))
          %new-1)))
    (when (dex-if-eqz charset) (setq charset (dex-const-string "ISO-8859-1")))
    (dex-iput-object this "Lorg/apache/http/entity/StringEntity;" "content" "[B"
      (dex-invoke-virtual s "Ljava/lang/String;" "getBytes" "(Ljava/lang/String;)[B" charset))
    (dex-invoke-virtual this "Lorg/apache/http/entity/StringEntity;" "setContentType" "(Ljava/lang/String;)V"
      (let
        ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "text/plain; charset="))
        (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          charset)
        (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Lorg/apache/http/entity/StringEntity;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((s :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/entity/StringEntity;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      s
      0)))
(defjava "Lorg/apache/http/entity/StringEntity;" "isRepeatable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Lorg/apache/http/entity/StringEntity;" "getContentLength" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-int-to-long
        (dex-array-length (dex-iget-object this "Lorg/apache/http/entity/StringEntity;" "content" "[B"))))))
(defjava "Lorg/apache/http/entity/StringEntity;" "getContent" "()Ljava/io/InputStream;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/io/ByteArrayInputStream;")))
        (dex-invoke-direct %new-1 "Ljava/io/ByteArrayInputStream;" "<init>" "([B)V"
          (dex-iget-object this "Lorg/apache/http/entity/StringEntity;" "content" "[B"))
        %new-1))))
(defjava "Lorg/apache/http/entity/StringEntity;" "writeTo" "(Ljava/io/OutputStream;)V" :ret :void :args
  ((outstream :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual outstream "Ljava/io/OutputStream;" "write" "([B)V"
      (dex-iget-object this "Lorg/apache/http/entity/StringEntity;" "content" "[B"))))
(defjava "Lorg/apache/http/entity/StringEntity;" "isStreaming" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Lorg/apache/http/entity/StringEntity;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-super this "Lorg/apache/http/entity/AbstractHttpEntity;" "clone" "()Ljava/lang/Object;"))))
(defjava-class "Lorg/apache/http/impl/client/AbstractHttpClient;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/client/HttpClient;")
  :access (:public :abstract)
  :source "org/apache/http/impl/client/AbstractHttpClient.java")
(defjava-field "Lorg/apache/http/impl/client/AbstractHttpClient;" "defaultParams"
  "Lorg/apache/http/params/HttpParams;"
  :type :jobject
  :access (:private))
(defjava-field "Lorg/apache/http/impl/client/AbstractHttpClient;" "connManager"
  "Lorg/apache/http/conn/ClientConnectionManager;"
  :type :jobject
  :access (:private))
(defjava-field "Lorg/apache/http/impl/client/AbstractHttpClient;" "requestInterceptors" "Ljava/util/ArrayList;"
  :type :jobject
  :access (:private :final))
(defjava-field "Lorg/apache/http/impl/client/AbstractHttpClient;" "responseInterceptors"
  "Ljava/util/ArrayList;"
  :type :jobject
  :access (:private :final))
(defjava-field "Lorg/apache/http/impl/client/AbstractHttpClient;" "retryHandler"
  "Lorg/apache/http/client/HttpRequestRetryHandler;"
  :type :jobject
  :access (:private))
(defjava-field "Lorg/apache/http/impl/client/AbstractHttpClient;" "redirectHandler"
  "Lorg/apache/http/client/RedirectHandler;"
  :type :jobject
  :access (:private))
(defjava-field "Lorg/apache/http/impl/client/AbstractHttpClient;" "credsProvider"
  "Lorg/apache/http/client/CredentialsProvider;"
  :type :jobject
  :access (:private))
(defjava-field "Lorg/apache/http/impl/client/AbstractHttpClient;" "cookieStore"
  "Lorg/apache/http/client/CookieStore;"
  :type :jobject
  :access (:private))
(defjava-field "Lorg/apache/http/impl/client/AbstractHttpClient;" "supportedCookieSpecs"
  "Lorg/apache/http/cookie/CookieSpecRegistry;"
  :type :jobject
  :access (:private))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "<init>"
  "(Lorg/apache/http/conn/ClientConnectionManager;Lorg/apache/http/params/HttpParams;)V"
  :ret :void
  :args ((conman :jobject) (params :jobject))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "requestInterceptors"
      "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "responseInterceptors"
      "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "defaultParams"
      "Lorg/apache/http/params/HttpParams;"
      params)
    (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "connManager"
      "Lorg/apache/http/conn/ClientConnectionManager;"
      conman)))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "createHttpParams"
  "()Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ()
  :access (:protected :abstract))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "createClientConnectionManager"
  "()Lorg/apache/http/conn/ClientConnectionManager;"
  :ret :jobject
  :args ()
  :access (:protected :abstract))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "getParams" "()Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ()
  :access (:public :final :synchronized)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "defaultParams"
          "Lorg/apache/http/params/HttpParams;"))
      (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "defaultParams"
        "Lorg/apache/http/params/HttpParams;"
        (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "createHttpParams"
          "()Lorg/apache/http/params/HttpParams;")))
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "defaultParams"
        "Lorg/apache/http/params/HttpParams;"))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "setParams"
  "(Lorg/apache/http/params/HttpParams;)V"
  :ret :void
  :args ((params :jobject))
  :access (:public :synchronized)
  (block method
    (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "defaultParams"
      "Lorg/apache/http/params/HttpParams;"
      params)))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "getConnectionManager"
  "()Lorg/apache/http/conn/ClientConnectionManager;"
  :ret :jobject
  :args ()
  :access (:public :final :synchronized)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "connManager"
          "Lorg/apache/http/conn/ClientConnectionManager;"))
      (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "connManager"
        "Lorg/apache/http/conn/ClientConnectionManager;"
        (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;"
          "createClientConnectionManager"
          "()Lorg/apache/http/conn/ClientConnectionManager;")))
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "connManager"
        "Lorg/apache/http/conn/ClientConnectionManager;"))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "getCookieSpecs"
  "()Lorg/apache/http/cookie/CookieSpecRegistry;"
  :ret :jobject
  :args ()
  :access (:public :final :synchronized)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "supportedCookieSpecs"
          "Lorg/apache/http/cookie/CookieSpecRegistry;"))
      (progn
        (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "supportedCookieSpecs"
          "Lorg/apache/http/cookie/CookieSpecRegistry;"
          (let
            ((%new-1 (dex-new-instance "Lorg/apache/http/cookie/CookieSpecRegistry;")))
            (dex-invoke-direct %new-1 "Lorg/apache/http/cookie/CookieSpecRegistry;" "<init>" "()V")
            %new-1))
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "supportedCookieSpecs"
            "Lorg/apache/http/cookie/CookieSpecRegistry;")
          "Lorg/apache/http/cookie/CookieSpecRegistry;"
          "register"
          "(Ljava/lang/String;Lorg/apache/http/cookie/CookieSpecFactory;)V"
          (dex-const-string "compatibility")
          (dex-invoke-custom "Lorg/apache/http/cookie/CookieSpecFactory;" "newInstance"
            "(Lorg/apache/http/params/HttpParams;)Lorg/apache/http/cookie/CookieSpec;"
            (:invoke-static "Lorg/apache/http/impl/client/AbstractHttpClient;" "lambda$getCookieSpecs$0"
              "(Lorg/apache/http/params/HttpParams;)Lorg/apache/http/cookie/CookieSpec;")))
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "supportedCookieSpecs"
            "Lorg/apache/http/cookie/CookieSpecRegistry;")
          "Lorg/apache/http/cookie/CookieSpecRegistry;"
          "register"
          "(Ljava/lang/String;Lorg/apache/http/cookie/CookieSpecFactory;)V"
          (dex-const-string "best-match")
          (dex-invoke-custom "Lorg/apache/http/cookie/CookieSpecFactory;" "newInstance"
            "(Lorg/apache/http/params/HttpParams;)Lorg/apache/http/cookie/CookieSpec;"
            (:invoke-static "Lorg/apache/http/impl/client/AbstractHttpClient;" "lambda$getCookieSpecs$1"
              "(Lorg/apache/http/params/HttpParams;)Lorg/apache/http/cookie/CookieSpec;")))))
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "supportedCookieSpecs"
        "Lorg/apache/http/cookie/CookieSpecRegistry;"))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "setCookieSpecs"
  "(Lorg/apache/http/cookie/CookieSpecRegistry;)V"
  :ret :void
  :args ((cookie-spec-registry :jobject))
  :access (:public :synchronized)
  (block method
    (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "supportedCookieSpecs"
      "Lorg/apache/http/cookie/CookieSpecRegistry;"
      cookie-spec-registry)))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "getCookieStore"
  "()Lorg/apache/http/client/CookieStore;"
  :ret :jobject
  :args ()
  :access (:public :final :synchronized)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "cookieStore"
          "Lorg/apache/http/client/CookieStore;"))
      (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "cookieStore"
        "Lorg/apache/http/client/CookieStore;"
        (let
          ((%new-1 (dex-new-instance "Lorg/apache/http/impl/client/BasicCookieStore;")))
          (dex-invoke-direct %new-1 "Lorg/apache/http/impl/client/BasicCookieStore;" "<init>" "()V")
          %new-1)))
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "cookieStore"
        "Lorg/apache/http/client/CookieStore;"))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "setCookieStore"
  "(Lorg/apache/http/client/CookieStore;)V"
  :ret :void
  :args ((cookie-store :jobject))
  :access (:public :synchronized)
  (block method
    (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "cookieStore"
      "Lorg/apache/http/client/CookieStore;"
      cookie-store)))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "getCredentialsProvider"
  "()Lorg/apache/http/client/CredentialsProvider;"
  :ret :jobject
  :args ()
  :access (:public :final :synchronized)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "credsProvider"
          "Lorg/apache/http/client/CredentialsProvider;"))
      (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "credsProvider"
        "Lorg/apache/http/client/CredentialsProvider;"
        (let
          ((%new-1 (dex-new-instance "Lorg/apache/http/impl/client/BasicCredentialsProvider;")))
          (dex-invoke-direct %new-1 "Lorg/apache/http/impl/client/BasicCredentialsProvider;" "<init>" "()V")
          %new-1)))
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "credsProvider"
        "Lorg/apache/http/client/CredentialsProvider;"))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "setCredentialsProvider"
  "(Lorg/apache/http/client/CredentialsProvider;)V"
  :ret :void
  :args ((creds-provider :jobject))
  :access (:public :synchronized)
  (block method
    (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "credsProvider"
      "Lorg/apache/http/client/CredentialsProvider;"
      creds-provider)))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "getHttpRequestRetryHandler"
  "()Lorg/apache/http/client/HttpRequestRetryHandler;"
  :ret :jobject
  :args ()
  :access (:public :final :synchronized)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "retryHandler"
          "Lorg/apache/http/client/HttpRequestRetryHandler;"))
      (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "retryHandler"
        "Lorg/apache/http/client/HttpRequestRetryHandler;"
        (let
          ((%new-1 (dex-new-instance "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;")))
          (dex-invoke-direct %new-1 "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "<init>"
            "()V")
          %new-1)))
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "retryHandler"
        "Lorg/apache/http/client/HttpRequestRetryHandler;"))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "setHttpRequestRetryHandler"
  "(Lorg/apache/http/client/HttpRequestRetryHandler;)V"
  :ret :void
  :args ((retry-handler :jobject))
  :access (:public :synchronized)
  (block method
    (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "retryHandler"
      "Lorg/apache/http/client/HttpRequestRetryHandler;"
      retry-handler)))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "getRedirectHandler"
  "()Lorg/apache/http/client/RedirectHandler;"
  :ret :jobject
  :args ()
  :access (:public :final :synchronized)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "redirectHandler"
          "Lorg/apache/http/client/RedirectHandler;"))
      (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "redirectHandler"
        "Lorg/apache/http/client/RedirectHandler;"
        (let
          ((%new-1 (dex-new-instance "Lorg/apache/http/impl/client/DefaultRedirectHandler;")))
          (dex-invoke-direct %new-1 "Lorg/apache/http/impl/client/DefaultRedirectHandler;" "<init>" "()V")
          %new-1)))
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "redirectHandler"
        "Lorg/apache/http/client/RedirectHandler;"))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "setRedirectHandler"
  "(Lorg/apache/http/client/RedirectHandler;)V"
  :ret :void
  :args ((redirect-handler :jobject))
  :access (:public :synchronized)
  (block method
    (dex-iput-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "redirectHandler"
      "Lorg/apache/http/client/RedirectHandler;"
      redirect-handler)))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "addRequestInterceptor"
  "(Lorg/apache/http/HttpRequestInterceptor;)V"
  :ret :void
  :args ((itcp :jobject))
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-nez itcp)
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "requestInterceptors"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        itcp))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "addRequestInterceptor"
  "(Lorg/apache/http/HttpRequestInterceptor;I)V"
  :ret :void
  :args ((itcp :jobject) (index :jint))
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-nez itcp)
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "requestInterceptors"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(ILjava/lang/Object;)V"
        index
        itcp))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "addResponseInterceptor"
  "(Lorg/apache/http/HttpResponseInterceptor;)V"
  :ret :void
  :args ((itcp :jobject))
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-nez itcp)
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "responseInterceptors"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        itcp))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "addResponseInterceptor"
  "(Lorg/apache/http/HttpResponseInterceptor;I)V"
  :ret :void
  :args ((itcp :jobject) (index :jint))
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-nez itcp)
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "responseInterceptors"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(ILjava/lang/Object;)V"
        index
        itcp))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "clearRequestInterceptors" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "requestInterceptors"
        "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "clearResponseInterceptors" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "responseInterceptors"
        "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "getRequestInterceptorCount" "()I" :ret :jint :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "requestInterceptors"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "getResponseInterceptorCount" "()I" :ret :jint
  :args ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;" "responseInterceptors"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "execute"
  "(Lorg/apache/http/client/methods/HttpUriRequest;)Lorg/apache/http/HttpResponse;"
  :ret :jobject
  :args ((request :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "execute"
        "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/protocol/HttpContext;)Lorg/apache/http/HttpResponse;"
        request
        0))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "execute"
  "(Lorg/apache/http/HttpHost;Lorg/apache/http/HttpRequest;)Lorg/apache/http/HttpResponse;"
  :ret :jobject
  :args ((target :jobject) (request :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "execute"
        "(Lorg/apache/http/HttpHost;Lorg/apache/http/HttpRequest;Lorg/apache/http/protocol/HttpContext;)Lorg/apache/http/HttpResponse;"
        target
        request
        0))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "execute"
  "(Lorg/apache/http/HttpHost;Lorg/apache/http/HttpRequest;Lorg/apache/http/protocol/HttpContext;)Lorg/apache/http/HttpResponse;"
  :ret :jobject
  :args ((target :jobject) (request :jobject) (context :jobject))
  :access (:public :final)
  (let
    ((r 0) (b 0))
    (block method
      (when
        (let
          ((%object-1 request))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Lorg/apache/http/client/methods/HttpUriRequest;"))
            (progn (setq r (dex-check-cast "Lorg/apache/http/client/methods/HttpUriRequest;" %object-1)) t)))
        (progn
          (when
            (and
              (and
                (and
                  (dex-if-nez target)
                  (dex-if-nez
                    (dex-invoke-interface r "Lorg/apache/http/client/methods/HttpUriRequest;" "getURI"
                      "()Ljava/net/URI;")))
                (not
                  (dex-if-nez
                    (dex-invoke-virtual
                      (dex-invoke-interface r "Lorg/apache/http/client/methods/HttpUriRequest;" "getURI"
                        "()Ljava/net/URI;")
                      "Ljava/net/URI;"
                      "isAbsolute"
                      "()Z"))))
              (let
                ((%object-2 r))
                (and
                  (dex-if-nez (dex-instance-of %object-2 "Lorg/apache/http/client/methods/HttpRequestBase;"))
                  (progn
                    (setq b (dex-check-cast "Lorg/apache/http/client/methods/HttpRequestBase;" %object-2))
                    t))))
            (dex-invoke-virtual b "Lorg/apache/http/client/methods/HttpRequestBase;" "setURI"
              "(Ljava/net/URI;)V"
              (dex-invoke-virtual
                (dex-invoke-static "Ljava/net/URI;" "create" "(Ljava/lang/String;)Ljava/net/URI;"
                  (dex-invoke-virtual target "Lorg/apache/http/HttpHost;" "toURI" "()Ljava/lang/String;"))
                "Ljava/net/URI;"
                "resolve"
                "(Ljava/net/URI;)Ljava/net/URI;"
                (dex-invoke-interface r "Lorg/apache/http/client/methods/HttpUriRequest;" "getURI"
                  "()Ljava/net/URI;"))))
          (return-from method
            (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "execute"
              "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/protocol/HttpContext;)Lorg/apache/http/HttpResponse;"
              r
              context))))
      (dex-throw
        (let
          ((%new-3 (dex-new-instance "Lorg/apache/http/client/ClientProtocolException;")))
          (dex-invoke-direct %new-3 "Lorg/apache/http/client/ClientProtocolException;" "<init>"
            "(Ljava/lang/String;)V"
            (dex-const-string "Only requests with a URI are supported"))
          %new-3)))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "execute"
  "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/client/ResponseHandler;)Ljava/lang/Object;"
  :ret :jobject
  :args ((request :jobject) (response-handler :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "execute"
        "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/client/ResponseHandler;Lorg/apache/http/protocol/HttpContext;)Ljava/lang/Object;"
        request
        response-handler
        0))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "execute"
  "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/client/ResponseHandler;Lorg/apache/http/protocol/HttpContext;)Ljava/lang/Object;"
  :ret :jobject
  :args ((request :jobject) (response-handler :jobject) (context :jobject))
  :access (:public)
  (block method
    (let
      ((response (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "execute" "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/protocol/HttpContext;)Lorg/apache/http/HttpResponse;" request context)))
      (dex-try
        (return-from method
          (dex-invoke-interface response-handler "Lorg/apache/http/client/ResponseHandler;" "handleResponse"
            "(Lorg/apache/http/HttpResponse;)Ljava/lang/Object;"
            response))
        (:finally
          (let
            ((entity (dex-invoke-interface response "Lorg/apache/http/HttpResponse;" "getEntity" "()Lorg/apache/http/HttpEntity;")))
            (when
              (dex-if-nez entity)
              (dex-invoke-interface entity "Lorg/apache/http/HttpEntity;" "consumeContent" "()V"))))))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "execute"
  "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/protocol/HttpContext;)Lorg/apache/http/HttpResponse;"
  :ret :jobject
  :args ((request :jobject) (context :jobject))
  :access (:public :final)
  (block method
    (when
      (dex-if-eqz request)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Request must not be null."))
          %new-1)))
    (let
      ((ctx (if (dex-if-nez context) context (let ((%new-2 (dex-new-instance "Lorg/apache/http/protocol/BasicHttpContext;"))) (dex-invoke-direct %new-2 "Lorg/apache/http/protocol/BasicHttpContext;" "<init>" "()V") %new-2))))
      (dex-invoke-interface ctx "Lorg/apache/http/protocol/HttpContext;" "setAttribute"
        "(Ljava/lang/String;Ljava/lang/Object;)V"
        (dex-const-string "http.request")
        request)
      (dex-invoke-interface ctx "Lorg/apache/http/protocol/HttpContext;" "setAttribute"
        "(Ljava/lang/String;Ljava/lang/Object;)V"
        (dex-const-string "http.cookie-store")
        (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "getCookieStore"
          "()Lorg/apache/http/client/CookieStore;"))
      (dex-invoke-interface ctx "Lorg/apache/http/protocol/HttpContext;" "setAttribute"
        "(Ljava/lang/String;Ljava/lang/Object;)V"
        (dex-const-string "http.auth.credentials-provider")
        (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "getCredentialsProvider"
          "()Lorg/apache/http/client/CredentialsProvider;"))
      (let
        ((request-itcps 0))
        (let
          ((response-itcps 0))
          (let
            ((%monitor-3 this))
            (dex-monitor-enter %monitor-3)
            (unwind-protect
              (progn
                (setq request-itcps
                  (let
                    ((%new-4 (dex-new-instance "Ljava/util/ArrayList;")))
                    (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
                      (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;"
                        "requestInterceptors"
                        "Ljava/util/ArrayList;"))
                    %new-4))
                (setq response-itcps
                  (let
                    ((%new-5 (dex-new-instance "Ljava/util/ArrayList;")))
                    (dex-invoke-direct %new-5 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
                      (dex-iget-object this "Lorg/apache/http/impl/client/AbstractHttpClient;"
                        "responseInterceptors"
                        "Ljava/util/ArrayList;"))
                    %new-5)))
              (dex-monitor-exit %monitor-3)))
          (dex-try
            (let
              ((%iterator-8 (dex-invoke-interface request-itcps "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
                (i 0))
              (block break-6
                (loop
                  (unless
                    (dex-if-nez (dex-invoke-interface %iterator-8 "Ljava/util/Iterator;" "hasNext" "()Z"))
                    (return-from break-6))
                  (setq i
                    (dex-invoke-interface %iterator-8 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                  (block continue-7
                    (dex-invoke-interface i "Lorg/apache/http/HttpRequestInterceptor;" "process"
                      "(Lorg/apache/http/HttpRequest;Lorg/apache/http/protocol/HttpContext;)V"
                      request
                      ctx)))))
            (:catch
              ("Lorg/apache/http/HttpException;")
              e
              (dex-throw
                (let
                  ((%new-9 (dex-new-instance "Lorg/apache/http/client/ClientProtocolException;")))
                  (dex-invoke-direct %new-9 "Lorg/apache/http/client/ClientProtocolException;" "<init>"
                    "(Ljava/lang/Throwable;)V"
                    e)
                  %new-9))))
          (let*
            ((attempt 1))
            (block break-10
              (loop
                (block continue-11
                  (progn
                    (when
                      (dex-if-nez
                        (dex-invoke-interface request "Lorg/apache/http/client/methods/HttpUriRequest;"
                          "isAborted"
                          "()Z"))
                      (dex-throw
                        (let
                          ((%new-12 (dex-new-instance "Ljava/io/IOException;")))
                          (dex-invoke-direct %new-12 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
                            (dex-const-string "Request already aborted"))
                          %new-12)))
                    (dex-try
                      (let
                        ((response (dex-invoke-direct this "Lorg/apache/http/impl/client/AbstractHttpClient;" "send" "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/protocol/HttpContext;)Lorg/apache/http/HttpResponse;" request ctx)))
                        (dex-invoke-interface ctx "Lorg/apache/http/protocol/HttpContext;" "setAttribute"
                          "(Ljava/lang/String;Ljava/lang/Object;)V"
                          (dex-const-string "http.response")
                          response)
                        (dex-try
                          (let
                            ((%iterator-15 (dex-invoke-interface response-itcps "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
                              (i-2 0))
                            (block break-13
                              (loop
                                (unless
                                  (dex-if-nez
                                    (dex-invoke-interface %iterator-15 "Ljava/util/Iterator;" "hasNext" "()Z"))
                                  (return-from break-13))
                                (setq i-2
                                  (dex-invoke-interface %iterator-15 "Ljava/util/Iterator;" "next"
                                    "()Ljava/lang/Object;"))
                                (block continue-14
                                  (dex-invoke-interface i-2 "Lorg/apache/http/HttpResponseInterceptor;"
                                    "process"
                                    "(Lorg/apache/http/HttpResponse;Lorg/apache/http/protocol/HttpContext;)V"
                                    response
                                    ctx)))))
                          (:catch
                            ("Lorg/apache/http/HttpException;")
                            e-2
                            (dex-throw
                              (let
                                ((%new-16 (dex-new-instance "Lorg/apache/http/client/ClientProtocolException;")))
                                (dex-invoke-direct %new-16 "Lorg/apache/http/client/ClientProtocolException;"
                                  "<init>"
                                  "(Ljava/lang/Throwable;)V"
                                  e-2)
                                %new-16))))
                        (return-from method response))
                      (:catch
                        ("Ljava/io/IOException;")
                        e-3
                        (when
                          (or
                            (dex-if-nez
                              (dex-invoke-interface request "Lorg/apache/http/client/methods/HttpUriRequest;"
                                "isAborted"
                                "()Z"))
                            (not
                              (dex-if-nez
                                (dex-invoke-interface
                                  (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;"
                                    "getHttpRequestRetryHandler"
                                    "()Lorg/apache/http/client/HttpRequestRetryHandler;")
                                  "Lorg/apache/http/client/HttpRequestRetryHandler;"
                                  "retryRequest"
                                  "(Ljava/io/IOException;ILorg/apache/http/protocol/HttpContext;)Z"
                                  e-3
                                  attempt
                                  ctx))))
                          (dex-throw e-3))))))
                (setq attempt (dex-add-int attempt 1))))))))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "send"
  "(Lorg/apache/http/client/methods/HttpUriRequest;Lorg/apache/http/protocol/HttpContext;)Lorg/apache/http/HttpResponse;"
  :ret :jobject
  :args ((request :jobject) (ctx :jobject))
  :access (:private)
  (let
    ((https 0) (f 0) (enclosing 0))
    (block method
      (let
        ((uri (dex-invoke-interface request "Lorg/apache/http/client/methods/HttpUriRequest;" "getURI" "()Ljava/net/URI;")))
        (when
          (or
            (dex-if-eqz uri)
            (not (dex-if-nez (dex-invoke-virtual uri "Ljava/net/URI;" "isAbsolute" "()Z"))))
          (dex-throw
            (let
              ((%new-2 (dex-new-instance "Lorg/apache/http/client/ClientProtocolException;")))
              (dex-invoke-direct %new-2 "Lorg/apache/http/client/ClientProtocolException;" "<init>"
                "(Ljava/lang/String;)V"
                (let
                  ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "URI does not specify a valid host name: "))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                    uri)
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
              %new-2)))
        (let
          ((params (dex-invoke-interface request "Lorg/apache/http/client/methods/HttpUriRequest;" "getParams" "()Lorg/apache/http/params/HttpParams;")))
          (let
            ((client (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "getParams" "()Lorg/apache/http/params/HttpParams;")))
            (let
              ((connection (dex-check-cast "Ljava/net/HttpURLConnection;" (dex-invoke-virtual (dex-invoke-virtual uri "Ljava/net/URI;" "toURL" "()Ljava/net/URL;") "Ljava/net/URL;" "openConnection" "()Ljava/net/URLConnection;"))))
              (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "setRequestMethod"
                "(Ljava/lang/String;)V"
                (dex-invoke-interface request "Lorg/apache/http/client/methods/HttpUriRequest;" "getMethod"
                  "()Ljava/lang/String;"))
              (let
                ((connect (dex-invoke-static "Lorg/apache/http/params/HttpConnectionParams;" "getConnectionTimeout" "(Lorg/apache/http/params/HttpParams;)I" params)))
                (let
                  ((read (dex-invoke-static "Lorg/apache/http/params/HttpConnectionParams;" "getSoTimeout" "(Lorg/apache/http/params/HttpParams;)I" params)))
                  (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "setConnectTimeout" "(I)V"
                    (if
                      (dex-if-gtz connect)
                      connect
                      (dex-invoke-static "Lorg/apache/http/params/HttpConnectionParams;" "getConnectionTimeout"
                        "(Lorg/apache/http/params/HttpParams;)I"
                        client)))
                  (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "setReadTimeout" "(I)V"
                    (if
                      (dex-if-gtz read)
                      read
                      (dex-invoke-static "Lorg/apache/http/params/HttpConnectionParams;" "getSoTimeout"
                        "(Lorg/apache/http/params/HttpParams;)I"
                        client)))
                  (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "setInstanceFollowRedirects"
                    "(Z)V"
                    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getBooleanParameter"
                      "(Ljava/lang/String;Z)Z"
                      (dex-const-string "http.protocol.handle-redirects")
                      (dex-invoke-interface client "Lorg/apache/http/params/HttpParams;" "getBooleanParameter"
                        "(Ljava/lang/String;Z)Z"
                        (dex-const-string "http.protocol.handle-redirects")
                        1)))
                  (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "setUseCaches" "(Z)V" 0)
                  (when
                    (let
                      ((%object-3 connection))
                      (and
                        (dex-if-nez (dex-instance-of %object-3 "Ljavax/net/ssl/HttpsURLConnection;"))
                        (progn (setq https (dex-check-cast "Ljavax/net/ssl/HttpsURLConnection;" %object-3)) t)))
                    (let
                      ((schemes (if (dex-if-nez (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "getConnectionManager" "()Lorg/apache/http/conn/ClientConnectionManager;")) (dex-invoke-interface (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "getConnectionManager" "()Lorg/apache/http/conn/ClientConnectionManager;") "Lorg/apache/http/conn/ClientConnectionManager;" "getSchemeRegistry" "()Lorg/apache/http/conn/scheme/SchemeRegistry;") 0)))
                      (let
                        ((scheme (if (dex-if-nez schemes) (dex-invoke-virtual schemes "Lorg/apache/http/conn/scheme/SchemeRegistry;" "get" "(Ljava/lang/String;)Lorg/apache/http/conn/scheme/Scheme;" (dex-const-string "https")) 0)))
                        (when
                          (and
                            (and
                              (dex-if-nez scheme)
                              (let
                                ((%object-4 (dex-invoke-virtual scheme "Lorg/apache/http/conn/scheme/Scheme;" "getSocketFactory" "()Lorg/apache/http/conn/scheme/SocketFactory;")))
                                (and
                                  (dex-if-nez
                                    (dex-instance-of %object-4 "Lorg/apache/http/conn/ssl/SSLSocketFactory;"))
                                  (progn
                                    (setq f
                                      (dex-check-cast "Lorg/apache/http/conn/ssl/SSLSocketFactory;" %object-4))
                                    t))))
                            (dex-if-eq
                              (dex-invoke-virtual f "Lorg/apache/http/conn/ssl/SSLSocketFactory;"
                                "getHostnameVerifier"
                                "()Lorg/apache/http/conn/ssl/X509HostnameVerifier;")
                              (dex-sget-object "Lorg/apache/http/conn/ssl/SSLSocketFactory;"
                                "ALLOW_ALL_HOSTNAME_VERIFIER"
                                "Lorg/apache/http/conn/ssl/X509HostnameVerifier;")))
                          (dex-invoke-virtual https "Ljavax/net/ssl/HttpsURLConnection;" "setHostnameVerifier"
                            "(Ljavax/net/ssl/HostnameVerifier;)V"
                            (dex-invoke-custom "Ljavax/net/ssl/HostnameVerifier;" "verify"
                              "(Ljava/lang/String;Ljavax/net/ssl/SSLSession;)Z"
                              (:invoke-static "Lorg/apache/http/impl/client/AbstractHttpClient;"
                                "lambda$send$2"
                                "(Ljava/lang/String;Ljavax/net/ssl/SSLSession;)Z")))))))
                  (let
                    ((agent (dex-invoke-static "Lorg/apache/http/params/HttpProtocolParams;" "getUserAgent" "(Lorg/apache/http/params/HttpParams;)Ljava/lang/String;" params)))
                    (when
                      (dex-if-eqz agent)
                      (setq agent
                        (dex-invoke-static "Lorg/apache/http/params/HttpProtocolParams;" "getUserAgent"
                          "(Lorg/apache/http/params/HttpParams;)Ljava/lang/String;"
                          client)))
                    (when
                      (dex-if-nez agent)
                      (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "setRequestProperty"
                        "(Ljava/lang/String;Ljava/lang/String;)V"
                        (dex-const-string "User-Agent")
                        agent))
                    (let
                      ((%array-7 (dex-invoke-interface request "Lorg/apache/http/client/methods/HttpUriRequest;" "getAllHeaders" "()[Lorg/apache/http/Header;"))
                        (%i-8 0)
                        (h 0))
                      (block break-5
                        (loop
                          (unless (dex-if-lt %i-8 (dex-array-length %array-7)) (return-from break-5))
                          (setq h (dex-aget-object %array-7 %i-8))
                          (block continue-6
                            (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "addRequestProperty"
                              "(Ljava/lang/String;Ljava/lang/String;)V"
                              (dex-invoke-interface h "Lorg/apache/http/Header;" "getName"
                                "()Ljava/lang/String;")
                              (dex-invoke-interface h "Lorg/apache/http/Header;" "getValue"
                                "()Ljava/lang/String;")))
                          (setq %i-8 (dex-add-int %i-8 1)))))
                    (let
                      ((origin (let ((%new-9 (dex-new-instance "Lorg/apache/http/cookie/CookieOrigin;"))) (dex-invoke-direct %new-9 "Lorg/apache/http/cookie/CookieOrigin;" "<init>" "(Ljava/lang/String;ILjava/lang/String;Z)V" (if (dex-if-nez (dex-invoke-virtual uri "Ljava/net/URI;" "getHost" "()Ljava/lang/String;")) (dex-invoke-virtual uri "Ljava/net/URI;" "getHost" "()Ljava/lang/String;") (dex-const-string "")) (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" (dex-invoke-virtual uri "Ljava/net/URI;" "getPort" "()I") 0) (if (and (dex-if-nez (dex-invoke-virtual uri "Ljava/net/URI;" "getPath" "()Ljava/lang/String;")) (not (dex-if-nez (dex-invoke-virtual (dex-invoke-virtual uri "Ljava/net/URI;" "getPath" "()Ljava/lang/String;") "Ljava/lang/String;" "isEmpty" "()Z")))) (dex-invoke-virtual uri "Ljava/net/URI;" "getPath" "()Ljava/lang/String;") (dex-const-string "/")) (dex-invoke-virtual (dex-const-string "https") "Ljava/lang/String;" "equalsIgnoreCase" "(Ljava/lang/String;)Z" (dex-invoke-virtual uri "Ljava/net/URI;" "getScheme" "()Ljava/lang/String;"))) %new-9)))
                      (let
                        ((spec (let ((%new-10 (dex-new-instance "Lorg/apache/http/impl/cookie/BrowserCompatSpec;"))) (dex-invoke-direct %new-10 "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "<init>" "()V") %new-10)))
                        (when
                          (not
                            (dex-if-nez
                              (dex-invoke-interface request "Lorg/apache/http/client/methods/HttpUriRequest;"
                                "containsHeader"
                                "(Ljava/lang/String;)Z"
                                (dex-const-string "Cookie"))))
                          (let
                            ((matched (let ((%new-11 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-11 "Ljava/util/ArrayList;" "<init>" "()V") %new-11)))
                            (let
                              ((now (let ((%new-12 (dex-new-instance "Ljava/util/Date;"))) (dex-invoke-direct %new-12 "Ljava/util/Date;" "<init>" "()V") %new-12)))
                              (let
                                ((%iterator-15 (dex-invoke-interface (dex-invoke-interface (dex-invoke-virtual this "Lorg/apache/http/impl/client/AbstractHttpClient;" "getCookieStore" "()Lorg/apache/http/client/CookieStore;") "Lorg/apache/http/client/CookieStore;" "getCookies" "()Ljava/util/List;") "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
                                  (c 0))
                                (block break-13
                                  (loop
                                    (unless
                                      (dex-if-nez
                                        (dex-invoke-interface %iterator-15 "Ljava/util/Iterator;" "hasNext"
                                          "()Z"))
                                      (return-from break-13))
                                    (setq c
                                      (dex-invoke-interface %iterator-15 "Ljava/util/Iterator;" "next"
                                        "()Ljava/lang/Object;"))
                                    (block continue-14
                                      (when
                                        (and
                                          (not
                                            (dex-if-nez
                                              (dex-invoke-interface c "Lorg/apache/http/cookie/Cookie;"
                                                "isExpired"
                                                "(Ljava/util/Date;)Z"
                                                now)))
                                          (dex-if-nez
                                            (dex-invoke-interface spec "Lorg/apache/http/cookie/CookieSpec;"
                                              "match"
                                              "(Lorg/apache/http/cookie/Cookie;Lorg/apache/http/cookie/CookieOrigin;)Z"
                                              c
                                              origin)))
                                        (dex-invoke-virtual matched "Ljava/util/ArrayList;" "add"
                                          "(Ljava/lang/Object;)Z"
                                          c))))))
                              (when
                                (not
                                  (dex-if-nez
                                    (dex-invoke-virtual matched "Ljava/util/ArrayList;" "isEmpty" "()Z")))
                                (let
                                  ((%iterator-18 (dex-invoke-interface (dex-invoke-interface spec "Lorg/apache/http/cookie/CookieSpec;" "formatCookies" "(Ljava/util/List;)Ljava/util/List;" matched) "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
                                    (h-2 0))
                                  (block break-16
                                    (loop
                                      (unless
                                        (dex-if-nez
                                          (dex-invoke-interface %iterator-18 "Ljava/util/Iterator;" "hasNext"
                                            "()Z"))
                                        (return-from break-16))
                                      (setq h-2
                                        (dex-invoke-interface %iterator-18 "Ljava/util/Iterator;" "next"
                                          "()Ljava/lang/Object;"))
                                      (block continue-17
                                        (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;"
                                          "addRequestProperty"
                                          "(Ljava/lang/String;Ljava/lang/String;)V"
                                          (dex-invoke-interface h-2 "Lorg/apache/http/Header;" "getName"
                                            "()Ljava/lang/String;")
                                          (dex-invoke-interface h-2 "Lorg/apache/http/Header;" "getValue"
                                            "()Ljava/lang/String;"))))))))))
                        (when
                          (and
                            (let
                              ((%object-19 request))
                              (and
                                (dex-if-nez
                                  (dex-instance-of %object-19 "Lorg/apache/http/HttpEntityEnclosingRequest;"))
                                (progn
                                  (setq enclosing
                                    (dex-check-cast "Lorg/apache/http/HttpEntityEnclosingRequest;" %object-19))
                                  t)))
                            (dex-if-nez
                              (dex-invoke-interface enclosing "Lorg/apache/http/HttpEntityEnclosingRequest;"
                                "getEntity"
                                "()Lorg/apache/http/HttpEntity;")))
                          (let
                            ((entity (dex-invoke-interface enclosing "Lorg/apache/http/HttpEntityEnclosingRequest;" "getEntity" "()Lorg/apache/http/HttpEntity;")))
                            (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "setDoOutput" "(Z)V"
                              1)
                            (when
                              (and
                                (dex-if-nez
                                  (dex-invoke-interface entity "Lorg/apache/http/HttpEntity;" "getContentType"
                                    "()Lorg/apache/http/Header;"))
                                (not
                                  (dex-if-nez
                                    (dex-invoke-interface request
                                      "Lorg/apache/http/client/methods/HttpUriRequest;"
                                      "containsHeader"
                                      "(Ljava/lang/String;)Z"
                                      (dex-const-string "Content-Type")))))
                              (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;"
                                "setRequestProperty"
                                "(Ljava/lang/String;Ljava/lang/String;)V"
                                (dex-const-string "Content-Type")
                                (dex-invoke-interface
                                  (dex-invoke-interface entity "Lorg/apache/http/HttpEntity;" "getContentType"
                                    "()Lorg/apache/http/Header;")
                                  "Lorg/apache/http/Header;"
                                  "getValue"
                                  "()Ljava/lang/String;")))
                            (when
                              (and
                                (dex-if-nez
                                  (dex-invoke-interface entity "Lorg/apache/http/HttpEntity;"
                                    "getContentEncoding"
                                    "()Lorg/apache/http/Header;"))
                                (not
                                  (dex-if-nez
                                    (dex-invoke-interface request
                                      "Lorg/apache/http/client/methods/HttpUriRequest;"
                                      "containsHeader"
                                      "(Ljava/lang/String;)Z"
                                      (dex-const-string "Content-Encoding")))))
                              (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;"
                                "setRequestProperty"
                                "(Ljava/lang/String;Ljava/lang/String;)V"
                                (dex-const-string "Content-Encoding")
                                (dex-invoke-interface
                                  (dex-invoke-interface entity "Lorg/apache/http/HttpEntity;"
                                    "getContentEncoding"
                                    "()Lorg/apache/http/Header;")
                                  "Lorg/apache/http/Header;"
                                  "getValue"
                                  "()Ljava/lang/String;")))
                            (let
                              ((length (dex-invoke-interface entity "Lorg/apache/http/HttpEntity;" "getContentLength" "()J")))
                              (if
                                (dex-if-gez (dex-cmp-long length (dex-int-to-long 0)))
                                (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;"
                                  "setFixedLengthStreamingMode"
                                  "(J)V"
                                  length)
                                (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;"
                                  "setChunkedStreamingMode"
                                  "(I)V"
                                  0))
                              (dex-try-with
                                ((out (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "getOutputStream" "()Ljava/io/OutputStream;")))
                                (dex-invoke-interface entity "Lorg/apache/http/HttpEntity;" "writeTo"
                                  "(Ljava/io/OutputStream;)V"
                                  out)))))
                        (let
                          ((code (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "getResponseCode" "()I")))
                          (when
                            (dex-if-ltz code)
                            (dex-throw
                              (let
                                ((%new-20 (dex-new-instance "Lorg/apache/http/NoHttpResponseException;")))
                                (dex-invoke-direct %new-20 "Lorg/apache/http/NoHttpResponseException;" "<init>"
                                  "(Ljava/lang/String;)V"
                                  (dex-const-string "The target server failed to respond"))
                                %new-20)))
                          (let
                            ((response (let ((%new-21 (dex-new-instance "Lorg/apache/http/message/BasicHttpResponse;"))) (dex-invoke-direct %new-21 "Lorg/apache/http/message/BasicHttpResponse;" "<init>" "(Lorg/apache/http/ProtocolVersion;ILjava/lang/String;)V" (dex-sget-object "Lorg/apache/http/HttpVersion;" "HTTP_1_1" "Lorg/apache/http/HttpVersion;") code (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "getResponseMessage" "()Ljava/lang/String;")) %new-21)))
                            (let
                              ((%iterator-31 (dex-invoke-interface (dex-invoke-interface (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "getHeaderFields" "()Ljava/util/Map;") "Ljava/util/Map;" "entrySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
                                (e 0))
                              (block break-22
                                (loop
                                  (unless
                                    (dex-if-nez
                                      (dex-invoke-interface %iterator-31 "Ljava/util/Iterator;" "hasNext" "()Z"))
                                    (return-from break-22))
                                  (setq e
                                    (dex-invoke-interface %iterator-31 "Ljava/util/Iterator;" "next"
                                      "()Ljava/lang/Object;"))
                                  (block continue-23
                                    (progn
                                      (when
                                        (dex-if-eqz
                                          (dex-check-cast "Ljava/lang/String;"
                                            (dex-invoke-interface e "Ljava/util/Map$Entry;" "getKey"
                                              "()Ljava/lang/Object;")))
                                        (return-from continue-23))
                                      (let
                                        ((%iterator-30 (dex-invoke-interface (dex-check-cast "Ljava/util/List;" (dex-invoke-interface e "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;")) "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
                                          (v 0))
                                        (block break-24
                                          (loop
                                            (unless
                                              (dex-if-nez
                                                (dex-invoke-interface %iterator-30 "Ljava/util/Iterator;"
                                                  "hasNext"
                                                  "()Z"))
                                              (return-from break-24))
                                            (setq v
                                              (dex-invoke-interface %iterator-30 "Ljava/util/Iterator;" "next"
                                                "()Ljava/lang/Object;"))
                                            (block continue-25
                                              (let
                                                ((h-3 (let ((%new-26 (dex-new-instance "Lorg/apache/http/message/BasicHeader;"))) (dex-invoke-direct %new-26 "Lorg/apache/http/message/BasicHeader;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" (dex-check-cast "Ljava/lang/String;" (dex-invoke-interface e "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;")) v) %new-26)))
                                                (dex-invoke-virtual response
                                                  "Lorg/apache/http/message/BasicHttpResponse;"
                                                  "addHeader"
                                                  "(Lorg/apache/http/Header;)V"
                                                  h-3)
                                                (when
                                                  (dex-if-nez
                                                    (dex-invoke-virtual
                                                      (dex-check-cast "Ljava/lang/String;"
                                                        (dex-invoke-interface e "Ljava/util/Map$Entry;"
                                                          "getKey"
                                                          "()Ljava/lang/Object;"))
                                                      "Ljava/lang/String;"
                                                      "equalsIgnoreCase"
                                                      "(Ljava/lang/String;)Z"
                                                      (dex-const-string "Set-Cookie")))
                                                  (dex-try
                                                    (let
                                                      ((%iterator-29 (dex-invoke-interface (dex-invoke-interface spec "Lorg/apache/http/cookie/CookieSpec;" "parse" "(Lorg/apache/http/Header;Lorg/apache/http/cookie/CookieOrigin;)Ljava/util/List;" h-3 origin) "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
                                                        (c-2 0))
                                                      (block break-27
                                                        (loop
                                                          (unless
                                                            (dex-if-nez
                                                              (dex-invoke-interface %iterator-29
                                                                "Ljava/util/Iterator;"
                                                                "hasNext"
                                                                "()Z"))
                                                            (return-from break-27))
                                                          (setq c-2
                                                            (dex-invoke-interface %iterator-29
                                                              "Ljava/util/Iterator;"
                                                              "next"
                                                              "()Ljava/lang/Object;"))
                                                          (block continue-28
                                                            (dex-invoke-interface
                                                              (dex-invoke-virtual this
                                                                "Lorg/apache/http/impl/client/AbstractHttpClient;"
                                                                "getCookieStore"
                                                                "()Lorg/apache/http/client/CookieStore;")
                                                              "Lorg/apache/http/client/CookieStore;"
                                                              "addCookie"
                                                              "(Lorg/apache/http/cookie/Cookie;)V"
                                                              c-2)))))
                                                    (:catch
                                                      ("Lorg/apache/http/cookie/MalformedCookieException;")
                                                      ex)))))))))))))
                            (let
                              ((body (if (dex-if-ge code 400) (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "getErrorStream" "()Ljava/io/InputStream;") (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;" "getInputStream" "()Ljava/io/InputStream;"))))
                              (when
                                (and
                                  (dex-if-nez body)
                                  (not
                                    (dex-if-nez
                                      (dex-invoke-virtual
                                        (dex-const-string "HEAD")
                                        "Ljava/lang/String;"
                                        "equals"
                                        "(Ljava/lang/Object;)Z"
                                        (dex-invoke-interface request
                                          "Lorg/apache/http/client/methods/HttpUriRequest;"
                                          "getMethod"
                                          "()Ljava/lang/String;")))))
                                (let
                                  ((entity-2 (let ((%new-32 (dex-new-instance "Lorg/apache/http/entity/BasicHttpEntity;"))) (dex-invoke-direct %new-32 "Lorg/apache/http/entity/BasicHttpEntity;" "<init>" "()V") %new-32)))
                                  (dex-invoke-virtual entity-2 "Lorg/apache/http/entity/BasicHttpEntity;"
                                    "setContent"
                                    "(Ljava/io/InputStream;)V"
                                    (let
                                      ((%new-33 (dex-new-instance "Lorg/apache/http/conn/EofSensorInputStream;")))
                                      (dex-invoke-direct %new-33 "Lorg/apache/http/conn/EofSensorInputStream;"
                                        "<init>"
                                        "(Ljava/io/InputStream;)V"
                                        body)
                                      %new-33))
                                  (dex-invoke-virtual entity-2 "Lorg/apache/http/entity/BasicHttpEntity;"
                                    "setContentLength"
                                    "(J)V"
                                    (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;"
                                      "getContentLengthLong"
                                      "()J"))
                                  (when
                                    (dex-if-nez
                                      (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;"
                                        "getContentType"
                                        "()Ljava/lang/String;"))
                                    (dex-invoke-virtual entity-2 "Lorg/apache/http/entity/BasicHttpEntity;"
                                      "setContentType"
                                      "(Ljava/lang/String;)V"
                                      (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;"
                                        "getContentType"
                                        "()Ljava/lang/String;")))
                                  (when
                                    (dex-if-nez
                                      (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;"
                                        "getContentEncoding"
                                        "()Ljava/lang/String;"))
                                    (dex-invoke-virtual entity-2 "Lorg/apache/http/entity/BasicHttpEntity;"
                                      "setContentEncoding"
                                      "(Ljava/lang/String;)V"
                                      (dex-invoke-virtual connection "Ljava/net/HttpURLConnection;"
                                        "getContentEncoding"
                                        "()Ljava/lang/String;")))
                                  (dex-invoke-virtual response "Lorg/apache/http/message/BasicHttpResponse;"
                                    "setEntity"
                                    "(Lorg/apache/http/HttpEntity;)V"
                                    entity-2)))
                              (return-from method response))))))))))))))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "lambda$getCookieSpecs$0"
  "(Lorg/apache/http/params/HttpParams;)Lorg/apache/http/cookie/CookieSpec;"
  :ret :jobject
  :args ((p :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/impl/cookie/BrowserCompatSpec;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "lambda$getCookieSpecs$1"
  "(Lorg/apache/http/params/HttpParams;)Lorg/apache/http/cookie/CookieSpec;"
  :ret :jobject
  :args ((p :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/impl/cookie/BrowserCompatSpec;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/apache/http/impl/client/AbstractHttpClient;" "lambda$send$2"
  "(Ljava/lang/String;Ljavax/net/ssl/SSLSession;)Z"
  :ret :jboolean
  :args ((host :jstring) (session :jobject))
  :access (:private :static :synthetic)
  (block method (return-from method 1)))
(defjava-class "Lorg/apache/http/impl/client/BasicCookieStore;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/client/CookieStore;")
  :access (:public)
  :source "org/apache/http/impl/client/BasicCookieStore.java")
(defjava-field "Lorg/apache/http/impl/client/BasicCookieStore;" "cookies" "Ljava/util/ArrayList;" :type
  :jobject :access
  (:private :final))
(defjava "Lorg/apache/http/impl/client/BasicCookieStore;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/impl/client/BasicCookieStore;" "cookies" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/apache/http/impl/client/BasicCookieStore;" "addCookie" "(Lorg/apache/http/cookie/Cookie;)V" :ret
  :void :args
  ((cookie :jobject))
  :access (:public :synchronized)
  (block method
    (when (dex-if-eqz cookie) (return-from method))
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/impl/client/BasicCookieStore;" "cookies" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "removeIf"
      "(Ljava/util/function/Predicate;)Z"
      (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
        (:invoke-static "Lorg/apache/http/impl/client/BasicCookieStore;" "lambda$addCookie$0"
          "(Lorg/apache/http/cookie/Cookie;Lorg/apache/http/cookie/Cookie;)Z")
        cookie))
    (when
      (not
        (dex-if-nez
          (dex-invoke-interface cookie "Lorg/apache/http/cookie/Cookie;" "isExpired" "(Ljava/util/Date;)Z"
            (let
              ((%new-1 (dex-new-instance "Ljava/util/Date;")))
              (dex-invoke-direct %new-1 "Ljava/util/Date;" "<init>" "()V")
              %new-1))))
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/impl/client/BasicCookieStore;" "cookies"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        cookie))))
(defjava "Lorg/apache/http/impl/client/BasicCookieStore;" "addCookies" "([Lorg/apache/http/cookie/Cookie;)V"
  :ret :void
  :args ((cookies :jarray))
  :access (:public :synchronized)
  (block method
    (let
      ((%array-3 cookies) (%i-4 0) (c 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq c (dex-aget-object %array-3 %i-4))
          (block continue-2
            (dex-invoke-virtual this "Lorg/apache/http/impl/client/BasicCookieStore;" "addCookie"
              "(Lorg/apache/http/cookie/Cookie;)V"
              c))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Lorg/apache/http/impl/client/BasicCookieStore;" "getCookies" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-iget-object this "Lorg/apache/http/impl/client/BasicCookieStore;" "cookies"
            "Ljava/util/ArrayList;"))
        %new-1))))
(defjava "Lorg/apache/http/impl/client/BasicCookieStore;" "clearExpired" "(Ljava/util/Date;)Z" :ret :jboolean
  :args ((date :jobject))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/impl/client/BasicCookieStore;" "cookies"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "removeIf"
        "(Ljava/util/function/Predicate;)Z"
        (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
          (:invoke-static "Lorg/apache/http/impl/client/BasicCookieStore;" "lambda$clearExpired$1"
            "(Ljava/util/Date;Lorg/apache/http/cookie/Cookie;)Z")
          date)))))
(defjava "Lorg/apache/http/impl/client/BasicCookieStore;" "clear" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/impl/client/BasicCookieStore;" "cookies" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")))
(defjava "Lorg/apache/http/impl/client/BasicCookieStore;" "lambda$addCookie$0"
  "(Lorg/apache/http/cookie/Cookie;Lorg/apache/http/cookie/Cookie;)Z"
  :ret :jboolean
  :args ((cookie :jobject) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (dex-if-nez
              (dex-invoke-virtual
                (dex-invoke-interface c "Lorg/apache/http/cookie/Cookie;" "getName" "()Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-invoke-interface cookie "Lorg/apache/http/cookie/Cookie;" "getName" "()Ljava/lang/String;")))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                (dex-invoke-interface c "Lorg/apache/http/cookie/Cookie;" "getDomain" "()Ljava/lang/String;")
                (dex-invoke-interface cookie "Lorg/apache/http/cookie/Cookie;" "getDomain"
                  "()Ljava/lang/String;"))))
          (dex-if-nez
            (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
              (dex-invoke-interface c "Lorg/apache/http/cookie/Cookie;" "getPath" "()Ljava/lang/String;")
              (dex-invoke-interface cookie "Lorg/apache/http/cookie/Cookie;" "getPath" "()Ljava/lang/String;"))))))))
(defjava "Lorg/apache/http/impl/client/BasicCookieStore;" "lambda$clearExpired$1"
  "(Ljava/util/Date;Lorg/apache/http/cookie/Cookie;)Z"
  :ret :jboolean
  :args ((date :jobject) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-interface c "Lorg/apache/http/cookie/Cookie;" "isExpired" "(Ljava/util/Date;)Z" date))))
(defjava-class "Lorg/apache/http/impl/client/BasicCredentialsProvider;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/client/CredentialsProvider;")
  :access (:public)
  :source "org/apache/http/impl/client/BasicCredentialsProvider.java")
(defjava-field "Lorg/apache/http/impl/client/BasicCredentialsProvider;" "credMap" "Ljava/util/HashMap;" :type
  :jobject :access
  (:private :final))
(defjava "Lorg/apache/http/impl/client/BasicCredentialsProvider;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/impl/client/BasicCredentialsProvider;" "credMap"
      "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/apache/http/impl/client/BasicCredentialsProvider;" "setCredentials"
  "(Lorg/apache/http/auth/AuthScope;Lorg/apache/http/auth/Credentials;)V"
  :ret :void
  :args ((authscope :jobject) (credentials :jobject))
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-eqz authscope)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Authentication scope may not be null"))
          %new-1)))
    (dex-check-cast "Lorg/apache/http/auth/Credentials;"
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/impl/client/BasicCredentialsProvider;" "credMap"
          "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        authscope
        credentials))))
(defjava "Lorg/apache/http/impl/client/BasicCredentialsProvider;" "getCredentials"
  "(Lorg/apache/http/auth/AuthScope;)Lorg/apache/http/auth/Credentials;"
  :ret :jobject
  :args ((authscope :jobject))
  :access (:public :synchronized)
  (block method
    (let
      ((best (dex-check-cast "Lorg/apache/http/auth/Credentials;" (dex-invoke-virtual (dex-iget-object this "Lorg/apache/http/impl/client/BasicCredentialsProvider;" "credMap" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" authscope))))
      (let
        ((best-match -1))
        (when
          (dex-if-eqz best)
          (let
            ((%iterator-3 (dex-invoke-interface (dex-invoke-virtual (dex-iget-object this "Lorg/apache/http/impl/client/BasicCredentialsProvider;" "credMap" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "entrySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
              (e 0))
            (block break-1
              (loop
                (unless
                  (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
                  (return-from break-1))
                (setq e
                  (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                (block continue-2
                  (let
                    ((m (dex-invoke-virtual authscope "Lorg/apache/http/auth/AuthScope;" "match" "(Lorg/apache/http/auth/AuthScope;)I" (dex-check-cast "Lorg/apache/http/auth/AuthScope;" (dex-invoke-interface e "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;")))))
                    (when
                      (dex-if-gt m best-match)
                      (progn
                        (setq best-match m)
                        (setq best
                          (dex-check-cast "Lorg/apache/http/auth/Credentials;"
                            (dex-invoke-interface e "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;")))))))))))
        (return-from method best)))))
(defjava "Lorg/apache/http/impl/client/BasicCredentialsProvider;" "clear" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/impl/client/BasicCredentialsProvider;" "credMap"
        "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "clear"
      "()V")))
(defjava-class "Lorg/apache/http/impl/client/DefaultHttpClient;" :super
  "Lorg/apache/http/impl/client/AbstractHttpClient;"
  :access (:public)
  :source "org/apache/http/impl/client/DefaultHttpClient.java")
(defjava "Lorg/apache/http/impl/client/DefaultHttpClient;" "<init>"
  "(Lorg/apache/http/conn/ClientConnectionManager;Lorg/apache/http/params/HttpParams;)V"
  :ret :void
  :args ((conman :jobject) (params :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/impl/client/AbstractHttpClient;" "<init>"
      "(Lorg/apache/http/conn/ClientConnectionManager;Lorg/apache/http/params/HttpParams;)V"
      conman
      params)))
(defjava "Lorg/apache/http/impl/client/DefaultHttpClient;" "<init>" "(Lorg/apache/http/params/HttpParams;)V"
  :ret :void
  :args ((params :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/impl/client/AbstractHttpClient;" "<init>"
      "(Lorg/apache/http/conn/ClientConnectionManager;Lorg/apache/http/params/HttpParams;)V"
      0
      params)))
(defjava "Lorg/apache/http/impl/client/DefaultHttpClient;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/impl/client/AbstractHttpClient;" "<init>"
      "(Lorg/apache/http/conn/ClientConnectionManager;Lorg/apache/http/params/HttpParams;)V"
      0
      0)))
(defjava "Lorg/apache/http/impl/client/DefaultHttpClient;" "createHttpParams"
  "()Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ()
  :access (:protected)
  (block method
    (let
      ((params (let ((%new-1 (dex-new-instance "Lorg/apache/http/params/BasicHttpParams;"))) (dex-invoke-direct %new-1 "Lorg/apache/http/params/BasicHttpParams;" "<init>" "()V") %new-1)))
      (dex-invoke-static "Lorg/apache/http/params/HttpProtocolParams;" "setVersion"
        "(Lorg/apache/http/params/HttpParams;Lorg/apache/http/ProtocolVersion;)V"
        params
        (dex-sget-object "Lorg/apache/http/HttpVersion;" "HTTP_1_1" "Lorg/apache/http/HttpVersion;"))
      (dex-invoke-static "Lorg/apache/http/params/HttpProtocolParams;" "setContentCharset"
        "(Lorg/apache/http/params/HttpParams;Ljava/lang/String;)V"
        params
        (dex-const-string "ISO-8859-1"))
      (dex-invoke-static "Lorg/apache/http/params/HttpProtocolParams;" "setUserAgent"
        "(Lorg/apache/http/params/HttpParams;Ljava/lang/String;)V"
        params
        (dex-const-string "Apache-HttpClient/UNAVAILABLE (java 1.4)"))
      (dex-invoke-static "Lorg/apache/http/params/HttpConnectionParams;" "setTcpNoDelay"
        "(Lorg/apache/http/params/HttpParams;Z)V"
        params
        1)
      (dex-invoke-static "Lorg/apache/http/params/HttpConnectionParams;" "setSocketBufferSize"
        "(Lorg/apache/http/params/HttpParams;I)V"
        params
        8192)
      (return-from method params))))
(defjava "Lorg/apache/http/impl/client/DefaultHttpClient;" "createClientConnectionManager"
  "()Lorg/apache/http/conn/ClientConnectionManager;"
  :ret :jobject
  :args ()
  :access (:protected)
  (block method
    (let
      ((registry (let ((%new-1 (dex-new-instance "Lorg/apache/http/conn/scheme/SchemeRegistry;"))) (dex-invoke-direct %new-1 "Lorg/apache/http/conn/scheme/SchemeRegistry;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual registry "Lorg/apache/http/conn/scheme/SchemeRegistry;" "register"
        "(Lorg/apache/http/conn/scheme/Scheme;)Lorg/apache/http/conn/scheme/Scheme;"
        (let
          ((%new-2 (dex-new-instance "Lorg/apache/http/conn/scheme/Scheme;")))
          (dex-invoke-direct %new-2 "Lorg/apache/http/conn/scheme/Scheme;" "<init>"
            "(Ljava/lang/String;Lorg/apache/http/conn/scheme/SocketFactory;I)V"
            (dex-const-string "http")
            (dex-invoke-static "Lorg/apache/http/conn/scheme/PlainSocketFactory;" "getSocketFactory"
              "()Lorg/apache/http/conn/scheme/PlainSocketFactory;")
            80)
          %new-2))
      (dex-invoke-virtual registry "Lorg/apache/http/conn/scheme/SchemeRegistry;" "register"
        "(Lorg/apache/http/conn/scheme/Scheme;)Lorg/apache/http/conn/scheme/Scheme;"
        (let
          ((%new-3 (dex-new-instance "Lorg/apache/http/conn/scheme/Scheme;")))
          (dex-invoke-direct %new-3 "Lorg/apache/http/conn/scheme/Scheme;" "<init>"
            "(Ljava/lang/String;Lorg/apache/http/conn/scheme/SocketFactory;I)V"
            (dex-const-string "https")
            (dex-invoke-static "Lorg/apache/http/conn/ssl/SSLSocketFactory;" "getSocketFactory"
              "()Lorg/apache/http/conn/ssl/SSLSocketFactory;")
            443)
          %new-3))
      (return-from method
        (let
          ((%new-4 (dex-new-instance "Lorg/apache/http/impl/conn/SingleClientConnManager;")))
          (dex-invoke-direct %new-4 "Lorg/apache/http/impl/conn/SingleClientConnManager;" "<init>"
            "(Lorg/apache/http/params/HttpParams;Lorg/apache/http/conn/scheme/SchemeRegistry;)V"
            (dex-invoke-virtual this "Lorg/apache/http/impl/client/DefaultHttpClient;" "getParams"
              "()Lorg/apache/http/params/HttpParams;")
            registry)
          %new-4)))))
(defjava-class "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" :super "Ljava/lang/Object;"
  :interfaces ("Lorg/apache/http/client/HttpRequestRetryHandler;")
  :access (:public)
  :source "org/apache/http/impl/client/DefaultHttpRequestRetryHandler.java")
(defjava-field "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "retryCount" "I" :type :jint
  :access (:private :final))
(defjava-field "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "requestSentRetryEnabled" "Z"
  :type :jboolean
  :access (:private :final))
(defjava "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "<init>" "(IZ)V" :ret :void :args
  ((retry-count :jint) (request-sent-retry-enabled :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "retryCount" "I" retry-count)
    (dex-iput-boolean this "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;"
      "requestSentRetryEnabled"
      "Z"
      request-sent-retry-enabled)))
(defjava "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "<init>" "(IZ)V" 3 0)))
(defjava "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "retryRequest"
  "(Ljava/io/IOException;ILorg/apache/http/protocol/HttpContext;)Z"
  :ret :jboolean
  :args ((exception :jobject) (execution-count :jint) (context :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-gt execution-count
        (dex-iget this "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "retryCount" "I"))
      (return-from method 0))
    (when
      (or
        (or
          (dex-if-nez (dex-instance-of exception "Ljava/io/InterruptedIOException;"))
          (dex-if-nez (dex-instance-of exception "Ljava/net/UnknownHostException;")))
        (dex-if-nez (dex-instance-of exception "Ljavax/net/ssl/SSLException;")))
      (return-from method 0))
    (return-from method
      (b2i
        (or
          (dex-if-nez (dex-instance-of exception "Lorg/apache/http/NoHttpResponseException;"))
          (dex-if-nez
            (dex-iget-boolean this "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;"
              "requestSentRetryEnabled"
              "Z")))))))
(defjava "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "isRequestSentRetryEnabled" "()Z" :ret
  :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;"
        "requestSentRetryEnabled"
        "Z"))))
(defjava "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "getRetryCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget this "Lorg/apache/http/impl/client/DefaultHttpRequestRetryHandler;" "retryCount" "I"))))
(defjava-class "Lorg/apache/http/impl/client/DefaultRedirectHandler;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/client/RedirectHandler;")
  :access (:public)
  :source "org/apache/http/impl/client/DefaultRedirectHandler.java")
(defjava "Lorg/apache/http/impl/client/DefaultRedirectHandler;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/impl/client/DefaultRedirectHandler;" "isRedirectRequested"
  "(Lorg/apache/http/HttpResponse;Lorg/apache/http/protocol/HttpContext;)Z"
  :ret :jboolean
  :args ((response :jobject) (context :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz response)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "HTTP response may not be null"))
          %new-1)))
    (let
      ((code (dex-invoke-interface (dex-invoke-interface response "Lorg/apache/http/HttpResponse;" "getStatusLine" "()Lorg/apache/http/StatusLine;") "Lorg/apache/http/StatusLine;" "getStatusCode" "()I")))
      (return-from method
        (b2i
          (or (or (or (dex-if-eq code 301) (dex-if-eq code 302)) (dex-if-eq code 303)) (dex-if-eq code 307)))))))
(defjava "Lorg/apache/http/impl/client/DefaultRedirectHandler;" "getLocationURI"
  "(Lorg/apache/http/HttpResponse;Lorg/apache/http/protocol/HttpContext;)Ljava/net/URI;"
  :ret :jobject
  :args ((response :jobject) (context :jobject))
  :access (:public)
  (let
    ((r 0))
    (block method
      (let
        ((location (dex-invoke-interface response "Lorg/apache/http/HttpResponse;" "getFirstHeader" "(Ljava/lang/String;)Lorg/apache/http/Header;" (dex-const-string "location"))))
        (when
          (dex-if-eqz location)
          (dex-throw
            (let
              ((%new-2 (dex-new-instance "Lorg/apache/http/ProtocolException;")))
              (dex-invoke-direct %new-2 "Lorg/apache/http/ProtocolException;" "<init>" "(Ljava/lang/String;)V"
                (let
                  ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "Received redirect response "))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                    (dex-invoke-interface response "Lorg/apache/http/HttpResponse;" "getStatusLine"
                      "()Lorg/apache/http/StatusLine;"))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string " but no location header"))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
              %new-2)))
        (dex-try
          (let
            ((uri (let ((%new-3 (dex-new-instance "Ljava/net/URI;"))) (dex-invoke-direct %new-3 "Ljava/net/URI;" "<init>" "(Ljava/lang/String;)V" (dex-invoke-interface location "Lorg/apache/http/Header;" "getValue" "()Ljava/lang/String;")) %new-3)))
            (let
              ((request (if (dex-if-nez context) (dex-invoke-interface context "Lorg/apache/http/protocol/HttpContext;" "getAttribute" "(Ljava/lang/String;)Ljava/lang/Object;" (dex-const-string "http.request")) 0)))
              (when
                (and
                  (and
                    (not (dex-if-nez (dex-invoke-virtual uri "Ljava/net/URI;" "isAbsolute" "()Z")))
                    (let
                      ((%object-4 request))
                      (and
                        (dex-if-nez
                          (dex-instance-of %object-4 "Lorg/apache/http/client/methods/HttpUriRequest;"))
                        (progn
                          (setq r
                            (dex-check-cast "Lorg/apache/http/client/methods/HttpUriRequest;" %object-4))
                          t))))
                  (dex-if-nez
                    (dex-invoke-interface r "Lorg/apache/http/client/methods/HttpUriRequest;" "getURI"
                      "()Ljava/net/URI;")))
                (setq uri
                  (dex-invoke-virtual
                    (dex-invoke-interface r "Lorg/apache/http/client/methods/HttpUriRequest;" "getURI"
                      "()Ljava/net/URI;")
                    "Ljava/net/URI;"
                    "resolve"
                    "(Ljava/net/URI;)Ljava/net/URI;"
                    uri)))
              (return-from method uri)))
          (:catch
            ("Ljava/net/URISyntaxException;")
            e
            (dex-throw
              (let
                ((%new-6 (dex-new-instance "Lorg/apache/http/ProtocolException;")))
                (dex-invoke-direct %new-6 "Lorg/apache/http/ProtocolException;" "<init>"
                  "(Ljava/lang/String;Ljava/lang/Throwable;)V"
                  (let
                    ((%builder-5 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-5 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "Invalid redirect URI: "))
                    (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-invoke-interface location "Lorg/apache/http/Header;" "getValue"
                        "()Ljava/lang/String;"))
                    (dex-invoke-virtual %builder-5 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;"))
                  e)
                %new-6))))))))
(defjava-class "Lorg/apache/http/impl/conn/SingleClientConnManager;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/conn/ClientConnectionManager;")
  :access (:public)
  :source "org/apache/http/impl/conn/SingleClientConnManager.java")
(defjava-field "Lorg/apache/http/impl/conn/SingleClientConnManager;" "schemeRegistry"
  "Lorg/apache/http/conn/scheme/SchemeRegistry;"
  :type :jobject
  :access (:protected :final))
(defjava "Lorg/apache/http/impl/conn/SingleClientConnManager;" "<init>"
  "(Lorg/apache/http/params/HttpParams;Lorg/apache/http/conn/scheme/SchemeRegistry;)V"
  :ret :void
  :args ((params :jobject) (schreg :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/impl/conn/SingleClientConnManager;" "schemeRegistry"
      "Lorg/apache/http/conn/scheme/SchemeRegistry;"
      schreg)))
(defjava "Lorg/apache/http/impl/conn/SingleClientConnManager;" "getSchemeRegistry"
  "()Lorg/apache/http/conn/scheme/SchemeRegistry;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/conn/SingleClientConnManager;" "schemeRegistry"
        "Lorg/apache/http/conn/scheme/SchemeRegistry;"))))
(defjava "Lorg/apache/http/impl/conn/SingleClientConnManager;" "closeIdleConnections"
  "(JLjava/util/concurrent/TimeUnit;)V"
  :ret :void
  :args ((idletime :jlong) (tunit :jobject))
  :access (:public)
  (block method))
(defjava "Lorg/apache/http/impl/conn/SingleClientConnManager;" "closeExpiredConnections" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Lorg/apache/http/impl/conn/SingleClientConnManager;" "shutdown" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Lorg/apache/http/impl/conn/tsccm/ThreadSafeClientConnManager;" :super "Ljava/lang/Object;"
  :interfaces ("Lorg/apache/http/conn/ClientConnectionManager;")
  :access (:public)
  :source "org/apache/http/impl/conn/tsccm/ThreadSafeClientConnManager.java")
(defjava-field "Lorg/apache/http/impl/conn/tsccm/ThreadSafeClientConnManager;" "schemeRegistry"
  "Lorg/apache/http/conn/scheme/SchemeRegistry;"
  :type :jobject
  :access (:protected :final))
(defjava "Lorg/apache/http/impl/conn/tsccm/ThreadSafeClientConnManager;" "<init>"
  "(Lorg/apache/http/params/HttpParams;Lorg/apache/http/conn/scheme/SchemeRegistry;)V"
  :ret :void
  :args ((params :jobject) (schreg :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz params)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "HTTP parameters may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/impl/conn/tsccm/ThreadSafeClientConnManager;" "schemeRegistry"
      "Lorg/apache/http/conn/scheme/SchemeRegistry;"
      schreg)))
(defjava "Lorg/apache/http/impl/conn/tsccm/ThreadSafeClientConnManager;" "getSchemeRegistry"
  "()Lorg/apache/http/conn/scheme/SchemeRegistry;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/conn/tsccm/ThreadSafeClientConnManager;" "schemeRegistry"
        "Lorg/apache/http/conn/scheme/SchemeRegistry;"))))
(defjava "Lorg/apache/http/impl/conn/tsccm/ThreadSafeClientConnManager;" "closeIdleConnections"
  "(JLjava/util/concurrent/TimeUnit;)V"
  :ret :void
  :args ((idletime :jlong) (tunit :jobject))
  :access (:public)
  (block method))
(defjava "Lorg/apache/http/impl/conn/tsccm/ThreadSafeClientConnManager;" "closeExpiredConnections" "()V" :ret
  :void :args
  ()
  :access (:public)
  (block method))
(defjava "Lorg/apache/http/impl/conn/tsccm/ThreadSafeClientConnManager;" "shutdown" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Lorg/apache/http/impl/conn/tsccm/ThreadSafeClientConnManager;" "getConnectionsInPool" "()I" :ret
  :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Lorg/apache/http/impl/cookie/BasicClientCookie;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/cookie/SetCookie;" "Ljava/lang/Cloneable;" "Ljava/io/Serializable;")
  :access (:public)
  :source "org/apache/http/impl/cookie/BasicClientCookie.java")
(defjava-field "Lorg/apache/http/impl/cookie/BasicClientCookie;" "name" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Lorg/apache/http/impl/cookie/BasicClientCookie;" "attribs" "Ljava/util/HashMap;" :type :jobject
  :access (:private :final))
(defjava-field "Lorg/apache/http/impl/cookie/BasicClientCookie;" "value" "Ljava/lang/String;" :type :jstring
  :access (:private))
(defjava-field "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieComment" "Ljava/lang/String;" :type
  :jstring :access
  (:private))
(defjava-field "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieDomain" "Ljava/lang/String;" :type
  :jstring :access
  (:private))
(defjava-field "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookiePath" "Ljava/lang/String;" :type
  :jstring :access
  (:private))
(defjava-field "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieExpiryDate" "Ljava/util/Date;" :type
  :jobject :access
  (:private))
(defjava-field "Lorg/apache/http/impl/cookie/BasicClientCookie;" "isSecure" "Z" :type :jboolean :access
  (:private))
(defjava-field "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieVersion" "I" :type :jint :access
  (:private))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((name :jstring) (value :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "attribs" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (when
      (dex-if-eqz name)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Name may not be null"))
          %new-2)))
    (dex-iput-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "name" "Ljava/lang/String;" name)
    (dex-iput-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "value" "Ljava/lang/String;" value)))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "name" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "getValue" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "value" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "setValue" "(Ljava/lang/String;)V" :ret :void :args
  ((value :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "value" "Ljava/lang/String;" value)))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "getComment" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieComment"
        "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "setComment" "(Ljava/lang/String;)V" :ret :void
  :args ((comment :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieComment"
      "Ljava/lang/String;"
      comment)))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "getCommentURL" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "getExpiryDate" "()Ljava/util/Date;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieExpiryDate"
        "Ljava/util/Date;"))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "setExpiryDate" "(Ljava/util/Date;)V" :ret :void
  :args ((expiry-date :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieExpiryDate"
      "Ljava/util/Date;"
      expiry-date)))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "isPersistent" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieExpiryDate"
            "Ljava/util/Date;"))))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "getDomain" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieDomain"
        "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "setDomain" "(Ljava/lang/String;)V" :ret :void :args
  ((domain :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieDomain" "Ljava/lang/String;"
      (if
        (dex-if-nez domain)
        (dex-invoke-virtual domain "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;"
          (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))
        0))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "getPath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookiePath" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "setPath" "(Ljava/lang/String;)V" :ret :void :args
  ((path :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookiePath" "Ljava/lang/String;"
      path)))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "isSecure" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "isSecure" "Z"))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "setSecure" "(Z)V" :ret :void :args
  ((secure :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "isSecure" "Z" secure)))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "getPorts" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "getVersion" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieVersion" "I"))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "setVersion" "(I)V" :ret :void :args
  ((version :jint))
  :access (:public)
  (block method (dex-iput this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieVersion" "I" version)))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "isExpired" "(Ljava/util/Date;)Z" :ret :jboolean
  :args ((date :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz date)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Date may not be null"))
          %new-1)))
    (return-from method
      (b2i
        (and
          (dex-if-nez
            (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieExpiryDate"
              "Ljava/util/Date;"))
          (dex-if-lez
            (dex-cmp-long
              (dex-invoke-virtual
                (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieExpiryDate"
                  "Ljava/util/Date;")
                "Ljava/util/Date;"
                "getTime"
                "()J")
              (dex-invoke-virtual date "Ljava/util/Date;" "getTime" "()J"))))))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "setAttribute"
  "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((name :jstring) (value :jstring))
  :access (:public)
  (block method
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "attribs" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        name
        value))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "getAttribute"
  "(Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "attribs"
            "Ljava/util/HashMap;")
          "Ljava/util/HashMap;"
          "get"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          name)))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "containsAttribute" "(Ljava/lang/String;)Z" :ret
  :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-virtual
              (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "attribs"
                "Ljava/util/HashMap;")
              "Ljava/util/HashMap;"
              "get"
              "(Ljava/lang/Object;)Ljava/lang/Object;"
              name)))))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))))
(defjava "Lorg/apache/http/impl/cookie/BasicClientCookie;" "toString" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "[version: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "cookieVersion" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "][name: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "name" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "][value: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Lorg/apache/http/impl/cookie/BasicClientCookie;" "value" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "]"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/cookie/CookieSpec;")
  :access (:public)
  :source "org/apache/http/impl/cookie/BrowserCompatSpec.java")
(defjava "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "<init>" "([Ljava/lang/String;)V" :ret :void :args
  ((datepatterns :jarray))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "getVersion" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "parse"
  "(Lorg/apache/http/Header;Lorg/apache/http/cookie/CookieOrigin;)Ljava/util/List;"
  :ret :jobject
  :args ((header :jobject) (origin :jobject))
  :access (:public)
  (block method
    (when
      (or (dex-if-eqz header) (dex-if-eqz origin))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Header and origin may not be null"))
          %new-1)))
    (let
      ((out (let ((%new-2 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V") %new-2)))
      (let
        ((value (dex-invoke-interface header "Lorg/apache/http/Header;" "getValue" "()Ljava/lang/String;")))
        (when (dex-if-eqz value) (return-from method out))
        (let
          ((parts (dex-invoke-virtual value "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string ";"))))
          (let
            ((eq (dex-invoke-virtual (dex-aget-object parts 0) "Ljava/lang/String;" "indexOf" "(I)I" 61)))
            (when
              (dex-if-lez eq)
              (dex-throw
                (let
                  ((%new-3 (dex-new-instance "Lorg/apache/http/cookie/MalformedCookieException;")))
                  (dex-invoke-direct %new-3 "Lorg/apache/http/cookie/MalformedCookieException;" "<init>"
                    "(Ljava/lang/String;)V"
                    (dex-const-string "Cookie name may not be empty"))
                  %new-3)))
            (let
              ((cookie (let ((%new-4 (dex-new-instance "Lorg/apache/http/impl/cookie/BasicClientCookie;"))) (dex-invoke-direct %new-4 "Lorg/apache/http/impl/cookie/BasicClientCookie;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" (dex-invoke-virtual (dex-invoke-virtual (dex-aget-object parts 0) "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 eq) "Ljava/lang/String;" "trim" "()Ljava/lang/String;") (dex-invoke-virtual (dex-invoke-virtual (dex-aget-object parts 0) "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" (dex-add-int eq 1)) "Ljava/lang/String;" "trim" "()Ljava/lang/String;")) %new-4)))
              (let
                ((path (dex-invoke-virtual origin "Lorg/apache/http/cookie/CookieOrigin;" "getPath" "()Ljava/lang/String;")))
                (let
                  ((slash (dex-invoke-virtual path "Ljava/lang/String;" "lastIndexOf" "(I)I" 47)))
                  (dex-invoke-virtual cookie "Lorg/apache/http/impl/cookie/BasicClientCookie;" "setPath"
                    "(Ljava/lang/String;)V"
                    (if
                      (dex-if-gtz slash)
                      (dex-invoke-virtual path "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0
                        slash)
                      (dex-const-string "/")))
                  (dex-invoke-virtual cookie "Lorg/apache/http/impl/cookie/BasicClientCookie;" "setDomain"
                    "(Ljava/lang/String;)V"
                    (dex-invoke-virtual origin "Lorg/apache/http/cookie/CookieOrigin;" "getHost"
                      "()Ljava/lang/String;"))
                  (let*
                    ((i 1))
                    (block break-5
                      (loop
                        (unless (dex-if-lt i (dex-array-length parts)) (return-from break-5))
                        (block continue-6
                          (let
                            ((p (dex-invoke-virtual (dex-aget-object parts i) "Ljava/lang/String;" "trim" "()Ljava/lang/String;")))
                            (let
                              ((e (dex-invoke-virtual p "Ljava/lang/String;" "indexOf" "(I)I" 61)))
                              (let
                                ((name (dex-invoke-virtual (dex-invoke-virtual (if (dex-if-gez e) (dex-invoke-virtual p "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 e) p) "Ljava/lang/String;" "trim" "()Ljava/lang/String;") "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;" (dex-sget-object "Ljava/util/Locale;" "ENGLISH" "Ljava/util/Locale;"))))
                                (let
                                  ((v (if (dex-if-gez e) (dex-invoke-virtual (dex-invoke-virtual p "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" (dex-add-int e 1)) "Ljava/lang/String;" "trim" "()Ljava/lang/String;") 0)))
                                  (block break-7
                                    (let
                                      ((%switch-8 name))
                                      (tagbody
                                        (dex-string-switch %switch-8
                                          (("domain") case-9)
                                          (("path") case-10)
                                          (("secure") case-11)
                                          (("comment") case-12)
                                          (("max-age") case-13)
                                          (("expires") case-15)
                                          (("version") case-16)
                                          (:default case-17))
                                        case-9
                                        (when
                                          (and
                                            (dex-if-nez v)
                                            (not
                                              (dex-if-nez
                                                (dex-invoke-virtual v "Ljava/lang/String;" "isEmpty" "()Z"))))
                                          (dex-invoke-virtual cookie
                                            "Lorg/apache/http/impl/cookie/BasicClientCookie;"
                                            "setDomain"
                                            "(Ljava/lang/String;)V"
                                            v))
                                        (return-from break-7)
                                        case-10
                                        (when
                                          (and
                                            (dex-if-nez v)
                                            (not
                                              (dex-if-nez
                                                (dex-invoke-virtual v "Ljava/lang/String;" "isEmpty" "()Z"))))
                                          (dex-invoke-virtual cookie
                                            "Lorg/apache/http/impl/cookie/BasicClientCookie;"
                                            "setPath"
                                            "(Ljava/lang/String;)V"
                                            v))
                                        (return-from break-7)
                                        case-11
                                        (dex-invoke-virtual cookie
                                          "Lorg/apache/http/impl/cookie/BasicClientCookie;"
                                          "setSecure"
                                          "(Z)V"
                                          1)
                                        (return-from break-7)
                                        case-12
                                        (dex-invoke-virtual cookie
                                          "Lorg/apache/http/impl/cookie/BasicClientCookie;"
                                          "setComment"
                                          "(Ljava/lang/String;)V"
                                          v)
                                        (return-from break-7)
                                        case-13
                                        (dex-try
                                          (dex-invoke-virtual cookie
                                            "Lorg/apache/http/impl/cookie/BasicClientCookie;"
                                            "setExpiryDate"
                                            "(Ljava/util/Date;)V"
                                            (let
                                              ((%new-14 (dex-new-instance "Ljava/util/Date;")))
                                              (dex-invoke-direct %new-14 "Ljava/util/Date;" "<init>" "(J)V"
                                                (dex-add-long
                                                  (dex-invoke-static "Ljava/lang/System;" "currentTimeMillis"
                                                    "()J")
                                                  (dex-mul-long
                                                    (dex-invoke-static "Ljava/lang/Long;" "parseLong"
                                                      "(Ljava/lang/String;)J"
                                                      v)
                                                    (dex-int-to-long 1000))))
                                              %new-14))
                                          (:catch ("Ljava/lang/NumberFormatException;") ex))
                                        (return-from break-7)
                                        case-15
                                        (dex-try
                                          (when
                                            (dex-if-nez v)
                                            (dex-invoke-virtual cookie
                                              "Lorg/apache/http/impl/cookie/BasicClientCookie;"
                                              "setExpiryDate"
                                              "(Ljava/util/Date;)V"
                                              (dex-invoke-static "Lorg/apache/http/impl/cookie/DateUtils;"
                                                "parseDate"
                                                "(Ljava/lang/String;)Ljava/util/Date;"
                                                v)))
                                          (:catch ("Lorg/apache/http/impl/cookie/DateParseException;") ex-2))
                                        (return-from break-7)
                                        case-16
                                        (dex-try
                                          (dex-invoke-virtual cookie
                                            "Lorg/apache/http/impl/cookie/BasicClientCookie;"
                                            "setVersion"
                                            "(I)V"
                                            (dex-invoke-static "Ljava/lang/Integer;" "parseInt"
                                              "(Ljava/lang/String;)I"
                                              v))
                                          (:catch ("Ljava/lang/NumberFormatException;") ex-3))
                                        (return-from break-7)
                                        case-17
                                        (return-from break-7))))
                                  (dex-invoke-virtual cookie "Lorg/apache/http/impl/cookie/BasicClientCookie;"
                                    "setAttribute"
                                    "(Ljava/lang/String;Ljava/lang/String;)V"
                                    name
                                    v))))))
                        (setq i (dex-add-int i 1)))))
                  (dex-invoke-interface out "Ljava/util/List;" "add" "(Ljava/lang/Object;)Z" cookie)
                  (return-from method out))))))))))
(defjava "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "validate"
  "(Lorg/apache/http/cookie/Cookie;Lorg/apache/http/cookie/CookieOrigin;)V"
  :ret :void
  :args ((cookie :jobject) (origin :jobject))
  :access (:public)
  (block method
    (when
      (or (dex-if-eqz cookie) (dex-if-eqz origin))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Cookie and origin may not be null"))
          %new-1)))))
(defjava "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "match"
  "(Lorg/apache/http/cookie/Cookie;Lorg/apache/http/cookie/CookieOrigin;)Z"
  :ret :jboolean
  :args ((cookie :jobject) (origin :jobject))
  :access (:public)
  (block method
    (let
      ((domain (dex-invoke-interface cookie "Lorg/apache/http/cookie/Cookie;" "getDomain" "()Ljava/lang/String;")))
      (let
        ((host (dex-invoke-virtual origin "Lorg/apache/http/cookie/CookieOrigin;" "getHost" "()Ljava/lang/String;")))
        (when
          (dex-if-nez domain)
          (let
            ((d (if (dex-if-nez (dex-invoke-virtual domain "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" (dex-const-string "."))) (dex-invoke-virtual domain "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 1) domain)))
            (when
              (and
                (not
                  (dex-if-nez
                    (dex-invoke-virtual host "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z" d)))
                (not
                  (dex-if-nez
                    (dex-invoke-virtual host "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z"
                      (let
                        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          (dex-const-string "."))
                        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                          d)
                        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString"
                          "()Ljava/lang/String;"))))))
              (return-from method 0))))
        (let
          ((path (if (dex-if-nez (dex-invoke-interface cookie "Lorg/apache/http/cookie/Cookie;" "getPath" "()Ljava/lang/String;")) (dex-invoke-interface cookie "Lorg/apache/http/cookie/Cookie;" "getPath" "()Ljava/lang/String;") (dex-const-string "/"))))
          (when
            (not
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-invoke-virtual origin "Lorg/apache/http/cookie/CookieOrigin;" "getPath"
                    "()Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "startsWith"
                  "(Ljava/lang/String;)Z"
                  path)))
            (return-from method 0))
          (return-from method
            (b2i
              (or
                (not
                  (dex-if-nez
                    (dex-invoke-interface cookie "Lorg/apache/http/cookie/Cookie;" "isSecure" "()Z")))
                (dex-if-nez
                  (dex-invoke-virtual origin "Lorg/apache/http/cookie/CookieOrigin;" "isSecure" "()Z"))))))))))
(defjava "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "formatCookies" "(Ljava/util/List;)Ljava/util/List;"
  :ret :jobject
  :args ((cookies :jobject))
  :access (:public)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (let
        ((%iterator-4 (dex-invoke-interface cookies "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
          (c 0))
        (block break-2
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-2))
            (setq c (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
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
                      (dex-invoke-interface c "Lorg/apache/http/cookie/Cookie;" "getName"
                        "()Ljava/lang/String;"))
                    "Ljava/lang/StringBuilder;"
                    "append"
                    "(C)Ljava/lang/StringBuilder;"
                    61)
                  "Ljava/lang/StringBuilder;"
                  "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (if
                    (dex-if-nez
                      (dex-invoke-interface c "Lorg/apache/http/cookie/Cookie;" "getValue"
                        "()Ljava/lang/String;"))
                    (dex-invoke-interface c "Lorg/apache/http/cookie/Cookie;" "getValue" "()Ljava/lang/String;")
                    (dex-const-string ""))))))))
      (let
        ((out (let ((%new-5 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-5 "Ljava/util/ArrayList;" "<init>" "()V") %new-5)))
        (dex-invoke-interface out "Ljava/util/List;" "add" "(Ljava/lang/Object;)Z"
          (let
            ((%new-6 (dex-new-instance "Lorg/apache/http/message/BasicHeader;")))
            (dex-invoke-direct %new-6 "Lorg/apache/http/message/BasicHeader;" "<init>"
              "(Ljava/lang/String;Ljava/lang/String;)V"
              (dex-const-string "Cookie")
              (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            %new-6))
        (return-from method out)))))
(defjava "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "getVersionHeader" "()Lorg/apache/http/Header;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Lorg/apache/http/impl/cookie/BrowserCompatSpec;" "toString" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method (return-from method (dex-const-string "compatibility"))))
(defjava-class "Lorg/apache/http/impl/cookie/DateParseException;" :super "Ljava/lang/Exception;" :access
  (:public)
  :source "org/apache/http/impl/cookie/DateParseException.java")
(defjava "Lorg/apache/http/impl/cookie/DateParseException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "()V")))
(defjava "Lorg/apache/http/impl/cookie/DateParseException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava-class "Lorg/apache/http/impl/cookie/DateUtils;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "org/apache/http/impl/cookie/DateUtils.java")
(defjava-field "Lorg/apache/http/impl/cookie/DateUtils;" "PATTERN_RFC1123" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "EEE, dd MMM yyyy HH:mm:ss zzz"))
(defjava-field "Lorg/apache/http/impl/cookie/DateUtils;" "PATTERN_RFC1036" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "EEEE, dd-MMM-yy HH:mm:ss zzz"))
(defjava-field "Lorg/apache/http/impl/cookie/DateUtils;" "PATTERN_ASCTIME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "EEE MMM d HH:mm:ss yyyy"))
(defjava-field "Lorg/apache/http/impl/cookie/DateUtils;" "GMT" "Ljava/util/TimeZone;" :type :jobject :access
  (:public :static :final))
(defjava-field "Lorg/apache/http/impl/cookie/DateUtils;" "DEFAULT_PATTERNS" "[Ljava/lang/String;" :type :jarray
  :access (:private :static :final))
(defjava "Lorg/apache/http/impl/cookie/DateUtils;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/impl/cookie/DateUtils;" "parseDate" "(Ljava/lang/String;)Ljava/util/Date;" :ret
  :jobject :args
  ((date-value :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Lorg/apache/http/impl/cookie/DateUtils;" "parseDate"
        "(Ljava/lang/String;[Ljava/lang/String;Ljava/util/Date;)Ljava/util/Date;"
        date-value
        0
        0))))
(defjava "Lorg/apache/http/impl/cookie/DateUtils;" "parseDate"
  "(Ljava/lang/String;[Ljava/lang/String;)Ljava/util/Date;"
  :ret :jobject
  :args ((date-value :jstring) (date-formats :jarray))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Lorg/apache/http/impl/cookie/DateUtils;" "parseDate"
        "(Ljava/lang/String;[Ljava/lang/String;Ljava/util/Date;)Ljava/util/Date;"
        date-value
        date-formats
        0))))
(defjava "Lorg/apache/http/impl/cookie/DateUtils;" "parseDate"
  "(Ljava/lang/String;[Ljava/lang/String;Ljava/util/Date;)Ljava/util/Date;"
  :ret :jobject
  :args ((date-value :jstring) (date-formats :jarray) (start-date :jobject))
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz date-value)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "dateValue is null"))
          %new-1)))
    (let
      ((v date-value))
      (when
        (and
          (and
            (dex-if-gt (dex-invoke-virtual v "Ljava/lang/String;" "length" "()I") 1)
            (dex-if-nez
              (dex-invoke-virtual v "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                (dex-const-string "'"))))
          (dex-if-nez
            (dex-invoke-virtual v "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "'"))))
        (setq v
          (dex-invoke-virtual v "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 1
            (dex-sub-int (dex-invoke-virtual v "Ljava/lang/String;" "length" "()I") 1))))
      (let
        ((%array-5 (if (dex-if-nez date-formats) date-formats (dex-sget-object "Lorg/apache/http/impl/cookie/DateUtils;" "DEFAULT_PATTERNS" "[Ljava/lang/String;")))
          (%i-6 0)
          (pattern 0))
        (block break-2
          (loop
            (unless (dex-if-lt %i-6 (dex-array-length %array-5)) (return-from break-2))
            (setq pattern (dex-aget-object %array-5 %i-6))
            (block continue-3
              (let
                ((format (let ((%new-4 (dex-new-instance "Ljava/text/SimpleDateFormat;"))) (dex-invoke-direct %new-4 "Ljava/text/SimpleDateFormat;" "<init>" "(Ljava/lang/String;Ljava/util/Locale;)V" pattern (dex-sget-object "Ljava/util/Locale;" "US" "Ljava/util/Locale;")) %new-4)))
                (dex-invoke-virtual format "Ljava/text/SimpleDateFormat;" "setTimeZone"
                  "(Ljava/util/TimeZone;)V"
                  (dex-sget-object "Lorg/apache/http/impl/cookie/DateUtils;" "GMT" "Ljava/util/TimeZone;"))
                (dex-try
                  (return-from method
                    (dex-invoke-virtual format "Ljava/text/SimpleDateFormat;" "parse"
                      "(Ljava/lang/String;)Ljava/util/Date;"
                      v))
                  (:catch ("Ljava/text/ParseException;") e))))
            (setq %i-6 (dex-add-int %i-6 1)))))
      (dex-throw
        (let
          ((%new-8 (dex-new-instance "Lorg/apache/http/impl/cookie/DateParseException;")))
          (dex-invoke-direct %new-8 "Lorg/apache/http/impl/cookie/DateParseException;" "<init>"
            "(Ljava/lang/String;)V"
            (let
              ((%builder-7 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-7 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-7 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Unable to parse the date "))
              (dex-invoke-virtual %builder-7 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                date-value)
              (dex-invoke-virtual %builder-7 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-8)))))
(defjava "Lorg/apache/http/impl/cookie/DateUtils;" "formatDate" "(Ljava/util/Date;)Ljava/lang/String;" :ret
  :jstring :args
  ((date :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Lorg/apache/http/impl/cookie/DateUtils;" "formatDate"
        "(Ljava/util/Date;Ljava/lang/String;)Ljava/lang/String;"
        date
        (dex-sget-object "Lorg/apache/http/impl/cookie/DateUtils;" "PATTERN_RFC1123" "Ljava/lang/String;")))))
(defjava "Lorg/apache/http/impl/cookie/DateUtils;" "formatDate"
  "(Ljava/util/Date;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((date :jobject) (pattern :jstring))
  :access (:public :static)
  (block method
    (let
      ((format (let ((%new-1 (dex-new-instance "Ljava/text/SimpleDateFormat;"))) (dex-invoke-direct %new-1 "Ljava/text/SimpleDateFormat;" "<init>" "(Ljava/lang/String;Ljava/util/Locale;)V" pattern (dex-sget-object "Ljava/util/Locale;" "US" "Ljava/util/Locale;")) %new-1)))
      (dex-invoke-virtual format "Ljava/text/SimpleDateFormat;" "setTimeZone" "(Ljava/util/TimeZone;)V"
        (dex-sget-object "Lorg/apache/http/impl/cookie/DateUtils;" "GMT" "Ljava/util/TimeZone;"))
      (return-from method
        (dex-invoke-virtual format "Ljava/text/SimpleDateFormat;" "format"
          "(Ljava/util/Date;)Ljava/lang/String;"
          date)))))
(defjava "Lorg/apache/http/impl/cookie/DateUtils;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Lorg/apache/http/impl/cookie/DateUtils;" "GMT" "Ljava/util/TimeZone;"
      (dex-invoke-static "Ljava/util/TimeZone;" "getTimeZone" "(Ljava/lang/String;)Ljava/util/TimeZone;"
        (dex-const-string "GMT")))
    (dex-sput-object "Lorg/apache/http/impl/cookie/DateUtils;" "DEFAULT_PATTERNS" "[Ljava/lang/String;"
      (let
        ((%array-1 (dex-new-array "[Ljava/lang/String;" 3)))
        (dex-aput-object %array-1 0
          (dex-sget-object "Lorg/apache/http/impl/cookie/DateUtils;" "PATTERN_RFC1036" "Ljava/lang/String;"))
        (dex-aput-object %array-1 1
          (dex-sget-object "Lorg/apache/http/impl/cookie/DateUtils;" "PATTERN_RFC1123" "Ljava/lang/String;"))
        (dex-aput-object %array-1 2
          (dex-sget-object "Lorg/apache/http/impl/cookie/DateUtils;" "PATTERN_ASCTIME" "Ljava/lang/String;"))
        %array-1))))
(defjava-class "Lorg/apache/http/message/AbstractHttpMessage;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/HttpMessage;")
  :access (:public :abstract)
  :source "org/apache/http/message/AbstractHttpMessage.java")
(defjava-field "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup" "Ljava/util/ArrayList;" :type
  :jobject :access
  (:protected :final))
(defjava-field "Lorg/apache/http/message/AbstractHttpMessage;" "params" "Lorg/apache/http/params/HttpParams;"
  :type :jobject
  :access (:protected))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "<init>" "(Lorg/apache/http/params/HttpParams;)V" :ret
  :void :args
  ((params :jobject))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Lorg/apache/http/message/AbstractHttpMessage;" "params"
      "Lorg/apache/http/params/HttpParams;"
      params)))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "<init>" "()V" :ret :void :args
  ()
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/message/AbstractHttpMessage;" "<init>"
      "(Lorg/apache/http/params/HttpParams;)V"
      0)))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "containsHeader" "(Ljava/lang/String;)Z" :ret
  :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-invoke-virtual this "Lorg/apache/http/message/AbstractHttpMessage;" "getFirstHeader"
            "(Ljava/lang/String;)Lorg/apache/http/Header;"
            name))))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "getHeaders"
  "(Ljava/lang/String;)[Lorg/apache/http/Header;"
  :ret :jarray
  :args ((name :jstring))
  :access (:public)
  (block method
    (let
      ((out (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (let
        ((%iterator-4 (dex-invoke-virtual (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
          (h 0))
        (block break-2
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-2))
            (setq h (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-3
              (when
                (dex-if-nez
                  (dex-invoke-virtual
                    (dex-invoke-interface h "Lorg/apache/http/Header;" "getName" "()Ljava/lang/String;")
                    "Ljava/lang/String;"
                    "equalsIgnoreCase"
                    "(Ljava/lang/String;)Z"
                    name))
                (dex-invoke-virtual out "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" h))))))
      (return-from method
        (dex-check-cast "[Lorg/apache/http/Header;"
          (dex-invoke-virtual out "Ljava/util/ArrayList;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;"
            (dex-new-array "[Lorg/apache/http/Header;" 0)))))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "getFirstHeader"
  "(Ljava/lang/String;)Lorg/apache/http/Header;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (h 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq h (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-invoke-interface h "Lorg/apache/http/Header;" "getName" "()Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equalsIgnoreCase"
                  "(Ljava/lang/String;)Z"
                  name))
              (return-from method h))))))
    (return-from method 0)))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "getLastHeader"
  "(Ljava/lang/String;)Lorg/apache/http/Header;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method
    (let*
      ((i (dex-sub-int (dex-invoke-virtual (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I") 1)))
      (block break-1
        (loop
          (unless (dex-if-gez i) (return-from break-1))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-invoke-interface
                    (dex-check-cast "Lorg/apache/http/Header;"
                      (dex-invoke-virtual
                        (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
                          "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "get"
                        "(I)Ljava/lang/Object;"
                        i))
                    "Lorg/apache/http/Header;"
                    "getName"
                    "()Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equalsIgnoreCase"
                  "(Ljava/lang/String;)Z"
                  name))
              (return-from method
                (dex-check-cast "Lorg/apache/http/Header;"
                  (dex-invoke-virtual
                    (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
                      "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "get"
                    "(I)Ljava/lang/Object;"
                    i)))))
          (setq i (dex-sub-int i 1)))))
    (return-from method 0)))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "getAllHeaders" "()[Lorg/apache/http/Header;" :ret
  :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[Lorg/apache/http/Header;"
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
            "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "toArray"
          "([Ljava/lang/Object;)[Ljava/lang/Object;"
          (dex-new-array "[Lorg/apache/http/Header;" 0))))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "addHeader" "(Lorg/apache/http/Header;)V" :ret :void
  :args ((header :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez header)
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        header))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "addHeader" "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((name :jstring) (value :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Lorg/apache/http/message/AbstractHttpMessage;" "addHeader"
      "(Lorg/apache/http/Header;)V"
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/message/BasicHeader;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/message/BasicHeader;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;)V"
          name
          value)
        %new-1))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "setHeader" "(Lorg/apache/http/Header;)V" :ret :void
  :args ((header :jobject))
  :access (:public)
  (block method
    (when (dex-if-eqz header) (return-from method))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i
              (dex-invoke-virtual
                (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
                  "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "size"
                "()I"))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-invoke-interface
                    (dex-check-cast "Lorg/apache/http/Header;"
                      (dex-invoke-virtual
                        (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
                          "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "get"
                        "(I)Ljava/lang/Object;"
                        i))
                    "Lorg/apache/http/Header;"
                    "getName"
                    "()Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equalsIgnoreCase"
                  "(Ljava/lang/String;)Z"
                  (dex-invoke-interface header "Lorg/apache/http/Header;" "getName" "()Ljava/lang/String;")))
              (progn
                (dex-check-cast "Lorg/apache/http/Header;"
                  (dex-invoke-virtual
                    (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
                      "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "set"
                    "(ILjava/lang/Object;)Ljava/lang/Object;"
                    i
                    header))
                (return-from method))))
          (setq i (dex-add-int i 1)))))
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
        "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      header)))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "setHeader" "(Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((name :jstring) (value :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Lorg/apache/http/message/AbstractHttpMessage;" "setHeader"
      "(Lorg/apache/http/Header;)V"
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/message/BasicHeader;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/message/BasicHeader;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;)V"
          name
          value)
        %new-1))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "setHeaders" "([Lorg/apache/http/Header;)V" :ret :void
  :args ((headers :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
        "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")
    (when
      (dex-if-nez headers)
      (let
        ((%array-3 headers) (%i-4 0) (h 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
            (setq h (dex-aget-object %array-3 %i-4))
            (block continue-2
              (dex-invoke-virtual
                (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
                  "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "add"
                "(Ljava/lang/Object;)Z"
                h))
            (setq %i-4 (dex-add-int %i-4 1))))))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "removeHeader" "(Lorg/apache/http/Header;)V" :ret
  :void :args
  ((header :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
        "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      header)))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "removeHeaders" "(Ljava/lang/String;)V" :ret :void
  :args ((name :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "headergroup"
        "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "removeIf"
      "(Ljava/util/function/Predicate;)Z"
      (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
        (:invoke-static "Lorg/apache/http/message/AbstractHttpMessage;" "lambda$removeHeaders$0"
          "(Ljava/lang/String;Lorg/apache/http/Header;)Z")
        name))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "headerIterator" "()Lorg/apache/http/HeaderIterator;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Lorg/apache/http/message/AbstractHttpMessage;" "iterator"
        "([Lorg/apache/http/Header;)Lorg/apache/http/HeaderIterator;"
        (dex-invoke-virtual this "Lorg/apache/http/message/AbstractHttpMessage;" "getAllHeaders"
          "()[Lorg/apache/http/Header;")))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "headerIterator"
  "(Ljava/lang/String;)Lorg/apache/http/HeaderIterator;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Lorg/apache/http/message/AbstractHttpMessage;" "iterator"
        "([Lorg/apache/http/Header;)Lorg/apache/http/HeaderIterator;"
        (dex-invoke-virtual this "Lorg/apache/http/message/AbstractHttpMessage;" "getHeaders"
          "(Ljava/lang/String;)[Lorg/apache/http/Header;"
          name)))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "iterator"
  "([Lorg/apache/http/Header;)Lorg/apache/http/HeaderIterator;"
  :ret :jobject
  :args ((headers :jarray))
  :access (:private :static)
  (block method
    (let
      ((it (dex-invoke-interface (dex-invoke-static "Ljava/util/Arrays;" "asList" "([Ljava/lang/Object;)Ljava/util/List;" headers) "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;")))
      (return-from method
        (let
          ((%new-1 (dex-new-instance "Lorg/apache/http/message/AbstractHttpMessage$1;")))
          (dex-invoke-direct %new-1 "Lorg/apache/http/message/AbstractHttpMessage$1;" "<init>"
            "(Ljava/util/Iterator;)V"
            it)
          %new-1)))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "getParams" "()Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "params"
          "Lorg/apache/http/params/HttpParams;"))
      (dex-iput-object this "Lorg/apache/http/message/AbstractHttpMessage;" "params"
        "Lorg/apache/http/params/HttpParams;"
        (let
          ((%new-1 (dex-new-instance "Lorg/apache/http/params/BasicHttpParams;")))
          (dex-invoke-direct %new-1 "Lorg/apache/http/params/BasicHttpParams;" "<init>" "()V")
          %new-1)))
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage;" "params"
        "Lorg/apache/http/params/HttpParams;"))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "setParams" "(Lorg/apache/http/params/HttpParams;)V"
  :ret :void
  :args ((params :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz params)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "HTTP parameters may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/message/AbstractHttpMessage;" "params"
      "Lorg/apache/http/params/HttpParams;"
      params)))
(defjava "Lorg/apache/http/message/AbstractHttpMessage;" "lambda$removeHeaders$0"
  "(Ljava/lang/String;Lorg/apache/http/Header;)Z"
  :ret :jboolean
  :args ((name :jstring) (h :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-interface h "Lorg/apache/http/Header;" "getName" "()Ljava/lang/String;")
        "Ljava/lang/String;"
        "equalsIgnoreCase"
        "(Ljava/lang/String;)Z"
        name))))
(defjava-class "Lorg/apache/http/message/AbstractHttpMessage$1;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/HeaderIterator;")
  :source "org/apache/http/message/AbstractHttpMessage.java")
(defjava-field "Lorg/apache/http/message/AbstractHttpMessage$1;" "val$it" "Ljava/util/Iterator;" :type :jobject
  :access (:final :synthetic))
(defjava "Lorg/apache/http/message/AbstractHttpMessage$1;" "<init>" "(Ljava/util/Iterator;)V" :ret :void :args
  ((it :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Lorg/apache/http/message/AbstractHttpMessage$1;" "val$it" "Ljava/util/Iterator;" it)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/message/AbstractHttpMessage$1;" "hasNext" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage$1;" "val$it" "Ljava/util/Iterator;")
        "Ljava/util/Iterator;"
        "hasNext"
        "()Z"))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage$1;" "nextHeader" "()Lorg/apache/http/Header;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Lorg/apache/http/Header;"
        (dex-invoke-interface
          (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage$1;" "val$it"
            "Ljava/util/Iterator;")
          "Ljava/util/Iterator;"
          "next"
          "()Ljava/lang/Object;")))))
(defjava "Lorg/apache/http/message/AbstractHttpMessage$1;" "next" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Lorg/apache/http/Header;"
        (dex-invoke-interface
          (dex-iget-object this "Lorg/apache/http/message/AbstractHttpMessage$1;" "val$it"
            "Ljava/util/Iterator;")
          "Ljava/util/Iterator;"
          "next"
          "()Ljava/lang/Object;")))))
(defjava-class "Lorg/apache/http/message/BasicHeader;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/Header;" "Ljava/lang/Cloneable;")
  :access (:public)
  :source "org/apache/http/message/BasicHeader.java")
(defjava-field "Lorg/apache/http/message/BasicHeader;" "name" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Lorg/apache/http/message/BasicHeader;" "value" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Lorg/apache/http/message/BasicHeader;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void
  :args ((name :jstring) (value :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Name may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/message/BasicHeader;" "name" "Ljava/lang/String;" name)
    (dex-iput-object this "Lorg/apache/http/message/BasicHeader;" "value" "Ljava/lang/String;" value)))
(defjava "Lorg/apache/http/message/BasicHeader;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicHeader;" "name" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/message/BasicHeader;" "getValue" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicHeader;" "value" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/message/BasicHeader;" "getElements" "()[Lorg/apache/http/HeaderElement;" :ret
  :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Lorg/apache/http/message/BasicHeaderElement;" "parse"
        "(Ljava/lang/String;)[Lorg/apache/http/HeaderElement;"
        (dex-iget-object this "Lorg/apache/http/message/BasicHeader;" "value" "Ljava/lang/String;")))))
(defjava "Lorg/apache/http/message/BasicHeader;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Lorg/apache/http/message/BasicHeader;" "name" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ": "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez
              (dex-iget-object this "Lorg/apache/http/message/BasicHeader;" "value" "Ljava/lang/String;"))
            (dex-iget-object this "Lorg/apache/http/message/BasicHeader;" "value" "Ljava/lang/String;")
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Lorg/apache/http/message/BasicHeader;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))))
(defjava-class "Lorg/apache/http/message/BasicHeaderElement;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/HeaderElement;" "Ljava/lang/Cloneable;")
  :access (:public)
  :source "org/apache/http/message/BasicHeaderElement.java")
(defjava-field "Lorg/apache/http/message/BasicHeaderElement;" "name" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Lorg/apache/http/message/BasicHeaderElement;" "value" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Lorg/apache/http/message/BasicHeaderElement;" "parameters" "[Lorg/apache/http/NameValuePair;"
  :type :jarray
  :access (:private :final))
(defjava "Lorg/apache/http/message/BasicHeaderElement;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;[Lorg/apache/http/NameValuePair;)V"
  :ret :void
  :args ((name :jstring) (value :jstring) (parameters :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Name may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/message/BasicHeaderElement;" "name" "Ljava/lang/String;" name)
    (dex-iput-object this "Lorg/apache/http/message/BasicHeaderElement;" "value" "Ljava/lang/String;" value)
    (dex-iput-object this "Lorg/apache/http/message/BasicHeaderElement;" "parameters"
      "[Lorg/apache/http/NameValuePair;"
      (if (dex-if-nez parameters) parameters (dex-new-array "[Lorg/apache/http/NameValuePair;" 0)))))
(defjava "Lorg/apache/http/message/BasicHeaderElement;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" :ret
  :void :args
  ((name :jstring) (value :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/message/BasicHeaderElement;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;[Lorg/apache/http/NameValuePair;)V"
      name
      value
      0)))
(defjava "Lorg/apache/http/message/BasicHeaderElement;" "parse"
  "(Ljava/lang/String;)[Lorg/apache/http/HeaderElement;"
  :ret :jarray
  :args ((value :jstring))
  :access (:static)
  (block method
    (when (dex-if-eqz value) (return-from method (dex-new-array "[Lorg/apache/http/HeaderElement;" 0)))
    (let
      ((out (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (let
        ((%array-9 (dex-invoke-virtual value "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string ",")))
          (%i-10 0)
          (element 0))
        (block break-2
          (loop
            (unless (dex-if-lt %i-10 (dex-array-length %array-9)) (return-from break-2))
            (setq element (dex-aget-object %array-9 %i-10))
            (block continue-3
              (let
                ((parts (dex-invoke-virtual element "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string ";"))))
                (let
                  ((head (dex-invoke-static "Lorg/apache/http/message/BasicHeaderElement;" "pair" "(Ljava/lang/String;)Lorg/apache/http/NameValuePair;" (dex-aget-object parts 0))))
                  (when (dex-if-eqz head) (return-from continue-3))
                  (let
                    ((params (let ((%new-4 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "()V") %new-4)))
                    (let*
                      ((i 1))
                      (block break-5
                        (loop
                          (unless (dex-if-lt i (dex-array-length parts)) (return-from break-5))
                          (block continue-6
                            (let
                              ((p (dex-invoke-static "Lorg/apache/http/message/BasicHeaderElement;" "pair" "(Ljava/lang/String;)Lorg/apache/http/NameValuePair;" (dex-aget-object parts i))))
                              (when
                                (dex-if-nez p)
                                (dex-invoke-virtual params "Ljava/util/ArrayList;" "add"
                                  "(Ljava/lang/Object;)Z"
                                  p))))
                          (setq i (dex-add-int i 1)))))
                    (dex-invoke-virtual out "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
                      (let
                        ((%new-8 (dex-new-instance "Lorg/apache/http/message/BasicHeaderElement;")))
                        (dex-invoke-direct %new-8 "Lorg/apache/http/message/BasicHeaderElement;" "<init>"
                          "(Ljava/lang/String;Ljava/lang/String;[Lorg/apache/http/NameValuePair;)V"
                          (dex-invoke-interface head "Lorg/apache/http/NameValuePair;" "getName"
                            "()Ljava/lang/String;")
                          (dex-invoke-interface head "Lorg/apache/http/NameValuePair;" "getValue"
                            "()Ljava/lang/String;")
                          (dex-check-cast "[Lorg/apache/http/NameValuePair;"
                            (dex-invoke-virtual params "Ljava/util/ArrayList;" "toArray"
                              "([Ljava/lang/Object;)[Ljava/lang/Object;"
                              (dex-new-array "[Lorg/apache/http/NameValuePair;" 0))))
                        %new-8))))))
            (setq %i-10 (dex-add-int %i-10 1)))))
      (return-from method
        (dex-check-cast "[Lorg/apache/http/HeaderElement;"
          (dex-invoke-virtual out "Ljava/util/ArrayList;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;"
            (dex-new-array "[Lorg/apache/http/HeaderElement;" 0)))))))
(defjava "Lorg/apache/http/message/BasicHeaderElement;" "pair"
  "(Ljava/lang/String;)Lorg/apache/http/NameValuePair;"
  :ret :jobject
  :args ((text :jstring))
  :access (:private :static)
  (block method
    (let
      ((t% (dex-invoke-virtual text "Ljava/lang/String;" "trim" "()Ljava/lang/String;")))
      (when (dex-if-nez (dex-invoke-virtual t% "Ljava/lang/String;" "isEmpty" "()Z")) (return-from method 0))
      (let
        ((eq (dex-invoke-virtual t% "Ljava/lang/String;" "indexOf" "(I)I" 61)))
        (when
          (dex-if-ltz eq)
          (return-from method
            (let
              ((%new-1 (dex-new-instance "Lorg/apache/http/message/BasicNameValuePair;")))
              (dex-invoke-direct %new-1 "Lorg/apache/http/message/BasicNameValuePair;" "<init>"
                "(Ljava/lang/String;Ljava/lang/String;)V"
                t%
                0)
              %new-1)))
        (let
          ((v (dex-invoke-virtual (dex-invoke-virtual t% "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" (dex-add-int eq 1)) "Ljava/lang/String;" "trim" "()Ljava/lang/String;")))
          (when
            (and
              (and
                (dex-if-ge (dex-invoke-virtual v "Ljava/lang/String;" "length" "()I") 2)
                (dex-if-nez
                  (dex-invoke-virtual v "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                    (dex-const-string "\""))))
              (dex-if-nez
                (dex-invoke-virtual v "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z"
                  (dex-const-string "\""))))
            (setq v
              (dex-invoke-virtual v "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 1
                (dex-sub-int (dex-invoke-virtual v "Ljava/lang/String;" "length" "()I") 1))))
          (return-from method
            (let
              ((%new-2 (dex-new-instance "Lorg/apache/http/message/BasicNameValuePair;")))
              (dex-invoke-direct %new-2 "Lorg/apache/http/message/BasicNameValuePair;" "<init>"
                "(Ljava/lang/String;Ljava/lang/String;)V"
                (dex-invoke-virtual
                  (dex-invoke-virtual t% "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 eq)
                  "Ljava/lang/String;"
                  "trim"
                  "()Ljava/lang/String;")
                v)
              %new-2)))))))
(defjava "Lorg/apache/http/message/BasicHeaderElement;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicHeaderElement;" "name" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/message/BasicHeaderElement;" "getValue" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicHeaderElement;" "value" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/message/BasicHeaderElement;" "getParameters" "()[Lorg/apache/http/NameValuePair;"
  :ret :jarray
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[Lorg/apache/http/NameValuePair;"
        (dex-invoke-virtual
          (dex-iget-object this "Lorg/apache/http/message/BasicHeaderElement;" "parameters"
            "[Lorg/apache/http/NameValuePair;")
          "[Lorg/apache/http/NameValuePair;"
          "clone"
          "()Ljava/lang/Object;")))))
(defjava "Lorg/apache/http/message/BasicHeaderElement;" "getParameterCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-array-length
        (dex-iget-object this "Lorg/apache/http/message/BasicHeaderElement;" "parameters"
          "[Lorg/apache/http/NameValuePair;")))))
(defjava "Lorg/apache/http/message/BasicHeaderElement;" "getParameter" "(I)Lorg/apache/http/NameValuePair;"
  :ret :jobject
  :args ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget-object
        (dex-iget-object this "Lorg/apache/http/message/BasicHeaderElement;" "parameters"
          "[Lorg/apache/http/NameValuePair;")
        index))))
(defjava "Lorg/apache/http/message/BasicHeaderElement;" "getParameterByName"
  "(Ljava/lang/String;)Lorg/apache/http/NameValuePair;"
  :ret :jobject
  :args ((n :jstring))
  :access (:public)
  (block method
    (let
      ((%array-3 (dex-iget-object this "Lorg/apache/http/message/BasicHeaderElement;" "parameters" "[Lorg/apache/http/NameValuePair;"))
        (%i-4 0)
        (p 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq p (dex-aget-object %array-3 %i-4))
          (block continue-2
            (when
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-invoke-interface p "Lorg/apache/http/NameValuePair;" "getName" "()Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equalsIgnoreCase"
                  "(Ljava/lang/String;)Z"
                  n))
              (return-from method p)))
          (setq %i-4 (dex-add-int %i-4 1)))))
    (return-from method 0)))
(defjava "Lorg/apache/http/message/BasicHeaderElement;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))))
(defjava-class "Lorg/apache/http/message/BasicHttpResponse;" :super
  "Lorg/apache/http/message/AbstractHttpMessage;"
  :interfaces ("Lorg/apache/http/HttpResponse;")
  :access (:public)
  :source "org/apache/http/message/BasicHttpResponse.java")
(defjava-field "Lorg/apache/http/message/BasicHttpResponse;" "statusline" "Lorg/apache/http/StatusLine;" :type
  :jobject :access
  (:private))
(defjava-field "Lorg/apache/http/message/BasicHttpResponse;" "entity" "Lorg/apache/http/HttpEntity;" :type
  :jobject :access
  (:private))
(defjava-field "Lorg/apache/http/message/BasicHttpResponse;" "locale" "Ljava/util/Locale;" :type :jobject
  :access (:private))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "<init>" "(Lorg/apache/http/StatusLine;)V" :ret :void
  :args ((statusline :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/message/AbstractHttpMessage;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/message/BasicHttpResponse;" "locale" "Ljava/util/Locale;"
      (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;"))
    (when
      (dex-if-eqz statusline)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Status line may not be null."))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/message/BasicHttpResponse;" "statusline"
      "Lorg/apache/http/StatusLine;"
      statusline)))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "<init>"
  "(Lorg/apache/http/ProtocolVersion;ILjava/lang/String;)V"
  :ret :void
  :args ((ver :jobject) (code :jint) (reason :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/message/BasicHttpResponse;" "<init>"
      "(Lorg/apache/http/StatusLine;)V"
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/message/BasicStatusLine;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/message/BasicStatusLine;" "<init>"
          "(Lorg/apache/http/ProtocolVersion;ILjava/lang/String;)V"
          ver
          code
          reason)
        %new-1))))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "getProtocolVersion"
  "()Lorg/apache/http/ProtocolVersion;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Lorg/apache/http/message/BasicHttpResponse;" "statusline"
          "Lorg/apache/http/StatusLine;")
        "Lorg/apache/http/StatusLine;"
        "getProtocolVersion"
        "()Lorg/apache/http/ProtocolVersion;"))))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "getStatusLine" "()Lorg/apache/http/StatusLine;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicHttpResponse;" "statusline"
        "Lorg/apache/http/StatusLine;"))))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "setStatusLine" "(Lorg/apache/http/StatusLine;)V" :ret
  :void :args
  ((statusline :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz statusline)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Status line may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/message/BasicHttpResponse;" "statusline"
      "Lorg/apache/http/StatusLine;"
      statusline)))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "setStatusLine" "(Lorg/apache/http/ProtocolVersion;I)V"
  :ret :void
  :args ((ver :jobject) (code :jint))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/message/BasicHttpResponse;" "statusline"
      "Lorg/apache/http/StatusLine;"
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/message/BasicStatusLine;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/message/BasicStatusLine;" "<init>"
          "(Lorg/apache/http/ProtocolVersion;ILjava/lang/String;)V"
          ver
          code
          0)
        %new-1))))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "setStatusLine"
  "(Lorg/apache/http/ProtocolVersion;ILjava/lang/String;)V"
  :ret :void
  :args ((ver :jobject) (code :jint) (reason :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/message/BasicHttpResponse;" "statusline"
      "Lorg/apache/http/StatusLine;"
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/message/BasicStatusLine;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/message/BasicStatusLine;" "<init>"
          "(Lorg/apache/http/ProtocolVersion;ILjava/lang/String;)V"
          ver
          code
          reason)
        %new-1))))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "setStatusCode" "(I)V" :ret :void :args
  ((code :jint))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/message/BasicHttpResponse;" "statusline"
      "Lorg/apache/http/StatusLine;"
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/message/BasicStatusLine;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/message/BasicStatusLine;" "<init>"
          "(Lorg/apache/http/ProtocolVersion;ILjava/lang/String;)V"
          (dex-invoke-interface
            (dex-iget-object this "Lorg/apache/http/message/BasicHttpResponse;" "statusline"
              "Lorg/apache/http/StatusLine;")
            "Lorg/apache/http/StatusLine;"
            "getProtocolVersion"
            "()Lorg/apache/http/ProtocolVersion;")
          code
          0)
        %new-1))))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "setReasonPhrase" "(Ljava/lang/String;)V" :ret :void
  :args ((reason :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/message/BasicHttpResponse;" "statusline"
      "Lorg/apache/http/StatusLine;"
      (let
        ((%new-1 (dex-new-instance "Lorg/apache/http/message/BasicStatusLine;")))
        (dex-invoke-direct %new-1 "Lorg/apache/http/message/BasicStatusLine;" "<init>"
          "(Lorg/apache/http/ProtocolVersion;ILjava/lang/String;)V"
          (dex-invoke-interface
            (dex-iget-object this "Lorg/apache/http/message/BasicHttpResponse;" "statusline"
              "Lorg/apache/http/StatusLine;")
            "Lorg/apache/http/StatusLine;"
            "getProtocolVersion"
            "()Lorg/apache/http/ProtocolVersion;")
          (dex-invoke-interface
            (dex-iget-object this "Lorg/apache/http/message/BasicHttpResponse;" "statusline"
              "Lorg/apache/http/StatusLine;")
            "Lorg/apache/http/StatusLine;"
            "getStatusCode"
            "()I")
          reason)
        %new-1))))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "getEntity" "()Lorg/apache/http/HttpEntity;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicHttpResponse;" "entity"
        "Lorg/apache/http/HttpEntity;"))))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "setEntity" "(Lorg/apache/http/HttpEntity;)V" :ret :void
  :args ((entity :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/message/BasicHttpResponse;" "entity" "Lorg/apache/http/HttpEntity;"
      entity)))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "getLocale" "()Ljava/util/Locale;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicHttpResponse;" "locale" "Ljava/util/Locale;"))))
(defjava "Lorg/apache/http/message/BasicHttpResponse;" "setLocale" "(Ljava/util/Locale;)V" :ret :void :args
  ((loc :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Lorg/apache/http/message/BasicHttpResponse;" "locale" "Ljava/util/Locale;" loc)))
(defjava-class "Lorg/apache/http/message/BasicNameValuePair;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/NameValuePair;" "Ljava/lang/Cloneable;")
  :access (:public)
  :source "org/apache/http/message/BasicNameValuePair.java")
(defjava-field "Lorg/apache/http/message/BasicNameValuePair;" "name" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Lorg/apache/http/message/BasicNameValuePair;" "value" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava "Lorg/apache/http/message/BasicNameValuePair;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" :ret
  :void :args
  ((name :jstring) (value :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz name)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Name may not be null"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/message/BasicNameValuePair;" "name" "Ljava/lang/String;" name)
    (dex-iput-object this "Lorg/apache/http/message/BasicNameValuePair;" "value" "Ljava/lang/String;" value)))
(defjava "Lorg/apache/http/message/BasicNameValuePair;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicNameValuePair;" "name" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/message/BasicNameValuePair;" "getValue" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicNameValuePair;" "value" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/message/BasicNameValuePair;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-eqz
          (dex-iget-object this "Lorg/apache/http/message/BasicNameValuePair;" "value" "Ljava/lang/String;"))
        (dex-iget-object this "Lorg/apache/http/message/BasicNameValuePair;" "name" "Ljava/lang/String;")
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-iget-object this "Lorg/apache/http/message/BasicNameValuePair;" "name" "Ljava/lang/String;"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "="))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-iget-object this "Lorg/apache/http/message/BasicNameValuePair;" "value" "Ljava/lang/String;"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava "Lorg/apache/http/message/BasicNameValuePair;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                  (dex-if-nez (dex-instance-of %object-1 "Lorg/apache/http/message/BasicNameValuePair;"))
                  (progn (setq p (dex-check-cast "Lorg/apache/http/message/BasicNameValuePair;" %object-1)) t)))
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-iget-object this "Lorg/apache/http/message/BasicNameValuePair;" "name"
                    "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  (dex-iget-object p "Lorg/apache/http/message/BasicNameValuePair;" "name" "Ljava/lang/String;"))))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                (dex-iget-object this "Lorg/apache/http/message/BasicNameValuePair;" "value"
                  "Ljava/lang/String;")
                (dex-iget-object p "Lorg/apache/http/message/BasicNameValuePair;" "value" "Ljava/lang/String;")))))))))
(defjava "Lorg/apache/http/message/BasicNameValuePair;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-mul-int
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/apache/http/message/BasicNameValuePair;" "name" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "hashCode"
            "()I")
          31)
        (dex-invoke-static "Ljava/util/Objects;" "hashCode" "(Ljava/lang/Object;)I"
          (dex-iget-object this "Lorg/apache/http/message/BasicNameValuePair;" "value" "Ljava/lang/String;"))))))
(defjava "Lorg/apache/http/message/BasicNameValuePair;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))))
(defjava-class "Lorg/apache/http/message/BasicRequestLine;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/RequestLine;" "Ljava/lang/Cloneable;")
  :access (:public)
  :source "org/apache/http/message/BasicRequestLine.java")
(defjava-field "Lorg/apache/http/message/BasicRequestLine;" "protoversion" "Lorg/apache/http/ProtocolVersion;"
  :type :jobject
  :access (:private :final))
(defjava-field "Lorg/apache/http/message/BasicRequestLine;" "method" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava-field "Lorg/apache/http/message/BasicRequestLine;" "uri" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Lorg/apache/http/message/BasicRequestLine;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;Lorg/apache/http/ProtocolVersion;)V"
  :ret :void
  :args ((method :jstring) (uri :jstring) (version :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/message/BasicRequestLine;" "method" "Ljava/lang/String;" method)
    (dex-iput-object this "Lorg/apache/http/message/BasicRequestLine;" "uri" "Ljava/lang/String;" uri)
    (dex-iput-object this "Lorg/apache/http/message/BasicRequestLine;" "protoversion"
      "Lorg/apache/http/ProtocolVersion;"
      version)))
(defjava "Lorg/apache/http/message/BasicRequestLine;" "getMethod" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicRequestLine;" "method" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/message/BasicRequestLine;" "getProtocolVersion"
  "()Lorg/apache/http/ProtocolVersion;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicRequestLine;" "protoversion"
        "Lorg/apache/http/ProtocolVersion;"))))
(defjava "Lorg/apache/http/message/BasicRequestLine;" "getUri" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicRequestLine;" "uri" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/message/BasicRequestLine;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Lorg/apache/http/message/BasicRequestLine;" "method" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Lorg/apache/http/message/BasicRequestLine;" "uri" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Lorg/apache/http/message/BasicRequestLine;" "protoversion"
            "Lorg/apache/http/ProtocolVersion;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Lorg/apache/http/message/BasicRequestLine;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))))
(defjava-class "Lorg/apache/http/message/BasicStatusLine;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/StatusLine;" "Ljava/lang/Cloneable;")
  :access (:public)
  :source "org/apache/http/message/BasicStatusLine.java")
(defjava-field "Lorg/apache/http/message/BasicStatusLine;" "protoVersion" "Lorg/apache/http/ProtocolVersion;"
  :type :jobject
  :access (:private :final))
(defjava-field "Lorg/apache/http/message/BasicStatusLine;" "statusCode" "I" :type :jint :access
  (:private :final))
(defjava-field "Lorg/apache/http/message/BasicStatusLine;" "reasonPhrase" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava "Lorg/apache/http/message/BasicStatusLine;" "<init>"
  "(Lorg/apache/http/ProtocolVersion;ILjava/lang/String;)V"
  :ret :void
  :args ((version :jobject) (status-code :jint) (reason-phrase :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz version)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Protocol version may not be null."))
          %new-1)))
    (when
      (dex-if-ltz status-code)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Status code may not be negative."))
          %new-2)))
    (dex-iput-object this "Lorg/apache/http/message/BasicStatusLine;" "protoVersion"
      "Lorg/apache/http/ProtocolVersion;"
      version)
    (dex-iput this "Lorg/apache/http/message/BasicStatusLine;" "statusCode" "I" status-code)
    (dex-iput-object this "Lorg/apache/http/message/BasicStatusLine;" "reasonPhrase" "Ljava/lang/String;"
      reason-phrase)))
(defjava "Lorg/apache/http/message/BasicStatusLine;" "getStatusCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Lorg/apache/http/message/BasicStatusLine;" "statusCode" "I"))))
(defjava "Lorg/apache/http/message/BasicStatusLine;" "getProtocolVersion" "()Lorg/apache/http/ProtocolVersion;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicStatusLine;" "protoVersion"
        "Lorg/apache/http/ProtocolVersion;"))))
(defjava "Lorg/apache/http/message/BasicStatusLine;" "getReasonPhrase" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Lorg/apache/http/message/BasicStatusLine;" "reasonPhrase" "Ljava/lang/String;"))))
(defjava "Lorg/apache/http/message/BasicStatusLine;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Lorg/apache/http/message/BasicStatusLine;" "protoVersion"
            "Lorg/apache/http/ProtocolVersion;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Lorg/apache/http/message/BasicStatusLine;" "statusCode" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez
              (dex-iget-object this "Lorg/apache/http/message/BasicStatusLine;" "reasonPhrase"
                "Ljava/lang/String;"))
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " "))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Lorg/apache/http/message/BasicStatusLine;" "reasonPhrase"
                  "Ljava/lang/String;"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Lorg/apache/http/message/BasicStatusLine;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))))
(defjava-class "Lorg/apache/http/params/AbstractHttpParams;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/params/HttpParams;")
  :access (:public :abstract)
  :source "org/apache/http/params/AbstractHttpParams.java")
(defjava "Lorg/apache/http/params/AbstractHttpParams;" "<init>" "()V" :ret :void :args
  ()
  :access (:protected :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/params/AbstractHttpParams;" "getLongParameter" "(Ljava/lang/String;J)J" :ret :jlong
  :args ((name :jstring) (d :jlong))
  :access (:public)
  (let
    ((n 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-virtual this "Lorg/apache/http/params/AbstractHttpParams;" "getParameter" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
              (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
          (dex-invoke-virtual n "Ljava/lang/Number;" "longValue" "()J")
          d)))))
(defjava "Lorg/apache/http/params/AbstractHttpParams;" "setLongParameter"
  "(Ljava/lang/String;J)Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ((name :jstring) (value :jlong))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/apache/http/params/AbstractHttpParams;" "setParameter"
        "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
        name
        (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" value)))))
(defjava "Lorg/apache/http/params/AbstractHttpParams;" "getIntParameter" "(Ljava/lang/String;I)I" :ret :jint
  :args ((name :jstring) (d :jint))
  :access (:public)
  (let
    ((n 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-virtual this "Lorg/apache/http/params/AbstractHttpParams;" "getParameter" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
              (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
          (dex-invoke-virtual n "Ljava/lang/Number;" "intValue" "()I")
          d)))))
(defjava "Lorg/apache/http/params/AbstractHttpParams;" "setIntParameter"
  "(Ljava/lang/String;I)Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ((name :jstring) (value :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/apache/http/params/AbstractHttpParams;" "setParameter"
        "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
        name
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" value)))))
(defjava "Lorg/apache/http/params/AbstractHttpParams;" "getDoubleParameter" "(Ljava/lang/String;D)D" :ret
  :jdouble :args
  ((name :jstring) (d :jdouble))
  :access (:public)
  (let
    ((n 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-virtual this "Lorg/apache/http/params/AbstractHttpParams;" "getParameter" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
              (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
          (dex-invoke-virtual n "Ljava/lang/Number;" "doubleValue" "()D")
          d)))))
(defjava "Lorg/apache/http/params/AbstractHttpParams;" "setDoubleParameter"
  "(Ljava/lang/String;D)Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ((name :jstring) (value :jdouble))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/apache/http/params/AbstractHttpParams;" "setParameter"
        "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
        name
        (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" value)))))
(defjava "Lorg/apache/http/params/AbstractHttpParams;" "getBooleanParameter" "(Ljava/lang/String;Z)Z" :ret
  :jboolean :args
  ((name :jstring) (d :jboolean))
  :access (:public)
  (let
    ((b 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-virtual this "Lorg/apache/http/params/AbstractHttpParams;" "getParameter" "(Ljava/lang/String;)Ljava/lang/Object;" name)))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Boolean;"))
              (progn (setq b (dex-check-cast "Ljava/lang/Boolean;" %object-1)) t)))
          (dex-invoke-virtual b "Ljava/lang/Boolean;" "booleanValue" "()Z")
          d)))))
(defjava "Lorg/apache/http/params/AbstractHttpParams;" "setBooleanParameter"
  "(Ljava/lang/String;Z)Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ((name :jstring) (value :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/apache/http/params/AbstractHttpParams;" "setParameter"
        "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
        name
        (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" value)))))
(defjava "Lorg/apache/http/params/AbstractHttpParams;" "isParameterTrue" "(Ljava/lang/String;)Z" :ret :jboolean
  :args ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/apache/http/params/AbstractHttpParams;" "getBooleanParameter"
        "(Ljava/lang/String;Z)Z"
        name
        0))))
(defjava "Lorg/apache/http/params/AbstractHttpParams;" "isParameterFalse" "(Ljava/lang/String;)Z" :ret
  :jboolean :args
  ((name :jstring))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (not
          (dex-if-nez
            (dex-invoke-virtual this "Lorg/apache/http/params/AbstractHttpParams;" "getBooleanParameter"
              "(Ljava/lang/String;Z)Z"
              name
              0)))))))
(defjava-class "Lorg/apache/http/params/BasicHttpParams;" :super "Lorg/apache/http/params/AbstractHttpParams;"
  :interfaces ("Ljava/io/Serializable;" "Ljava/lang/Cloneable;")
  :access (:public :final)
  :source "org/apache/http/params/BasicHttpParams.java")
(defjava-field "Lorg/apache/http/params/BasicHttpParams;" "parameters" "Ljava/util/HashMap;" :type :jobject
  :access (:private :final))
(defjava "Lorg/apache/http/params/BasicHttpParams;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/params/AbstractHttpParams;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/params/BasicHttpParams;" "parameters" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))))
(defjava "Lorg/apache/http/params/BasicHttpParams;" "getParameter" "(Ljava/lang/String;)Ljava/lang/Object;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/params/BasicHttpParams;" "parameters" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "get"
        "(Ljava/lang/Object;)Ljava/lang/Object;"
        name))))
(defjava "Lorg/apache/http/params/BasicHttpParams;" "setParameter"
  "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ((name :jstring) (value :jobject))
  :access (:public :synchronized)
  (block method
    (if
      (dex-if-nez value)
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/params/BasicHttpParams;" "parameters" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        name
        value)
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/params/BasicHttpParams;" "parameters" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "remove"
        "(Ljava/lang/Object;)Ljava/lang/Object;"
        name))
    (return-from method this)))
(defjava "Lorg/apache/http/params/BasicHttpParams;" "removeParameter" "(Ljava/lang/String;)Z" :ret :jboolean
  :args ((name :jstring))
  :access (:public :synchronized)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Lorg/apache/http/params/BasicHttpParams;" "parameters" "Ljava/util/HashMap;")
            "Ljava/util/HashMap;"
            "remove"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            name))))))
(defjava "Lorg/apache/http/params/BasicHttpParams;" "setParameters" "([Ljava/lang/String;Ljava/lang/Object;)V"
  :ret :void
  :args ((names :jarray) (value :jobject))
  :access (:public :synchronized)
  (block method
    (let
      ((%array-3 names) (%i-4 0) (n 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq n (dex-aget-object %array-3 %i-4))
          (block continue-2
            (dex-invoke-virtual this "Lorg/apache/http/params/BasicHttpParams;" "setParameter"
              "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
              n
              value))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Lorg/apache/http/params/BasicHttpParams;" "isParameterSet" "(Ljava/lang/String;)Z" :ret :jboolean
  :args ((name :jstring))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/params/BasicHttpParams;" "parameters" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "containsKey"
        "(Ljava/lang/Object;)Z"
        name))))
(defjava "Lorg/apache/http/params/BasicHttpParams;" "isParameterSetLocally" "(Ljava/lang/String;)Z" :ret
  :jboolean :args
  ((name :jstring))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/params/BasicHttpParams;" "parameters" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "containsKey"
        "(Ljava/lang/Object;)Z"
        name))))
(defjava "Lorg/apache/http/params/BasicHttpParams;" "clear" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/params/BasicHttpParams;" "parameters" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "clear"
      "()V")))
(defjava "Lorg/apache/http/params/BasicHttpParams;" "copy" "()Lorg/apache/http/params/HttpParams;" :ret
  :jobject :args
  ()
  :access (:public :synchronized)
  (block method
    (let
      ((c (let ((%new-1 (dex-new-instance "Lorg/apache/http/params/BasicHttpParams;"))) (dex-invoke-direct %new-1 "Lorg/apache/http/params/BasicHttpParams;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual
        (dex-iget-object c "Lorg/apache/http/params/BasicHttpParams;" "parameters" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "putAll"
        "(Ljava/util/Map;)V"
        (dex-iget-object this "Lorg/apache/http/params/BasicHttpParams;" "parameters" "Ljava/util/HashMap;"))
      (return-from method c))))
(defjava "Lorg/apache/http/params/BasicHttpParams;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Lorg/apache/http/params/BasicHttpParams;" "copy"
        "()Lorg/apache/http/params/HttpParams;"))))
(defjava-class "Lorg/apache/http/params/CoreConnectionPNames;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/params/CoreConnectionPNames.java")
(defjava-field "Lorg/apache/http/params/CoreConnectionPNames;" "SO_TIMEOUT" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.socket.timeout"))
(defjava-field "Lorg/apache/http/params/CoreConnectionPNames;" "TCP_NODELAY" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.tcp.nodelay"))
(defjava-field "Lorg/apache/http/params/CoreConnectionPNames;" "SOCKET_BUFFER_SIZE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.socket.buffer-size"))
(defjava-field "Lorg/apache/http/params/CoreConnectionPNames;" "SO_LINGER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.socket.linger"))
(defjava-field "Lorg/apache/http/params/CoreConnectionPNames;" "CONNECTION_TIMEOUT" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.connection.timeout"))
(defjava-field "Lorg/apache/http/params/CoreConnectionPNames;" "STALE_CONNECTION_CHECK" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.connection.stalecheck"))
(defjava-class "Lorg/apache/http/params/CoreProtocolPNames;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/params/CoreProtocolPNames.java")
(defjava-field "Lorg/apache/http/params/CoreProtocolPNames;" "PROTOCOL_VERSION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.protocol.version"))
(defjava-field "Lorg/apache/http/params/CoreProtocolPNames;" "HTTP_ELEMENT_CHARSET" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.protocol.element-charset"))
(defjava-field "Lorg/apache/http/params/CoreProtocolPNames;" "HTTP_CONTENT_CHARSET" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.protocol.content-charset"))
(defjava-field "Lorg/apache/http/params/CoreProtocolPNames;" "USER_AGENT" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.useragent"))
(defjava-field "Lorg/apache/http/params/CoreProtocolPNames;" "ORIGIN_SERVER" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.origin-server"))
(defjava-field "Lorg/apache/http/params/CoreProtocolPNames;" "STRICT_TRANSFER_ENCODING" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.protocol.strict-transfer-encoding"))
(defjava-field "Lorg/apache/http/params/CoreProtocolPNames;" "USE_EXPECT_CONTINUE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.protocol.expect-continue"))
(defjava-field "Lorg/apache/http/params/CoreProtocolPNames;" "WAIT_FOR_CONTINUE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.protocol.wait-for-continue"))
(defjava-class "Lorg/apache/http/params/HttpConnectionParams;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/params/CoreConnectionPNames;")
  :access (:public :final)
  :source "org/apache/http/params/HttpConnectionParams.java")
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "getSoTimeout"
  "(Lorg/apache/http/params/HttpParams;)I"
  :ret :jint
  :args ((params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getIntParameter"
        "(Ljava/lang/String;I)I"
        (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "SO_TIMEOUT" "Ljava/lang/String;")
        0))))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "setSoTimeout"
  "(Lorg/apache/http/params/HttpParams;I)V"
  :ret :void
  :args ((params :jobject) (timeout :jint))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setIntParameter"
      "(Ljava/lang/String;I)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "SO_TIMEOUT" "Ljava/lang/String;")
      timeout)))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "getTcpNoDelay"
  "(Lorg/apache/http/params/HttpParams;)Z"
  :ret :jboolean
  :args ((params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getBooleanParameter"
        "(Ljava/lang/String;Z)Z"
        (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "TCP_NODELAY" "Ljava/lang/String;")
        1))))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "setTcpNoDelay"
  "(Lorg/apache/http/params/HttpParams;Z)V"
  :ret :void
  :args ((params :jobject) (value :jboolean))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setBooleanParameter"
      "(Ljava/lang/String;Z)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "TCP_NODELAY" "Ljava/lang/String;")
      value)))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "getSocketBufferSize"
  "(Lorg/apache/http/params/HttpParams;)I"
  :ret :jint
  :args ((params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getIntParameter"
        "(Ljava/lang/String;I)I"
        (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "SOCKET_BUFFER_SIZE"
          "Ljava/lang/String;")
        -1))))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "setSocketBufferSize"
  "(Lorg/apache/http/params/HttpParams;I)V"
  :ret :void
  :args ((params :jobject) (size :jint))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setIntParameter"
      "(Ljava/lang/String;I)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "SOCKET_BUFFER_SIZE"
        "Ljava/lang/String;")
      size)))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "getLinger" "(Lorg/apache/http/params/HttpParams;)I"
  :ret :jint
  :args ((params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getIntParameter"
        "(Ljava/lang/String;I)I"
        (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "SO_LINGER" "Ljava/lang/String;")
        -1))))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "setLinger" "(Lorg/apache/http/params/HttpParams;I)V"
  :ret :void
  :args ((params :jobject) (value :jint))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setIntParameter"
      "(Ljava/lang/String;I)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "SO_LINGER" "Ljava/lang/String;")
      value)))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "getConnectionTimeout"
  "(Lorg/apache/http/params/HttpParams;)I"
  :ret :jint
  :args ((params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getIntParameter"
        "(Ljava/lang/String;I)I"
        (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "CONNECTION_TIMEOUT"
          "Ljava/lang/String;")
        0))))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "setConnectionTimeout"
  "(Lorg/apache/http/params/HttpParams;I)V"
  :ret :void
  :args ((params :jobject) (timeout :jint))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setIntParameter"
      "(Ljava/lang/String;I)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "CONNECTION_TIMEOUT"
        "Ljava/lang/String;")
      timeout)))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "isStaleCheckingEnabled"
  "(Lorg/apache/http/params/HttpParams;)Z"
  :ret :jboolean
  :args ((params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getBooleanParameter"
        "(Ljava/lang/String;Z)Z"
        (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "STALE_CONNECTION_CHECK"
          "Ljava/lang/String;")
        1))))
(defjava "Lorg/apache/http/params/HttpConnectionParams;" "setStaleCheckingEnabled"
  "(Lorg/apache/http/params/HttpParams;Z)V"
  :ret :void
  :args ((params :jobject) (value :jboolean))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setBooleanParameter"
      "(Ljava/lang/String;Z)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/params/CoreConnectionPNames;" "STALE_CONNECTION_CHECK"
        "Ljava/lang/String;")
      value)))
(defjava-class "Lorg/apache/http/params/HttpParams;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/params/HttpParams.java")
(defjava "Lorg/apache/http/params/HttpParams;" "getParameter" "(Ljava/lang/String;)Ljava/lang/Object;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "setParameter"
  "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ((name :jstring) (value :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "copy" "()Lorg/apache/http/params/HttpParams;" :ret :jobject
  :args ()
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "removeParameter" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "getLongParameter" "(Ljava/lang/String;J)J" :ret :jlong :args
  ((name :jstring) (default-value :jlong))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "setLongParameter"
  "(Ljava/lang/String;J)Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ((name :jstring) (value :jlong))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "getIntParameter" "(Ljava/lang/String;I)I" :ret :jint :args
  ((name :jstring) (default-value :jint))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "setIntParameter"
  "(Ljava/lang/String;I)Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ((name :jstring) (value :jint))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "getDoubleParameter" "(Ljava/lang/String;D)D" :ret :jdouble
  :args ((name :jstring) (default-value :jdouble))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "setDoubleParameter"
  "(Ljava/lang/String;D)Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ((name :jstring) (value :jdouble))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "getBooleanParameter" "(Ljava/lang/String;Z)Z" :ret :jboolean
  :args ((name :jstring) (default-value :jboolean))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "setBooleanParameter"
  "(Ljava/lang/String;Z)Lorg/apache/http/params/HttpParams;"
  :ret :jobject
  :args ((name :jstring) (value :jboolean))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "isParameterTrue" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/params/HttpParams;" "isParameterFalse" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((name :jstring))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/params/HttpProtocolParams;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/params/CoreProtocolPNames;")
  :access (:public :final)
  :source "org/apache/http/params/HttpProtocolParams.java")
(defjava "Lorg/apache/http/params/HttpProtocolParams;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/params/HttpProtocolParams;" "getHttpElementCharset"
  "(Lorg/apache/http/params/HttpParams;)Ljava/lang/String;"
  :ret :jstring
  :args ((params :jobject))
  :access (:public :static)
  (let
    ((s 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getParameter" "(Ljava/lang/String;)Ljava/lang/Object;" (dex-sget-object "Lorg/apache/http/params/CoreProtocolPNames;" "HTTP_ELEMENT_CHARSET" "Ljava/lang/String;"))))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/String;"))
              (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-1)) t)))
          s
          (dex-const-string "US-ASCII"))))))
(defjava "Lorg/apache/http/params/HttpProtocolParams;" "setHttpElementCharset"
  "(Lorg/apache/http/params/HttpParams;Ljava/lang/String;)V"
  :ret :void
  :args ((params :jobject) (charset :jstring))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setParameter"
      "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/params/CoreProtocolPNames;" "HTTP_ELEMENT_CHARSET"
        "Ljava/lang/String;")
      charset)))
(defjava "Lorg/apache/http/params/HttpProtocolParams;" "getContentCharset"
  "(Lorg/apache/http/params/HttpParams;)Ljava/lang/String;"
  :ret :jstring
  :args ((params :jobject))
  :access (:public :static)
  (let
    ((s 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getParameter" "(Ljava/lang/String;)Ljava/lang/Object;" (dex-sget-object "Lorg/apache/http/params/CoreProtocolPNames;" "HTTP_CONTENT_CHARSET" "Ljava/lang/String;"))))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/String;"))
              (progn (setq s (dex-check-cast "Ljava/lang/String;" %object-1)) t)))
          s
          (dex-const-string "ISO-8859-1"))))))
(defjava "Lorg/apache/http/params/HttpProtocolParams;" "setContentCharset"
  "(Lorg/apache/http/params/HttpParams;Ljava/lang/String;)V"
  :ret :void
  :args ((params :jobject) (charset :jstring))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setParameter"
      "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/params/CoreProtocolPNames;" "HTTP_CONTENT_CHARSET"
        "Ljava/lang/String;")
      charset)))
(defjava "Lorg/apache/http/params/HttpProtocolParams;" "getVersion"
  "(Lorg/apache/http/params/HttpParams;)Lorg/apache/http/ProtocolVersion;"
  :ret :jobject
  :args ((params :jobject))
  :access (:public :static)
  (let
    ((v 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getParameter" "(Ljava/lang/String;)Ljava/lang/Object;" (dex-sget-object "Lorg/apache/http/params/CoreProtocolPNames;" "PROTOCOL_VERSION" "Ljava/lang/String;"))))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Lorg/apache/http/ProtocolVersion;"))
              (progn (setq v (dex-check-cast "Lorg/apache/http/ProtocolVersion;" %object-1)) t)))
          v
          (dex-sget-object "Lorg/apache/http/HttpVersion;" "HTTP_1_1" "Lorg/apache/http/HttpVersion;"))))))
(defjava "Lorg/apache/http/params/HttpProtocolParams;" "setVersion"
  "(Lorg/apache/http/params/HttpParams;Lorg/apache/http/ProtocolVersion;)V"
  :ret :void
  :args ((params :jobject) (version :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setParameter"
      "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/params/CoreProtocolPNames;" "PROTOCOL_VERSION" "Ljava/lang/String;")
      version)))
(defjava "Lorg/apache/http/params/HttpProtocolParams;" "getUserAgent"
  "(Lorg/apache/http/params/HttpParams;)Ljava/lang/String;"
  :ret :jstring
  :args ((params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/String;"
        (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getParameter"
          "(Ljava/lang/String;)Ljava/lang/Object;"
          (dex-sget-object "Lorg/apache/http/params/CoreProtocolPNames;" "USER_AGENT" "Ljava/lang/String;"))))))
(defjava "Lorg/apache/http/params/HttpProtocolParams;" "setUserAgent"
  "(Lorg/apache/http/params/HttpParams;Ljava/lang/String;)V"
  :ret :void
  :args ((params :jobject) (useragent :jstring))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setParameter"
      "(Ljava/lang/String;Ljava/lang/Object;)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/params/CoreProtocolPNames;" "USER_AGENT" "Ljava/lang/String;")
      useragent)))
(defjava "Lorg/apache/http/params/HttpProtocolParams;" "useExpectContinue"
  "(Lorg/apache/http/params/HttpParams;)Z"
  :ret :jboolean
  :args ((params :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "getBooleanParameter"
        "(Ljava/lang/String;Z)Z"
        (dex-sget-object "Lorg/apache/http/params/CoreProtocolPNames;" "USE_EXPECT_CONTINUE"
          "Ljava/lang/String;")
        0))))
(defjava "Lorg/apache/http/params/HttpProtocolParams;" "setUseExpectContinue"
  "(Lorg/apache/http/params/HttpParams;Z)V"
  :ret :void
  :args ((params :jobject) (b :jboolean))
  :access (:public :static)
  (block method
    (dex-invoke-interface params "Lorg/apache/http/params/HttpParams;" "setBooleanParameter"
      "(Ljava/lang/String;Z)Lorg/apache/http/params/HttpParams;"
      (dex-sget-object "Lorg/apache/http/params/CoreProtocolPNames;" "USE_EXPECT_CONTINUE" "Ljava/lang/String;")
      b)))
(defjava-class "Lorg/apache/http/protocol/BasicHttpContext;" :super "Ljava/lang/Object;" :interfaces
  ("Lorg/apache/http/protocol/HttpContext;")
  :access (:public)
  :source "org/apache/http/protocol/BasicHttpContext.java")
(defjava-field "Lorg/apache/http/protocol/BasicHttpContext;" "parentContext"
  "Lorg/apache/http/protocol/HttpContext;"
  :type :jobject
  :access (:private :final))
(defjava-field "Lorg/apache/http/protocol/BasicHttpContext;" "map" "Ljava/util/HashMap;" :type :jobject :access
  (:private :final))
(defjava "Lorg/apache/http/protocol/BasicHttpContext;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/protocol/BasicHttpContext;" "<init>"
      "(Lorg/apache/http/protocol/HttpContext;)V"
      0)))
(defjava "Lorg/apache/http/protocol/BasicHttpContext;" "<init>" "(Lorg/apache/http/protocol/HttpContext;)V"
  :ret :void
  :args ((parent-context :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Lorg/apache/http/protocol/BasicHttpContext;" "map" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Lorg/apache/http/protocol/BasicHttpContext;" "parentContext"
      "Lorg/apache/http/protocol/HttpContext;"
      parent-context)))
(defjava "Lorg/apache/http/protocol/BasicHttpContext;" "getAttribute" "(Ljava/lang/String;)Ljava/lang/Object;"
  :ret :jobject
  :args ((id :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz id)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Id may not be null"))
          %new-1)))
    (let
      ((o (dex-invoke-virtual (dex-iget-object this "Lorg/apache/http/protocol/BasicHttpContext;" "map" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" id)))
      (return-from method
        (if
          (and
            (dex-if-eqz o)
            (dex-if-nez
              (dex-iget-object this "Lorg/apache/http/protocol/BasicHttpContext;" "parentContext"
                "Lorg/apache/http/protocol/HttpContext;")))
          (dex-invoke-interface
            (dex-iget-object this "Lorg/apache/http/protocol/BasicHttpContext;" "parentContext"
              "Lorg/apache/http/protocol/HttpContext;")
            "Lorg/apache/http/protocol/HttpContext;"
            "getAttribute"
            "(Ljava/lang/String;)Ljava/lang/Object;"
            id)
          o)))))
(defjava "Lorg/apache/http/protocol/BasicHttpContext;" "setAttribute" "(Ljava/lang/String;Ljava/lang/Object;)V"
  :ret :void
  :args ((id :jstring) (obj :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz id)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Id may not be null"))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object this "Lorg/apache/http/protocol/BasicHttpContext;" "map" "Ljava/util/HashMap;")
      "Ljava/util/HashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      id
      obj)))
(defjava "Lorg/apache/http/protocol/BasicHttpContext;" "removeAttribute"
  "(Ljava/lang/String;)Ljava/lang/Object;"
  :ret :jobject
  :args ((id :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Lorg/apache/http/protocol/BasicHttpContext;" "map" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "remove"
        "(Ljava/lang/Object;)Ljava/lang/Object;"
        id))))
(defjava-class "Lorg/apache/http/protocol/ExecutionContext;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/protocol/ExecutionContext.java")
(defjava-field "Lorg/apache/http/protocol/ExecutionContext;" "HTTP_CONNECTION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.connection"))
(defjava-field "Lorg/apache/http/protocol/ExecutionContext;" "HTTP_REQUEST" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http.request"))
(defjava-field "Lorg/apache/http/protocol/ExecutionContext;" "HTTP_RESPONSE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.response"))
(defjava-field "Lorg/apache/http/protocol/ExecutionContext;" "HTTP_TARGET_HOST" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.target_host"))
(defjava-field "Lorg/apache/http/protocol/ExecutionContext;" "HTTP_PROXY_HOST" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.proxy_host"))
(defjava-field "Lorg/apache/http/protocol/ExecutionContext;" "HTTP_REQ_SENT" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "http.request_sent"))
(defjava-class "Lorg/apache/http/protocol/HTTP;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "org/apache/http/protocol/HTTP.java")
(defjava-field "Lorg/apache/http/protocol/HTTP;" "UTF_8" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "UTF-8"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "UTF_16" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "UTF-16"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "US_ASCII" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "US-ASCII"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "ASCII" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "ASCII"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "ISO_8859_1" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "ISO-8859-1"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "DEFAULT_CONTENT_CHARSET" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "ISO-8859-1"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "DEFAULT_PROTOCOL_CHARSET" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "US-ASCII"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "OCTET_STREAM_TYPE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "application/octet-stream"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "PLAIN_TEXT_TYPE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "text/plain"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "CHARSET_PARAM" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "; charset="))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "DEFAULT_CONTENT_TYPE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "application/octet-stream"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "TRANSFER_ENCODING" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "Transfer-Encoding"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "CONTENT_LEN" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Content-Length"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "CONTENT_TYPE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Content-Type"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "CONTENT_ENCODING" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Content-Encoding"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "EXPECT_DIRECTIVE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Expect"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "CONN_DIRECTIVE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Connection"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "TARGET_HOST" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Host"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "USER_AGENT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "User-Agent"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "DATE_HEADER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Date"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "SERVER_HEADER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Server"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "CHUNK_CODING" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "chunked"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "IDENTITY_CODING" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "identity"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "CONN_CLOSE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Close"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "CONN_KEEP_ALIVE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Keep-Alive"))
(defjava-field "Lorg/apache/http/protocol/HTTP;" "EXPECT_CONTINUE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "100-continue"))
(defjava "Lorg/apache/http/protocol/HTTP;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Lorg/apache/http/protocol/HttpContext;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "org/apache/http/protocol/HttpContext.java")
(defjava-field "Lorg/apache/http/protocol/HttpContext;" "RESERVED_PREFIX" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "http."))
(defjava "Lorg/apache/http/protocol/HttpContext;" "getAttribute" "(Ljava/lang/String;)Ljava/lang/Object;" :ret
  :jobject :args
  ((id :jstring))
  :access (:public :abstract))
(defjava "Lorg/apache/http/protocol/HttpContext;" "setAttribute" "(Ljava/lang/String;Ljava/lang/Object;)V" :ret
  :void :args
  ((id :jstring) (obj :jobject))
  :access (:public :abstract))
(defjava "Lorg/apache/http/protocol/HttpContext;" "removeAttribute" "(Ljava/lang/String;)Ljava/lang/Object;"
  :ret :jobject
  :args ((id :jstring))
  :access (:public :abstract))
(defjava-class "Lorg/apache/http/protocol/SyncBasicHttpContext;" :super
  "Lorg/apache/http/protocol/BasicHttpContext;"
  :access (:public)
  :source "org/apache/http/protocol/SyncBasicHttpContext.java")
(defjava "Lorg/apache/http/protocol/SyncBasicHttpContext;" "<init>" "(Lorg/apache/http/protocol/HttpContext;)V"
  :ret :void
  :args ((parent-context :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/protocol/BasicHttpContext;" "<init>"
      "(Lorg/apache/http/protocol/HttpContext;)V"
      parent-context)))
(defjava "Lorg/apache/http/protocol/SyncBasicHttpContext;" "getAttribute"
  "(Ljava/lang/String;)Ljava/lang/Object;"
  :ret :jobject
  :args ((id :jstring))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-super this "Lorg/apache/http/protocol/BasicHttpContext;" "getAttribute"
        "(Ljava/lang/String;)Ljava/lang/Object;"
        id))))
(defjava "Lorg/apache/http/protocol/SyncBasicHttpContext;" "setAttribute"
  "(Ljava/lang/String;Ljava/lang/Object;)V"
  :ret :void
  :args ((id :jstring) (obj :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-super this "Lorg/apache/http/protocol/BasicHttpContext;" "setAttribute"
      "(Ljava/lang/String;Ljava/lang/Object;)V"
      id
      obj)))
(defjava "Lorg/apache/http/protocol/SyncBasicHttpContext;" "removeAttribute"
  "(Ljava/lang/String;)Ljava/lang/Object;"
  :ret :jobject
  :args ((id :jstring))
  :access (:public :synchronized)
  (block method
    (return-from method
      (dex-invoke-super this "Lorg/apache/http/protocol/BasicHttpContext;" "removeAttribute"
        "(Ljava/lang/String;)Ljava/lang/Object;"
        id))))
(defjava-class "Lorg/apache/http/util/ByteArrayBuffer;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "org/apache/http/util/ByteArrayBuffer.java")
(defjava-field "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B" :type :jarray :access (:private))
(defjava-field "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I" :type :jint :access (:private))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "<init>" "(I)V" :ret :void :args
  ((capacity :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-ltz capacity)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Buffer capacity may not be negative"))
          %new-1)))
    (dex-iput-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B"
      (dex-new-array "[B" capacity))))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "expand" "(I)V" :ret :void :args
  ((newlen :jint))
  :access (:private)
  (block method
    (when
      (dex-if-gt newlen
        (dex-array-length (dex-iget-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B")))
      (dex-iput-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B"
        (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([BI)[B"
          (dex-iget-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B")
          (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I"
            (dex-shl-int
              (dex-array-length (dex-iget-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B"))
              1)
            newlen))))))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "append" "([BII)V" :ret :void :args
  ((b :jarray) (off :jint) (length :jint))
  :access (:public)
  (block method
    (when (dex-if-eqz b) (return-from method))
    (when
      (or (or (dex-if-ltz off) (dex-if-ltz length)) (dex-if-gt (dex-add-int off length) (dex-array-length b)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IndexOutOfBoundsException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IndexOutOfBoundsException;" "<init>" "()V")
          %new-1)))
    (dex-invoke-direct this "Lorg/apache/http/util/ByteArrayBuffer;" "expand" "(I)V"
      (dex-add-int (dex-iget this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I") length))
    (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V" b off
      (dex-iget-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B")
      (dex-iget this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I")
      length)
    (dex-iput this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I"
      (dex-add-int (dex-iget this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I") length))))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "append" "(I)V" :ret :void :args
  ((b :jint))
  :access (:public)
  (block method
    (dex-invoke-direct this "Lorg/apache/http/util/ByteArrayBuffer;" "expand" "(I)V"
      (dex-add-int (dex-iget this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I") 1))
    (let*
      ((%array-1 (dex-iget-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B"))
        (%index-2
          (let*
            ((%old-3 (dex-iget this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I"))
              (%new-4 (dex-add-int %old-3 1)))
            (dex-iput this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I" %new-4)
            %old-3)))
      (dex-aput-byte %array-1 %index-2 (dex-int-to-byte b)))))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "clear" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-iput this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I" 0)))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "toByteArray" "()[B" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([BI)[B"
        (dex-iget-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B")
        (dex-iget this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I")))))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "byteAt" "(I)I" :ret :jint :args
  ((i :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget-byte (dex-iget-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B") i))))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "capacity" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-array-length (dex-iget-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B")))))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "length" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I"))))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "()[B" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B"))))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "setLength" "(I)V" :ret :void :args
  ((len :jint))
  :access (:public)
  (block method (dex-iput this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I" len)))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "isEmpty" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (b2i (dex-if-eqz (dex-iget this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I"))))))
(defjava "Lorg/apache/http/util/ByteArrayBuffer;" "isFull" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-eq
          (dex-iget this "Lorg/apache/http/util/ByteArrayBuffer;" "len" "I")
          (dex-array-length (dex-iget-object this "Lorg/apache/http/util/ByteArrayBuffer;" "buffer" "[B")))))))
(defjava-class "Lorg/apache/http/util/EntityUtils;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "org/apache/http/util/EntityUtils.java")
(defjava "Lorg/apache/http/util/EntityUtils;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/apache/http/util/EntityUtils;" "toByteArray" "(Lorg/apache/http/HttpEntity;)[B" :ret :jarray
  :args ((entity :jobject))
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz entity)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "HTTP entity may not be null"))
          %new-1)))
    (dex-try-with
      ((in (dex-invoke-interface entity "Lorg/apache/http/HttpEntity;" "getContent" "()Ljava/io/InputStream;")))
      (progn
        (when (dex-if-eqz in) (return-from method (dex-new-array "[B" 0)))
        (let
          ((out (let ((%new-2 (dex-new-instance "Ljava/io/ByteArrayOutputStream;"))) (dex-invoke-direct %new-2 "Ljava/io/ByteArrayOutputStream;" "<init>" "()V") %new-2)))
          (dex-invoke-virtual in "Ljava/io/InputStream;" "transferTo" "(Ljava/io/OutputStream;)J" out)
          (return-from method (dex-invoke-virtual out "Ljava/io/ByteArrayOutputStream;" "toByteArray" "()[B")))))))
(defjava "Lorg/apache/http/util/EntityUtils;" "getContentCharSet"
  "(Lorg/apache/http/HttpEntity;)Ljava/lang/String;"
  :ret :jstring
  :args ((entity :jobject))
  :access (:public :static)
  (block method
    (when
      (or
        (dex-if-eqz entity)
        (dex-if-eqz
          (dex-invoke-interface entity "Lorg/apache/http/HttpEntity;" "getContentType"
            "()Lorg/apache/http/Header;")))
      (return-from method 0))
    (let
      ((%array-3 (dex-invoke-interface (dex-invoke-interface entity "Lorg/apache/http/HttpEntity;" "getContentType" "()Lorg/apache/http/Header;") "Lorg/apache/http/Header;" "getElements" "()[Lorg/apache/http/HeaderElement;"))
        (%i-4 0)
        (e 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq e (dex-aget-object %array-3 %i-4))
          (block continue-2
            (let
              ((p (dex-invoke-interface e "Lorg/apache/http/HeaderElement;" "getParameterByName" "(Ljava/lang/String;)Lorg/apache/http/NameValuePair;" (dex-const-string "charset"))))
              (when
                (dex-if-nez p)
                (return-from method
                  (dex-invoke-interface p "Lorg/apache/http/NameValuePair;" "getValue" "()Ljava/lang/String;")))))
          (setq %i-4 (dex-add-int %i-4 1)))))
    (return-from method 0)))
(defjava "Lorg/apache/http/util/EntityUtils;" "toString"
  "(Lorg/apache/http/HttpEntity;Ljava/lang/String;)Ljava/lang/String;"
  :ret :jstring
  :args ((entity :jobject) (default-charset :jstring))
  :access (:public :static)
  (block method
    (let
      ((charset (dex-invoke-static "Lorg/apache/http/util/EntityUtils;" "getContentCharSet" "(Lorg/apache/http/HttpEntity;)Ljava/lang/String;" entity)))
      (return-from method
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/String;")))
          (dex-invoke-direct %new-1 "Ljava/lang/String;" "<init>" "([BLjava/lang/String;)V"
            (dex-invoke-static "Lorg/apache/http/util/EntityUtils;" "toByteArray"
              "(Lorg/apache/http/HttpEntity;)[B"
              entity)
            (if
              (dex-if-nez charset)
              charset
              (if (dex-if-nez default-charset) default-charset (dex-const-string "ISO-8859-1"))))
          %new-1)))))
(defjava "Lorg/apache/http/util/EntityUtils;" "toString" "(Lorg/apache/http/HttpEntity;)Ljava/lang/String;"
  :ret :jstring
  :args ((entity :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Lorg/apache/http/util/EntityUtils;" "toString"
        "(Lorg/apache/http/HttpEntity;Ljava/lang/String;)Ljava/lang/String;"
        entity
        0))))
