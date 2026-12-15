;;;; dalvik.lisp - Java classes of dalvik, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Ldalvik/system/BaseDexClassLoader;" :super "Ljava/lang/ClassLoader;" :access
  (:public)
  :source "dalvik/system/BaseDexClassLoader.java")
(defjava-field "Ldalvik/system/BaseDexClassLoader;" "dexPath" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Ldalvik/system/BaseDexClassLoader;" "librarySearchPath" "Ljava/lang/String;" :type :jstring
  :access (:private :final))
(defjava "Ldalvik/system/BaseDexClassLoader;" "<init>"
  "(Ljava/lang/String;Ljava/io/File;Ljava/lang/String;Ljava/lang/ClassLoader;)V"
  :ret :void
  :args ((dex-path :jstring) (optimized-directory :jobject) (library-search-path :jstring) (parent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ldalvik/system/BaseDexClassLoader;" "<init>"
      "(Ljava/lang/ClassLoader;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V"
      parent
      0
      dex-path
      library-search-path)))
(defjava "Ldalvik/system/BaseDexClassLoader;" "<init>"
  "(Ljava/lang/String;Ljava/io/File;Ljava/lang/String;Ljava/lang/ClassLoader;Z)V"
  :ret :void
  :args ((dex-path :jstring)
          (optimized-directory :jobject)
          (library-search-path :jstring)
          (parent :jobject)
          (is-trusted :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ldalvik/system/BaseDexClassLoader;" "<init>"
      "(Ljava/lang/ClassLoader;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V"
      parent
      0
      dex-path
      library-search-path)))
(defjava "Ldalvik/system/BaseDexClassLoader;" "<init>"
  "(Ljava/lang/ClassLoader;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((parent :jobject) (name :jstring) (dex-path :jstring) (library-search-path :jstring))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/ClassLoader;" "<init>" "(Ljava/lang/String;Ljava/lang/ClassLoader;)V"
      name
      parent)
    (dex-iput-object this "Ldalvik/system/BaseDexClassLoader;" "dexPath" "Ljava/lang/String;" dex-path)
    (dex-iput-object this "Ldalvik/system/BaseDexClassLoader;" "librarySearchPath" "Ljava/lang/String;"
      library-search-path)))
(defjava "Ldalvik/system/BaseDexClassLoader;" "findLibrary" "(Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((name :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Ldalvik/system/BaseDexClassLoader;" "librarySearchPath" "Ljava/lang/String;"))
      (return-from method 0))
    (let
      ((%array-4 (dex-invoke-virtual (dex-iget-object this "Ldalvik/system/BaseDexClassLoader;" "librarySearchPath" "Ljava/lang/String;") "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-sget-object "Ljava/io/File;" "pathSeparator" "Ljava/lang/String;")))
        (%i-5 0)
        (dir 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-1))
          (setq dir (dex-aget-object %array-4 %i-5))
          (block continue-2
            (let
              ((file (let ((%new-3 (dex-new-instance "Ljava/io/File;"))) (dex-invoke-direct %new-3 "Ljava/io/File;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" dir (dex-invoke-static "Ljava/lang/System;" "mapLibraryName" "(Ljava/lang/String;)Ljava/lang/String;" name)) %new-3)))
              (when
                (and
                  (not (dex-if-nez (dex-invoke-virtual dir "Ljava/lang/String;" "isEmpty" "()Z")))
                  (dex-if-nez (dex-invoke-virtual file "Ljava/io/File;" "isFile" "()Z")))
                (return-from method
                  (dex-invoke-virtual file "Ljava/io/File;" "getPath" "()Ljava/lang/String;")))))
          (setq %i-5 (dex-add-int %i-5 1)))))
    (return-from method 0)))
(defjava "Ldalvik/system/BaseDexClassLoader;" "getLdLibraryPath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Ldalvik/system/BaseDexClassLoader;" "librarySearchPath" "Ljava/lang/String;"))
        (dex-iget-object this "Ldalvik/system/BaseDexClassLoader;" "librarySearchPath" "Ljava/lang/String;")
        (dex-const-string "")))))
(defjava "Ldalvik/system/BaseDexClassLoader;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual
            (dex-invoke-virtual this "Ldalvik/system/BaseDexClassLoader;" "getClass" "()Ljava/lang/Class;")
            "Ljava/lang/Class;"
            "getName"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "[DexPathList[[zip file \""))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Ldalvik/system/BaseDexClassLoader;" "dexPath" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "\"],nativeLibraryDirectories=["))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual this "Ldalvik/system/BaseDexClassLoader;" "getLdLibraryPath"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "]]]"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Ldalvik/system/DelegateLastClassLoader;" :super "Ldalvik/system/PathClassLoader;" :access
  (:public :final)
  :source "dalvik/system/DelegateLastClassLoader.java")
(defjava "Ldalvik/system/DelegateLastClassLoader;" "<init>" "(Ljava/lang/String;Ljava/lang/ClassLoader;)V" :ret
  :void :args
  ((dex-path :jstring) (parent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ldalvik/system/PathClassLoader;" "<init>"
      "(Ljava/lang/String;Ljava/lang/ClassLoader;)V"
      dex-path
      parent)))
(defjava "Ldalvik/system/DelegateLastClassLoader;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/ClassLoader;)V"
  :ret :void
  :args ((dex-path :jstring) (library-search-path :jstring) (parent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ldalvik/system/PathClassLoader;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/ClassLoader;)V"
      dex-path
      library-search-path
      parent)))
(defjava "Ldalvik/system/DelegateLastClassLoader;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/ClassLoader;Z)V"
  :ret :void
  :args ((dex-path :jstring)
          (library-search-path :jstring)
          (parent :jobject)
          (delegate-resource-loading :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ldalvik/system/PathClassLoader;" "<init>"
      "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/ClassLoader;)V"
      dex-path
      library-search-path
      parent)))
(defjava-class "Ldalvik/system/DexFile;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "dalvik/system/DexFile.java")
(defjava-field "Ldalvik/system/DexFile;" "fileName" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Ldalvik/system/DexFile;" "<init>" "(Ljava/io/File;)V" :ret :void :args
  ((file :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ldalvik/system/DexFile;" "<init>" "(Ljava/lang/String;)V"
      (dex-invoke-virtual file "Ljava/io/File;" "getPath" "()Ljava/lang/String;"))))
(defjava "Ldalvik/system/DexFile;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((file-name :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (let
              ((%new-1 (dex-new-instance "Ljava/io/File;")))
              (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" file-name)
              %new-1)
            "Ljava/io/File;"
            "isFile"
            "()Z")))
      (dex-throw
        (let
          ((%new-3 (dex-new-instance "Ljava/io/IOException;")))
          (dex-invoke-direct %new-3 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "No such file: "))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                file-name)
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-3)))
    (dex-iput-object this "Ldalvik/system/DexFile;" "fileName" "Ljava/lang/String;" file-name)))
(defjava "Ldalvik/system/DexFile;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Ldalvik/system/DexFile;" "fileName" "Ljava/lang/String;"))))
(defjava "Ldalvik/system/DexFile;" "entries" "()Ljava/util/Enumeration;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Collections;" "emptyEnumeration" "()Ljava/util/Enumeration;"))))
(defjava "Ldalvik/system/DexFile;" "loadClass" "(Ljava/lang/String;Ljava/lang/ClassLoader;)Ljava/lang/Class;"
  :ret :jclass
  :args ((name :jstring) (loader :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Ldalvik/system/DexFile;" "close" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Ldalvik/system/DexFile;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Ldalvik/system/DexFile;" "fileName" "Ljava/lang/String;"))))
(defjava-class "Ldalvik/system/PathClassLoader;" :super "Ldalvik/system/BaseDexClassLoader;" :access
  (:public)
  :source "dalvik/system/PathClassLoader.java")
(defjava "Ldalvik/system/PathClassLoader;" "<init>" "(Ljava/lang/String;Ljava/lang/ClassLoader;)V" :ret :void
  :args ((dex-path :jstring) (parent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ldalvik/system/BaseDexClassLoader;" "<init>"
      "(Ljava/lang/String;Ljava/io/File;Ljava/lang/String;Ljava/lang/ClassLoader;)V"
      dex-path
      0
      0
      parent)))
(defjava "Ldalvik/system/PathClassLoader;" "<init>"
  "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/ClassLoader;)V"
  :ret :void
  :args ((dex-path :jstring) (library-search-path :jstring) (parent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ldalvik/system/BaseDexClassLoader;" "<init>"
      "(Ljava/lang/String;Ljava/io/File;Ljava/lang/String;Ljava/lang/ClassLoader;)V"
      dex-path
      0
      library-search-path
      parent)))
(defjava "Ldalvik/system/PathClassLoader;" "<init>"
  "(Ljava/lang/ClassLoader;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V"
  :ret :void
  :args ((parent :jobject) (name :jstring) (dex-path :jstring) (library-search-path :jstring))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Ldalvik/system/BaseDexClassLoader;" "<init>"
      "(Ljava/lang/ClassLoader;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V"
      parent
      name
      dex-path
      library-search-path)))
(defjava "Ldalvik/system/PathClassLoader;" "loadClass" "(Ljava/lang/String;Z)Ljava/lang/Class;" :ret :jclass
  :args ((name :jstring) (resolve :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-super this "Ldalvik/system/BaseDexClassLoader;" "loadClass"
        "(Ljava/lang/String;Z)Ljava/lang/Class;"
        name
        resolve))))
(defjava-class "Ldalvik/system/VMStack;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "dalvik/system/VMStack.java")
(defjava-field "Ldalvik/system/VMStack;" "walker" "Ljava/lang/StackWalker;" :type :jobject :access
  (:private :static :final))
(defjava "Ldalvik/system/VMStack;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Ldalvik/system/VMStack;" "getStackClass2" "()Ljava/lang/Class;" :ret :jclass :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/Class;"
        (dex-invoke-virtual
          (dex-sget-object "Ldalvik/system/VMStack;" "walker" "Ljava/lang/StackWalker;")
          "Ljava/lang/StackWalker;"
          "walk"
          "(Ljava/util/function/Function;)Ljava/lang/Object;"
          (dex-invoke-custom "Ljava/util/function/Function;" "apply" "(Ljava/lang/Object;)Ljava/lang/Object;"
            (:invoke-static "Ldalvik/system/VMStack;" "lambda$getStackClass2$0"
              "(Ljava/util/stream/Stream;)Ljava/lang/Class;")))))))
(defjava "Ldalvik/system/VMStack;" "getStackClass1" "()Ljava/lang/Class;" :ret :jclass :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/Class;"
        (dex-invoke-virtual
          (dex-sget-object "Ldalvik/system/VMStack;" "walker" "Ljava/lang/StackWalker;")
          "Ljava/lang/StackWalker;"
          "walk"
          "(Ljava/util/function/Function;)Ljava/lang/Object;"
          (dex-invoke-custom "Ljava/util/function/Function;" "apply" "(Ljava/lang/Object;)Ljava/lang/Object;"
            (:invoke-static "Ldalvik/system/VMStack;" "lambda$getStackClass1$1"
              "(Ljava/util/stream/Stream;)Ljava/lang/Class;")))))))
(defjava "Ldalvik/system/VMStack;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Ldalvik/system/VMStack;" "walker" "Ljava/lang/StackWalker;"
      (dex-invoke-static "Ljava/lang/StackWalker;" "getInstance"
        "(Ljava/lang/StackWalker$Option;)Ljava/lang/StackWalker;"
        (dex-sget-object "Ljava/lang/StackWalker$Option;" "RETAIN_CLASS_REFERENCE"
          "Ljava/lang/StackWalker$Option;")))))
(defjava "Ldalvik/system/VMStack;" "lambda$getStackClass2$0" "(Ljava/util/stream/Stream;)Ljava/lang/Class;"
  :ret :jclass
  :args ((s :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/Class;"
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-interface
              (dex-invoke-interface s "Ljava/util/stream/Stream;" "skip" "(J)Ljava/util/stream/Stream;"
                (dex-int-to-long 3))
              "Ljava/util/stream/Stream;"
              "findFirst"
              "()Ljava/util/Optional;")
            "Ljava/util/Optional;"
            "map"
            "(Ljava/util/function/Function;)Ljava/util/Optional;"
            (dex-invoke-custom "Ljava/util/function/Function;" "apply" "(Ljava/lang/Object;)Ljava/lang/Object;"
              (:invoke-interface "Ljava/lang/StackWalker$StackFrame;" "getDeclaringClass" "()Ljava/lang/Class;")))
          "Ljava/util/Optional;"
          "orElse"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          0)))))
(defjava "Ldalvik/system/VMStack;" "lambda$getStackClass1$1" "(Ljava/util/stream/Stream;)Ljava/lang/Class;"
  :ret :jclass
  :args ((s :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/Class;"
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-interface
              (dex-invoke-interface s "Ljava/util/stream/Stream;" "skip" "(J)Ljava/util/stream/Stream;"
                (dex-int-to-long 2))
              "Ljava/util/stream/Stream;"
              "findFirst"
              "()Ljava/util/Optional;")
            "Ljava/util/Optional;"
            "map"
            "(Ljava/util/function/Function;)Ljava/util/Optional;"
            (dex-invoke-custom "Ljava/util/function/Function;" "apply" "(Ljava/lang/Object;)Ljava/lang/Object;"
              (:invoke-interface "Ljava/lang/StackWalker$StackFrame;" "getDeclaringClass" "()Ljava/lang/Class;")))
          "Ljava/util/Optional;"
          "orElse"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          0)))))
