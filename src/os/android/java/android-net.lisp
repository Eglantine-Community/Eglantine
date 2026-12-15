;;;; android-net.lisp - Java classes of android-net, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/net/ConnectivityManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/net/ConnectivityManager.java")
(defjava-field "Landroid/net/ConnectivityManager;" "TYPE_MOBILE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/net/ConnectivityManager;" "TYPE_WIFI" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/ConnectivityManager;" "TYPE_ETHERNET" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/net/ConnectivityManager;" "CONNECTIVITY_ACTION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.net.conn.CONNECTIVITY_CHANGE"))
(defjava-field "Landroid/net/ConnectivityManager;" "RESTRICT_BACKGROUND_STATUS_DISABLED" "I" :type :jint
  :access (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/ConnectivityManager;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava "Landroid/net/ConnectivityManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/net/ConnectivityManager;" "handler" "Landroid/os/Handler;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
          (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
        %new-1))))
(defjava "Landroid/net/ConnectivityManager;" "online" "()Z" :ret :jboolean :args
  ()
  :access (:private :static)
  (block method (return-from method (dex-invoke-static "Lsnx/android/Network;" "online" "()Z"))))
(defjava "Landroid/net/ConnectivityManager;" "getActiveNetwork" "()Landroid/net/Network;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-invoke-static "Landroid/net/ConnectivityManager;" "online" "()Z"))
        (dex-sget-object "Landroid/net/Network;" "HOST" "Landroid/net/Network;")
        0))))
(defjava "Landroid/net/ConnectivityManager;" "getActiveNetworkInfo" "()Landroid/net/NetworkInfo;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-invoke-static "Landroid/net/ConnectivityManager;" "online" "()Z"))
        (let
          ((%new-1 (dex-new-instance "Landroid/net/NetworkInfo;")))
          (dex-invoke-direct %new-1 "Landroid/net/NetworkInfo;" "<init>" "()V")
          %new-1)
        0))))
(defjava "Landroid/net/ConnectivityManager;" "getNetworkInfo"
  "(Landroid/net/Network;)Landroid/net/NetworkInfo;"
  :ret :jobject
  :args ((network :jobject))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-invoke-static "Landroid/net/ConnectivityManager;" "online" "()Z"))
        (let
          ((%new-1 (dex-new-instance "Landroid/net/NetworkInfo;")))
          (dex-invoke-direct %new-1 "Landroid/net/NetworkInfo;" "<init>" "()V")
          %new-1)
        0))))
(defjava "Landroid/net/ConnectivityManager;" "getNetworkInfo" "(I)Landroid/net/NetworkInfo;" :ret :jobject
  :args ((network-type :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-nez (dex-invoke-static "Landroid/net/ConnectivityManager;" "online" "()Z"))
          (dex-if-eq network-type (dex-sget "Landroid/net/ConnectivityManager;" "TYPE_ETHERNET" "I")))
        (let
          ((%new-1 (dex-new-instance "Landroid/net/NetworkInfo;")))
          (dex-invoke-direct %new-1 "Landroid/net/NetworkInfo;" "<init>" "()V")
          %new-1)
        0))))
(defjava "Landroid/net/ConnectivityManager;" "getAllNetworkInfo" "()[Landroid/net/NetworkInfo;" :ret :jarray
  :args ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-invoke-static "Landroid/net/ConnectivityManager;" "online" "()Z"))
        (let
          ((%array-1 (dex-new-array "[Landroid/net/NetworkInfo;" 1)))
          (dex-aput-object %array-1 0
            (let
              ((%new-2 (dex-new-instance "Landroid/net/NetworkInfo;")))
              (dex-invoke-direct %new-2 "Landroid/net/NetworkInfo;" "<init>" "()V")
              %new-2))
          %array-1)
        (dex-new-array "[Landroid/net/NetworkInfo;" 0)))))
(defjava "Landroid/net/ConnectivityManager;" "getAllNetworks" "()[Landroid/net/Network;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-invoke-static "Landroid/net/ConnectivityManager;" "online" "()Z"))
        (let
          ((%array-1 (dex-new-array "[Landroid/net/Network;" 1)))
          (dex-aput-object %array-1 0
            (dex-sget-object "Landroid/net/Network;" "HOST" "Landroid/net/Network;"))
          %array-1)
        (dex-new-array "[Landroid/net/Network;" 0)))))
(defjava "Landroid/net/ConnectivityManager;" "getNetworkCapabilities"
  "(Landroid/net/Network;)Landroid/net/NetworkCapabilities;"
  :ret :jobject
  :args ((network :jobject))
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-nez (dex-invoke-static "Landroid/net/ConnectivityManager;" "online" "()Z"))
          (dex-if-nez network))
        (let
          ((%new-1 (dex-new-instance "Landroid/net/NetworkCapabilities;")))
          (dex-invoke-direct %new-1 "Landroid/net/NetworkCapabilities;" "<init>" "()V")
          %new-1)
        0))))
(defjava "Landroid/net/ConnectivityManager;" "getLinkProperties"
  "(Landroid/net/Network;)Landroid/net/LinkProperties;"
  :ret :jobject
  :args ((network :jobject))
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-nez (dex-invoke-static "Landroid/net/ConnectivityManager;" "online" "()Z"))
          (dex-if-nez network))
        (let
          ((%new-1 (dex-new-instance "Landroid/net/LinkProperties;")))
          (dex-invoke-direct %new-1 "Landroid/net/LinkProperties;" "<init>" "()V")
          %new-1)
        0))))
(defjava "Landroid/net/ConnectivityManager;" "reportNetworkConnectivity" "(Landroid/net/Network;Z)V" :ret :void
  :args ((network :jobject) (has-connectivity :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/net/ConnectivityManager;" "isActiveNetworkMetered" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/ConnectivityManager;" "getRestrictBackgroundStatus" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget "Landroid/net/ConnectivityManager;" "RESTRICT_BACKGROUND_STATUS_DISABLED" "I"))))
(defjava "Landroid/net/ConnectivityManager;" "bindProcessToNetwork" "(Landroid/net/Network;)Z" :ret :jboolean
  :args ((network :jobject))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/net/ConnectivityManager;" "getBoundNetworkForProcess" "()Landroid/net/Network;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/ConnectivityManager;" "available" "(Landroid/net/ConnectivityManager$NetworkCallback;)V"
  :ret :void
  :args ((cb :jobject))
  :access (:private)
  (block method
    (when
      (not (dex-if-nez (dex-invoke-static "Landroid/net/ConnectivityManager;" "online" "()Z")))
      (return-from method))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/net/ConnectivityManager;" "handler" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "post"
      "(Ljava/lang/Runnable;)Z"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/net/ConnectivityManager;" "lambda$available$0"
          "(Landroid/net/ConnectivityManager$NetworkCallback;)V")
        cb))))
(defjava "Landroid/net/ConnectivityManager;" "registerNetworkCallback"
  "(Landroid/net/NetworkRequest;Landroid/net/ConnectivityManager$NetworkCallback;)V"
  :ret :void
  :args ((request :jobject) (network-callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/net/ConnectivityManager;" "available"
      "(Landroid/net/ConnectivityManager$NetworkCallback;)V"
      network-callback)))
(defjava "Landroid/net/ConnectivityManager;" "registerNetworkCallback"
  "(Landroid/net/NetworkRequest;Landroid/net/ConnectivityManager$NetworkCallback;Landroid/os/Handler;)V"
  :ret :void
  :args ((request :jobject) (network-callback :jobject) (handler :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/net/ConnectivityManager;" "available"
      "(Landroid/net/ConnectivityManager$NetworkCallback;)V"
      network-callback)))
(defjava "Landroid/net/ConnectivityManager;" "registerDefaultNetworkCallback"
  "(Landroid/net/ConnectivityManager$NetworkCallback;)V"
  :ret :void
  :args ((network-callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/net/ConnectivityManager;" "available"
      "(Landroid/net/ConnectivityManager$NetworkCallback;)V"
      network-callback)))
(defjava "Landroid/net/ConnectivityManager;" "registerDefaultNetworkCallback"
  "(Landroid/net/ConnectivityManager$NetworkCallback;Landroid/os/Handler;)V"
  :ret :void
  :args ((network-callback :jobject) (handler :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/net/ConnectivityManager;" "available"
      "(Landroid/net/ConnectivityManager$NetworkCallback;)V"
      network-callback)))
(defjava "Landroid/net/ConnectivityManager;" "requestNetwork"
  "(Landroid/net/NetworkRequest;Landroid/net/ConnectivityManager$NetworkCallback;)V"
  :ret :void
  :args ((request :jobject) (network-callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/net/ConnectivityManager;" "available"
      "(Landroid/net/ConnectivityManager$NetworkCallback;)V"
      network-callback)))
(defjava "Landroid/net/ConnectivityManager;" "unregisterNetworkCallback"
  "(Landroid/net/ConnectivityManager$NetworkCallback;)V"
  :ret :void
  :args ((network-callback :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/net/ConnectivityManager;" "lambda$available$0"
  "(Landroid/net/ConnectivityManager$NetworkCallback;)V"
  :ret :void
  :args ((cb :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual cb "Landroid/net/ConnectivityManager$NetworkCallback;" "onAvailable"
      "(Landroid/net/Network;)V"
      (dex-sget-object "Landroid/net/Network;" "HOST" "Landroid/net/Network;"))
    (dex-invoke-virtual cb "Landroid/net/ConnectivityManager$NetworkCallback;" "onCapabilitiesChanged"
      "(Landroid/net/Network;Landroid/net/NetworkCapabilities;)V"
      (dex-sget-object "Landroid/net/Network;" "HOST" "Landroid/net/Network;")
      (let
        ((%new-1 (dex-new-instance "Landroid/net/NetworkCapabilities;")))
        (dex-invoke-direct %new-1 "Landroid/net/NetworkCapabilities;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/net/ConnectivityManager$NetworkCallback;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/net/ConnectivityManager.java"
  :outer "Landroid/net/ConnectivityManager;")
(defjava-field "Landroid/net/ConnectivityManager$NetworkCallback;" "FLAG_INCLUDE_LOCATION_INFO" "I" :type :jint
  :access (:public :static :final)
  :value 1)
(defjava "Landroid/net/ConnectivityManager$NetworkCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/ConnectivityManager$NetworkCallback;" "<init>" "(I)V" :ret :void :args
  ((flags :jint))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/ConnectivityManager$NetworkCallback;" "onPreCheck" "(Landroid/net/Network;)V" :ret :void
  :args ((network :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/net/ConnectivityManager$NetworkCallback;" "onAvailable" "(Landroid/net/Network;)V" :ret
  :void :args
  ((network :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/net/ConnectivityManager$NetworkCallback;" "onLosing" "(Landroid/net/Network;I)V" :ret :void
  :args ((network :jobject) (max-ms-to-live :jint))
  :access (:public)
  (block method))
(defjava "Landroid/net/ConnectivityManager$NetworkCallback;" "onLost" "(Landroid/net/Network;)V" :ret :void
  :args ((network :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/net/ConnectivityManager$NetworkCallback;" "onUnavailable" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/net/ConnectivityManager$NetworkCallback;" "onCapabilitiesChanged"
  "(Landroid/net/Network;Landroid/net/NetworkCapabilities;)V"
  :ret :void
  :args ((network :jobject) (network-capabilities :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/net/ConnectivityManager$NetworkCallback;" "onLinkPropertiesChanged"
  "(Landroid/net/Network;Landroid/net/LinkProperties;)V"
  :ret :void
  :args ((network :jobject) (link-properties :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/net/ConnectivityManager$NetworkCallback;" "onBlockedStatusChanged"
  "(Landroid/net/Network;Z)V"
  :ret :void
  :args ((network :jobject) (blocked :jboolean))
  :access (:public)
  (block method))
(defjava-class "Landroid/net/DnsResolver;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/net/DnsResolver.java")
(defjava-field "Landroid/net/DnsResolver;" "CLASS_IN" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/DnsResolver;" "TYPE_A" "I" :type :jint :access (:public :static :final) :value 1)
(defjava-field "Landroid/net/DnsResolver;" "TYPE_AAAA" "I" :type :jint :access
  (:public :static :final)
  :value 28)
(defjava-field "Landroid/net/DnsResolver;" "FLAG_EMPTY" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/net/DnsResolver;" "FLAG_NO_RETRY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/DnsResolver;" "FLAG_NO_CACHE_STORE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/net/DnsResolver;" "FLAG_NO_CACHE_LOOKUP" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/net/DnsResolver;" "ERROR_PARSE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/net/DnsResolver;" "ERROR_SYSTEM" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/DnsResolver;" "INSTANCE" "Landroid/net/DnsResolver;" :type :jobject :access
  (:private :static :final))
(defjava "Landroid/net/DnsResolver;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/DnsResolver;" "getInstance" "()Landroid/net/DnsResolver;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method (dex-sget-object "Landroid/net/DnsResolver;" "INSTANCE" "Landroid/net/DnsResolver;"))))
(defjava "Landroid/net/DnsResolver;" "query"
  "(Landroid/net/Network;Ljava/lang/String;ILjava/util/concurrent/Executor;Landroid/os/CancellationSignal;Landroid/net/DnsResolver$Callback;)V"
  :ret :void
  :args ((network :jobject)
          (domain :jstring)
          (flags :jint)
          (executor :jobject)
          (cancellation-signal :jobject)
          (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/net/DnsResolver;" "lookup"
      "(Ljava/lang/String;ILjava/util/concurrent/Executor;Landroid/net/DnsResolver$Callback;)V"
      domain
      -1
      executor
      callback)))
(defjava "Landroid/net/DnsResolver;" "query"
  "(Landroid/net/Network;Ljava/lang/String;IILjava/util/concurrent/Executor;Landroid/os/CancellationSignal;Landroid/net/DnsResolver$Callback;)V"
  :ret :void
  :args ((network :jobject)
          (domain :jstring)
          (ns-type :jint)
          (flags :jint)
          (executor :jobject)
          (cancellation-signal :jobject)
          (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/net/DnsResolver;" "lookup"
      "(Ljava/lang/String;ILjava/util/concurrent/Executor;Landroid/net/DnsResolver$Callback;)V"
      domain
      ns-type
      executor
      callback)))
(defjava "Landroid/net/DnsResolver;" "lookup"
  "(Ljava/lang/String;ILjava/util/concurrent/Executor;Landroid/net/DnsResolver$Callback;)V"
  :ret :void
  :args ((domain :jstring) (type :jint) (executor :jobject) (callback :jobject))
  :access (:private :static)
  (block method
    (dex-invoke-virtual
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/Thread;")))
        (dex-invoke-direct %new-1 "Ljava/lang/Thread;" "<init>" "(Ljava/lang/Runnable;Ljava/lang/String;)V"
          (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
            (:invoke-static "Landroid/net/DnsResolver;" "lambda$lookup$0"
              "(Ljava/lang/String;ILjava/util/concurrent/Executor;Landroid/net/DnsResolver$Callback;)V")
            domain
            type
            executor
            callback)
          (dex-const-string "DnsResolver"))
        %new-1)
      "Ljava/lang/Thread;"
      "start"
      "()V")))
(defjava "Landroid/net/DnsResolver;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/net/DnsResolver;" "INSTANCE" "Landroid/net/DnsResolver;"
      (let
        ((%new-1 (dex-new-instance "Landroid/net/DnsResolver;")))
        (dex-invoke-direct %new-1 "Landroid/net/DnsResolver;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/net/DnsResolver;" "lambda$static$1"
  "(Landroid/net/DnsResolver$Callback;Ljava/util/ArrayList;)V"
  :ret :void
  :args ((callback :jobject) (out :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface callback "Landroid/net/DnsResolver$Callback;" "onAnswer" "(Ljava/lang/Object;I)V" out
      0)))
(defjava "Landroid/net/DnsResolver;" "lambda$static$2"
  "(Landroid/net/DnsResolver$Callback;Ljava/io/IOException;)V"
  :ret :void
  :args ((callback :jobject) (e :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface callback "Landroid/net/DnsResolver$Callback;" "onError"
      "(Landroid/net/DnsResolver$DnsException;)V"
      (let
        ((%new-1 (dex-new-instance "Landroid/net/DnsResolver$DnsException;")))
        (dex-invoke-direct %new-1 "Landroid/net/DnsResolver$DnsException;" "<init>" "(ILjava/lang/Throwable;)V"
          (dex-sget "Landroid/net/DnsResolver;" "ERROR_SYSTEM" "I")
          e)
        %new-1))))
(defjava "Landroid/net/DnsResolver;" "lambda$lookup$0"
  "(Ljava/lang/String;ILjava/util/concurrent/Executor;Landroid/net/DnsResolver$Callback;)V"
  :ret :void
  :args ((domain :jstring) (type :jint) (executor :jobject) (callback :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-try
      (let
        ((out (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
        (let
          ((%array-4 (dex-invoke-static "Ljava/net/InetAddress;" "getAllByName" "(Ljava/lang/String;)[Ljava/net/InetAddress;" domain))
            (%i-5 0)
            (a 0))
          (block break-2
            (loop
              (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
              (setq a (dex-aget-object %array-4 %i-5))
              (block continue-3
                (let
                  ((v6 (b2i (dex-if-nez (dex-instance-of a "Ljava/net/Inet6Address;")))))
                  (when
                    (or
                      (dex-if-eq type -1)
                      (dex-if-eq
                        (b2i (dex-if-eq type (dex-sget "Landroid/net/DnsResolver;" "TYPE_AAAA" "I")))
                        v6))
                    (dex-invoke-virtual out "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" a))))
              (setq %i-5 (dex-add-int %i-5 1)))))
        (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
          (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
            (:invoke-static "Landroid/net/DnsResolver;" "lambda$static$1"
              "(Landroid/net/DnsResolver$Callback;Ljava/util/ArrayList;)V")
            callback
            out)))
      (:catch
        ("Ljava/io/IOException;")
        e
        (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
          (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
            (:invoke-static "Landroid/net/DnsResolver;" "lambda$static$2"
              "(Landroid/net/DnsResolver$Callback;Ljava/io/IOException;)V")
            callback
            e))))))
(defjava-class "Landroid/net/DnsResolver$Callback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/net/DnsResolver.java"
  :outer "Landroid/net/DnsResolver;")
(defjava "Landroid/net/DnsResolver$Callback;" "onAnswer" "(Ljava/lang/Object;I)V" :ret :void :args
  ((answer :jobject) (rcode :jint))
  :access (:public :abstract))
(defjava "Landroid/net/DnsResolver$Callback;" "onError" "(Landroid/net/DnsResolver$DnsException;)V" :ret :void
  :args ((error :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/net/DnsResolver$DnsException;" :super "Ljava/lang/Exception;" :access
  (:public :static)
  :source "android/net/DnsResolver.java"
  :outer "Landroid/net/DnsResolver;")
(defjava-field "Landroid/net/DnsResolver$DnsException;" "code" "I" :type :jint :access (:public :final))
(defjava "Landroid/net/DnsResolver$DnsException;" "<init>" "(ILjava/lang/Throwable;)V" :ret :void :args
  ((code :jint) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Exception;" "<init>" "(Ljava/lang/Throwable;)V" cause)
    (dex-iput this "Landroid/net/DnsResolver$DnsException;" "code" "I" code)))
(defjava-class "Landroid/net/InetAddresses;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/net/InetAddresses.java")
(defjava "Landroid/net/InetAddresses;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/InetAddresses;" "isNumericAddress" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((address :jstring))
  :access (:public :static)
  (block method
    (when
      (or (dex-if-eqz address) (dex-if-nez (dex-invoke-virtual address "Ljava/lang/String;" "isEmpty" "()Z")))
      (return-from method 0))
    (when
      (dex-if-gez (dex-invoke-virtual address "Ljava/lang/String;" "indexOf" "(I)I" 58))
      (let
        ((a (if (and (dex-if-nez (dex-invoke-virtual address "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" (dex-const-string "["))) (dex-if-nez (dex-invoke-virtual address "Ljava/lang/String;" "endsWith" "(Ljava/lang/String;)Z" (dex-const-string "]")))) (dex-invoke-virtual address "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 1 (dex-sub-int (dex-invoke-virtual address "Ljava/lang/String;" "length" "()I") 1)) address)))
        (when
          (not
            (dex-if-nez
              (dex-invoke-virtual a "Ljava/lang/String;" "matches" "(Ljava/lang/String;)Z"
                (dex-const-string "[0-9A-Fa-f:.%a-zA-Z_]+"))))
          (return-from method 0))
        (dex-try
          (return-from method
            (b2i
              (dex-if-nez
                (dex-instance-of
                  (dex-invoke-static "Ljava/net/InetAddress;" "getByName"
                    "(Ljava/lang/String;)Ljava/net/InetAddress;"
                    a)
                  "Ljava/net/Inet6Address;"))))
          (:catch ("Ljava/net/UnknownHostException;") e (return-from method 0)))))
    (let
      ((parts (dex-invoke-virtual address "Ljava/lang/String;" "split" "(Ljava/lang/String;I)[Ljava/lang/String;" (dex-const-string "\\.") -1)))
      (when (dex-if-ne (dex-array-length parts) 4) (return-from method 0))
      (let
        ((%array-3 parts) (%i-4 0) (p 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
            (setq p (dex-aget-object %array-3 %i-4))
            (block continue-2
              (when
                (or
                  (or
                    (or
                      (dex-if-nez (dex-invoke-virtual p "Ljava/lang/String;" "isEmpty" "()Z"))
                      (dex-if-gt (dex-invoke-virtual p "Ljava/lang/String;" "length" "()I") 3))
                    (not
                      (dex-if-nez
                        (dex-invoke-interface
                          (dex-invoke-virtual p "Ljava/lang/String;" "chars" "()Ljava/util/stream/IntStream;")
                          "Ljava/util/stream/IntStream;"
                          "allMatch"
                          "(Ljava/util/function/IntPredicate;)Z"
                          (dex-invoke-custom "Ljava/util/function/IntPredicate;" "test" "(I)Z"
                            (:invoke-static "Ljava/lang/Character;" "isDigit" "(I)Z"))))))
                  (dex-if-gt
                    (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I" p)
                    255))
                (return-from method 0)))
            (setq %i-4 (dex-add-int %i-4 1)))))
      (return-from method 1))))
(defjava "Landroid/net/InetAddresses;" "parseNumericAddress" "(Ljava/lang/String;)Ljava/net/InetAddress;" :ret
  :jobject :args
  ((address :jstring))
  :access (:public :static)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-static "Landroid/net/InetAddresses;" "isNumericAddress" "(Ljava/lang/String;)Z" address)))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Not a numeric address: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                address)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-try
      (let
        ((a (if (dex-if-nez (dex-invoke-virtual address "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" (dex-const-string "["))) (dex-invoke-virtual address "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 1 (dex-sub-int (dex-invoke-virtual address "Ljava/lang/String;" "length" "()I") 1)) address)))
        (return-from method
          (dex-invoke-static "Ljava/net/InetAddress;" "getByName" "(Ljava/lang/String;)Ljava/net/InetAddress;"
            a)))
      (:catch
        ("Ljava/net/UnknownHostException;")
        e
        (dex-throw
          (let
            ((%new-4 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-4 "Ljava/lang/IllegalArgumentException;" "<init>"
              "(Ljava/lang/String;Ljava/lang/Throwable;)V"
              (let
                ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Not a numeric address: "))
                (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  address)
                (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
              e)
            %new-4))))))
(defjava-class "Landroid/net/LinkProperties;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/net/LinkProperties.java")
(defjava-field "Landroid/net/LinkProperties;" "dnsServers" "Ljava/util/List;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/net/LinkProperties;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/net/LinkProperties;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/net/LinkProperties;" "dnsServers" "Ljava/util/List;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-try
      (let
        ((%iterator-4 (dex-invoke-interface (dex-invoke-static "Ljava/nio/file/Files;" "readAllLines" "(Ljava/nio/file/Path;)Ljava/util/List;" (dex-invoke-static "Ljava/nio/file/Path;" "of" "(Ljava/lang/String;[Ljava/lang/String;)Ljava/nio/file/Path;" (dex-const-string "/etc/resolv.conf") (let ((%varargs-5 (dex-new-array "[Ljava/lang/String;" 0))) %varargs-5))) "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
          (line 0))
        (block break-2
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-2))
            (setq line
              (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-3
              (let
                ((f (dex-invoke-virtual (dex-invoke-virtual line "Ljava/lang/String;" "trim" "()Ljava/lang/String;") "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string "\\s+"))))
                (when
                  (and
                    (and
                      (dex-if-ge (dex-array-length f) 2)
                      (dex-if-nez
                        (dex-invoke-virtual
                          (dex-aget-object f 0)
                          "Ljava/lang/String;"
                          "equals"
                          "(Ljava/lang/Object;)Z"
                          (dex-const-string "nameserver"))))
                    (dex-if-nez
                      (dex-invoke-virtual
                        (dex-aget-object f 1)
                        "Ljava/lang/String;"
                        "matches"
                        "(Ljava/lang/String;)Z"
                        (dex-const-string "[0-9a-fA-F.:]+"))))
                  (dex-invoke-interface
                    (dex-iget-object this "Landroid/net/LinkProperties;" "dnsServers" "Ljava/util/List;")
                    "Ljava/util/List;"
                    "add"
                    "(Ljava/lang/Object;)Z"
                    (dex-invoke-static "Ljava/net/InetAddress;" "getByName"
                      "(Ljava/lang/String;)Ljava/net/InetAddress;"
                      (dex-aget-object f 1)))))))))
      (:catch ("Ljava/io/IOException;" "Ljava/lang/RuntimeException;") e))))
(defjava "Landroid/net/LinkProperties;" "getInterfaceName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string "eth0"))))
(defjava "Landroid/net/LinkProperties;" "getDnsServers" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-iget-object this "Landroid/net/LinkProperties;" "dnsServers" "Ljava/util/List;"))
        %new-1))))
(defjava "Landroid/net/LinkProperties;" "isPrivateDnsActive" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/LinkProperties;" "getPrivateDnsServerName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/LinkProperties;" "getDomains" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/LinkProperties;" "getMtu" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/LinkProperties;" "getDhcpServerAddress" "()Ljava/net/Inet4Address;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/LinkProperties;" "isWakeOnLanSupported" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/LinkProperties;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/LinkProperties;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/net/LinkProperties;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/net/LinkProperties;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/net/LinkProperties$1;")))
        (dex-invoke-direct %new-1 "Landroid/net/LinkProperties$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/net/LinkProperties$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/net/LinkProperties.java")
(defjava "Landroid/net/LinkProperties$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/LinkProperties$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/net/LinkProperties;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/net/LinkProperties;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/net/LinkProperties$1;" "newArray" "(I)[Landroid/net/LinkProperties;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/net/LinkProperties;" size))))
(defjava-class "Landroid/net/Network;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/net/Network.java")
(defjava-field "Landroid/net/Network;" "HOST" "Landroid/net/Network;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/net/Network;" "netId" "I" :type :jint :access (:private :final))
(defjava "Landroid/net/Network;" "<init>" "(I)V" :ret :void :args
  ((net-id :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/net/Network;" "netId" "I" net-id)))
(defjava "Landroid/net/Network;" "getAllByName" "(Ljava/lang/String;)[Ljava/net/InetAddress;" :ret :jarray
  :args ((host :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/net/InetAddress;" "getAllByName" "(Ljava/lang/String;)[Ljava/net/InetAddress;"
        host))))
(defjava "Landroid/net/Network;" "getByName" "(Ljava/lang/String;)Ljava/net/InetAddress;" :ret :jobject :args
  ((host :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/net/InetAddress;" "getByName" "(Ljava/lang/String;)Ljava/net/InetAddress;" host))))
(defjava "Landroid/net/Network;" "openConnection" "(Ljava/net/URL;)Ljava/net/URLConnection;" :ret :jobject
  :args ((url :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual url "Ljava/net/URL;" "openConnection" "()Ljava/net/URLConnection;"))))
(defjava "Landroid/net/Network;" "getNetworkHandle" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long (dex-iget this "Landroid/net/Network;" "netId" "I")))))
(defjava "Landroid/net/Network;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((n 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/net/Network;"))
                (progn (setq n (dex-check-cast "Landroid/net/Network;" %object-1)) t)))
            (dex-if-eq
              (dex-iget n "Landroid/net/Network;" "netId" "I")
              (dex-iget this "Landroid/net/Network;" "netId" "I"))))))))
(defjava "Landroid/net/Network;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/net/Network;" "netId" "I"))))
(defjava "Landroid/net/Network;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Integer;" "toString" "(I)Ljava/lang/String;"
        (dex-iget this "Landroid/net/Network;" "netId" "I")))))
(defjava "Landroid/net/Network;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/Network;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/net/Network;" "netId" "I"))))
(defjava "Landroid/net/Network;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/net/Network;" "HOST" "Landroid/net/Network;"
      (let
        ((%new-1 (dex-new-instance "Landroid/net/Network;")))
        (dex-invoke-direct %new-1 "Landroid/net/Network;" "<init>" "(I)V" 100)
        %new-1))))
(defjava-class "Landroid/net/NetworkCapabilities;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/net/NetworkCapabilities.java")
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_MMS" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_METERED" "I" :type :jint :access
  (:public :static :final)
  :value 11)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_INTERNET" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_RESTRICTED" "I" :type :jint :access
  (:public :static :final)
  :value 13)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_TRUSTED" "I" :type :jint :access
  (:public :static :final)
  :value 14)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_VPN" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_VALIDATED" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_CAPTIVE_PORTAL" "I" :type :jint :access
  (:public :static :final)
  :value 17)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_ROAMING" "I" :type :jint :access
  (:public :static :final)
  :value 18)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_FOREGROUND" "I" :type :jint :access
  (:public :static :final)
  :value 19)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_CONGESTED" "I" :type :jint :access
  (:public :static :final)
  :value 20)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_SUSPENDED" "I" :type :jint :access
  (:public :static :final)
  :value 21)
(defjava-field "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_TEMPORARILY_NOT_METERED" "I" :type :jint
  :access (:public :static :final)
  :value 25)
(defjava-field "Landroid/net/NetworkCapabilities;" "TRANSPORT_CELLULAR" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/net/NetworkCapabilities;" "TRANSPORT_WIFI" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/NetworkCapabilities;" "TRANSPORT_BLUETOOTH" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/net/NetworkCapabilities;" "TRANSPORT_ETHERNET" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/net/NetworkCapabilities;" "TRANSPORT_VPN" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava "Landroid/net/NetworkCapabilities;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/NetworkCapabilities;" "<init>" "(Landroid/net/NetworkCapabilities;)V" :ret :void :args
  ((nc :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/NetworkCapabilities;" "hasCapability" "(I)Z" :ret :jboolean :args
  ((capability :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (or
          (or
            (or
              (or
                (or
                  (or
                    (or
                      (or
                        (or
                          (dex-if-eq capability
                            (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_INTERNET" "I"))
                          (dex-if-eq capability
                            (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_VALIDATED" "I")))
                        (dex-if-eq capability
                          (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_METERED" "I")))
                      (dex-if-eq capability
                        (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_RESTRICTED" "I")))
                    (dex-if-eq capability
                      (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_TRUSTED" "I")))
                  (dex-if-eq capability
                    (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_VPN" "I")))
                (dex-if-eq capability
                  (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_ROAMING" "I")))
              (dex-if-eq capability
                (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_FOREGROUND" "I")))
            (dex-if-eq capability
              (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_CONGESTED" "I")))
          (dex-if-eq capability
            (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_SUSPENDED" "I")))))))
(defjava "Landroid/net/NetworkCapabilities;" "hasTransport" "(I)Z" :ret :jboolean :args
  ((transport-type :jint))
  :access (:public)
  (block method
    (return-from method
      (b2i (dex-if-eq transport-type (dex-sget "Landroid/net/NetworkCapabilities;" "TRANSPORT_ETHERNET" "I"))))))
(defjava "Landroid/net/NetworkCapabilities;" "getCapabilities" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%array-1 (dex-new-array "[I" 3)))
        (dex-aput %array-1 0 (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_INTERNET" "I"))
        (dex-aput %array-1 1 (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_VALIDATED" "I"))
        (dex-aput %array-1 2 (dex-sget "Landroid/net/NetworkCapabilities;" "NET_CAPABILITY_NOT_METERED" "I"))
        %array-1))))
(defjava "Landroid/net/NetworkCapabilities;" "getTransportInfo" "()Landroid/net/TransportInfo;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/NetworkCapabilities;" "getLinkDownstreamBandwidthKbps" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 1000000)))
(defjava "Landroid/net/NetworkCapabilities;" "getLinkUpstreamBandwidthKbps" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 1000000)))
(defjava "Landroid/net/NetworkCapabilities;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/NetworkCapabilities;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method))
(defjava-class "Landroid/net/NetworkInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/net/NetworkInfo.java")
(defjava "Landroid/net/NetworkInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/NetworkInfo;" "isConnected" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/net/NetworkInfo;" "isConnectedOrConnecting" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/net/NetworkInfo;" "isAvailable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/net/NetworkInfo;" "isRoaming" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/NetworkInfo;" "getType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/net/ConnectivityManager;" "TYPE_ETHERNET" "I"))))
(defjava "Landroid/net/NetworkInfo;" "getSubtype" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/NetworkInfo;" "getSubtypeName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string ""))))
(defjava "Landroid/net/NetworkInfo;" "getExtraInfo" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/NetworkInfo;" "isFailover" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/NetworkInfo;" "getDetailedState" "()Landroid/net/NetworkInfo$DetailedState;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "CONNECTED"
        "Landroid/net/NetworkInfo$DetailedState;"))))
(defjava "Landroid/net/NetworkInfo;" "getTypeName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string "ETHERNET"))))
(defjava "Landroid/net/NetworkInfo;" "getState" "()Landroid/net/NetworkInfo$State;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Landroid/net/NetworkInfo$State;" "CONNECTED" "Landroid/net/NetworkInfo$State;"))))
(defjava "Landroid/net/NetworkInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/NetworkInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method))
(defjava-class "Landroid/net/NetworkInfo$State;" :super "Ljava/lang/Enum;" :access
  (:public :static :final :enum)
  :source "android/net/NetworkInfo.java"
  :outer "Landroid/net/NetworkInfo;")
(defjava-field "Landroid/net/NetworkInfo$State;" "CONNECTING" "Landroid/net/NetworkInfo$State;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$State;" "CONNECTED" "Landroid/net/NetworkInfo$State;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$State;" "SUSPENDED" "Landroid/net/NetworkInfo$State;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$State;" "DISCONNECTING" "Landroid/net/NetworkInfo$State;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$State;" "DISCONNECTED" "Landroid/net/NetworkInfo$State;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$State;" "UNKNOWN" "Landroid/net/NetworkInfo$State;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$State;" "$VALUES" "[Landroid/net/NetworkInfo$State;" :type :jarray
  :access (:private :static :final :synthetic))
(defjava "Landroid/net/NetworkInfo$State;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/net/NetworkInfo$State;" "values" "()[Landroid/net/NetworkInfo$State;" :ret :jarray :args
  ()
  :access (:public :static)
  (dex-check-cast "[Landroid/net/NetworkInfo$State;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/net/NetworkInfo$State;" "$VALUES" "[Landroid/net/NetworkInfo$State;")
      "[Landroid/net/NetworkInfo$State;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/net/NetworkInfo$State;" "valueOf" "(Ljava/lang/String;)Landroid/net/NetworkInfo$State;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/net/NetworkInfo$State;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/net/NetworkInfo$State;")
      name)))
(defjava "Landroid/net/NetworkInfo$State;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/net/NetworkInfo$State;" "CONNECTING" "Landroid/net/NetworkInfo$State;"
      (let
        ((%new-1 (dex-new-instance "Landroid/net/NetworkInfo$State;")))
        (dex-invoke-direct %new-1 "Landroid/net/NetworkInfo$State;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "CONNECTING")
          0)
        %new-1))
    (dex-sput-object "Landroid/net/NetworkInfo$State;" "CONNECTED" "Landroid/net/NetworkInfo$State;"
      (let
        ((%new-2 (dex-new-instance "Landroid/net/NetworkInfo$State;")))
        (dex-invoke-direct %new-2 "Landroid/net/NetworkInfo$State;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "CONNECTED")
          1)
        %new-2))
    (dex-sput-object "Landroid/net/NetworkInfo$State;" "SUSPENDED" "Landroid/net/NetworkInfo$State;"
      (let
        ((%new-3 (dex-new-instance "Landroid/net/NetworkInfo$State;")))
        (dex-invoke-direct %new-3 "Landroid/net/NetworkInfo$State;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "SUSPENDED")
          2)
        %new-3))
    (dex-sput-object "Landroid/net/NetworkInfo$State;" "DISCONNECTING" "Landroid/net/NetworkInfo$State;"
      (let
        ((%new-4 (dex-new-instance "Landroid/net/NetworkInfo$State;")))
        (dex-invoke-direct %new-4 "Landroid/net/NetworkInfo$State;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "DISCONNECTING")
          3)
        %new-4))
    (dex-sput-object "Landroid/net/NetworkInfo$State;" "DISCONNECTED" "Landroid/net/NetworkInfo$State;"
      (let
        ((%new-5 (dex-new-instance "Landroid/net/NetworkInfo$State;")))
        (dex-invoke-direct %new-5 "Landroid/net/NetworkInfo$State;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "DISCONNECTED")
          4)
        %new-5))
    (dex-sput-object "Landroid/net/NetworkInfo$State;" "UNKNOWN" "Landroid/net/NetworkInfo$State;"
      (let
        ((%new-6 (dex-new-instance "Landroid/net/NetworkInfo$State;")))
        (dex-invoke-direct %new-6 "Landroid/net/NetworkInfo$State;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "UNKNOWN")
          5)
        %new-6))
    (let
      ((%values (dex-new-array "[Landroid/net/NetworkInfo$State;" 6)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/net/NetworkInfo$State;" "CONNECTING" "Landroid/net/NetworkInfo$State;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/net/NetworkInfo$State;" "CONNECTED" "Landroid/net/NetworkInfo$State;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/net/NetworkInfo$State;" "SUSPENDED" "Landroid/net/NetworkInfo$State;"))
      (dex-aput-object %values 3
        (dex-sget-object "Landroid/net/NetworkInfo$State;" "DISCONNECTING" "Landroid/net/NetworkInfo$State;"))
      (dex-aput-object %values 4
        (dex-sget-object "Landroid/net/NetworkInfo$State;" "DISCONNECTED" "Landroid/net/NetworkInfo$State;"))
      (dex-aput-object %values 5
        (dex-sget-object "Landroid/net/NetworkInfo$State;" "UNKNOWN" "Landroid/net/NetworkInfo$State;"))
      (dex-sput-object "Landroid/net/NetworkInfo$State;" "$VALUES" "[Landroid/net/NetworkInfo$State;" %values))))
(defjava-class "Landroid/net/NetworkInfo$DetailedState;" :super "Ljava/lang/Enum;" :access
  (:public :static :final :enum)
  :source "android/net/NetworkInfo.java"
  :outer "Landroid/net/NetworkInfo;")
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "IDLE" "Landroid/net/NetworkInfo$DetailedState;" :type
  :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "SCANNING" "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "CONNECTING" "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "AUTHENTICATING"
  "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "OBTAINING_IPADDR"
  "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "CONNECTED" "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "SUSPENDED" "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "DISCONNECTING"
  "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "DISCONNECTED"
  "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "FAILED" "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "BLOCKED" "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "VERIFYING_POOR_LINK"
  "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "CAPTIVE_PORTAL_CHECK"
  "Landroid/net/NetworkInfo$DetailedState;"
  :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/net/NetworkInfo$DetailedState;" "$VALUES" "[Landroid/net/NetworkInfo$DetailedState;"
  :type :jarray
  :access (:private :static :final :synthetic))
(defjava "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/net/NetworkInfo$DetailedState;" "values" "()[Landroid/net/NetworkInfo$DetailedState;" :ret
  :jarray :args
  ()
  :access (:public :static)
  (dex-check-cast "[Landroid/net/NetworkInfo$DetailedState;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "$VALUES"
        "[Landroid/net/NetworkInfo$DetailedState;")
      "[Landroid/net/NetworkInfo$DetailedState;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/net/NetworkInfo$DetailedState;" "valueOf"
  "(Ljava/lang/String;)Landroid/net/NetworkInfo$DetailedState;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/net/NetworkInfo$DetailedState;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/net/NetworkInfo$DetailedState;")
      name)))
(defjava "Landroid/net/NetworkInfo$DetailedState;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "IDLE" "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-1 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-1 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "IDLE")
          0)
        %new-1))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "SCANNING"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-2 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-2 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "SCANNING")
          1)
        %new-2))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "CONNECTING"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-3 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-3 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "CONNECTING")
          2)
        %new-3))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "AUTHENTICATING"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-4 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-4 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "AUTHENTICATING")
          3)
        %new-4))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "OBTAINING_IPADDR"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-5 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-5 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "OBTAINING_IPADDR")
          4)
        %new-5))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "CONNECTED"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-6 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-6 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "CONNECTED")
          5)
        %new-6))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "SUSPENDED"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-7 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-7 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "SUSPENDED")
          6)
        %new-7))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "DISCONNECTING"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-8 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-8 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "DISCONNECTING")
          7)
        %new-8))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "DISCONNECTED"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-9 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-9 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "DISCONNECTED")
          8)
        %new-9))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "FAILED"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-10 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-10 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "FAILED")
          9)
        %new-10))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "BLOCKED"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-11 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-11 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "BLOCKED")
          10)
        %new-11))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "VERIFYING_POOR_LINK"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-12 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-12 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "VERIFYING_POOR_LINK")
          11)
        %new-12))
    (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "CAPTIVE_PORTAL_CHECK"
      "Landroid/net/NetworkInfo$DetailedState;"
      (let
        ((%new-13 (dex-new-instance "Landroid/net/NetworkInfo$DetailedState;")))
        (dex-invoke-direct %new-13 "Landroid/net/NetworkInfo$DetailedState;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "CAPTIVE_PORTAL_CHECK")
          12)
        %new-13))
    (let
      ((%values (dex-new-array "[Landroid/net/NetworkInfo$DetailedState;" 13)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "IDLE"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "SCANNING"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "CONNECTING"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 3
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "AUTHENTICATING"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 4
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "OBTAINING_IPADDR"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 5
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "CONNECTED"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 6
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "SUSPENDED"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 7
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "DISCONNECTING"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 8
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "DISCONNECTED"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 9
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "FAILED"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 10
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "BLOCKED"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 11
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "VERIFYING_POOR_LINK"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-aput-object %values 12
        (dex-sget-object "Landroid/net/NetworkInfo$DetailedState;" "CAPTIVE_PORTAL_CHECK"
          "Landroid/net/NetworkInfo$DetailedState;"))
      (dex-sput-object "Landroid/net/NetworkInfo$DetailedState;" "$VALUES"
        "[Landroid/net/NetworkInfo$DetailedState;"
        %values))))
(defjava-class "Landroid/net/NetworkRequest;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/net/NetworkRequest.java")
(defjava "Landroid/net/NetworkRequest;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/NetworkRequest;" "hasCapability" "(I)Z" :ret :jboolean :args
  ((capability :jint))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/net/NetworkRequest;" "hasTransport" "(I)Z" :ret :jboolean :args
  ((transport-type :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/NetworkRequest;" "getCapabilities" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method (dex-new-array "[I" 0))))
(defjava "Landroid/net/NetworkRequest;" "getTransportTypes" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method (dex-new-array "[I" 0))))
(defjava "Landroid/net/NetworkRequest;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/NetworkRequest;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method))
(defjava-class "Landroid/net/NetworkRequest$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/net/NetworkRequest.java"
  :outer "Landroid/net/NetworkRequest;")
(defjava "Landroid/net/NetworkRequest$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/NetworkRequest$Builder;" "addCapability" "(I)Landroid/net/NetworkRequest$Builder;" :ret
  :jobject :args
  ((capability :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/net/NetworkRequest$Builder;" "removeCapability" "(I)Landroid/net/NetworkRequest$Builder;"
  :ret :jobject
  :args ((capability :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/net/NetworkRequest$Builder;" "addTransportType" "(I)Landroid/net/NetworkRequest$Builder;"
  :ret :jobject
  :args ((transport-type :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/net/NetworkRequest$Builder;" "removeTransportType" "(I)Landroid/net/NetworkRequest$Builder;"
  :ret :jobject
  :args ((transport-type :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/net/NetworkRequest$Builder;" "clearCapabilities" "()Landroid/net/NetworkRequest$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/net/NetworkRequest$Builder;" "setIncludeOtherUidNetworks"
  "(Z)Landroid/net/NetworkRequest$Builder;"
  :ret :jobject
  :args ((include :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/net/NetworkRequest$Builder;" "build" "()Landroid/net/NetworkRequest;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/net/NetworkRequest;")))
        (dex-invoke-direct %new-1 "Landroid/net/NetworkRequest;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/net/TrafficStats;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/net/TrafficStats.java")
(defjava-field "Landroid/net/TrafficStats;" "UNSUPPORTED" "J" :type :jlong :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/net/TrafficStats;" "tag" "Ljava/lang/ThreadLocal;" :type :jobject :access
  (:private :static :final))
(defjava "Landroid/net/TrafficStats;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/TrafficStats;" "setThreadStatsTag" "(I)V" :ret :void :args
  ((t% :jint))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-sget-object "Landroid/net/TrafficStats;" "tag" "Ljava/lang/ThreadLocal;")
      "Ljava/lang/ThreadLocal;"
      "set"
      "(Ljava/lang/Object;)V"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" t%))))
(defjava "Landroid/net/TrafficStats;" "getAndSetThreadStatsTag" "(I)I" :ret :jint :args
  ((t% :jint))
  :access (:public :static)
  (block method
    (let
      ((old (dex-invoke-virtual (dex-check-cast "Ljava/lang/Integer;" (dex-invoke-virtual (dex-sget-object "Landroid/net/TrafficStats;" "tag" "Ljava/lang/ThreadLocal;") "Ljava/lang/ThreadLocal;" "get" "()Ljava/lang/Object;")) "Ljava/lang/Integer;" "intValue" "()I")))
      (dex-invoke-virtual
        (dex-sget-object "Landroid/net/TrafficStats;" "tag" "Ljava/lang/ThreadLocal;")
        "Ljava/lang/ThreadLocal;"
        "set"
        "(Ljava/lang/Object;)V"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" t%))
      (return-from method old))))
(defjava "Landroid/net/TrafficStats;" "getThreadStatsTag" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-check-cast "Ljava/lang/Integer;"
          (dex-invoke-virtual
            (dex-sget-object "Landroid/net/TrafficStats;" "tag" "Ljava/lang/ThreadLocal;")
            "Ljava/lang/ThreadLocal;"
            "get"
            "()Ljava/lang/Object;"))
        "Ljava/lang/Integer;"
        "intValue"
        "()I"))))
(defjava "Landroid/net/TrafficStats;" "clearThreadStatsTag" "()V" :ret :void :args
  ()
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-sget-object "Landroid/net/TrafficStats;" "tag" "Ljava/lang/ThreadLocal;")
      "Ljava/lang/ThreadLocal;"
      "set"
      "(Ljava/lang/Object;)V"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" -1))))
(defjava "Landroid/net/TrafficStats;" "tagSocket" "(Ljava/net/Socket;)V" :ret :void :args
  ((socket :jobject))
  :access (:public :static)
  (block method))
(defjava "Landroid/net/TrafficStats;" "untagSocket" "(Ljava/net/Socket;)V" :ret :void :args
  ((socket :jobject))
  :access (:public :static)
  (block method))
(defjava "Landroid/net/TrafficStats;" "tagDatagramSocket" "(Ljava/net/DatagramSocket;)V" :ret :void :args
  ((socket :jobject))
  :access (:public :static)
  (block method))
(defjava "Landroid/net/TrafficStats;" "untagDatagramSocket" "(Ljava/net/DatagramSocket;)V" :ret :void :args
  ((socket :jobject))
  :access (:public :static)
  (block method))
(defjava "Landroid/net/TrafficStats;" "incrementOperationCount" "(I)V" :ret :void :args
  ((operation-count :jint))
  :access (:public :static)
  (block method))
(defjava "Landroid/net/TrafficStats;" "incrementOperationCount" "(II)V" :ret :void :args
  ((tag :jint) (operation-count :jint))
  :access (:public :static)
  (block method))
(defjava "Landroid/net/TrafficStats;" "getMobileRxBytes" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-sget-wide "Landroid/net/TrafficStats;" "UNSUPPORTED" "J"))))
(defjava "Landroid/net/TrafficStats;" "getMobileTxBytes" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-sget-wide "Landroid/net/TrafficStats;" "UNSUPPORTED" "J"))))
(defjava "Landroid/net/TrafficStats;" "getTotalRxBytes" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-sget-wide "Landroid/net/TrafficStats;" "UNSUPPORTED" "J"))))
(defjava "Landroid/net/TrafficStats;" "getTotalTxBytes" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-sget-wide "Landroid/net/TrafficStats;" "UNSUPPORTED" "J"))))
(defjava "Landroid/net/TrafficStats;" "getUidRxBytes" "(I)J" :ret :jlong :args
  ((uid :jint))
  :access (:public :static)
  (block method (return-from method (dex-sget-wide "Landroid/net/TrafficStats;" "UNSUPPORTED" "J"))))
(defjava "Landroid/net/TrafficStats;" "getUidTxBytes" "(I)J" :ret :jlong :args
  ((uid :jint))
  :access (:public :static)
  (block method (return-from method (dex-sget-wide "Landroid/net/TrafficStats;" "UNSUPPORTED" "J"))))
(defjava "Landroid/net/TrafficStats;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/net/TrafficStats;" "tag" "Ljava/lang/ThreadLocal;"
      (dex-invoke-static "Ljava/lang/ThreadLocal;" "withInitial"
        "(Ljava/util/function/Supplier;)Ljava/lang/ThreadLocal;"
        (dex-invoke-custom "Ljava/util/function/Supplier;" "get" "()Ljava/lang/Object;"
          (:invoke-static "Landroid/net/TrafficStats;" "lambda$static$0" "()Ljava/lang/Integer;"))))))
(defjava "Landroid/net/TrafficStats;" "lambda$static$0" "()Ljava/lang/Integer;" :ret :jobject :args
  ()
  :access (:private :static :synthetic)
  (block method
    (return-from method (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" -1))))
(defjava-class "Landroid/net/TransportInfo;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/net/TransportInfo.java")
(defjava-class "Landroid/net/Uri;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;" "Ljava/lang/Comparable;")
  :access (:public :abstract)
  :source "android/net/Uri.java")
(defjava-field "Landroid/net/Uri;" "EMPTY" "Landroid/net/Uri;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/net/Uri;" "HEX" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string "0123456789ABCDEF"))
(defjava-field "Landroid/net/Uri;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/net/Uri;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;" :ret :jobject :args
  ((uri-string :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/net/Uri$StringUri;")))
        (dex-invoke-direct %new-1 "Landroid/net/Uri$StringUri;" "<init>" "(Ljava/lang/String;)V" uri-string)
        %new-1))))
(defjava "Landroid/net/Uri;" "fromFile" "(Ljava/io/File;)Landroid/net/Uri;" :ret :jobject :args
  ((file :jobject))
  :access (:public :static)
  (block method
    (return-from method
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
              (dex-const-string "file"))
            "Landroid/net/Uri$Builder;"
            "authority"
            "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
            (dex-const-string ""))
          "Landroid/net/Uri$Builder;"
          "path"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          (dex-invoke-virtual file "Ljava/io/File;" "getAbsolutePath" "()Ljava/lang/String;"))
        "Landroid/net/Uri$Builder;"
        "build"
        "()Landroid/net/Uri;"))))
(defjava "Landroid/net/Uri;" "fromParts"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri;"
  :ret :jobject
  :args ((scheme :jstring) (ssp :jstring) (fragment :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-3 (dex-new-instance "Landroid/net/Uri$StringUri;")))
        (dex-invoke-direct %new-3 "Landroid/net/Uri$StringUri;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              scheme)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string ":"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-invoke-static "Landroid/net/Uri;" "encode"
                "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
                ssp
                (dex-const-string "/@:?")))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (if
                (dex-if-nez fragment)
                (let
                  ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "#"))
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-invoke-static "Landroid/net/Uri;" "encode" "(Ljava/lang/String;)Ljava/lang/String;"
                      fragment))
                  (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
                (dex-const-string "")))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-3))))
(defjava "Landroid/net/Uri;" "withAppendedPath" "(Landroid/net/Uri;Ljava/lang/String;)Landroid/net/Uri;" :ret
  :jobject :args
  ((base-uri :jobject) (path-segment :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual base-uri "Landroid/net/Uri;" "buildUpon" "()Landroid/net/Uri$Builder;")
          "Landroid/net/Uri$Builder;"
          "appendEncodedPath"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          path-segment)
        "Landroid/net/Uri$Builder;"
        "build"
        "()Landroid/net/Uri;"))))
(defjava "Landroid/net/Uri;" "isHierarchical" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/net/Uri;" "isOpaque" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i (not (dex-if-nez (dex-invoke-virtual this "Landroid/net/Uri;" "isHierarchical" "()Z")))))))
(defjava "Landroid/net/Uri;" "isRelative" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i (dex-if-eqz (dex-invoke-virtual this "Landroid/net/Uri;" "getScheme" "()Ljava/lang/String;"))))))
(defjava "Landroid/net/Uri;" "isAbsolute" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i (not (dex-if-nez (dex-invoke-virtual this "Landroid/net/Uri;" "isRelative" "()Z")))))))
(defjava "Landroid/net/Uri;" "getScheme" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getSchemeSpecificPart" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getEncodedSchemeSpecificPart" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getAuthority" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getEncodedAuthority" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getUserInfo" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getEncodedUserInfo" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getHost" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getPort" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getPath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getEncodedPath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getQuery" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getEncodedQuery" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getFragment" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getEncodedFragment" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getPathSegments" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getLastPathSegment" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "buildUpon" "()Landroid/net/Uri$Builder;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/net/Uri;" "getQueryParameterNames" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((q (dex-invoke-virtual this "Landroid/net/Uri;" "getEncodedQuery" "()Ljava/lang/String;")))
      (when
        (dex-if-eqz q)
        (return-from method (dex-invoke-static "Ljava/util/Collections;" "emptySet" "()Ljava/util/Set;")))
      (let
        ((names (let ((%new-1 (dex-new-instance "Ljava/util/LinkedHashSet;"))) (dex-invoke-direct %new-1 "Ljava/util/LinkedHashSet;" "<init>" "()V") %new-1)))
        (let
          ((%array-4 (dex-invoke-virtual q "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string "&")))
            (%i-5 0)
            (part 0))
          (block break-2
            (loop
              (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
              (setq part (dex-aget-object %array-4 %i-5))
              (block continue-3
                (let
                  ((eq (dex-invoke-virtual part "Ljava/lang/String;" "indexOf" "(I)I" 61)))
                  (dex-invoke-virtual names "Ljava/util/LinkedHashSet;" "add" "(Ljava/lang/Object;)Z"
                    (dex-invoke-static "Landroid/net/Uri;" "decode" "(Ljava/lang/String;)Ljava/lang/String;"
                      (if
                        (dex-if-gez eq)
                        (dex-invoke-virtual part "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 eq)
                        part)))))
              (setq %i-5 (dex-add-int %i-5 1)))))
        (return-from method
          (dex-invoke-static "Ljava/util/Collections;" "unmodifiableSet" "(Ljava/util/Set;)Ljava/util/Set;"
            names))))))
(defjava "Landroid/net/Uri;" "getQueryParameters" "(Ljava/lang/String;)Ljava/util/List;" :ret :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (let
      ((q (dex-invoke-virtual this "Landroid/net/Uri;" "getEncodedQuery" "()Ljava/lang/String;")))
      (when
        (dex-if-eqz q)
        (return-from method (dex-invoke-static "Ljava/util/Collections;" "emptyList" "()Ljava/util/List;")))
      (let
        ((values (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
        (let
          ((%array-4 (dex-invoke-virtual q "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string "&")))
            (%i-5 0)
            (part 0))
          (block break-2
            (loop
              (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
              (setq part (dex-aget-object %array-4 %i-5))
              (block continue-3
                (let
                  ((eq (dex-invoke-virtual part "Ljava/lang/String;" "indexOf" "(I)I" 61)))
                  (when
                    (dex-if-nez
                      (dex-invoke-virtual
                        (dex-invoke-static "Landroid/net/Uri;" "decode"
                          "(Ljava/lang/String;)Ljava/lang/String;"
                          (if
                            (dex-if-gez eq)
                            (dex-invoke-virtual part "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;"
                              0
                              eq)
                            part))
                        "Ljava/lang/String;"
                        "equals"
                        "(Ljava/lang/Object;)Z"
                        key))
                    (dex-invoke-virtual values "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
                      (if
                        (dex-if-gez eq)
                        (dex-invoke-static "Landroid/net/Uri;" "decode"
                          "(Ljava/lang/String;)Ljava/lang/String;"
                          (dex-invoke-virtual
                            (dex-invoke-virtual part "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                              (dex-add-int eq 1))
                            "Ljava/lang/String;"
                            "replace"
                            "(CC)Ljava/lang/String;"
                            43
                            32))
                        (dex-const-string ""))))))
              (setq %i-5 (dex-add-int %i-5 1)))))
        (return-from method values)))))
(defjava "Landroid/net/Uri;" "getQueryParameter" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((key :jstring))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/net/Uri;" "getQueryParameters" "(Ljava/lang/String;)Ljava/util/List;" key)))
      (return-from method
        (if
          (dex-if-nez (dex-invoke-interface v "Ljava/util/List;" "isEmpty" "()Z"))
          0
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-interface v "Ljava/util/List;" "get" "(I)Ljava/lang/Object;" 0)))))))
(defjava "Landroid/net/Uri;" "getBooleanQueryParameter" "(Ljava/lang/String;Z)Z" :ret :jboolean :args
  ((key :jstring) (default-value :jboolean))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/net/Uri;" "getQueryParameter" "(Ljava/lang/String;)Ljava/lang/String;" key)))
      (when (dex-if-eqz v) (return-from method default-value))
      (setq v
        (dex-invoke-virtual v "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;"
          (dex-sget-object "Ljava/util/Locale;" "ROOT" "Ljava/util/Locale;")))
      (return-from method
        (b2i
          (and
            (not
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-const-string "false")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  v)))
            (not
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-const-string "0")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  v)))))))))
(defjava "Landroid/net/Uri;" "normalizeScheme" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((s (dex-invoke-virtual this "Landroid/net/Uri;" "getScheme" "()Ljava/lang/String;")))
      (return-from method
        (if
          (or
            (dex-if-eqz s)
            (dex-if-nez
              (dex-invoke-virtual s "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                (dex-invoke-virtual s "Ljava/lang/String;" "toLowerCase"
                  "(Ljava/util/Locale;)Ljava/lang/String;"
                  (dex-sget-object "Ljava/util/Locale;" "ROOT" "Ljava/util/Locale;")))))
          this
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-invoke-virtual this "Landroid/net/Uri;" "buildUpon" "()Landroid/net/Uri$Builder;")
              "Landroid/net/Uri$Builder;"
              "scheme"
              "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
              (dex-invoke-virtual s "Ljava/lang/String;" "toLowerCase" "(Ljava/util/Locale;)Ljava/lang/String;"
                (dex-sget-object "Ljava/util/Locale;" "ROOT" "Ljava/util/Locale;")))
            "Landroid/net/Uri$Builder;"
            "build"
            "()Landroid/net/Uri;"))))))
(defjava "Landroid/net/Uri;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                (dex-if-nez (dex-instance-of %object-1 "Landroid/net/Uri;"))
                (progn (setq u (dex-check-cast "Landroid/net/Uri;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-invoke-virtual this "Landroid/net/Uri;" "toString" "()Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-invoke-virtual u "Landroid/net/Uri;" "toString" "()Ljava/lang/String;")))))))))
(defjava "Landroid/net/Uri;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/net/Uri;" "toString" "()Ljava/lang/String;")
        "Ljava/lang/String;"
        "hashCode"
        "()I"))))
(defjava "Landroid/net/Uri;" "compareTo" "(Landroid/net/Uri;)I" :ret :jint :args
  ((other :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/net/Uri;" "toString" "()Ljava/lang/String;")
        "Ljava/lang/String;"
        "compareTo"
        "(Ljava/lang/String;)I"
        (dex-invoke-virtual other "Landroid/net/Uri;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/net/Uri;" "toSafeString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Landroid/net/Uri;" "toString" "()Ljava/lang/String;"))))
(defjava "Landroid/net/Uri;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/Uri;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual out "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-invoke-virtual this "Landroid/net/Uri;" "toString" "()Ljava/lang/String;"))))
(defjava "Landroid/net/Uri;" "writeToParcel" "(Landroid/os/Parcel;Landroid/net/Uri;)V" :ret :void :args
  ((out :jobject) (uri :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-virtual out "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (if (dex-if-nez uri) (dex-invoke-virtual uri "Landroid/net/Uri;" "toString" "()Ljava/lang/String;") 0))))
(defjava "Landroid/net/Uri;" "encode" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((s :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/net/Uri;" "encode"
        "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
        s
        0))))
(defjava "Landroid/net/Uri;" "encode" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((s :jstring) (allow :jstring))
  :access (:public :static)
  (block method
    (when (dex-if-eqz s) (return-from method 0))
    (let
      ((b 0))
      (let
        ((bytes (dex-invoke-virtual s "Ljava/lang/String;" "getBytes" "(Ljava/nio/charset/Charset;)[B" (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "UTF_8" "Ljava/nio/charset/Charset;"))))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i (dex-array-length bytes)) (return-from break-1))
              (block continue-2
                (let
                  ((c (dex-and-int (dex-aget-byte bytes i) 255)))
                  (let
                    ((ok (b2i (and (dex-if-lt c 128) (or (or (dex-if-nez (dex-invoke-static "Ljava/lang/Character;" "isLetterOrDigit" "(I)Z" c)) (dex-if-gez (dex-invoke-virtual (dex-const-string "_-!.~'()*") "Ljava/lang/String;" "indexOf" "(I)I" c))) (and (dex-if-nez allow) (dex-if-gez (dex-invoke-virtual allow "Ljava/lang/String;" "indexOf" "(I)I" c))))))))
                    (if
                      (dex-if-nez ok)
                      (when
                        (dex-if-nez b)
                        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                          "(C)Ljava/lang/StringBuilder;"
                          (dex-int-to-char c)))
                      (progn
                        (when
                          (dex-if-eqz b)
                          (setq b
                            (let
                              ((%new-4 (dex-new-instance "Ljava/lang/StringBuilder;")))
                              (dex-invoke-direct %new-4 "Ljava/lang/StringBuilder;" "<init>"
                                "(Ljava/lang/String;)V"
                                (let
                                  ((%new-3 (dex-new-instance "Ljava/lang/String;")))
                                  (dex-invoke-direct %new-3 "Ljava/lang/String;" "<init>"
                                    "([BIILjava/nio/charset/Charset;)V"
                                    bytes
                                    0
                                    i
                                    (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "UTF_8"
                                      "Ljava/nio/charset/Charset;"))
                                  %new-3))
                              %new-4)))
                        (dex-invoke-virtual
                          (dex-invoke-virtual
                            (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                              "(C)Ljava/lang/StringBuilder;"
                              37)
                            "Ljava/lang/StringBuilder;"
                            "append"
                            "(C)Ljava/lang/StringBuilder;"
                            (dex-invoke-virtual
                              (dex-sget-object "Landroid/net/Uri;" "HEX" "Ljava/lang/String;")
                              "Ljava/lang/String;"
                              "charAt"
                              "(I)C"
                              (dex-shr-int c 4)))
                          "Ljava/lang/StringBuilder;"
                          "append"
                          "(C)Ljava/lang/StringBuilder;"
                          (dex-invoke-virtual
                            (dex-sget-object "Landroid/net/Uri;" "HEX" "Ljava/lang/String;")
                            "Ljava/lang/String;"
                            "charAt"
                            "(I)C"
                            (dex-and-int c 15))))))))
              (setq i (dex-add-int i 1)))))
        (return-from method
          (if
            (dex-if-nez b)
            (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")
            s))))))
(defjava "Landroid/net/Uri;" "decode" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((s :jstring))
  :access (:public :static)
  (block method
    (when (dex-if-eqz s) (return-from method 0))
    (when (dex-if-ltz (dex-invoke-virtual s "Ljava/lang/String;" "indexOf" "(I)I" 37)) (return-from method s))
    (let
      ((out (let ((%new-1 (dex-new-instance "Ljava/io/ByteArrayOutputStream;"))) (dex-invoke-direct %new-1 "Ljava/io/ByteArrayOutputStream;" "<init>" "()V") %new-1)))
      (let*
        ((i 0))
        (block break-2
          (loop
            (unless
              (dex-if-lt i (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I"))
              (return-from break-2))
            (block continue-3
              (let
                ((c (dex-invoke-virtual s "Ljava/lang/String;" "charAt" "(I)C" i)))
                (when
                  (and
                    (dex-if-eq c 37)
                    (dex-if-lt (dex-add-int i 2) (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I")))
                  (let
                    ((h (dex-invoke-static "Ljava/lang/Character;" "digit" "(CI)I" (dex-invoke-virtual s "Ljava/lang/String;" "charAt" "(I)C" (dex-add-int i 1)) 16)))
                    (let
                      ((l (dex-invoke-static "Ljava/lang/Character;" "digit" "(CI)I" (dex-invoke-virtual s "Ljava/lang/String;" "charAt" "(I)C" (dex-add-int i 2)) 16)))
                      (when
                        (and (dex-if-gez h) (dex-if-gez l))
                        (progn
                          (dex-invoke-virtual out "Ljava/io/ByteArrayOutputStream;" "write" "(I)V"
                            (dex-or-int (dex-shl-int h 4) l))
                          (setq i (dex-add-int i 2))
                          (return-from continue-3))))))
                (let
                  ((b (dex-invoke-virtual (dex-invoke-static "Ljava/lang/String;" "valueOf" "(C)Ljava/lang/String;" c) "Ljava/lang/String;" "getBytes" "(Ljava/nio/charset/Charset;)[B" (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "UTF_8" "Ljava/nio/charset/Charset;"))))
                  (dex-invoke-virtual out "Ljava/io/ByteArrayOutputStream;" "write" "([BII)V" b 0
                    (dex-array-length b)))))
            (setq i (dex-add-int i 1)))))
      (return-from method
        (dex-invoke-virtual out "Ljava/io/ByteArrayOutputStream;" "toString"
          "(Ljava/nio/charset/Charset;)Ljava/lang/String;"
          (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "UTF_8" "Ljava/nio/charset/Charset;"))))))
(defjava "Landroid/net/Uri;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/net/Uri;" "EMPTY" "Landroid/net/Uri;"
      (let
        ((%new-1 (dex-new-instance "Landroid/net/Uri$StringUri;")))
        (dex-invoke-direct %new-1 "Landroid/net/Uri$StringUri;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string ""))
        %new-1))
    (dex-sput-object "Landroid/net/Uri;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-2 (dex-new-instance "Landroid/net/Uri$1;")))
        (dex-invoke-direct %new-2 "Landroid/net/Uri$1;" "<init>" "()V")
        %new-2))))
(defjava-class "Landroid/net/Uri$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/net/Uri.java")
(defjava "Landroid/net/Uri$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/Uri$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/net/Uri;" :ret :jobject :args
  ((in :jobject))
  :access (:public)
  (block method
    (let
      ((s (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;")))
      (return-from method
        (if
          (dex-if-nez s)
          (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;" s)
          0)))))
(defjava "Landroid/net/Uri$1;" "newArray" "(I)[Landroid/net/Uri;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/net/Uri;" size))))
(defjava-class "Landroid/net/Uri$StringUri;" :super "Landroid/net/Uri;" :access
  (:private :static :final)
  :source "android/net/Uri.java"
  :outer "Landroid/net/Uri;")
(defjava-field "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/net/Uri$StringUri;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((s :jstring))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/net/Uri;" "<init>" "()V")
    (dex-iput-object this "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;" s)))
(defjava "Landroid/net/Uri$StringUri;" "schemeEnd" "()I" :ret :jint :args
  ()
  :access (:private)
  (block method
    (let
      ((ssi (dex-invoke-virtual (dex-iget-object this "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;") "Ljava/lang/String;" "indexOf" "(I)I" 58)))
      (when (dex-if-ltz ssi) (return-from method -1))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless (dex-if-lt i ssi) (return-from break-1))
            (block continue-2
              (let
                ((c (dex-invoke-virtual (dex-iget-object this "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;") "Ljava/lang/String;" "charAt" "(I)C" i)))
                (when (or (or (dex-if-eq c 47) (dex-if-eq c 63)) (dex-if-eq c 35)) (return-from method -1))))
            (setq i (dex-add-int i 1)))))
      (return-from method ssi))))
(defjava "Landroid/net/Uri$StringUri;" "fragmentStart" "()I" :ret :jint :args
  ()
  :access (:private)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;")
        "Ljava/lang/String;"
        "indexOf"
        "(II)I"
        35
        (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0
          (dex-invoke-direct this "Landroid/net/Uri$StringUri;" "schemeEnd" "()I"))))))
(defjava "Landroid/net/Uri$StringUri;" "getScheme" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((e (dex-invoke-direct this "Landroid/net/Uri$StringUri;" "schemeEnd" "()I")))
      (return-from method
        (if
          (dex-if-ltz e)
          0
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "substring"
            "(II)Ljava/lang/String;"
            0
            e))))))
(defjava "Landroid/net/Uri$StringUri;" "getEncodedSchemeSpecificPart" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (let
      ((start (dex-add-int (dex-invoke-direct this "Landroid/net/Uri$StringUri;" "schemeEnd" "()I") 1)))
      (let
        ((f (dex-invoke-direct this "Landroid/net/Uri$StringUri;" "fragmentStart" "()I")))
        (return-from method
          (if
            (dex-if-ltz f)
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;")
              "Ljava/lang/String;"
              "substring"
              "(I)Ljava/lang/String;"
              start)
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;")
              "Ljava/lang/String;"
              "substring"
              "(II)Ljava/lang/String;"
              start
              f)))))))
(defjava "Landroid/net/Uri$StringUri;" "getSchemeSpecificPart" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/net/Uri;" "decode" "(Ljava/lang/String;)Ljava/lang/String;"
        (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedSchemeSpecificPart"
          "()Ljava/lang/String;")))))
(defjava "Landroid/net/Uri$StringUri;" "isHierarchical" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((e (dex-invoke-direct this "Landroid/net/Uri$StringUri;" "schemeEnd" "()I")))
      (when (dex-if-ltz e) (return-from method 1))
      (return-from method
        (b2i
          (and
            (dex-if-gt
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;")
                "Ljava/lang/String;"
                "length"
                "()I")
              (dex-add-int e 1))
            (dex-if-eq
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;")
                "Ljava/lang/String;"
                "charAt"
                "(I)C"
                (dex-add-int e 1))
              47)))))))
(defjava "Landroid/net/Uri$StringUri;" "getEncodedAuthority" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((ssp (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedSchemeSpecificPart" "()Ljava/lang/String;")))
      (when
        (not
          (dex-if-nez
            (dex-invoke-virtual ssp "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "//"))))
        (return-from method 0))
      (let
        ((end 2))
        (block break-1
          (loop
            (unless
              (and
                (dex-if-lt end (dex-invoke-virtual ssp "Ljava/lang/String;" "length" "()I"))
                (dex-if-ltz
                  (dex-invoke-virtual
                    (dex-const-string "/?#")
                    "Ljava/lang/String;"
                    "indexOf"
                    "(I)I"
                    (dex-invoke-virtual ssp "Ljava/lang/String;" "charAt" "(I)C" end))))
              (return-from break-1))
            (block continue-2 (setq end (dex-add-int end 1)))))
        (return-from method
          (dex-invoke-virtual ssp "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 2 end))))))
(defjava "Landroid/net/Uri$StringUri;" "getAuthority" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/net/Uri;" "decode" "(Ljava/lang/String;)Ljava/lang/String;"
        (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedAuthority" "()Ljava/lang/String;")))))
(defjava "Landroid/net/Uri$StringUri;" "getEncodedUserInfo" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((a (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedAuthority" "()Ljava/lang/String;")))
      (when (dex-if-eqz a) (return-from method 0))
      (let
        ((at (dex-invoke-virtual a "Ljava/lang/String;" "lastIndexOf" "(I)I" 64)))
        (return-from method
          (if
            (dex-if-ltz at)
            0
            (dex-invoke-virtual a "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 at)))))))
(defjava "Landroid/net/Uri$StringUri;" "getUserInfo" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/net/Uri;" "decode" "(Ljava/lang/String;)Ljava/lang/String;"
        (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedUserInfo" "()Ljava/lang/String;")))))
(defjava "Landroid/net/Uri$StringUri;" "getHost" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((a (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedAuthority" "()Ljava/lang/String;")))
      (when (dex-if-eqz a) (return-from method 0))
      (let
        ((at (dex-invoke-virtual a "Ljava/lang/String;" "lastIndexOf" "(I)I" 64)))
        (let
          ((colon (dex-invoke-virtual a "Ljava/lang/String;" "indexOf" "(II)I" 58 (dex-add-int at 1))))
          (return-from method
            (dex-invoke-static "Landroid/net/Uri;" "decode" "(Ljava/lang/String;)Ljava/lang/String;"
              (if
                (dex-if-gez colon)
                (dex-invoke-virtual a "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;"
                  (dex-add-int at 1)
                  colon)
                (dex-invoke-virtual a "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                  (dex-add-int at 1))))))))))
(defjava "Landroid/net/Uri$StringUri;" "getPort" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (let
      ((a (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedAuthority" "()Ljava/lang/String;")))
      (when (dex-if-eqz a) (return-from method -1))
      (let
        ((at (dex-invoke-virtual a "Ljava/lang/String;" "lastIndexOf" "(I)I" 64)))
        (let
          ((colon (dex-invoke-virtual a "Ljava/lang/String;" "indexOf" "(II)I" 58 (dex-add-int at 1))))
          (dex-try
            (return-from method
              (if
                (dex-if-gez colon)
                (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I"
                  (dex-invoke-virtual a "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                    (dex-add-int colon 1)))
                -1))
            (:catch ("Ljava/lang/NumberFormatException;") e (return-from method -1))))))))
(defjava "Landroid/net/Uri$StringUri;" "getEncodedPath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "isHierarchical" "()Z")))
      (return-from method 0))
    (let
      ((ssp (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedSchemeSpecificPart" "()Ljava/lang/String;")))
      (let
        ((start 0))
        (when
          (dex-if-nez
            (dex-invoke-virtual ssp "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "//")))
          (progn
            (setq start 2)
            (block break-1
              (loop
                (unless
                  (and
                    (dex-if-lt start (dex-invoke-virtual ssp "Ljava/lang/String;" "length" "()I"))
                    (dex-if-ltz
                      (dex-invoke-virtual
                        (dex-const-string "/?#")
                        "Ljava/lang/String;"
                        "indexOf"
                        "(I)I"
                        (dex-invoke-virtual ssp "Ljava/lang/String;" "charAt" "(I)C" start))))
                  (return-from break-1))
                (block continue-2 (setq start (dex-add-int start 1)))))))
        (let
          ((end (dex-invoke-virtual ssp "Ljava/lang/String;" "indexOf" "(II)I" 63 start)))
          (return-from method
            (if
              (dex-if-ltz end)
              (dex-invoke-virtual ssp "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" start)
              (dex-invoke-virtual ssp "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" start end))))))))
(defjava "Landroid/net/Uri$StringUri;" "getPath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/net/Uri;" "decode" "(Ljava/lang/String;)Ljava/lang/String;"
        (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedPath" "()Ljava/lang/String;")))))
(defjava "Landroid/net/Uri$StringUri;" "getEncodedQuery" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "isHierarchical" "()Z")))
      (return-from method 0))
    (let
      ((ssp (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedSchemeSpecificPart" "()Ljava/lang/String;")))
      (let
        ((q (dex-invoke-virtual ssp "Ljava/lang/String;" "indexOf" "(I)I" 63)))
        (return-from method
          (if
            (dex-if-ltz q)
            0
            (dex-invoke-virtual ssp "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
              (dex-add-int q 1))))))))
(defjava "Landroid/net/Uri$StringUri;" "getQuery" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/net/Uri;" "decode" "(Ljava/lang/String;)Ljava/lang/String;"
        (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedQuery" "()Ljava/lang/String;")))))
(defjava "Landroid/net/Uri$StringUri;" "getEncodedFragment" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((f (dex-invoke-direct this "Landroid/net/Uri$StringUri;" "fragmentStart" "()I")))
      (return-from method
        (if
          (dex-if-ltz f)
          0
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "substring"
            "(I)Ljava/lang/String;"
            (dex-add-int f 1)))))))
(defjava "Landroid/net/Uri$StringUri;" "getFragment" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/net/Uri;" "decode" "(Ljava/lang/String;)Ljava/lang/String;"
        (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedFragment" "()Ljava/lang/String;")))))
(defjava "Landroid/net/Uri$StringUri;" "getPathSegments" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((p (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedPath" "()Ljava/lang/String;")))
      (when
        (dex-if-eqz p)
        (return-from method (dex-invoke-static "Ljava/util/Collections;" "emptyList" "()Ljava/util/List;")))
      (let
        ((out (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
        (let
          ((%array-4 (dex-invoke-virtual p "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string "/")))
            (%i-5 0)
            (seg 0))
          (block break-2
            (loop
              (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
              (setq seg (dex-aget-object %array-4 %i-5))
              (block continue-3
                (when
                  (not (dex-if-nez (dex-invoke-virtual seg "Ljava/lang/String;" "isEmpty" "()Z")))
                  (dex-invoke-virtual out "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
                    (dex-invoke-static "Landroid/net/Uri;" "decode" "(Ljava/lang/String;)Ljava/lang/String;"
                      seg))))
              (setq %i-5 (dex-add-int %i-5 1)))))
        (return-from method
          (dex-invoke-static "Ljava/util/Collections;" "unmodifiableList" "(Ljava/util/List;)Ljava/util/List;"
            out))))))
(defjava "Landroid/net/Uri$StringUri;" "getLastPathSegment" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((seg (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getPathSegments" "()Ljava/util/List;")))
      (return-from method
        (if
          (dex-if-nez (dex-invoke-interface seg "Ljava/util/List;" "isEmpty" "()Z"))
          0
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-interface seg "Ljava/util/List;" "get" "(I)Ljava/lang/Object;"
              (dex-sub-int (dex-invoke-interface seg "Ljava/util/List;" "size" "()I") 1))))))))
(defjava "Landroid/net/Uri$StringUri;" "buildUpon" "()Landroid/net/Uri$Builder;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((b (dex-invoke-virtual (let ((%new-1 (dex-new-instance "Landroid/net/Uri$Builder;"))) (dex-invoke-direct %new-1 "Landroid/net/Uri$Builder;" "<init>" "()V") %new-1) "Landroid/net/Uri$Builder;" "scheme" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getScheme" "()Ljava/lang/String;"))))
      (if
        (dex-if-nez (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "isHierarchical" "()Z"))
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-virtual b "Landroid/net/Uri$Builder;" "encodedAuthority"
              "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
              (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedAuthority"
                "()Ljava/lang/String;"))
            "Landroid/net/Uri$Builder;"
            "encodedPath"
            "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
            (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedPath" "()Ljava/lang/String;"))
          "Landroid/net/Uri$Builder;"
          "encodedQuery"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedQuery" "()Ljava/lang/String;"))
        (dex-invoke-virtual b "Landroid/net/Uri$Builder;" "encodedOpaquePart"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedSchemeSpecificPart"
            "()Ljava/lang/String;")))
      (return-from method
        (dex-invoke-virtual b "Landroid/net/Uri$Builder;" "encodedFragment"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          (dex-invoke-virtual this "Landroid/net/Uri$StringUri;" "getEncodedFragment" "()Ljava/lang/String;"))))))
(defjava "Landroid/net/Uri$StringUri;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/net/Uri$StringUri;" "s" "Ljava/lang/String;"))))
(defjava-class "Landroid/net/Uri$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/net/Uri.java"
  :outer "Landroid/net/Uri;")
(defjava-field "Landroid/net/Uri$Builder;" "scheme" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/net/Uri$Builder;" "authority" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/net/Uri$Builder;" "query" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/net/Uri$Builder;" "fragment" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/net/Uri$Builder;" "opaque" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava "Landroid/net/Uri$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/Uri$Builder;" "scheme" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret :jobject
  :args ((scheme :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "scheme" "Ljava/lang/String;" scheme)
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "opaquePart" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret :jobject
  :args ((opaque-part :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "opaque" "Ljava/lang/String;"
      (dex-invoke-static "Landroid/net/Uri;" "encode"
        "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
        opaque-part
        (dex-const-string "/@:?=&")))
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "encodedOpaquePart" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret
  :jobject :args
  ((opaque-part :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "opaque" "Ljava/lang/String;" opaque-part)
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "authority" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret :jobject
  :args ((authority :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "authority" "Ljava/lang/String;"
      (dex-invoke-static "Landroid/net/Uri;" "encode"
        "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
        authority
        (dex-const-string "@:")))
    (dex-iput-object this "Landroid/net/Uri$Builder;" "opaque" "Ljava/lang/String;" 0)
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "encodedAuthority" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret
  :jobject :args
  ((authority :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "authority" "Ljava/lang/String;" authority)
    (dex-iput-object this "Landroid/net/Uri$Builder;" "opaque" "Ljava/lang/String;" 0)
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "path" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret :jobject :args
  ((path :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;"
      (dex-invoke-static "Landroid/net/Uri;" "encode"
        "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
        path
        (dex-const-string "/")))
    (dex-iput-object this "Landroid/net/Uri$Builder;" "opaque" "Ljava/lang/String;" 0)
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "encodedPath" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret
  :jobject :args
  ((path :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;" path)
    (dex-iput-object this "Landroid/net/Uri$Builder;" "opaque" "Ljava/lang/String;" 0)
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "appendPath" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret :jobject
  :args ((new-segment :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/net/Uri$Builder;" "appendEncodedPath"
        "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
        (dex-invoke-static "Landroid/net/Uri;" "encode" "(Ljava/lang/String;)Ljava/lang/String;" new-segment)))))
(defjava "Landroid/net/Uri$Builder;" "appendEncodedPath" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret
  :jobject :args
  ((new-segment :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "opaque" "Ljava/lang/String;" 0)
    (if
      (or
        (dex-if-eqz (dex-iget-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;"))
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "isEmpty"
            "()Z")))
      (dex-iput-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;"
        (if
          (dex-if-nez
            (dex-invoke-virtual new-segment "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "/")))
          new-segment
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "/"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              new-segment)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
      (dex-iput-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;"
        (if
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;")
              "Ljava/lang/String;"
              "endsWith"
              "(Ljava/lang/String;)Z"
              (dex-const-string "/")))
          (let
            ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-iget-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;"))
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (if
                (dex-if-nez
                  (dex-invoke-virtual new-segment "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                    (dex-const-string "/")))
                (dex-invoke-virtual new-segment "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 1)
                new-segment))
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
          (let
            ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-iget-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;"))
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (if
                (dex-if-nez
                  (dex-invoke-virtual new-segment "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                    (dex-const-string "/")))
                new-segment
                (let
                  ((%builder-4 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-4 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "/"))
                  (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    new-segment)
                  (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
            (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "query" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret :jobject
  :args ((query :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "query" "Ljava/lang/String;"
      (dex-invoke-static "Landroid/net/Uri;" "encode"
        "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
        query
        (dex-const-string "=&")))
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "encodedQuery" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret
  :jobject :args
  ((query :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "query" "Ljava/lang/String;" query)
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "fragment" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret :jobject
  :args ((fragment :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "fragment" "Ljava/lang/String;"
      (dex-invoke-static "Landroid/net/Uri;" "encode" "(Ljava/lang/String;)Ljava/lang/String;" fragment))
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "encodedFragment" "(Ljava/lang/String;)Landroid/net/Uri$Builder;" :ret
  :jobject :args
  ((fragment :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "fragment" "Ljava/lang/String;" fragment)
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "appendQueryParameter"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/net/Uri$Builder;"
  :ret :jobject
  :args ((key :jstring) (value :jstring))
  :access (:public)
  (block method
    (let
      ((p (let ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-invoke-static "Landroid/net/Uri;" "encode" "(Ljava/lang/String;)Ljava/lang/String;" key)) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "=")) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-invoke-static "Landroid/net/Uri;" "encode" "(Ljava/lang/String;)Ljava/lang/String;" value)) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
      (dex-iput-object this "Landroid/net/Uri$Builder;" "query" "Ljava/lang/String;"
        (if
          (or
            (dex-if-eqz (dex-iget-object this "Landroid/net/Uri$Builder;" "query" "Ljava/lang/String;"))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/net/Uri$Builder;" "query" "Ljava/lang/String;")
                "Ljava/lang/String;"
                "isEmpty"
                "()Z")))
          p
          (let
            ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-iget-object this "Landroid/net/Uri$Builder;" "query" "Ljava/lang/String;"))
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "&"))
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              p)
            (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
      (return-from method this))))
(defjava "Landroid/net/Uri$Builder;" "clearQuery" "()Landroid/net/Uri$Builder;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/Uri$Builder;" "query" "Ljava/lang/String;" 0)
    (return-from method this)))
(defjava "Landroid/net/Uri$Builder;" "build" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (when
        (dex-if-nez (dex-iget-object this "Landroid/net/Uri$Builder;" "scheme" "Ljava/lang/String;"))
        (dex-invoke-virtual
          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-iget-object this "Landroid/net/Uri$Builder;" "scheme" "Ljava/lang/String;"))
          "Ljava/lang/StringBuilder;"
          "append"
          "(C)Ljava/lang/StringBuilder;"
          58))
      (if
        (dex-if-nez (dex-iget-object this "Landroid/net/Uri$Builder;" "opaque" "Ljava/lang/String;"))
        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/net/Uri$Builder;" "opaque" "Ljava/lang/String;"))
        (progn
          (when
            (dex-if-nez (dex-iget-object this "Landroid/net/Uri$Builder;" "authority" "Ljava/lang/String;"))
            (dex-invoke-virtual
              (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "//"))
              "Ljava/lang/StringBuilder;"
              "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-iget-object this "Landroid/net/Uri$Builder;" "authority" "Ljava/lang/String;")))
          (when
            (dex-if-nez (dex-iget-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;"))
            (progn
              (when
                (and
                  (and
                    (dex-if-nez
                      (dex-iget-object this "Landroid/net/Uri$Builder;" "authority" "Ljava/lang/String;"))
                    (not
                      (dex-if-nez
                        (dex-invoke-virtual
                          (dex-iget-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;")
                          "Ljava/lang/String;"
                          "isEmpty"
                          "()Z"))))
                  (not
                    (dex-if-nez
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;")
                        "Ljava/lang/String;"
                        "startsWith"
                        "(Ljava/lang/String;)Z"
                        (dex-const-string "/")))))
                (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 47))
              (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Landroid/net/Uri$Builder;" "path" "Ljava/lang/String;"))))
          (when
            (dex-if-nez (dex-iget-object this "Landroid/net/Uri$Builder;" "query" "Ljava/lang/String;"))
            (dex-invoke-virtual
              (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 63)
              "Ljava/lang/StringBuilder;"
              "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-iget-object this "Landroid/net/Uri$Builder;" "query" "Ljava/lang/String;")))))
      (when
        (dex-if-nez (dex-iget-object this "Landroid/net/Uri$Builder;" "fragment" "Ljava/lang/String;"))
        (dex-invoke-virtual
          (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 35)
          "Ljava/lang/StringBuilder;"
          "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/net/Uri$Builder;" "fragment" "Ljava/lang/String;")))
      (return-from method
        (let
          ((%new-2 (dex-new-instance "Landroid/net/Uri$StringUri;")))
          (dex-invoke-direct %new-2 "Landroid/net/Uri$StringUri;" "<init>" "(Ljava/lang/String;)V"
            (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
          %new-2)))))
(defjava "Landroid/net/Uri$Builder;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/net/Uri$Builder;" "build" "()Landroid/net/Uri;")
        "Landroid/net/Uri;"
        "toString"
        "()Ljava/lang/String;"))))
(defjava-class "Landroid/net/VpnService;" :super "Landroid/app/Service;" :access
  (:public)
  :source "android/net/VpnService.java")
(defjava-field "Landroid/net/VpnService;" "SERVICE_INTERFACE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.net.VpnService"))
(defjava-field "Landroid/net/VpnService;" "SERVICE_META_DATA_SUPPORTS_ALWAYS_ON" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.net.VpnService.SUPPORTS_ALWAYS_ON"))
(defjava "Landroid/net/VpnService;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/app/Service;" "<init>" "()V")))
(defjava "Landroid/net/VpnService;" "prepare" "(Landroid/content/Context;)Landroid/content/Intent;" :ret
  :jobject :args
  ((context :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/net/VpnService;" "protect" "(I)Z" :ret :jboolean :args
  ((socket :jint))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/net/VpnService;" "protect" "(Ljava/net/Socket;)Z" :ret :jboolean :args
  ((socket :jobject))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/net/VpnService;" "protect" "(Ljava/net/DatagramSocket;)Z" :ret :jboolean :args
  ((socket :jobject))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/net/VpnService;" "addAddress" "(Ljava/net/InetAddress;I)Z" :ret :jboolean :args
  ((address :jobject) (prefix-length :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/VpnService;" "removeAddress" "(Ljava/net/InetAddress;I)Z" :ret :jboolean :args
  ((address :jobject) (prefix-length :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/VpnService;" "setUnderlyingNetworks" "([Landroid/net/Network;)Z" :ret :jboolean :args
  ((networks :jarray))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/net/VpnService;" "isAlwaysOn" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/net/VpnService;" "isLockdownEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/net/VpnService;" "onBind" "(Landroid/content/Intent;)Landroid/os/IBinder;" :ret :jobject
  :args ((intent :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/VpnService;" "onRevoke" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/net/VpnService;" "stopSelf" "()V")))
(defjava-class "Landroid/net/VpnService$Builder;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/net/VpnService.java"
  :outer "Landroid/net/VpnService;")
(defjava-field "Landroid/net/VpnService$Builder;" "this$0" "Landroid/net/VpnService;" :type :jobject :access
  (:final :synthetic))
(defjava-field "Landroid/net/VpnService$Builder;" "session" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/net/VpnService$Builder;" "mtu" "I" :type :jint :access (:private))
(defjava-field "Landroid/net/VpnService$Builder;" "blocking" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/net/VpnService$Builder;" "metered" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/net/VpnService$Builder;" "addresses" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/net/VpnService$Builder;" "routes" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/net/VpnService$Builder;" "dns" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/net/VpnService$Builder;" "domains" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/net/VpnService$Builder;" "allowed" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/net/VpnService$Builder;" "disallowed" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/net/VpnService$Builder;" "<init>" "(Landroid/net/VpnService;)V" :ret :void :args
  ((%outer :jobject))
  :access (:public :constructor)
  (block method
    (dex-iput-object this "Landroid/net/VpnService$Builder;" "this$0" "Landroid/net/VpnService;" %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/net/VpnService$Builder;" "mtu" "I" 1500)
    (dex-iput-boolean this "Landroid/net/VpnService$Builder;" "metered" "Z" 1)
    (dex-iput-object this "Landroid/net/VpnService$Builder;" "addresses" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/net/VpnService$Builder;" "routes" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/net/VpnService$Builder;" "dns" "Ljava/util/ArrayList;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))
    (dex-iput-object this "Landroid/net/VpnService$Builder;" "domains" "Ljava/util/ArrayList;"
      (let
        ((%new-4 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-4))
    (dex-iput-object this "Landroid/net/VpnService$Builder;" "allowed" "Ljava/util/ArrayList;"
      (let
        ((%new-5 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-5 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-5))
    (dex-iput-object this "Landroid/net/VpnService$Builder;" "disallowed" "Ljava/util/ArrayList;"
      (let
        ((%new-6 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-6 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-6))))
(defjava "Landroid/net/VpnService$Builder;" "setSession" "(Ljava/lang/String;)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((session :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/VpnService$Builder;" "session" "Ljava/lang/String;" session)
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "setConfigureIntent"
  "(Landroid/app/PendingIntent;)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((intent :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "setMtu" "(I)Landroid/net/VpnService$Builder;" :ret :jobject :args
  ((mtu :jint))
  :access (:public)
  (block method
    (when
      (dex-if-lez mtu)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Bad mtu"))
          %new-1)))
    (dex-iput this "Landroid/net/VpnService$Builder;" "mtu" "I" mtu)
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "addAddress"
  "(Ljava/net/InetAddress;I)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((address :jobject) (prefix-length :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/net/VpnService$Builder;" "addresses" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual address "Ljava/net/InetAddress;" "getHostAddress" "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "/"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          prefix-length)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "addAddress"
  "(Ljava/lang/String;I)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((address :jstring) (prefix-length :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/net/VpnService$Builder;" "addresses" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          address)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "/"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          prefix-length)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "addRoute"
  "(Ljava/net/InetAddress;I)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((address :jobject) (prefix-length :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/net/VpnService$Builder;" "routes" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual address "Ljava/net/InetAddress;" "getHostAddress" "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "/"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          prefix-length)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "addRoute" "(Ljava/lang/String;I)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((address :jstring) (prefix-length :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/net/VpnService$Builder;" "routes" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          address)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "/"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          prefix-length)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "addDnsServer"
  "(Ljava/net/InetAddress;)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((address :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/net/VpnService$Builder;" "dns" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (dex-invoke-virtual address "Ljava/net/InetAddress;" "getHostAddress" "()Ljava/lang/String;"))
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "addDnsServer"
  "(Ljava/lang/String;)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((address :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/net/VpnService$Builder;" "dns" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      address)
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "addSearchDomain"
  "(Ljava/lang/String;)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((domain :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/net/VpnService$Builder;" "domains" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      domain)
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "allowFamily" "(I)Landroid/net/VpnService$Builder;" :ret :jobject
  :args ((family :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "allowBypass" "()Landroid/net/VpnService$Builder;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "setBlocking" "(Z)Landroid/net/VpnService$Builder;" :ret :jobject
  :args ((blocking :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/net/VpnService$Builder;" "blocking" "Z" blocking)
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "setUnderlyingNetworks"
  "([Landroid/net/Network;)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((networks :jarray))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "setMetered" "(Z)Landroid/net/VpnService$Builder;" :ret :jobject
  :args ((is-metered :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/net/VpnService$Builder;" "metered" "Z" is-metered)
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "addAllowedApplication"
  "(Ljava/lang/String;)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((package-name :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/net/VpnService$Builder;" "allowed" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      package-name)
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "addDisallowedApplication"
  "(Ljava/lang/String;)Landroid/net/VpnService$Builder;"
  :ret :jobject
  :args ((package-name :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/net/VpnService$Builder;" "disallowed" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      package-name)
    (return-from method this)))
(defjava "Landroid/net/VpnService$Builder;" "establish" "()Landroid/os/ParcelFileDescriptor;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/net/http/HttpResponseCache;" :super "Ljava/net/ResponseCache;" :interfaces
  ("Ljava/io/Closeable;")
  :access (:public :final)
  :source "android/net/http/HttpResponseCache.java")
(defjava-field "Landroid/net/http/HttpResponseCache;" "directory" "Ljava/io/File;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/net/http/HttpResponseCache;" "maxSize" "J" :type :jlong :access (:private :final))
(defjava-field "Landroid/net/http/HttpResponseCache;" "requestCount" "I" :type :jint :access (:private))
(defjava-field "Landroid/net/http/HttpResponseCache;" "networkCount" "I" :type :jint :access (:private))
(defjava "Landroid/net/http/HttpResponseCache;" "<init>" "(Ljava/io/File;J)V" :ret :void :args
  ((directory :jobject) (max-size :jlong))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/net/ResponseCache;" "<init>" "()V")
    (dex-iput-object this "Landroid/net/http/HttpResponseCache;" "directory" "Ljava/io/File;" directory)
    (dex-iput-wide this "Landroid/net/http/HttpResponseCache;" "maxSize" "J" max-size)))
(defjava "Landroid/net/http/HttpResponseCache;" "getInstalled" "()Landroid/net/http/HttpResponseCache;" :ret
  :jobject :args
  ()
  :access (:public :static)
  (let
    ((c 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-invoke-static "Ljava/net/ResponseCache;" "getDefault" "()Ljava/net/ResponseCache;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/net/http/HttpResponseCache;"))
              (progn (setq c (dex-check-cast "Landroid/net/http/HttpResponseCache;" %object-1)) t)))
          c
          0)))))
(defjava "Landroid/net/http/HttpResponseCache;" "install"
  "(Ljava/io/File;J)Landroid/net/http/HttpResponseCache;"
  :ret :jobject
  :args ((directory :jobject) (max-size :jlong))
  :access (:public :static :synchronized)
  (block method
    (let
      ((installed (dex-invoke-static "Landroid/net/http/HttpResponseCache;" "getInstalled" "()Landroid/net/http/HttpResponseCache;")))
      (when
        (and
          (and
            (dex-if-nez installed)
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object installed "Landroid/net/http/HttpResponseCache;" "directory" "Ljava/io/File;")
                "Ljava/io/File;"
                "equals"
                "(Ljava/lang/Object;)Z"
                directory)))
          (dex-if-eqz
            (dex-cmp-long
              (dex-iget-wide installed "Landroid/net/http/HttpResponseCache;" "maxSize" "J")
              max-size)))
        (return-from method installed))
      (when
        (and
          (not (dex-if-nez (dex-invoke-virtual directory "Ljava/io/File;" "isDirectory" "()Z")))
          (not (dex-if-nez (dex-invoke-virtual directory "Ljava/io/File;" "mkdirs" "()Z"))))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/io/IOException;")))
            (dex-invoke-direct %new-2 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "cannot create "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  directory)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (let
        ((cache (let ((%new-3 (dex-new-instance "Landroid/net/http/HttpResponseCache;"))) (dex-invoke-direct %new-3 "Landroid/net/http/HttpResponseCache;" "<init>" "(Ljava/io/File;J)V" directory max-size) %new-3)))
        (dex-invoke-static "Ljava/net/ResponseCache;" "setDefault" "(Ljava/net/ResponseCache;)V" cache)
        (return-from method cache)))))
(defjava "Landroid/net/http/HttpResponseCache;" "get"
  "(Ljava/net/URI;Ljava/lang/String;Ljava/util/Map;)Ljava/net/CacheResponse;"
  :ret :jobject
  :args ((uri :jobject) (request-method :jstring) (request-headers :jobject))
  :access (:public :synchronized)
  (block method
    (dex-iput this "Landroid/net/http/HttpResponseCache;" "requestCount" "I"
      (dex-add-int (dex-iget this "Landroid/net/http/HttpResponseCache;" "requestCount" "I") 1))
    (dex-iput this "Landroid/net/http/HttpResponseCache;" "networkCount" "I"
      (dex-add-int (dex-iget this "Landroid/net/http/HttpResponseCache;" "networkCount" "I") 1))
    (return-from method 0)))
(defjava "Landroid/net/http/HttpResponseCache;" "put"
  "(Ljava/net/URI;Ljava/net/URLConnection;)Ljava/net/CacheRequest;"
  :ret :jobject
  :args ((uri :jobject) (url-connection :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/http/HttpResponseCache;" "size" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/net/http/HttpResponseCache;" "maxSize" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/net/http/HttpResponseCache;" "maxSize" "J"))))
(defjava "Landroid/net/http/HttpResponseCache;" "flush" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/net/http/HttpResponseCache;" "getNetworkCount" "()I" :ret :jint :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method (dex-iget this "Landroid/net/http/HttpResponseCache;" "networkCount" "I"))))
(defjava "Landroid/net/http/HttpResponseCache;" "getHitCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/http/HttpResponseCache;" "getRequestCount" "()I" :ret :jint :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method (dex-iget this "Landroid/net/http/HttpResponseCache;" "requestCount" "I"))))
(defjava "Landroid/net/http/HttpResponseCache;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-eq
        (dex-invoke-static "Ljava/net/ResponseCache;" "getDefault" "()Ljava/net/ResponseCache;")
        this)
      (dex-invoke-static "Ljava/net/ResponseCache;" "setDefault" "(Ljava/net/ResponseCache;)V" 0))))
(defjava "Landroid/net/http/HttpResponseCache;" "delete" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/net/http/HttpResponseCache;" "close" "()V")))
(defjava-class "Landroid/net/http/SslCertificate;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/net/http/SslCertificate.java")
(defjava-field "Landroid/net/http/SslCertificate;" "issuedTo" "Landroid/net/http/SslCertificate$DName;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/net/http/SslCertificate;" "issuedBy" "Landroid/net/http/SslCertificate$DName;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/net/http/SslCertificate;" "notBefore" "Ljava/util/Date;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/net/http/SslCertificate;" "notAfter" "Ljava/util/Date;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/net/http/SslCertificate;" "certificate" "Ljava/security/cert/X509Certificate;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/net/http/SslCertificate;" "<init>" "(Ljava/security/cert/X509Certificate;)V" :ret :void
  :args ((certificate :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/net/http/SslCertificate;" "certificate"
      "Ljava/security/cert/X509Certificate;"
      certificate)
    (dex-iput-object this "Landroid/net/http/SslCertificate;" "issuedTo"
      "Landroid/net/http/SslCertificate$DName;"
      (let
        ((%new-1 (dex-new-instance "Landroid/net/http/SslCertificate$DName;")))
        (dex-invoke-direct %new-1 "Landroid/net/http/SslCertificate$DName;" "<init>"
          "(Landroid/net/http/SslCertificate;Ljava/lang/String;)V"
          this
          (dex-invoke-virtual
            (dex-invoke-virtual certificate "Ljava/security/cert/X509Certificate;" "getSubjectX500Principal"
              "()Ljavax/security/auth/x500/X500Principal;")
            "Ljavax/security/auth/x500/X500Principal;"
            "getName"
            "()Ljava/lang/String;"))
        %new-1))
    (dex-iput-object this "Landroid/net/http/SslCertificate;" "issuedBy"
      "Landroid/net/http/SslCertificate$DName;"
      (let
        ((%new-2 (dex-new-instance "Landroid/net/http/SslCertificate$DName;")))
        (dex-invoke-direct %new-2 "Landroid/net/http/SslCertificate$DName;" "<init>"
          "(Landroid/net/http/SslCertificate;Ljava/lang/String;)V"
          this
          (dex-invoke-virtual
            (dex-invoke-virtual certificate "Ljava/security/cert/X509Certificate;" "getIssuerX500Principal"
              "()Ljavax/security/auth/x500/X500Principal;")
            "Ljavax/security/auth/x500/X500Principal;"
            "getName"
            "()Ljava/lang/String;"))
        %new-2))
    (dex-iput-object this "Landroid/net/http/SslCertificate;" "notBefore" "Ljava/util/Date;"
      (dex-invoke-virtual certificate "Ljava/security/cert/X509Certificate;" "getNotBefore"
        "()Ljava/util/Date;"))
    (dex-iput-object this "Landroid/net/http/SslCertificate;" "notAfter" "Ljava/util/Date;"
      (dex-invoke-virtual certificate "Ljava/security/cert/X509Certificate;" "getNotAfter" "()Ljava/util/Date;"))))
(defjava "Landroid/net/http/SslCertificate;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((issued-to :jstring) (issued-by :jstring) (valid-not-before :jstring) (valid-not-after :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/net/http/SslCertificate;" "certificate"
      "Ljava/security/cert/X509Certificate;"
      0)
    (dex-iput-object this "Landroid/net/http/SslCertificate;" "issuedTo"
      "Landroid/net/http/SslCertificate$DName;"
      (let
        ((%new-1 (dex-new-instance "Landroid/net/http/SslCertificate$DName;")))
        (dex-invoke-direct %new-1 "Landroid/net/http/SslCertificate$DName;" "<init>"
          "(Landroid/net/http/SslCertificate;Ljava/lang/String;)V"
          this
          issued-to)
        %new-1))
    (dex-iput-object this "Landroid/net/http/SslCertificate;" "issuedBy"
      "Landroid/net/http/SslCertificate$DName;"
      (let
        ((%new-2 (dex-new-instance "Landroid/net/http/SslCertificate$DName;")))
        (dex-invoke-direct %new-2 "Landroid/net/http/SslCertificate$DName;" "<init>"
          "(Landroid/net/http/SslCertificate;Ljava/lang/String;)V"
          this
          issued-by)
        %new-2))
    (dex-iput-object this "Landroid/net/http/SslCertificate;" "notBefore" "Ljava/util/Date;" 0)
    (dex-iput-object this "Landroid/net/http/SslCertificate;" "notAfter" "Ljava/util/Date;" 0)))
(defjava "Landroid/net/http/SslCertificate;" "getValidNotBeforeDate" "()Ljava/util/Date;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/http/SslCertificate;" "notBefore" "Ljava/util/Date;"))))
(defjava "Landroid/net/http/SslCertificate;" "getValidNotAfterDate" "()Ljava/util/Date;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/http/SslCertificate;" "notAfter" "Ljava/util/Date;"))))
(defjava "Landroid/net/http/SslCertificate;" "getIssuedTo" "()Landroid/net/http/SslCertificate$DName;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/http/SslCertificate;" "issuedTo"
        "Landroid/net/http/SslCertificate$DName;"))))
(defjava "Landroid/net/http/SslCertificate;" "getIssuedBy" "()Landroid/net/http/SslCertificate$DName;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/http/SslCertificate;" "issuedBy"
        "Landroid/net/http/SslCertificate$DName;"))))
(defjava "Landroid/net/http/SslCertificate;" "getX509Certificate" "()Ljava/security/cert/X509Certificate;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/http/SslCertificate;" "certificate"
        "Ljava/security/cert/X509Certificate;"))))
(defjava "Landroid/net/http/SslCertificate;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "Issued to: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/net/http/SslCertificate;" "issuedTo"
              "Landroid/net/http/SslCertificate$DName;")
            "Landroid/net/http/SslCertificate$DName;"
            "getDName"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string (dex-utf16 59 10 73 115 115 117 101 100 32 98 121 58 32)))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/net/http/SslCertificate;" "issuedBy"
              "Landroid/net/http/SslCertificate$DName;")
            "Landroid/net/http/SslCertificate$DName;"
            "getDName"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string (dex-utf16 59 10)))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/net/http/SslCertificate$DName;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/net/http/SslCertificate.java"
  :outer "Landroid/net/http/SslCertificate;")
(defjava-field "Landroid/net/http/SslCertificate$DName;" "this$0" "Landroid/net/http/SslCertificate;" :type
  :jobject :access
  (:final :synthetic))
(defjava-field "Landroid/net/http/SslCertificate$DName;" "dn" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/net/http/SslCertificate$DName;" "cn" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/net/http/SslCertificate$DName;" "o" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/net/http/SslCertificate$DName;" "u" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/net/http/SslCertificate$DName;" "<init>"
  "(Landroid/net/http/SslCertificate;Ljava/lang/String;)V"
  :ret :void
  :args ((%outer :jobject) (d-name :jstring))
  :access (:public :constructor)
  (block method
    (dex-iput-object this "Landroid/net/http/SslCertificate$DName;" "this$0"
      "Landroid/net/http/SslCertificate;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/net/http/SslCertificate$DName;" "dn" "Ljava/lang/String;"
      (if (dex-if-nez d-name) d-name (dex-const-string "")))
    (let
      ((c (dex-const-string "")))
      (let
        ((org (dex-const-string "")))
        (let
          ((unit (dex-const-string "")))
          (let
            ((%array-9 (dex-invoke-virtual (dex-iget-object this "Landroid/net/http/SslCertificate$DName;" "dn" "Ljava/lang/String;") "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string ",")))
              (%i-10 0)
              (part 0))
            (block break-1
              (loop
                (unless (dex-if-lt %i-10 (dex-array-length %array-9)) (return-from break-1))
                (setq part (dex-aget-object %array-9 %i-10))
                (block continue-2
                  (let
                    ((kv (dex-invoke-virtual (dex-invoke-virtual part "Ljava/lang/String;" "trim" "()Ljava/lang/String;") "Ljava/lang/String;" "split" "(Ljava/lang/String;I)[Ljava/lang/String;" (dex-const-string "=") 2)))
                    (when (dex-if-ne (dex-array-length kv) 2) (return-from continue-2))
                    (block break-3
                      (let
                        ((%switch-4 (dex-invoke-virtual (dex-invoke-virtual (dex-aget-object kv 0) "Ljava/lang/String;" "trim" "()Ljava/lang/String;") "Ljava/lang/String;" "toUpperCase" "()Ljava/lang/String;")))
                        (tagbody
                          (dex-string-switch %switch-4
                            (("CN") case-5)
                            (("O") case-6)
                            (("OU") case-7)
                            (:default case-8))
                          case-5
                          (setq c
                            (dex-invoke-virtual
                              (dex-aget-object kv 1)
                              "Ljava/lang/String;"
                              "trim"
                              "()Ljava/lang/String;"))
                          (return-from break-3)
                          case-6
                          (setq org
                            (dex-invoke-virtual
                              (dex-aget-object kv 1)
                              "Ljava/lang/String;"
                              "trim"
                              "()Ljava/lang/String;"))
                          (return-from break-3)
                          case-7
                          (setq unit
                            (dex-invoke-virtual
                              (dex-aget-object kv 1)
                              "Ljava/lang/String;"
                              "trim"
                              "()Ljava/lang/String;"))
                          (return-from break-3)
                          case-8
                          (return-from break-3))))))
                (setq %i-10 (dex-add-int %i-10 1)))))
          (dex-iput-object this "Landroid/net/http/SslCertificate$DName;" "cn" "Ljava/lang/String;" c)
          (dex-iput-object this "Landroid/net/http/SslCertificate$DName;" "o" "Ljava/lang/String;" org)
          (dex-iput-object this "Landroid/net/http/SslCertificate$DName;" "u" "Ljava/lang/String;" unit))))))
(defjava "Landroid/net/http/SslCertificate$DName;" "getDName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/http/SslCertificate$DName;" "dn" "Ljava/lang/String;"))))
(defjava "Landroid/net/http/SslCertificate$DName;" "getCName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/http/SslCertificate$DName;" "cn" "Ljava/lang/String;"))))
(defjava "Landroid/net/http/SslCertificate$DName;" "getOName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/http/SslCertificate$DName;" "o" "Ljava/lang/String;"))))
(defjava "Landroid/net/http/SslCertificate$DName;" "getUName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/http/SslCertificate$DName;" "u" "Ljava/lang/String;"))))
(defjava-class "Landroid/net/http/SslError;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/net/http/SslError.java")
(defjava-field "Landroid/net/http/SslError;" "SSL_NOTYETVALID" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/net/http/SslError;" "SSL_EXPIRED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/http/SslError;" "SSL_IDMISMATCH" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/net/http/SslError;" "SSL_UNTRUSTED" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/net/http/SslError;" "SSL_DATE_INVALID" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/net/http/SslError;" "SSL_INVALID" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/net/http/SslError;" "error" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/net/http/SslError;" "url" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/net/http/SslError;" "<init>" "(ILjava/security/cert/X509Certificate;Ljava/lang/String;)V"
  :ret :void
  :args ((error :jint) (certificate :jobject) (url :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/net/http/SslError;" "error" "I" error)
    (dex-iput-object this "Landroid/net/http/SslError;" "url" "Ljava/lang/String;" url)))
(defjava "Landroid/net/http/SslError;" "getPrimaryError" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/net/http/SslError;" "error" "I"))))
(defjava "Landroid/net/http/SslError;" "getUrl" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/net/http/SslError;" "url" "Ljava/lang/String;"))))
(defjava "Landroid/net/http/SslError;" "hasError" "(I)Z" :ret :jboolean :args
  ((error :jint))
  :access (:public)
  (block method
    (return-from method (b2i (dex-if-eq (dex-iget this "Landroid/net/http/SslError;" "error" "I") error)))))
(defjava-class "Landroid/net/http/X509TrustManagerExtensions;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/net/http/X509TrustManagerExtensions.java")
(defjava-field "Landroid/net/http/X509TrustManagerExtensions;" "tm" "Ljavax/net/ssl/X509TrustManager;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/net/http/X509TrustManagerExtensions;" "<init>" "(Ljavax/net/ssl/X509TrustManager;)V" :ret
  :void :args
  ((tm :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz tm)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "tm cannot be null"))
          %new-1)))
    (dex-iput-object this "Landroid/net/http/X509TrustManagerExtensions;" "tm"
      "Ljavax/net/ssl/X509TrustManager;"
      tm)))
(defjava "Landroid/net/http/X509TrustManagerExtensions;" "checkServerTrusted"
  "([Ljava/security/cert/X509Certificate;Ljava/lang/String;Ljava/lang/String;)Ljava/util/List;"
  :ret :jobject
  :args ((chain :jarray) (auth-type :jstring) (host :jstring))
  :access (:public)
  (block method
    (dex-invoke-interface
      (dex-iget-object this "Landroid/net/http/X509TrustManagerExtensions;" "tm"
        "Ljavax/net/ssl/X509TrustManager;")
      "Ljavax/net/ssl/X509TrustManager;"
      "checkServerTrusted"
      "([Ljava/security/cert/X509Certificate;Ljava/lang/String;)V"
      chain
      auth-type)
    (return-from method
      (dex-invoke-static "Ljava/util/Arrays;" "asList" "([Ljava/lang/Object;)Ljava/util/List;" chain))))
(defjava "Landroid/net/http/X509TrustManagerExtensions;" "isUserAddedCertificate"
  "(Ljava/security/cert/X509Certificate;)Z"
  :ret :jboolean
  :args ((cert :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/http/X509TrustManagerExtensions;" "isSameTrustConfiguration"
  "(Ljava/lang/String;Ljava/lang/String;)Z"
  :ret :jboolean
  :args ((hostname1 :jstring) (hostname2 :jstring))
  :access (:public)
  (block method (return-from method 1)))
(defjava-class "Landroid/net/nsd/NsdManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/net/nsd/NsdManager.java")
(defjava-field "Landroid/net/nsd/NsdManager;" "PROTOCOL_DNS_SD" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/nsd/NsdManager;" "FAILURE_INTERNAL_ERROR" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/net/nsd/NsdManager;" "FAILURE_ALREADY_ACTIVE" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/net/nsd/NsdManager;" "FAILURE_MAX_LIMIT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/net/nsd/NsdManager;" "FAILURE_OPERATION_NOT_RUNNING" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/net/nsd/NsdManager;" "FAILURE_BAD_PARAMETERS" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/net/nsd/NsdManager;" "ACTION_NSD_STATE_CHANGED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.net.nsd.STATE_CHANGED"))
(defjava-field "Landroid/net/nsd/NsdManager;" "EXTRA_NSD_STATE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "nsd_state"))
(defjava-field "Landroid/net/nsd/NsdManager;" "NSD_STATE_DISABLED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/nsd/NsdManager;" "NSD_STATE_ENABLED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/net/nsd/NsdManager;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava "Landroid/net/nsd/NsdManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/net/nsd/NsdManager;" "handler" "Landroid/os/Handler;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
          (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
        %new-1))))
(defjava "Landroid/net/nsd/NsdManager;" "registerService"
  "(Landroid/net/nsd/NsdServiceInfo;ILandroid/net/nsd/NsdManager$RegistrationListener;)V"
  :ret :void
  :args ((service-info :jobject) (protocol-type :jint) (listener :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz
          (dex-invoke-virtual service-info "Landroid/net/nsd/NsdServiceInfo;" "getServiceName"
            "()Ljava/lang/String;"))
        (dex-if-nez
          (dex-invoke-virtual
            (dex-invoke-virtual service-info "Landroid/net/nsd/NsdServiceInfo;" "getServiceName"
              "()Ljava/lang/String;")
            "Ljava/lang/String;"
            "isEmpty"
            "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Service name cannot be empty"))
          %new-1)))
    (when
      (or
        (dex-if-eqz
          (dex-invoke-virtual service-info "Landroid/net/nsd/NsdServiceInfo;" "getServiceType"
            "()Ljava/lang/String;"))
        (dex-if-nez
          (dex-invoke-virtual
            (dex-invoke-virtual service-info "Landroid/net/nsd/NsdServiceInfo;" "getServiceType"
              "()Ljava/lang/String;")
            "Ljava/lang/String;"
            "isEmpty"
            "()Z")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Service type cannot be empty"))
          %new-2)))
    (when
      (dex-if-lez (dex-invoke-virtual service-info "Landroid/net/nsd/NsdServiceInfo;" "getPort" "()I"))
      (dex-throw
        (let
          ((%new-3 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-3 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Invalid port number"))
          %new-3)))
    (when
      (dex-if-ne protocol-type (dex-sget "Landroid/net/nsd/NsdManager;" "PROTOCOL_DNS_SD" "I"))
      (dex-throw
        (let
          ((%new-4 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-4 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Unsupported protocol"))
          %new-4)))
    (when
      (dex-if-eqz listener)
      (dex-throw
        (let
          ((%new-5 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-5 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "listener cannot be null"))
          %new-5)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/net/nsd/NsdManager;" "handler" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "post"
      "(Ljava/lang/Runnable;)Z"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/net/nsd/NsdManager;" "lambda$registerService$0"
          "(Landroid/net/nsd/NsdManager$RegistrationListener;Landroid/net/nsd/NsdServiceInfo;)V")
        listener
        service-info))))
(defjava "Landroid/net/nsd/NsdManager;" "unregisterService"
  "(Landroid/net/nsd/NsdManager$RegistrationListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz listener)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "listener cannot be null"))
          %new-1)))
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "listener not registered"))
        %new-2))))
(defjava "Landroid/net/nsd/NsdManager;" "lambda$registerService$0"
  "(Landroid/net/nsd/NsdManager$RegistrationListener;Landroid/net/nsd/NsdServiceInfo;)V"
  :ret :void
  :args ((listener :jobject) (service-info :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface listener "Landroid/net/nsd/NsdManager$RegistrationListener;" "onRegistrationFailed"
      "(Landroid/net/nsd/NsdServiceInfo;I)V"
      service-info
      (dex-sget "Landroid/net/nsd/NsdManager;" "FAILURE_INTERNAL_ERROR" "I"))))
(defjava-class "Landroid/net/nsd/NsdManager$RegistrationListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/net/nsd/NsdManager.java"
  :outer "Landroid/net/nsd/NsdManager;")
(defjava "Landroid/net/nsd/NsdManager$RegistrationListener;" "onRegistrationFailed"
  "(Landroid/net/nsd/NsdServiceInfo;I)V"
  :ret :void
  :args ((service-info :jobject) (error-code :jint))
  :access (:public :abstract))
(defjava "Landroid/net/nsd/NsdManager$RegistrationListener;" "onUnregistrationFailed"
  "(Landroid/net/nsd/NsdServiceInfo;I)V"
  :ret :void
  :args ((service-info :jobject) (error-code :jint))
  :access (:public :abstract))
(defjava "Landroid/net/nsd/NsdManager$RegistrationListener;" "onServiceRegistered"
  "(Landroid/net/nsd/NsdServiceInfo;)V"
  :ret :void
  :args ((service-info :jobject))
  :access (:public :abstract))
(defjava "Landroid/net/nsd/NsdManager$RegistrationListener;" "onServiceUnregistered"
  "(Landroid/net/nsd/NsdServiceInfo;)V"
  :ret :void
  :args ((service-info :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/net/nsd/NsdServiceInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/net/nsd/NsdServiceInfo.java")
(defjava-field "Landroid/net/nsd/NsdServiceInfo;" "serviceName" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/net/nsd/NsdServiceInfo;" "serviceType" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/net/nsd/NsdServiceInfo;" "host" "Ljava/net/InetAddress;" :type :jobject :access
  (:private))
(defjava-field "Landroid/net/nsd/NsdServiceInfo;" "port" "I" :type :jint :access (:private))
(defjava-field "Landroid/net/nsd/NsdServiceInfo;" "attributes" "Ljava/util/HashMap;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/net/nsd/NsdServiceInfo;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/net/nsd/NsdServiceInfo;" "attributes" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "getServiceName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/nsd/NsdServiceInfo;" "serviceName" "Ljava/lang/String;"))))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "setServiceName" "(Ljava/lang/String;)V" :ret :void :args
  ((s :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/nsd/NsdServiceInfo;" "serviceName" "Ljava/lang/String;" s)))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "getServiceType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/nsd/NsdServiceInfo;" "serviceType" "Ljava/lang/String;"))))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "setServiceType" "(Ljava/lang/String;)V" :ret :void :args
  ((s :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/net/nsd/NsdServiceInfo;" "serviceType" "Ljava/lang/String;" s)))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "getHost" "()Ljava/net/InetAddress;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/net/nsd/NsdServiceInfo;" "host" "Ljava/net/InetAddress;"))))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "setHost" "(Ljava/net/InetAddress;)V" :ret :void :args
  ((s :jobject))
  :access (:public)
  (block method (dex-iput-object this "Landroid/net/nsd/NsdServiceInfo;" "host" "Ljava/net/InetAddress;" s)))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "getPort" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/net/nsd/NsdServiceInfo;" "port" "I"))))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "setPort" "(I)V" :ret :void :args
  ((p :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/net/nsd/NsdServiceInfo;" "port" "I" p)))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "setAttribute" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void
  :args ((key :jstring) (value :jstring))
  :access (:public)
  (block method
    (when
      (or
        (or (dex-if-eqz key) (dex-if-nez (dex-invoke-virtual key "Ljava/lang/String;" "isEmpty" "()Z")))
        (dex-if-nez
          (dex-invoke-virtual key "Ljava/lang/String;" "contains" "(Ljava/lang/CharSequence;)Z"
            (dex-const-string "="))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Invalid attribute key "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                key)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-check-cast "[B"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/net/nsd/NsdServiceInfo;" "attributes" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        key
        (if
          (dex-if-nez value)
          (dex-invoke-virtual value "Ljava/lang/String;" "getBytes" "(Ljava/nio/charset/Charset;)[B"
            (dex-sget-object "Ljava/nio/charset/StandardCharsets;" "UTF_8" "Ljava/nio/charset/Charset;"))
          0)))))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "removeAttribute" "(Ljava/lang/String;)V" :ret :void :args
  ((key :jstring))
  :access (:public)
  (block method
    (dex-check-cast "[B"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/net/nsd/NsdServiceInfo;" "attributes" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "remove"
        "(Ljava/lang/Object;)Ljava/lang/Object;"
        key))))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "getAttributes" "()Ljava/util/Map;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Collections;" "unmodifiableMap" "(Ljava/util/Map;)Ljava/util/Map;"
        (dex-iget-object this "Landroid/net/nsd/NsdServiceInfo;" "attributes" "Ljava/util/HashMap;")))))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "name: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/net/nsd/NsdServiceInfo;" "serviceName" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", type: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/net/nsd/NsdServiceInfo;" "serviceType" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", host: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/net/nsd/NsdServiceInfo;" "host" "Ljava/net/InetAddress;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", port: "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/net/nsd/NsdServiceInfo;" "port" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/net/nsd/NsdServiceInfo;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/net/nsd/NsdServiceInfo;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/net/nsd/NsdServiceInfo$1;")))
        (dex-invoke-direct %new-1 "Landroid/net/nsd/NsdServiceInfo$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/net/nsd/NsdServiceInfo$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/net/nsd/NsdServiceInfo.java")
(defjava "Landroid/net/nsd/NsdServiceInfo$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/nsd/NsdServiceInfo$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/net/nsd/NsdServiceInfo;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/net/nsd/NsdServiceInfo;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/net/nsd/NsdServiceInfo$1;" "newArray" "(I)[Landroid/net/nsd/NsdServiceInfo;" :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/net/nsd/NsdServiceInfo;" size))))
(defjava-class "Landroid/net/ssl/SSLSockets;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/net/ssl/SSLSockets.java")
(defjava "Landroid/net/ssl/SSLSockets;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/ssl/SSLSockets;" "isSupportedSocket" "(Ljavax/net/ssl/SSLSocket;)Z" :ret :jboolean :args
  ((socket :jobject))
  :access (:public :static)
  (block method (return-from method (b2i (dex-if-nez socket)))))
(defjava "Landroid/net/ssl/SSLSockets;" "setUseSessionTickets" "(Ljavax/net/ssl/SSLSocket;Z)V" :ret :void :args
  ((socket :jobject) (use-session-tickets :jboolean))
  :access (:public :static)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-static "Landroid/net/ssl/SSLSockets;" "isSupportedSocket" "(Ljavax/net/ssl/SSLSocket;)Z"
            socket)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Socket is not a supported socket."))
          %new-1)))))
(defjava-class "Landroid/net/wifi/WifiInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/net/TransportInfo;" "Landroid/os/Parcelable;")
  :access (:public)
  :source "android/net/wifi/WifiInfo.java")
(defjava-field "Landroid/net/wifi/WifiInfo;" "LINK_SPEED_UNITS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "Mbps"))
(defjava-field "Landroid/net/wifi/WifiInfo;" "FREQUENCY_UNITS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "MHz"))
(defjava-field "Landroid/net/wifi/WifiInfo;" "LINK_SPEED_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/net/wifi/WifiInfo;" "INVALID_RSSI" "I" :type :jint :access
  (:static :final)
  :value -127)
(defjava-field "Landroid/net/wifi/WifiInfo;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/net/wifi/WifiInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/wifi/WifiInfo;" "getSSID" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string "<unknown ssid>"))))
(defjava "Landroid/net/wifi/WifiInfo;" "getBSSID" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/wifi/WifiInfo;" "getRssi" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/net/wifi/WifiInfo;" "INVALID_RSSI" "I"))))
(defjava "Landroid/net/wifi/WifiInfo;" "getLinkSpeed" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/net/wifi/WifiInfo;" "LINK_SPEED_UNKNOWN" "I"))))
(defjava "Landroid/net/wifi/WifiInfo;" "getFrequency" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method -1)))
(defjava "Landroid/net/wifi/WifiInfo;" "getMacAddress" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-const-string "02:00:00:00:00:00"))))
(defjava "Landroid/net/wifi/WifiInfo;" "getIpAddress" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/wifi/WifiInfo;" "getNetworkId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method -1)))
(defjava "Landroid/net/wifi/WifiInfo;" "getHiddenSSID" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/wifi/WifiInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/wifi/WifiInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/net/wifi/WifiInfo;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/net/wifi/WifiInfo;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/net/wifi/WifiInfo$1;")))
        (dex-invoke-direct %new-1 "Landroid/net/wifi/WifiInfo$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/net/wifi/WifiInfo$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/net/wifi/WifiInfo.java")
(defjava "Landroid/net/wifi/WifiInfo$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/wifi/WifiInfo$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/net/wifi/WifiInfo;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/net/wifi/WifiInfo;")))
        (dex-invoke-direct %new-1 "Landroid/net/wifi/WifiInfo;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/net/wifi/WifiInfo$1;" "newArray" "(I)[Landroid/net/wifi/WifiInfo;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/net/wifi/WifiInfo;" size))))
(defjava-class "Landroid/net/wifi/WifiManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/net/wifi/WifiManager.java")
(defjava-field "Landroid/net/wifi/WifiManager;" "WIFI_STATE_DISABLING" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/net/wifi/WifiManager;" "WIFI_STATE_DISABLED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/wifi/WifiManager;" "WIFI_STATE_ENABLING" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/net/wifi/WifiManager;" "WIFI_STATE_ENABLED" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/net/wifi/WifiManager;" "WIFI_STATE_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/net/wifi/WifiManager;" "WIFI_STATE_CHANGED_ACTION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.net.wifi.WIFI_STATE_CHANGED"))
(defjava-field "Landroid/net/wifi/WifiManager;" "NETWORK_STATE_CHANGED_ACTION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.net.wifi.STATE_CHANGE"))
(defjava-field "Landroid/net/wifi/WifiManager;" "RSSI_CHANGED_ACTION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.net.wifi.RSSI_CHANGED"))
(defjava-field "Landroid/net/wifi/WifiManager;" "SCAN_RESULTS_AVAILABLE_ACTION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.net.wifi.SCAN_RESULTS"))
(defjava-field "Landroid/net/wifi/WifiManager;" "EXTRA_WIFI_STATE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "wifi_state"))
(defjava "Landroid/net/wifi/WifiManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/net/wifi/WifiManager;" "isWifiEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/wifi/WifiManager;" "getWifiState" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/net/wifi/WifiManager;" "WIFI_STATE_DISABLED" "I"))))
(defjava "Landroid/net/wifi/WifiManager;" "setWifiEnabled" "(Z)Z" :ret :jboolean :args
  ((enabled :jboolean))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/wifi/WifiManager;" "getConnectionInfo" "()Landroid/net/wifi/WifiInfo;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/net/wifi/WifiInfo;")))
        (dex-invoke-direct %new-1 "Landroid/net/wifi/WifiInfo;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/net/wifi/WifiManager;" "startScan" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/wifi/WifiManager;" "is5GHzBandSupported" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/net/wifi/WifiManager;" "calculateSignalLevel" "(II)I" :ret :jint :args
  ((rssi :jint) (num-levels :jint))
  :access (:public :static)
  (block method
    (when (dex-if-le rssi -100) (return-from method 0))
    (when (dex-if-ge rssi -55) (return-from method (dex-sub-int num-levels 1)))
    (return-from method
      (dex-float-to-int
        (dex-div-float
          (dex-mul-float
            (dex-int-to-float (dex-add-int rssi 100))
            (dex-int-to-float (dex-sub-int num-levels 1)))
          (dex-int-to-float 45))))))
(defjava-class "Landroid/net/wifi/p2p/WifiP2pManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/net/wifi/p2p/WifiP2pManager.java")
(defjava-field "Landroid/net/wifi/p2p/WifiP2pManager;" "WIFI_P2P_STATE_CHANGED_ACTION" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.net.wifi.p2p.STATE_CHANGED"))
(defjava-field "Landroid/net/wifi/p2p/WifiP2pManager;" "EXTRA_WIFI_STATE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "wifi_p2p_state"))
(defjava-field "Landroid/net/wifi/p2p/WifiP2pManager;" "WIFI_P2P_STATE_DISABLED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/wifi/p2p/WifiP2pManager;" "WIFI_P2P_STATE_ENABLED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/net/wifi/p2p/WifiP2pManager;" "ERROR" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/net/wifi/p2p/WifiP2pManager;" "P2P_UNSUPPORTED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/net/wifi/p2p/WifiP2pManager;" "BUSY" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava "Landroid/net/wifi/p2p/WifiP2pManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
