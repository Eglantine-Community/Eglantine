;;;; android-window.lisp - Java classes of android-window, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/window/BackEvent;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/window/BackEvent.java")
(defjava-field "Landroid/window/BackEvent;" "EDGE_LEFT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/window/BackEvent;" "EDGE_RIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/window/BackEvent;" "EDGE_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/window/BackEvent;" "x" "F" :type :jfloat :access (:private :final))
(defjava-field "Landroid/window/BackEvent;" "y" "F" :type :jfloat :access (:private :final))
(defjava-field "Landroid/window/BackEvent;" "progress" "F" :type :jfloat :access (:private :final))
(defjava-field "Landroid/window/BackEvent;" "edge" "I" :type :jint :access (:private :final))
(defjava "Landroid/window/BackEvent;" "<init>" "(FFFI)V" :ret :void :args
  ((touch-x :jfloat) (touch-y :jfloat) (progress :jfloat) (swipe-edge :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/window/BackEvent;" "x" "F" touch-x)
    (dex-iput this "Landroid/window/BackEvent;" "y" "F" touch-y)
    (dex-iput this "Landroid/window/BackEvent;" "progress" "F" progress)
    (dex-iput this "Landroid/window/BackEvent;" "edge" "I" swipe-edge)))
(defjava "Landroid/window/BackEvent;" "getTouchX" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/window/BackEvent;" "x" "F"))))
(defjava "Landroid/window/BackEvent;" "getTouchY" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/window/BackEvent;" "y" "F"))))
(defjava "Landroid/window/BackEvent;" "getProgress" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/window/BackEvent;" "progress" "F"))))
(defjava "Landroid/window/BackEvent;" "getSwipeEdge" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/window/BackEvent;" "edge" "I"))))
(defjava-class "Landroid/window/OnBackAnimationCallback;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/window/OnBackInvokedCallback;")
  :access (:public :abstract :interface)
  :source "android/window/OnBackAnimationCallback.java")
(defjava "Landroid/window/OnBackAnimationCallback;" "onBackStarted" "(Landroid/window/BackEvent;)V" :ret :void
  :args ((back-event :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/window/OnBackAnimationCallback;" "onBackProgressed" "(Landroid/window/BackEvent;)V" :ret
  :void :args
  ((back-event :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/window/OnBackAnimationCallback;" "onBackCancelled" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/window/OnBackInvokedCallback;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/window/OnBackInvokedCallback.java")
(defjava "Landroid/window/OnBackInvokedCallback;" "onBackInvoked" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/window/OnBackInvokedDispatcher;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/window/OnBackInvokedDispatcher.java")
(defjava-field "Landroid/window/OnBackInvokedDispatcher;" "PRIORITY_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/window/OnBackInvokedDispatcher;" "PRIORITY_OVERLAY" "I" :type :jint :access
  (:public :static :final)
  :value 1000000)
(defjava-field "Landroid/window/OnBackInvokedDispatcher;" "PRIORITY_SYSTEM_NAVIGATION_OBSERVER" "I" :type :jint
  :access (:public :static :final)
  :value -2)
(defjava "Landroid/window/OnBackInvokedDispatcher;" "registerOnBackInvokedCallback"
  "(ILandroid/window/OnBackInvokedCallback;)V"
  :ret :void
  :args ((priority :jint) (callback :jobject))
  :access (:public :abstract))
(defjava "Landroid/window/OnBackInvokedDispatcher;" "unregisterOnBackInvokedCallback"
  "(Landroid/window/OnBackInvokedCallback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/window/OnBackInvokedDispatcher$Default;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/window/OnBackInvokedDispatcher;")
  :access (:public :static :final)
  :source "android/window/OnBackInvokedDispatcher.java"
  :outer "Landroid/window/OnBackInvokedDispatcher;")
(defjava-field "Landroid/window/OnBackInvokedDispatcher$Default;" "callbacks" "Ljava/util/ArrayList;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/window/OnBackInvokedDispatcher$Default;" "fallback" "Ljava/lang/Runnable;" :type
  :jobject :access
  (:private))
(defjava "Landroid/window/OnBackInvokedDispatcher$Default;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/window/OnBackInvokedDispatcher$Default;" "callbacks"
      "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/window/OnBackInvokedDispatcher$Default;" "setFallback" "(Ljava/lang/Runnable;)V" :ret :void
  :args ((fallback :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/window/OnBackInvokedDispatcher$Default;" "fallback" "Ljava/lang/Runnable;"
      fallback)))
(defjava "Landroid/window/OnBackInvokedDispatcher$Default;" "registerOnBackInvokedCallback"
  "(ILandroid/window/OnBackInvokedCallback;)V"
  :ret :void
  :args ((priority :jint) (callback :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual this "Landroid/window/OnBackInvokedDispatcher$Default;"
      "unregisterOnBackInvokedCallback"
      "(Landroid/window/OnBackInvokedCallback;)V"
      callback)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/window/OnBackInvokedDispatcher$Default;" "callbacks"
        "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (let
        ((%array-1 (dex-new-array "[Ljava/lang/Object;" 2)))
        (dex-aput-object %array-1 0
          (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" priority))
        (dex-aput-object %array-1 1 callback)
        %array-1))))
(defjava "Landroid/window/OnBackInvokedDispatcher$Default;" "unregisterOnBackInvokedCallback"
  "(Landroid/window/OnBackInvokedCallback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public :synchronized)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/window/OnBackInvokedDispatcher$Default;" "callbacks"
        "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "removeIf"
      "(Ljava/util/function/Predicate;)Z"
      (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
        (:invoke-static "Landroid/window/OnBackInvokedDispatcher$Default;"
          "lambda$unregisterOnBackInvokedCallback$0"
          "(Landroid/window/OnBackInvokedCallback;[Ljava/lang/Object;)Z")
        callback))))
(defjava "Landroid/window/OnBackInvokedDispatcher$Default;" "invoke" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((top 0))
      (let
        ((best (dex-sget "Ljava/lang/Integer;" "MIN_VALUE" "I")))
        (let
          ((%monitor-1 this))
          (dex-monitor-enter %monitor-1)
          (unwind-protect
            (let
              ((%iterator-4 (dex-invoke-virtual (dex-iget-object this "Landroid/window/OnBackInvokedDispatcher$Default;" "callbacks" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
                (c 0))
              (block break-2
                (loop
                  (unless
                    (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
                    (return-from break-2))
                  (setq c
                    (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                  (block continue-3
                    (when
                      (and
                        (dex-if-ge
                          (dex-invoke-virtual
                            (dex-check-cast "Ljava/lang/Integer;" (dex-aget-object c 0))
                            "Ljava/lang/Integer;"
                            "intValue"
                            "()I")
                          best)
                        (dex-if-gez
                          (dex-invoke-virtual
                            (dex-check-cast "Ljava/lang/Integer;" (dex-aget-object c 0))
                            "Ljava/lang/Integer;"
                            "intValue"
                            "()I")))
                      (progn
                        (setq best
                          (dex-invoke-virtual
                            (dex-check-cast "Ljava/lang/Integer;" (dex-aget-object c 0))
                            "Ljava/lang/Integer;"
                            "intValue"
                            "()I"))
                        (setq top
                          (dex-check-cast "Landroid/window/OnBackInvokedCallback;" (dex-aget-object c 1)))))))))
            (dex-monitor-exit %monitor-1)))
        (when
          (dex-if-nez top)
          (progn
            (dex-invoke-interface top "Landroid/window/OnBackInvokedCallback;" "onBackInvoked" "()V")
            (return-from method 1)))
        (when
          (dex-if-nez
            (dex-iget-object this "Landroid/window/OnBackInvokedDispatcher$Default;" "fallback"
              "Ljava/lang/Runnable;"))
          (progn
            (dex-invoke-interface
              (dex-iget-object this "Landroid/window/OnBackInvokedDispatcher$Default;" "fallback"
                "Ljava/lang/Runnable;")
              "Ljava/lang/Runnable;"
              "run"
              "()V")
            (return-from method 1)))
        (return-from method 0)))))
(defjava "Landroid/window/OnBackInvokedDispatcher$Default;" "lambda$unregisterOnBackInvokedCallback$0"
  "(Landroid/window/OnBackInvokedCallback;[Ljava/lang/Object;)Z"
  :ret :jboolean
  :args ((callback :jobject) (c :jarray))
  :access (:private :static :synthetic)
  (block method (return-from method (b2i (dex-if-eq (dex-aget-object c 1) callback)))))
