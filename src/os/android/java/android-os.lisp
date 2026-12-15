;;;; android-os.lisp - Java classes of android-os, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/os/AsyncTask;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/os/AsyncTask.java")
(defjava-field "Landroid/os/AsyncTask;" "THREAD_POOL_EXECUTOR" "Ljava/util/concurrent/Executor;" :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/os/AsyncTask;" "SERIAL_EXECUTOR" "Ljava/util/concurrent/Executor;" :type :jobject
  :access (:public :static :final))
(defjava-field "Landroid/os/AsyncTask;" "main" "Landroid/os/Handler;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/os/AsyncTask;" "status" "Landroid/os/AsyncTask$Status;" :type :jobject :access
  (:private :volatile))
(defjava-field "Landroid/os/AsyncTask;" "cancelled" "Ljava/util/concurrent/atomic/AtomicBoolean;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/os/AsyncTask;" "future" "Ljava/util/concurrent/FutureTask;" :type :jobject :access
  (:private))
(defjava "Landroid/os/AsyncTask;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/AsyncTask;" "status" "Landroid/os/AsyncTask$Status;"
      (dex-sget-object "Landroid/os/AsyncTask$Status;" "PENDING" "Landroid/os/AsyncTask$Status;"))
    (dex-iput-object this "Landroid/os/AsyncTask;" "cancelled" "Ljava/util/concurrent/atomic/AtomicBoolean;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/concurrent/atomic/AtomicBoolean;")))
        (dex-invoke-direct %new-1 "Ljava/util/concurrent/atomic/AtomicBoolean;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/AsyncTask;" "doInBackground" "([Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject
  :args ((params :jarray))
  :access (:protected :abstract :varargs))
(defjava "Landroid/os/AsyncTask;" "onPreExecute" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method))
(defjava "Landroid/os/AsyncTask;" "onPostExecute" "(Ljava/lang/Object;)V" :ret :void :args
  ((result :jobject))
  :access (:protected)
  (block method))
(defjava "Landroid/os/AsyncTask;" "onProgressUpdate" "([Ljava/lang/Object;)V" :ret :void :args
  ((values :jarray))
  :access (:protected :varargs)
  (block method))
(defjava "Landroid/os/AsyncTask;" "onCancelled" "(Ljava/lang/Object;)V" :ret :void :args
  ((result :jobject))
  :access (:protected)
  (block method (dex-invoke-virtual this "Landroid/os/AsyncTask;" "onCancelled" "()V")))
(defjava "Landroid/os/AsyncTask;" "onCancelled" "()V" :ret :void :args () :access (:protected) (block method))
(defjava "Landroid/os/AsyncTask;" "getStatus" "()Landroid/os/AsyncTask$Status;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/os/AsyncTask;" "status" "Landroid/os/AsyncTask$Status;"))))
(defjava "Landroid/os/AsyncTask;" "isCancelled" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/AsyncTask;" "cancelled"
          "Ljava/util/concurrent/atomic/AtomicBoolean;")
        "Ljava/util/concurrent/atomic/AtomicBoolean;"
        "get"
        "()Z"))))
(defjava "Landroid/os/AsyncTask;" "cancel" "(Z)Z" :ret :jboolean :args
  ((may-interrupt-if-running :jboolean))
  :access (:public :final)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/AsyncTask;" "cancelled" "Ljava/util/concurrent/atomic/AtomicBoolean;")
      "Ljava/util/concurrent/atomic/AtomicBoolean;"
      "set"
      "(Z)V"
      1)
    (return-from method
      (b2i
        (and
          (dex-if-nez
            (dex-iget-object this "Landroid/os/AsyncTask;" "future" "Ljava/util/concurrent/FutureTask;"))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/os/AsyncTask;" "future" "Ljava/util/concurrent/FutureTask;")
              "Ljava/util/concurrent/FutureTask;"
              "cancel"
              "(Z)Z"
              may-interrupt-if-running)))))))
(defjava "Landroid/os/AsyncTask;" "get" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/AsyncTask;" "future" "Ljava/util/concurrent/FutureTask;")
        "Ljava/util/concurrent/FutureTask;"
        "get"
        "()Ljava/lang/Object;"))))
(defjava "Landroid/os/AsyncTask;" "get" "(JLjava/util/concurrent/TimeUnit;)Ljava/lang/Object;" :ret :jobject
  :args ((timeout :jlong) (unit :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/AsyncTask;" "future" "Ljava/util/concurrent/FutureTask;")
        "Ljava/util/concurrent/FutureTask;"
        "get"
        "(JLjava/util/concurrent/TimeUnit;)Ljava/lang/Object;"
        timeout
        unit))))
(defjava "Landroid/os/AsyncTask;" "execute" "([Ljava/lang/Object;)Landroid/os/AsyncTask;" :ret :jobject :args
  ((params :jarray))
  :access (:public :final :varargs)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/AsyncTask;" "executeOnExecutor"
        "(Ljava/util/concurrent/Executor;[Ljava/lang/Object;)Landroid/os/AsyncTask;"
        (dex-sget-object "Landroid/os/AsyncTask;" "SERIAL_EXECUTOR" "Ljava/util/concurrent/Executor;")
        params))))
(defjava "Landroid/os/AsyncTask;" "executeOnExecutor"
  "(Ljava/util/concurrent/Executor;[Ljava/lang/Object;)Landroid/os/AsyncTask;"
  :ret :jobject
  :args ((exec :jobject) (params :jarray))
  :access (:public :final :varargs)
  (block method
    (when
      (dex-if-ne
        (dex-iget-object this "Landroid/os/AsyncTask;" "status" "Landroid/os/AsyncTask$Status;")
        (dex-sget-object "Landroid/os/AsyncTask$Status;" "PENDING" "Landroid/os/AsyncTask$Status;"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (if
              (dex-if-eq
                (dex-iget-object this "Landroid/os/AsyncTask;" "status" "Landroid/os/AsyncTask$Status;")
                (dex-sget-object "Landroid/os/AsyncTask$Status;" "RUNNING" "Landroid/os/AsyncTask$Status;"))
              (dex-const-string "Cannot execute task: the task is already running.")
              (dex-const-string
                "Cannot execute task: the task has already been executed (a task can be executed only once)")))
          %new-1)))
    (dex-iput-object this "Landroid/os/AsyncTask;" "status" "Landroid/os/AsyncTask$Status;"
      (dex-sget-object "Landroid/os/AsyncTask$Status;" "RUNNING" "Landroid/os/AsyncTask$Status;"))
    (dex-invoke-virtual this "Landroid/os/AsyncTask;" "onPreExecute" "()V")
    (dex-iput-object this "Landroid/os/AsyncTask;" "future" "Ljava/util/concurrent/FutureTask;"
      (let
        ((%new-2 (dex-new-instance "Landroid/os/AsyncTask$1;")))
        (dex-invoke-direct %new-2 "Landroid/os/AsyncTask$1;" "<init>"
          "(Landroid/os/AsyncTask;Ljava/util/concurrent/Callable;)V"
          this
          (dex-invoke-custom "Ljava/util/concurrent/Callable;" "call" "()Ljava/lang/Object;"
            (:invoke-direct "Landroid/os/AsyncTask;" "lambda$executeOnExecutor$0"
              "([Ljava/lang/Object;)Ljava/lang/Object;")
            this
            params))
        %new-2))
    (dex-invoke-interface exec "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-iget-object this "Landroid/os/AsyncTask;" "future" "Ljava/util/concurrent/FutureTask;"))
    (return-from method this)))
(defjava "Landroid/os/AsyncTask;" "execute" "(Ljava/lang/Runnable;)V" :ret :void :args
  ((runnable :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-interface
      (dex-sget-object "Landroid/os/AsyncTask;" "SERIAL_EXECUTOR" "Ljava/util/concurrent/Executor;")
      "Ljava/util/concurrent/Executor;"
      "execute"
      "(Ljava/lang/Runnable;)V"
      runnable)))
(defjava "Landroid/os/AsyncTask;" "publishProgress" "([Ljava/lang/Object;)V" :ret :void :args
  ((values :jarray))
  :access (:protected :final :varargs)
  (block method
    (when
      (not (dex-if-nez (dex-invoke-virtual this "Landroid/os/AsyncTask;" "isCancelled" "()Z")))
      (dex-invoke-virtual
        (dex-sget-object "Landroid/os/AsyncTask;" "main" "Landroid/os/Handler;")
        "Landroid/os/Handler;"
        "post"
        "(Ljava/lang/Runnable;)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-direct "Landroid/os/AsyncTask;" "lambda$publishProgress$1" "([Ljava/lang/Object;)V")
          this
          values)))))
(defjava "Landroid/os/AsyncTask;" "finish" "(Ljava/lang/Object;)V" :ret :void :args
  ((result :jobject))
  :access (:private)
  (block method
    (if
      (dex-if-nez (dex-invoke-virtual this "Landroid/os/AsyncTask;" "isCancelled" "()Z"))
      (dex-invoke-virtual this "Landroid/os/AsyncTask;" "onCancelled" "(Ljava/lang/Object;)V" result)
      (dex-invoke-virtual this "Landroid/os/AsyncTask;" "onPostExecute" "(Ljava/lang/Object;)V" result))
    (dex-iput-object this "Landroid/os/AsyncTask;" "status" "Landroid/os/AsyncTask$Status;"
      (dex-sget-object "Landroid/os/AsyncTask$Status;" "FINISHED" "Landroid/os/AsyncTask$Status;"))))
(defjava "Landroid/os/AsyncTask;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/AsyncTask;" "THREAD_POOL_EXECUTOR" "Ljava/util/concurrent/Executor;"
      (dex-invoke-static "Ljava/util/concurrent/Executors;" "newCachedThreadPool"
        "(Ljava/util/concurrent/ThreadFactory;)Ljava/util/concurrent/ExecutorService;"
        (dex-invoke-custom "Ljava/util/concurrent/ThreadFactory;" "newThread"
          "(Ljava/lang/Runnable;)Ljava/lang/Thread;"
          (:invoke-static "Landroid/os/AsyncTask;" "lambda$static$2" "(Ljava/lang/Runnable;)Ljava/lang/Thread;"))))
    (dex-sput-object "Landroid/os/AsyncTask;" "SERIAL_EXECUTOR" "Ljava/util/concurrent/Executor;"
      (dex-invoke-static "Ljava/util/concurrent/Executors;" "newSingleThreadExecutor"
        "(Ljava/util/concurrent/ThreadFactory;)Ljava/util/concurrent/ExecutorService;"
        (dex-invoke-custom "Ljava/util/concurrent/ThreadFactory;" "newThread"
          "(Ljava/lang/Runnable;)Ljava/lang/Thread;"
          (:invoke-static "Landroid/os/AsyncTask;" "lambda$static$3" "(Ljava/lang/Runnable;)Ljava/lang/Thread;"))))
    (dex-sput-object "Landroid/os/AsyncTask;" "main" "Landroid/os/Handler;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
          (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
        %new-1))))
(defjava "Landroid/os/AsyncTask;" "lambda$executeOnExecutor$0" "([Ljava/lang/Object;)Ljava/lang/Object;" :ret
  :jobject :args
  ((params :jarray))
  :access (:private :synthetic)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/AsyncTask;" "doInBackground"
        "([Ljava/lang/Object;)Ljava/lang/Object;"
        params))))
(defjava "Landroid/os/AsyncTask;" "lambda$publishProgress$1" "([Ljava/lang/Object;)V" :ret :void :args
  ((values :jarray))
  :access (:private :synthetic)
  (block method
    (dex-invoke-virtual this "Landroid/os/AsyncTask;" "onProgressUpdate" "([Ljava/lang/Object;)V" values)))
(defjava "Landroid/os/AsyncTask;" "lambda$static$2" "(Ljava/lang/Runnable;)Ljava/lang/Thread;" :ret :jobject
  :args ((r :jobject))
  :access (:private :static :synthetic)
  (block method
    (let
      ((t% (let ((%new-1 (dex-new-instance "Ljava/lang/Thread;"))) (dex-invoke-direct %new-1 "Ljava/lang/Thread;" "<init>" "(Ljava/lang/Runnable;Ljava/lang/String;)V" r (dex-const-string "AsyncTask")) %new-1)))
      (dex-invoke-virtual t% "Ljava/lang/Thread;" "setDaemon" "(Z)V" 1)
      (return-from method t%))))
(defjava "Landroid/os/AsyncTask;" "lambda$static$3" "(Ljava/lang/Runnable;)Ljava/lang/Thread;" :ret :jobject
  :args ((r :jobject))
  :access (:private :static :synthetic)
  (block method
    (let
      ((t% (let ((%new-1 (dex-new-instance "Ljava/lang/Thread;"))) (dex-invoke-direct %new-1 "Ljava/lang/Thread;" "<init>" "(Ljava/lang/Runnable;Ljava/lang/String;)V" r (dex-const-string "AsyncTask #1")) %new-1)))
      (dex-invoke-virtual t% "Ljava/lang/Thread;" "setDaemon" "(Z)V" 1)
      (return-from method t%))))
(defjava-class "Landroid/os/AsyncTask$Status;" :super "Ljava/lang/Enum;" :access
  (:public :static :final :enum)
  :source "android/os/AsyncTask.java"
  :outer "Landroid/os/AsyncTask;")
(defjava-field "Landroid/os/AsyncTask$Status;" "PENDING" "Landroid/os/AsyncTask$Status;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/os/AsyncTask$Status;" "RUNNING" "Landroid/os/AsyncTask$Status;" :type :jobject :access
  (:public :static :final :enum))
(defjava-field "Landroid/os/AsyncTask$Status;" "FINISHED" "Landroid/os/AsyncTask$Status;" :type :jobject
  :access (:public :static :final :enum))
(defjava-field "Landroid/os/AsyncTask$Status;" "$VALUES" "[Landroid/os/AsyncTask$Status;" :type :jarray :access
  (:private :static :final :synthetic))
(defjava "Landroid/os/AsyncTask$Status;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((%name :jstring) (%ordinal :jint))
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Enum;" "<init>" "(Ljava/lang/String;I)V")))
(defjava "Landroid/os/AsyncTask$Status;" "values" "()[Landroid/os/AsyncTask$Status;" :ret :jarray :args
  ()
  :access (:public :static)
  (dex-check-cast "[Landroid/os/AsyncTask$Status;"
    (dex-invoke-virtual
      (dex-sget-object "Landroid/os/AsyncTask$Status;" "$VALUES" "[Landroid/os/AsyncTask$Status;")
      "[Landroid/os/AsyncTask$Status;"
      "clone"
      "()Ljava/lang/Object;")))
(defjava "Landroid/os/AsyncTask$Status;" "valueOf" "(Ljava/lang/String;)Landroid/os/AsyncTask$Status;" :ret
  :jobject :args
  ((name :jstring))
  :access (:public :static)
  (dex-check-cast "Landroid/os/AsyncTask$Status;"
    (dex-invoke-static "Ljava/lang/Enum;" "valueOf" "(Ljava/lang/Class;Ljava/lang/String;)Ljava/lang/Enum;"
      (dex-const-class "Landroid/os/AsyncTask$Status;")
      name)))
(defjava "Landroid/os/AsyncTask$Status;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/AsyncTask$Status;" "PENDING" "Landroid/os/AsyncTask$Status;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/AsyncTask$Status;")))
        (dex-invoke-direct %new-1 "Landroid/os/AsyncTask$Status;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "PENDING")
          0)
        %new-1))
    (dex-sput-object "Landroid/os/AsyncTask$Status;" "RUNNING" "Landroid/os/AsyncTask$Status;"
      (let
        ((%new-2 (dex-new-instance "Landroid/os/AsyncTask$Status;")))
        (dex-invoke-direct %new-2 "Landroid/os/AsyncTask$Status;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "RUNNING")
          1)
        %new-2))
    (dex-sput-object "Landroid/os/AsyncTask$Status;" "FINISHED" "Landroid/os/AsyncTask$Status;"
      (let
        ((%new-3 (dex-new-instance "Landroid/os/AsyncTask$Status;")))
        (dex-invoke-direct %new-3 "Landroid/os/AsyncTask$Status;" "<init>" "(Ljava/lang/String;I)V"
          (dex-const-string "FINISHED")
          2)
        %new-3))
    (let
      ((%values (dex-new-array "[Landroid/os/AsyncTask$Status;" 3)))
      (dex-aput-object %values 0
        (dex-sget-object "Landroid/os/AsyncTask$Status;" "PENDING" "Landroid/os/AsyncTask$Status;"))
      (dex-aput-object %values 1
        (dex-sget-object "Landroid/os/AsyncTask$Status;" "RUNNING" "Landroid/os/AsyncTask$Status;"))
      (dex-aput-object %values 2
        (dex-sget-object "Landroid/os/AsyncTask$Status;" "FINISHED" "Landroid/os/AsyncTask$Status;"))
      (dex-sput-object "Landroid/os/AsyncTask$Status;" "$VALUES" "[Landroid/os/AsyncTask$Status;" %values))))
(defjava-class "Landroid/os/AsyncTask$1;" :super "Ljava/util/concurrent/FutureTask;" :source
  "android/os/AsyncTask.java")
(defjava-field "Landroid/os/AsyncTask$1;" "this$0" "Landroid/os/AsyncTask;" :type :jobject :access
  (:final :synthetic))
(defjava "Landroid/os/AsyncTask$1;" "<init>" "(Landroid/os/AsyncTask;Ljava/util/concurrent/Callable;)V" :ret
  :void :args
  ((%outer :jobject) (arg0 :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/os/AsyncTask$1;" "this$0" "Landroid/os/AsyncTask;" %outer)
    (dex-invoke-direct this "Ljava/util/concurrent/FutureTask;" "<init>" "(Ljava/util/concurrent/Callable;)V"
      arg0)))
(defjava "Landroid/os/AsyncTask$1;" "done" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (let
      ((result 0))
      (dex-try
        (setq result (dex-invoke-virtual this "Landroid/os/AsyncTask$1;" "get" "()Ljava/lang/Object;"))
        (:catch ("Ljava/lang/Exception;") ignored))
      (let
        ((r result))
        (dex-invoke-virtual
          (dex-sget-object "Landroid/os/AsyncTask;" "main" "Landroid/os/Handler;")
          "Landroid/os/Handler;"
          "post"
          "(Ljava/lang/Runnable;)Z"
          (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
            (:invoke-direct "Landroid/os/AsyncTask$1;" "lambda$done$0" "(Ljava/lang/Object;)V")
            this
            r))))))
(defjava "Landroid/os/AsyncTask$1;" "lambda$done$0" "(Ljava/lang/Object;)V" :ret :void :args
  ((r :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-direct
      (dex-iget-object this "Landroid/os/AsyncTask$1;" "this$0" "Landroid/os/AsyncTask;")
      "Landroid/os/AsyncTask;"
      "finish"
      "(Ljava/lang/Object;)V"
      r)))
(defjava-class "Landroid/os/BadParcelableException;" :super "Landroid/util/AndroidRuntimeException;" :access
  (:public)
  :source "android/os/BadParcelableException.java")
(defjava "Landroid/os/BadParcelableException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/util/AndroidRuntimeException;" "<init>" "()V")))
(defjava "Landroid/os/BadParcelableException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidRuntimeException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava "Landroid/os/BadParcelableException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret :void
  :args ((message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidRuntimeException;" "<init>" "(Ljava/lang/String;)V" message)
    (dex-invoke-virtual this "Landroid/os/BadParcelableException;" "initCause"
      "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
      cause)))
(defjava "Landroid/os/BadParcelableException;" "<init>" "(Ljava/lang/Exception;)V" :ret :void :args
  ((cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidRuntimeException;" "<init>" "(Ljava/lang/String;)V"
      (if
        (dex-if-nez cause)
        (dex-invoke-virtual cause "Ljava/lang/Exception;" "toString" "()Ljava/lang/String;")
        0))
    (dex-invoke-virtual this "Landroid/os/BadParcelableException;" "initCause"
      "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
      cause)))
(defjava-class "Landroid/os/BaseBundle;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/BaseBundle.java")
(defjava-field "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;" :type :jobject :access (:final))
(defjava-field "Landroid/os/BaseBundle;" "classLoader" "Ljava/lang/ClassLoader;" :type :jobject)
(defjava "Landroid/os/BaseBundle;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/BaseBundle;" "<init>" "(I)V" :ret :void :args
  ((capacity :jint))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "(I)V"
          (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" capacity 1))
        %new-1))))
(defjava "Landroid/os/BaseBundle;" "<init>" "(Landroid/os/BaseBundle;)V" :ret :void :args
  ((b :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "(Ljava/util/Map;)V"
          (dex-iget-object b "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;"))
        %new-1))
    (dex-iput-object this "Landroid/os/BaseBundle;" "classLoader" "Ljava/lang/ClassLoader;"
      (dex-iget-object b "Landroid/os/BaseBundle;" "classLoader" "Ljava/lang/ClassLoader;"))))
(defjava "Landroid/os/BaseBundle;" "size" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "size"
        "()I"))))
(defjava "Landroid/os/BaseBundle;" "isEmpty" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "isEmpty"
        "()Z"))))
(defjava "Landroid/os/BaseBundle;" "clear" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "clear"
      "()V")))
(defjava "Landroid/os/BaseBundle;" "containsKey" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "containsKey"
        "(Ljava/lang/Object;)Z"
        key))))
(defjava "Landroid/os/BaseBundle;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" :ret :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "get"
        "(Ljava/lang/Object;)Ljava/lang/Object;"
        key))))
(defjava "Landroid/os/BaseBundle;" "remove" "(Ljava/lang/String;)V" :ret :void :args
  ((key :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "remove"
      "(Ljava/lang/Object;)Ljava/lang/Object;"
      key)))
(defjava "Landroid/os/BaseBundle;" "keySet" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "keySet"
        "()Ljava/util/Set;"))))
(defjava "Landroid/os/BaseBundle;" "putAll" "(Landroid/os/PersistableBundle;)V" :ret :void :args
  ((bundle :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "putAll"
      "(Ljava/util/Map;)V"
      (dex-iget-object bundle "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;"))))
(defjava "Landroid/os/BaseBundle;" "typed" "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;" :ret
  :jobject :args
  ((key :jstring) (type :jclass))
  (block method
    (let
      ((o (dex-invoke-virtual (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;") "Ljava/util/LinkedHashMap;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" key)))
      (return-from method
        (if
          (dex-if-nez (dex-invoke-virtual type "Ljava/lang/Class;" "isInstance" "(Ljava/lang/Object;)Z" o))
          o
          0)))))
(defjava "Landroid/os/BaseBundle;" "putBoolean" "(Ljava/lang/String;Z)V" :ret :void :args
  ((key :jstring) (value :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" value))))
(defjava "Landroid/os/BaseBundle;" "putByte" "(Ljava/lang/String;B)V" :ret :void :args
  ((key :jstring) (value :jbyte))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      (dex-invoke-static "Ljava/lang/Byte;" "valueOf" "(B)Ljava/lang/Byte;" value))))
(defjava "Landroid/os/BaseBundle;" "putChar" "(Ljava/lang/String;C)V" :ret :void :args
  ((key :jstring) (value :jchar))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      (dex-invoke-static "Ljava/lang/Character;" "valueOf" "(C)Ljava/lang/Character;" value))))
(defjava "Landroid/os/BaseBundle;" "putShort" "(Ljava/lang/String;S)V" :ret :void :args
  ((key :jstring) (value :jshort))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      (dex-invoke-static "Ljava/lang/Short;" "valueOf" "(S)Ljava/lang/Short;" value))))
(defjava "Landroid/os/BaseBundle;" "putInt" "(Ljava/lang/String;I)V" :ret :void :args
  ((key :jstring) (value :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" value))))
(defjava "Landroid/os/BaseBundle;" "putLong" "(Ljava/lang/String;J)V" :ret :void :args
  ((key :jstring) (value :jlong))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" value))))
(defjava "Landroid/os/BaseBundle;" "putFloat" "(Ljava/lang/String;F)V" :ret :void :args
  ((key :jstring) (value :jfloat))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;" value))))
(defjava "Landroid/os/BaseBundle;" "putDouble" "(Ljava/lang/String;D)V" :ret :void :args
  ((key :jstring) (value :jdouble))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      (dex-invoke-static "Ljava/lang/Double;" "valueOf" "(D)Ljava/lang/Double;" value))))
(defjava "Landroid/os/BaseBundle;" "putString" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((key :jstring) (value :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/BaseBundle;" "putCharSequence" "(Ljava/lang/String;Ljava/lang/CharSequence;)V" :ret :void
  :args ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/BaseBundle;" "putBooleanArray" "(Ljava/lang/String;[Z)V" :ret :void :args
  ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/BaseBundle;" "putIntArray" "(Ljava/lang/String;[I)V" :ret :void :args
  ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/BaseBundle;" "putLongArray" "(Ljava/lang/String;[J)V" :ret :void :args
  ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/BaseBundle;" "putDoubleArray" "(Ljava/lang/String;[D)V" :ret :void :args
  ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/BaseBundle;" "putStringArray" "(Ljava/lang/String;[Ljava/lang/String;)V" :ret :void :args
  ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/BaseBundle;" "putSerializable" "(Ljava/lang/String;Ljava/io/Serializable;)V" :ret :void
  :args ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/BaseBundle;" "putIntegerArrayList" "(Ljava/lang/String;Ljava/util/ArrayList;)V" :ret
  :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/BaseBundle;" "putStringArrayList" "(Ljava/lang/String;Ljava/util/ArrayList;)V" :ret :void
  :args ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/BaseBundle;" "getBoolean" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/BaseBundle;" "getBoolean" "(Ljava/lang/String;Z)Z" key 0))))
(defjava "Landroid/os/BaseBundle;" "getBoolean" "(Ljava/lang/String;Z)Z" :ret :jboolean :args
  ((key :jstring) (def :jboolean))
  :access (:public)
  (block method
    (let
      ((v (dex-check-cast "Ljava/lang/Boolean;" (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed" "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;" key (dex-const-class "Ljava/lang/Boolean;")))))
      (return-from method
        (if (dex-if-nez v) (dex-invoke-virtual v "Ljava/lang/Boolean;" "booleanValue" "()Z") def)))))
(defjava "Landroid/os/BaseBundle;" "getByte" "(Ljava/lang/String;)B" :ret :jbyte :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "getByte" "(Ljava/lang/String;B)Ljava/lang/Byte;"
          key
          (dex-int-to-byte 0))
        "Ljava/lang/Byte;"
        "byteValue"
        "()B"))))
(defjava "Landroid/os/BaseBundle;" "getByte" "(Ljava/lang/String;B)Ljava/lang/Byte;" :ret :jobject :args
  ((key :jstring) (def :jbyte))
  :access (:public)
  (block method
    (let
      ((v (dex-check-cast "Ljava/lang/Byte;" (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed" "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;" key (dex-const-class "Ljava/lang/Byte;")))))
      (return-from method
        (dex-invoke-static "Ljava/lang/Byte;" "valueOf" "(B)Ljava/lang/Byte;"
          (if (dex-if-nez v) (dex-invoke-virtual v "Ljava/lang/Byte;" "byteValue" "()B") def))))))
(defjava "Landroid/os/BaseBundle;" "getChar" "(Ljava/lang/String;)C" :ret :jchar :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/BaseBundle;" "getChar" "(Ljava/lang/String;C)C" key
        (dex-int-to-char 0)))))
(defjava "Landroid/os/BaseBundle;" "getChar" "(Ljava/lang/String;C)C" :ret :jchar :args
  ((key :jstring) (def :jchar))
  :access (:public)
  (block method
    (let
      ((v (dex-check-cast "Ljava/lang/Character;" (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed" "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;" key (dex-const-class "Ljava/lang/Character;")))))
      (return-from method
        (if (dex-if-nez v) (dex-invoke-virtual v "Ljava/lang/Character;" "charValue" "()C") def)))))
(defjava "Landroid/os/BaseBundle;" "getShort" "(Ljava/lang/String;)S" :ret :jshort :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/BaseBundle;" "getShort" "(Ljava/lang/String;S)S" key
        (dex-int-to-short 0)))))
(defjava "Landroid/os/BaseBundle;" "getShort" "(Ljava/lang/String;S)S" :ret :jshort :args
  ((key :jstring) (def :jshort))
  :access (:public)
  (block method
    (let
      ((v (dex-check-cast "Ljava/lang/Short;" (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed" "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;" key (dex-const-class "Ljava/lang/Short;")))))
      (return-from method
        (if (dex-if-nez v) (dex-invoke-virtual v "Ljava/lang/Short;" "shortValue" "()S") def)))))
(defjava "Landroid/os/BaseBundle;" "getInt" "(Ljava/lang/String;)I" :ret :jint :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/BaseBundle;" "getInt" "(Ljava/lang/String;I)I" key 0))))
(defjava "Landroid/os/BaseBundle;" "getInt" "(Ljava/lang/String;I)I" :ret :jint :args
  ((key :jstring) (def :jint))
  :access (:public)
  (block method
    (let
      ((v (dex-check-cast "Ljava/lang/Integer;" (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed" "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;" key (dex-const-class "Ljava/lang/Integer;")))))
      (return-from method
        (if (dex-if-nez v) (dex-invoke-virtual v "Ljava/lang/Integer;" "intValue" "()I") def)))))
(defjava "Landroid/os/BaseBundle;" "getLong" "(Ljava/lang/String;)J" :ret :jlong :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/BaseBundle;" "getLong" "(Ljava/lang/String;J)J" key
        (dex-int-to-long 0)))))
(defjava "Landroid/os/BaseBundle;" "getLong" "(Ljava/lang/String;J)J" :ret :jlong :args
  ((key :jstring) (def :jlong))
  :access (:public)
  (block method
    (let
      ((v (dex-check-cast "Ljava/lang/Long;" (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed" "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;" key (dex-const-class "Ljava/lang/Long;")))))
      (return-from method (if (dex-if-nez v) (dex-invoke-virtual v "Ljava/lang/Long;" "longValue" "()J") def)))))
(defjava "Landroid/os/BaseBundle;" "getFloat" "(Ljava/lang/String;)F" :ret :jfloat :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/BaseBundle;" "getFloat" "(Ljava/lang/String;F)F" key
        (dex-int-to-float 0)))))
(defjava "Landroid/os/BaseBundle;" "getFloat" "(Ljava/lang/String;F)F" :ret :jfloat :args
  ((key :jstring) (def :jfloat))
  :access (:public)
  (block method
    (let
      ((v (dex-check-cast "Ljava/lang/Float;" (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed" "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;" key (dex-const-class "Ljava/lang/Float;")))))
      (return-from method
        (if (dex-if-nez v) (dex-invoke-virtual v "Ljava/lang/Float;" "floatValue" "()F") def)))))
(defjava "Landroid/os/BaseBundle;" "getDouble" "(Ljava/lang/String;)D" :ret :jdouble :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/BaseBundle;" "getDouble" "(Ljava/lang/String;D)D" key
        (dex-int-to-double 0)))))
(defjava "Landroid/os/BaseBundle;" "getDouble" "(Ljava/lang/String;D)D" :ret :jdouble :args
  ((key :jstring) (def :jdouble))
  :access (:public)
  (block method
    (let
      ((v (dex-check-cast "Ljava/lang/Double;" (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed" "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;" key (dex-const-class "Ljava/lang/Double;")))))
      (return-from method
        (if (dex-if-nez v) (dex-invoke-virtual v "Ljava/lang/Double;" "doubleValue" "()D") def)))))
(defjava "Landroid/os/BaseBundle;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/String;"
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Ljava/lang/String;"))))))
(defjava "Landroid/os/BaseBundle;" "getString" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((key :jstring) (def :jstring))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/os/BaseBundle;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" key)))
      (return-from method (if (dex-if-nez v) v def)))))
(defjava "Landroid/os/BaseBundle;" "getCharSequence" "(Ljava/lang/String;)Ljava/lang/CharSequence;" :ret
  :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/CharSequence;"
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Ljava/lang/CharSequence;"))))))
(defjava "Landroid/os/BaseBundle;" "getCharSequence"
  "(Ljava/lang/String;Ljava/lang/CharSequence;)Ljava/lang/CharSequence;"
  :ret :jobject
  :args ((key :jstring) (def :jobject))
  :access (:public)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/os/BaseBundle;" "getCharSequence" "(Ljava/lang/String;)Ljava/lang/CharSequence;" key)))
      (return-from method (if (dex-if-nez v) v def)))))
(defjava "Landroid/os/BaseBundle;" "getBooleanArray" "(Ljava/lang/String;)[Z" :ret :jarray :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[Z"
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "[Z"))))))
(defjava "Landroid/os/BaseBundle;" "getIntArray" "(Ljava/lang/String;)[I" :ret :jarray :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[I"
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "[I"))))))
(defjava "Landroid/os/BaseBundle;" "getLongArray" "(Ljava/lang/String;)[J" :ret :jarray :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[J"
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "[J"))))))
(defjava "Landroid/os/BaseBundle;" "getDoubleArray" "(Ljava/lang/String;)[D" :ret :jarray :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[D"
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "[D"))))))
(defjava "Landroid/os/BaseBundle;" "getStringArray" "(Ljava/lang/String;)[Ljava/lang/String;" :ret :jarray
  :args ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[Ljava/lang/String;"
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "[Ljava/lang/String;"))))))
(defjava "Landroid/os/BaseBundle;" "getSerializable" "(Ljava/lang/String;)Ljava/io/Serializable;" :ret :jobject
  :args ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/io/Serializable;"
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Ljava/io/Serializable;"))))))
(defjava "Landroid/os/BaseBundle;" "getSerializable"
  "(Ljava/lang/String;Ljava/lang/Class;)Ljava/io/Serializable;"
  :ret :jobject
  :args ((key :jstring) (clazz :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/io/Serializable;"
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          clazz)))))
(defjava "Landroid/os/BaseBundle;" "getIntegerArrayList" "(Ljava/lang/String;)Ljava/util/ArrayList;" :ret
  :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/util/ArrayList;"
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Ljava/util/ArrayList;"))))))
(defjava "Landroid/os/BaseBundle;" "getStringArrayList" "(Ljava/lang/String;)Ljava/util/ArrayList;" :ret
  :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/util/ArrayList;"
        (dex-invoke-virtual this "Landroid/os/BaseBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Ljava/util/ArrayList;"))))))
(defjava "Landroid/os/BaseBundle;" "toString" "()Ljava/lang/String;" :ret :jstring :args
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
            (dex-invoke-virtual this "Landroid/os/BaseBundle;" "getClass" "()Ljava/lang/Class;")
            "Ljava/lang/Class;"
            "getSimpleName"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/os/BatteryManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/BatteryManager.java")
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_STATUS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "status"))
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_HEALTH" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "health"))
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_PRESENT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "present"))
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_LEVEL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "level"))
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_SCALE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "scale"))
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_ICON_SMALL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "icon-small"))
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_PLUGGED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "plugged"))
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_VOLTAGE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "voltage"))
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_TEMPERATURE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "temperature"))
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_TECHNOLOGY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "technology"))
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_BATTERY_LOW" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "battery_low"))
(defjava-field "Landroid/os/BatteryManager;" "EXTRA_CYCLE_COUNT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.os.extra.CYCLE_COUNT"))
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_STATUS_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_STATUS_CHARGING" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_STATUS_DISCHARGING" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_STATUS_NOT_CHARGING" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_STATUS_FULL" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_HEALTH_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_HEALTH_GOOD" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_HEALTH_OVERHEAT" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_HEALTH_DEAD" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_HEALTH_OVER_VOLTAGE" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_HEALTH_UNSPECIFIED_FAILURE" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_HEALTH_COLD" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_PLUGGED_AC" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_PLUGGED_USB" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_PLUGGED_WIRELESS" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_PLUGGED_DOCK" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_PROPERTY_CHARGE_COUNTER" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_PROPERTY_CURRENT_NOW" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_PROPERTY_CURRENT_AVERAGE" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_PROPERTY_CAPACITY" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_PROPERTY_ENERGY_COUNTER" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/os/BatteryManager;" "BATTERY_PROPERTY_STATUS" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/os/BatteryManager;" "ACTION_CHARGING" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.os.action.CHARGING"))
(defjava-field "Landroid/os/BatteryManager;" "ACTION_DISCHARGING" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.os.action.DISCHARGING"))
(defjava "Landroid/os/BatteryManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/BatteryManager;" "isCharging" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/BatteryManager;" "getIntProperty" "(I)I" :ret :jint :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (block switch-1
        (let
          ((%switch-2 id))
          (tagbody
            (dex-sparse-switch %switch-2 ((4) case-3) ((6) case-4) (:default case-5))
            case-3
            (return-from switch-1 100)
            case-4
            (return-from switch-1 (dex-sget "Landroid/os/BatteryManager;" "BATTERY_STATUS_FULL" "I"))
            case-5
            (return-from switch-1 (dex-sget "Ljava/lang/Integer;" "MIN_VALUE" "I"))))))))
(defjava "Landroid/os/BatteryManager;" "getLongProperty" "(I)J" :ret :jlong :args
  ((id :jint))
  :access (:public)
  (block method (return-from method (dex-sget-wide "Ljava/lang/Long;" "MIN_VALUE" "J"))))
(defjava "Landroid/os/BatteryManager;" "computeChargeTimeRemaining" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long 0))))
(defjava-class "Landroid/os/Binder;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/IBinder;")
  :access (:public)
  :source "android/os/Binder.java")
(defjava-field "Landroid/os/Binder;" "owner" "Landroid/os/IInterface;" :type :jobject :access (:private))
(defjava-field "Landroid/os/Binder;" "descriptor" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava "Landroid/os/Binder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Binder;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((descriptor :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/Binder;" "descriptor" "Ljava/lang/String;" descriptor)))
(defjava "Landroid/os/Binder;" "getCallingPid" "()I" :ret :jint :args
  ()
  :access (:public :static :final)
  (block method (return-from method (dex-invoke-static "Landroid/os/Process;" "myPid" "()I"))))
(defjava "Landroid/os/Binder;" "getCallingUid" "()I" :ret :jint :args
  ()
  :access (:public :static :final)
  (block method (return-from method (dex-invoke-static "Landroid/os/Process;" "myUid" "()I"))))
(defjava "Landroid/os/Binder;" "getCallingUserHandle" "()Landroid/os/UserHandle;" :ret :jobject :args
  ()
  :access (:public :static :final)
  (block method
    (return-from method (dex-sget-object "Landroid/os/UserHandle;" "OWNER" "Landroid/os/UserHandle;"))))
(defjava "Landroid/os/Binder;" "clearCallingIdentity" "()J" :ret :jlong :args
  ()
  :access (:public :static :final)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/os/Binder;" "restoreCallingIdentity" "(J)V" :ret :void :args
  ((token :jlong))
  :access (:public :static :final)
  (block method))
(defjava "Landroid/os/Binder;" "flushPendingCommands" "()V" :ret :void :args
  ()
  :access (:public :static :final)
  (block method))
(defjava "Landroid/os/Binder;" "isProxy" "(Landroid/os/IInterface;)Z" :ret :jboolean :args
  ((iface :jobject))
  :access (:public :static :final)
  (block method (return-from method 0)))
(defjava "Landroid/os/Binder;" "attachInterface" "(Landroid/os/IInterface;Ljava/lang/String;)V" :ret :void
  :args ((owner :jobject) (descriptor :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/os/Binder;" "owner" "Landroid/os/IInterface;" owner)
    (dex-iput-object this "Landroid/os/Binder;" "descriptor" "Ljava/lang/String;" descriptor)))
(defjava "Landroid/os/Binder;" "getInterfaceDescriptor" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/os/Binder;" "descriptor" "Ljava/lang/String;"))))
(defjava "Landroid/os/Binder;" "pingBinder" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/Binder;" "isBinderAlive" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/Binder;" "queryLocalInterface" "(Ljava/lang/String;)Landroid/os/IInterface;" :ret
  :jobject :args
  ((descriptor :jstring))
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-nez (dex-iget-object this "Landroid/os/Binder;" "descriptor" "Ljava/lang/String;"))
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/os/Binder;" "descriptor" "Ljava/lang/String;")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              descriptor)))
        (dex-iget-object this "Landroid/os/Binder;" "owner" "Landroid/os/IInterface;")
        0))))
(defjava "Landroid/os/Binder;" "dump" "(Ljava/io/FileDescriptor;[Ljava/lang/String;)V" :ret :void :args
  ((fd :jobject) (args :jarray))
  :access (:public)
  (block method))
(defjava "Landroid/os/Binder;" "dumpAsync" "(Ljava/io/FileDescriptor;[Ljava/lang/String;)V" :ret :void :args
  ((fd :jobject) (args :jarray))
  :access (:public)
  (block method))
(defjava "Landroid/os/Binder;" "onTransact" "(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z" :ret :jboolean :args
  ((code :jint) (data :jobject) (reply :jobject) (flags :jint))
  :access (:protected)
  (block method
    (when
      (dex-if-eq code (dex-sget "Landroid/os/IBinder;" "INTERFACE_TRANSACTION" "I"))
      (progn
        (dex-invoke-virtual reply "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
          (dex-invoke-virtual this "Landroid/os/Binder;" "getInterfaceDescriptor" "()Ljava/lang/String;"))
        (return-from method 1)))
    (return-from method 0)))
(defjava "Landroid/os/Binder;" "transact" "(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z" :ret :jboolean :args
  ((code :jint) (data :jobject) (reply :jobject) (flags :jint))
  :access (:public :final)
  (block method
    (when (dex-if-nez data) (dex-invoke-virtual data "Landroid/os/Parcel;" "setDataPosition" "(I)V" 0))
    (let
      ((r (dex-invoke-virtual this "Landroid/os/Binder;" "onTransact" "(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z" code data reply flags)))
      (when (dex-if-nez reply) (dex-invoke-virtual reply "Landroid/os/Parcel;" "setDataPosition" "(I)V" 0))
      (return-from method r))))
(defjava "Landroid/os/Binder;" "linkToDeath" "(Landroid/os/IBinder$DeathRecipient;I)V" :ret :void :args
  ((recipient :jobject) (flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/os/Binder;" "unlinkToDeath" "(Landroid/os/IBinder$DeathRecipient;I)Z" :ret :jboolean :args
  ((recipient :jobject) (flags :jint))
  :access (:public)
  (block method (return-from method 1)))
(defjava-class "Landroid/os/Build;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/Build.java")
(defjava-field "Landroid/os/Build;" "UNKNOWN" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "unknown"))
(defjava-field "Landroid/os/Build;" "ID" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "BP2A.250605.031"))
(defjava-field "Landroid/os/Build;" "DISPLAY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "ScarletNX"))
(defjava-field "Landroid/os/Build;" "PRODUCT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "scarletnx"))
(defjava-field "Landroid/os/Build;" "DEVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "scarletnx"))
(defjava-field "Landroid/os/Build;" "BOARD" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "scarletnx"))
(defjava-field "Landroid/os/Build;" "CPU_ABI" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "arm64-v8a"))
(defjava-field "Landroid/os/Build;" "CPU_ABI2" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string ""))
(defjava-field "Landroid/os/Build;" "MANUFACTURER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "ScarletNX"))
(defjava-field "Landroid/os/Build;" "BRAND" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "scarletnx"))
(defjava-field "Landroid/os/Build;" "MODEL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "ScarletNX"))
(defjava-field "Landroid/os/Build;" "SOC_MANUFACTURER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "unknown"))
(defjava-field "Landroid/os/Build;" "SOC_MODEL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "unknown"))
(defjava-field "Landroid/os/Build;" "BOOTLOADER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "unknown"))
(defjava-field "Landroid/os/Build;" "RADIO" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "unknown"))
(defjava-field "Landroid/os/Build;" "HARDWARE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "scarletnx"))
(defjava-field "Landroid/os/Build;" "SKU" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "unknown"))
(defjava-field "Landroid/os/Build;" "ODM_SKU" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "unknown"))
(defjava-field "Landroid/os/Build;" "IS_EMULATOR" "Z" :type :jboolean :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/os/Build;" "SERIAL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "unknown"))
(defjava-field "Landroid/os/Build;" "SUPPORTED_ABIS" "[Ljava/lang/String;" :type :jarray :access
  (:public :static :final))
(defjava-field "Landroid/os/Build;" "SUPPORTED_32_BIT_ABIS" "[Ljava/lang/String;" :type :jarray :access
  (:public :static :final))
(defjava-field "Landroid/os/Build;" "SUPPORTED_64_BIT_ABIS" "[Ljava/lang/String;" :type :jarray :access
  (:public :static :final))
(defjava-field "Landroid/os/Build;" "TYPE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "user"))
(defjava-field "Landroid/os/Build;" "TAGS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "release-keys"))
(defjava-field "Landroid/os/Build;" "FINGERPRINT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "scarletnx/scarletnx/scarletnx:16/BP2A.250605.031/1:user/release-keys"))
(defjava-field "Landroid/os/Build;" "TIME" "J" :type :jlong :access (:public :static :final) :value 0)
(defjava-field "Landroid/os/Build;" "USER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "scarletnx"))
(defjava-field "Landroid/os/Build;" "HOST" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "scarletnx"))
(defjava-field "Landroid/os/Build;" "IS_DEBUGGABLE" "Z" :type :jboolean :access
  (:public :static :final)
  :value 0)
(defjava "Landroid/os/Build;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Build;" "getSerial" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-sget-object "Landroid/os/Build;" "UNKNOWN" "Ljava/lang/String;"))))
(defjava "Landroid/os/Build;" "getRadioVersion" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/Build;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/Build;" "SUPPORTED_ABIS" "[Ljava/lang/String;"
      (let
        ((%array-1 (dex-new-array "[Ljava/lang/String;" 1)))
        (dex-aput-object %array-1 0 (dex-const-string "arm64-v8a"))
        %array-1))
    (dex-sput-object "Landroid/os/Build;" "SUPPORTED_32_BIT_ABIS" "[Ljava/lang/String;"
      (let ((%array-2 (dex-new-array "[Ljava/lang/String;" 0))) %array-2))
    (dex-sput-object "Landroid/os/Build;" "SUPPORTED_64_BIT_ABIS" "[Ljava/lang/String;"
      (let
        ((%array-3 (dex-new-array "[Ljava/lang/String;" 1)))
        (dex-aput-object %array-3 0 (dex-const-string "arm64-v8a"))
        %array-3))))
(defjava-class "Landroid/os/Build$VERSION;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/os/Build.java"
  :outer "Landroid/os/Build;")
(defjava-field "Landroid/os/Build$VERSION;" "INCREMENTAL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "1"))
(defjava-field "Landroid/os/Build$VERSION;" "RELEASE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "16"))
(defjava-field "Landroid/os/Build$VERSION;" "RELEASE_OR_CODENAME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "16"))
(defjava-field "Landroid/os/Build$VERSION;" "RELEASE_OR_PREVIEW_DISPLAY" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "16"))
(defjava-field "Landroid/os/Build$VERSION;" "BASE_OS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string ""))
(defjava-field "Landroid/os/Build$VERSION;" "SECURITY_PATCH" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "2025-06-05"))
(defjava-field "Landroid/os/Build$VERSION;" "MEDIA_PERFORMANCE_CLASS" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/os/Build$VERSION;" "SDK" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "36"))
(defjava-field "Landroid/os/Build$VERSION;" "SDK_INT" "I" :type :jint :access
  (:public :static :final)
  :value 36)
(defjava-field "Landroid/os/Build$VERSION;" "SDK_INT_FULL" "I" :type :jint :access
  (:public :static :final)
  :value 3600000)
(defjava-field "Landroid/os/Build$VERSION;" "PREVIEW_SDK_INT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/os/Build$VERSION;" "CODENAME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "REL"))
(defjava "Landroid/os/Build$VERSION;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/os/Build$VERSION_CODES;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/os/Build.java"
  :outer "Landroid/os/Build;")
(defjava-field "Landroid/os/Build$VERSION_CODES;" "CUR_DEVELOPMENT" "I" :type :jint :access
  (:public :static :final)
  :value 10000)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "BASE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "BASE_1_1" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "CUPCAKE" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "DONUT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "ECLAIR" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "ECLAIR_0_1" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "ECLAIR_MR1" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "FROYO" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "GINGERBREAD" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "GINGERBREAD_MR1" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "HONEYCOMB" "I" :type :jint :access
  (:public :static :final)
  :value 11)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "HONEYCOMB_MR1" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "HONEYCOMB_MR2" "I" :type :jint :access
  (:public :static :final)
  :value 13)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "ICE_CREAM_SANDWICH" "I" :type :jint :access
  (:public :static :final)
  :value 14)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "ICE_CREAM_SANDWICH_MR1" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "JELLY_BEAN" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "JELLY_BEAN_MR1" "I" :type :jint :access
  (:public :static :final)
  :value 17)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "JELLY_BEAN_MR2" "I" :type :jint :access
  (:public :static :final)
  :value 18)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "KITKAT" "I" :type :jint :access
  (:public :static :final)
  :value 19)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "KITKAT_WATCH" "I" :type :jint :access
  (:public :static :final)
  :value 20)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "LOLLIPOP" "I" :type :jint :access
  (:public :static :final)
  :value 21)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "LOLLIPOP_MR1" "I" :type :jint :access
  (:public :static :final)
  :value 22)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "M" "I" :type :jint :access
  (:public :static :final)
  :value 23)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "N" "I" :type :jint :access
  (:public :static :final)
  :value 24)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "N_MR1" "I" :type :jint :access
  (:public :static :final)
  :value 25)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "O" "I" :type :jint :access
  (:public :static :final)
  :value 26)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "O_MR1" "I" :type :jint :access
  (:public :static :final)
  :value 27)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "P" "I" :type :jint :access
  (:public :static :final)
  :value 28)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "Q" "I" :type :jint :access
  (:public :static :final)
  :value 29)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "R" "I" :type :jint :access
  (:public :static :final)
  :value 30)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "S" "I" :type :jint :access
  (:public :static :final)
  :value 31)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "S_V2" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "TIRAMISU" "I" :type :jint :access
  (:public :static :final)
  :value 33)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "UPSIDE_DOWN_CAKE" "I" :type :jint :access
  (:public :static :final)
  :value 34)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "VANILLA_ICE_CREAM" "I" :type :jint :access
  (:public :static :final)
  :value 35)
(defjava-field "Landroid/os/Build$VERSION_CODES;" "BAKLAVA" "I" :type :jint :access
  (:public :static :final)
  :value 36)
(defjava "Landroid/os/Build$VERSION_CODES;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/os/Build$VERSION_CODES_FULL;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/os/Build.java"
  :outer "Landroid/os/Build;")
(defjava-field "Landroid/os/Build$VERSION_CODES_FULL;" "BAKLAVA" "I" :type :jint :access
  (:public :static :final)
  :value 3600000)
(defjava "Landroid/os/Build$VERSION_CODES_FULL;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/os/Build$Partition;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/os/Build.java"
  :outer "Landroid/os/Build;")
(defjava-field "Landroid/os/Build$Partition;" "PARTITION_NAME_SYSTEM" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "system"))
(defjava "Landroid/os/Build$Partition;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/os/Bundle;" :super "Landroid/os/BaseBundle;" :interfaces
  ("Ljava/lang/Cloneable;" "Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/os/Bundle.java")
(defjava-field "Landroid/os/Bundle;" "EMPTY" "Landroid/os/Bundle;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/os/Bundle;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/os/Bundle;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/os/BaseBundle;" "<init>" "()V")))
(defjava "Landroid/os/Bundle;" "<init>" "(I)V" :ret :void :args
  ((capacity :jint))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/os/BaseBundle;" "<init>" "(I)V" capacity)))
(defjava "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V" :ret :void :args
  ((b :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/os/BaseBundle;" "<init>" "(Landroid/os/BaseBundle;)V" b)))
(defjava "Landroid/os/Bundle;" "<init>" "(Landroid/os/PersistableBundle;)V" :ret :void :args
  ((b :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/os/BaseBundle;" "<init>" "(Landroid/os/BaseBundle;)V" b)))
(defjava "Landroid/os/Bundle;" "<init>" "(Ljava/lang/ClassLoader;)V" :ret :void :args
  ((loader :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/BaseBundle;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/BaseBundle;" "classLoader" "Ljava/lang/ClassLoader;" loader)))
(defjava "Landroid/os/Bundle;" "forPair" "(Ljava/lang/String;Ljava/lang/String;)Landroid/os/Bundle;" :ret
  :jobject :args
  ((key :jstring) (value :jstring))
  :access (:public :static)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Landroid/os/Bundle;"))) (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(I)V" 1) %new-1)))
      (dex-invoke-virtual b "Landroid/os/Bundle;" "putString" "(Ljava/lang/String;Ljava/lang/String;)V" key
        value)
      (return-from method b))))
(defjava "Landroid/os/Bundle;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V" this)
        %new-1))))
(defjava "Landroid/os/Bundle;" "deepCopy" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V" this)
        %new-1))))
(defjava "Landroid/os/Bundle;" "setClassLoader" "(Ljava/lang/ClassLoader;)V" :ret :void :args
  ((loader :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/os/BaseBundle;" "classLoader" "Ljava/lang/ClassLoader;" loader)))
(defjava "Landroid/os/Bundle;" "getClassLoader" "()Ljava/lang/ClassLoader;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/os/BaseBundle;" "classLoader" "Ljava/lang/ClassLoader;"))))
(defjava "Landroid/os/Bundle;" "hasFileDescriptors" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/Bundle;" "putAll" "(Landroid/os/Bundle;)V" :ret :void :args
  ((bundle :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "putAll"
      "(Ljava/util/Map;)V"
      (dex-iget-object bundle "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;"))))
(defjava "Landroid/os/Bundle;" "putBundle" "(Ljava/lang/String;Landroid/os/Bundle;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putBinder" "(Ljava/lang/String;Landroid/os/IBinder;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putParcelable" "(Ljava/lang/String;Landroid/os/Parcelable;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putParcelableArray" "(Ljava/lang/String;[Landroid/os/Parcelable;)V" :ret :void
  :args ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putParcelableArrayList" "(Ljava/lang/String;Ljava/util/ArrayList;)V" :ret :void
  :args ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putSparseParcelableArray" "(Ljava/lang/String;Landroid/util/SparseArray;)V"
  :ret :void
  :args ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putSize" "(Ljava/lang/String;Landroid/util/Size;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putSizeF" "(Ljava/lang/String;Landroid/util/SizeF;)V" :ret :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putByteArray" "(Ljava/lang/String;[B)V" :ret :void :args
  ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putShortArray" "(Ljava/lang/String;[S)V" :ret :void :args
  ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putCharArray" "(Ljava/lang/String;[C)V" :ret :void :args
  ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putFloatArray" "(Ljava/lang/String;[F)V" :ret :void :args
  ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putCharSequenceArray" "(Ljava/lang/String;[Ljava/lang/CharSequence;)V" :ret
  :void :args
  ((key :jstring) (value :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "putCharSequenceArrayList" "(Ljava/lang/String;Ljava/util/ArrayList;)V" :ret
  :void :args
  ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/Bundle;" "getBundle" "(Ljava/lang/String;)Landroid/os/Bundle;" :ret :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/Bundle;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Landroid/os/Bundle;"))))))
(defjava "Landroid/os/Bundle;" "getBinder" "(Ljava/lang/String;)Landroid/os/IBinder;" :ret :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/IBinder;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Landroid/os/IBinder;"))))))
(defjava "Landroid/os/Bundle;" "getParcelable" "(Ljava/lang/String;)Landroid/os/Parcelable;" :ret :jobject
  :args ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/Parcelable;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Landroid/os/Parcelable;"))))))
(defjava "Landroid/os/Bundle;" "getParcelable" "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;" :ret
  :jobject :args
  ((key :jstring) (clazz :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
        "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
        key
        clazz))))
(defjava "Landroid/os/Bundle;" "getParcelableArray" "(Ljava/lang/String;)[Landroid/os/Parcelable;" :ret :jarray
  :args ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[Landroid/os/Parcelable;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "[Landroid/os/Parcelable;"))))))
(defjava "Landroid/os/Bundle;" "getParcelableArray" "(Ljava/lang/String;Ljava/lang/Class;)[Ljava/lang/Object;"
  :ret :jarray
  :args ((key :jstring) (clazz :jclass))
  :access (:public)
  (block method
    (let
      ((a (dex-invoke-virtual this "Landroid/os/Bundle;" "getParcelableArray" "(Ljava/lang/String;)[Landroid/os/Parcelable;" key)))
      (when (dex-if-eqz a) (return-from method 0))
      (let
        ((out (dex-check-cast "[Ljava/lang/Object;" (dex-invoke-static "Ljava/lang/reflect/Array;" "newInstance" "(Ljava/lang/Class;I)Ljava/lang/Object;" clazz (dex-array-length a)))))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i (dex-array-length a)) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 out) (%index-4 i))
                  (dex-aput-object %array-3 %index-4
                    (dex-invoke-virtual clazz "Ljava/lang/Class;" "cast"
                      "(Ljava/lang/Object;)Ljava/lang/Object;"
                      (dex-aget-object a i)))))
              (setq i (dex-add-int i 1)))))
        (return-from method out)))))
(defjava "Landroid/os/Bundle;" "getParcelableArrayList" "(Ljava/lang/String;)Ljava/util/ArrayList;" :ret
  :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/util/ArrayList;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Ljava/util/ArrayList;"))))))
(defjava "Landroid/os/Bundle;" "getParcelableArrayList"
  "(Ljava/lang/String;Ljava/lang/Class;)Ljava/util/ArrayList;"
  :ret :jobject
  :args ((key :jstring) (clazz :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/util/ArrayList;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Ljava/util/ArrayList;"))))))
(defjava "Landroid/os/Bundle;" "getSparseParcelableArray" "(Ljava/lang/String;)Landroid/util/SparseArray;" :ret
  :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/util/SparseArray;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Landroid/util/SparseArray;"))))))
(defjava "Landroid/os/Bundle;" "getSparseParcelableArray"
  "(Ljava/lang/String;Ljava/lang/Class;)Landroid/util/SparseArray;"
  :ret :jobject
  :args ((key :jstring) (clazz :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/util/SparseArray;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Landroid/util/SparseArray;"))))))
(defjava "Landroid/os/Bundle;" "getSize" "(Ljava/lang/String;)Landroid/util/Size;" :ret :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/util/Size;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Landroid/util/Size;"))))))
(defjava "Landroid/os/Bundle;" "getSizeF" "(Ljava/lang/String;)Landroid/util/SizeF;" :ret :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/util/SizeF;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Landroid/util/SizeF;"))))))
(defjava "Landroid/os/Bundle;" "getByteArray" "(Ljava/lang/String;)[B" :ret :jarray :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[B"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "[B"))))))
(defjava "Landroid/os/Bundle;" "getShortArray" "(Ljava/lang/String;)[S" :ret :jarray :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[S"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "[S"))))))
(defjava "Landroid/os/Bundle;" "getCharArray" "(Ljava/lang/String;)[C" :ret :jarray :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[C"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "[C"))))))
(defjava "Landroid/os/Bundle;" "getFloatArray" "(Ljava/lang/String;)[F" :ret :jarray :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[F"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "[F"))))))
(defjava "Landroid/os/Bundle;" "getCharSequenceArray" "(Ljava/lang/String;)[Ljava/lang/CharSequence;" :ret
  :jarray :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[Ljava/lang/CharSequence;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "[Ljava/lang/CharSequence;"))))))
(defjava "Landroid/os/Bundle;" "getCharSequenceArrayList" "(Ljava/lang/String;)Ljava/util/ArrayList;" :ret
  :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/util/ArrayList;"
        (dex-invoke-virtual this "Landroid/os/Bundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Ljava/util/ArrayList;"))))))
(defjava "Landroid/os/Bundle;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/Bundle;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeBundle" "(Landroid/os/Bundle;)V" this)))
(defjava "Landroid/os/Bundle;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/Bundle;" "EMPTY" "Landroid/os/Bundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))
    (dex-sput-object "Landroid/os/Bundle;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-2 (dex-new-instance "Landroid/os/Bundle$1;")))
        (dex-invoke-direct %new-2 "Landroid/os/Bundle$1;" "<init>" "()V")
        %new-2))))
(defjava-class "Landroid/os/Bundle$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/Bundle.java")
(defjava "Landroid/os/Bundle$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Bundle$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/os/Bundle;" :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual in "Landroid/os/Parcel;" "readBundle" "()Landroid/os/Bundle;"))))
(defjava "Landroid/os/Bundle$1;" "newArray" "(I)[Landroid/os/Bundle;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/Bundle;" size))))
(defjava-class "Landroid/os/CancellationSignal;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/os/CancellationSignal.java")
(defjava-field "Landroid/os/CancellationSignal;" "canceled" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/os/CancellationSignal;" "listener" "Landroid/os/CancellationSignal$OnCancelListener;"
  :type :jobject
  :access (:private))
(defjava "Landroid/os/CancellationSignal;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/CancellationSignal;" "isCanceled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method (dex-iget-boolean this "Landroid/os/CancellationSignal;" "canceled" "Z"))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/CancellationSignal;" "throwIfCanceled" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-invoke-virtual this "Landroid/os/CancellationSignal;" "isCanceled" "()Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Landroid/os/OperationCanceledException;")))
          (dex-invoke-direct %new-1 "Landroid/os/OperationCanceledException;" "<init>" "()V")
          %new-1)))))
(defjava "Landroid/os/CancellationSignal;" "cancel" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((l 0))
      (let
        ((%monitor-1 this))
        (dex-monitor-enter %monitor-1)
        (unwind-protect
          (progn
            (when
              (dex-if-nez (dex-iget-boolean this "Landroid/os/CancellationSignal;" "canceled" "Z"))
              (return-from method))
            (dex-iput-boolean this "Landroid/os/CancellationSignal;" "canceled" "Z" 1)
            (setq l
              (dex-iget-object this "Landroid/os/CancellationSignal;" "listener"
                "Landroid/os/CancellationSignal$OnCancelListener;")))
          (dex-monitor-exit %monitor-1)))
      (when
        (dex-if-nez l)
        (dex-invoke-interface l "Landroid/os/CancellationSignal$OnCancelListener;" "onCancel" "()V")))))
(defjava "Landroid/os/CancellationSignal;" "setOnCancelListener"
  "(Landroid/os/CancellationSignal$OnCancelListener;)V"
  :ret :void
  :args ((l :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (when
            (dex-if-eq
              (dex-iget-object this "Landroid/os/CancellationSignal;" "listener"
                "Landroid/os/CancellationSignal$OnCancelListener;")
              l)
            (return-from method))
          (dex-iput-object this "Landroid/os/CancellationSignal;" "listener"
            "Landroid/os/CancellationSignal$OnCancelListener;"
            l)
          (when
            (or
              (not (dex-if-nez (dex-iget-boolean this "Landroid/os/CancellationSignal;" "canceled" "Z")))
              (dex-if-eqz l))
            (return-from method)))
        (dex-monitor-exit %monitor-1)))
    (dex-invoke-interface l "Landroid/os/CancellationSignal$OnCancelListener;" "onCancel" "()V")))
(defjava-class "Landroid/os/CancellationSignal$OnCancelListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/os/CancellationSignal.java"
  :outer "Landroid/os/CancellationSignal;")
(defjava "Landroid/os/CancellationSignal$OnCancelListener;" "onCancel" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/os/CombinedVibration;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :abstract)
  :source "android/os/CombinedVibration.java")
(defjava-field "Landroid/os/CombinedVibration;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/os/CombinedVibration;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/CombinedVibration;" "createParallel"
  "(Landroid/os/VibrationEffect;)Landroid/os/CombinedVibration;"
  :ret :jobject
  :args ((effect :jobject))
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz effect)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "effect must not be null"))
          %new-1)))
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/os/CombinedVibration$Mono;")))
        (dex-invoke-direct %new-2 "Landroid/os/CombinedVibration$Mono;" "<init>"
          "(Landroid/os/VibrationEffect;)V"
          effect)
        %new-2))))
(defjava "Landroid/os/CombinedVibration;" "startParallel"
  "()Landroid/os/CombinedVibration$ParallelCombination;"
  :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/CombinedVibration$ParallelCombination;")))
        (dex-invoke-direct %new-1 "Landroid/os/CombinedVibration$ParallelCombination;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/CombinedVibration;" "getDuration" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long -1))))
(defjava "Landroid/os/CombinedVibration;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/CombinedVibration;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/os/CombinedVibration;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/CombinedVibration;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/CombinedVibration$1;")))
        (dex-invoke-direct %new-1 "Landroid/os/CombinedVibration$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/CombinedVibration$Mono;" :super "Landroid/os/CombinedVibration;" :access
  (:private :static :final)
  :source "android/os/CombinedVibration.java"
  :outer "Landroid/os/CombinedVibration;")
(defjava-field "Landroid/os/CombinedVibration$Mono;" "effect" "Landroid/os/VibrationEffect;" :type :jobject
  :access (:final))
(defjava "Landroid/os/CombinedVibration$Mono;" "<init>" "(Landroid/os/VibrationEffect;)V" :ret :void :args
  ((effect :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/CombinedVibration;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/CombinedVibration$Mono;" "effect" "Landroid/os/VibrationEffect;" effect)))
(defjava-class "Landroid/os/CombinedVibration$Stereo;" :super "Landroid/os/CombinedVibration;" :access
  (:private :static :final)
  :source "android/os/CombinedVibration.java"
  :outer "Landroid/os/CombinedVibration;")
(defjava-field "Landroid/os/CombinedVibration$Stereo;" "effects" "Landroid/util/SparseArray;" :type :jobject
  :access (:final))
(defjava "Landroid/os/CombinedVibration$Stereo;" "<init>" "(Landroid/util/SparseArray;)V" :ret :void :args
  ((effects :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/CombinedVibration;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/CombinedVibration$Stereo;" "effects" "Landroid/util/SparseArray;"
      effects)))
(defjava-class "Landroid/os/CombinedVibration$ParallelCombination;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/os/CombinedVibration.java"
  :outer "Landroid/os/CombinedVibration;")
(defjava-field "Landroid/os/CombinedVibration$ParallelCombination;" "effects" "Landroid/util/SparseArray;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/os/CombinedVibration$ParallelCombination;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/CombinedVibration$ParallelCombination;" "effects"
      "Landroid/util/SparseArray;"
      (let
        ((%new-1 (dex-new-instance "Landroid/util/SparseArray;")))
        (dex-invoke-direct %new-1 "Landroid/util/SparseArray;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/CombinedVibration$ParallelCombination;" "addVibrator"
  "(ILandroid/os/VibrationEffect;)Landroid/os/CombinedVibration$ParallelCombination;"
  :ret :jobject
  :args ((vibrator-id :jint) (effect :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/CombinedVibration$ParallelCombination;" "effects"
        "Landroid/util/SparseArray;")
      "Landroid/util/SparseArray;"
      "put"
      "(ILjava/lang/Object;)V"
      vibrator-id
      effect)
    (return-from method this)))
(defjava "Landroid/os/CombinedVibration$ParallelCombination;" "combine" "()Landroid/os/CombinedVibration;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-eqz
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/CombinedVibration$ParallelCombination;" "effects"
            "Landroid/util/SparseArray;")
          "Landroid/util/SparseArray;"
          "size"
          "()I"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Combination must have at least one element to combine."))
          %new-1)))
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/os/CombinedVibration$Stereo;")))
        (dex-invoke-direct %new-2 "Landroid/os/CombinedVibration$Stereo;" "<init>"
          "(Landroid/util/SparseArray;)V"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/os/CombinedVibration$ParallelCombination;" "effects"
              "Landroid/util/SparseArray;")
            "Landroid/util/SparseArray;"
            "clone"
            "()Landroid/util/SparseArray;"))
        %new-2))))
(defjava-class "Landroid/os/CombinedVibration$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/CombinedVibration.java")
(defjava "Landroid/os/CombinedVibration$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/CombinedVibration$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/os/CombinedVibration;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/CombinedVibration;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/os/CombinedVibration$1;" "newArray" "(I)[Landroid/os/CombinedVibration;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/CombinedVibration;" size))))
(defjava-class "Landroid/os/ConditionVariable;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/ConditionVariable.java")
(defjava-field "Landroid/os/ConditionVariable;" "condition" "Z" :type :jboolean :access (:private :volatile))
(defjava "Landroid/os/ConditionVariable;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/ConditionVariable;" "<init>" "(Z)V" :ret :void :args
  ((state :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-boolean this "Landroid/os/ConditionVariable;" "condition" "Z" state)))
(defjava "Landroid/os/ConditionVariable;" "open" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (let
      ((old (dex-iget-boolean this "Landroid/os/ConditionVariable;" "condition" "Z")))
      (dex-iput-boolean this "Landroid/os/ConditionVariable;" "condition" "Z" 1)
      (when
        (not (dex-if-nez old))
        (dex-invoke-virtual this "Landroid/os/ConditionVariable;" "notifyAll" "()V")))))
(defjava "Landroid/os/ConditionVariable;" "close" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method (dex-iput-boolean this "Landroid/os/ConditionVariable;" "condition" "Z" 0)))
(defjava "Landroid/os/ConditionVariable;" "block" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (block break-1
      (loop
        (unless
          (not (dex-if-nez (dex-iget-boolean this "Landroid/os/ConditionVariable;" "condition" "Z")))
          (return-from break-1))
        (block continue-2
          (dex-try
            (dex-invoke-virtual this "Landroid/os/ConditionVariable;" "wait" "()V")
            (:catch ("Ljava/lang/InterruptedException;") e)))))))
(defjava "Landroid/os/ConditionVariable;" "block" "(J)Z" :ret :jboolean :args
  ((timeout-ms :jlong))
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-eqz (dex-cmp-long timeout-ms (dex-int-to-long 0)))
      (progn (dex-invoke-virtual this "Landroid/os/ConditionVariable;" "block" "()V") (return-from method 1)))
    (let
      ((end (dex-add-long (dex-invoke-static "Landroid/os/SystemClock;" "elapsedRealtime" "()J") timeout-ms)))
      (block break-1
        (loop
          (unless
            (not (dex-if-nez (dex-iget-boolean this "Landroid/os/ConditionVariable;" "condition" "Z")))
            (return-from break-1))
          (block continue-2
            (let
              ((left (dex-sub-long end (dex-invoke-static "Landroid/os/SystemClock;" "elapsedRealtime" "()J"))))
              (when (dex-if-lez (dex-cmp-long left (dex-int-to-long 0))) (return-from break-1))
              (dex-try
                (dex-invoke-virtual this "Landroid/os/ConditionVariable;" "wait" "(J)V" left)
                (:catch ("Ljava/lang/InterruptedException;") e))))))
      (return-from method (dex-iget-boolean this "Landroid/os/ConditionVariable;" "condition" "Z")))))
(defjava-class "Landroid/os/CountDownTimer;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/os/CountDownTimer.java")
(defjava-field "Landroid/os/CountDownTimer;" "millisInFuture" "J" :type :jlong :access (:private :final))
(defjava-field "Landroid/os/CountDownTimer;" "countdownInterval" "J" :type :jlong :access (:private :final))
(defjava-field "Landroid/os/CountDownTimer;" "stopTime" "J" :type :jlong :access (:private))
(defjava-field "Landroid/os/CountDownTimer;" "cancelled" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/os/CountDownTimer;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/os/CountDownTimer;" "step" "Ljava/lang/Runnable;" :type :jobject :access
  (:private :final))
(defjava "Landroid/os/CountDownTimer;" "<init>" "(JJ)V" :ret :void :args
  ((millis-in-future :jlong) (count-down-interval :jlong))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/CountDownTimer;" "handler" "Landroid/os/Handler;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/os/CountDownTimer;" "step" "Ljava/lang/Runnable;"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-virtual "Landroid/os/CountDownTimer;" "step" "()V")
        this))
    (dex-iput-wide this "Landroid/os/CountDownTimer;" "millisInFuture" "J" millis-in-future)
    (dex-iput-wide this "Landroid/os/CountDownTimer;" "countdownInterval" "J" count-down-interval)))
(defjava "Landroid/os/CountDownTimer;" "cancel" "()V" :ret :void :args
  ()
  :access (:public :final :synchronized)
  (block method
    (dex-iput-boolean this "Landroid/os/CountDownTimer;" "cancelled" "Z" 1)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/CountDownTimer;" "handler" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "removeCallbacks"
      "(Ljava/lang/Runnable;)V"
      (dex-iget-object this "Landroid/os/CountDownTimer;" "step" "Ljava/lang/Runnable;"))))
(defjava "Landroid/os/CountDownTimer;" "start" "()Landroid/os/CountDownTimer;" :ret :jobject :args
  ()
  :access (:public :final :synchronized)
  (block method
    (dex-iput-boolean this "Landroid/os/CountDownTimer;" "cancelled" "Z" 0)
    (when
      (dex-if-lez
        (dex-cmp-long
          (dex-iget-wide this "Landroid/os/CountDownTimer;" "millisInFuture" "J")
          (dex-int-to-long 0)))
      (progn
        (dex-invoke-virtual this "Landroid/os/CountDownTimer;" "onFinish" "()V")
        (return-from method this)))
    (dex-iput-wide this "Landroid/os/CountDownTimer;" "stopTime" "J"
      (dex-add-long
        (dex-invoke-static "Landroid/os/SystemClock;" "elapsedRealtime" "()J")
        (dex-iget-wide this "Landroid/os/CountDownTimer;" "millisInFuture" "J")))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/CountDownTimer;" "handler" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "post"
      "(Ljava/lang/Runnable;)Z"
      (dex-iget-object this "Landroid/os/CountDownTimer;" "step" "Ljava/lang/Runnable;"))
    (return-from method this)))
(defjava "Landroid/os/CountDownTimer;" "onTick" "(J)V" :ret :void :args
  ((millis-until-finished :jlong))
  :access (:public :abstract))
(defjava "Landroid/os/CountDownTimer;" "onFinish" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Landroid/os/CountDownTimer;" "step" "()V" :ret :void :args
  ()
  :access (:private :synchronized)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/os/CountDownTimer;" "cancelled" "Z"))
      (return-from method))
    (let
      ((left (dex-sub-long (dex-iget-wide this "Landroid/os/CountDownTimer;" "stopTime" "J") (dex-invoke-static "Landroid/os/SystemClock;" "elapsedRealtime" "()J"))))
      (when
        (dex-if-lez (dex-cmp-long left (dex-int-to-long 0)))
        (progn (dex-invoke-virtual this "Landroid/os/CountDownTimer;" "onFinish" "()V") (return-from method)))
      (let
        ((start (dex-invoke-static "Landroid/os/SystemClock;" "elapsedRealtime" "()J")))
        (dex-invoke-virtual this "Landroid/os/CountDownTimer;" "onTick" "(J)V" left)
        (let
          ((spent (dex-sub-long (dex-invoke-static "Landroid/os/SystemClock;" "elapsedRealtime" "()J") start)))
          (let
            ((delay 0))
            (if
              (dex-if-ltz
                (dex-cmp-long left (dex-iget-wide this "Landroid/os/CountDownTimer;" "countdownInterval" "J")))
              (setq delay
                (dex-invoke-static "Ljava/lang/Math;" "max" "(JJ)J"
                  (dex-sub-long left spent)
                  (dex-int-to-long 0)))
              (progn
                (setq delay
                  (dex-sub-long
                    (dex-iget-wide this "Landroid/os/CountDownTimer;" "countdownInterval" "J")
                    spent))
                (block break-1
                  (loop
                    (unless (dex-if-ltz (dex-cmp-long delay (dex-int-to-long 0))) (return-from break-1))
                    (block continue-2
                      (setq delay
                        (dex-add-long delay
                          (dex-iget-wide this "Landroid/os/CountDownTimer;" "countdownInterval" "J"))))))))
            (when
              (not (dex-if-nez (dex-iget-boolean this "Landroid/os/CountDownTimer;" "cancelled" "Z")))
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/os/CountDownTimer;" "handler" "Landroid/os/Handler;")
                "Landroid/os/Handler;"
                "postDelayed"
                "(Ljava/lang/Runnable;J)Z"
                (dex-iget-object this "Landroid/os/CountDownTimer;" "step" "Ljava/lang/Runnable;")
                delay))))))))
(defjava-class "Landroid/os/DeadObjectException;" :super "Landroid/os/RemoteException;" :access
  (:public)
  :source "android/os/DeadObjectException.java")
(defjava "Landroid/os/DeadObjectException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/os/RemoteException;" "<init>" "()V")))
(defjava "Landroid/os/DeadObjectException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/RemoteException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava-class "Landroid/os/Debug;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/os/Debug.java")
(defjava "Landroid/os/Debug;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Debug;" "isDebuggerConnected" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/Debug;" "waitingForDebugger" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/Debug;" "waitForDebugger" "()V" :ret :void :args
  ()
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Debug;" "getMemoryInfo" "(Landroid/os/Debug$MemoryInfo;)V" :ret :void :args
  ((info :jobject))
  :access (:public :static)
  (block method
    (let
      ((r (dex-invoke-static "Ljava/lang/Runtime;" "getRuntime" "()Ljava/lang/Runtime;")))
      (dex-iput info "Landroid/os/Debug$MemoryInfo;" "dalvikPss" "I"
        (let
          ((%value-1 (dex-long-to-int (dex-shr-long (dex-sub-long (dex-invoke-virtual r "Ljava/lang/Runtime;" "totalMemory" "()J") (dex-invoke-virtual r "Ljava/lang/Runtime;" "freeMemory" "()J")) 10))))
          (dex-iput info "Landroid/os/Debug$MemoryInfo;" "dalvikPrivateDirty" "I" %value-1)
          %value-1)))))
(defjava "Landroid/os/Debug;" "getPss" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method
    (let
      ((r (dex-invoke-static "Ljava/lang/Runtime;" "getRuntime" "()Ljava/lang/Runtime;")))
      (return-from method
        (dex-shr-long
          (dex-sub-long
            (dex-invoke-virtual r "Ljava/lang/Runtime;" "totalMemory" "()J")
            (dex-invoke-virtual r "Ljava/lang/Runtime;" "freeMemory" "()J"))
          10)))))
(defjava "Landroid/os/Debug;" "getNativeHeapSize" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/os/Debug;" "getNativeHeapAllocatedSize" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/os/Debug;" "getNativeHeapFreeSize" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/os/Debug;" "dumpHprofData" "(Ljava/lang/String;)V" :ret :void :args
  ((file-name :jstring))
  :access (:public :static)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "snx: no heap dumps"))
        %new-1))))
(defjava "Landroid/os/Debug;" "threadCpuTimeNanos" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-invoke-static "Ljava/lang/management/ManagementFactory;" "getThreadMXBean"
          "()Ljava/lang/management/ThreadMXBean;")
        "Ljava/lang/management/ThreadMXBean;"
        "getCurrentThreadCpuTime"
        "()J"))))
(defjava "Landroid/os/Debug;" "startMethodTracing" "()V" :ret :void :args
  ()
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Debug;" "startMethodTracing" "(Ljava/lang/String;)V" :ret :void :args
  ((trace-path :jstring))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Debug;" "stopMethodTracing" "()V" :ret :void :args
  ()
  :access (:public :static)
  (block method))
(defjava-class "Landroid/os/Debug$MemoryInfo;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/os/Debug.java"
  :outer "Landroid/os/Debug;")
(defjava-field "Landroid/os/Debug$MemoryInfo;" "dalvikPss" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Debug$MemoryInfo;" "dalvikPrivateDirty" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Debug$MemoryInfo;" "dalvikSharedDirty" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Debug$MemoryInfo;" "nativePss" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Debug$MemoryInfo;" "nativePrivateDirty" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Debug$MemoryInfo;" "nativeSharedDirty" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Debug$MemoryInfo;" "otherPss" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Debug$MemoryInfo;" "otherPrivateDirty" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Debug$MemoryInfo;" "otherSharedDirty" "I" :type :jint :access (:public))
(defjava "Landroid/os/Debug$MemoryInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Debug$MemoryInfo;" "getTotalPss" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-add-int
          (dex-iget this "Landroid/os/Debug$MemoryInfo;" "dalvikPss" "I")
          (dex-iget this "Landroid/os/Debug$MemoryInfo;" "nativePss" "I"))
        (dex-iget this "Landroid/os/Debug$MemoryInfo;" "otherPss" "I")))))
(defjava "Landroid/os/Debug$MemoryInfo;" "getTotalPrivateDirty" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-add-int
          (dex-iget this "Landroid/os/Debug$MemoryInfo;" "dalvikPrivateDirty" "I")
          (dex-iget this "Landroid/os/Debug$MemoryInfo;" "nativePrivateDirty" "I"))
        (dex-iget this "Landroid/os/Debug$MemoryInfo;" "otherPrivateDirty" "I")))))
(defjava "Landroid/os/Debug$MemoryInfo;" "getTotalSharedDirty" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-add-int
          (dex-iget this "Landroid/os/Debug$MemoryInfo;" "dalvikSharedDirty" "I")
          (dex-iget this "Landroid/os/Debug$MemoryInfo;" "nativeSharedDirty" "I"))
        (dex-iget this "Landroid/os/Debug$MemoryInfo;" "otherSharedDirty" "I")))))
(defjava "Landroid/os/Debug$MemoryInfo;" "getTotalPrivateClean" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/Debug$MemoryInfo;" "getTotalSharedClean" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/Debug$MemoryInfo;" "getTotalSwappablePss" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Landroid/os/Debug$MemoryInfo;" "getTotalPss" "()I"))))
(defjava "Landroid/os/Debug$MemoryInfo;" "getMemoryStat" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((stat-name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/Debug$MemoryInfo;" "getMemoryStats" "()Ljava/util/Map;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/DropBoxManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/DropBoxManager.java")
(defjava-field "Landroid/os/DropBoxManager;" "ACTION_DROPBOX_ENTRY_ADDED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.action.DROPBOX_ENTRY_ADDED"))
(defjava-field "Landroid/os/DropBoxManager;" "EXTRA_TAG" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "tag"))
(defjava-field "Landroid/os/DropBoxManager;" "EXTRA_TIME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "time"))
(defjava-field "Landroid/os/DropBoxManager;" "EXTRA_DROPPED_COUNT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.os.extra.DROPPED_COUNT"))
(defjava-field "Landroid/os/DropBoxManager;" "IS_EMPTY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/DropBoxManager;" "IS_TEXT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/os/DropBoxManager;" "IS_GZIPPED" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava "Landroid/os/DropBoxManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/DropBoxManager;" "addText" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((tag :jstring) (data :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/os/DropBoxManager;" "addData" "(Ljava/lang/String;[BI)V" :ret :void :args
  ((tag :jstring) (data :jarray) (flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/os/DropBoxManager;" "addFile" "(Ljava/lang/String;Ljava/io/File;I)V" :ret :void :args
  ((tag :jstring) (file :jobject) (flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/os/DropBoxManager;" "isTagEnabled" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((tag :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/os/Environment;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/Environment.java")
(defjava-field "Landroid/os/Environment;" "MEDIA_MOUNTED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "mounted"))
(defjava-field "Landroid/os/Environment;" "MEDIA_REMOVED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "removed"))
(defjava-field "Landroid/os/Environment;" "MEDIA_UNKNOWN" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "unknown"))
(defjava-field "Landroid/os/Environment;" "DIRECTORY_MUSIC" "Ljava/lang/String;" :type :jstring :access
  (:public :static))
(defjava-field "Landroid/os/Environment;" "DIRECTORY_PICTURES" "Ljava/lang/String;" :type :jstring :access
  (:public :static))
(defjava-field "Landroid/os/Environment;" "DIRECTORY_MOVIES" "Ljava/lang/String;" :type :jstring :access
  (:public :static))
(defjava-field "Landroid/os/Environment;" "DIRECTORY_DOWNLOADS" "Ljava/lang/String;" :type :jstring :access
  (:public :static))
(defjava-field "Landroid/os/Environment;" "DIRECTORY_DCIM" "Ljava/lang/String;" :type :jstring :access
  (:public :static))
(defjava-field "Landroid/os/Environment;" "DIRECTORY_DOCUMENTS" "Ljava/lang/String;" :type :jstring :access
  (:public :static))
(defjava "Landroid/os/Environment;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Environment;" "root" "(Ljava/lang/String;)Ljava/io/File;" :ret :jobject :args
  ((name :jstring))
  :access (:static)
  (block method
    (let
      ((f (let ((%new-1 (dex-new-instance "Ljava/io/File;"))) (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/io/File;Ljava/lang/String;)V" (dex-invoke-static "Lsnx/android/Main;" "dataRoot" "()Ljava/io/File;") name) %new-1)))
      (dex-invoke-virtual f "Ljava/io/File;" "mkdirs" "()Z")
      (return-from method f))))
(defjava "Landroid/os/Environment;" "getRootDirectory" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/Environment;" "root" "(Ljava/lang/String;)Ljava/io/File;"
        (dex-const-string "system")))))
(defjava "Landroid/os/Environment;" "getDataDirectory" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/Environment;" "root" "(Ljava/lang/String;)Ljava/io/File;"
        (dex-const-string "data")))))
(defjava "Landroid/os/Environment;" "getDownloadCacheDirectory" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/Environment;" "root" "(Ljava/lang/String;)Ljava/io/File;"
        (dex-const-string "cache")))))
(defjava "Landroid/os/Environment;" "getExternalStorageDirectory" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/Environment;" "root" "(Ljava/lang/String;)Ljava/io/File;"
        (dex-const-string "sdcard")))))
(defjava "Landroid/os/Environment;" "getExternalStoragePublicDirectory" "(Ljava/lang/String;)Ljava/io/File;"
  :ret :jobject
  :args ((type :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/io/File;")))
        (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/io/File;Ljava/lang/String;)V"
          (dex-invoke-static "Landroid/os/Environment;" "getExternalStorageDirectory" "()Ljava/io/File;")
          type)
        %new-1))))
(defjava "Landroid/os/Environment;" "getExternalStorageState" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :static)
  (block method
    (return-from method (dex-sget-object "Landroid/os/Environment;" "MEDIA_MOUNTED" "Ljava/lang/String;"))))
(defjava "Landroid/os/Environment;" "getExternalStorageState" "(Ljava/io/File;)Ljava/lang/String;" :ret
  :jstring :args
  ((path :jobject))
  :access (:public :static)
  (block method
    (return-from method (dex-sget-object "Landroid/os/Environment;" "MEDIA_MOUNTED" "Ljava/lang/String;"))))
(defjava "Landroid/os/Environment;" "getStorageState" "(Ljava/io/File;)Ljava/lang/String;" :ret :jstring :args
  ((path :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/Environment;" "getExternalStorageState"
        "(Ljava/io/File;)Ljava/lang/String;"
        path))))
(defjava "Landroid/os/Environment;" "isExternalStorageRemovable" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/Environment;" "isExternalStorageEmulated" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 1)))
(defjava "Landroid/os/Environment;" "isExternalStorageManager" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object
          (dex-invoke-static "Lsnx/android/app/Package;" "get" "()Lsnx/android/app/Package;")
          "Lsnx/android/app/Package;"
          "permissions"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "contains"
        "(Ljava/lang/Object;)Z"
        (dex-const-string "android.permission.MANAGE_EXTERNAL_STORAGE")))))
(defjava "Landroid/os/Environment;" "isExternalStorageManager" "(Ljava/io/File;)Z" :ret :jboolean :args
  ((path :jobject))
  :access (:public :static)
  (block method
    (return-from method (dex-invoke-static "Landroid/os/Environment;" "isExternalStorageManager" "()Z"))))
(defjava "Landroid/os/Environment;" "isExternalStorageLegacy" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/Environment;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/Environment;" "DIRECTORY_MUSIC" "Ljava/lang/String;"
      (dex-const-string "Music"))
    (dex-sput-object "Landroid/os/Environment;" "DIRECTORY_PICTURES" "Ljava/lang/String;"
      (dex-const-string "Pictures"))
    (dex-sput-object "Landroid/os/Environment;" "DIRECTORY_MOVIES" "Ljava/lang/String;"
      (dex-const-string "Movies"))
    (dex-sput-object "Landroid/os/Environment;" "DIRECTORY_DOWNLOADS" "Ljava/lang/String;"
      (dex-const-string "Download"))
    (dex-sput-object "Landroid/os/Environment;" "DIRECTORY_DCIM" "Ljava/lang/String;"
      (dex-const-string "DCIM"))
    (dex-sput-object "Landroid/os/Environment;" "DIRECTORY_DOCUMENTS" "Ljava/lang/String;"
      (dex-const-string "Documents"))))
(defjava-class "Landroid/os/FileObserver;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/os/FileObserver.java")
(defjava-field "Landroid/os/FileObserver;" "ACCESS" "I" :type :jint :access (:public :static :final) :value 1)
(defjava-field "Landroid/os/FileObserver;" "MODIFY" "I" :type :jint :access (:public :static :final) :value 2)
(defjava-field "Landroid/os/FileObserver;" "ATTRIB" "I" :type :jint :access (:public :static :final) :value 4)
(defjava-field "Landroid/os/FileObserver;" "CLOSE_WRITE" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/os/FileObserver;" "CLOSE_NOWRITE" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/os/FileObserver;" "OPEN" "I" :type :jint :access (:public :static :final) :value 32)
(defjava-field "Landroid/os/FileObserver;" "MOVED_FROM" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/os/FileObserver;" "MOVED_TO" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/os/FileObserver;" "CREATE" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/os/FileObserver;" "DELETE" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/os/FileObserver;" "DELETE_SELF" "I" :type :jint :access
  (:public :static :final)
  :value 1024)
(defjava-field "Landroid/os/FileObserver;" "MOVE_SELF" "I" :type :jint :access
  (:public :static :final)
  :value 2048)
(defjava-field "Landroid/os/FileObserver;" "ALL_EVENTS" "I" :type :jint :access
  (:public :static :final)
  :value 4095)
(defjava-field "Landroid/os/FileObserver;" "file" "Ljava/io/File;" :type :jobject :access (:private :final))
(defjava-field "Landroid/os/FileObserver;" "mask" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/os/FileObserver;" "watcher" "Ljava/nio/file/WatchService;" :type :jobject :access
  (:private))
(defjava "Landroid/os/FileObserver;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((path :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/FileObserver;" "<init>" "(Ljava/io/File;I)V"
      (let
        ((%new-1 (dex-new-instance "Ljava/io/File;")))
        (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" path)
        %new-1)
      (dex-sget "Landroid/os/FileObserver;" "ALL_EVENTS" "I"))))
(defjava "Landroid/os/FileObserver;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((path :jstring) (mask :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/FileObserver;" "<init>" "(Ljava/io/File;I)V"
      (let
        ((%new-1 (dex-new-instance "Ljava/io/File;")))
        (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" path)
        %new-1)
      mask)))
(defjava "Landroid/os/FileObserver;" "<init>" "(Ljava/io/File;)V" :ret :void :args
  ((file :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/FileObserver;" "<init>" "(Ljava/io/File;I)V" file
      (dex-sget "Landroid/os/FileObserver;" "ALL_EVENTS" "I"))))
(defjava "Landroid/os/FileObserver;" "<init>" "(Ljava/io/File;I)V" :ret :void :args
  ((file :jobject) (mask :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/FileObserver;" "file" "Ljava/io/File;" file)
    (dex-iput this "Landroid/os/FileObserver;" "mask" "I" mask)))
(defjava "Landroid/os/FileObserver;" "onEvent" "(ILjava/lang/String;)V" :ret :void :args
  ((event :jint) (path :jstring))
  :access (:public :abstract))
(defjava "Landroid/os/FileObserver;" "startWatching" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/os/FileObserver;" "watcher" "Ljava/nio/file/WatchService;"))
      (return-from method))
    (let
      ((dir (dex-invoke-virtual (dex-iget-object this "Landroid/os/FileObserver;" "file" "Ljava/io/File;") "Ljava/io/File;" "isDirectory" "()Z")))
      (let
        ((folder (dex-invoke-virtual (if (dex-if-nez dir) (dex-iget-object this "Landroid/os/FileObserver;" "file" "Ljava/io/File;") (dex-invoke-virtual (dex-invoke-virtual (dex-iget-object this "Landroid/os/FileObserver;" "file" "Ljava/io/File;") "Ljava/io/File;" "getAbsoluteFile" "()Ljava/io/File;") "Ljava/io/File;" "getParentFile" "()Ljava/io/File;")) "Ljava/io/File;" "toPath" "()Ljava/nio/file/Path;")))
        (dex-try
          (let
            ((w (dex-invoke-virtual (dex-invoke-static "Ljava/nio/file/FileSystems;" "getDefault" "()Ljava/nio/file/FileSystem;") "Ljava/nio/file/FileSystem;" "newWatchService" "()Ljava/nio/file/WatchService;")))
            (dex-invoke-interface folder "Ljava/nio/file/Path;" "register"
              "(Ljava/nio/file/WatchService;[Ljava/nio/file/WatchEvent$Kind;)Ljava/nio/file/WatchKey;"
              w
              (let
                ((%varargs-1 (dex-new-array "[Ljava/nio/file/WatchEvent$Kind;" 3)))
                (dex-aput-object %varargs-1 0
                  (dex-sget-object "Ljava/nio/file/StandardWatchEventKinds;" "ENTRY_CREATE"
                    "Ljava/nio/file/WatchEvent$Kind;"))
                (dex-aput-object %varargs-1 1
                  (dex-sget-object "Ljava/nio/file/StandardWatchEventKinds;" "ENTRY_DELETE"
                    "Ljava/nio/file/WatchEvent$Kind;"))
                (dex-aput-object %varargs-1 2
                  (dex-sget-object "Ljava/nio/file/StandardWatchEventKinds;" "ENTRY_MODIFY"
                    "Ljava/nio/file/WatchEvent$Kind;"))
                %varargs-1))
            (dex-iput-object this "Landroid/os/FileObserver;" "watcher" "Ljava/nio/file/WatchService;" w)
            (let
              ((t% (let ((%new-2 (dex-new-instance "Ljava/lang/Thread;"))) (dex-invoke-direct %new-2 "Ljava/lang/Thread;" "<init>" "(Ljava/lang/Runnable;Ljava/lang/String;)V" (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V" (:invoke-direct "Landroid/os/FileObserver;" "lambda$startWatching$0" "(Ljava/nio/file/WatchService;Z)V") this w dir) (dex-const-string "FileObserver")) %new-2)))
              (dex-invoke-virtual t% "Ljava/lang/Thread;" "setDaemon" "(Z)V" 1)
              (dex-invoke-virtual t% "Ljava/lang/Thread;" "start" "()V")))
          (:catch
            ("Ljava/io/IOException;")
            e
            (dex-iput-object this "Landroid/os/FileObserver;" "watcher" "Ljava/nio/file/WatchService;" 0)))))))
(defjava "Landroid/os/FileObserver;" "stopWatching" "()V" :ret :void :args
  ()
  :access (:public :synchronized)
  (block method
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/os/FileObserver;" "watcher" "Ljava/nio/file/WatchService;"))
      (return-from method))
    (dex-try
      (dex-invoke-interface
        (dex-iget-object this "Landroid/os/FileObserver;" "watcher" "Ljava/nio/file/WatchService;")
        "Ljava/nio/file/WatchService;"
        "close"
        "()V")
      (:catch ("Ljava/io/IOException;") e))
    (dex-iput-object this "Landroid/os/FileObserver;" "watcher" "Ljava/nio/file/WatchService;" 0)))
(defjava "Landroid/os/FileObserver;" "run" "(Ljava/nio/file/WatchService;Z)V" :ret :void :args
  ((w :jobject) (dir :jboolean))
  :access (:private)
  (let
    ((p 0))
    (block method
      (dex-try
        (block break-1
          (loop
            (unless t (return-from break-1))
            (block continue-2
              (let
                ((key (dex-invoke-interface w "Ljava/nio/file/WatchService;" "take" "()Ljava/nio/file/WatchKey;")))
                (let
                  ((%iterator-6 (dex-invoke-interface (dex-invoke-interface key "Ljava/nio/file/WatchKey;" "pollEvents" "()Ljava/util/List;") "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;"))
                    (e 0))
                  (block break-3
                    (loop
                      (unless
                        (dex-if-nez (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "hasNext" "()Z"))
                        (return-from break-3))
                      (setq e
                        (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                      (block continue-4
                        (progn
                          (when
                            (not
                              (let
                                ((%object-5 (dex-invoke-interface e "Ljava/nio/file/WatchEvent;" "context" "()Ljava/lang/Object;")))
                                (and
                                  (dex-if-nez (dex-instance-of %object-5 "Ljava/nio/file/Path;"))
                                  (progn (setq p (dex-check-cast "Ljava/nio/file/Path;" %object-5)) t))))
                            (return-from continue-4))
                          (let
                            ((event (if (dex-if-eq (dex-invoke-interface e "Ljava/nio/file/WatchEvent;" "kind" "()Ljava/nio/file/WatchEvent$Kind;") (dex-sget-object "Ljava/nio/file/StandardWatchEventKinds;" "ENTRY_CREATE" "Ljava/nio/file/WatchEvent$Kind;")) (dex-sget "Landroid/os/FileObserver;" "CREATE" "I") (if (dex-if-eq (dex-invoke-interface e "Ljava/nio/file/WatchEvent;" "kind" "()Ljava/nio/file/WatchEvent$Kind;") (dex-sget-object "Ljava/nio/file/StandardWatchEventKinds;" "ENTRY_DELETE" "Ljava/nio/file/WatchEvent$Kind;")) (dex-sget "Landroid/os/FileObserver;" "DELETE" "I") (dex-sget "Landroid/os/FileObserver;" "MODIFY" "I")))))
                            (let
                              ((name (dex-invoke-interface p "Ljava/nio/file/Path;" "toString" "()Ljava/lang/String;")))
                              (when
                                (not (dex-if-nez dir))
                                (progn
                                  (when
                                    (not
                                      (dex-if-nez
                                        (dex-invoke-virtual name "Ljava/lang/String;" "equals"
                                          "(Ljava/lang/Object;)Z"
                                          (dex-invoke-virtual
                                            (dex-iget-object this "Landroid/os/FileObserver;" "file"
                                              "Ljava/io/File;")
                                            "Ljava/io/File;"
                                            "getName"
                                            "()Ljava/lang/String;"))))
                                    (return-from continue-4))
                                  (when
                                    (dex-if-eq event (dex-sget "Landroid/os/FileObserver;" "DELETE" "I"))
                                    (setq event (dex-sget "Landroid/os/FileObserver;" "DELETE_SELF" "I")))
                                  (setq name 0)))
                              (when
                                (dex-if-nez
                                  (dex-and-int event (dex-iget this "Landroid/os/FileObserver;" "mask" "I")))
                                (dex-invoke-virtual this "Landroid/os/FileObserver;" "onEvent"
                                  "(ILjava/lang/String;)V"
                                  event
                                  name)))))))))
                (when
                  (not (dex-if-nez (dex-invoke-interface key "Ljava/nio/file/WatchKey;" "reset" "()Z")))
                  (return-from break-1))))))
        (:catch ("Ljava/lang/InterruptedException;" "Ljava/nio/file/ClosedWatchServiceException;") e-2)))))
(defjava "Landroid/os/FileObserver;" "lambda$startWatching$0" "(Ljava/nio/file/WatchService;Z)V" :ret :void
  :args ((w :jobject) (dir :jboolean))
  :access (:private :synthetic)
  (block method
    (dex-invoke-direct this "Landroid/os/FileObserver;" "run" "(Ljava/nio/file/WatchService;Z)V" w dir)))
(defjava-class "Landroid/os/FileUtils;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/os/FileUtils.java")
(defjava "Landroid/os/FileUtils;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/FileUtils;" "copy" "(Ljava/io/InputStream;Ljava/io/OutputStream;)J" :ret :jlong :args
  ((in :jobject) (out :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-virtual in "Ljava/io/InputStream;" "transferTo" "(Ljava/io/OutputStream;)J" out))))
(defjava "Landroid/os/FileUtils;" "copy"
  "(Ljava/io/InputStream;Ljava/io/OutputStream;Landroid/os/CancellationSignal;Ljava/util/concurrent/Executor;Landroid/os/FileUtils$ProgressListener;)J"
  :ret :jlong
  :args ((in :jobject) (out :jobject) (signal :jobject) (executor :jobject) (listener :jobject))
  :access (:public :static)
  (block method
    (let
      ((buffer (dex-new-array "[B" 8192)))
      (let
        ((total (dex-int-to-long 0)))
        (let
          ((n 0))
          (block break-1
            (loop
              (unless
                (dex-if-ne (setq n (dex-invoke-virtual in "Ljava/io/InputStream;" "read" "([B)I" buffer)) -1)
                (return-from break-1))
              (block continue-2
                (progn
                  (when
                    (dex-if-nez signal)
                    (dex-invoke-virtual signal "Landroid/os/CancellationSignal;" "throwIfCanceled" "()V"))
                  (dex-invoke-virtual out "Ljava/io/OutputStream;" "write" "([BII)V" buffer 0 n)
                  (setq total (dex-add-long total (dex-int-to-long n)))
                  (when
                    (and (dex-if-nez listener) (dex-if-nez executor))
                    (let
                      ((progress total))
                      (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute"
                        "(Ljava/lang/Runnable;)V"
                        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
                          (:invoke-static "Landroid/os/FileUtils;" "lambda$copy$0"
                            "(Landroid/os/FileUtils$ProgressListener;J)V")
                          listener
                          progress))))))))
          (return-from method total))))))
(defjava "Landroid/os/FileUtils;" "closeQuietly" "(Ljava/lang/AutoCloseable;)V" :ret :void :args
  ((closeable :jobject))
  :access (:public :static)
  (block method
    (when (dex-if-eqz closeable) (return-from method))
    (dex-try
      (dex-invoke-interface closeable "Ljava/lang/AutoCloseable;" "close" "()V")
      (:catch ("Ljava/lang/RuntimeException;") e (dex-throw e))
      (:catch ("Ljava/lang/Exception;") e-2))))
(defjava "Landroid/os/FileUtils;" "lambda$copy$0" "(Landroid/os/FileUtils$ProgressListener;J)V" :ret :void
  :args ((listener :jobject) (progress :jlong))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface listener "Landroid/os/FileUtils$ProgressListener;" "onProgress" "(J)V" progress)))
(defjava-class "Landroid/os/FileUtils$ProgressListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/os/FileUtils.java"
  :outer "Landroid/os/FileUtils;")
(defjava "Landroid/os/FileUtils$ProgressListener;" "onProgress" "(J)V" :ret :void :args
  ((progress :jlong))
  :access (:public :abstract))
(defjava-class "Landroid/os/Handler;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/Handler.java")
(defjava-field "Landroid/os/Handler;" "looper" "Landroid/os/Looper;" :type :jobject :access (:final))
(defjava-field "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;" :type :jobject :access (:final))
(defjava-field "Landroid/os/Handler;" "callback" "Landroid/os/Handler$Callback;" :type :jobject :access
  (:final))
(defjava-field "Landroid/os/Handler;" "asynchronous" "Z" :type :jboolean :access (:final))
(defjava "Landroid/os/Handler;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/Handler;" "<init>" "(Landroid/os/Handler$Callback;Z)V" 0 0)))
(defjava "Landroid/os/Handler;" "<init>" "(Landroid/os/Handler$Callback;)V" :ret :void :args
  ((callback :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/Handler;" "<init>" "(Landroid/os/Handler$Callback;Z)V" callback 0)))
(defjava "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V" :ret :void :args
  ((looper :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/Handler;" "<init>"
      "(Landroid/os/Looper;Landroid/os/Handler$Callback;Z)V"
      looper
      0
      0)))
(defjava "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;Landroid/os/Handler$Callback;)V" :ret :void :args
  ((looper :jobject) (callback :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/Handler;" "<init>"
      "(Landroid/os/Looper;Landroid/os/Handler$Callback;Z)V"
      looper
      callback
      0)))
(defjava "Landroid/os/Handler;" "<init>" "(Z)V" :ret :void :args
  ((async :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/Handler;" "<init>" "(Landroid/os/Handler$Callback;Z)V" 0 async)))
(defjava "Landroid/os/Handler;" "<init>" "(Landroid/os/Handler$Callback;Z)V" :ret :void :args
  ((callback :jobject) (async :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/Handler;" "looper" "Landroid/os/Looper;"
      (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;"))
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/os/Handler;" "looper" "Landroid/os/Looper;"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/RuntimeException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Can't create handler inside thread "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-invoke-static "Ljava/lang/Thread;" "currentThread" "()Ljava/lang/Thread;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " that has not called Looper.prepare()"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;"
      (dex-iget-object
        (dex-iget-object this "Landroid/os/Handler;" "looper" "Landroid/os/Looper;")
        "Landroid/os/Looper;"
        "queue"
        "Landroid/os/MessageQueue;"))
    (dex-iput-object this "Landroid/os/Handler;" "callback" "Landroid/os/Handler$Callback;" callback)
    (dex-iput-boolean this "Landroid/os/Handler;" "asynchronous" "Z" async)))
(defjava "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;Landroid/os/Handler$Callback;Z)V" :ret :void
  :args ((looper :jobject) (callback :jobject) (async :jboolean))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/Handler;" "looper" "Landroid/os/Looper;" looper)
    (dex-iput-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;"
      (dex-iget-object looper "Landroid/os/Looper;" "queue" "Landroid/os/MessageQueue;"))
    (dex-iput-object this "Landroid/os/Handler;" "callback" "Landroid/os/Handler$Callback;" callback)
    (dex-iput-boolean this "Landroid/os/Handler;" "asynchronous" "Z" async)))
(defjava "Landroid/os/Handler;" "createAsync" "(Landroid/os/Looper;)Landroid/os/Handler;" :ret :jobject :args
  ((looper :jobject))
  :access (:public :static)
  (block method
    (when
      (dex-if-eqz looper)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "looper must not be null"))
          %new-1)))
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-2 "Landroid/os/Handler;" "<init>"
          "(Landroid/os/Looper;Landroid/os/Handler$Callback;Z)V"
          looper
          0
          1)
        %new-2))))
(defjava "Landroid/os/Handler;" "createAsync"
  "(Landroid/os/Looper;Landroid/os/Handler$Callback;)Landroid/os/Handler;"
  :ret :jobject
  :args ((looper :jobject) (callback :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>"
          "(Landroid/os/Looper;Landroid/os/Handler$Callback;Z)V"
          looper
          callback
          1)
        %new-1))))
(defjava "Landroid/os/Handler;" "getMain" "()Landroid/os/Handler;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
          (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
        %new-1))))
(defjava "Landroid/os/Handler;" "mainIfNull" "(Landroid/os/Handler;)Landroid/os/Handler;" :ret :jobject :args
  ((handler :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (if
        (dex-if-eqz handler)
        (dex-invoke-static "Landroid/os/Handler;" "getMain" "()Landroid/os/Handler;")
        handler))))
(defjava "Landroid/os/Handler;" "handleMessage" "(Landroid/os/Message;)V" :ret :void :args
  ((msg :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/os/Handler;" "dispatchMessage" "(Landroid/os/Message;)V" :ret :void :args
  ((msg :jobject))
  :access (:public)
  (block method
    (if
      (dex-if-nez (dex-iget-object msg "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;"))
      (dex-invoke-interface
        (dex-iget-object msg "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;")
        "Ljava/lang/Runnable;"
        "run"
        "()V")
      (progn
        (when
          (and
            (dex-if-nez
              (dex-iget-object this "Landroid/os/Handler;" "callback" "Landroid/os/Handler$Callback;"))
            (dex-if-nez
              (dex-invoke-interface
                (dex-iget-object this "Landroid/os/Handler;" "callback" "Landroid/os/Handler$Callback;")
                "Landroid/os/Handler$Callback;"
                "handleMessage"
                "(Landroid/os/Message;)Z"
                msg)))
          (return-from method))
        (dex-invoke-virtual this "Landroid/os/Handler;" "handleMessage" "(Landroid/os/Message;)V" msg)))))
(defjava "Landroid/os/Handler;" "getMessageName" "(Landroid/os/Message;)Ljava/lang/String;" :ret :jstring :args
  ((message :jobject))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-iget-object message "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;"))
        (dex-invoke-virtual
          (dex-invoke-interface
            (dex-iget-object message "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;")
            "Ljava/lang/Runnable;"
            "getClass"
            "()Ljava/lang/Class;")
          "Ljava/lang/Class;"
          "getName"
          "()Ljava/lang/String;")
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "0x"))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
              (dex-iget message "Landroid/os/Message;" "what" "I")))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava "Landroid/os/Handler;" "obtainMessage" "()Landroid/os/Message;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;)Landroid/os/Message;" this))))
(defjava "Landroid/os/Handler;" "obtainMessage" "(I)Landroid/os/Message;" :ret :jobject :args
  ((what :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;I)Landroid/os/Message;" this
        what))))
(defjava "Landroid/os/Handler;" "obtainMessage" "(ILjava/lang/Object;)Landroid/os/Message;" :ret :jobject :args
  ((what :jint) (obj :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/Message;" "obtain"
        "(Landroid/os/Handler;ILjava/lang/Object;)Landroid/os/Message;"
        this
        what
        obj))))
(defjava "Landroid/os/Handler;" "obtainMessage" "(III)Landroid/os/Message;" :ret :jobject :args
  ((what :jint) (arg1 :jint) (arg2 :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;III)Landroid/os/Message;" this
        what
        arg1
        arg2))))
(defjava "Landroid/os/Handler;" "obtainMessage" "(IIILjava/lang/Object;)Landroid/os/Message;" :ret :jobject
  :args ((what :jint) (arg1 :jint) (arg2 :jint) (obj :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/Message;" "obtain"
        "(Landroid/os/Handler;IIILjava/lang/Object;)Landroid/os/Message;"
        this
        what
        arg1
        arg2
        obj))))
(defjava "Landroid/os/Handler;" "runnable" "(Ljava/lang/Runnable;)Landroid/os/Message;" :ret :jobject :args
  ((r :jobject))
  :access (:private :static)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Message;" "obtain" "()Landroid/os/Message;")))
      (dex-iput-object m "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;" r)
      (return-from method m))))
(defjava "Landroid/os/Handler;" "runnable" "(Ljava/lang/Runnable;Ljava/lang/Object;)Landroid/os/Message;" :ret
  :jobject :args
  ((r :jobject) (token :jobject))
  :access (:private :static)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Handler;" "runnable" "(Ljava/lang/Runnable;)Landroid/os/Message;" r)))
      (dex-iput-object m "Landroid/os/Message;" "obj" "Ljava/lang/Object;" token)
      (return-from method m))))
(defjava "Landroid/os/Handler;" "post" "(Ljava/lang/Runnable;)Z" :ret :jboolean :args
  ((r :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Handler;" "sendMessageDelayed" "(Landroid/os/Message;J)Z"
        (dex-invoke-static "Landroid/os/Handler;" "runnable" "(Ljava/lang/Runnable;)Landroid/os/Message;" r)
        (dex-int-to-long 0)))))
(defjava "Landroid/os/Handler;" "postAtTime" "(Ljava/lang/Runnable;J)Z" :ret :jboolean :args
  ((r :jobject) (uptime-millis :jlong))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Handler;" "sendMessageAtTime" "(Landroid/os/Message;J)Z"
        (dex-invoke-static "Landroid/os/Handler;" "runnable" "(Ljava/lang/Runnable;)Landroid/os/Message;" r)
        uptime-millis))))
(defjava "Landroid/os/Handler;" "postAtTime" "(Ljava/lang/Runnable;Ljava/lang/Object;J)Z" :ret :jboolean :args
  ((r :jobject) (token :jobject) (uptime-millis :jlong))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Handler;" "sendMessageAtTime" "(Landroid/os/Message;J)Z"
        (dex-invoke-static "Landroid/os/Handler;" "runnable"
          "(Ljava/lang/Runnable;Ljava/lang/Object;)Landroid/os/Message;"
          r
          token)
        uptime-millis))))
(defjava "Landroid/os/Handler;" "postDelayed" "(Ljava/lang/Runnable;J)Z" :ret :jboolean :args
  ((r :jobject) (delay-millis :jlong))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Handler;" "sendMessageDelayed" "(Landroid/os/Message;J)Z"
        (dex-invoke-static "Landroid/os/Handler;" "runnable" "(Ljava/lang/Runnable;)Landroid/os/Message;" r)
        delay-millis))))
(defjava "Landroid/os/Handler;" "postDelayed" "(Ljava/lang/Runnable;Ljava/lang/Object;J)Z" :ret :jboolean :args
  ((r :jobject) (token :jobject) (delay-millis :jlong))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Handler;" "sendMessageDelayed" "(Landroid/os/Message;J)Z"
        (dex-invoke-static "Landroid/os/Handler;" "runnable"
          "(Ljava/lang/Runnable;Ljava/lang/Object;)Landroid/os/Message;"
          r
          token)
        delay-millis))))
(defjava "Landroid/os/Handler;" "postAtFrontOfQueue" "(Ljava/lang/Runnable;)Z" :ret :jboolean :args
  ((r :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Handler;" "sendMessageAtFrontOfQueue" "(Landroid/os/Message;)Z"
        (dex-invoke-static "Landroid/os/Handler;" "runnable" "(Ljava/lang/Runnable;)Landroid/os/Message;" r)))))
(defjava "Landroid/os/Handler;" "runWithScissors" "(Ljava/lang/Runnable;J)Z" :ret :jboolean :args
  ((r :jobject) (timeout :jlong))
  :access (:public :final)
  (block method
    (when
      (dex-if-eq
        (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;")
        (dex-iget-object this "Landroid/os/Handler;" "looper" "Landroid/os/Looper;"))
      (progn (dex-invoke-interface r "Ljava/lang/Runnable;" "run" "()V") (return-from method 1)))
    (let
      ((done (let ((%array-1 (dex-new-array "[Z" 1))) (dex-aput-boolean %array-1 0 0) %array-1)))
      (dex-invoke-virtual this "Landroid/os/Handler;" "post" "(Ljava/lang/Runnable;)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-static "Landroid/os/Handler;" "lambda$runWithScissors$0" "(Ljava/lang/Runnable;[Z)V")
          r
          done))
      (let
        ((%monitor-2 done))
        (dex-monitor-enter %monitor-2)
        (unwind-protect
          (let
            ((end (dex-add-long (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J") timeout)))
            (block break-3
              (loop
                (unless (not (dex-if-nez (dex-aget-boolean done 0))) (return-from break-3))
                (block continue-4
                  (let
                    ((wait (if (dex-if-gtz (dex-cmp-long timeout (dex-int-to-long 0))) (dex-sub-long end (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J")) (dex-int-to-long 0))))
                    (when
                      (and
                        (dex-if-gtz (dex-cmp-long timeout (dex-int-to-long 0)))
                        (dex-if-lez (dex-cmp-long wait (dex-int-to-long 0))))
                      (return-from method 0))
                    (dex-try
                      (dex-invoke-virtual done "[Z" "wait" "(J)V"
                        (dex-invoke-static "Ljava/lang/Math;" "max" "(JJ)J" wait (dex-int-to-long 0)))
                      (:catch ("Ljava/lang/InterruptedException;") e)))))))
          (dex-monitor-exit %monitor-2)))
      (return-from method 1))))
(defjava "Landroid/os/Handler;" "removeCallbacks" "(Ljava/lang/Runnable;)V" :ret :void :args
  ((r :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;")
      "Landroid/os/MessageQueue;"
      "removeMessages"
      "(Landroid/os/Handler;Ljava/lang/Runnable;Ljava/lang/Object;)V"
      this
      r
      0)))
(defjava "Landroid/os/Handler;" "removeCallbacks" "(Ljava/lang/Runnable;Ljava/lang/Object;)V" :ret :void :args
  ((r :jobject) (token :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;")
      "Landroid/os/MessageQueue;"
      "removeMessages"
      "(Landroid/os/Handler;Ljava/lang/Runnable;Ljava/lang/Object;)V"
      this
      r
      token)))
(defjava "Landroid/os/Handler;" "sendMessage" "(Landroid/os/Message;)Z" :ret :jboolean :args
  ((msg :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Handler;" "sendMessageDelayed" "(Landroid/os/Message;J)Z" msg
        (dex-int-to-long 0)))))
(defjava "Landroid/os/Handler;" "sendEmptyMessage" "(I)Z" :ret :jboolean :args
  ((what :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Handler;" "sendEmptyMessageDelayed" "(IJ)Z" what
        (dex-int-to-long 0)))))
(defjava "Landroid/os/Handler;" "sendEmptyMessageDelayed" "(IJ)Z" :ret :jboolean :args
  ((what :jint) (delay-millis :jlong))
  :access (:public :final)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Message;" "obtain" "()Landroid/os/Message;")))
      (dex-iput m "Landroid/os/Message;" "what" "I" what)
      (return-from method
        (dex-invoke-virtual this "Landroid/os/Handler;" "sendMessageDelayed" "(Landroid/os/Message;J)Z" m
          delay-millis)))))
(defjava "Landroid/os/Handler;" "sendEmptyMessageAtTime" "(IJ)Z" :ret :jboolean :args
  ((what :jint) (uptime-millis :jlong))
  :access (:public :final)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Message;" "obtain" "()Landroid/os/Message;")))
      (dex-iput m "Landroid/os/Message;" "what" "I" what)
      (return-from method
        (dex-invoke-virtual this "Landroid/os/Handler;" "sendMessageAtTime" "(Landroid/os/Message;J)Z" m
          uptime-millis)))))
(defjava "Landroid/os/Handler;" "sendMessageDelayed" "(Landroid/os/Message;J)Z" :ret :jboolean :args
  ((msg :jobject) (delay-millis :jlong))
  :access (:public :final)
  (block method
    (when
      (dex-if-ltz (dex-cmp-long delay-millis (dex-int-to-long 0)))
      (setq delay-millis (dex-int-to-long 0)))
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Handler;" "sendMessageAtTime" "(Landroid/os/Message;J)Z" msg
        (dex-add-long (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J") delay-millis)))))
(defjava "Landroid/os/Handler;" "sendMessageAtTime" "(Landroid/os/Message;J)Z" :ret :jboolean :args
  ((msg :jobject) (uptime-millis :jlong))
  :access (:public)
  (block method
    (dex-iput-object msg "Landroid/os/Message;" "target" "Landroid/os/Handler;" this)
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/os/Handler;" "asynchronous" "Z"))
      (dex-iput-boolean msg "Landroid/os/Message;" "asynchronous" "Z" 1))
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;")
        "Landroid/os/MessageQueue;"
        "enqueueMessage"
        "(Landroid/os/Message;J)Z"
        msg
        uptime-millis))))
(defjava "Landroid/os/Handler;" "sendMessageAtFrontOfQueue" "(Landroid/os/Message;)Z" :ret :jboolean :args
  ((msg :jobject))
  :access (:public :final)
  (block method
    (dex-iput-object msg "Landroid/os/Message;" "target" "Landroid/os/Handler;" this)
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/os/Handler;" "asynchronous" "Z"))
      (dex-iput-boolean msg "Landroid/os/Message;" "asynchronous" "Z" 1))
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;")
        "Landroid/os/MessageQueue;"
        "enqueueMessage"
        "(Landroid/os/Message;J)Z"
        msg
        (dex-int-to-long 0)))))
(defjava "Landroid/os/Handler;" "removeMessages" "(I)V" :ret :void :args
  ((what :jint))
  :access (:public :final)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;")
      "Landroid/os/MessageQueue;"
      "removeMessages"
      "(Landroid/os/Handler;ILjava/lang/Object;)V"
      this
      what
      0)))
(defjava "Landroid/os/Handler;" "removeMessages" "(ILjava/lang/Object;)V" :ret :void :args
  ((what :jint) (object :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;")
      "Landroid/os/MessageQueue;"
      "removeMessages"
      "(Landroid/os/Handler;ILjava/lang/Object;)V"
      this
      what
      object)))
(defjava "Landroid/os/Handler;" "removeCallbacksAndMessages" "(Ljava/lang/Object;)V" :ret :void :args
  ((token :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;")
      "Landroid/os/MessageQueue;"
      "removeCallbacksAndMessages"
      "(Landroid/os/Handler;Ljava/lang/Object;)V"
      this
      token)))
(defjava "Landroid/os/Handler;" "hasMessages" "(I)Z" :ret :jboolean :args
  ((what :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;")
        "Landroid/os/MessageQueue;"
        "hasMessages"
        "(Landroid/os/Handler;ILjava/lang/Object;)Z"
        this
        what
        0))))
(defjava "Landroid/os/Handler;" "hasMessages" "(ILjava/lang/Object;)Z" :ret :jboolean :args
  ((what :jint) (object :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;")
        "Landroid/os/MessageQueue;"
        "hasMessages"
        "(Landroid/os/Handler;ILjava/lang/Object;)Z"
        this
        what
        object))))
(defjava "Landroid/os/Handler;" "hasCallbacks" "(Ljava/lang/Runnable;)Z" :ret :jboolean :args
  ((r :jobject))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;")
        "Landroid/os/MessageQueue;"
        "hasMessages"
        "(Landroid/os/Handler;Ljava/lang/Runnable;Ljava/lang/Object;)Z"
        this
        r
        0))))
(defjava "Landroid/os/Handler;" "hasMessagesOrCallbacks" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/Handler;" "queue" "Landroid/os/MessageQueue;")
        "Landroid/os/MessageQueue;"
        "hasMessages"
        "(Landroid/os/Handler;)Z"
        this))))
(defjava "Landroid/os/Handler;" "getLooper" "()Landroid/os/Looper;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-object this "Landroid/os/Handler;" "looper" "Landroid/os/Looper;"))))
(defjava "Landroid/os/Handler;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "Handler ("))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual
            (dex-invoke-virtual this "Landroid/os/Handler;" "getClass" "()Ljava/lang/Class;")
            "Ljava/lang/Class;"
            "getName"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ") {"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
            (dex-invoke-static "Ljava/lang/System;" "identityHashCode" "(Ljava/lang/Object;)I" this)))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/os/Handler;" "lambda$runWithScissors$0" "(Ljava/lang/Runnable;[Z)V" :ret :void :args
  ((r :jobject) (done :jarray))
  :access (:private :static :synthetic)
  (block method
    (dex-try
      (dex-invoke-interface r "Ljava/lang/Runnable;" "run" "()V")
      (:finally
        (let
          ((%monitor-1 done))
          (dex-monitor-enter %monitor-1)
          (unwind-protect
            (progn
              (let* ((%array-2 done) (%index-3 0)) (dex-aput-boolean %array-2 %index-3 1))
              (dex-invoke-virtual done "[Z" "notifyAll" "()V"))
            (dex-monitor-exit %monitor-1)))))))
(defjava-class "Landroid/os/Handler$Callback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/os/Handler.java"
  :outer "Landroid/os/Handler;")
(defjava "Landroid/os/Handler$Callback;" "handleMessage" "(Landroid/os/Message;)Z" :ret :jboolean :args
  ((msg :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/os/HandlerThread;" :super "Ljava/lang/Thread;" :access
  (:public)
  :source "android/os/HandlerThread.java")
(defjava-field "Landroid/os/HandlerThread;" "priority" "I" :type :jint)
(defjava-field "Landroid/os/HandlerThread;" "looper" "Landroid/os/Looper;" :type :jobject)
(defjava-field "Landroid/os/HandlerThread;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private))
(defjava "Landroid/os/HandlerThread;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/HandlerThread;" "<init>" "(Ljava/lang/String;I)V" name
      (dex-sget "Landroid/os/Process;" "THREAD_PRIORITY_DEFAULT" "I"))))
(defjava "Landroid/os/HandlerThread;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((name :jstring) (priority :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Thread;" "<init>" "(Ljava/lang/String;)V" name)
    (dex-iput this "Landroid/os/HandlerThread;" "priority" "I" priority)
    (dex-invoke-virtual this "Landroid/os/HandlerThread;" "setDaemon" "(Z)V" 1)))
(defjava "Landroid/os/HandlerThread;" "onLooperPrepared" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method))
(defjava "Landroid/os/HandlerThread;" "run" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/os/Looper;" "prepare" "()V")
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-iput-object this "Landroid/os/HandlerThread;" "looper" "Landroid/os/Looper;"
            (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;"))
          (dex-invoke-virtual this "Landroid/os/HandlerThread;" "notifyAll" "()V"))
        (dex-monitor-exit %monitor-1)))
    (dex-invoke-virtual this "Landroid/os/HandlerThread;" "onLooperPrepared" "()V")
    (dex-invoke-static "Landroid/os/Looper;" "loop" "()V")))
(defjava "Landroid/os/HandlerThread;" "getLooper" "()Landroid/os/Looper;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-invoke-virtual this "Landroid/os/HandlerThread;" "isAlive" "()Z")))
      (return-from method 0))
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (block break-2
          (loop
            (unless
              (and
                (dex-if-nez (dex-invoke-virtual this "Landroid/os/HandlerThread;" "isAlive" "()Z"))
                (dex-if-eqz
                  (dex-iget-object this "Landroid/os/HandlerThread;" "looper" "Landroid/os/Looper;")))
              (return-from break-2))
            (block continue-3
              (dex-try
                (dex-invoke-virtual this "Landroid/os/HandlerThread;" "wait" "()V")
                (:catch ("Ljava/lang/InterruptedException;") e)))))
        (dex-monitor-exit %monitor-1)))
    (return-from method (dex-iget-object this "Landroid/os/HandlerThread;" "looper" "Landroid/os/Looper;"))))
(defjava "Landroid/os/HandlerThread;" "getThreadHandler" "()Landroid/os/Handler;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/os/HandlerThread;" "handler" "Landroid/os/Handler;"))
      (dex-iput-object this "Landroid/os/HandlerThread;" "handler" "Landroid/os/Handler;"
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Handler;")))
          (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
            (dex-invoke-virtual this "Landroid/os/HandlerThread;" "getLooper" "()Landroid/os/Looper;"))
          %new-1)))
    (return-from method (dex-iget-object this "Landroid/os/HandlerThread;" "handler" "Landroid/os/Handler;"))))
(defjava "Landroid/os/HandlerThread;" "quit" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((l (dex-invoke-virtual this "Landroid/os/HandlerThread;" "getLooper" "()Landroid/os/Looper;")))
      (when (dex-if-eqz l) (return-from method 0))
      (dex-invoke-virtual l "Landroid/os/Looper;" "quit" "()V")
      (return-from method 1))))
(defjava "Landroid/os/HandlerThread;" "quitSafely" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((l (dex-invoke-virtual this "Landroid/os/HandlerThread;" "getLooper" "()Landroid/os/Looper;")))
      (when (dex-if-eqz l) (return-from method 0))
      (dex-invoke-virtual l "Landroid/os/Looper;" "quitSafely" "()V")
      (return-from method 1))))
(defjava "Landroid/os/HandlerThread;" "getThreadId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-long-to-int (dex-invoke-virtual this "Landroid/os/HandlerThread;" "threadId" "()J")))))
(defjava-class "Landroid/os/IBinder;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/os/IBinder.java")
(defjava-field "Landroid/os/IBinder;" "FIRST_CALL_TRANSACTION" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/IBinder;" "LAST_CALL_TRANSACTION" "I" :type :jint :access
  (:public :static :final)
  :value 16777215)
(defjava-field "Landroid/os/IBinder;" "PING_TRANSACTION" "I" :type :jint :access
  (:public :static :final)
  :value 1599098439)
(defjava-field "Landroid/os/IBinder;" "DUMP_TRANSACTION" "I" :type :jint :access
  (:public :static :final)
  :value 1598311760)
(defjava-field "Landroid/os/IBinder;" "INTERFACE_TRANSACTION" "I" :type :jint :access
  (:public :static :final)
  :value 1598968902)
(defjava-field "Landroid/os/IBinder;" "FLAG_ONEWAY" "I" :type :jint :access (:public :static :final) :value 1)
(defjava "Landroid/os/IBinder;" "getInterfaceDescriptor" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :abstract))
(defjava "Landroid/os/IBinder;" "pingBinder" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/os/IBinder;" "isBinderAlive" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/os/IBinder;" "queryLocalInterface" "(Ljava/lang/String;)Landroid/os/IInterface;" :ret
  :jobject :args
  ((descriptor :jstring))
  :access (:public :abstract))
(defjava "Landroid/os/IBinder;" "dump" "(Ljava/io/FileDescriptor;[Ljava/lang/String;)V" :ret :void :args
  ((fd :jobject) (args :jarray))
  :access (:public :abstract))
(defjava "Landroid/os/IBinder;" "dumpAsync" "(Ljava/io/FileDescriptor;[Ljava/lang/String;)V" :ret :void :args
  ((fd :jobject) (args :jarray))
  :access (:public :abstract))
(defjava "Landroid/os/IBinder;" "transact" "(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z" :ret :jboolean :args
  ((code :jint) (data :jobject) (reply :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/os/IBinder;" "linkToDeath" "(Landroid/os/IBinder$DeathRecipient;I)V" :ret :void :args
  ((recipient :jobject) (flags :jint))
  :access (:public :abstract))
(defjava "Landroid/os/IBinder;" "unlinkToDeath" "(Landroid/os/IBinder$DeathRecipient;I)Z" :ret :jboolean :args
  ((recipient :jobject) (flags :jint))
  :access (:public :abstract))
(defjava-class "Landroid/os/IBinder$DeathRecipient;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/os/IBinder.java"
  :outer "Landroid/os/IBinder;")
(defjava "Landroid/os/IBinder$DeathRecipient;" "binderDied" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava "Landroid/os/IBinder$DeathRecipient;" "binderDied" "(Landroid/os/IBinder;)V" :ret :void :args
  ((who :jobject))
  :access (:public)
  (block method (dex-invoke-interface this "Landroid/os/IBinder$DeathRecipient;" "binderDied" "()V")))
(defjava-class "Landroid/os/IInterface;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/os/IInterface.java")
(defjava "Landroid/os/IInterface;" "asBinder" "()Landroid/os/IBinder;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/os/LocaleList;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/os/LocaleList.java")
(defjava-field "Landroid/os/LocaleList;" "EMPTY" "Landroid/os/LocaleList;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;" :type :jarray :access (:private :final))
(defjava-field "Landroid/os/LocaleList;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/os/LocaleList;" "<init>" "([Ljava/util/Locale;)V" :ret :void :args
  ((list :jarray))
  :access (:public :varargs :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;"
      (dex-check-cast "[Ljava/util/Locale;"
        (dex-invoke-virtual list "[Ljava/util/Locale;" "clone" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/LocaleList;" "getEmptyLocaleList" "()Landroid/os/LocaleList;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method (dex-sget-object "Landroid/os/LocaleList;" "EMPTY" "Landroid/os/LocaleList;"))))
(defjava "Landroid/os/LocaleList;" "getDefault" "()Landroid/os/LocaleList;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-2 (dex-new-instance "Landroid/os/LocaleList;")))
        (dex-invoke-direct %new-2 "Landroid/os/LocaleList;" "<init>" "([Ljava/util/Locale;)V"
          (let
            ((%varargs-1 (dex-new-array "[Ljava/util/Locale;" 1)))
            (dex-aput-object %varargs-1 0
              (dex-invoke-static "Ljava/util/Locale;" "getDefault" "()Ljava/util/Locale;"))
            %varargs-1))
        %new-2))))
(defjava "Landroid/os/LocaleList;" "getAdjustedDefault" "()Landroid/os/LocaleList;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/LocaleList;" "getDefault" "()Landroid/os/LocaleList;"))))
(defjava "Landroid/os/LocaleList;" "setDefault" "(Landroid/os/LocaleList;)V" :ret :void :args
  ((locales :jobject))
  :access (:public :static)
  (block method
    (when
      (dex-if-gtz (dex-invoke-virtual locales "Landroid/os/LocaleList;" "size" "()I"))
      (dex-invoke-static "Ljava/util/Locale;" "setDefault" "(Ljava/util/Locale;)V"
        (dex-invoke-virtual locales "Landroid/os/LocaleList;" "get" "(I)Ljava/util/Locale;" 0)))))
(defjava "Landroid/os/LocaleList;" "forLanguageTags" "(Ljava/lang/String;)Landroid/os/LocaleList;" :ret
  :jobject :args
  ((tags :jstring))
  :access (:public :static)
  (block method
    (when
      (or (dex-if-eqz tags) (dex-if-nez (dex-invoke-virtual tags "Ljava/lang/String;" "isEmpty" "()Z")))
      (return-from method (dex-sget-object "Landroid/os/LocaleList;" "EMPTY" "Landroid/os/LocaleList;")))
    (let
      ((parts (dex-invoke-virtual tags "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string ","))))
      (let
        ((l (dex-new-array "[Ljava/util/Locale;" (dex-array-length parts))))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i (dex-array-length parts)) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 l) (%index-4 i))
                  (dex-aput-object %array-3 %index-4
                    (dex-invoke-static "Ljava/util/Locale;" "forLanguageTag"
                      "(Ljava/lang/String;)Ljava/util/Locale;"
                      (dex-aget-object parts i)))))
              (setq i (dex-add-int i 1)))))
        (return-from method
          (let
            ((%new-6 (dex-new-instance "Landroid/os/LocaleList;")))
            (dex-invoke-direct %new-6 "Landroid/os/LocaleList;" "<init>" "([Ljava/util/Locale;)V" l)
            %new-6))))))
(defjava "Landroid/os/LocaleList;" "get" "(I)Ljava/util/Locale;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-gez index)
          (dex-if-lt index
            (dex-array-length (dex-iget-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;"))))
        (dex-aget-object (dex-iget-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;") index)
        0))))
(defjava "Landroid/os/LocaleList;" "isEmpty" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-eqz
          (dex-array-length (dex-iget-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;")))))))
(defjava "Landroid/os/LocaleList;" "size" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-array-length (dex-iget-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;")))))
(defjava "Landroid/os/LocaleList;" "indexOf" "(Ljava/util/Locale;)I" :ret :jint :args
  ((locale :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-invoke-static "Ljava/util/Arrays;" "asList" "([Ljava/lang/Object;)Ljava/util/List;"
          (dex-iget-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;"))
        "Ljava/util/List;"
        "indexOf"
        "(Ljava/lang/Object;)I"
        locale))))
(defjava "Landroid/os/LocaleList;" "matchesLanguageAndScript" "(Ljava/util/Locale;Ljava/util/Locale;)Z" :ret
  :jboolean :args
  ((supported :jobject) (desired :jobject))
  :access (:public :static)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual supported "Ljava/util/Locale;" "equals" "(Ljava/lang/Object;)Z" desired))
      (return-from method 1))
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-invoke-virtual supported "Ljava/util/Locale;" "getLanguage" "()Ljava/lang/String;")
            "Ljava/lang/String;"
            "equals"
            "(Ljava/lang/Object;)Z"
            (dex-invoke-virtual desired "Ljava/util/Locale;" "getLanguage" "()Ljava/lang/String;"))))
      (return-from method 0))
    (when
      (or
        (dex-if-nez
          (dex-invoke-static "Landroid/os/LocaleList;" "isPseudo" "(Ljava/util/Locale;)Z" supported))
        (dex-if-nez (dex-invoke-static "Landroid/os/LocaleList;" "isPseudo" "(Ljava/util/Locale;)Z" desired)))
      (return-from method 0))
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-static "Landroid/os/LocaleList;" "script" "(Ljava/util/Locale;)Ljava/lang/String;"
          supported)
        "Ljava/lang/String;"
        "equals"
        "(Ljava/lang/Object;)Z"
        (dex-invoke-static "Landroid/os/LocaleList;" "script" "(Ljava/util/Locale;)Ljava/lang/String;" desired)))))
(defjava "Landroid/os/LocaleList;" "isPseudo" "(Ljava/util/Locale;)Z" :ret :jboolean :args
  ((l :jobject))
  :access (:private :static)
  (block method
    (let
      ((c (dex-invoke-virtual l "Ljava/util/Locale;" "getCountry" "()Ljava/lang/String;")))
      (return-from method
        (b2i
          (or
            (dex-if-nez
              (dex-invoke-virtual c "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                (dex-const-string "XA")))
            (dex-if-nez
              (dex-invoke-virtual c "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                (dex-const-string "XB")))))))))
(defjava "Landroid/os/LocaleList;" "script" "(Ljava/util/Locale;)Ljava/lang/String;" :ret :jstring :args
  ((l :jobject))
  :access (:private :static)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-invoke-virtual l "Ljava/util/Locale;" "getScript" "()Ljava/lang/String;")
            "Ljava/lang/String;"
            "isEmpty"
            "()Z")))
      (return-from method (dex-invoke-virtual l "Ljava/util/Locale;" "getScript" "()Ljava/lang/String;")))
    (let
      ((c (dex-invoke-virtual l "Ljava/util/Locale;" "getCountry" "()Ljava/lang/String;")))
      (return-from method
        (block switch-1
          (let
            ((%switch-2 (dex-invoke-virtual l "Ljava/util/Locale;" "getLanguage" "()Ljava/lang/String;")))
            (tagbody
              (dex-string-switch %switch-2
                (("zh") case-3)
                (("sr") case-4)
                (("pa") case-5)
                (("uz") case-6)
                (:default case-7))
              case-3
              (return-from switch-1
                (if
                  (or
                    (or
                      (dex-if-nez
                        (dex-invoke-virtual c "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                          (dex-const-string "TW")))
                      (dex-if-nez
                        (dex-invoke-virtual c "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                          (dex-const-string "HK"))))
                    (dex-if-nez
                      (dex-invoke-virtual c "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                        (dex-const-string "MO"))))
                  (dex-const-string "Hant")
                  (dex-const-string "Hans")))
              case-4
              (return-from switch-1 (dex-const-string "Cyrl"))
              case-5
              (return-from switch-1
                (if
                  (dex-if-nez
                    (dex-invoke-virtual c "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                      (dex-const-string "PK")))
                  (dex-const-string "Arab")
                  (dex-const-string "Guru")))
              case-6
              (return-from switch-1
                (if
                  (dex-if-nez
                    (dex-invoke-virtual c "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                      (dex-const-string "AF")))
                  (dex-const-string "Arab")
                  (dex-const-string "Latn")))
              case-7
              (return-from switch-1 (dex-const-string "")))))))))
(defjava "Landroid/os/LocaleList;" "getFirstMatch" "([Ljava/lang/String;)Ljava/util/Locale;" :ret :jobject
  :args ((supported :jarray))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-gtz
          (dex-array-length (dex-iget-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;")))
        (dex-aget-object (dex-iget-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;") 0)
        0))))
(defjava "Landroid/os/LocaleList;" "toLanguageTags" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (let
        ((%array-4 (dex-iget-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;"))
          (%i-5 0)
          (l 0))
        (block break-2
          (loop
            (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
            (setq l (dex-aget-object %array-4 %i-5))
            (block continue-3
              (dex-invoke-virtual
                (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (if
                    (dex-if-gtz (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "length" "()I"))
                    (dex-const-string ",")
                    (dex-const-string "")))
                "Ljava/lang/StringBuilder;"
                "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-virtual l "Ljava/util/Locale;" "toLanguageTag" "()Ljava/lang/String;")))
            (setq %i-5 (dex-add-int %i-5 1)))))
      (return-from method
        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/os/LocaleList;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((l 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/os/LocaleList;"))
                (progn (setq l (dex-check-cast "Landroid/os/LocaleList;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Arrays;" "equals" "([Ljava/lang/Object;[Ljava/lang/Object;)Z"
                (dex-iget-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;")
                (dex-iget-object l "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;")))))))))
(defjava "Landroid/os/LocaleList;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Arrays;" "hashCode" "([Ljava/lang/Object;)I"
        (dex-iget-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;")))))
(defjava "Landroid/os/LocaleList;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Arrays;" "toString" "([Ljava/lang/Object;)Ljava/lang/String;"
        (dex-iget-object this "Landroid/os/LocaleList;" "list" "[Ljava/util/Locale;")))))
(defjava "Landroid/os/LocaleList;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/LocaleList;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-invoke-virtual this "Landroid/os/LocaleList;" "toLanguageTags" "()Ljava/lang/String;"))))
(defjava "Landroid/os/LocaleList;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/LocaleList;" "EMPTY" "Landroid/os/LocaleList;"
      (let
        ((%new-2 (dex-new-instance "Landroid/os/LocaleList;")))
        (dex-invoke-direct %new-2 "Landroid/os/LocaleList;" "<init>" "([Ljava/util/Locale;)V"
          (let ((%varargs-1 (dex-new-array "[Ljava/util/Locale;" 0))) %varargs-1))
        %new-2))
    (dex-sput-object "Landroid/os/LocaleList;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-3 (dex-new-instance "Landroid/os/LocaleList$1;")))
        (dex-invoke-direct %new-3 "Landroid/os/LocaleList$1;" "<init>" "()V")
        %new-3))))
(defjava-class "Landroid/os/LocaleList$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/LocaleList.java")
(defjava "Landroid/os/LocaleList$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/LocaleList$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/os/LocaleList;" :ret
  :jobject :args
  ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/LocaleList;" "forLanguageTags"
        "(Ljava/lang/String;)Landroid/os/LocaleList;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;")))))
(defjava "Landroid/os/LocaleList$1;" "newArray" "(I)[Landroid/os/LocaleList;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/LocaleList;" size))))
(defjava-class "Landroid/os/Looper;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/os/Looper.java")
(defjava-field "Landroid/os/Looper;" "threadLocal" "Ljava/lang/ThreadLocal;" :type :jobject :access
  (:static :final))
(defjava-field "Landroid/os/Looper;" "mainLooper" "Landroid/os/Looper;" :type :jobject :access
  (:private :static))
(defjava-field "Landroid/os/Looper;" "queue" "Landroid/os/MessageQueue;" :type :jobject :access (:final))
(defjava-field "Landroid/os/Looper;" "thread" "Ljava/lang/Thread;" :type :jobject :access (:final))
(defjava-field "Landroid/os/Looper;" "logging" "Landroid/util/Printer;" :type :jobject :access (:private))
(defjava "Landroid/os/Looper;" "<init>" "(Z)V" :ret :void :args
  ((quit-allowed :jboolean))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/Looper;" "queue" "Landroid/os/MessageQueue;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/MessageQueue;")))
        (dex-invoke-direct %new-1 "Landroid/os/MessageQueue;" "<init>" "(Z)V" quit-allowed)
        %new-1))
    (dex-iput-object this "Landroid/os/Looper;" "thread" "Ljava/lang/Thread;"
      (dex-invoke-static "Ljava/lang/Thread;" "currentThread" "()Ljava/lang/Thread;"))))
(defjava "Landroid/os/Looper;" "prepare" "()V" :ret :void :args
  ()
  :access (:public :static)
  (block method (dex-invoke-static "Landroid/os/Looper;" "prepare" "(Z)V" 1)))
(defjava "Landroid/os/Looper;" "prepare" "(Z)V" :ret :void :args
  ((quit-allowed :jboolean))
  :access (:private :static)
  (block method
    (when
      (dex-if-nez
        (dex-check-cast "Landroid/os/Looper;"
          (dex-invoke-virtual
            (dex-sget-object "Landroid/os/Looper;" "threadLocal" "Ljava/lang/ThreadLocal;")
            "Ljava/lang/ThreadLocal;"
            "get"
            "()Ljava/lang/Object;")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/RuntimeException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Only one Looper may be created per thread"))
          %new-1)))
    (dex-invoke-virtual
      (dex-sget-object "Landroid/os/Looper;" "threadLocal" "Ljava/lang/ThreadLocal;")
      "Ljava/lang/ThreadLocal;"
      "set"
      "(Ljava/lang/Object;)V"
      (let
        ((%new-2 (dex-new-instance "Landroid/os/Looper;")))
        (dex-invoke-direct %new-2 "Landroid/os/Looper;" "<init>" "(Z)V" quit-allowed)
        %new-2))))
(defjava "Landroid/os/Looper;" "prepareMainLooper" "()V" :ret :void :args
  ()
  :access (:public :static)
  (block method
    (dex-invoke-static "Landroid/os/Looper;" "prepare" "(Z)V" 0)
    (let
      ((%monitor-1 (dex-const-class "Landroid/os/Looper;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (when
            (dex-if-nez (dex-sget-object "Landroid/os/Looper;" "mainLooper" "Landroid/os/Looper;"))
            (dex-throw
              (let
                ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
                (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
                  (dex-const-string "The main Looper has already been prepared."))
                %new-2)))
          (dex-sput-object "Landroid/os/Looper;" "mainLooper" "Landroid/os/Looper;"
            (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;")))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (let
      ((%monitor-1 (dex-const-class "Landroid/os/Looper;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method (dex-sget-object "Landroid/os/Looper;" "mainLooper" "Landroid/os/Looper;"))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/Looper;" "loop" "()V" :ret :void :args
  ()
  :access (:public :static)
  (block method
    (let
      ((me (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;")))
      (when
        (dex-if-eqz me)
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/RuntimeException;")))
            (dex-invoke-direct %new-1 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "No Looper; Looper.prepare() wasn't called on this thread."))
            %new-1)))
      (block break-2
        (loop
          (block continue-3
            (when
              (not
                (dex-if-nez (dex-invoke-static "Landroid/os/Looper;" "loopOnce" "(Landroid/os/Looper;)Z" me)))
              (return-from method))))))))
(defjava "Landroid/os/Looper;" "loopOnce" "(Landroid/os/Looper;)Z" :ret :jboolean :args
  ((me :jobject))
  :access (:public :static)
  (block method
    (let
      ((msg (dex-invoke-virtual (dex-iget-object me "Landroid/os/Looper;" "queue" "Landroid/os/MessageQueue;") "Landroid/os/MessageQueue;" "next" "()Landroid/os/Message;")))
      (when (dex-if-eqz msg) (return-from method 0))
      (let
        ((log (dex-iget-object me "Landroid/os/Looper;" "logging" "Landroid/util/Printer;")))
        (when
          (dex-if-nez log)
          (dex-invoke-interface log "Landroid/util/Printer;" "println" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ">>>>> Dispatching to "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-iget-object msg "Landroid/os/Message;" "target" "Landroid/os/Handler;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-iget-object msg "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string ": "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                (dex-iget msg "Landroid/os/Message;" "what" "I"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
        (dex-invoke-virtual
          (dex-iget-object msg "Landroid/os/Message;" "target" "Landroid/os/Handler;")
          "Landroid/os/Handler;"
          "dispatchMessage"
          "(Landroid/os/Message;)V"
          msg)
        (when
          (dex-if-nez log)
          (dex-invoke-interface log "Landroid/util/Printer;" "println" "(Ljava/lang/String;)V"
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "<<<<< Finished to "))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-iget-object msg "Landroid/os/Message;" "target" "Landroid/os/Handler;"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " "))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-iget-object msg "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
        (return-from method 1)))))
(defjava "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/Looper;"
        (dex-invoke-virtual
          (dex-sget-object "Landroid/os/Looper;" "threadLocal" "Ljava/lang/ThreadLocal;")
          "Ljava/lang/ThreadLocal;"
          "get"
          "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Looper;" "myQueue" "()Landroid/os/MessageQueue;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-iget-object
        (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;")
        "Landroid/os/Looper;"
        "queue"
        "Landroid/os/MessageQueue;"))))
(defjava "Landroid/os/Looper;" "isCurrentThread" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (dex-if-eq
          (dex-invoke-static "Ljava/lang/Thread;" "currentThread" "()Ljava/lang/Thread;")
          (dex-iget-object this "Landroid/os/Looper;" "thread" "Ljava/lang/Thread;"))))))
(defjava "Landroid/os/Looper;" "setMessageLogging" "(Landroid/util/Printer;)V" :ret :void :args
  ((printer :jobject))
  :access (:public)
  (block method (dex-iput-object this "Landroid/os/Looper;" "logging" "Landroid/util/Printer;" printer)))
(defjava "Landroid/os/Looper;" "quit" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Looper;" "queue" "Landroid/os/MessageQueue;")
      "Landroid/os/MessageQueue;"
      "quit"
      "(Z)V"
      0)))
(defjava "Landroid/os/Looper;" "quitSafely" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Looper;" "queue" "Landroid/os/MessageQueue;")
      "Landroid/os/MessageQueue;"
      "quit"
      "(Z)V"
      1)))
(defjava "Landroid/os/Looper;" "getThread" "()Ljava/lang/Thread;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/os/Looper;" "thread" "Ljava/lang/Thread;"))))
(defjava "Landroid/os/Looper;" "getQueue" "()Landroid/os/MessageQueue;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/os/Looper;" "queue" "Landroid/os/MessageQueue;"))))
(defjava "Landroid/os/Looper;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "Looper ("))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/os/Looper;" "thread" "Ljava/lang/Thread;")
            "Ljava/lang/Thread;"
            "getName"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", tid "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(J)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/os/Looper;" "thread" "Ljava/lang/Thread;")
            "Ljava/lang/Thread;"
            "threadId"
            "()J"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ") {"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
            (dex-invoke-static "Ljava/lang/System;" "identityHashCode" "(Ljava/lang/Object;)I" this)))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/os/Looper;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/Looper;" "threadLocal" "Ljava/lang/ThreadLocal;"
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/ThreadLocal;")))
        (dex-invoke-direct %new-1 "Ljava/lang/ThreadLocal;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/Message;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/os/Message.java")
(defjava-field "Landroid/os/Message;" "what" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Message;" "arg1" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Message;" "arg2" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Message;" "obj" "Ljava/lang/Object;" :type :jobject :access (:public))
(defjava-field "Landroid/os/Message;" "replyTo" "Landroid/os/Messenger;" :type :jobject :access (:public))
(defjava-field "Landroid/os/Message;" "sendingUid" "I" :type :jint :access (:public))
(defjava-field "Landroid/os/Message;" "when" "J" :type :jlong)
(defjava-field "Landroid/os/Message;" "data" "Landroid/os/Bundle;" :type :jobject)
(defjava-field "Landroid/os/Message;" "target" "Landroid/os/Handler;" :type :jobject)
(defjava-field "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;" :type :jobject)
(defjava-field "Landroid/os/Message;" "next" "Landroid/os/Message;" :type :jobject)
(defjava-field "Landroid/os/Message;" "asynchronous" "Z" :type :jboolean)
(defjava-field "Landroid/os/Message;" "inUse" "Z" :type :jboolean)
(defjava-field "Landroid/os/Message;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/os/Message;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/os/Message;" "sendingUid" "I" -1)))
(defjava "Landroid/os/Message;" "obtain" "()Landroid/os/Message;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Message;")))
        (dex-invoke-direct %new-1 "Landroid/os/Message;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/Message;" "obtain" "(Landroid/os/Message;)Landroid/os/Message;" :ret :jobject :args
  ((orig :jobject))
  :access (:public :static)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Message;" "obtain" "()Landroid/os/Message;")))
      (dex-iput m "Landroid/os/Message;" "what" "I" (dex-iget orig "Landroid/os/Message;" "what" "I"))
      (dex-iput m "Landroid/os/Message;" "arg1" "I" (dex-iget orig "Landroid/os/Message;" "arg1" "I"))
      (dex-iput m "Landroid/os/Message;" "arg2" "I" (dex-iget orig "Landroid/os/Message;" "arg2" "I"))
      (dex-iput-object m "Landroid/os/Message;" "obj" "Ljava/lang/Object;"
        (dex-iget-object orig "Landroid/os/Message;" "obj" "Ljava/lang/Object;"))
      (dex-iput-object m "Landroid/os/Message;" "replyTo" "Landroid/os/Messenger;"
        (dex-iget-object orig "Landroid/os/Message;" "replyTo" "Landroid/os/Messenger;"))
      (dex-iput m "Landroid/os/Message;" "sendingUid" "I"
        (dex-iget orig "Landroid/os/Message;" "sendingUid" "I"))
      (when
        (dex-if-nez (dex-iget-object orig "Landroid/os/Message;" "data" "Landroid/os/Bundle;"))
        (dex-iput-object m "Landroid/os/Message;" "data" "Landroid/os/Bundle;"
          (let
            ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
            (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V"
              (dex-iget-object orig "Landroid/os/Message;" "data" "Landroid/os/Bundle;"))
            %new-1)))
      (dex-iput-object m "Landroid/os/Message;" "target" "Landroid/os/Handler;"
        (dex-iget-object orig "Landroid/os/Message;" "target" "Landroid/os/Handler;"))
      (dex-iput-object m "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;"
        (dex-iget-object orig "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;"))
      (return-from method m))))
(defjava "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;)Landroid/os/Message;" :ret :jobject :args
  ((h :jobject))
  :access (:public :static)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Message;" "obtain" "()Landroid/os/Message;")))
      (dex-iput-object m "Landroid/os/Message;" "target" "Landroid/os/Handler;" h)
      (return-from method m))))
(defjava "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;Ljava/lang/Runnable;)Landroid/os/Message;" :ret
  :jobject :args
  ((h :jobject) (callback :jobject))
  :access (:public :static)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;)Landroid/os/Message;" h)))
      (dex-iput-object m "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;" callback)
      (return-from method m))))
(defjava "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;I)Landroid/os/Message;" :ret :jobject :args
  ((h :jobject) (what :jint))
  :access (:public :static)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;)Landroid/os/Message;" h)))
      (dex-iput m "Landroid/os/Message;" "what" "I" what)
      (return-from method m))))
(defjava "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;ILjava/lang/Object;)Landroid/os/Message;" :ret
  :jobject :args
  ((h :jobject) (what :jint) (obj :jobject))
  :access (:public :static)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;I)Landroid/os/Message;" h what)))
      (dex-iput-object m "Landroid/os/Message;" "obj" "Ljava/lang/Object;" obj)
      (return-from method m))))
(defjava "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;III)Landroid/os/Message;" :ret :jobject :args
  ((h :jobject) (what :jint) (arg1 :jint) (arg2 :jint))
  :access (:public :static)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;I)Landroid/os/Message;" h what)))
      (dex-iput m "Landroid/os/Message;" "arg1" "I" arg1)
      (dex-iput m "Landroid/os/Message;" "arg2" "I" arg2)
      (return-from method m))))
(defjava "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;IIILjava/lang/Object;)Landroid/os/Message;" :ret
  :jobject :args
  ((h :jobject) (what :jint) (arg1 :jint) (arg2 :jint) (obj :jobject))
  :access (:public :static)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Message;" "obtain" "(Landroid/os/Handler;III)Landroid/os/Message;" h what arg1 arg2)))
      (dex-iput-object m "Landroid/os/Message;" "obj" "Ljava/lang/Object;" obj)
      (return-from method m))))
(defjava "Landroid/os/Message;" "recycle" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/os/Message;" "getWhen" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/os/Message;" "when" "J"))))
(defjava "Landroid/os/Message;" "setTarget" "(Landroid/os/Handler;)V" :ret :void :args
  ((target :jobject))
  :access (:public)
  (block method (dex-iput-object this "Landroid/os/Message;" "target" "Landroid/os/Handler;" target)))
(defjava "Landroid/os/Message;" "getTarget" "()Landroid/os/Handler;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/os/Message;" "target" "Landroid/os/Handler;"))))
(defjava "Landroid/os/Message;" "getCallback" "()Ljava/lang/Runnable;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;"))))
(defjava "Landroid/os/Message;" "getData" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/os/Message;" "data" "Landroid/os/Bundle;"))
      (dex-iput-object this "Landroid/os/Message;" "data" "Landroid/os/Bundle;"
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
          %new-1)))
    (return-from method (dex-iget-object this "Landroid/os/Message;" "data" "Landroid/os/Bundle;"))))
(defjava "Landroid/os/Message;" "peekData" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/os/Message;" "data" "Landroid/os/Bundle;"))))
(defjava "Landroid/os/Message;" "setData" "(Landroid/os/Bundle;)V" :ret :void :args
  ((data :jobject))
  :access (:public)
  (block method (dex-iput-object this "Landroid/os/Message;" "data" "Landroid/os/Bundle;" data)))
(defjava "Landroid/os/Message;" "sendToTarget" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Message;" "target" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "sendMessage"
      "(Landroid/os/Message;)Z"
      this)))
(defjava "Landroid/os/Message;" "isAsynchronous" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/os/Message;" "asynchronous" "Z"))))
(defjava "Landroid/os/Message;" "setAsynchronous" "(Z)V" :ret :void :args
  ((async :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/os/Message;" "asynchronous" "Z" async)))
(defjava "Landroid/os/Message;" "copyFrom" "(Landroid/os/Message;)V" :ret :void :args
  ((o :jobject))
  :access (:public)
  (block method
    (dex-iput this "Landroid/os/Message;" "what" "I" (dex-iget o "Landroid/os/Message;" "what" "I"))
    (dex-iput this "Landroid/os/Message;" "arg1" "I" (dex-iget o "Landroid/os/Message;" "arg1" "I"))
    (dex-iput this "Landroid/os/Message;" "arg2" "I" (dex-iget o "Landroid/os/Message;" "arg2" "I"))
    (dex-iput-object this "Landroid/os/Message;" "obj" "Ljava/lang/Object;"
      (dex-iget-object o "Landroid/os/Message;" "obj" "Ljava/lang/Object;"))
    (dex-iput-object this "Landroid/os/Message;" "replyTo" "Landroid/os/Messenger;"
      (dex-iget-object o "Landroid/os/Message;" "replyTo" "Landroid/os/Messenger;"))
    (dex-iput this "Landroid/os/Message;" "sendingUid" "I"
      (dex-iget o "Landroid/os/Message;" "sendingUid" "I"))
    (dex-iput-object this "Landroid/os/Message;" "data" "Landroid/os/Bundle;"
      (if
        (dex-if-nez (dex-iget-object o "Landroid/os/Message;" "data" "Landroid/os/Bundle;"))
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V"
            (dex-iget-object o "Landroid/os/Message;" "data" "Landroid/os/Bundle;"))
          %new-1)
        0))))
(defjava "Landroid/os/Message;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/Message;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/os/Message;" "what" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/os/Message;" "arg1" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/os/Message;" "arg2" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeBundle" "(Landroid/os/Bundle;)V"
      (dex-iget-object this "Landroid/os/Message;" "data" "Landroid/os/Bundle;"))))
(defjava "Landroid/os/Message;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "{ when="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(J)Ljava/lang/StringBuilder;"
          (dex-sub-long
            (dex-iget-wide this "Landroid/os/Message;" "when" "J")
            (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "ms what="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/os/Message;" "what" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " target="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez (dex-iget-object this "Landroid/os/Message;" "target" "Landroid/os/Handler;"))
            (dex-invoke-virtual
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/os/Message;" "target" "Landroid/os/Handler;")
                "Landroid/os/Handler;"
                "getClass"
                "()Ljava/lang/Class;")
              "Ljava/lang/Class;"
              "getName"
              "()Ljava/lang/String;")
            0))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (if
            (dex-if-nez (dex-iget-object this "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;"))
            (let
              ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " callback="))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                (dex-iget-object this "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;"))
              (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
            (dex-const-string "")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " }"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/os/Message;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/Message;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Message$1;")))
        (dex-invoke-direct %new-1 "Landroid/os/Message$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/Message$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/Message.java")
(defjava "Landroid/os/Message$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Message$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/os/Message;" :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (let
      ((m (dex-invoke-static "Landroid/os/Message;" "obtain" "()Landroid/os/Message;")))
      (dex-iput m "Landroid/os/Message;" "what" "I"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I"))
      (dex-iput m "Landroid/os/Message;" "arg1" "I"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I"))
      (dex-iput m "Landroid/os/Message;" "arg2" "I"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I"))
      (dex-iput-object m "Landroid/os/Message;" "data" "Landroid/os/Bundle;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readBundle"
          "(Ljava/lang/ClassLoader;)Landroid/os/Bundle;"
          0))
      (return-from method m))))
(defjava "Landroid/os/Message$1;" "newArray" "(I)[Landroid/os/Message;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/Message;" size))))
(defjava-class "Landroid/os/MessageQueue;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/os/MessageQueue.java")
(defjava-field "Landroid/os/MessageQueue;" "MONITOR" "Landroid/os/MessageQueue$Waiter;" :type :jobject :access
  (:static :final))
(defjava-field "Landroid/os/MessageQueue;" "quitAllowed" "Z" :type :jboolean :access (:private :final))
(defjava-field "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;" :type :jobject :access
  (:private))
(defjava-field "Landroid/os/MessageQueue;" "quitting" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/os/MessageQueue;" "nextBarrierToken" "I" :type :jint :access (:private))
(defjava-field "Landroid/os/MessageQueue;" "idleHandlers" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/os/MessageQueue;" "waiter" "Landroid/os/MessageQueue$Waiter;" :type :jobject :access
  (:private))
(defjava-field "Landroid/os/MessageQueue;" "blocked" "Z" :type :jboolean :access (:private))
(defjava "Landroid/os/MessageQueue;" "<init>" "(Z)V" :ret :void :args
  ((quit-allowed :jboolean))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/MessageQueue;" "idleHandlers" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/os/MessageQueue;" "waiter" "Landroid/os/MessageQueue$Waiter;"
      (dex-sget-object "Landroid/os/MessageQueue;" "MONITOR" "Landroid/os/MessageQueue$Waiter;"))
    (dex-iput-boolean this "Landroid/os/MessageQueue;" "quitAllowed" "Z" quit-allowed)))
(defjava "Landroid/os/MessageQueue;" "setWaiter" "(Landroid/os/MessageQueue$Waiter;)V" :ret :void :args
  ((w :jobject))
  :access (:public :synchronized)
  (block method
    (dex-iput-object this "Landroid/os/MessageQueue;" "waiter" "Landroid/os/MessageQueue$Waiter;"
      (if
        (dex-if-nez w)
        w
        (dex-sget-object "Landroid/os/MessageQueue;" "MONITOR" "Landroid/os/MessageQueue$Waiter;")))))
(defjava "Landroid/os/MessageQueue;" "isIdle" "()Z" :ret :jboolean :args
  ()
  :access (:public :synchronized)
  (block method
    (return-from method
      (b2i
        (or
          (dex-if-eqz (dex-iget-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;"))
          (dex-if-ltz
            (dex-cmp-long
              (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J")
              (dex-iget-wide
                (dex-iget-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;")
                "Landroid/os/Message;"
                "when"
                "J"))))))))
(defjava "Landroid/os/MessageQueue;" "addIdleHandler" "(Landroid/os/MessageQueue$IdleHandler;)V" :ret :void
  :args ((handler :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz handler)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Can't add a null IdleHandler"))
          %new-1)))
    (let
      ((%monitor-2 this))
      (dex-monitor-enter %monitor-2)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/MessageQueue;" "idleHandlers" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "add"
          "(Ljava/lang/Object;)Z"
          handler)
        (dex-monitor-exit %monitor-2)))))
(defjava "Landroid/os/MessageQueue;" "removeIdleHandler" "(Landroid/os/MessageQueue$IdleHandler;)V" :ret :void
  :args ((handler :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/MessageQueue;" "idleHandlers" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "remove"
          "(Ljava/lang/Object;)Z"
          handler)
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/MessageQueue;" "addOnFileDescriptorEventListener"
  "(Ljava/io/FileDescriptor;ILandroid/os/MessageQueue$OnFileDescriptorEventListener;)V"
  :ret :void
  :args ((fd :jobject) (events :jint) (listener :jobject))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/UnsupportedOperationException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/UnsupportedOperationException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "snx: MessageQueue file descriptor events"))
        %new-1))))
(defjava "Landroid/os/MessageQueue;" "removeOnFileDescriptorEventListener" "(Ljava/io/FileDescriptor;)V" :ret
  :void :args
  ((fd :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/os/MessageQueue;" "next" "()Landroid/os/Message;" :ret :jobject :args
  ()
  (block method
    (let
      ((pending-idle -1))
      (let
        ((timeout (dex-int-to-long 0)))
        (block break-1
          (loop
            (block continue-2
              (let
                ((idle 0))
                (let
                  ((%monitor-3 this))
                  (dex-monitor-enter %monitor-3)
                  (unwind-protect
                    (progn
                      (when
                        (and
                          (dex-if-nez (dex-cmp-long timeout (dex-int-to-long 0)))
                          (not
                            (dex-if-nez (dex-iget-boolean this "Landroid/os/MessageQueue;" "quitting" "Z"))))
                        (progn
                          (dex-iput-boolean this "Landroid/os/MessageQueue;" "blocked" "Z" 1)
                          (dex-try
                            (dex-invoke-interface
                              (dex-iget-object this "Landroid/os/MessageQueue;" "waiter"
                                "Landroid/os/MessageQueue$Waiter;")
                              "Landroid/os/MessageQueue$Waiter;"
                              "await"
                              "(Landroid/os/MessageQueue;J)V"
                              this
                              timeout)
                            (:catch ("Ljava/lang/InterruptedException;") e)
                            (:finally (dex-iput-boolean this "Landroid/os/MessageQueue;" "blocked" "Z" 0)))))
                      (when
                        (dex-if-nez (dex-iget-boolean this "Landroid/os/MessageQueue;" "quitting" "Z"))
                        (return-from method 0))
                      (let
                        ((now (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J")))
                        (let
                          ((prev 0))
                          (let
                            ((msg (dex-iget-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;")))
                            (when
                              (and
                                (dex-if-nez msg)
                                (dex-if-eqz
                                  (dex-iget-object msg "Landroid/os/Message;" "target" "Landroid/os/Handler;")))
                              (block break-4
                                (loop
                                  (block continue-5
                                    (progn
                                      (setq prev msg)
                                      (setq msg
                                        (dex-iget-object msg "Landroid/os/Message;" "next"
                                          "Landroid/os/Message;"))))
                                  (unless
                                    (and
                                      (dex-if-nez msg)
                                      (not
                                        (dex-if-nez
                                          (dex-iget-boolean msg "Landroid/os/Message;" "asynchronous" "Z"))))
                                    (return-from break-4)))))
                            (when
                              (and
                                (dex-if-nez msg)
                                (dex-if-gez
                                  (dex-cmp-long now (dex-iget-wide msg "Landroid/os/Message;" "when" "J"))))
                              (progn
                                (if
                                  (dex-if-nez prev)
                                  (dex-iput-object prev "Landroid/os/Message;" "next" "Landroid/os/Message;"
                                    (dex-iget-object msg "Landroid/os/Message;" "next" "Landroid/os/Message;"))
                                  (dex-iput-object this "Landroid/os/MessageQueue;" "messages"
                                    "Landroid/os/Message;"
                                    (dex-iget-object msg "Landroid/os/Message;" "next" "Landroid/os/Message;")))
                                (dex-iput-object msg "Landroid/os/Message;" "next" "Landroid/os/Message;" 0)
                                (dex-iput-boolean msg "Landroid/os/Message;" "inUse" "Z" 1)
                                (return-from method msg)))
                            (setq timeout
                              (if
                                (dex-if-nez msg)
                                (dex-sub-long (dex-iget-wide msg "Landroid/os/Message;" "when" "J") now)
                                (dex-int-to-long -1)))
                            (when
                              (and
                                (dex-if-ltz pending-idle)
                                (or
                                  (dex-if-eqz
                                    (dex-iget-object this "Landroid/os/MessageQueue;" "messages"
                                      "Landroid/os/Message;"))
                                  (dex-if-ltz
                                    (dex-cmp-long now
                                      (dex-iget-wide
                                        (dex-iget-object this "Landroid/os/MessageQueue;" "messages"
                                          "Landroid/os/Message;")
                                        "Landroid/os/Message;"
                                        "when"
                                        "J")))))
                              (setq pending-idle
                                (dex-invoke-virtual
                                  (dex-iget-object this "Landroid/os/MessageQueue;" "idleHandlers"
                                    "Ljava/util/ArrayList;")
                                  "Ljava/util/ArrayList;"
                                  "size"
                                  "()I")))
                            (when (dex-if-lez pending-idle) (return-from continue-2))
                            (setq idle
                              (let
                                ((%new-6 (dex-new-instance "Ljava/util/ArrayList;")))
                                (dex-invoke-direct %new-6 "Ljava/util/ArrayList;" "<init>"
                                  "(Ljava/util/Collection;)V"
                                  (dex-iget-object this "Landroid/os/MessageQueue;" "idleHandlers"
                                    "Ljava/util/ArrayList;"))
                                %new-6))))))
                    (dex-monitor-exit %monitor-3)))
                (let
                  ((%iterator-10 (dex-invoke-virtual idle "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
                    (h 0))
                  (block break-7
                    (loop
                      (unless
                        (dex-if-nez
                          (dex-invoke-interface %iterator-10 "Ljava/util/Iterator;" "hasNext" "()Z"))
                        (return-from break-7))
                      (setq h
                        (dex-invoke-interface %iterator-10 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                      (block continue-8
                        (let
                          ((keep 0))
                          (dex-try
                            (setq keep
                              (dex-invoke-interface h "Landroid/os/MessageQueue$IdleHandler;" "queueIdle" "()Z"))
                            (:catch
                              ("Ljava/lang/Throwable;")
                              t%
                              (dex-invoke-static "Landroid/util/Log;" "wtf"
                                "(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I"
                                (dex-const-string "MessageQueue")
                                (dex-const-string "IdleHandler threw exception")
                                t%)
                              (setq keep 0)))
                          (when
                            (not (dex-if-nez keep))
                            (let
                              ((%monitor-9 this))
                              (dex-monitor-enter %monitor-9)
                              (unwind-protect
                                (dex-invoke-virtual
                                  (dex-iget-object this "Landroid/os/MessageQueue;" "idleHandlers"
                                    "Ljava/util/ArrayList;")
                                  "Ljava/util/ArrayList;"
                                  "remove"
                                  "(Ljava/lang/Object;)Z"
                                  h)
                                (dex-monitor-exit %monitor-9)))))))))
                (setq pending-idle 0)
                (setq timeout (dex-int-to-long 0))))))))))
(defjava "Landroid/os/MessageQueue;" "quit" "(Z)V" :ret :void :args
  ((safe :jboolean))
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/os/MessageQueue;" "quitAllowed" "Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Main thread not allowed to quit."))
          %new-1)))
    (let
      ((%monitor-2 this))
      (dex-monitor-enter %monitor-2)
      (unwind-protect
        (progn
          (when
            (dex-if-nez (dex-iget-boolean this "Landroid/os/MessageQueue;" "quitting" "Z"))
            (return-from method))
          (dex-iput-boolean this "Landroid/os/MessageQueue;" "quitting" "Z" 1)
          (if
            (dex-if-nez safe)
            (let
              ((now (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J")))
              (let
                ((p (dex-iget-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;")))
                (let
                  ((prev 0))
                  (block break-3
                    (loop
                      (unless
                        (and
                          (dex-if-nez p)
                          (dex-if-lez (dex-cmp-long (dex-iget-wide p "Landroid/os/Message;" "when" "J") now)))
                        (return-from break-3))
                      (block continue-4
                        (progn
                          (setq prev p)
                          (setq p (dex-iget-object p "Landroid/os/Message;" "next" "Landroid/os/Message;"))))))
                  (if
                    (dex-if-nez prev)
                    (dex-iput-object prev "Landroid/os/Message;" "next" "Landroid/os/Message;" 0)
                    (dex-iput-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;" 0)))))
            (dex-iput-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;" 0))
          (dex-invoke-interface
            (dex-iget-object this "Landroid/os/MessageQueue;" "waiter" "Landroid/os/MessageQueue$Waiter;")
            "Landroid/os/MessageQueue$Waiter;"
            "wake"
            "(Landroid/os/MessageQueue;)V"
            this))
        (dex-monitor-exit %monitor-2)))))
(defjava "Landroid/os/MessageQueue;" "postSyncBarrier" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/os/MessageQueue;" "postSyncBarrier" "(J)I"
        (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J")))))
(defjava "Landroid/os/MessageQueue;" "postSyncBarrier" "(J)I" :ret :jint :args
  ((when :jlong))
  :access (:private)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let
          ((token (let* ((%old-2 (dex-iget this "Landroid/os/MessageQueue;" "nextBarrierToken" "I")) (%new-3 (dex-add-int %old-2 1))) (dex-iput this "Landroid/os/MessageQueue;" "nextBarrierToken" "I" %new-3) %old-2)))
          (let
            ((msg (dex-invoke-static "Landroid/os/Message;" "obtain" "()Landroid/os/Message;")))
            (dex-iput-boolean msg "Landroid/os/Message;" "inUse" "Z" 1)
            (dex-iput-wide msg "Landroid/os/Message;" "when" "J" when)
            (dex-iput msg "Landroid/os/Message;" "arg1" "I" token)
            (let
              ((prev 0))
              (let
                ((p (dex-iget-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;")))
                (when
                  (dex-if-nez (dex-cmp-long when (dex-int-to-long 0)))
                  (block break-4
                    (loop
                      (unless
                        (and
                          (dex-if-nez p)
                          (dex-if-lez (dex-cmp-long (dex-iget-wide p "Landroid/os/Message;" "when" "J") when)))
                        (return-from break-4))
                      (block continue-5
                        (progn
                          (setq prev p)
                          (setq p (dex-iget-object p "Landroid/os/Message;" "next" "Landroid/os/Message;")))))))
                (dex-iput-object msg "Landroid/os/Message;" "next" "Landroid/os/Message;" p)
                (if
                  (dex-if-nez prev)
                  (dex-iput-object prev "Landroid/os/Message;" "next" "Landroid/os/Message;" msg)
                  (dex-iput-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;" msg))
                (return-from method token)))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/MessageQueue;" "removeSyncBarrier" "(I)V" :ret :void :args
  ((token :jint))
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let
          ((prev 0))
          (let
            ((p (dex-iget-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;")))
            (block break-2
              (loop
                (unless
                  (and
                    (dex-if-nez p)
                    (or
                      (dex-if-nez (dex-iget-object p "Landroid/os/Message;" "target" "Landroid/os/Handler;"))
                      (dex-if-ne (dex-iget p "Landroid/os/Message;" "arg1" "I") token)))
                  (return-from break-2))
                (block continue-3
                  (progn
                    (setq prev p)
                    (setq p (dex-iget-object p "Landroid/os/Message;" "next" "Landroid/os/Message;"))))))
            (when
              (dex-if-eqz p)
              (dex-throw
                (let
                  ((%new-4 (dex-new-instance "Ljava/lang/IllegalStateException;")))
                  (dex-invoke-direct %new-4 "Ljava/lang/IllegalStateException;" "<init>"
                    "(Ljava/lang/String;)V"
                    (dex-const-string
                      "The specified message queue synchronization barrier token has not been posted or has already been removed."))
                  %new-4)))
            (if
              (dex-if-nez prev)
              (dex-iput-object prev "Landroid/os/Message;" "next" "Landroid/os/Message;"
                (dex-iget-object p "Landroid/os/Message;" "next" "Landroid/os/Message;"))
              (dex-iput-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;"
                (dex-iget-object p "Landroid/os/Message;" "next" "Landroid/os/Message;")))
            (dex-invoke-interface
              (dex-iget-object this "Landroid/os/MessageQueue;" "waiter" "Landroid/os/MessageQueue$Waiter;")
              "Landroid/os/MessageQueue$Waiter;"
              "wake"
              "(Landroid/os/MessageQueue;)V"
              this)))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/MessageQueue;" "enqueueMessage" "(Landroid/os/Message;J)Z" :ret :jboolean :args
  ((msg :jobject) (when :jlong))
  (block method
    (when
      (dex-if-eqz (dex-iget-object msg "Landroid/os/Message;" "target" "Landroid/os/Handler;"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Message must have a target."))
          %new-1)))
    (let
      ((%monitor-2 this))
      (dex-monitor-enter %monitor-2)
      (unwind-protect
        (progn
          (when
            (dex-if-nez (dex-iget-boolean this "Landroid/os/MessageQueue;" "quitting" "Z"))
            (progn
              (dex-invoke-static "Landroid/util/Log;" "w" "(Ljava/lang/String;Ljava/lang/String;)I"
                (dex-const-string "MessageQueue")
                (let
                  ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                    (dex-iget-object msg "Landroid/os/Message;" "target" "Landroid/os/Handler;"))
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string " sending message to a Handler on a dead thread"))
                  (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
              (return-from method 0)))
          (dex-iput-boolean msg "Landroid/os/Message;" "inUse" "Z" 1)
          (dex-iput-wide msg "Landroid/os/Message;" "when" "J" when)
          (let
            ((p (dex-iget-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;")))
            (let
              ((prev 0))
              (if
                (or
                  (or (dex-if-eqz p) (dex-if-eqz (dex-cmp-long when (dex-int-to-long 0))))
                  (dex-if-ltz (dex-cmp-long when (dex-iget-wide p "Landroid/os/Message;" "when" "J"))))
                (progn
                  (dex-iput-object msg "Landroid/os/Message;" "next" "Landroid/os/Message;" p)
                  (dex-iput-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;" msg))
                (progn
                  (block break-4
                    (loop
                      (unless
                        (and
                          (dex-if-nez p)
                          (dex-if-lez (dex-cmp-long (dex-iget-wide p "Landroid/os/Message;" "when" "J") when)))
                        (return-from break-4))
                      (block continue-5
                        (progn
                          (setq prev p)
                          (setq p (dex-iget-object p "Landroid/os/Message;" "next" "Landroid/os/Message;"))))))
                  (dex-iput-object msg "Landroid/os/Message;" "next" "Landroid/os/Message;" p)
                  (dex-iput-object prev "Landroid/os/Message;" "next" "Landroid/os/Message;" msg)))
              (dex-invoke-interface
                (dex-iget-object this "Landroid/os/MessageQueue;" "waiter" "Landroid/os/MessageQueue$Waiter;")
                "Landroid/os/MessageQueue$Waiter;"
                "wake"
                "(Landroid/os/MessageQueue;)V"
                this))))
        (dex-monitor-exit %monitor-2)))
    (return-from method 1)))
(defjava "Landroid/os/MessageQueue;" "hasMessages" "(Landroid/os/Handler;ILjava/lang/Object;)Z" :ret :jboolean
  :args ((h :jobject) (what :jint) (object :jobject))
  (block method
    (when (dex-if-eqz h) (return-from method 0))
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (let*
            ((p (dex-iget-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;")))
            (block break-2
              (loop
                (unless (dex-if-nez p) (return-from break-2))
                (block continue-3
                  (when
                    (and
                      (and
                        (dex-if-eq
                          (dex-iget-object p "Landroid/os/Message;" "target" "Landroid/os/Handler;")
                          h)
                        (dex-if-eq (dex-iget p "Landroid/os/Message;" "what" "I") what))
                      (or
                        (dex-if-eqz object)
                        (dex-if-eq
                          (dex-iget-object p "Landroid/os/Message;" "obj" "Ljava/lang/Object;")
                          object)))
                    (return-from method 1)))
                (setq p (dex-iget-object p "Landroid/os/Message;" "next" "Landroid/os/Message;")))))
          (return-from method 0))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/MessageQueue;" "hasMessages"
  "(Landroid/os/Handler;Ljava/lang/Runnable;Ljava/lang/Object;)Z"
  :ret :jboolean
  :args ((h :jobject) (r :jobject) (object :jobject))
  (block method
    (when (dex-if-eqz h) (return-from method 0))
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (let*
            ((p (dex-iget-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;")))
            (block break-2
              (loop
                (unless (dex-if-nez p) (return-from break-2))
                (block continue-3
                  (when
                    (and
                      (and
                        (dex-if-eq
                          (dex-iget-object p "Landroid/os/Message;" "target" "Landroid/os/Handler;")
                          h)
                        (dex-if-eq
                          (dex-iget-object p "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;")
                          r))
                      (or
                        (dex-if-eqz object)
                        (dex-if-eq
                          (dex-iget-object p "Landroid/os/Message;" "obj" "Ljava/lang/Object;")
                          object)))
                    (return-from method 1)))
                (setq p (dex-iget-object p "Landroid/os/Message;" "next" "Landroid/os/Message;")))))
          (return-from method 0))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/MessageQueue;" "hasMessages" "(Landroid/os/Handler;)Z" :ret :jboolean :args
  ((h :jobject))
  (block method
    (when (dex-if-eqz h) (return-from method 0))
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (let*
            ((p (dex-iget-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;")))
            (block break-2
              (loop
                (unless (dex-if-nez p) (return-from break-2))
                (block continue-3
                  (when
                    (dex-if-eq (dex-iget-object p "Landroid/os/Message;" "target" "Landroid/os/Handler;") h)
                    (return-from method 1)))
                (setq p (dex-iget-object p "Landroid/os/Message;" "next" "Landroid/os/Message;")))))
          (return-from method 0))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/MessageQueue;" "removeMatching" "(Landroid/os/MessageQueue$Match;)V" :ret :void :args
  ((match :jobject))
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let
          ((prev 0))
          (let
            ((p (dex-iget-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;")))
            (block break-2
              (loop
                (unless (dex-if-nez p) (return-from break-2))
                (block continue-3
                  (let
                    ((n (dex-iget-object p "Landroid/os/Message;" "next" "Landroid/os/Message;")))
                    (if
                      (and
                        (dex-if-nez
                          (dex-iget-object p "Landroid/os/Message;" "target" "Landroid/os/Handler;"))
                        (dex-if-nez
                          (dex-invoke-interface match "Landroid/os/MessageQueue$Match;" "test"
                            "(Landroid/os/Message;)Z"
                            p)))
                      (if
                        (dex-if-nez prev)
                        (dex-iput-object prev "Landroid/os/Message;" "next" "Landroid/os/Message;" n)
                        (dex-iput-object this "Landroid/os/MessageQueue;" "messages" "Landroid/os/Message;" n))
                      (setq prev p))
                    (setq p n)))))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/MessageQueue;" "removeMessages" "(Landroid/os/Handler;ILjava/lang/Object;)V" :ret :void
  :args ((h :jobject) (what :jint) (object :jobject))
  (block method
    (when
      (dex-if-nez h)
      (dex-invoke-virtual this "Landroid/os/MessageQueue;" "removeMatching"
        "(Landroid/os/MessageQueue$Match;)V"
        (dex-invoke-custom "Landroid/os/MessageQueue$Match;" "test" "(Landroid/os/Message;)Z"
          (:invoke-static "Landroid/os/MessageQueue;" "lambda$removeMessages$0"
            "(Landroid/os/Handler;ILjava/lang/Object;Landroid/os/Message;)Z")
          h
          what
          object)))))
(defjava "Landroid/os/MessageQueue;" "removeMessages"
  "(Landroid/os/Handler;Ljava/lang/Runnable;Ljava/lang/Object;)V"
  :ret :void
  :args ((h :jobject) (r :jobject) (object :jobject))
  (block method
    (when
      (and (dex-if-nez h) (dex-if-nez r))
      (dex-invoke-virtual this "Landroid/os/MessageQueue;" "removeMatching"
        "(Landroid/os/MessageQueue$Match;)V"
        (dex-invoke-custom "Landroid/os/MessageQueue$Match;" "test" "(Landroid/os/Message;)Z"
          (:invoke-static "Landroid/os/MessageQueue;" "lambda$removeMessages$1"
            "(Landroid/os/Handler;Ljava/lang/Runnable;Ljava/lang/Object;Landroid/os/Message;)Z")
          h
          r
          object)))))
(defjava "Landroid/os/MessageQueue;" "removeCallbacksAndMessages" "(Landroid/os/Handler;Ljava/lang/Object;)V"
  :ret :void
  :args ((h :jobject) (object :jobject))
  (block method
    (when
      (dex-if-nez h)
      (dex-invoke-virtual this "Landroid/os/MessageQueue;" "removeMatching"
        "(Landroid/os/MessageQueue$Match;)V"
        (dex-invoke-custom "Landroid/os/MessageQueue$Match;" "test" "(Landroid/os/Message;)Z"
          (:invoke-static "Landroid/os/MessageQueue;" "lambda$removeCallbacksAndMessages$2"
            "(Landroid/os/Handler;Ljava/lang/Object;Landroid/os/Message;)Z")
          h
          object)))))
(defjava "Landroid/os/MessageQueue;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/MessageQueue;" "MONITOR" "Landroid/os/MessageQueue$Waiter;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/MessageQueue$1;")))
        (dex-invoke-direct %new-1 "Landroid/os/MessageQueue$1;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/MessageQueue;" "lambda$removeMessages$0"
  "(Landroid/os/Handler;ILjava/lang/Object;Landroid/os/Message;)Z"
  :ret :jboolean
  :args ((h :jobject) (what :jint) (object :jobject) (p :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (dex-if-eq (dex-iget-object p "Landroid/os/Message;" "target" "Landroid/os/Handler;") h)
            (dex-if-eq (dex-iget p "Landroid/os/Message;" "what" "I") what))
          (or
            (dex-if-eqz object)
            (dex-if-eq (dex-iget-object p "Landroid/os/Message;" "obj" "Ljava/lang/Object;") object)))))))
(defjava "Landroid/os/MessageQueue;" "lambda$removeMessages$1"
  "(Landroid/os/Handler;Ljava/lang/Runnable;Ljava/lang/Object;Landroid/os/Message;)Z"
  :ret :jboolean
  :args ((h :jobject) (r :jobject) (object :jobject) (p :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (dex-if-eq (dex-iget-object p "Landroid/os/Message;" "target" "Landroid/os/Handler;") h)
            (dex-if-eq (dex-iget-object p "Landroid/os/Message;" "callback" "Ljava/lang/Runnable;") r))
          (or
            (dex-if-eqz object)
            (dex-if-eq (dex-iget-object p "Landroid/os/Message;" "obj" "Ljava/lang/Object;") object)))))))
(defjava "Landroid/os/MessageQueue;" "lambda$removeCallbacksAndMessages$2"
  "(Landroid/os/Handler;Ljava/lang/Object;Landroid/os/Message;)Z"
  :ret :jboolean
  :args ((h :jobject) (object :jobject) (p :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-eq (dex-iget-object p "Landroid/os/Message;" "target" "Landroid/os/Handler;") h)
          (or
            (dex-if-eqz object)
            (dex-if-eq (dex-iget-object p "Landroid/os/Message;" "obj" "Ljava/lang/Object;") object)))))))
(defjava-class "Landroid/os/MessageQueue$Waiter;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/os/MessageQueue.java"
  :outer "Landroid/os/MessageQueue;")
(defjava "Landroid/os/MessageQueue$Waiter;" "await" "(Landroid/os/MessageQueue;J)V" :ret :void :args
  ((queue :jobject) (timeout :jlong))
  :access (:public :abstract))
(defjava "Landroid/os/MessageQueue$Waiter;" "wake" "(Landroid/os/MessageQueue;)V" :ret :void :args
  ((queue :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/os/MessageQueue$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/MessageQueue$Waiter;")
  :source "android/os/MessageQueue.java")
(defjava "Landroid/os/MessageQueue$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/MessageQueue$1;" "await" "(Landroid/os/MessageQueue;J)V" :ret :void :args
  ((queue :jobject) (timeout :jlong))
  :access (:public)
  (block method
    (if
      (dex-if-ltz (dex-cmp-long timeout (dex-int-to-long 0)))
      (dex-invoke-virtual queue "Landroid/os/MessageQueue;" "wait" "()V")
      (when
        (dex-if-gtz (dex-cmp-long timeout (dex-int-to-long 0)))
        (dex-invoke-virtual queue "Landroid/os/MessageQueue;" "wait" "(J)V" timeout)))))
(defjava "Landroid/os/MessageQueue$1;" "wake" "(Landroid/os/MessageQueue;)V" :ret :void :args
  ((queue :jobject))
  :access (:public)
  (block method (dex-invoke-virtual queue "Landroid/os/MessageQueue;" "notifyAll" "()V")))
(defjava-class "Landroid/os/MessageQueue$IdleHandler;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/os/MessageQueue.java"
  :outer "Landroid/os/MessageQueue;")
(defjava "Landroid/os/MessageQueue$IdleHandler;" "queueIdle" "()Z" :ret :jboolean :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/os/MessageQueue$OnFileDescriptorEventListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/os/MessageQueue.java"
  :outer "Landroid/os/MessageQueue;")
(defjava-field "Landroid/os/MessageQueue$OnFileDescriptorEventListener;" "EVENT_INPUT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/MessageQueue$OnFileDescriptorEventListener;" "EVENT_OUTPUT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/os/MessageQueue$OnFileDescriptorEventListener;" "EVENT_ERROR" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava "Landroid/os/MessageQueue$OnFileDescriptorEventListener;" "onFileDescriptorEvents"
  "(Ljava/io/FileDescriptor;I)I"
  :ret :jint
  :args ((fd :jobject) (events :jint))
  :access (:public :abstract))
(defjava-class "Landroid/os/MessageQueue$Match;" :super "Ljava/lang/Object;" :access
  (:static :abstract :interface)
  :source "android/os/MessageQueue.java"
  :outer "Landroid/os/MessageQueue;")
(defjava "Landroid/os/MessageQueue$Match;" "test" "(Landroid/os/Message;)Z" :ret :jboolean :args
  ((m :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/os/Messenger;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/os/Messenger.java")
(defjava-field "Landroid/os/Messenger;" "DESCRIPTOR" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string "android.os.IMessenger"))
(defjava-field "Landroid/os/Messenger;" "SEND" "I" :type :jint :access (:private :static :final) :value 1)
(defjava-field "Landroid/os/Messenger;" "binder" "Landroid/os/IBinder;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/os/Messenger;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/os/Messenger;" "<init>" "(Landroid/os/Handler;)V" :ret :void :args
  ((target :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/Messenger;" "binder" "Landroid/os/IBinder;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Messenger$MessengerBinder;")))
        (dex-invoke-direct %new-1 "Landroid/os/Messenger$MessengerBinder;" "<init>" "(Landroid/os/Handler;)V"
          target)
        %new-1))))
(defjava "Landroid/os/Messenger;" "<init>" "(Landroid/os/IBinder;)V" :ret :void :args
  ((target :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/Messenger;" "binder" "Landroid/os/IBinder;" target)))
(defjava "Landroid/os/Messenger;" "send" "(Landroid/os/Message;)V" :ret :void :args
  ((message :jobject))
  :access (:public)
  (let
    ((mb 0))
    (block method
      (when
        (let
          ((%object-1 (dex-iget-object this "Landroid/os/Messenger;" "binder" "Landroid/os/IBinder;")))
          (and
            (dex-if-nez (dex-instance-of %object-1 "Landroid/os/Messenger$MessengerBinder;"))
            (progn (setq mb (dex-check-cast "Landroid/os/Messenger$MessengerBinder;" %object-1)) t)))
        (progn
          (dex-invoke-virtual
            (dex-iget-object mb "Landroid/os/Messenger$MessengerBinder;" "target" "Landroid/os/Handler;")
            "Landroid/os/Handler;"
            "sendMessage"
            "(Landroid/os/Message;)Z"
            message)
          (return-from method)))
      (let
        ((data (dex-invoke-static "Landroid/os/Parcel;" "obtain" "()Landroid/os/Parcel;")))
        (dex-invoke-virtual data "Landroid/os/Parcel;" "writeInterfaceToken" "(Ljava/lang/String;)V"
          (dex-sget-object "Landroid/os/Messenger;" "DESCRIPTOR" "Ljava/lang/String;"))
        (dex-invoke-virtual data "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" message)
        (dex-invoke-interface
          (dex-iget-object this "Landroid/os/Messenger;" "binder" "Landroid/os/IBinder;")
          "Landroid/os/IBinder;"
          "transact"
          "(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z"
          (dex-sget "Landroid/os/Messenger;" "SEND" "I")
          data
          0
          (dex-sget "Landroid/os/IBinder;" "FLAG_ONEWAY" "I"))))))
(defjava "Landroid/os/Messenger;" "getBinder" "()Landroid/os/IBinder;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/os/Messenger;" "binder" "Landroid/os/IBinder;"))))
(defjava "Landroid/os/Messenger;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((m 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/os/Messenger;"))
                (progn (setq m (dex-check-cast "Landroid/os/Messenger;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-interface
                (dex-iget-object m "Landroid/os/Messenger;" "binder" "Landroid/os/IBinder;")
                "Landroid/os/IBinder;"
                "equals"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object this "Landroid/os/Messenger;" "binder" "Landroid/os/IBinder;")))))))))
(defjava "Landroid/os/Messenger;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/os/Messenger;" "binder" "Landroid/os/IBinder;")
        "Landroid/os/IBinder;"
        "hashCode"
        "()I"))))
(defjava "Landroid/os/Messenger;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/Messenger;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual out "Landroid/os/Parcel;" "writeStrongBinder" "(Landroid/os/IBinder;)V"
      (dex-iget-object this "Landroid/os/Messenger;" "binder" "Landroid/os/IBinder;"))))
(defjava "Landroid/os/Messenger;" "writeMessengerOrNullToParcel" "(Landroid/os/Messenger;Landroid/os/Parcel;)V"
  :ret :void
  :args ((messenger :jobject) (out :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-virtual out "Landroid/os/Parcel;" "writeStrongBinder" "(Landroid/os/IBinder;)V"
      (if
        (dex-if-nez messenger)
        (dex-iget-object messenger "Landroid/os/Messenger;" "binder" "Landroid/os/IBinder;")
        0))))
(defjava "Landroid/os/Messenger;" "readMessengerOrNullFromParcel" "(Landroid/os/Parcel;)Landroid/os/Messenger;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public :static)
  (block method
    (let
      ((b (dex-invoke-virtual in "Landroid/os/Parcel;" "readStrongBinder" "()Landroid/os/IBinder;")))
      (return-from method
        (if
          (dex-if-nez b)
          (let
            ((%new-1 (dex-new-instance "Landroid/os/Messenger;")))
            (dex-invoke-direct %new-1 "Landroid/os/Messenger;" "<init>" "(Landroid/os/IBinder;)V" b)
            %new-1)
          0)))))
(defjava "Landroid/os/Messenger;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/Messenger;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Messenger$1;")))
        (dex-invoke-direct %new-1 "Landroid/os/Messenger$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/Messenger$MessengerBinder;" :super "Landroid/os/Binder;" :access
  (:private :static :final)
  :source "android/os/Messenger.java"
  :outer "Landroid/os/Messenger;")
(defjava-field "Landroid/os/Messenger$MessengerBinder;" "target" "Landroid/os/Handler;" :type :jobject :access
  (:final))
(defjava "Landroid/os/Messenger$MessengerBinder;" "<init>" "(Landroid/os/Handler;)V" :ret :void :args
  ((target :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/Binder;" "<init>" "(Ljava/lang/String;)V"
      (dex-sget-object "Landroid/os/Messenger;" "DESCRIPTOR" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/os/Messenger$MessengerBinder;" "target" "Landroid/os/Handler;" target)))
(defjava "Landroid/os/Messenger$MessengerBinder;" "onTransact" "(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z"
  :ret :jboolean
  :args ((code :jint) (data :jobject) (reply :jobject) (flags :jint))
  :access (:protected)
  (block method
    (when
      (dex-if-ne code (dex-sget "Landroid/os/Messenger;" "SEND" "I"))
      (return-from method
        (dex-invoke-super this "Landroid/os/Binder;" "onTransact" "(ILandroid/os/Parcel;Landroid/os/Parcel;I)Z"
          code
          data
          reply
          flags)))
    (dex-invoke-virtual data "Landroid/os/Parcel;" "enforceInterface" "(Ljava/lang/String;)V"
      (dex-sget-object "Landroid/os/Messenger;" "DESCRIPTOR" "Ljava/lang/String;"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Messenger$MessengerBinder;" "target" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "sendMessage"
      "(Landroid/os/Message;)Z"
      (dex-check-cast "Landroid/os/Message;"
        (dex-invoke-virtual data "Landroid/os/Parcel;" "readValue"
          "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))
    (return-from method 1)))
(defjava-class "Landroid/os/Messenger$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/Messenger.java")
(defjava "Landroid/os/Messenger$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Messenger$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/os/Messenger;" :ret
  :jobject :args
  ((in :jobject))
  :access (:public)
  (block method
    (let
      ((b (dex-invoke-virtual in "Landroid/os/Parcel;" "readStrongBinder" "()Landroid/os/IBinder;")))
      (return-from method
        (if
          (dex-if-nez b)
          (let
            ((%new-1 (dex-new-instance "Landroid/os/Messenger;")))
            (dex-invoke-direct %new-1 "Landroid/os/Messenger;" "<init>" "(Landroid/os/IBinder;)V" b)
            %new-1)
          0)))))
(defjava "Landroid/os/Messenger$1;" "newArray" "(I)[Landroid/os/Messenger;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/Messenger;" size))))
(defjava-class "Landroid/os/NetworkOnMainThreadException;" :super "Landroid/util/AndroidRuntimeException;"
  :access (:public)
  :source "android/os/NetworkOnMainThreadException.java")
(defjava "Landroid/os/NetworkOnMainThreadException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/util/AndroidRuntimeException;" "<init>" "()V")))
(defjava "Landroid/os/NetworkOnMainThreadException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidRuntimeException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava "Landroid/os/NetworkOnMainThreadException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret
  :void :args
  ((message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidRuntimeException;" "<init>" "(Ljava/lang/String;)V" message)
    (dex-invoke-virtual this "Landroid/os/NetworkOnMainThreadException;" "initCause"
      "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
      cause)))
(defjava "Landroid/os/NetworkOnMainThreadException;" "<init>" "(Ljava/lang/Exception;)V" :ret :void :args
  ((cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidRuntimeException;" "<init>" "(Ljava/lang/String;)V"
      (if
        (dex-if-nez cause)
        (dex-invoke-virtual cause "Ljava/lang/Exception;" "toString" "()Ljava/lang/String;")
        0))
    (dex-invoke-virtual this "Landroid/os/NetworkOnMainThreadException;" "initCause"
      "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
      cause)))
(defjava-class "Landroid/os/OperationCanceledException;" :super "Ljava/lang/RuntimeException;" :access
  (:public)
  :source "android/os/OperationCanceledException.java")
(defjava "Landroid/os/OperationCanceledException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/OperationCanceledException;" "<init>" "(Ljava/lang/String;)V" 0)))
(defjava "Landroid/os/OperationCanceledException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
      (if (dex-if-nez message) message (dex-const-string "The operation has been canceled.")))))
(defjava-class "Landroid/os/OutcomeReceiver;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/os/OutcomeReceiver.java")
(defjava "Landroid/os/OutcomeReceiver;" "onResult" "(Ljava/lang/Object;)V" :ret :void :args
  ((result :jobject))
  :access (:public :abstract))
(defjava "Landroid/os/OutcomeReceiver;" "onError" "(Ljava/lang/Throwable;)V" :ret :void :args
  ((error :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/os/Parcel;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/os/Parcel.java")
(defjava-field "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;" :type :jobject :access (:private))
(defjava-field "Landroid/os/Parcel;" "size" "I" :type :jint :access (:private))
(defjava-field "Landroid/os/Parcel;" "objects" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/os/Parcel;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;"
      (dex-invoke-virtual
        (dex-invoke-static "Ljava/nio/ByteBuffer;" "allocate" "(I)Ljava/nio/ByteBuffer;" 256)
        "Ljava/nio/ByteBuffer;"
        "order"
        "(Ljava/nio/ByteOrder;)Ljava/nio/ByteBuffer;"
        (dex-sget-object "Ljava/nio/ByteOrder;" "LITTLE_ENDIAN" "Ljava/nio/ByteOrder;")))
    (dex-iput-object this "Landroid/os/Parcel;" "objects" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/Parcel;" "obtain" "()Landroid/os/Parcel;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Parcel;")))
        (dex-invoke-direct %new-1 "Landroid/os/Parcel;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/Parcel;" "obtain" "(Landroid/os/IBinder;)Landroid/os/Parcel;" :ret :jobject :args
  ((binder :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Parcel;")))
        (dex-invoke-direct %new-1 "Landroid/os/Parcel;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/Parcel;" "recycle" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/os/Parcel;" "dataSize" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/os/Parcel;" "size" "I"))))
(defjava "Landroid/os/Parcel;" "dataAvail" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sub-int
        (dex-iget this "Landroid/os/Parcel;" "size" "I")
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "position"
          "()I")))))
(defjava "Landroid/os/Parcel;" "dataPosition" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
        "Ljava/nio/ByteBuffer;"
        "position"
        "()I"))))
(defjava "Landroid/os/Parcel;" "dataCapacity" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
        "Ljava/nio/ByteBuffer;"
        "capacity"
        "()I"))))
(defjava "Landroid/os/Parcel;" "setDataSize" "(I)V" :ret :void :args
  ((n :jint))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/os/Parcel;" "ensure" "(I)V" n)
    (dex-iput this "Landroid/os/Parcel;" "size" "I" n)
    (when
      (dex-if-gt
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "position"
          "()I")
        n)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
        "Ljava/nio/ByteBuffer;"
        "position"
        "(I)Ljava/nio/ByteBuffer;"
        n))))
(defjava "Landroid/os/Parcel;" "setDataPosition" "(I)V" :ret :void :args
  ((pos :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
      "Ljava/nio/ByteBuffer;"
      "position"
      "(I)Ljava/nio/ByteBuffer;"
      (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" pos
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "capacity"
          "()I")))))
(defjava "Landroid/os/Parcel;" "setDataCapacity" "(I)V" :ret :void :args
  ((n :jint))
  :access (:public)
  (block method (dex-invoke-direct this "Landroid/os/Parcel;" "ensure" "(I)V" n)))
(defjava "Landroid/os/Parcel;" "hasFileDescriptors" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/Parcel;" "marshall" "()[B" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((out (dex-new-array "[B" (dex-iget this "Landroid/os/Parcel;" "size" "I"))))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "array"
          "()[B")
        0
        out
        0
        (dex-iget this "Landroid/os/Parcel;" "size" "I"))
      (return-from method out))))
(defjava "Landroid/os/Parcel;" "unmarshall" "([BII)V" :ret :void :args
  ((bytes :jarray) (offset :jint) (length :jint))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;"
      (dex-invoke-virtual
        (dex-invoke-static "Ljava/nio/ByteBuffer;" "allocate" "(I)Ljava/nio/ByteBuffer;"
          (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" length 16))
        "Ljava/nio/ByteBuffer;"
        "order"
        "(Ljava/nio/ByteOrder;)Ljava/nio/ByteBuffer;"
        (dex-sget-object "Ljava/nio/ByteOrder;" "LITTLE_ENDIAN" "Ljava/nio/ByteOrder;")))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
      "Ljava/nio/ByteBuffer;"
      "put"
      "([BII)Ljava/nio/ByteBuffer;"
      bytes
      offset
      length)
    (dex-iput this "Landroid/os/Parcel;" "size" "I" length)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
      "Ljava/nio/ByteBuffer;"
      "position"
      "(I)Ljava/nio/ByteBuffer;"
      0)))
(defjava "Landroid/os/Parcel;" "appendFrom" "(Landroid/os/Parcel;II)V" :ret :void :args
  ((parcel :jobject) (offset :jint) (length :jint))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/os/Parcel;" "ensure" "(I)V"
      (dex-add-int
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "position"
          "()I")
        length))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
      "Ljava/nio/ByteBuffer;"
      "put"
      "([BII)Ljava/nio/ByteBuffer;"
      (dex-invoke-virtual
        (dex-iget-object parcel "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
        "Ljava/nio/ByteBuffer;"
        "array"
        "()[B")
      offset
      length)
    (dex-invoke-direct this "Landroid/os/Parcel;" "grow" "()V")))
(defjava "Landroid/os/Parcel;" "ensure" "(I)V" :ret :void :args
  ((need :jint))
  :access (:private)
  (block method
    (when
      (dex-if-le need
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "capacity"
          "()I"))
      (return-from method))
    (let
      ((bigger (dex-invoke-virtual (dex-invoke-static "Ljava/nio/ByteBuffer;" "allocate" "(I)Ljava/nio/ByteBuffer;" (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" need (dex-mul-int (dex-invoke-virtual (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;") "Ljava/nio/ByteBuffer;" "capacity" "()I") 2))) "Ljava/nio/ByteBuffer;" "order" "(Ljava/nio/ByteOrder;)Ljava/nio/ByteBuffer;" (dex-sget-object "Ljava/nio/ByteOrder;" "LITTLE_ENDIAN" "Ljava/nio/ByteOrder;"))))
      (let
        ((pos (dex-invoke-virtual (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;") "Ljava/nio/ByteBuffer;" "position" "()I")))
        (dex-invoke-virtual bigger "Ljava/nio/ByteBuffer;" "put" "([BII)Ljava/nio/ByteBuffer;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
            "Ljava/nio/ByteBuffer;"
            "array"
            "()[B")
          0
          (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I"
            (dex-iget this "Landroid/os/Parcel;" "size" "I")
            pos))
        (dex-invoke-virtual bigger "Ljava/nio/ByteBuffer;" "position" "(I)Ljava/nio/ByteBuffer;" pos)
        (dex-iput-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;" bigger)))))
(defjava "Landroid/os/Parcel;" "grow" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-gt
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "position"
          "()I")
        (dex-iget this "Landroid/os/Parcel;" "size" "I"))
      (dex-iput this "Landroid/os/Parcel;" "size" "I"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "position"
          "()I")))))
(defjava "Landroid/os/Parcel;" "pad" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (block break-1
      (loop
        (unless
          (dex-if-nez
            (dex-and-int
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
                "Ljava/nio/ByteBuffer;"
                "position"
                "()I")
              3))
          (return-from break-1))
        (block continue-2
          (progn
            (dex-invoke-direct this "Landroid/os/Parcel;" "ensure" "(I)V"
              (dex-add-int
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
                  "Ljava/nio/ByteBuffer;"
                  "position"
                  "()I")
                1))
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
              "Ljava/nio/ByteBuffer;"
              "put"
              "(B)Ljava/nio/ByteBuffer;"
              (dex-int-to-byte 0))))))
    (dex-invoke-direct this "Landroid/os/Parcel;" "grow" "()V")))
(defjava "Landroid/os/Parcel;" "writeInterfaceToken" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" 0)
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V" name)))
(defjava "Landroid/os/Parcel;" "enforceInterface" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")
    (let
      ((token (dex-invoke-virtual this "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;")))
      (when
        (and
          (dex-if-nez name)
          (not
            (dex-if-nez (dex-invoke-virtual name "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z" token))))
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/SecurityException;")))
            (dex-invoke-direct %new-1 "Ljava/lang/SecurityException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "Binder invocation to an incorrect interface"))
            %new-1))))))
(defjava "Landroid/os/Parcel;" "writeNoException" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" 0)))
(defjava "Landroid/os/Parcel;" "readException" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((code (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when
        (dex-if-nez code)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/RuntimeException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "snx: Parcel exception "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  code)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string ": "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-invoke-virtual this "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2))))))
(defjava "Landroid/os/Parcel;" "writeByte" "(B)V" :ret :void :args
  ((v :jbyte))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" v)))
(defjava "Landroid/os/Parcel;" "writeBoolean" "(Z)V" :ret :void :args
  ((v :jboolean))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" (if (dex-if-nez v) 1 0))))
(defjava "Landroid/os/Parcel;" "writeInt" "(I)V" :ret :void :args
  ((v :jint))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/os/Parcel;" "ensure" "(I)V"
      (dex-add-int
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "position"
          "()I")
        4))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
      "Ljava/nio/ByteBuffer;"
      "putInt"
      "(I)Ljava/nio/ByteBuffer;"
      v)
    (dex-invoke-direct this "Landroid/os/Parcel;" "grow" "()V")))
(defjava "Landroid/os/Parcel;" "writeLong" "(J)V" :ret :void :args
  ((v :jlong))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/os/Parcel;" "ensure" "(I)V"
      (dex-add-int
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "position"
          "()I")
        8))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
      "Ljava/nio/ByteBuffer;"
      "putLong"
      "(J)Ljava/nio/ByteBuffer;"
      v)
    (dex-invoke-direct this "Landroid/os/Parcel;" "grow" "()V")))
(defjava "Landroid/os/Parcel;" "writeFloat" "(F)V" :ret :void :args
  ((v :jfloat))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/os/Parcel;" "ensure" "(I)V"
      (dex-add-int
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "position"
          "()I")
        4))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
      "Ljava/nio/ByteBuffer;"
      "putFloat"
      "(F)Ljava/nio/ByteBuffer;"
      v)
    (dex-invoke-direct this "Landroid/os/Parcel;" "grow" "()V")))
(defjava "Landroid/os/Parcel;" "writeDouble" "(D)V" :ret :void :args
  ((v :jdouble))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/os/Parcel;" "ensure" "(I)V"
      (dex-add-int
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "position"
          "()I")
        8))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
      "Ljava/nio/ByteBuffer;"
      "putDouble"
      "(D)Ljava/nio/ByteBuffer;"
      v)
    (dex-invoke-direct this "Landroid/os/Parcel;" "grow" "()V")))
(defjava "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V" :ret :void :args
  ((s :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz s)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I"))
    (dex-invoke-direct this "Landroid/os/Parcel;" "ensure" "(I)V"
      (dex-add-int
        (dex-add-int
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
            "Ljava/nio/ByteBuffer;"
            "position"
            "()I")
          (dex-mul-int 2 (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I")))
        2))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I"))
            (return-from break-1))
          (block continue-2
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
              "Ljava/nio/ByteBuffer;"
              "putChar"
              "(C)Ljava/nio/ByteBuffer;"
              (dex-invoke-virtual s "Ljava/lang/String;" "charAt" "(I)C" i)))
          (setq i (dex-add-int i 1)))))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
      "Ljava/nio/ByteBuffer;"
      "putChar"
      "(C)Ljava/nio/ByteBuffer;"
      (dex-int-to-char 0))
    (dex-invoke-direct this "Landroid/os/Parcel;" "pad" "()V")))
(defjava "Landroid/os/Parcel;" "writeString8" "(Ljava/lang/String;)V" :ret :void :args
  ((s :jstring))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V" s)))
(defjava "Landroid/os/Parcel;" "writeString16" "(Ljava/lang/String;)V" :ret :void :args
  ((s :jstring))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V" s)))
(defjava "Landroid/os/Parcel;" "writeCharSequence" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((s :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (if
        (dex-if-nez s)
        (dex-invoke-interface s "Ljava/lang/CharSequence;" "toString" "()Ljava/lang/String;")
        0))))
(defjava "Landroid/os/Parcel;" "writeByteArray" "([B)V" :ret :void :args
  ((b :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeByteArray" "([BII)V" b 0
      (if (dex-if-nez b) (dex-array-length b) 0))))
(defjava "Landroid/os/Parcel;" "writeByteArray" "([BII)V" :ret :void :args
  ((b :jarray) (offset :jint) (len :jint))
  :access (:public)
  (block method
    (when
      (dex-if-eqz b)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" len)
    (dex-invoke-direct this "Landroid/os/Parcel;" "ensure" "(I)V"
      (dex-add-int
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "position"
          "()I")
        len))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
      "Ljava/nio/ByteBuffer;"
      "put"
      "([BII)Ljava/nio/ByteBuffer;"
      b
      offset
      len)
    (dex-invoke-direct this "Landroid/os/Parcel;" "pad" "()V")))
(defjava "Landroid/os/Parcel;" "writeBlob" "([B)V" :ret :void :args
  ((b :jarray))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/os/Parcel;" "writeByteArray" "([B)V" b)))
(defjava "Landroid/os/Parcel;" "writeIntArray" "([I)V" :ret :void :args
  ((a :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-eqz a)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" (dex-array-length a))
    (let
      ((%array-3 a) (%i-4 0) (v 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq v (dex-aget %array-3 %i-4))
          (block continue-2 (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" v))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/os/Parcel;" "writeLongArray" "([J)V" :ret :void :args
  ((a :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-eqz a)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" (dex-array-length a))
    (let
      ((%array-3 a) (%i-4 0) (v 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq v (dex-aget-wide %array-3 %i-4))
          (block continue-2 (dex-invoke-virtual this "Landroid/os/Parcel;" "writeLong" "(J)V" v))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/os/Parcel;" "writeFloatArray" "([F)V" :ret :void :args
  ((a :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-eqz a)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" (dex-array-length a))
    (let
      ((%array-3 a) (%i-4 0) (v 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq v (dex-aget %array-3 %i-4))
          (block continue-2 (dex-invoke-virtual this "Landroid/os/Parcel;" "writeFloat" "(F)V" v))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/os/Parcel;" "writeStringArray" "([Ljava/lang/String;)V" :ret :void :args
  ((a :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-eqz a)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" (dex-array-length a))
    (let
      ((%array-3 a) (%i-4 0) (v 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq v (dex-aget-object %array-3 %i-4))
          (block continue-2
            (dex-invoke-virtual this "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V" v))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/os/Parcel;" "writeStringList" "(Ljava/util/List;)V" :ret :void :args
  ((list :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz list)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-invoke-interface list "Ljava/util/List;" "size" "()I"))
    (let
      ((%iterator-3 (dex-invoke-interface list "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;")) (v 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq v (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual this "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V" v)))))))
(defjava "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V" :ret :void :args
  ((o :jobject))
  :access (:private)
  (block method
    (when
      (dex-if-eqz o)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/Parcel;" "objects" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      o)
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-sub-int
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "objects" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "size"
          "()I")
        1))))
(defjava "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (let
      ((i (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (return-from method
        (if
          (and
            (dex-if-gez i)
            (dex-if-lt i
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/os/Parcel;" "objects" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "size"
                "()I")))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/os/Parcel;" "objects" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "get"
            "(I)Ljava/lang/Object;"
            i)
          0)))))
(defjava "Landroid/os/Parcel;" "writeStrongBinder" "(Landroid/os/IBinder;)V" :ret :void :args
  ((b :jobject))
  :access (:public)
  (block method (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V" b)))
(defjava "Landroid/os/Parcel;" "writeStrongInterface" "(Landroid/os/IInterface;)V" :ret :void :args
  ((i :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeStrongBinder" "(Landroid/os/IBinder;)V"
      (if
        (dex-if-nez i)
        (dex-invoke-interface i "Landroid/os/IInterface;" "asBinder" "()Landroid/os/IBinder;")
        0))))
(defjava "Landroid/os/Parcel;" "writeBundle" "(Landroid/os/Bundle;)V" :ret :void :args
  ((b :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V"
      (if
        (dex-if-nez b)
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V" b)
          %new-1)
        0))))
(defjava "Landroid/os/Parcel;" "writePersistableBundle" "(Landroid/os/PersistableBundle;)V" :ret :void :args
  ((b :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V"
      (if
        (dex-if-nez b)
        (let
          ((%new-1 (dex-new-instance "Landroid/os/PersistableBundle;")))
          (dex-invoke-direct %new-1 "Landroid/os/PersistableBundle;" "<init>"
            "(Landroid/os/PersistableBundle;)V"
            b)
          %new-1)
        0))))
(defjava "Landroid/os/Parcel;" "writeSerializable" "(Ljava/io/Serializable;)V" :ret :void :args
  ((s :jobject))
  :access (:public)
  (block method (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V" s)))
(defjava "Landroid/os/Parcel;" "writeMap" "(Ljava/util/Map;)V" :ret :void :args
  ((m :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V"
      (if
        (dex-if-nez m)
        (let
          ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
          (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "(Ljava/util/Map;)V" m)
          %new-1)
        0))))
(defjava "Landroid/os/Parcel;" "writeList" "(Ljava/util/List;)V" :ret :void :args
  ((l :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V"
      (if
        (dex-if-nez l)
        (let
          ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" l)
          %new-1)
        0))))
(defjava "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" :ret :void :args
  ((v :jobject))
  :access (:public)
  (block method (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V" v)))
(defjava "Landroid/os/Parcel;" "writeSparseArray" "(Landroid/util/SparseArray;)V" :ret :void :args
  ((a :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V"
      (if
        (dex-if-nez a)
        (dex-invoke-virtual a "Landroid/util/SparseArray;" "clone" "()Landroid/util/SparseArray;")
        0))))
(defjava "Landroid/os/Parcel;" "writeTypedObject" "(Landroid/os/Parcelable;I)V" :ret :void :args
  ((p :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V" p)))
(defjava "Landroid/os/Parcel;" "writeParcelable" "(Landroid/os/Parcelable;I)V" :ret :void :args
  ((p :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V" p)))
(defjava "Landroid/os/Parcel;" "writeTypedList" "(Ljava/util/List;)V" :ret :void :args
  ((l :jobject))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/os/Parcel;" "writeList" "(Ljava/util/List;)V" l)))
(defjava "Landroid/os/Parcel;" "writeTypedArray" "([Landroid/os/Parcelable;I)V" :ret :void :args
  ((a :jarray) (flags :jint))
  :access (:public)
  (block method (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V" a)))
(defjava "Landroid/os/Parcel;" "writeParcelableArray" "([Landroid/os/Parcelable;I)V" :ret :void :args
  ((a :jarray) (flags :jint))
  :access (:public)
  (block method (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V" a)))
(defjava "Landroid/os/Parcel;" "writeFileDescriptor" "(Ljava/io/FileDescriptor;)V" :ret :void :args
  ((fd :jobject))
  :access (:public)
  (block method (dex-invoke-direct this "Landroid/os/Parcel;" "writeObject" "(Ljava/lang/Object;)V" fd)))
(defjava "Landroid/os/Parcel;" "readByte" "()B" :ret :jbyte :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-int-to-byte (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))))
(defjava "Landroid/os/Parcel;" "readBoolean" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (b2i (dex-if-nez (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I"))))))
(defjava "Landroid/os/Parcel;" "readInt" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-ge (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I") 4)
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "getInt"
          "()I")
        0))))
(defjava "Landroid/os/Parcel;" "readLong" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-ge (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I") 8)
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "getLong"
          "()J")
        (dex-int-to-long 0)))))
(defjava "Landroid/os/Parcel;" "readFloat" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-ge (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I") 4)
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "getFloat"
          "()F")
        (dex-int-to-float 0)))))
(defjava "Landroid/os/Parcel;" "readDouble" "()D" :ret :jdouble :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-ge (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I") 8)
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "getDouble"
          "()D")
        (dex-int-to-double 0)))))
(defjava "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when
        (or
          (dex-if-ltz n)
          (dex-if-gt n (dex-div-int (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I") 2)))
        (return-from method 0))
      (let
        ((c (dex-new-array "[C" n)))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i n) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 c) (%index-4 i))
                  (dex-aput-char %array-3 %index-4
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
                      "Ljava/nio/ByteBuffer;"
                      "getChar"
                      "()C"))))
              (setq i (dex-add-int i 1)))))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "getChar"
          "()C")
        (block break-6
          (loop
            (unless
              (and
                (dex-if-nez
                  (dex-and-int
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
                      "Ljava/nio/ByteBuffer;"
                      "position"
                      "()I")
                    3))
                (dex-if-lt
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
                    "Ljava/nio/ByteBuffer;"
                    "position"
                    "()I")
                  (dex-iget this "Landroid/os/Parcel;" "size" "I")))
              (return-from break-6))
            (block continue-7
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
                "Ljava/nio/ByteBuffer;"
                "get"
                "()B"))))
        (return-from method
          (let
            ((%new-8 (dex-new-instance "Ljava/lang/String;")))
            (dex-invoke-direct %new-8 "Ljava/lang/String;" "<init>" "([C)V" c)
            %new-8))))))
(defjava "Landroid/os/Parcel;" "readString8" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))))
(defjava "Landroid/os/Parcel;" "readString16" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))))
(defjava "Landroid/os/Parcel;" "readCharSequence" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))))
(defjava "Landroid/os/Parcel;" "createByteArray" "()[B" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when
        (or (dex-if-ltz n) (dex-if-gt n (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I")))
        (return-from method 0))
      (let
        ((b (dex-new-array "[B" n)))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
          "Ljava/nio/ByteBuffer;"
          "get"
          "([B)Ljava/nio/ByteBuffer;"
          b)
        (block break-1
          (loop
            (unless
              (and
                (dex-if-nez
                  (dex-and-int
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
                      "Ljava/nio/ByteBuffer;"
                      "position"
                      "()I")
                    3))
                (dex-if-lt
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
                    "Ljava/nio/ByteBuffer;"
                    "position"
                    "()I")
                  (dex-iget this "Landroid/os/Parcel;" "size" "I")))
              (return-from break-1))
            (block continue-2
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/os/Parcel;" "data" "Ljava/nio/ByteBuffer;")
                "Ljava/nio/ByteBuffer;"
                "get"
                "()B"))))
        (return-from method b)))))
(defjava "Landroid/os/Parcel;" "readByteArray" "([B)V" :ret :void :args
  ((dest :jarray))
  :access (:public)
  (block method
    (let
      ((b (dex-invoke-virtual this "Landroid/os/Parcel;" "createByteArray" "()[B")))
      (when
        (or (dex-if-eqz b) (dex-if-ne (dex-array-length b) (dex-array-length dest)))
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/RuntimeException;")))
            (dex-invoke-direct %new-1 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "bad array lengths"))
            %new-1)))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V" b 0 dest
        0
        (dex-array-length b)))))
(defjava "Landroid/os/Parcel;" "readBlob" "()[B" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method (dex-invoke-virtual this "Landroid/os/Parcel;" "createByteArray" "()[B"))))
(defjava "Landroid/os/Parcel;" "createIntArray" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when (dex-if-ltz n) (return-from method 0))
      (let
        ((a (dex-new-array "[I" n)))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i n) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 a) (%index-4 i))
                  (dex-aput %array-3 %index-4 (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I"))))
              (setq i (dex-add-int i 1)))))
        (return-from method a)))))
(defjava "Landroid/os/Parcel;" "createLongArray" "()[J" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when (dex-if-ltz n) (return-from method 0))
      (let
        ((a (dex-new-array "[J" n)))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i n) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 a) (%index-4 i))
                  (dex-aput-wide %array-3 %index-4
                    (dex-invoke-virtual this "Landroid/os/Parcel;" "readLong" "()J"))))
              (setq i (dex-add-int i 1)))))
        (return-from method a)))))
(defjava "Landroid/os/Parcel;" "createFloatArray" "()[F" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when (dex-if-ltz n) (return-from method 0))
      (let
        ((a (dex-new-array "[F" n)))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i n) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 a) (%index-4 i))
                  (dex-aput %array-3 %index-4
                    (dex-invoke-virtual this "Landroid/os/Parcel;" "readFloat" "()F"))))
              (setq i (dex-add-int i 1)))))
        (return-from method a)))))
(defjava "Landroid/os/Parcel;" "readStringArray" "([Ljava/lang/String;)V" :ret :void :args
  ((val :jarray))
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when
        (dex-if-ne n (dex-array-length val))
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/RuntimeException;")))
            (dex-invoke-direct %new-1 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "bad array lengths"))
            %new-1)))
      (let*
        ((i 0))
        (block break-2
          (loop
            (unless (dex-if-lt i n) (return-from break-2))
            (block continue-3
              (let*
                ((%array-4 val) (%index-5 i))
                (dex-aput-object %array-4 %index-5
                  (dex-invoke-virtual this "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))))
            (setq i (dex-add-int i 1))))))))
(defjava "Landroid/os/Parcel;" "createStringArray" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when (dex-if-ltz n) (return-from method 0))
      (let
        ((a (dex-new-array "[Ljava/lang/String;" n)))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i n) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 a) (%index-4 i))
                  (dex-aput-object %array-3 %index-4
                    (dex-invoke-virtual this "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))))
              (setq i (dex-add-int i 1)))))
        (return-from method a)))))
(defjava "Landroid/os/Parcel;" "createStringArrayList" "()Ljava/util/ArrayList;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when (dex-if-ltz n) (return-from method 0))
      (let
        ((a (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(I)V" n) %new-1)))
        (let*
          ((i 0))
          (block break-2
            (loop
              (unless (dex-if-lt i n) (return-from break-2))
              (block continue-3
                (dex-invoke-virtual a "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
                  (dex-invoke-virtual this "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;")))
              (setq i (dex-add-int i 1)))))
        (return-from method a)))))
(defjava "Landroid/os/Parcel;" "readStringList" "(Ljava/util/List;)V" :ret :void :args
  ((list :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface list "Ljava/util/List;" "clear" "()V")
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless (dex-if-lt i n) (return-from break-1))
            (block continue-2
              (dex-invoke-interface list "Ljava/util/List;" "add" "(Ljava/lang/Object;)Z"
                (dex-invoke-virtual this "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;")))
            (setq i (dex-add-int i 1))))))))
(defjava "Landroid/os/Parcel;" "readStrongBinder" "()Landroid/os/IBinder;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/IBinder;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readBundle" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/Bundle;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readBundle" "(Ljava/lang/ClassLoader;)Landroid/os/Bundle;" :ret :jobject :args
  ((loader :jobject))
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Landroid/os/Parcel;" "readBundle" "()Landroid/os/Bundle;"))))
(defjava "Landroid/os/Parcel;" "readPersistableBundle" "()Landroid/os/PersistableBundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/PersistableBundle;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readPersistableBundle"
  "(Ljava/lang/ClassLoader;)Landroid/os/PersistableBundle;"
  :ret :jobject
  :args ((loader :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Parcel;" "readPersistableBundle" "()Landroid/os/PersistableBundle;"))))
(defjava "Landroid/os/Parcel;" "readSerializable" "()Ljava/io/Serializable;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/io/Serializable;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;" :ret :jobject :args
  ((loader :jobject))
  :access (:public)
  (block method
    (return-from method (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
(defjava "Landroid/os/Parcel;" "readParcelable" "(Ljava/lang/ClassLoader;)Landroid/os/Parcelable;" :ret
  :jobject :args
  ((loader :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/Parcelable;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readParcelable" "(Ljava/lang/ClassLoader;Ljava/lang/Class;)Ljava/lang/Object;"
  :ret :jobject
  :args ((loader :jobject) (clazz :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual clazz "Ljava/lang/Class;" "cast" "(Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readTypedObject" "(Landroid/os/Parcelable$Creator;)Ljava/lang/Object;" :ret
  :jobject :args
  ((c :jobject))
  :access (:public)
  (block method
    (return-from method (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
(defjava "Landroid/os/Parcel;" "createTypedArrayList" "(Landroid/os/Parcelable$Creator;)Ljava/util/ArrayList;"
  :ret :jobject
  :args ((c :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/util/ArrayList;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readMap" "(Ljava/util/Map;Ljava/lang/ClassLoader;)V" :ret :void :args
  ((out-val :jobject) (loader :jobject))
  :access (:public)
  (block method
    (let
      ((m (dex-check-cast "Ljava/util/Map;" (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
      (when (dex-if-nez m) (dex-invoke-interface out-val "Ljava/util/Map;" "putAll" "(Ljava/util/Map;)V" m)))))
(defjava "Landroid/os/Parcel;" "readList" "(Ljava/util/List;Ljava/lang/ClassLoader;)V" :ret :void :args
  ((out-val :jobject) (loader :jobject))
  :access (:public)
  (block method
    (let
      ((l (dex-check-cast "Ljava/util/List;" (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
      (when
        (dex-if-nez l)
        (dex-invoke-interface out-val "Ljava/util/List;" "addAll" "(Ljava/util/Collection;)Z" l)))))
(defjava "Landroid/os/Parcel;" "readArrayList" "(Ljava/lang/ClassLoader;)Ljava/util/ArrayList;" :ret :jobject
  :args ((loader :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/util/ArrayList;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readParcelableArray" "(Ljava/lang/ClassLoader;)[Landroid/os/Parcelable;" :ret
  :jarray :args
  ((loader :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "[Landroid/os/Parcelable;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readFileDescriptor" "()Landroid/os/ParcelFileDescriptor;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/ParcelFileDescriptor;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readRawFileDescriptor" "()Ljava/io/FileDescriptor;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/io/FileDescriptor;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "writeBooleanArray" "([Z)V" :ret :void :args
  ((a :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-eqz a)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" (dex-array-length a))
    (let
      ((%array-3 a) (%i-4 0) (v 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq v (dex-aget-boolean %array-3 %i-4))
          (block continue-2
            (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" (if (dex-if-nez v) 1 0)))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/os/Parcel;" "writeCharArray" "([C)V" :ret :void :args
  ((a :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-eqz a)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" (dex-array-length a))
    (let
      ((%array-3 a) (%i-4 0) (v 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq v (dex-aget-char %array-3 %i-4))
          (block continue-2 (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" v))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/os/Parcel;" "writeDoubleArray" "([D)V" :ret :void :args
  ((a :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-eqz a)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" (dex-array-length a))
    (let
      ((%array-3 a) (%i-4 0) (v 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq v (dex-aget-wide %array-3 %i-4))
          (block continue-2 (dex-invoke-virtual this "Landroid/os/Parcel;" "writeDouble" "(D)V" v))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/os/Parcel;" "writeBinderArray" "([Landroid/os/IBinder;)V" :ret :void :args
  ((a :jarray))
  :access (:public)
  (block method
    (when
      (dex-if-eqz a)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" (dex-array-length a))
    (let
      ((%array-3 a) (%i-4 0) (v 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq v (dex-aget-object %array-3 %i-4))
          (block continue-2
            (dex-invoke-virtual this "Landroid/os/Parcel;" "writeStrongBinder" "(Landroid/os/IBinder;)V" v))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/os/Parcel;" "writeBinderList" "(Ljava/util/List;)V" :ret :void :args
  ((l :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz l)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-invoke-interface l "Ljava/util/List;" "size" "()I"))
    (let
      ((%iterator-3 (dex-invoke-interface l "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;")) (v 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq v (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual this "Landroid/os/Parcel;" "writeStrongBinder" "(Landroid/os/IBinder;)V" v)))))))
(defjava "Landroid/os/Parcel;" "writeSparseBooleanArray" "(Landroid/util/SparseBooleanArray;)V" :ret :void
  :args ((a :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz a)
      (progn (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V" -1) (return-from method)))
    (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-invoke-virtual a "Landroid/util/SparseBooleanArray;" "size" "()I"))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i (dex-invoke-virtual a "Landroid/util/SparseBooleanArray;" "size" "()I"))
            (return-from break-1))
          (block continue-2
            (progn
              (dex-invoke-virtual this "Landroid/os/Parcel;" "writeInt" "(I)V"
                (dex-invoke-virtual a "Landroid/util/SparseBooleanArray;" "keyAt" "(I)I" i))
              (dex-invoke-virtual this "Landroid/os/Parcel;" "writeByte" "(B)V"
                (dex-int-to-byte
                  (if
                    (dex-if-nez (dex-invoke-virtual a "Landroid/util/SparseBooleanArray;" "valueAt" "(I)Z" i))
                    1
                    0)))))
          (setq i (dex-add-int i 1)))))))
(defjava "Landroid/os/Parcel;" "createBooleanArray" "()[Z" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when
        (or
          (dex-if-ltz n)
          (dex-if-gt n (dex-div-int (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I") 4)))
        (return-from method 0))
      (let
        ((a (dex-new-array "[Z" n)))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i n) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 a) (%index-4 i))
                  (dex-aput-boolean %array-3 %index-4
                    (b2i (dex-if-nez (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I"))))))
              (setq i (dex-add-int i 1)))))
        (return-from method a)))))
(defjava "Landroid/os/Parcel;" "createCharArray" "()[C" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when
        (or
          (dex-if-ltz n)
          (dex-if-gt n (dex-div-int (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I") 4)))
        (return-from method 0))
      (let
        ((a (dex-new-array "[C" n)))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i n) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 a) (%index-4 i))
                  (dex-aput-char %array-3 %index-4
                    (dex-int-to-char (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))))
              (setq i (dex-add-int i 1)))))
        (return-from method a)))))
(defjava "Landroid/os/Parcel;" "createDoubleArray" "()[D" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when
        (or
          (dex-if-ltz n)
          (dex-if-gt n (dex-div-int (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I") 8)))
        (return-from method 0))
      (let
        ((a (dex-new-array "[D" n)))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i n) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 a) (%index-4 i))
                  (dex-aput-wide %array-3 %index-4
                    (dex-invoke-virtual this "Landroid/os/Parcel;" "readDouble" "()D"))))
              (setq i (dex-add-int i 1)))))
        (return-from method a)))))
(defjava "Landroid/os/Parcel;" "createBinderArray" "()[Landroid/os/IBinder;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when
        (or
          (dex-if-ltz n)
          (dex-if-gt n (dex-div-int (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I") 4)))
        (return-from method 0))
      (let
        ((a (dex-new-array "[Landroid/os/IBinder;" n)))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i n) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 a) (%index-4 i))
                  (dex-aput-object %array-3 %index-4
                    (dex-invoke-virtual this "Landroid/os/Parcel;" "readStrongBinder" "()Landroid/os/IBinder;"))))
              (setq i (dex-add-int i 1)))))
        (return-from method a)))))
(defjava "Landroid/os/Parcel;" "createBinderArrayList" "()Ljava/util/ArrayList;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when
        (or
          (dex-if-ltz n)
          (dex-if-gt n (dex-div-int (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I") 4)))
        (return-from method 0))
      (let
        ((l (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(I)V" n) %new-1)))
        (let*
          ((i 0))
          (block break-2
            (loop
              (unless (dex-if-lt i n) (return-from break-2))
              (block continue-3
                (dex-invoke-virtual l "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
                  (dex-invoke-virtual this "Landroid/os/Parcel;" "readStrongBinder" "()Landroid/os/IBinder;")))
              (setq i (dex-add-int i 1)))))
        (return-from method l)))))
(defjava "Landroid/os/Parcel;" "readSparseBooleanArray" "()Landroid/util/SparseBooleanArray;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (let
      ((n (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
      (when
        (or
          (dex-if-ltz n)
          (dex-if-gt n (dex-div-int (dex-invoke-virtual this "Landroid/os/Parcel;" "dataAvail" "()I") 8)))
        (return-from method 0))
      (let
        ((a (let ((%new-1 (dex-new-instance "Landroid/util/SparseBooleanArray;"))) (dex-invoke-direct %new-1 "Landroid/util/SparseBooleanArray;" "<init>" "(I)V" n) %new-1)))
        (let*
          ((i 0))
          (block break-2
            (loop
              (unless (dex-if-lt i n) (return-from break-2))
              (block continue-3
                (let
                  ((key (dex-invoke-virtual this "Landroid/os/Parcel;" "readInt" "()I")))
                  (dex-invoke-virtual a "Landroid/util/SparseBooleanArray;" "append" "(IZ)V" key
                    (b2i (dex-if-eq (dex-invoke-virtual this "Landroid/os/Parcel;" "readByte" "()B") 1)))))
              (setq i (dex-add-int i 1)))))
        (return-from method a)))))
(defjava "Landroid/os/Parcel;" "readLongArray" "([J)V" :ret :void :args
  ((dest :jarray))
  :access (:public)
  (block method
    (let
      ((a (dex-invoke-virtual this "Landroid/os/Parcel;" "createLongArray" "()[J")))
      (when
        (or (dex-if-eqz a) (dex-if-ne (dex-array-length a) (dex-array-length dest)))
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/RuntimeException;")))
            (dex-invoke-direct %new-1 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "bad array lengths"))
            %new-1)))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V" a 0 dest
        0
        (dex-array-length a)))))
(defjava "Landroid/os/Parcel;" "readIntArray" "([I)V" :ret :void :args
  ((dest :jarray))
  :access (:public)
  (block method
    (let
      ((a (dex-invoke-virtual this "Landroid/os/Parcel;" "createIntArray" "()[I")))
      (when
        (or (dex-if-eqz a) (dex-if-ne (dex-array-length a) (dex-array-length dest)))
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/RuntimeException;")))
            (dex-invoke-direct %new-1 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "bad array lengths"))
            %new-1)))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V" a 0 dest
        0
        (dex-array-length a)))))
(defjava "Landroid/os/Parcel;" "readArray" "(Ljava/lang/ClassLoader;)[Ljava/lang/Object;" :ret :jarray :args
  ((loader :jobject))
  :access (:public)
  (let
    ((a 0) (l 0))
    (block method
      (let
        ((o (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))
        (return-from method
          (if
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "[Ljava/lang/Object;"))
                (progn (setq a (dex-check-cast "[Ljava/lang/Object;" %object-1)) t)))
            (dex-check-cast "[Ljava/lang/Object;"
              (dex-invoke-virtual a "[Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))
            (if
              (let
                ((%object-2 o))
                (and
                  (dex-if-nez (dex-instance-of %object-2 "Ljava/util/List;"))
                  (progn (setq l (dex-check-cast "Ljava/util/List;" %object-2)) t)))
              (dex-invoke-interface l "Ljava/util/List;" "toArray" "()[Ljava/lang/Object;")
              0)))))))
(defjava "Landroid/os/Parcel;" "readArray" "(Ljava/lang/ClassLoader;Ljava/lang/Class;)[Ljava/lang/Object;" :ret
  :jarray :args
  ((loader :jobject) (clazz :jclass))
  :access (:public)
  (block method
    (let
      ((a (dex-invoke-virtual this "Landroid/os/Parcel;" "readArray" "(Ljava/lang/ClassLoader;)[Ljava/lang/Object;" loader)))
      (when (dex-if-eqz a) (return-from method 0))
      (let
        ((out (dex-check-cast "[Ljava/lang/Object;" (dex-invoke-static "Ljava/lang/reflect/Array;" "newInstance" "(Ljava/lang/Class;I)Ljava/lang/Object;" clazz (dex-array-length a)))))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i (dex-array-length a)) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 out) (%index-4 i))
                  (dex-aput-object %array-3 %index-4
                    (dex-invoke-virtual clazz "Ljava/lang/Class;" "cast"
                      "(Ljava/lang/Object;)Ljava/lang/Object;"
                      (dex-aget-object a i)))))
              (setq i (dex-add-int i 1)))))
        (return-from method out)))))
(defjava "Landroid/os/Parcel;" "readArrayList"
  "(Ljava/lang/ClassLoader;Ljava/lang/Class;)Ljava/util/ArrayList;"
  :ret :jobject
  :args ((loader :jobject) (clazz :jclass))
  :access (:public)
  (block method
    (let
      ((l (dex-check-cast "Ljava/util/List;" (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
      (return-from method
        (if
          (dex-if-nez l)
          (let
            ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
            (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" l)
            %new-1)
          0)))))
(defjava "Landroid/os/Parcel;" "readHashMap" "(Ljava/lang/ClassLoader;)Ljava/util/HashMap;" :ret :jobject :args
  ((loader :jobject))
  :access (:public)
  (block method
    (let
      ((m (dex-check-cast "Ljava/util/Map;" (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
      (return-from method
        (if
          (dex-if-nez m)
          (let
            ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
            (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "(Ljava/util/Map;)V" m)
            %new-1)
          0)))))
(defjava "Landroid/os/Parcel;" "readHashMap"
  "(Ljava/lang/ClassLoader;Ljava/lang/Class;Ljava/lang/Class;)Ljava/util/HashMap;"
  :ret :jobject
  :args ((loader :jobject) (clazz-key :jclass) (clazz-value :jclass))
  :access (:public)
  (block method
    (let
      ((m (dex-check-cast "Ljava/util/Map;" (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
      (return-from method
        (if
          (dex-if-nez m)
          (let
            ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
            (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "(Ljava/util/Map;)V" m)
            %new-1)
          0)))))
(defjava "Landroid/os/Parcel;" "readList" "(Ljava/util/List;Ljava/lang/ClassLoader;Ljava/lang/Class;)V" :ret
  :void :args
  ((out-val :jobject) (loader :jobject) (clazz :jclass))
  :access (:public)
  (block method
    (let
      ((l (dex-check-cast "Ljava/util/List;" (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
      (when
        (dex-if-nez l)
        (dex-invoke-interface out-val "Ljava/util/List;" "addAll" "(Ljava/util/Collection;)Z" l)))))
(defjava "Landroid/os/Parcel;" "readMap"
  "(Ljava/util/Map;Ljava/lang/ClassLoader;Ljava/lang/Class;Ljava/lang/Class;)V"
  :ret :void
  :args ((out-val :jobject) (loader :jobject) (clazz-key :jclass) (clazz-value :jclass))
  :access (:public)
  (block method
    (let
      ((m (dex-check-cast "Ljava/util/Map;" (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
      (when (dex-if-nez m) (dex-invoke-interface out-val "Ljava/util/Map;" "putAll" "(Ljava/util/Map;)V" m)))))
(defjava "Landroid/os/Parcel;" "readParcelableArray"
  "(Ljava/lang/ClassLoader;Ljava/lang/Class;)[Ljava/lang/Object;"
  :ret :jarray
  :args ((loader :jobject) (clazz :jclass))
  :access (:public)
  (block method
    (let
      ((a (dex-check-cast "[Ljava/lang/Object;" (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
      (when (dex-if-eqz a) (return-from method 0))
      (let
        ((out (dex-check-cast "[Ljava/lang/Object;" (dex-invoke-static "Ljava/lang/reflect/Array;" "newInstance" "(Ljava/lang/Class;I)Ljava/lang/Object;" clazz (dex-array-length a)))))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i (dex-array-length a)) (return-from break-1))
              (block continue-2
                (let*
                  ((%array-3 out) (%index-4 i))
                  (dex-aput-object %array-3 %index-4
                    (dex-invoke-virtual clazz "Ljava/lang/Class;" "cast"
                      "(Ljava/lang/Object;)Ljava/lang/Object;"
                      (dex-aget-object a i)))))
              (setq i (dex-add-int i 1)))))
        (return-from method out)))))
(defjava "Landroid/os/Parcel;" "createTypedArray" "(Landroid/os/Parcelable$Creator;)[Ljava/lang/Object;" :ret
  :jarray :args
  ((c :jobject))
  :access (:public)
  (block method
    (let
      ((a (dex-check-cast "[Ljava/lang/Object;" (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
      (when (dex-if-eqz a) (return-from method 0))
      (let
        ((out (dex-invoke-interface c "Landroid/os/Parcelable$Creator;" "newArray" "(I)[Ljava/lang/Object;" (dex-array-length a))))
        (let*
          ((i 0))
          (block break-1
            (loop
              (unless (dex-if-lt i (dex-array-length a)) (return-from break-1))
              (block continue-2
                (let* ((%array-3 out) (%index-4 i)) (dex-aput-object %array-3 %index-4 (dex-aget-object a i))))
              (setq i (dex-add-int i 1)))))
        (return-from method out)))))
(defjava "Landroid/os/Parcel;" "readTypedArray" "([Ljava/lang/Object;Landroid/os/Parcelable$Creator;)V" :ret
  :void :args
  ((val :jarray) (c :jobject))
  :access (:public)
  (block method
    (let
      ((a (dex-invoke-virtual this "Landroid/os/Parcel;" "createTypedArray" "(Landroid/os/Parcelable$Creator;)[Ljava/lang/Object;" c)))
      (when
        (or (dex-if-eqz a) (dex-if-ne (dex-array-length a) (dex-array-length val)))
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/RuntimeException;")))
            (dex-invoke-direct %new-1 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "bad array lengths"))
            %new-1)))
      (dex-invoke-static "Ljava/lang/System;" "arraycopy" "(Ljava/lang/Object;ILjava/lang/Object;II)V" a 0 val
        0
        (dex-array-length a)))))
(defjava "Landroid/os/Parcel;" "readTypedList" "(Ljava/util/List;Landroid/os/Parcelable$Creator;)V" :ret :void
  :args ((list :jobject) (c :jobject))
  :access (:public)
  (block method
    (let
      ((l (dex-check-cast "Ljava/util/List;" (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;"))))
      (dex-invoke-interface list "Ljava/util/List;" "clear" "()V")
      (when
        (dex-if-nez l)
        (dex-invoke-interface list "Ljava/util/List;" "addAll" "(Ljava/util/Collection;)Z" l)))))
(defjava "Landroid/os/Parcel;" "readParcelableList" "(Ljava/util/List;Ljava/lang/ClassLoader;)Ljava/util/List;"
  :ret :jobject
  :args ((list :jobject) (cl :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/os/Parcel;" "readTypedList"
      "(Ljava/util/List;Landroid/os/Parcelable$Creator;)V"
      list
      0)
    (return-from method list)))
(defjava "Landroid/os/Parcel;" "readParcelableList"
  "(Ljava/util/List;Ljava/lang/ClassLoader;Ljava/lang/Class;)Ljava/util/List;"
  :ret :jobject
  :args ((list :jobject) (cl :jobject) (clazz :jclass))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/os/Parcel;" "readTypedList"
      "(Ljava/util/List;Landroid/os/Parcelable$Creator;)V"
      list
      0)
    (return-from method list)))
(defjava "Landroid/os/Parcel;" "readSerializable"
  "(Ljava/lang/ClassLoader;Ljava/lang/Class;)Ljava/lang/Object;"
  :ret :jobject
  :args ((loader :jobject) (clazz :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual clazz "Ljava/lang/Class;" "cast" "(Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readSparseArray" "(Ljava/lang/ClassLoader;)Landroid/util/SparseArray;" :ret
  :jobject :args
  ((loader :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/util/SparseArray;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readSparseArray"
  "(Ljava/lang/ClassLoader;Ljava/lang/Class;)Landroid/util/SparseArray;"
  :ret :jobject
  :args ((loader :jobject) (clazz :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/util/SparseArray;"
        (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readParcelableCreator"
  "(Ljava/lang/ClassLoader;)Landroid/os/Parcelable$Creator;"
  :ret :jobject
  :args ((loader :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/Parcel;" "readParcelableCreator"
        "(Ljava/lang/ClassLoader;Ljava/lang/Class;)Landroid/os/Parcelable$Creator;"
        loader
        (dex-const-class "Ljava/lang/Object;")))))
(defjava "Landroid/os/Parcel;" "readParcelableCreator"
  "(Ljava/lang/ClassLoader;Ljava/lang/Class;)Landroid/os/Parcelable$Creator;"
  :ret :jobject
  :args ((loader :jobject) (clazz :jclass))
  :access (:public)
  (block method
    (let
      ((o (dex-invoke-direct this "Landroid/os/Parcel;" "readObject" "()Ljava/lang/Object;")))
      (when (dex-if-eqz o) (return-from method 0))
      (let
        ((value (dex-invoke-virtual clazz "Ljava/lang/Class;" "cast" "(Ljava/lang/Object;)Ljava/lang/Object;" o)))
        (let
          ((real (dex-invoke-static "Landroid/os/Parcel;" "creator" "(Ljava/lang/Class;)Landroid/os/Parcelable$Creator;" (dex-invoke-virtual o "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;"))))
          (return-from method
            (let
              ((%new-1 (dex-new-instance "Landroid/os/Parcel$1;")))
              (dex-invoke-direct %new-1 "Landroid/os/Parcel$1;" "<init>"
                "(Landroid/os/Parcel;Ljava/lang/Object;Landroid/os/Parcelable$Creator;Ljava/lang/Object;)V"
                this
                value
                real
                o)
              %new-1)))))))
(defjava "Landroid/os/Parcel;" "creator" "(Ljava/lang/Class;)Landroid/os/Parcelable$Creator;" :ret :jobject
  :args ((c :jclass))
  :access (:public :static)
  (block method
    (dex-try
      (let
        ((f (dex-invoke-virtual c "Ljava/lang/Class;" "getField" "(Ljava/lang/String;)Ljava/lang/reflect/Field;" (dex-const-string "CREATOR"))))
        (when
          (not
            (dex-if-nez
              (dex-invoke-static "Ljava/lang/reflect/Modifier;" "isStatic" "(I)Z"
                (dex-invoke-virtual f "Ljava/lang/reflect/Field;" "getModifiers" "()I"))))
          (return-from method 0))
        (return-from method
          (dex-check-cast "Landroid/os/Parcelable$Creator;"
            (dex-invoke-virtual f "Ljava/lang/reflect/Field;" "get" "(Ljava/lang/Object;)Ljava/lang/Object;" 0))))
      (:catch ("Ljava/lang/ReflectiveOperationException;") e (return-from method 0)))))
(defjava "Landroid/os/Parcel;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "Parcel{"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/os/Parcel;" "size" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " bytes, "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/os/Parcel;" "objects" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "size"
            "()I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " objects}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/os/Parcel$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/Parcel.java")
(defjava-field "Landroid/os/Parcel$1;" "this$0" "Landroid/os/Parcel;" :type :jobject :access
  (:final :synthetic))
(defjava-field "Landroid/os/Parcel$1;" "val$value" "Ljava/lang/Object;" :type :jobject :access
  (:final :synthetic))
(defjava-field "Landroid/os/Parcel$1;" "val$real" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:final :synthetic))
(defjava-field "Landroid/os/Parcel$1;" "val$o" "Ljava/lang/Object;" :type :jobject :access
  (:final :synthetic))
(defjava "Landroid/os/Parcel$1;" "<init>"
  "(Landroid/os/Parcel;Ljava/lang/Object;Landroid/os/Parcelable$Creator;Ljava/lang/Object;)V"
  :ret :void
  :args ((%outer :jobject) (value :jobject) (real :jobject) (o :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/os/Parcel$1;" "this$0" "Landroid/os/Parcel;" %outer)
    (dex-iput-object this "Landroid/os/Parcel$1;" "val$value" "Ljava/lang/Object;" value)
    (dex-iput-object this "Landroid/os/Parcel$1;" "val$real" "Landroid/os/Parcelable$Creator;" real)
    (dex-iput-object this "Landroid/os/Parcel$1;" "val$o" "Ljava/lang/Object;" o)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Parcel$1;" "createFromParcel" "(Landroid/os/Parcel;)Ljava/lang/Object;" :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/os/Parcel$1;" "val$value" "Ljava/lang/Object;"))))
(defjava "Landroid/os/Parcel$1;" "newArray" "(I)[Ljava/lang/Object;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/os/Parcel$1;" "val$real" "Landroid/os/Parcelable$Creator;"))
        (dex-invoke-interface
          (dex-iget-object this "Landroid/os/Parcel$1;" "val$real" "Landroid/os/Parcelable$Creator;")
          "Landroid/os/Parcelable$Creator;"
          "newArray"
          "(I)[Ljava/lang/Object;"
          size)
        (dex-check-cast "[Ljava/lang/Object;"
          (dex-invoke-static "Ljava/lang/reflect/Array;" "newInstance" "(Ljava/lang/Class;I)Ljava/lang/Object;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/os/Parcel$1;" "val$o" "Ljava/lang/Object;")
              "Ljava/lang/Object;"
              "getClass"
              "()Ljava/lang/Class;")
            size))))))
(defjava-class "Landroid/os/ParcelFileDescriptor;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;" "Ljava/io/Closeable;")
  :access (:public)
  :source "android/os/ParcelFileDescriptor.java")
(defjava-field "Landroid/os/ParcelFileDescriptor;" "MODE_READ_ONLY" "I" :type :jint :access
  (:public :static :final)
  :value 268435456)
(defjava-field "Landroid/os/ParcelFileDescriptor;" "MODE_WRITE_ONLY" "I" :type :jint :access
  (:public :static :final)
  :value 536870912)
(defjava-field "Landroid/os/ParcelFileDescriptor;" "MODE_READ_WRITE" "I" :type :jint :access
  (:public :static :final)
  :value 805306368)
(defjava-field "Landroid/os/ParcelFileDescriptor;" "MODE_CREATE" "I" :type :jint :access
  (:public :static :final)
  :value 134217728)
(defjava-field "Landroid/os/ParcelFileDescriptor;" "MODE_TRUNCATE" "I" :type :jint :access
  (:public :static :final)
  :value 67108864)
(defjava-field "Landroid/os/ParcelFileDescriptor;" "MODE_APPEND" "I" :type :jint :access
  (:public :static :final)
  :value 33554432)
(defjava-field "Landroid/os/ParcelFileDescriptor;" "file" "Ljava/io/RandomAccessFile;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/os/ParcelFileDescriptor;" "descriptor" "Ljava/io/FileDescriptor;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/os/ParcelFileDescriptor;" "closed" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/os/ParcelFileDescriptor;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/os/ParcelFileDescriptor;" "<init>" "(Ljava/io/RandomAccessFile;)V" :ret :void :args
  ((file :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/ParcelFileDescriptor;" "file" "Ljava/io/RandomAccessFile;" file)
    (let
      ((d 0))
      (dex-try
        (setq d (dex-invoke-virtual file "Ljava/io/RandomAccessFile;" "getFD" "()Ljava/io/FileDescriptor;"))
        (:catch
          ("Ljava/io/IOException;")
          e
          (dex-throw
            (let
              ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
              (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/Throwable;)V"
                e)
              %new-1))))
      (dex-iput-object this "Landroid/os/ParcelFileDescriptor;" "descriptor" "Ljava/io/FileDescriptor;" d))))
(defjava "Landroid/os/ParcelFileDescriptor;" "<init>" "(Ljava/io/FileDescriptor;)V" :ret :void :args
  ((descriptor :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/ParcelFileDescriptor;" "file" "Ljava/io/RandomAccessFile;" 0)
    (dex-iput-object this "Landroid/os/ParcelFileDescriptor;" "descriptor" "Ljava/io/FileDescriptor;"
      descriptor)))
(defjava "Landroid/os/ParcelFileDescriptor;" "open" "(Ljava/io/File;I)Landroid/os/ParcelFileDescriptor;" :ret
  :jobject :args
  ((f :jobject) (mode :jint))
  :access (:public :static)
  (block method
    (let
      ((write (b2i (dex-if-nez (dex-and-int mode (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_WRITE_ONLY" "I"))))))
      (when
        (and
          (not (dex-if-nez write))
          (not (dex-if-nez (dex-invoke-virtual f "Ljava/io/File;" "exists" "()Z"))))
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/io/FileNotFoundException;")))
            (dex-invoke-direct %new-1 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V"
              (dex-invoke-virtual f "Ljava/io/File;" "getPath" "()Ljava/lang/String;"))
            %new-1)))
      (when
        (and
          (dex-if-eqz (dex-and-int mode (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_CREATE" "I")))
          (not (dex-if-nez (dex-invoke-virtual f "Ljava/io/File;" "exists" "()Z"))))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/io/FileNotFoundException;")))
            (dex-invoke-direct %new-2 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V"
              (dex-invoke-virtual f "Ljava/io/File;" "getPath" "()Ljava/lang/String;"))
            %new-2)))
      (let
        ((r (let ((%new-3 (dex-new-instance "Ljava/io/RandomAccessFile;"))) (dex-invoke-direct %new-3 "Ljava/io/RandomAccessFile;" "<init>" "(Ljava/io/File;Ljava/lang/String;)V" f (if (dex-if-nez write) (dex-const-string "rw") (dex-const-string "r"))) %new-3)))
        (dex-try
          (progn
            (when
              (dex-if-nez
                (dex-and-int mode (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_TRUNCATE" "I")))
              (dex-invoke-virtual r "Ljava/io/RandomAccessFile;" "setLength" "(J)V" (dex-int-to-long 0)))
            (when
              (dex-if-nez (dex-and-int mode (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_APPEND" "I")))
              (dex-invoke-virtual r "Ljava/io/RandomAccessFile;" "seek" "(J)V"
                (dex-invoke-virtual r "Ljava/io/RandomAccessFile;" "length" "()J"))))
          (:catch
            ("Ljava/io/IOException;")
            e
            (dex-throw
              (let
                ((%new-4 (dex-new-instance "Ljava/io/FileNotFoundException;")))
                (dex-invoke-direct %new-4 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V"
                  (dex-invoke-virtual e "Ljava/io/IOException;" "getMessage" "()Ljava/lang/String;"))
                %new-4))))
        (return-from method
          (let
            ((%new-5 (dex-new-instance "Landroid/os/ParcelFileDescriptor;")))
            (dex-invoke-direct %new-5 "Landroid/os/ParcelFileDescriptor;" "<init>"
              "(Ljava/io/RandomAccessFile;)V"
              r)
            %new-5))))))
(defjava "Landroid/os/ParcelFileDescriptor;" "parseMode" "(Ljava/lang/String;)I" :ret :jint :args
  ((mode :jstring))
  :access (:public :static)
  (block method
    (block break-1
      (let
        ((%switch-2 mode))
        (tagbody
          (dex-string-switch %switch-2
            (("r") case-3)
            (("w") case-4)
            (("wt") case-5)
            (("wa") case-6)
            (("rw") case-7)
            (("rwt") case-8)
            (:default case-9))
          case-3
          (return-from method (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_READ_ONLY" "I"))
          case-4
          case-5
          (return-from method
            (dex-or-int
              (dex-or-int
                (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_WRITE_ONLY" "I")
                (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_CREATE" "I"))
              (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_TRUNCATE" "I")))
          case-6
          (return-from method
            (dex-or-int
              (dex-or-int
                (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_WRITE_ONLY" "I")
                (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_CREATE" "I"))
              (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_APPEND" "I")))
          case-7
          (return-from method
            (dex-or-int
              (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_READ_WRITE" "I")
              (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_CREATE" "I")))
          case-8
          (return-from method
            (dex-or-int
              (dex-or-int
                (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_READ_WRITE" "I")
                (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_CREATE" "I"))
              (dex-sget "Landroid/os/ParcelFileDescriptor;" "MODE_TRUNCATE" "I")))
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
                    (dex-const-string "Bad mode '"))
                  (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    mode)
                  (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "'"))
                  (dex-invoke-virtual %builder-10 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
              %new-11)))))))
(defjava "Landroid/os/ParcelFileDescriptor;" "getFileDescriptor" "()Ljava/io/FileDescriptor;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/os/ParcelFileDescriptor;" "descriptor" "Ljava/io/FileDescriptor;"))))
(defjava "Landroid/os/ParcelFileDescriptor;" "getFd" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/os/ParcelFileDescriptor;" "closed" "Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Already closed"))
          %new-1)))
    (return-from method
      (dex-invoke-static "Lsnx/android/os/Fds;" "of" "(Ljava/io/FileDescriptor;)I"
        (dex-iget-object this "Landroid/os/ParcelFileDescriptor;" "descriptor" "Ljava/io/FileDescriptor;")))))
(defjava "Landroid/os/ParcelFileDescriptor;" "getStatSize" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/os/ParcelFileDescriptor;" "file" "Ljava/io/RandomAccessFile;"))
      (dex-try
        (return-from method
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/os/ParcelFileDescriptor;" "file" "Ljava/io/RandomAccessFile;")
            "Ljava/io/RandomAccessFile;"
            "length"
            "()J"))
        (:catch ("Ljava/io/IOException;") e (return-from method (dex-int-to-long -1)))))
    (return-from method
      (dex-invoke-static "Lsnx/android/os/Fds;" "size" "(I)J"
        (dex-invoke-static "Lsnx/android/os/Fds;" "of" "(Ljava/io/FileDescriptor;)I"
          (dex-iget-object this "Landroid/os/ParcelFileDescriptor;" "descriptor" "Ljava/io/FileDescriptor;"))))))
(defjava "Landroid/os/ParcelFileDescriptor;" "file" "()Ljava/io/RandomAccessFile;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/os/ParcelFileDescriptor;" "file" "Ljava/io/RandomAccessFile;"))))
(defjava "Landroid/os/ParcelFileDescriptor;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/os/ParcelFileDescriptor;" "closed" "Z"))
      (return-from method))
    (dex-iput-boolean this "Landroid/os/ParcelFileDescriptor;" "closed" "Z" 1)
    (if
      (dex-if-nez
        (dex-iget-object this "Landroid/os/ParcelFileDescriptor;" "file" "Ljava/io/RandomAccessFile;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/ParcelFileDescriptor;" "file" "Ljava/io/RandomAccessFile;")
        "Ljava/io/RandomAccessFile;"
        "close"
        "()V")
      (dex-invoke-virtual
        (let
          ((%new-1 (dex-new-instance "Ljava/io/FileInputStream;")))
          (dex-invoke-direct %new-1 "Ljava/io/FileInputStream;" "<init>" "(Ljava/io/FileDescriptor;)V"
            (dex-iget-object this "Landroid/os/ParcelFileDescriptor;" "descriptor" "Ljava/io/FileDescriptor;"))
          %new-1)
        "Ljava/io/FileInputStream;"
        "close"
        "()V"))))
(defjava "Landroid/os/ParcelFileDescriptor;" "detachFd" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/os/ParcelFileDescriptor;" "closed" "Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Already closed"))
          %new-1)))
    (let
      ((fd (dex-invoke-static "Lsnx/android/os/Fds;" "dup" "(I)I" (dex-invoke-virtual this "Landroid/os/ParcelFileDescriptor;" "getFd" "()I"))))
      (when
        (dex-if-ltz fd)
        (dex-throw
          (let
            ((%new-3 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-3 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "snx: cannot duplicate descriptor "))
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  (dex-invoke-virtual this "Landroid/os/ParcelFileDescriptor;" "getFd" "()I"))
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string ": errno "))
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  (dex-neg-int fd))
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-3)))
      (dex-try
        (dex-invoke-virtual this "Landroid/os/ParcelFileDescriptor;" "close" "()V")
        (:catch ("Ljava/io/IOException;") e))
      (return-from method fd))))
(defjava "Landroid/os/ParcelFileDescriptor;" "fromFd" "(I)Landroid/os/ParcelFileDescriptor;" :ret :jobject
  :args ((fd :jint))
  :access (:public :static)
  (block method
    (let
      ((d (dex-invoke-static "Lsnx/android/os/Fds;" "dup" "(I)I" fd)))
      (when
        (dex-if-ltz d)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/io/IOException;")))
            (dex-invoke-direct %new-2 "Ljava/io/IOException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "snx: cannot duplicate descriptor "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  fd)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string ": errno "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  (dex-neg-int d))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (let
          ((%new-3 (dex-new-instance "Landroid/os/ParcelFileDescriptor;")))
          (dex-invoke-direct %new-3 "Landroid/os/ParcelFileDescriptor;" "<init>" "(Ljava/io/FileDescriptor;)V"
            (dex-invoke-static "Lsnx/android/os/Fds;" "wrap" "(I)Ljava/io/FileDescriptor;" d))
          %new-3)))))
(defjava "Landroid/os/ParcelFileDescriptor;" "adoptFd" "(I)Landroid/os/ParcelFileDescriptor;" :ret :jobject
  :args ((fd :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/ParcelFileDescriptor;")))
        (dex-invoke-direct %new-1 "Landroid/os/ParcelFileDescriptor;" "<init>" "(Ljava/io/FileDescriptor;)V"
          (dex-invoke-static "Lsnx/android/os/Fds;" "wrap" "(I)Ljava/io/FileDescriptor;" fd))
        %new-1))))
(defjava "Landroid/os/ParcelFileDescriptor;" "dup"
  "(Ljava/io/FileDescriptor;)Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ((orig :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/ParcelFileDescriptor;" "fromFd" "(I)Landroid/os/ParcelFileDescriptor;"
        (dex-invoke-static "Lsnx/android/os/Fds;" "of" "(Ljava/io/FileDescriptor;)I" orig)))))
(defjava "Landroid/os/ParcelFileDescriptor;" "dup" "()Landroid/os/ParcelFileDescriptor;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/ParcelFileDescriptor;" "fromFd" "(I)Landroid/os/ParcelFileDescriptor;"
        (dex-invoke-virtual this "Landroid/os/ParcelFileDescriptor;" "getFd" "()I")))))
(defjava "Landroid/os/ParcelFileDescriptor;" "fromDatagramSocket"
  "(Ljava/net/DatagramSocket;)Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ((datagram-socket :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/ParcelFileDescriptor;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/os/Parcelable;" "CONTENTS_FILE_DESCRIPTOR" "I"))))
(defjava "Landroid/os/ParcelFileDescriptor;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/os/ParcelFileDescriptor;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/ParcelFileDescriptor;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/ParcelFileDescriptor$1;")))
        (dex-invoke-direct %new-1 "Landroid/os/ParcelFileDescriptor$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/ParcelFileDescriptor$AutoCloseInputStream;" :super "Ljava/io/FileInputStream;"
  :access (:public :static)
  :source "android/os/ParcelFileDescriptor.java"
  :outer "Landroid/os/ParcelFileDescriptor;")
(defjava-field "Landroid/os/ParcelFileDescriptor$AutoCloseInputStream;" "pfd"
  "Landroid/os/ParcelFileDescriptor;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/os/ParcelFileDescriptor$AutoCloseInputStream;" "<init>"
  "(Landroid/os/ParcelFileDescriptor;)V"
  :ret :void
  :args ((pfd :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/io/FileInputStream;" "<init>" "(Ljava/io/FileDescriptor;)V"
      (dex-invoke-virtual pfd "Landroid/os/ParcelFileDescriptor;" "getFileDescriptor"
        "()Ljava/io/FileDescriptor;"))
    (dex-iput-object this "Landroid/os/ParcelFileDescriptor$AutoCloseInputStream;" "pfd"
      "Landroid/os/ParcelFileDescriptor;"
      pfd)))
(defjava "Landroid/os/ParcelFileDescriptor$AutoCloseInputStream;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-try
      (dex-invoke-super this "Ljava/io/FileInputStream;" "close" "()V")
      (:finally
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/ParcelFileDescriptor$AutoCloseInputStream;" "pfd"
            "Landroid/os/ParcelFileDescriptor;")
          "Landroid/os/ParcelFileDescriptor;"
          "close"
          "()V")))))
(defjava-class "Landroid/os/ParcelFileDescriptor$AutoCloseOutputStream;" :super "Ljava/io/FileOutputStream;"
  :access (:public :static)
  :source "android/os/ParcelFileDescriptor.java"
  :outer "Landroid/os/ParcelFileDescriptor;")
(defjava-field "Landroid/os/ParcelFileDescriptor$AutoCloseOutputStream;" "pfd"
  "Landroid/os/ParcelFileDescriptor;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/os/ParcelFileDescriptor$AutoCloseOutputStream;" "<init>"
  "(Landroid/os/ParcelFileDescriptor;)V"
  :ret :void
  :args ((pfd :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/io/FileOutputStream;" "<init>" "(Ljava/io/FileDescriptor;)V"
      (dex-invoke-virtual pfd "Landroid/os/ParcelFileDescriptor;" "getFileDescriptor"
        "()Ljava/io/FileDescriptor;"))
    (dex-iput-object this "Landroid/os/ParcelFileDescriptor$AutoCloseOutputStream;" "pfd"
      "Landroid/os/ParcelFileDescriptor;"
      pfd)))
(defjava "Landroid/os/ParcelFileDescriptor$AutoCloseOutputStream;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-try
      (dex-invoke-super this "Ljava/io/FileOutputStream;" "close" "()V")
      (:finally
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/ParcelFileDescriptor$AutoCloseOutputStream;" "pfd"
            "Landroid/os/ParcelFileDescriptor;")
          "Landroid/os/ParcelFileDescriptor;"
          "close"
          "()V")))))
(defjava-class "Landroid/os/ParcelFileDescriptor$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/ParcelFileDescriptor.java")
(defjava "Landroid/os/ParcelFileDescriptor$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/ParcelFileDescriptor$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/os/ParcelFileDescriptor;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual in "Landroid/os/Parcel;" "readFileDescriptor" "()Landroid/os/ParcelFileDescriptor;"))))
(defjava "Landroid/os/ParcelFileDescriptor$1;" "newArray" "(I)[Landroid/os/ParcelFileDescriptor;" :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/ParcelFileDescriptor;" size))))
(defjava-class "Landroid/os/Parcelable;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/os/Parcelable.java")
(defjava-field "Landroid/os/Parcelable;" "PARCELABLE_WRITE_RETURN_VALUE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/Parcelable;" "CONTENTS_FILE_DESCRIPTOR" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava "Landroid/os/Parcelable;" "describeContents" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/os/Parcelable;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public :abstract))
(defjava-class "Landroid/os/Parcelable$Creator;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/os/Parcelable.java"
  :outer "Landroid/os/Parcelable;")
(defjava "Landroid/os/Parcelable$Creator;" "createFromParcel" "(Landroid/os/Parcel;)Ljava/lang/Object;" :ret
  :jobject :args
  ((source :jobject))
  :access (:public :abstract))
(defjava "Landroid/os/Parcelable$Creator;" "newArray" "(I)[Ljava/lang/Object;" :ret :jarray :args
  ((size :jint))
  :access (:public :abstract))
(defjava-class "Landroid/os/Parcelable$ClassLoaderCreator;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :access (:public :static :abstract :interface)
  :source "android/os/Parcelable.java"
  :outer "Landroid/os/Parcelable;")
(defjava "Landroid/os/Parcelable$ClassLoaderCreator;" "createFromParcel"
  "(Landroid/os/Parcel;Ljava/lang/ClassLoader;)Ljava/lang/Object;"
  :ret :jobject
  :args ((source :jobject) (loader :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/os/PersistableBundle;" :super "Landroid/os/BaseBundle;" :interfaces
  ("Ljava/lang/Cloneable;" "Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/os/PersistableBundle.java")
(defjava-field "Landroid/os/PersistableBundle;" "EMPTY" "Landroid/os/PersistableBundle;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/os/PersistableBundle;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/os/PersistableBundle;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/os/BaseBundle;" "<init>" "()V")))
(defjava "Landroid/os/PersistableBundle;" "<init>" "(I)V" :ret :void :args
  ((capacity :jint))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/os/BaseBundle;" "<init>" "(I)V" capacity)))
(defjava "Landroid/os/PersistableBundle;" "<init>" "(Landroid/os/PersistableBundle;)V" :ret :void :args
  ((b :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/os/BaseBundle;" "<init>" "(Landroid/os/BaseBundle;)V" b)))
(defjava "Landroid/os/PersistableBundle;" "putPersistableBundle"
  "(Ljava/lang/String;Landroid/os/PersistableBundle;)V"
  :ret :void
  :args ((key :jstring) (value :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/os/BaseBundle;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "put"
      "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
      key
      value)))
(defjava "Landroid/os/PersistableBundle;" "getPersistableBundle"
  "(Ljava/lang/String;)Landroid/os/PersistableBundle;"
  :ret :jobject
  :args ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/PersistableBundle;"
        (dex-invoke-virtual this "Landroid/os/PersistableBundle;" "typed"
          "(Ljava/lang/String;Ljava/lang/Class;)Ljava/lang/Object;"
          key
          (dex-const-class "Landroid/os/PersistableBundle;"))))))
(defjava "Landroid/os/PersistableBundle;" "clone" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/PersistableBundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/PersistableBundle;" "<init>" "(Landroid/os/PersistableBundle;)V"
          this)
        %new-1))))
(defjava "Landroid/os/PersistableBundle;" "deepCopy" "()Landroid/os/PersistableBundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/PersistableBundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/PersistableBundle;" "<init>" "(Landroid/os/PersistableBundle;)V"
          this)
        %new-1))))
(defjava "Landroid/os/PersistableBundle;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/PersistableBundle;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/os/PersistableBundle;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/PersistableBundle;" "EMPTY" "Landroid/os/PersistableBundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/PersistableBundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/PersistableBundle;" "<init>" "()V")
        %new-1))
    (dex-sput-object "Landroid/os/PersistableBundle;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-2 (dex-new-instance "Landroid/os/PersistableBundle$1;")))
        (dex-invoke-direct %new-2 "Landroid/os/PersistableBundle$1;" "<init>" "()V")
        %new-2))))
(defjava-class "Landroid/os/PersistableBundle$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/PersistableBundle.java")
(defjava "Landroid/os/PersistableBundle$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/PersistableBundle$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/os/PersistableBundle;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/PersistableBundle;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/os/PersistableBundle$1;" "newArray" "(I)[Landroid/os/PersistableBundle;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/PersistableBundle;" size))))
(defjava-class "Landroid/os/PowerManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/os/PowerManager.java")
(defjava-field "Landroid/os/PowerManager;" "PARTIAL_WAKE_LOCK" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/PowerManager;" "SCREEN_DIM_WAKE_LOCK" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/os/PowerManager;" "SCREEN_BRIGHT_WAKE_LOCK" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/os/PowerManager;" "FULL_WAKE_LOCK" "I" :type :jint :access
  (:public :static :final)
  :value 26)
(defjava-field "Landroid/os/PowerManager;" "ACQUIRE_CAUSES_WAKEUP" "I" :type :jint :access
  (:public :static :final)
  :value 268435456)
(defjava-field "Landroid/os/PowerManager;" "ON_AFTER_RELEASE" "I" :type :jint :access
  (:public :static :final)
  :value 536870912)
(defjava-field "Landroid/os/PowerManager;" "THERMAL_STATUS_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/os/PowerManager;" "ACTION_POWER_SAVE_MODE_CHANGED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.os.action.POWER_SAVE_MODE_CHANGED"))
(defjava-field "Landroid/os/PowerManager;" "ACTION_DEVICE_IDLE_MODE_CHANGED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.os.action.DEVICE_IDLE_MODE_CHANGED"))
(defjava "Landroid/os/PowerManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/PowerManager;" "newWakeLock" "(ILjava/lang/String;)Landroid/os/PowerManager$WakeLock;"
  :ret :jobject
  :args ((level-and-flags :jint) (tag :jstring))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/PowerManager$WakeLock;")))
        (dex-invoke-direct %new-1 "Landroid/os/PowerManager$WakeLock;" "<init>"
          "(Landroid/os/PowerManager;Ljava/lang/String;)V"
          this
          tag)
        %new-1))))
(defjava "Landroid/os/PowerManager;" "isScreenOn" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/PowerManager;" "isInteractive" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/PowerManager;" "isPowerSaveMode" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/PowerManager;" "isDeviceIdleMode" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/PowerManager;" "isLowPowerStandbyEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/PowerManager;" "isIgnoringBatteryOptimizations" "(Ljava/lang/String;)Z" :ret :jboolean
  :args ((package-name :jstring))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/PowerManager;" "isSustainedPerformanceModeSupported" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/PowerManager;" "getCurrentThermalStatus" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/os/PowerManager;" "THERMAL_STATUS_NONE" "I"))))
(defjava "Landroid/os/PowerManager;" "getThermalHeadroom" "(I)F" :ret :jfloat :args
  ((forecast-seconds :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Ljava/lang/Float;" "NaN" "F"))))
(defjava "Landroid/os/PowerManager;" "addThermalStatusListener"
  "(Landroid/os/PowerManager$OnThermalStatusChangedListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/os/PowerManager;" "addThermalStatusListener"
      "(Ljava/util/concurrent/Executor;Landroid/os/PowerManager$OnThermalStatusChangedListener;)V"
      (dex-invoke-custom "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
        (:invoke-virtual "Landroid/os/Handler;" "post" "(Ljava/lang/Runnable;)Z")
        (let
          ((%new-1 (dex-new-instance "Landroid/os/Handler;")))
          (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
            (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
          %new-1))
      listener)))
(defjava "Landroid/os/PowerManager;" "addThermalStatusListener"
  "(Ljava/util/concurrent/Executor;Landroid/os/PowerManager$OnThermalStatusChangedListener;)V"
  :ret :void
  :args ((executor :jobject) (listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/os/PowerManager;" "lambda$addThermalStatusListener$0"
          "(Landroid/os/PowerManager$OnThermalStatusChangedListener;)V")
        listener))))
(defjava "Landroid/os/PowerManager;" "removeThermalStatusListener"
  "(Landroid/os/PowerManager$OnThermalStatusChangedListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/os/PowerManager;" "lambda$addThermalStatusListener$0"
  "(Landroid/os/PowerManager$OnThermalStatusChangedListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface listener "Landroid/os/PowerManager$OnThermalStatusChangedListener;"
      "onThermalStatusChanged"
      "(I)V"
      (dex-sget "Landroid/os/PowerManager;" "THERMAL_STATUS_NONE" "I"))))
(defjava-class "Landroid/os/PowerManager$WakeLock;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/os/PowerManager.java"
  :outer "Landroid/os/PowerManager;")
(defjava-field "Landroid/os/PowerManager$WakeLock;" "this$0" "Landroid/os/PowerManager;" :type :jobject :access
  (:final :synthetic))
(defjava-field "Landroid/os/PowerManager$WakeLock;" "count" "I" :type :jint :access (:private))
(defjava-field "Landroid/os/PowerManager$WakeLock;" "refCounted" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/os/PowerManager$WakeLock;" "tag" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/os/PowerManager$WakeLock;" "<init>" "(Landroid/os/PowerManager;Ljava/lang/String;)V" :ret
  :void :args
  ((%outer :jobject) (tag :jstring))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/os/PowerManager$WakeLock;" "this$0" "Landroid/os/PowerManager;" %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-boolean this "Landroid/os/PowerManager$WakeLock;" "refCounted" "Z" 1)
    (dex-iput-object this "Landroid/os/PowerManager$WakeLock;" "tag" "Ljava/lang/String;" tag)))
(defjava "Landroid/os/PowerManager$WakeLock;" "setReferenceCounted" "(Z)V" :ret :void :args
  ((value :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/os/PowerManager$WakeLock;" "refCounted" "Z" value)))
(defjava "Landroid/os/PowerManager$WakeLock;" "acquire" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-iput this "Landroid/os/PowerManager$WakeLock;" "count" "I"
          (if
            (dex-if-nez (dex-iget-boolean this "Landroid/os/PowerManager$WakeLock;" "refCounted" "Z"))
            (dex-add-int (dex-iget this "Landroid/os/PowerManager$WakeLock;" "count" "I") 1)
            1))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/PowerManager$WakeLock;" "acquire" "(J)V" :ret :void :args
  ((timeout :jlong))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/os/PowerManager$WakeLock;" "acquire" "()V")))
(defjava "Landroid/os/PowerManager$WakeLock;" "release" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/os/PowerManager$WakeLock;" "release" "(I)V" 0)))
(defjava "Landroid/os/PowerManager$WakeLock;" "release" "(I)V" :ret :void :args
  ((flags :jint))
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (when
          (dex-if-gtz (dex-iget this "Landroid/os/PowerManager$WakeLock;" "count" "I"))
          (dex-iput this "Landroid/os/PowerManager$WakeLock;" "count" "I"
            (if
              (dex-if-nez (dex-iget-boolean this "Landroid/os/PowerManager$WakeLock;" "refCounted" "Z"))
              (dex-sub-int (dex-iget this "Landroid/os/PowerManager$WakeLock;" "count" "I") 1)
              0)))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/PowerManager$WakeLock;" "isHeld" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 this))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (b2i (dex-if-gtz (dex-iget this "Landroid/os/PowerManager$WakeLock;" "count" "I"))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/PowerManager$WakeLock;" "setWorkSource" "(Landroid/os/WorkSource;)V" :ret :void :args
  ((ws :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/os/PowerManager$WakeLock;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "WakeLock{"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/os/PowerManager$WakeLock;" "tag" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " held="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Z)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual this "Landroid/os/PowerManager$WakeLock;" "isHeld" "()Z"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/os/PowerManager$OnThermalStatusChangedListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/os/PowerManager.java"
  :outer "Landroid/os/PowerManager;")
(defjava "Landroid/os/PowerManager$OnThermalStatusChangedListener;" "onThermalStatusChanged" "(I)V" :ret :void
  :args ((status :jint))
  :access (:public :abstract))
(defjava-class "Landroid/os/Process;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/Process.java")
(defjava-field "Landroid/os/Process;" "FIRST_APPLICATION_UID" "I" :type :jint :access
  (:public :static :final)
  :value 10000)
(defjava-field "Landroid/os/Process;" "SYSTEM_UID" "I" :type :jint :access
  (:public :static :final)
  :value 1000)
(defjava-field "Landroid/os/Process;" "ROOT_UID" "I" :type :jint :access (:public :static :final) :value 0)
(defjava-field "Landroid/os/Process;" "SHELL_UID" "I" :type :jint :access
  (:public :static :final)
  :value 2000)
(defjava-field "Landroid/os/Process;" "PHONE_UID" "I" :type :jint :access
  (:public :static :final)
  :value 1001)
(defjava-field "Landroid/os/Process;" "BLUETOOTH_UID" "I" :type :jint :access
  (:public :static :final)
  :value 1002)
(defjava-field "Landroid/os/Process;" "INVALID_UID" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/os/Process;" "SIGNAL_QUIT" "I" :type :jint :access (:public :static :final) :value 3)
(defjava-field "Landroid/os/Process;" "SIGNAL_KILL" "I" :type :jint :access (:public :static :final) :value 9)
(defjava-field "Landroid/os/Process;" "SIGNAL_USR1" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/os/Process;" "THREAD_PRIORITY_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/os/Process;" "THREAD_PRIORITY_LOWEST" "I" :type :jint :access
  (:public :static :final)
  :value 19)
(defjava-field "Landroid/os/Process;" "THREAD_PRIORITY_BACKGROUND" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/os/Process;" "THREAD_PRIORITY_FOREGROUND" "I" :type :jint :access
  (:public :static :final)
  :value -2)
(defjava-field "Landroid/os/Process;" "THREAD_PRIORITY_DISPLAY" "I" :type :jint :access
  (:public :static :final)
  :value -4)
(defjava-field "Landroid/os/Process;" "THREAD_PRIORITY_URGENT_DISPLAY" "I" :type :jint :access
  (:public :static :final)
  :value -8)
(defjava-field "Landroid/os/Process;" "THREAD_PRIORITY_VIDEO" "I" :type :jint :access
  (:public :static :final)
  :value -10)
(defjava-field "Landroid/os/Process;" "THREAD_PRIORITY_AUDIO" "I" :type :jint :access
  (:public :static :final)
  :value -16)
(defjava-field "Landroid/os/Process;" "THREAD_PRIORITY_URGENT_AUDIO" "I" :type :jint :access
  (:public :static :final)
  :value -19)
(defjava-field "Landroid/os/Process;" "THREAD_PRIORITY_MORE_FAVORABLE" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/os/Process;" "THREAD_PRIORITY_LESS_FAVORABLE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/Process;" "APP_UID" "I" :type :jint :access (:public :static :final) :value 10123)
(defjava "Landroid/os/Process;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Process;" "myPid" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-interface
          (dex-invoke-static "Ljava/lang/ProcessHandle;" "current" "()Ljava/lang/ProcessHandle;")
          "Ljava/lang/ProcessHandle;"
          "pid"
          "()J")))))
(defjava "Landroid/os/Process;" "myTid" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-virtual
          (dex-invoke-static "Ljava/lang/Thread;" "currentThread" "()Ljava/lang/Thread;")
          "Ljava/lang/Thread;"
          "threadId"
          "()J")))))
(defjava "Landroid/os/Process;" "myUid" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-sget "Landroid/os/Process;" "APP_UID" "I"))))
(defjava "Landroid/os/Process;" "myUserHandle" "()Landroid/os/UserHandle;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method (dex-invoke-static "Landroid/os/UserHandle;" "of" "(I)Landroid/os/UserHandle;" 0))))
(defjava "Landroid/os/Process;" "isApplicationUid" "(I)Z" :ret :jboolean :args
  ((uid :jint))
  :access (:public :static)
  (block method
    (return-from method
      (b2i (dex-if-ge (dex-rem-int uid 100000) (dex-sget "Landroid/os/Process;" "FIRST_APPLICATION_UID" "I"))))))
(defjava "Landroid/os/Process;" "isIsolated" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/Process;" "isSdkSandbox" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/Process;" "is64Bit" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 1)))
(defjava "Landroid/os/Process;" "getStartElapsedRealtime" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/os/Process;" "getStartUptimeMillis" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/os/Process;" "getStartRequestedElapsedRealtime" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/os/Process;" "getStartRequestedUptimeMillis" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/os/Process;" "myProcessName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :static)
  (block method
    (return-from method (dex-invoke-static "Lsnx/android/Main;" "processName" "()Ljava/lang/String;"))))
(defjava "Landroid/os/Process;" "setThreadPriority" "(II)V" :ret :void :args
  ((tid :jint) (priority :jint))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Process;" "setThreadPriority" "(I)V" :ret :void :args
  ((priority :jint))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Process;" "getThreadPriority" "(I)I" :ret :jint :args
  ((tid :jint))
  :access (:public :static)
  (block method (return-from method (dex-sget "Landroid/os/Process;" "THREAD_PRIORITY_DEFAULT" "I"))))
(defjava "Landroid/os/Process;" "killProcess" "(I)V" :ret :void :args
  ((pid :jint))
  :access (:public :static)
  (block method
    (when
      (dex-if-eq pid (dex-invoke-static "Landroid/os/Process;" "myPid" "()I"))
      (dex-invoke-static "Ljava/lang/System;" "exit" "(I)V" 0))))
(defjava "Landroid/os/Process;" "sendSignal" "(II)V" :ret :void :args
  ((pid :jint) (signal :jint))
  :access (:public :static)
  (block method
    (when
      (and
        (dex-if-eq pid (dex-invoke-static "Landroid/os/Process;" "myPid" "()I"))
        (dex-if-eq signal (dex-sget "Landroid/os/Process;" "SIGNAL_KILL" "I")))
      (dex-invoke-virtual
        (dex-invoke-static "Ljava/lang/Runtime;" "getRuntime" "()Ljava/lang/Runtime;")
        "Ljava/lang/Runtime;"
        "halt"
        "(I)V"
        137))))
(defjava "Landroid/os/Process;" "getElapsedCpuTime" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J"))))
(defjava "Landroid/os/Process;" "getUidForName" "(Ljava/lang/String;)I" :ret :jint :args
  ((name :jstring))
  :access (:public :static)
  (block method (return-from method -1)))
(defjava "Landroid/os/Process;" "getGidForName" "(Ljava/lang/String;)I" :ret :jint :args
  ((name :jstring))
  :access (:public :static)
  (block method (return-from method -1)))
(defjava-class "Landroid/os/RemoteCallbackList;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/RemoteCallbackList.java")
(defjava-field "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/os/RemoteCallbackList;" "active" "Ljava/util/ArrayList;" :type :jobject :access
  (:private))
(defjava-field "Landroid/os/RemoteCallbackList;" "killed" "Z" :type :jboolean :access (:private))
(defjava "Landroid/os/RemoteCallbackList;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/RemoteCallbackList;" "register" "(Landroid/os/IInterface;)Z" :ret :jboolean :args
  ((callback :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/os/RemoteCallbackList;" "register"
        "(Landroid/os/IInterface;Ljava/lang/Object;)Z"
        callback
        0))))
(defjava "Landroid/os/RemoteCallbackList;" "register" "(Landroid/os/IInterface;Ljava/lang/Object;)Z" :ret
  :jboolean :args
  ((callback :jobject) (cookie :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (when
            (dex-if-nez (dex-iget-boolean this "Landroid/os/RemoteCallbackList;" "killed" "Z"))
            (return-from method 0))
          (dex-check-cast "[Ljava/lang/Object;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;")
              "Ljava/util/LinkedHashMap;"
              "put"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
              (dex-invoke-interface callback "Landroid/os/IInterface;" "asBinder" "()Landroid/os/IBinder;")
              (let
                ((%array-2 (dex-new-array "[Ljava/lang/Object;" 2)))
                (dex-aput-object %array-2 0 callback)
                (dex-aput-object %array-2 1 cookie)
                %array-2)))
          (return-from method 1))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/RemoteCallbackList;" "unregister" "(Landroid/os/IInterface;)Z" :ret :jboolean :args
  ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (b2i
            (dex-if-nez
              (dex-check-cast "[Ljava/lang/Object;"
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks"
                    "Ljava/util/LinkedHashMap;")
                  "Ljava/util/LinkedHashMap;"
                  "remove"
                  "(Ljava/lang/Object;)Ljava/lang/Object;"
                  (dex-invoke-interface callback "Landroid/os/IInterface;" "asBinder" "()Landroid/os/IBinder;"))))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/RemoteCallbackList;" "kill" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;")
            "Ljava/util/LinkedHashMap;"
            "clear"
            "()V")
          (dex-iput-boolean this "Landroid/os/RemoteCallbackList;" "killed" "Z" 1))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/RemoteCallbackList;" "onCallbackDied" "(Landroid/os/IInterface;)V" :ret :void :args
  ((callback :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/os/RemoteCallbackList;" "onCallbackDied" "(Landroid/os/IInterface;Ljava/lang/Object;)V" :ret
  :void :args
  ((callback :jobject) (cookie :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/os/RemoteCallbackList;" "onCallbackDied" "(Landroid/os/IInterface;)V"
      callback)))
(defjava "Landroid/os/RemoteCallbackList;" "beginBroadcast" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (when
            (dex-if-nez
              (dex-iget-object this "Landroid/os/RemoteCallbackList;" "active" "Ljava/util/ArrayList;"))
            (dex-throw
              (let
                ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
                (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
                  (dex-const-string "beginBroadcast() called while already in a broadcast"))
                %new-2)))
          (dex-iput-object this "Landroid/os/RemoteCallbackList;" "active" "Ljava/util/ArrayList;"
            (let
              ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
              (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks"
                    "Ljava/util/LinkedHashMap;")
                  "Ljava/util/LinkedHashMap;"
                  "values"
                  "()Ljava/util/Collection;"))
              %new-3))
          (return-from method
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/os/RemoteCallbackList;" "active" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "size"
              "()I")))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/RemoteCallbackList;" "getBroadcastItem" "(I)Landroid/os/IInterface;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/IInterface;"
        (dex-aget-object
          (dex-check-cast "[Ljava/lang/Object;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/os/RemoteCallbackList;" "active" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "get"
              "(I)Ljava/lang/Object;"
              index))
          0)))))
(defjava "Landroid/os/RemoteCallbackList;" "getBroadcastCookie" "(I)Ljava/lang/Object;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget-object
        (dex-check-cast "[Ljava/lang/Object;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/os/RemoteCallbackList;" "active" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "get"
            "(I)Ljava/lang/Object;"
            index))
        1))))
(defjava "Landroid/os/RemoteCallbackList;" "finishBroadcast" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-iput-object this "Landroid/os/RemoteCallbackList;" "active" "Ljava/util/ArrayList;" 0)
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/RemoteCallbackList;" "getRegisteredCallbackCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;")
            "Ljava/util/LinkedHashMap;"
            "size"
            "()I"))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/RemoteCallbackList;" "getRegisteredCallbackItem" "(I)Landroid/os/IInterface;" :ret
  :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let
          ((i 0))
          (let
            ((%iterator-6 (dex-invoke-interface (dex-invoke-virtual (dex-iget-object this "Landroid/os/RemoteCallbackList;" "callbacks" "Ljava/util/LinkedHashMap;") "Ljava/util/LinkedHashMap;" "entrySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
              (e 0))
            (block break-2
              (loop
                (unless
                  (dex-if-nez (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "hasNext" "()Z"))
                  (return-from break-2))
                (setq e
                  (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                (block continue-3
                  (when
                    (dex-if-eq
                      (let* ((%old-4 i) (%new-5 (dex-add-int %old-4 1))) (setq i %new-5) %old-4)
                      index)
                    (return-from method
                      (dex-check-cast "Landroid/os/IInterface;"
                        (dex-aget-object
                          (dex-check-cast "[Ljava/lang/Object;"
                            (dex-invoke-interface e "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;"))
                          0))))))))
          (return-from method 0))
        (dex-monitor-exit %monitor-1)))))
(defjava-class "Landroid/os/RemoteException;" :super "Landroid/util/AndroidException;" :access
  (:public)
  :source "android/os/RemoteException.java")
(defjava "Landroid/os/RemoteException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "()V")))
(defjava "Landroid/os/RemoteException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava "Landroid/os/RemoteException;" "rethrowAsRuntimeException" "()Ljava/lang/RuntimeException;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/RuntimeException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/Throwable;)V" this)
        %new-1))))
(defjava "Landroid/os/RemoteException;" "rethrowFromSystemServer" "()Ljava/lang/RuntimeException;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/RuntimeException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/Throwable;)V" this)
        %new-1))))
(defjava-class "Landroid/os/ResultReceiver;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/os/ResultReceiver.java")
(defjava-field "Landroid/os/ResultReceiver;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/os/ResultReceiver;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/os/ResultReceiver;" "<init>" "(Landroid/os/Handler;)V" :ret :void :args
  ((handler :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/ResultReceiver;" "handler" "Landroid/os/Handler;" handler)))
(defjava "Landroid/os/ResultReceiver;" "send" "(ILandroid/os/Bundle;)V" :ret :void :args
  ((result-code :jint) (result-data :jobject))
  :access (:public)
  (block method
    (if
      (dex-if-nez (dex-iget-object this "Landroid/os/ResultReceiver;" "handler" "Landroid/os/Handler;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/ResultReceiver;" "handler" "Landroid/os/Handler;")
        "Landroid/os/Handler;"
        "post"
        "(Ljava/lang/Runnable;)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-direct "Landroid/os/ResultReceiver;" "lambda$send$0" "(ILandroid/os/Bundle;)V")
          this
          result-code
          result-data))
      (dex-invoke-virtual this "Landroid/os/ResultReceiver;" "onReceiveResult" "(ILandroid/os/Bundle;)V"
        result-code
        result-data))))
(defjava "Landroid/os/ResultReceiver;" "onReceiveResult" "(ILandroid/os/Bundle;)V" :ret :void :args
  ((result-code :jint) (result-data :jobject))
  :access (:protected)
  (block method))
(defjava "Landroid/os/ResultReceiver;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/ResultReceiver;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/os/ResultReceiver;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/ResultReceiver;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/ResultReceiver$1;")))
        (dex-invoke-direct %new-1 "Landroid/os/ResultReceiver$1;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/ResultReceiver;" "lambda$send$0" "(ILandroid/os/Bundle;)V" :ret :void :args
  ((result-code :jint) (result-data :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-virtual this "Landroid/os/ResultReceiver;" "onReceiveResult" "(ILandroid/os/Bundle;)V"
      result-code
      result-data)))
(defjava-class "Landroid/os/ResultReceiver$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/ResultReceiver.java")
(defjava "Landroid/os/ResultReceiver$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/ResultReceiver$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/os/ResultReceiver;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/ResultReceiver;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/os/ResultReceiver$1;" "newArray" "(I)[Landroid/os/ResultReceiver;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/ResultReceiver;" size))))
(defjava-class "Landroid/os/StatFs;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/StatFs.java")
(defjava-field "Landroid/os/StatFs;" "BLOCK" "J" :type :jlong :access (:private :static :final) :value 4096)
(defjava-field "Landroid/os/StatFs;" "file" "Ljava/io/File;" :type :jobject :access (:private))
(defjava "Landroid/os/StatFs;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((path :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-invoke-virtual this "Landroid/os/StatFs;" "restat" "(Ljava/lang/String;)V" path)))
(defjava "Landroid/os/StatFs;" "restat" "(Ljava/lang/String;)V" :ret :void :args
  ((path :jstring))
  :access (:public)
  (block method
    (let
      ((f (let ((%new-1 (dex-new-instance "Ljava/io/File;"))) (dex-invoke-direct %new-1 "Ljava/io/File;" "<init>" "(Ljava/lang/String;)V" path) %new-1)))
      (when
        (not (dex-if-nez (dex-invoke-virtual f "Ljava/io/File;" "exists" "()Z")))
        (dex-throw
          (let
            ((%new-3 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-3 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Invalid path: "))
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  path)
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-3)))
      (dex-iput-object this "Landroid/os/StatFs;" "file" "Ljava/io/File;" f))))
(defjava "Landroid/os/StatFs;" "getBlockSizeLong" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget-wide "Landroid/os/StatFs;" "BLOCK" "J"))))
(defjava "Landroid/os/StatFs;" "getBlockCountLong" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-div-long
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/StatFs;" "file" "Ljava/io/File;")
          "Ljava/io/File;"
          "getTotalSpace"
          "()J")
        (dex-sget-wide "Landroid/os/StatFs;" "BLOCK" "J")))))
(defjava "Landroid/os/StatFs;" "getFreeBlocksLong" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-div-long
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/StatFs;" "file" "Ljava/io/File;")
          "Ljava/io/File;"
          "getFreeSpace"
          "()J")
        (dex-sget-wide "Landroid/os/StatFs;" "BLOCK" "J")))))
(defjava "Landroid/os/StatFs;" "getAvailableBlocksLong" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-div-long
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/os/StatFs;" "file" "Ljava/io/File;")
          "Ljava/io/File;"
          "getUsableSpace"
          "()J")
        (dex-sget-wide "Landroid/os/StatFs;" "BLOCK" "J")))))
(defjava "Landroid/os/StatFs;" "getFreeBytes" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/StatFs;" "file" "Ljava/io/File;")
        "Ljava/io/File;"
        "getFreeSpace"
        "()J"))))
(defjava "Landroid/os/StatFs;" "getAvailableBytes" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/StatFs;" "file" "Ljava/io/File;")
        "Ljava/io/File;"
        "getUsableSpace"
        "()J"))))
(defjava "Landroid/os/StatFs;" "getTotalBytes" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/os/StatFs;" "file" "Ljava/io/File;")
        "Ljava/io/File;"
        "getTotalSpace"
        "()J"))))
(defjava "Landroid/os/StatFs;" "getBlockSize" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-long-to-int (dex-sget-wide "Landroid/os/StatFs;" "BLOCK" "J")))))
(defjava "Landroid/os/StatFs;" "getBlockCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-static "Ljava/lang/Math;" "min" "(JJ)J"
          (dex-int-to-long (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I"))
          (dex-invoke-virtual this "Landroid/os/StatFs;" "getBlockCountLong" "()J"))))))
(defjava "Landroid/os/StatFs;" "getFreeBlocks" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-static "Ljava/lang/Math;" "min" "(JJ)J"
          (dex-int-to-long (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I"))
          (dex-invoke-virtual this "Landroid/os/StatFs;" "getFreeBlocksLong" "()J"))))))
(defjava "Landroid/os/StatFs;" "getAvailableBlocks" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-static "Ljava/lang/Math;" "min" "(JJ)J"
          (dex-int-to-long (dex-sget "Ljava/lang/Integer;" "MAX_VALUE" "I"))
          (dex-invoke-virtual this "Landroid/os/StatFs;" "getAvailableBlocksLong" "()J"))))))
(defjava-class "Landroid/os/StrictMode;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/os/StrictMode.java")
(defjava-field "Landroid/os/StrictMode;" "threadPolicy" "Ljava/lang/ThreadLocal;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/os/StrictMode;" "vmPolicy" "Landroid/os/StrictMode$VmPolicy;" :type :jobject :access
  (:private :static))
(defjava "Landroid/os/StrictMode;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/StrictMode;" "setThreadPolicy" "(Landroid/os/StrictMode$ThreadPolicy;)V" :ret :void :args
  ((policy :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-sget-object "Landroid/os/StrictMode;" "threadPolicy" "Ljava/lang/ThreadLocal;")
      "Ljava/lang/ThreadLocal;"
      "set"
      "(Ljava/lang/Object;)V"
      policy)))
(defjava "Landroid/os/StrictMode;" "getThreadPolicy" "()Landroid/os/StrictMode$ThreadPolicy;" :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/StrictMode$ThreadPolicy;"
        (dex-invoke-virtual
          (dex-sget-object "Landroid/os/StrictMode;" "threadPolicy" "Ljava/lang/ThreadLocal;")
          "Ljava/lang/ThreadLocal;"
          "get"
          "()Ljava/lang/Object;")))))
(defjava "Landroid/os/StrictMode;" "allowThreadDiskWrites" "()Landroid/os/StrictMode$ThreadPolicy;" :ret
  :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/StrictMode$ThreadPolicy;"
        (dex-invoke-virtual
          (dex-sget-object "Landroid/os/StrictMode;" "threadPolicy" "Ljava/lang/ThreadLocal;")
          "Ljava/lang/ThreadLocal;"
          "get"
          "()Ljava/lang/Object;")))))
(defjava "Landroid/os/StrictMode;" "allowThreadDiskReads" "()Landroid/os/StrictMode$ThreadPolicy;" :ret
  :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/StrictMode$ThreadPolicy;"
        (dex-invoke-virtual
          (dex-sget-object "Landroid/os/StrictMode;" "threadPolicy" "Ljava/lang/ThreadLocal;")
          "Ljava/lang/ThreadLocal;"
          "get"
          "()Ljava/lang/Object;")))))
(defjava "Landroid/os/StrictMode;" "setVmPolicy" "(Landroid/os/StrictMode$VmPolicy;)V" :ret :void :args
  ((policy :jobject))
  :access (:public :static)
  (block method
    (dex-sput-object "Landroid/os/StrictMode;" "vmPolicy" "Landroid/os/StrictMode$VmPolicy;" policy)))
(defjava "Landroid/os/StrictMode;" "getVmPolicy" "()Landroid/os/StrictMode$VmPolicy;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/os/StrictMode;" "vmPolicy" "Landroid/os/StrictMode$VmPolicy;"))))
(defjava "Landroid/os/StrictMode;" "enableDefaults" "()V" :ret :void :args
  ()
  :access (:public :static)
  (block method))
(defjava "Landroid/os/StrictMode;" "noteSlowCall" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/StrictMode;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/StrictMode;" "threadPolicy" "Ljava/lang/ThreadLocal;"
      (dex-invoke-static "Ljava/lang/ThreadLocal;" "withInitial"
        "(Ljava/util/function/Supplier;)Ljava/lang/ThreadLocal;"
        (dex-invoke-custom "Ljava/util/function/Supplier;" "get" "()Ljava/lang/Object;"
          (:invoke-static "Landroid/os/StrictMode;" "lambda$static$0" "()Landroid/os/StrictMode$ThreadPolicy;"))))
    (dex-sput-object "Landroid/os/StrictMode;" "vmPolicy" "Landroid/os/StrictMode$VmPolicy;"
      (dex-sget-object "Landroid/os/StrictMode$VmPolicy;" "LAX" "Landroid/os/StrictMode$VmPolicy;"))))
(defjava "Landroid/os/StrictMode;" "lambda$static$0" "()Landroid/os/StrictMode$ThreadPolicy;" :ret :jobject
  :args ()
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-sget-object "Landroid/os/StrictMode$ThreadPolicy;" "LAX" "Landroid/os/StrictMode$ThreadPolicy;"))))
(defjava-class "Landroid/os/StrictMode$ThreadPolicy;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/os/StrictMode.java"
  :outer "Landroid/os/StrictMode;")
(defjava-field "Landroid/os/StrictMode$ThreadPolicy;" "LAX" "Landroid/os/StrictMode$ThreadPolicy;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/os/StrictMode$ThreadPolicy;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/StrictMode$ThreadPolicy;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/StrictMode$ThreadPolicy;" "LAX" "Landroid/os/StrictMode$ThreadPolicy;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/StrictMode$ThreadPolicy;")))
        (dex-invoke-direct %new-1 "Landroid/os/StrictMode$ThreadPolicy;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/StrictMode$ThreadPolicy$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/os/StrictMode.java"
  :outer "Landroid/os/StrictMode$ThreadPolicy;")
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "<init>" "(Landroid/os/StrictMode$ThreadPolicy;)V" :ret
  :void :args
  ((policy :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "detectAll"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "permitAll"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "detectNetwork"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "permitNetwork"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "detectDiskReads"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "permitDiskReads"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "detectDiskWrites"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "permitDiskWrites"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "detectCustomSlowCalls"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "permitCustomSlowCalls"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "detectResourceMismatches"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "detectUnbufferedIo"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "permitUnbufferedIo"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "penaltyLog"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "penaltyDeath"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "penaltyDialog"
  "()Landroid/os/StrictMode$ThreadPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$ThreadPolicy$Builder;" "build" "()Landroid/os/StrictMode$ThreadPolicy;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/StrictMode$ThreadPolicy;")))
        (dex-invoke-direct %new-1 "Landroid/os/StrictMode$ThreadPolicy;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/StrictMode$VmPolicy;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/os/StrictMode.java"
  :outer "Landroid/os/StrictMode;")
(defjava-field "Landroid/os/StrictMode$VmPolicy;" "LAX" "Landroid/os/StrictMode$VmPolicy;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/os/StrictMode$VmPolicy;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/StrictMode$VmPolicy;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/StrictMode$VmPolicy;" "LAX" "Landroid/os/StrictMode$VmPolicy;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/StrictMode$VmPolicy;")))
        (dex-invoke-direct %new-1 "Landroid/os/StrictMode$VmPolicy;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/StrictMode$VmPolicy$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/os/StrictMode.java"
  :outer "Landroid/os/StrictMode$VmPolicy;")
(defjava "Landroid/os/StrictMode$VmPolicy$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/StrictMode$VmPolicy$Builder;" "<init>" "(Landroid/os/StrictMode$VmPolicy;)V" :ret :void
  :args ((policy :jobject))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/StrictMode$VmPolicy$Builder;" "detectAll" "()Landroid/os/StrictMode$VmPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$VmPolicy$Builder;" "detectLeakedClosableObjects"
  "()Landroid/os/StrictMode$VmPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$VmPolicy$Builder;" "permitUnsafeIntentLaunch"
  "()Landroid/os/StrictMode$VmPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$VmPolicy$Builder;" "penaltyLog" "()Landroid/os/StrictMode$VmPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$VmPolicy$Builder;" "penaltyDeath" "()Landroid/os/StrictMode$VmPolicy$Builder;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/os/StrictMode$VmPolicy$Builder;" "build" "()Landroid/os/StrictMode$VmPolicy;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/StrictMode$VmPolicy;")))
        (dex-invoke-direct %new-1 "Landroid/os/StrictMode$VmPolicy;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/SystemClock;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/os/SystemClock.java")
(defjava-field "Landroid/os/SystemClock;" "START" "J" :type :jlong :access (:private :static :final))
(defjava "Landroid/os/SystemClock;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/SystemClock;" "uptimeMillis" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-div-long
        (dex-sub-long
          (dex-invoke-static "Ljava/lang/System;" "nanoTime" "()J")
          (dex-sget-wide "Landroid/os/SystemClock;" "START" "J"))
        (dex-int-to-long 1000000)))))
(defjava "Landroid/os/SystemClock;" "uptimeNanos" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sub-long
        (dex-invoke-static "Ljava/lang/System;" "nanoTime" "()J")
        (dex-sget-wide "Landroid/os/SystemClock;" "START" "J")))))
(defjava "Landroid/os/SystemClock;" "elapsedRealtime" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J"))))
(defjava "Landroid/os/SystemClock;" "elapsedRealtimeNanos" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-invoke-static "Landroid/os/SystemClock;" "uptimeNanos" "()J"))))
(defjava "Landroid/os/SystemClock;" "currentThreadTimeMillis" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J"))))
(defjava "Landroid/os/SystemClock;" "currentThreadTimeMicro" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-div-long (dex-invoke-static "Landroid/os/SystemClock;" "uptimeNanos" "()J") (dex-int-to-long 1000)))))
(defjava "Landroid/os/SystemClock;" "currentTimeMicro" "()J" :ret :jlong :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-mul-long (dex-invoke-static "Ljava/lang/System;" "currentTimeMillis" "()J") (dex-int-to-long 1000)))))
(defjava "Landroid/os/SystemClock;" "setCurrentTimeMillis" "(J)Z" :ret :jboolean :args
  ((millis :jlong))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/SystemClock;" "currentNetworkTimeClock" "()Ljava/time/Clock;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method (dex-invoke-static "Ljava/time/Clock;" "systemUTC" "()Ljava/time/Clock;"))))
(defjava "Landroid/os/SystemClock;" "currentGnssTimeClock" "()Ljava/time/Clock;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method (dex-invoke-static "Ljava/time/Clock;" "systemUTC" "()Ljava/time/Clock;"))))
(defjava "Landroid/os/SystemClock;" "sleep" "(J)V" :ret :void :args
  ((ms :jlong))
  :access (:public :static)
  (block method
    (let
      ((end (dex-add-long (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J") ms)))
      (let
        ((interrupted 0))
        (block break-1
          (loop
            (unless (dex-if-gtz (dex-cmp-long ms (dex-int-to-long 0))) (return-from break-1))
            (block continue-2
              (progn
                (dex-try
                  (dex-invoke-static "Ljava/lang/Thread;" "sleep" "(J)V" ms)
                  (:catch ("Ljava/lang/InterruptedException;") e (setq interrupted 1)))
                (setq ms
                  (dex-sub-long end (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J")))))))
        (when
          (dex-if-nez interrupted)
          (dex-invoke-virtual
            (dex-invoke-static "Ljava/lang/Thread;" "currentThread" "()Ljava/lang/Thread;")
            "Ljava/lang/Thread;"
            "interrupt"
            "()V"))))))
(defjava "Landroid/os/SystemClock;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-wide "Landroid/os/SystemClock;" "START" "J"
      (dex-sub-long (dex-invoke-static "Ljava/lang/System;" "nanoTime" "()J") 60000000000))))
(defjava-class "Landroid/os/SystemProperties;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/SystemProperties.java")
(defjava-field "Landroid/os/SystemProperties;" "values" "Ljava/util/HashMap;" :type :jobject :access
  (:private :static :final))
(defjava "Landroid/os/SystemProperties;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/SystemProperties;" "get" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring :args
  ((key :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/SystemProperties;" "get"
        "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;"
        key
        (dex-const-string "")))))
(defjava "Landroid/os/SystemProperties;" "get" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((key :jstring) (def :jstring))
  :access (:public :static)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/os/SystemProperties;" "values" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-virtual
              (dex-sget-object "Landroid/os/SystemProperties;" "values" "Ljava/util/HashMap;")
              "Ljava/util/HashMap;"
              "getOrDefault"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
              key
              def)))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/SystemProperties;" "getInt" "(Ljava/lang/String;I)I" :ret :jint :args
  ((key :jstring) (def :jint))
  :access (:public :static)
  (block method
    (dex-try
      (return-from method
        (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I"
          (dex-invoke-static "Landroid/os/SystemProperties;" "get" "(Ljava/lang/String;)Ljava/lang/String;" key)))
      (:catch ("Ljava/lang/NumberFormatException;") e (return-from method def)))))
(defjava "Landroid/os/SystemProperties;" "getLong" "(Ljava/lang/String;J)J" :ret :jlong :args
  ((key :jstring) (def :jlong))
  :access (:public :static)
  (block method
    (dex-try
      (return-from method
        (dex-invoke-static "Ljava/lang/Long;" "parseLong" "(Ljava/lang/String;)J"
          (dex-invoke-static "Landroid/os/SystemProperties;" "get" "(Ljava/lang/String;)Ljava/lang/String;" key)))
      (:catch ("Ljava/lang/NumberFormatException;") e (return-from method def)))))
(defjava "Landroid/os/SystemProperties;" "getBoolean" "(Ljava/lang/String;Z)Z" :ret :jboolean :args
  ((key :jstring) (def :jboolean))
  :access (:public :static)
  (block method
    (let
      ((v (dex-invoke-static "Landroid/os/SystemProperties;" "get" "(Ljava/lang/String;)Ljava/lang/String;" key)))
      (when
        (or
          (or
            (or
              (or
                (dex-if-nez
                  (dex-invoke-virtual v "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                    (dex-const-string "1")))
                (dex-if-nez
                  (dex-invoke-virtual v "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                    (dex-const-string "y"))))
              (dex-if-nez
                (dex-invoke-virtual v "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                  (dex-const-string "yes"))))
            (dex-if-nez
              (dex-invoke-virtual v "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                (dex-const-string "on"))))
          (dex-if-nez
            (dex-invoke-virtual v "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
              (dex-const-string "true"))))
        (return-from method 1))
      (when
        (or
          (or
            (or
              (or
                (dex-if-nez
                  (dex-invoke-virtual v "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                    (dex-const-string "0")))
                (dex-if-nez
                  (dex-invoke-virtual v "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                    (dex-const-string "n"))))
              (dex-if-nez
                (dex-invoke-virtual v "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                  (dex-const-string "no"))))
            (dex-if-nez
              (dex-invoke-virtual v "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                (dex-const-string "off"))))
          (dex-if-nez
            (dex-invoke-virtual v "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
              (dex-const-string "false"))))
        (return-from method 0))
      (return-from method def))))
(defjava "Landroid/os/SystemProperties;" "set" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((key :jstring) (val :jstring))
  :access (:public :static)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/os/SystemProperties;" "values" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-check-cast "Ljava/lang/String;"
          (dex-invoke-virtual
            (dex-sget-object "Landroid/os/SystemProperties;" "values" "Ljava/util/HashMap;")
            "Ljava/util/HashMap;"
            "put"
            "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
            key
            val))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/os/SystemProperties;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/SystemProperties;" "values" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/os/SystemProperties;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-const-string "ro.build.version.sdk")
        (dex-const-string "36")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/os/SystemProperties;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-const-string "ro.build.version.release")
        (dex-const-string "16")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/os/SystemProperties;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-const-string "ro.product.cpu.abi")
        (dex-const-string "arm64-v8a")))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-sget-object "Landroid/os/SystemProperties;" "values" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        (dex-const-string "ro.debuggable")
        (dex-const-string "0")))))
(defjava-class "Landroid/os/Trace;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/os/Trace.java")
(defjava "Landroid/os/Trace;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Trace;" "isEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/Trace;" "beginSection" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Trace;" "endSection" "()V" :ret :void :args () :access (:public :static) (block method))
(defjava "Landroid/os/Trace;" "beginAsyncSection" "(Ljava/lang/String;I)V" :ret :void :args
  ((name :jstring) (cookie :jint))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Trace;" "endAsyncSection" "(Ljava/lang/String;I)V" :ret :void :args
  ((name :jstring) (cookie :jint))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Trace;" "setCounter" "(Ljava/lang/String;J)V" :ret :void :args
  ((name :jstring) (value :jlong))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Trace;" "isTagEnabled" "(J)Z" :ret :jboolean :args
  ((tag :jlong))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/Trace;" "traceBegin" "(JLjava/lang/String;)V" :ret :void :args
  ((tag :jlong) (name :jstring))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Trace;" "traceEnd" "(J)V" :ret :void :args
  ((tag :jlong))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Trace;" "asyncTraceBegin" "(JLjava/lang/String;I)V" :ret :void :args
  ((tag :jlong) (name :jstring) (cookie :jint))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Trace;" "asyncTraceEnd" "(JLjava/lang/String;I)V" :ret :void :args
  ((tag :jlong) (name :jstring) (cookie :jint))
  :access (:public :static)
  (block method))
(defjava "Landroid/os/Trace;" "traceCounter" "(JLjava/lang/String;I)V" :ret :void :args
  ((tag :jlong) (name :jstring) (value :jint))
  :access (:public :static)
  (block method))
(defjava-class "Landroid/os/TransactionTooLargeException;" :super "Landroid/os/RemoteException;" :access
  (:public)
  :source "android/os/TransactionTooLargeException.java")
(defjava "Landroid/os/TransactionTooLargeException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/os/RemoteException;" "<init>" "()V")))
(defjava "Landroid/os/TransactionTooLargeException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/RemoteException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava "Landroid/os/TransactionTooLargeException;" "<init>" "(Ljava/lang/String;Ljava/lang/Throwable;)V" :ret
  :void :args
  ((message :jstring) (cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/RemoteException;" "<init>" "(Ljava/lang/String;)V" message)
    (dex-invoke-virtual this "Landroid/os/TransactionTooLargeException;" "initCause"
      "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
      cause)))
(defjava "Landroid/os/TransactionTooLargeException;" "<init>" "(Ljava/lang/Exception;)V" :ret :void :args
  ((cause :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/RemoteException;" "<init>" "(Ljava/lang/String;)V"
      (if
        (dex-if-nez cause)
        (dex-invoke-virtual cause "Ljava/lang/Exception;" "toString" "()Ljava/lang/String;")
        0))
    (dex-invoke-virtual this "Landroid/os/TransactionTooLargeException;" "initCause"
      "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
      cause)))
(defjava-class "Landroid/os/UserHandle;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/os/UserHandle.java")
(defjava-field "Landroid/os/UserHandle;" "OWNER" "Landroid/os/UserHandle;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/os/UserHandle;" "SYSTEM" "Landroid/os/UserHandle;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/os/UserHandle;" "ALL" "Landroid/os/UserHandle;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/os/UserHandle;" "CURRENT" "Landroid/os/UserHandle;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/os/UserHandle;" "PER_USER_RANGE" "I" :type :jint :access
  (:public :static :final)
  :value 100000)
(defjava-field "Landroid/os/UserHandle;" "handle" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/os/UserHandle;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/os/UserHandle;" "<init>" "(I)V" :ret :void :args
  ((h :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/os/UserHandle;" "handle" "I" h)))
(defjava "Landroid/os/UserHandle;" "of" "(I)Landroid/os/UserHandle;" :ret :jobject :args
  ((user-id :jint))
  :access (:public :static)
  (block method
    (return-from method
      (if
        (dex-if-eqz user-id)
        (dex-sget-object "Landroid/os/UserHandle;" "OWNER" "Landroid/os/UserHandle;")
        (let
          ((%new-1 (dex-new-instance "Landroid/os/UserHandle;")))
          (dex-invoke-direct %new-1 "Landroid/os/UserHandle;" "<init>" "(I)V" user-id)
          %new-1)))))
(defjava "Landroid/os/UserHandle;" "getUserHandleForUid" "(I)Landroid/os/UserHandle;" :ret :jobject :args
  ((uid :jint))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/UserHandle;" "of" "(I)Landroid/os/UserHandle;"
        (dex-div-int uid (dex-sget "Landroid/os/UserHandle;" "PER_USER_RANGE" "I"))))))
(defjava "Landroid/os/UserHandle;" "getUserId" "(I)I" :ret :jint :args
  ((uid :jint))
  :access (:public :static)
  (block method
    (return-from method (dex-div-int uid (dex-sget "Landroid/os/UserHandle;" "PER_USER_RANGE" "I")))))
(defjava "Landroid/os/UserHandle;" "myUserId" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/os/UserHandle;" "getIdentifier" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/os/UserHandle;" "handle" "I"))))
(defjava "Landroid/os/UserHandle;" "isSystem" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (b2i (dex-if-eqz (dex-iget this "Landroid/os/UserHandle;" "handle" "I"))))))
(defjava "Landroid/os/UserHandle;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                (dex-if-nez (dex-instance-of %object-1 "Landroid/os/UserHandle;"))
                (progn (setq u (dex-check-cast "Landroid/os/UserHandle;" %object-1)) t)))
            (dex-if-eq
              (dex-iget u "Landroid/os/UserHandle;" "handle" "I")
              (dex-iget this "Landroid/os/UserHandle;" "handle" "I"))))))))
(defjava "Landroid/os/UserHandle;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/os/UserHandle;" "handle" "I"))))
(defjava "Landroid/os/UserHandle;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "UserHandle{"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/os/UserHandle;" "handle" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/os/UserHandle;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/UserHandle;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual out "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/os/UserHandle;" "handle" "I"))))
(defjava "Landroid/os/UserHandle;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/UserHandle;" "OWNER" "Landroid/os/UserHandle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/UserHandle;")))
        (dex-invoke-direct %new-1 "Landroid/os/UserHandle;" "<init>" "(I)V" 0)
        %new-1))
    (dex-sput-object "Landroid/os/UserHandle;" "SYSTEM" "Landroid/os/UserHandle;"
      (dex-sget-object "Landroid/os/UserHandle;" "OWNER" "Landroid/os/UserHandle;"))
    (dex-sput-object "Landroid/os/UserHandle;" "ALL" "Landroid/os/UserHandle;"
      (let
        ((%new-2 (dex-new-instance "Landroid/os/UserHandle;")))
        (dex-invoke-direct %new-2 "Landroid/os/UserHandle;" "<init>" "(I)V" -1)
        %new-2))
    (dex-sput-object "Landroid/os/UserHandle;" "CURRENT" "Landroid/os/UserHandle;"
      (let
        ((%new-3 (dex-new-instance "Landroid/os/UserHandle;")))
        (dex-invoke-direct %new-3 "Landroid/os/UserHandle;" "<init>" "(I)V" -2)
        %new-3))
    (dex-sput-object "Landroid/os/UserHandle;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-4 (dex-new-instance "Landroid/os/UserHandle$1;")))
        (dex-invoke-direct %new-4 "Landroid/os/UserHandle$1;" "<init>" "()V")
        %new-4))))
(defjava-class "Landroid/os/UserHandle$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/UserHandle.java")
(defjava "Landroid/os/UserHandle$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/UserHandle$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/os/UserHandle;" :ret
  :jobject :args
  ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/UserHandle;" "of" "(I)Landroid/os/UserHandle;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I")))))
(defjava "Landroid/os/UserHandle$1;" "newArray" "(I)[Landroid/os/UserHandle;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/UserHandle;" size))))
(defjava-class "Landroid/os/UserManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/UserManager.java")
(defjava "Landroid/os/UserManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/UserManager;" "isUserUnlocked" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/UserManager;" "isUserUnlocked" "(Landroid/os/UserHandle;)Z" :ret :jboolean :args
  ((user :jobject))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/UserManager;" "isDemoUser" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/UserManager;" "isManagedProfile" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/UserManager;" "isSystemUser" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/UserManager;" "isUserAGoat" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/UserManager;" "isUserRunning" "(Landroid/os/UserHandle;)Z" :ret :jboolean :args
  ((user :jobject))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/UserManager;" "getUserForSerialNumber" "(J)Landroid/os/UserHandle;" :ret :jobject :args
  ((serial :jlong))
  :access (:public)
  (block method
    (return-from method (dex-sget-object "Landroid/os/UserHandle;" "OWNER" "Landroid/os/UserHandle;"))))
(defjava "Landroid/os/UserManager;" "getSerialNumberForUser" "(Landroid/os/UserHandle;)J" :ret :jlong :args
  ((user :jobject))
  :access (:public)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/os/UserManager;" "getUserProfiles" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/List;" "of" "(Ljava/lang/Object;)Ljava/util/List;"
        (dex-sget-object "Landroid/os/UserHandle;" "OWNER" "Landroid/os/UserHandle;")))))
(defjava "Landroid/os/UserManager;" "getUserRestrictions" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/UserManager;" "getApplicationRestrictions" "(Ljava/lang/String;)Landroid/os/Bundle;" :ret
  :jobject :args
  ((package-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/UserManager;" "hasUserRestriction" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((key :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/UserManager;" "supportsMultipleUsers" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava-class "Landroid/os/VibrationEffect;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :abstract)
  :source "android/os/VibrationEffect.java")
(defjava-field "Landroid/os/VibrationEffect;" "DEFAULT_AMPLITUDE" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/os/VibrationEffect;" "EFFECT_CLICK" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/os/VibrationEffect;" "EFFECT_DOUBLE_CLICK" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/VibrationEffect;" "EFFECT_TICK" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/os/VibrationEffect;" "EFFECT_HEAVY_CLICK" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/os/VibrationEffect;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/os/VibrationEffect;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/VibrationEffect;" "createOneShot" "(JI)Landroid/os/VibrationEffect;" :ret :jobject :args
  ((milliseconds :jlong) (amplitude :jint))
  :access (:public :static)
  (block method
    (when
      (dex-if-lez (dex-cmp-long milliseconds (dex-int-to-long 0)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Timing must be greater than zero."))
          %new-1)))
    (dex-invoke-static "Landroid/os/VibrationEffect;" "checkAmplitude" "(I)V" amplitude)
    (return-from method
      (let
        ((%new-4 (dex-new-instance "Landroid/os/VibrationEffect$Waveform;")))
        (dex-invoke-direct %new-4 "Landroid/os/VibrationEffect$Waveform;" "<init>" "([J[II)V"
          (let ((%array-2 (dex-new-array "[J" 1))) (dex-aput-wide %array-2 0 milliseconds) %array-2)
          (let ((%array-3 (dex-new-array "[I" 1))) (dex-aput %array-3 0 amplitude) %array-3)
          -1)
        %new-4))))
(defjava "Landroid/os/VibrationEffect;" "createWaveform" "([JI)Landroid/os/VibrationEffect;" :ret :jobject
  :args ((timings :jarray) (repeat :jint))
  :access (:public :static)
  (block method
    (let
      ((amplitudes (dex-new-array "[I" (dex-array-length timings))))
      (let*
        ((i 0))
        (block break-1
          (loop
            (unless (dex-if-lt i (dex-array-length amplitudes)) (return-from break-1))
            (block continue-2
              (let*
                ((%array-3 amplitudes) (%index-4 i))
                (dex-aput %array-3 %index-4
                  (if
                    (dex-if-eqz (dex-rem-int i 2))
                    0
                    (dex-sget "Landroid/os/VibrationEffect;" "DEFAULT_AMPLITUDE" "I")))))
            (setq i (dex-add-int i 1)))))
      (return-from method
        (dex-invoke-static "Landroid/os/VibrationEffect;" "createWaveform"
          "([J[II)Landroid/os/VibrationEffect;"
          timings
          amplitudes
          repeat)))))
(defjava "Landroid/os/VibrationEffect;" "createWaveform" "([J[II)Landroid/os/VibrationEffect;" :ret :jobject
  :args ((timings :jarray) (amplitudes :jarray) (repeat :jint))
  :access (:public :static)
  (block method
    (when
      (or
        (dex-if-eqz (dex-array-length timings))
        (dex-if-ne (dex-array-length timings) (dex-array-length amplitudes)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Timing and amplitude arrays must be of equal length and not empty."))
          %new-1)))
    (when
      (or (dex-if-lt repeat -1) (dex-if-ge repeat (dex-array-length timings)))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Repeat index must be within the bounds of the timings array."))
          %new-2)))
    (let
      ((%array-6 timings) (%i-7 0) (t% 0))
      (block break-3
        (loop
          (unless (dex-if-lt %i-7 (dex-array-length %array-6)) (return-from break-3))
          (setq t% (dex-aget-wide %array-6 %i-7))
          (block continue-4
            (when
              (dex-if-ltz (dex-cmp-long t% (dex-int-to-long 0)))
              (dex-throw
                (let
                  ((%new-5 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
                  (dex-invoke-direct %new-5 "Ljava/lang/IllegalArgumentException;" "<init>"
                    "(Ljava/lang/String;)V"
                    (dex-const-string "Timings must all be non-negative."))
                  %new-5))))
          (setq %i-7 (dex-add-int %i-7 1)))))
    (let
      ((%array-10 amplitudes) (%i-11 0) (a 0))
      (block break-8
        (loop
          (unless (dex-if-lt %i-11 (dex-array-length %array-10)) (return-from break-8))
          (setq a (dex-aget %array-10 %i-11))
          (block continue-9
            (when (dex-if-nez a) (dex-invoke-static "Landroid/os/VibrationEffect;" "checkAmplitude" "(I)V" a)))
          (setq %i-11 (dex-add-int %i-11 1)))))
    (return-from method
      (let
        ((%new-12 (dex-new-instance "Landroid/os/VibrationEffect$Waveform;")))
        (dex-invoke-direct %new-12 "Landroid/os/VibrationEffect$Waveform;" "<init>" "([J[II)V"
          (dex-check-cast "[J" (dex-invoke-virtual timings "[J" "clone" "()Ljava/lang/Object;"))
          (dex-check-cast "[I" (dex-invoke-virtual amplitudes "[I" "clone" "()Ljava/lang/Object;"))
          repeat)
        %new-12))))
(defjava "Landroid/os/VibrationEffect;" "createPredefined" "(I)Landroid/os/VibrationEffect;" :ret :jobject
  :args ((effect-id :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/VibrationEffect$Predefined;")))
        (dex-invoke-direct %new-1 "Landroid/os/VibrationEffect$Predefined;" "<init>" "(I)V" effect-id)
        %new-1))))
(defjava "Landroid/os/VibrationEffect;" "checkAmplitude" "(I)V" :ret :void :args
  ((amplitude :jint))
  :access (:private :static)
  (block method
    (when
      (and
        (dex-if-ne amplitude (dex-sget "Landroid/os/VibrationEffect;" "DEFAULT_AMPLITUDE" "I"))
        (or (dex-if-lt amplitude 1) (dex-if-gt amplitude 255)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Amplitude must either be DEFAULT_AMPLITUDE, or between 1 and 255 inclusive."))
          %new-1)))))
(defjava "Landroid/os/VibrationEffect;" "getDuration" "()J" :ret :jlong :args () :access (:public :abstract))
(defjava "Landroid/os/VibrationEffect;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/VibrationEffect;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/os/VibrationEffect;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/VibrationEffect;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/VibrationEffect$1;")))
        (dex-invoke-direct %new-1 "Landroid/os/VibrationEffect$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/VibrationEffect$Waveform;" :super "Landroid/os/VibrationEffect;" :access
  (:private :static :final)
  :source "android/os/VibrationEffect.java"
  :outer "Landroid/os/VibrationEffect;")
(defjava-field "Landroid/os/VibrationEffect$Waveform;" "timings" "[J" :type :jarray :access (:final))
(defjava-field "Landroid/os/VibrationEffect$Waveform;" "amplitudes" "[I" :type :jarray :access (:final))
(defjava-field "Landroid/os/VibrationEffect$Waveform;" "repeat" "I" :type :jint :access (:final))
(defjava "Landroid/os/VibrationEffect$Waveform;" "<init>" "([J[II)V" :ret :void :args
  ((timings :jarray) (amplitudes :jarray) (repeat :jint))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/VibrationEffect;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/VibrationEffect$Waveform;" "timings" "[J" timings)
    (dex-iput-object this "Landroid/os/VibrationEffect$Waveform;" "amplitudes" "[I" amplitudes)
    (dex-iput this "Landroid/os/VibrationEffect$Waveform;" "repeat" "I" repeat)))
(defjava "Landroid/os/VibrationEffect$Waveform;" "getDuration" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-gez (dex-iget this "Landroid/os/VibrationEffect$Waveform;" "repeat" "I"))
      (return-from method (dex-sget-wide "Ljava/lang/Long;" "MAX_VALUE" "J")))
    (let
      ((total (dex-int-to-long 0)))
      (let
        ((%array-3 (dex-iget-object this "Landroid/os/VibrationEffect$Waveform;" "timings" "[J"))
          (%i-4 0)
          (t% 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
            (setq t% (dex-aget-wide %array-3 %i-4))
            (block continue-2 (setq total (dex-add-long total t%)))
            (setq %i-4 (dex-add-int %i-4 1)))))
      (return-from method total))))
(defjava-class "Landroid/os/VibrationEffect$Predefined;" :super "Landroid/os/VibrationEffect;" :access
  (:private :static :final)
  :source "android/os/VibrationEffect.java"
  :outer "Landroid/os/VibrationEffect;")
(defjava-field "Landroid/os/VibrationEffect$Predefined;" "id" "I" :type :jint :access (:final))
(defjava "Landroid/os/VibrationEffect$Predefined;" "<init>" "(I)V" :ret :void :args
  ((id :jint))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/os/VibrationEffect;" "<init>" "()V")
    (dex-iput this "Landroid/os/VibrationEffect$Predefined;" "id" "I" id)))
(defjava "Landroid/os/VibrationEffect$Predefined;" "getDuration" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long -1))))
(defjava-class "Landroid/os/VibrationEffect$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/VibrationEffect.java")
(defjava "Landroid/os/VibrationEffect$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/VibrationEffect$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/os/VibrationEffect;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/os/VibrationEffect;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/os/VibrationEffect$1;" "newArray" "(I)[Landroid/os/VibrationEffect;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/VibrationEffect;" size))))
(defjava-class "Landroid/os/Vibrator;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/os/Vibrator.java")
(defjava-field "Landroid/os/Vibrator;" "VIBRATION_EFFECT_SUPPORT_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/os/Vibrator;" "VIBRATION_EFFECT_SUPPORT_YES" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/os/Vibrator;" "VIBRATION_EFFECT_SUPPORT_NO" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava "Landroid/os/Vibrator;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/Vibrator;" "hasVibrator" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/Vibrator;" "hasAmplitudeControl" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/Vibrator;" "getId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method -1)))
(defjava "Landroid/os/Vibrator;" "vibrate" "(J)V" :ret :void :args
  ((milliseconds :jlong))
  :access (:public)
  (block method))
(defjava "Landroid/os/Vibrator;" "vibrate" "([JI)V" :ret :void :args
  ((pattern :jarray) (repeat :jint))
  :access (:public)
  (block method))
(defjava "Landroid/os/Vibrator;" "vibrate" "(Landroid/os/VibrationEffect;)V" :ret :void :args
  ((vibe :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/os/Vibrator;" "cancel" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/os/Vibrator;" "getResonantFrequency" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Ljava/lang/Float;" "NaN" "F"))))
(defjava "Landroid/os/Vibrator;" "getQFactor" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Ljava/lang/Float;" "NaN" "F"))))
(defjava "Landroid/os/Vibrator;" "areAllEffectsSupported" "([I)I" :ret :jint :args
  ((effect-ids :jarray))
  :access (:public :varargs)
  (block method (return-from method (dex-sget "Landroid/os/Vibrator;" "VIBRATION_EFFECT_SUPPORT_NO" "I"))))
(defjava "Landroid/os/Vibrator;" "areAllPrimitivesSupported" "([I)Z" :ret :jboolean :args
  ((primitive-ids :jarray))
  :access (:public :varargs)
  (block method (return-from method 0)))
(defjava-class "Landroid/os/VibratorManager;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/os/VibratorManager.java")
(defjava "Landroid/os/VibratorManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/VibratorManager;" "getVibratorIds" "()[I" :ret :jarray :args
  ()
  :access (:public :abstract))
(defjava "Landroid/os/VibratorManager;" "getVibrator" "(I)Landroid/os/Vibrator;" :ret :jobject :args
  ((vibrator-id :jint))
  :access (:public :abstract))
(defjava "Landroid/os/VibratorManager;" "getDefaultVibrator" "()Landroid/os/Vibrator;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/os/VibratorManager;" "cancel" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Landroid/os/VibratorManager;" "vibrate" "(Landroid/os/CombinedVibration;)V" :ret :void :args
  ((effect :jobject))
  :access (:public :final)
  (block method))
(defjava "Landroid/os/VibratorManager;" "none" "(Landroid/os/Vibrator;)Landroid/os/VibratorManager;" :ret
  :jobject :args
  ((default-vibrator :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/VibratorManager$1;")))
        (dex-invoke-direct %new-1 "Landroid/os/VibratorManager$1;" "<init>" "(Landroid/os/Vibrator;)V"
          default-vibrator)
        %new-1))))
(defjava-class "Landroid/os/VibratorManager$1;" :super "Landroid/os/VibratorManager;" :source
  "android/os/VibratorManager.java")
(defjava-field "Landroid/os/VibratorManager$1;" "val$defaultVibrator" "Landroid/os/Vibrator;" :type :jobject
  :access (:final :synthetic))
(defjava "Landroid/os/VibratorManager$1;" "<init>" "(Landroid/os/Vibrator;)V" :ret :void :args
  ((default-vibrator :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/os/VibratorManager$1;" "val$defaultVibrator" "Landroid/os/Vibrator;"
      default-vibrator)
    (dex-invoke-direct this "Landroid/os/VibratorManager;" "<init>" "()V")))
(defjava "Landroid/os/VibratorManager$1;" "getVibratorIds" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method (dex-new-array "[I" 0))))
(defjava "Landroid/os/VibratorManager$1;" "getVibrator" "(I)Landroid/os/Vibrator;" :ret :jobject :args
  ((vibrator-id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/os/VibratorManager$1;" "val$defaultVibrator" "Landroid/os/Vibrator;"))))
(defjava "Landroid/os/VibratorManager$1;" "getDefaultVibrator" "()Landroid/os/Vibrator;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/os/VibratorManager$1;" "val$defaultVibrator" "Landroid/os/Vibrator;"))))
(defjava "Landroid/os/VibratorManager$1;" "cancel" "()V" :ret :void :args () :access (:public) (block method))
(defjava-class "Landroid/os/WorkSource;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/os/WorkSource.java")
(defjava-field "Landroid/os/WorkSource;" "uids" "[I" :type :jarray :access (:private))
(defjava-field "Landroid/os/WorkSource;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/os/WorkSource;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/WorkSource;" "uids" "[I" (dex-new-array "[I" 0))))
(defjava "Landroid/os/WorkSource;" "<init>" "(Landroid/os/WorkSource;)V" :ret :void :args
  ((orig :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/os/WorkSource;" "uids" "[I" (dex-new-array "[I" 0))
    (when
      (dex-if-nez orig)
      (dex-iput-object this "Landroid/os/WorkSource;" "uids" "[I"
        (dex-check-cast "[I"
          (dex-invoke-virtual
            (dex-iget-object orig "Landroid/os/WorkSource;" "uids" "[I")
            "[I"
            "clone"
            "()Ljava/lang/Object;"))))))
(defjava "Landroid/os/WorkSource;" "size" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-array-length (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I")))))
(defjava "Landroid/os/WorkSource;" "clear" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-iput-object this "Landroid/os/WorkSource;" "uids" "[I" (dex-new-array "[I" 0))))
(defjava "Landroid/os/WorkSource;" "isEmpty" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i (dex-if-eqz (dex-array-length (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I")))))))
(defjava "Landroid/os/WorkSource;" "add" "(Landroid/os/WorkSource;)Z" :ret :jboolean :args
  ((other :jobject))
  :access (:public)
  (block method
    (let
      ((changed 0))
      (let
        ((%array-3 (dex-iget-object other "Landroid/os/WorkSource;" "uids" "[I")) (%i-4 0) (u 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
            (setq u (dex-aget %array-3 %i-4))
            (block continue-2
              (setq changed
                (dex-or-int changed (dex-invoke-direct this "Landroid/os/WorkSource;" "addUid" "(I)Z" u))))
            (setq %i-4 (dex-add-int %i-4 1)))))
      (return-from method changed))))
(defjava "Landroid/os/WorkSource;" "addUid" "(I)Z" :ret :jboolean :args
  ((uid :jint))
  :access (:private)
  (block method
    (when
      (dex-if-gez
        (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([II)I"
          (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I")
          uid))
      (return-from method 0))
    (dex-iput-object this "Landroid/os/WorkSource;" "uids" "[I"
      (dex-invoke-static "Ljava/util/Arrays;" "copyOf" "([II)[I"
        (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I")
        (dex-add-int (dex-array-length (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I")) 1)))
    (let*
      ((%array-1 (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I"))
        (%index-2
          (dex-sub-int (dex-array-length (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I")) 1)))
      (dex-aput %array-1 %index-2 uid))
    (dex-invoke-static "Ljava/util/Arrays;" "sort" "([I)V"
      (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I"))
    (return-from method 1)))
(defjava "Landroid/os/WorkSource;" "remove" "(Landroid/os/WorkSource;)Z" :ret :jboolean :args
  ((other :jobject))
  :access (:public)
  (block method
    (let
      ((kept (dex-invoke-interface (dex-invoke-interface (dex-invoke-static "Ljava/util/Arrays;" "stream" "([I)Ljava/util/stream/IntStream;" (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I")) "Ljava/util/stream/IntStream;" "filter" "(Ljava/util/function/IntPredicate;)Ljava/util/stream/IntStream;" (dex-invoke-custom "Ljava/util/function/IntPredicate;" "test" "(I)Z" (:invoke-static "Landroid/os/WorkSource;" "lambda$remove$0" "(Landroid/os/WorkSource;I)Z") other)) "Ljava/util/stream/IntStream;" "toArray" "()[I")))
      (let
        ((changed (b2i (dex-if-ne (dex-array-length kept) (dex-array-length (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I"))))))
        (dex-iput-object this "Landroid/os/WorkSource;" "uids" "[I" kept)
        (return-from method changed)))))
(defjava "Landroid/os/WorkSource;" "set" "(Landroid/os/WorkSource;)V" :ret :void :args
  ((other :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/os/WorkSource;" "uids" "[I"
      (if
        (dex-if-nez other)
        (dex-check-cast "[I"
          (dex-invoke-virtual
            (dex-iget-object other "Landroid/os/WorkSource;" "uids" "[I")
            "[I"
            "clone"
            "()Ljava/lang/Object;"))
        (dex-new-array "[I" 0)))))
(defjava "Landroid/os/WorkSource;" "diff" "(Landroid/os/WorkSource;)Z" :ret :jboolean :args
  ((other :jobject))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (not
          (dex-if-nez
            (dex-invoke-static "Ljava/util/Arrays;" "equals" "([I[I)Z"
              (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I")
              (dex-iget-object other "Landroid/os/WorkSource;" "uids" "[I"))))))))
(defjava "Landroid/os/WorkSource;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((w 0))
    (block method
      (return-from method
        (b2i
          (and
            (let
              ((%object-1 o))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/os/WorkSource;"))
                (progn (setq w (dex-check-cast "Landroid/os/WorkSource;" %object-1)) t)))
            (dex-if-nez
              (dex-invoke-static "Ljava/util/Arrays;" "equals" "([I[I)Z"
                (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I")
                (dex-iget-object w "Landroid/os/WorkSource;" "uids" "[I")))))))))
(defjava "Landroid/os/WorkSource;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Arrays;" "hashCode" "([I)I"
        (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I")))))
(defjava "Landroid/os/WorkSource;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "WorkSource{"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-static "Ljava/util/Arrays;" "toString" "([I)Ljava/lang/String;"
            (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/os/WorkSource;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/WorkSource;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeIntArray" "([I)V"
      (dex-iget-object this "Landroid/os/WorkSource;" "uids" "[I"))))
(defjava "Landroid/os/WorkSource;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/WorkSource;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/WorkSource$1;")))
        (dex-invoke-direct %new-1 "Landroid/os/WorkSource$1;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/WorkSource;" "lambda$remove$0" "(Landroid/os/WorkSource;I)Z" :ret :jboolean :args
  ((other :jobject) (u :jint))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (b2i
        (dex-if-ltz
          (dex-invoke-static "Ljava/util/Arrays;" "binarySearch" "([II)I"
            (dex-iget-object other "Landroid/os/WorkSource;" "uids" "[I")
            u))))))
(defjava-class "Landroid/os/WorkSource$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/WorkSource.java")
(defjava "Landroid/os/WorkSource$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/WorkSource$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/os/WorkSource;" :ret
  :jobject :args
  ((in :jobject))
  :access (:public)
  (block method
    (let
      ((w (let ((%new-1 (dex-new-instance "Landroid/os/WorkSource;"))) (dex-invoke-direct %new-1 "Landroid/os/WorkSource;" "<init>" "()V") %new-1)))
      (let
        ((u (dex-invoke-virtual in "Landroid/os/Parcel;" "createIntArray" "()[I")))
        (when (dex-if-nez u) (dex-iput-object w "Landroid/os/WorkSource;" "uids" "[I" u))
        (return-from method w)))))
(defjava "Landroid/os/WorkSource$1;" "newArray" "(I)[Landroid/os/WorkSource;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/WorkSource;" size))))
(defjava-class "Landroid/os/ext/SdkExtensions;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/ext/SdkExtensions.java")
(defjava-field "Landroid/os/ext/SdkExtensions;" "AD_SERVICES" "I" :type :jint :access
  (:public :static :final)
  :value 1000000)
(defjava "Landroid/os/ext/SdkExtensions;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/ext/SdkExtensions;" "getExtensionVersion" "(I)I" :ret :jint :args
  ((extension :jint))
  :access (:public :static)
  (block method
    (when
      (dex-if-lt extension 30)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "not a valid extension: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                extension)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (return-from method 0)))
(defjava "Landroid/os/ext/SdkExtensions;" "getAllExtensionVersions" "()Ljava/util/Map;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method (dex-invoke-static "Ljava/util/Collections;" "emptyMap" "()Ljava/util/Map;"))))
(defjava-class "Landroid/os/storage/StorageManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/os/storage/StorageManager.java")
(defjava-field "Landroid/os/storage/StorageManager;" "UUID_DEFAULT" "Ljava/util/UUID;" :type :jobject :access
  (:public :static :final))
(defjava-field "Landroid/os/storage/StorageManager;" "ACTION_MANAGE_STORAGE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.os.storage.action.MANAGE_STORAGE"))
(defjava-field "Landroid/os/storage/StorageManager;" "PRIMARY" "Landroid/os/storage/StorageVolume;" :type
  :jobject :access
  (:private :static :final))
(defjava "Landroid/os/storage/StorageManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/storage/StorageManager;" "getPrimaryStorageVolume" "()Landroid/os/storage/StorageVolume;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Landroid/os/storage/StorageManager;" "PRIMARY" "Landroid/os/storage/StorageVolume;"))))
(defjava "Landroid/os/storage/StorageManager;" "getStorageVolumes" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((l (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (dex-invoke-interface l "Ljava/util/List;" "add" "(Ljava/lang/Object;)Z"
        (dex-sget-object "Landroid/os/storage/StorageManager;" "PRIMARY" "Landroid/os/storage/StorageVolume;"))
      (return-from method l))))
(defjava "Landroid/os/storage/StorageManager;" "getStorageVolume"
  "(Ljava/io/File;)Landroid/os/storage/StorageVolume;"
  :ret :jobject
  :args ((file :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Landroid/os/storage/StorageManager;" "PRIMARY" "Landroid/os/storage/StorageVolume;"))))
(defjava "Landroid/os/storage/StorageManager;" "getStorageVolume"
  "(Landroid/net/Uri;)Landroid/os/storage/StorageVolume;"
  :ret :jobject
  :args ((uri :jobject))
  :access (:public)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-const-string "media")
            "Ljava/lang/String;"
            "equals"
            "(Ljava/lang/Object;)Z"
            (dex-invoke-virtual uri "Landroid/net/Uri;" "getAuthority" "()Ljava/lang/String;"))))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Unknown volume for "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                uri)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (return-from method
      (dex-sget-object "Landroid/os/storage/StorageManager;" "PRIMARY" "Landroid/os/storage/StorageVolume;"))))
(defjava "Landroid/os/storage/StorageManager;" "getUuidForPath" "(Ljava/io/File;)Ljava/util/UUID;" :ret
  :jobject :args
  ((path :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-sget-object "Landroid/os/storage/StorageManager;" "UUID_DEFAULT" "Ljava/util/UUID;"))))
(defjava "Landroid/os/storage/StorageManager;" "getAllocatableBytes" "(Ljava/util/UUID;)J" :ret :jlong :args
  ((storage-uuid :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-static "Landroid/os/Environment;" "getDataDirectory" "()Ljava/io/File;")
        "Ljava/io/File;"
        "getUsableSpace"
        "()J"))))
(defjava "Landroid/os/storage/StorageManager;" "allocateBytes" "(Ljava/util/UUID;J)V" :ret :void :args
  ((storage-uuid :jobject) (bytes :jlong))
  :access (:public)
  (block method))
(defjava "Landroid/os/storage/StorageManager;" "getCacheQuotaBytes" "(Ljava/util/UUID;)J" :ret :jlong :args
  ((storage-uuid :jobject))
  :access (:public)
  (block method
    (return-from method (dex-mul-long (dex-mul-long 64 (dex-int-to-long 1024)) (dex-int-to-long 1024)))))
(defjava "Landroid/os/storage/StorageManager;" "isEncrypted" "(Ljava/io/File;)Z" :ret :jboolean :args
  ((file :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/storage/StorageManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/storage/StorageManager;" "UUID_DEFAULT" "Ljava/util/UUID;"
      (dex-invoke-static "Ljava/util/UUID;" "fromString" "(Ljava/lang/String;)Ljava/util/UUID;"
        (dex-const-string "41217664-9172-527a-b3d5-edabb50a7d69")))
    (dex-sput-object "Landroid/os/storage/StorageManager;" "PRIMARY" "Landroid/os/storage/StorageVolume;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/storage/StorageVolume;")))
        (dex-invoke-direct %new-1 "Landroid/os/storage/StorageVolume;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/storage/StorageVolume;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/os/storage/StorageVolume.java")
(defjava-field "Landroid/os/storage/StorageVolume;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/os/storage/StorageVolume;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/storage/StorageVolume;" "getDirectory" "()Ljava/io/File;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/Environment;" "getExternalStorageDirectory" "()Ljava/io/File;"))))
(defjava "Landroid/os/storage/StorageVolume;" "getDescription" "(Landroid/content/Context;)Ljava/lang/String;"
  :ret :jstring
  :args ((context :jobject))
  :access (:public)
  (block method (return-from method (dex-const-string "Internal shared storage"))))
(defjava "Landroid/os/storage/StorageVolume;" "isPrimary" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/storage/StorageVolume;" "isRemovable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/storage/StorageVolume;" "isEmulated" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/storage/StorageVolume;" "getUuid" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/storage/StorageVolume;" "getMediaStoreVolumeName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method (return-from method (dex-const-string "external_primary"))))
(defjava "Landroid/os/storage/StorageVolume;" "getState" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget-object "Landroid/os/Environment;" "MEDIA_MOUNTED" "Ljava/lang/String;"))))
(defjava "Landroid/os/storage/StorageVolume;" "createOpenDocumentTreeIntent" "()Landroid/content/Intent;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/Intent;")))
        (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "android.intent.action.OPEN_DOCUMENT_TREE"))
        %new-1))))
(defjava "Landroid/os/storage/StorageVolume;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (block method
    (return-from method (b2i (dex-if-nez (dex-instance-of o "Landroid/os/storage/StorageVolume;"))))))
(defjava "Landroid/os/storage/StorageVolume;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/os/storage/StorageVolume;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/os/storage/StorageVolume;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/os/storage/StorageVolume;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/os/storage/StorageVolume;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/storage/StorageVolume$1;")))
        (dex-invoke-direct %new-1 "Landroid/os/storage/StorageVolume$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/os/storage/StorageVolume$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/os/storage/StorageVolume.java")
(defjava "Landroid/os/storage/StorageVolume$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/os/storage/StorageVolume$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/os/storage/StorageVolume;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/storage/StorageVolume;")))
        (dex-invoke-direct %new-1 "Landroid/os/storage/StorageVolume;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/os/storage/StorageVolume$1;" "newArray" "(I)[Landroid/os/storage/StorageVolume;" :ret
  :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/os/storage/StorageVolume;" size))))
(defjava-class "Landroid/os/AsyncTask$1;" :foreign 1)
(defjava-todo "Landroid/os/AsyncTask$1;" "get" "()Ljava/lang/Object;" :ret :jobject :args ())
