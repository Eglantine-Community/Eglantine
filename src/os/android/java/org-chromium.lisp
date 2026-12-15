;;;; org-chromium.lisp - Java classes of org-chromium, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "org/chromium/support_lib_glue/SupportLibReflectionUtil.java")
(defjava-field "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;" "FEATURES" "[Ljava/lang/String;"
  :type :jarray
  :access (:private :static :final))
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;" "createWebViewProviderFactory"
  "()Ljava/lang/reflect/InvocationHandler;"
  :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Factory;")))
        (dex-invoke-direct %new-1 "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Factory;" "<init>"
          "()V")
        %new-1))))
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;" "empty"
  "(Ljava/lang/Class;)Ljava/lang/Object;"
  :ret :jobject
  :args ((type :jclass))
  :access (:static)
  (block method
    (when (dex-if-eq type (dex-const-class "V")) (return-from method 0))
    (when
      (dex-if-eq type (dex-const-class "Z"))
      (return-from method (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 0)))
    (when
      (dex-if-eq type (dex-const-class "I"))
      (return-from method (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 0)))
    (when
      (dex-if-eq type (dex-const-class "J"))
      (return-from method (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" 0)))
    (when
      (dex-if-eq type (dex-const-class "F"))
      (return-from method
        (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;" (dex-const-float #x0))))
    (when
      (dex-if-eq type (dex-const-class "D"))
      (return-from method
        (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" (dex-const-double #x0))))
    (when
      (dex-if-eq type (dex-const-class "S"))
      (return-from method
        (dex-invoke-static "Ljava/lang/Short;" "valueOf" "(S)Ljava/lang/Short;" (dex-int-to-short 0))))
    (when
      (dex-if-eq type (dex-const-class "B"))
      (return-from method
        (dex-invoke-static "Ljava/lang/Byte;" "valueOf" "(B)Ljava/lang/Byte;" (dex-int-to-byte 0))))
    (when
      (dex-if-eq type (dex-const-class "C"))
      (return-from method (dex-invoke-static "Ljava/lang/Character;" "valueOf" "(C)Ljava/lang/Character;" 0)))
    (when
      (dex-if-nez (dex-invoke-virtual type "Ljava/lang/Class;" "isArray" "()Z"))
      (return-from method
        (dex-invoke-static "Ljava/lang/reflect/Array;" "newInstance" "(Ljava/lang/Class;I)Ljava/lang/Object;"
          (dex-invoke-virtual type "Ljava/lang/Class;" "getComponentType" "()Ljava/lang/Class;")
          0)))
    (when
      (dex-if-eq type (dex-const-class "Ljava/util/Set;"))
      (return-from method (dex-invoke-static "Ljava/util/Set;" "of" "()Ljava/util/Set;")))
    (when
      (or
        (dex-if-eq type (dex-const-class "Ljava/util/List;"))
        (dex-if-eq type (dex-const-class "Ljava/util/Collection;")))
      (return-from method (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;")))
    (when
      (dex-if-eq type (dex-const-class "Ljava/util/Map;"))
      (return-from method (dex-invoke-static "Ljava/util/Map;" "of" "()Ljava/util/Map;")))
    (when
      (dex-if-eq type (dex-const-class "Ljava/lang/reflect/InvocationHandler;"))
      (return-from method
        (let
          ((%new-1 (dex-new-instance "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;")))
          (dex-invoke-direct %new-1 "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;" "<init>"
            "()V")
          %new-1)))
    (return-from method 0)))
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;" "FEATURES"
      "[Ljava/lang/String;"
      (let
        ((%array-1 (dex-new-array "[Ljava/lang/String;" 1)))
        (dex-aput-object %array-1 0 (dex-const-string "ALGORITHMIC_DARKENING"))
        %array-1))))
(defjava-class "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;" :super "Ljava/lang/Object;"
  :interfaces ("Ljava/lang/reflect/InvocationHandler;")
  :access (:static)
  :source "org/chromium/support_lib_glue/SupportLibReflectionUtil.java"
  :outer "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;")
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;" "invoke"
  "(Ljava/lang/Object;Ljava/lang/reflect/Method;[Ljava/lang/Object;)Ljava/lang/Object;"
  :ret :jobject
  :args ((proxy :jobject) (method :jobject) (args :jarray))
  :access (:public)
  (block method
    (block break-1
      (let
        ((%switch-2 (dex-invoke-virtual method "Ljava/lang/reflect/Method;" "getName" "()Ljava/lang/String;")))
        (tagbody
          (dex-string-switch %switch-2
            (("equals") case-3)
            (("hashCode") case-4)
            (("toString") case-5)
            (:default case-6))
          case-3
          (return-from method
            (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;"
              (b2i
                (and
                  (and (dex-if-nez args) (dex-if-eq (dex-array-length args) 1))
                  (dex-if-eq proxy (dex-aget-object args 0))))))
          case-4
          (return-from method
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-invoke-static "Ljava/lang/System;" "identityHashCode" "(Ljava/lang/Object;)I" proxy)))
          case-5
          (return-from method
            (dex-invoke-virtual
              (dex-invoke-virtual this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;"
                "getClass"
                "()Ljava/lang/Class;")
              "Ljava/lang/Class;"
              "getSimpleName"
              "()Ljava/lang/String;"))
          case-6
          (return-from method
            (dex-invoke-static "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;" "empty"
              "(Ljava/lang/Class;)Ljava/lang/Object;"
              (dex-invoke-virtual method "Ljava/lang/reflect/Method;" "getReturnType" "()Ljava/lang/Class;"))))))))
(defjava-class "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Factory;" :super
  "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;"
  :access (:static :final)
  :source "org/chromium/support_lib_glue/SupportLibReflectionUtil.java"
  :outer "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;")
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Factory;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;" "<init>" "()V")))
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Factory;" "invoke"
  "(Ljava/lang/Object;Ljava/lang/reflect/Method;[Ljava/lang/Object;)Ljava/lang/Object;"
  :ret :jobject
  :args ((proxy :jobject) (method :jobject) (args :jarray))
  :access (:public)
  (block method
    (block break-1
      (let
        ((%switch-2 (dex-invoke-virtual method "Ljava/lang/reflect/Method;" "getName" "()Ljava/lang/String;")))
        (tagbody
          (dex-string-switch %switch-2
            (("getSupportedFeatures") case-3)
            (("getWebkitToCompatConverter") case-4)
            (:default case-6))
          case-3
          (return-from method
            (dex-check-cast "[Ljava/lang/String;"
              (dex-invoke-virtual
                (dex-sget-object "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;" "FEATURES"
                  "[Ljava/lang/String;")
                "[Ljava/lang/String;"
                "clone"
                "()Ljava/lang/Object;")))
          case-4
          (return-from method
            (let
              ((%new-5 (dex-new-instance "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Converter;")))
              (dex-invoke-direct %new-5 "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Converter;"
                "<init>"
                "()V")
              %new-5))
          case-6
          (return-from method
            (dex-invoke-super this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;" "invoke"
              "(Ljava/lang/Object;Ljava/lang/reflect/Method;[Ljava/lang/Object;)Ljava/lang/Object;"
              proxy
              method
              args)))))))
(defjava-class "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Converter;" :super
  "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;"
  :access (:static :final)
  :source "org/chromium/support_lib_glue/SupportLibReflectionUtil.java"
  :outer "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;")
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Converter;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;" "<init>" "()V")))
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Converter;" "invoke"
  "(Ljava/lang/Object;Ljava/lang/reflect/Method;[Ljava/lang/Object;)Ljava/lang/Object;"
  :ret :jobject
  :args ((proxy :jobject) (method :jobject) (args :jarray))
  :access (:public)
  (let
    ((s 0))
    (block method
      (when
        (and
          (and
            (and
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-invoke-virtual method "Ljava/lang/reflect/Method;" "getName" "()Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  (dex-const-string "convertSettings")))
              (dex-if-nez args))
            (dex-if-eq (dex-array-length args) 1))
          (let
            ((%object-1 (dex-aget-object args 0)))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/webkit/WebSettings;"))
              (progn (setq s (dex-check-cast "Landroid/webkit/WebSettings;" %object-1)) t))))
        (return-from method
          (let
            ((%new-2 (dex-new-instance "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;")))
            (dex-invoke-direct %new-2 "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;"
              "<init>"
              "(Landroid/webkit/WebSettings;)V"
              s)
            %new-2)))
      (return-from method
        (dex-invoke-super this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;" "invoke"
          "(Ljava/lang/Object;Ljava/lang/reflect/Method;[Ljava/lang/Object;)Ljava/lang/Object;"
          proxy
          method
          args)))))
(defjava-class "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;" :super
  "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;"
  :access (:static :final)
  :source "org/chromium/support_lib_glue/SupportLibReflectionUtil.java"
  :outer "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;")
(defjava-field "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;" "settings"
  "Landroid/webkit/WebSettings;"
  :type :jobject
  :access (:private :final))
(defjava-field "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;" "values" "Ljava/util/Map;"
  :type :jobject
  :access (:private :final))
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;" "<init>"
  "(Landroid/webkit/WebSettings;)V"
  :ret :void
  :args ((settings :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;" "<init>" "()V")
    (dex-iput-object this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;" "values"
      "Ljava/util/Map;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;" "settings"
      "Landroid/webkit/WebSettings;"
      settings)))
(defjava "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;" "invoke"
  "(Ljava/lang/Object;Ljava/lang/reflect/Method;[Ljava/lang/Object;)Ljava/lang/Object;"
  :ret :jobject
  :args ((proxy :jobject) (method :jobject) (args :jarray))
  :access (:public)
  (block method
    (let
      ((name (dex-invoke-virtual method "Ljava/lang/reflect/Method;" "getName" "()Ljava/lang/String;")))
      (dex-try
        (let
          ((own (dex-invoke-virtual (dex-const-class "Landroid/webkit/WebSettings;") "Ljava/lang/Class;" "getMethod" "(Ljava/lang/String;[Ljava/lang/Class;)Ljava/lang/reflect/Method;" name (dex-invoke-virtual method "Ljava/lang/reflect/Method;" "getParameterTypes" "()[Ljava/lang/Class;"))))
          (return-from method
            (dex-invoke-virtual own "Ljava/lang/reflect/Method;" "invoke"
              "(Ljava/lang/Object;[Ljava/lang/Object;)Ljava/lang/Object;"
              (dex-iget-object this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;"
                "settings"
                "Landroid/webkit/WebSettings;")
              args)))
        (:catch ("Ljava/lang/NoSuchMethodException;") e)
        (:catch
          ("Ljava/lang/ReflectiveOperationException;")
          e-2
          (return-from method
            (dex-invoke-static "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil;" "empty"
              "(Ljava/lang/Class;)Ljava/lang/Object;"
              (dex-invoke-virtual method "Ljava/lang/reflect/Method;" "getReturnType" "()Ljava/lang/Class;")))))
      (let
        ((n (if (dex-if-nez args) (dex-array-length args) 0)))
        (when
          (and
            (dex-if-nez
              (dex-invoke-virtual name "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                (dex-const-string "set")))
            (dex-if-eq n 1))
          (progn
            (dex-invoke-interface
              (dex-iget-object this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;"
                "values"
                "Ljava/util/Map;")
              "Ljava/util/Map;"
              "put"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
              (dex-invoke-virtual name "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 3)
              (dex-aget-object args 0))
            (return-from method 0)))
        (let
          ((key (if (dex-if-nez (dex-invoke-virtual name "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" (dex-const-string "get"))) (dex-invoke-virtual name "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 3) (if (dex-if-nez (dex-invoke-virtual name "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" (dex-const-string "is"))) (dex-invoke-virtual name "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 2) 0))))
          (when
            (and
              (and (dex-if-nez key) (dex-if-eqz n))
              (dex-if-nez
                (dex-invoke-interface
                  (dex-iget-object this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;"
                    "values"
                    "Ljava/util/Map;")
                  "Ljava/util/Map;"
                  "containsKey"
                  "(Ljava/lang/Object;)Z"
                  key)))
            (return-from method
              (dex-invoke-interface
                (dex-iget-object this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Settings;"
                  "values"
                  "Ljava/util/Map;")
                "Ljava/util/Map;"
                "get"
                "(Ljava/lang/Object;)Ljava/lang/Object;"
                key)))
          (return-from method
            (dex-invoke-super this "Lorg/chromium/support_lib_glue/SupportLibReflectionUtil$Inert;" "invoke"
              "(Ljava/lang/Object;Ljava/lang/reflect/Method;[Ljava/lang/Object;)Ljava/lang/Object;"
              proxy
              method
              args)))))))
