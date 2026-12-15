;;;; android-transition.lisp - Java classes of android-transition, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/transition/AutoTransition;" :super "Landroid/transition/TransitionSet;" :access
  (:public)
  :source "android/transition/AutoTransition.java")
(defjava "Landroid/transition/AutoTransition;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/TransitionSet;" "<init>" "()V")
    (dex-invoke-direct this "Landroid/transition/AutoTransition;" "init" "()V")))
(defjava "Landroid/transition/AutoTransition;" "<init>"
  "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
  :ret :void
  :args ((context :jobject) (attrs :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/TransitionSet;" "<init>"
      "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
      context
      attrs)
    (dex-invoke-direct this "Landroid/transition/AutoTransition;" "init" "()V")))
(defjava "Landroid/transition/AutoTransition;" "init" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (dex-invoke-virtual this "Landroid/transition/AutoTransition;" "setOrdering"
      "(I)Landroid/transition/TransitionSet;"
      (dex-sget "Landroid/transition/TransitionSet;" "ORDERING_SEQUENTIAL" "I"))
    (dex-invoke-virtual
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/transition/AutoTransition;" "addTransition"
          "(Landroid/transition/Transition;)Landroid/transition/TransitionSet;"
          (let
            ((%new-3 (dex-new-instance "Landroid/transition/Fade;")))
            (dex-invoke-direct %new-3 "Landroid/transition/Fade;" "<init>" "(I)V"
              (dex-sget "Landroid/transition/Fade;" "OUT" "I"))
            %new-3))
        "Landroid/transition/TransitionSet;"
        "addTransition"
        "(Landroid/transition/Transition;)Landroid/transition/TransitionSet;"
        (let
          ((%new-2 (dex-new-instance "Landroid/transition/ChangeBounds;")))
          (dex-invoke-direct %new-2 "Landroid/transition/ChangeBounds;" "<init>" "()V")
          %new-2))
      "Landroid/transition/TransitionSet;"
      "addTransition"
      "(Landroid/transition/Transition;)Landroid/transition/TransitionSet;"
      (let
        ((%new-1 (dex-new-instance "Landroid/transition/Fade;")))
        (dex-invoke-direct %new-1 "Landroid/transition/Fade;" "<init>" "(I)V"
          (dex-sget "Landroid/transition/Fade;" "IN" "I"))
        %new-1))))
(defjava-class "Landroid/transition/ChangeBounds;" :super "Landroid/transition/Transition;" :access
  (:public)
  :source "android/transition/ChangeBounds.java")
(defjava-field "Landroid/transition/ChangeBounds;" "resizeClip" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/transition/ChangeBounds;" "reparent" "Z" :type :jboolean :access (:private))
(defjava "Landroid/transition/ChangeBounds;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/transition/Transition;" "<init>" "()V")))
(defjava "Landroid/transition/ChangeBounds;" "<init>" "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
  :ret :void
  :args ((context :jobject) (attrs :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/Transition;" "<init>"
      "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
      context
      attrs)))
(defjava "Landroid/transition/ChangeBounds;" "setResizeClip" "(Z)V" :ret :void :args
  ((resize-clip :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/transition/ChangeBounds;" "resizeClip" "Z" resize-clip)))
(defjava "Landroid/transition/ChangeBounds;" "getResizeClip" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/transition/ChangeBounds;" "resizeClip" "Z"))))
(defjava "Landroid/transition/ChangeBounds;" "setReparent" "(Z)V" :ret :void :args
  ((reparent :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/transition/ChangeBounds;" "reparent" "Z" reparent)))
(defjava "Landroid/transition/ChangeBounds;" "getTransitionProperties" "()[Ljava/lang/String;" :ret :jarray
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%array-1 (dex-new-array "[Ljava/lang/String;" 5)))
        (dex-aput-object %array-1 0 (dex-const-string "android:changeBounds:bounds"))
        (dex-aput-object %array-1 1 (dex-const-string "android:changeBounds:clip"))
        (dex-aput-object %array-1 2 (dex-const-string "android:changeBounds:parent"))
        (dex-aput-object %array-1 3 (dex-const-string "android:changeBounds:windowX"))
        (dex-aput-object %array-1 4 (dex-const-string "android:changeBounds:windowY"))
        %array-1))))
(defjava-class "Landroid/transition/Fade;" :super "Landroid/transition/Visibility;" :access
  (:public)
  :source "android/transition/Fade.java")
(defjava-field "Landroid/transition/Fade;" "IN" "I" :type :jint :access (:public :static :final) :value 1)
(defjava-field "Landroid/transition/Fade;" "OUT" "I" :type :jint :access (:public :static :final) :value 2)
(defjava "Landroid/transition/Fade;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/transition/Visibility;" "<init>" "()V")))
(defjava "Landroid/transition/Fade;" "<init>" "(I)V" :ret :void :args
  ((fading-mode :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/Visibility;" "<init>" "()V")
    (dex-invoke-virtual this "Landroid/transition/Fade;" "setMode" "(I)V" fading-mode)))
(defjava "Landroid/transition/Fade;" "<init>" "(Landroid/content/Context;Landroid/util/AttributeSet;)V" :ret
  :void :args
  ((context :jobject) (attrs :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/Visibility;" "<init>"
      "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
      context
      attrs)))
(defjava-class "Landroid/transition/Scene;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/transition/Scene.java")
(defjava-field "Landroid/transition/Scene;" "sceneRoot" "Landroid/view/ViewGroup;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/transition/Scene;" "layoutId" "I" :type :jint :access (:private))
(defjava-field "Landroid/transition/Scene;" "context" "Landroid/content/Context;" :type :jobject :access
  (:private))
(defjava-field "Landroid/transition/Scene;" "layout" "Landroid/view/View;" :type :jobject :access (:private))
(defjava-field "Landroid/transition/Scene;" "enterAction" "Ljava/lang/Runnable;" :type :jobject :access
  (:private))
(defjava-field "Landroid/transition/Scene;" "exitAction" "Ljava/lang/Runnable;" :type :jobject :access
  (:private))
(defjava-field "Landroid/transition/Scene;" "scenes" "Ljava/util/WeakHashMap;" :type :jobject :access
  (:private :static :final))
(defjava "Landroid/transition/Scene;" "<init>" "(Landroid/view/ViewGroup;)V" :ret :void :args
  ((scene-root :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/transition/Scene;" "sceneRoot" "Landroid/view/ViewGroup;" scene-root)))
(defjava "Landroid/transition/Scene;" "<init>" "(Landroid/view/ViewGroup;Landroid/view/View;)V" :ret :void
  :args ((scene-root :jobject) (layout :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/transition/Scene;" "sceneRoot" "Landroid/view/ViewGroup;" scene-root)
    (dex-iput-object this "Landroid/transition/Scene;" "layout" "Landroid/view/View;" layout)))
(defjava "Landroid/transition/Scene;" "<init>" "(Landroid/view/ViewGroup;Landroid/view/ViewGroup;)V" :ret :void
  :args ((scene-root :jobject) (layout :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/Scene;" "<init>"
      "(Landroid/view/ViewGroup;Landroid/view/View;)V"
      scene-root
      layout)))
(defjava "Landroid/transition/Scene;" "<init>" "(Landroid/view/ViewGroup;ILandroid/content/Context;)V" :ret
  :void :args
  ((scene-root :jobject) (layout-id :jint) (context :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/transition/Scene;" "sceneRoot" "Landroid/view/ViewGroup;" scene-root)
    (dex-iput this "Landroid/transition/Scene;" "layoutId" "I" layout-id)
    (dex-iput-object this "Landroid/transition/Scene;" "context" "Landroid/content/Context;" context)))
(defjava "Landroid/transition/Scene;" "getSceneForLayout"
  "(Landroid/view/ViewGroup;ILandroid/content/Context;)Landroid/transition/Scene;"
  :ret :jobject
  :args ((scene-root :jobject) (layout-id :jint) (context :jobject))
  :access (:public :static)
  (block method
    (let
      ((list (dex-check-cast "Landroid/util/SparseArray;" (dex-invoke-virtual (dex-sget-object "Landroid/transition/Scene;" "scenes" "Ljava/util/WeakHashMap;") "Ljava/util/WeakHashMap;" "computeIfAbsent" "(Ljava/lang/Object;Ljava/util/function/Function;)Ljava/lang/Object;" scene-root (dex-invoke-custom "Ljava/util/function/Function;" "apply" "(Ljava/lang/Object;)Ljava/lang/Object;" (:invoke-static "Landroid/transition/Scene;" "lambda$getSceneForLayout$0" "(Landroid/view/ViewGroup;)Landroid/util/SparseArray;"))))))
      (let
        ((scene (dex-check-cast "Landroid/transition/Scene;" (dex-invoke-virtual list "Landroid/util/SparseArray;" "get" "(I)Ljava/lang/Object;" layout-id))))
        (when
          (dex-if-eqz scene)
          (progn
            (setq scene
              (let
                ((%new-1 (dex-new-instance "Landroid/transition/Scene;")))
                (dex-invoke-direct %new-1 "Landroid/transition/Scene;" "<init>"
                  "(Landroid/view/ViewGroup;ILandroid/content/Context;)V"
                  scene-root
                  layout-id
                  context)
                %new-1))
            (dex-invoke-virtual list "Landroid/util/SparseArray;" "put" "(ILjava/lang/Object;)V" layout-id
              scene)))
        (return-from method scene)))))
(defjava "Landroid/transition/Scene;" "getSceneRoot" "()Landroid/view/ViewGroup;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/transition/Scene;" "sceneRoot" "Landroid/view/ViewGroup;"))))
(defjava "Landroid/transition/Scene;" "enter" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (or
        (dex-if-gtz (dex-iget this "Landroid/transition/Scene;" "layoutId" "I"))
        (dex-if-nez (dex-iget-object this "Landroid/transition/Scene;" "layout" "Landroid/view/View;")))
      (progn
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/transition/Scene;" "sceneRoot" "Landroid/view/ViewGroup;")
          "Landroid/view/ViewGroup;"
          "removeAllViews"
          "()V")
        (if
          (dex-if-gtz (dex-iget this "Landroid/transition/Scene;" "layoutId" "I"))
          (dex-invoke-virtual
            (dex-invoke-static "Landroid/view/LayoutInflater;" "from"
              "(Landroid/content/Context;)Landroid/view/LayoutInflater;"
              (dex-iget-object this "Landroid/transition/Scene;" "context" "Landroid/content/Context;"))
            "Landroid/view/LayoutInflater;"
            "inflate"
            "(ILandroid/view/ViewGroup;)Landroid/view/View;"
            (dex-iget this "Landroid/transition/Scene;" "layoutId" "I")
            (dex-iget-object this "Landroid/transition/Scene;" "sceneRoot" "Landroid/view/ViewGroup;"))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/transition/Scene;" "sceneRoot" "Landroid/view/ViewGroup;")
            "Landroid/view/ViewGroup;"
            "addView"
            "(Landroid/view/View;)V"
            (dex-iget-object this "Landroid/transition/Scene;" "layout" "Landroid/view/View;")))))
    (when
      (dex-if-nez (dex-iget-object this "Landroid/transition/Scene;" "enterAction" "Ljava/lang/Runnable;"))
      (dex-invoke-interface
        (dex-iget-object this "Landroid/transition/Scene;" "enterAction" "Ljava/lang/Runnable;")
        "Ljava/lang/Runnable;"
        "run"
        "()V"))))
(defjava "Landroid/transition/Scene;" "exit" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/transition/Scene;" "exitAction" "Ljava/lang/Runnable;"))
      (dex-invoke-interface
        (dex-iget-object this "Landroid/transition/Scene;" "exitAction" "Ljava/lang/Runnable;")
        "Ljava/lang/Runnable;"
        "run"
        "()V"))))
(defjava "Landroid/transition/Scene;" "setEnterAction" "(Ljava/lang/Runnable;)V" :ret :void :args
  ((action :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/transition/Scene;" "enterAction" "Ljava/lang/Runnable;" action)))
(defjava "Landroid/transition/Scene;" "setExitAction" "(Ljava/lang/Runnable;)V" :ret :void :args
  ((action :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/transition/Scene;" "exitAction" "Ljava/lang/Runnable;" action)))
(defjava "Landroid/transition/Scene;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/transition/Scene;" "scenes" "Ljava/util/WeakHashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/WeakHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/WeakHashMap;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/transition/Scene;" "lambda$getSceneForLayout$0"
  "(Landroid/view/ViewGroup;)Landroid/util/SparseArray;"
  :ret :jobject
  :args ((r :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/util/SparseArray;")))
        (dex-invoke-direct %new-1 "Landroid/util/SparseArray;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/transition/Slide;" :super "Landroid/transition/Visibility;" :access
  (:public)
  :source "android/transition/Slide.java")
(defjava-field "Landroid/transition/Slide;" "slideEdge" "I" :type :jint :access (:private))
(defjava "Landroid/transition/Slide;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/Visibility;" "<init>" "()V")
    (dex-iput this "Landroid/transition/Slide;" "slideEdge" "I"
      (dex-sget "Landroid/view/Gravity;" "BOTTOM" "I"))))
(defjava "Landroid/transition/Slide;" "<init>" "(I)V" :ret :void :args
  ((slide-edge :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/Visibility;" "<init>" "()V")
    (dex-iput this "Landroid/transition/Slide;" "slideEdge" "I"
      (dex-sget "Landroid/view/Gravity;" "BOTTOM" "I"))
    (dex-invoke-virtual this "Landroid/transition/Slide;" "setSlideEdge" "(I)V" slide-edge)))
(defjava "Landroid/transition/Slide;" "<init>" "(Landroid/content/Context;Landroid/util/AttributeSet;)V" :ret
  :void :args
  ((context :jobject) (attrs :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/Visibility;" "<init>"
      "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
      context
      attrs)
    (dex-iput this "Landroid/transition/Slide;" "slideEdge" "I"
      (dex-sget "Landroid/view/Gravity;" "BOTTOM" "I"))))
(defjava "Landroid/transition/Slide;" "setSlideEdge" "(I)V" :ret :void :args
  ((slide-edge :jint))
  :access (:public)
  (block method
    (block break-1
      (let
        ((%switch-2 slide-edge))
        (tagbody
          (dex-sparse-switch %switch-2 ((3 48 5 80 8388611 8388613) case-3) (:default case-4))
          case-3
          (dex-iput this "Landroid/transition/Slide;" "slideEdge" "I" slide-edge)
          (return-from break-1)
          case-4
          (dex-throw
            (let
              ((%new-5 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
              (dex-invoke-direct %new-5 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
                (dex-const-string "Invalid slide direction"))
              %new-5))
          (return-from break-1))))))
(defjava "Landroid/transition/Slide;" "getSlideEdge" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/transition/Slide;" "slideEdge" "I"))))
(defjava-class "Landroid/transition/Transition;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public :abstract)
  :source "android/transition/Transition.java")
(defjava-field "Landroid/transition/Transition;" "duration" "J" :type :jlong :access (:private))
(defjava-field "Landroid/transition/Transition;" "startDelay" "J" :type :jlong :access (:private))
(defjava-field "Landroid/transition/Transition;" "interpolator" "Landroid/animation/TimeInterpolator;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/transition/Transition;" "name" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/transition/Transition;" "targetIds" "Ljava/util/ArrayList;" :type :jobject :access
  (:private))
(defjava-field "Landroid/transition/Transition;" "targets" "Ljava/util/ArrayList;" :type :jobject :access
  (:private))
(defjava-field "Landroid/transition/Transition;" "targetNames" "Ljava/util/ArrayList;" :type :jobject :access
  (:private))
(defjava-field "Landroid/transition/Transition;" "targetTypes" "Ljava/util/ArrayList;" :type :jobject :access
  (:private))
(defjava-field "Landroid/transition/Transition;" "listeners" "Ljava/util/ArrayList;" :type :jobject)
(defjava-field "Landroid/transition/Transition;" "epicenterCallback"
  "Landroid/transition/Transition$EpicenterCallback;"
  :type :jobject
  :access (:private))
(defjava "Landroid/transition/Transition;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/transition/Transition;" "duration" "J" (dex-int-to-long -1))
    (dex-iput-wide this "Landroid/transition/Transition;" "startDelay" "J" (dex-int-to-long -1))
    (dex-iput-object this "Landroid/transition/Transition;" "name" "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/transition/Transition;" "getClass" "()Ljava/lang/Class;")
        "Ljava/lang/Class;"
        "getName"
        "()Ljava/lang/String;"))
    (dex-iput-object this "Landroid/transition/Transition;" "targetIds" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/transition/Transition;" "targets" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/transition/Transition;" "targetNames" "Ljava/util/ArrayList;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))
    (dex-iput-object this "Landroid/transition/Transition;" "targetTypes" "Ljava/util/ArrayList;"
      (let
        ((%new-4 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-4))
    (dex-iput-object this "Landroid/transition/Transition;" "listeners" "Ljava/util/ArrayList;"
      (let
        ((%new-5 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-5 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-5))))
(defjava "Landroid/transition/Transition;" "<init>" "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
  :ret :void
  :args ((context :jobject) (attrs :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/transition/Transition;" "duration" "J" (dex-int-to-long -1))
    (dex-iput-wide this "Landroid/transition/Transition;" "startDelay" "J" (dex-int-to-long -1))
    (dex-iput-object this "Landroid/transition/Transition;" "name" "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/transition/Transition;" "getClass" "()Ljava/lang/Class;")
        "Ljava/lang/Class;"
        "getName"
        "()Ljava/lang/String;"))
    (dex-iput-object this "Landroid/transition/Transition;" "targetIds" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/transition/Transition;" "targets" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/transition/Transition;" "targetNames" "Ljava/util/ArrayList;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))
    (dex-iput-object this "Landroid/transition/Transition;" "targetTypes" "Ljava/util/ArrayList;"
      (let
        ((%new-4 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-4))
    (dex-iput-object this "Landroid/transition/Transition;" "listeners" "Ljava/util/ArrayList;"
      (let
        ((%new-5 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-5 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-5))))
(defjava "Landroid/transition/Transition;" "setDuration" "(J)Landroid/transition/Transition;" :ret :jobject
  :args ((duration :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/transition/Transition;" "duration" "J" duration)
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "getDuration" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/transition/Transition;" "duration" "J"))))
(defjava "Landroid/transition/Transition;" "setStartDelay" "(J)Landroid/transition/Transition;" :ret :jobject
  :args ((start-delay :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/transition/Transition;" "startDelay" "J" start-delay)
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "getStartDelay" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/transition/Transition;" "startDelay" "J"))))
(defjava "Landroid/transition/Transition;" "setInterpolator"
  "(Landroid/animation/TimeInterpolator;)Landroid/transition/Transition;"
  :ret :jobject
  :args ((interpolator :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/transition/Transition;" "interpolator"
      "Landroid/animation/TimeInterpolator;"
      interpolator)
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "getInterpolator" "()Landroid/animation/TimeInterpolator;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/transition/Transition;" "interpolator"
        "Landroid/animation/TimeInterpolator;"))))
(defjava "Landroid/transition/Transition;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/transition/Transition;" "name" "Ljava/lang/String;"))))
(defjava "Landroid/transition/Transition;" "getTransitionProperties" "()[Ljava/lang/String;" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/transition/Transition;" "addTarget" "(I)Landroid/transition/Transition;" :ret :jobject :args
  ((target-id :jint))
  :access (:public)
  (block method
    (when
      (dex-if-nez target-id)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/transition/Transition;" "targetIds" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" target-id)))
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "addTarget" "(Ljava/lang/String;)Landroid/transition/Transition;"
  :ret :jobject
  :args ((target-name :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/transition/Transition;" "targetNames" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      target-name)
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "addTarget" "(Ljava/lang/Class;)Landroid/transition/Transition;"
  :ret :jobject
  :args ((target-type :jclass))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/transition/Transition;" "targetTypes" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      target-type)
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "addTarget" "(Landroid/view/View;)Landroid/transition/Transition;"
  :ret :jobject
  :args ((target :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/transition/Transition;" "targets" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      target)
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "removeTarget" "(I)Landroid/transition/Transition;" :ret :jobject
  :args ((target-id :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/transition/Transition;" "targetIds" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" target-id))
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "removeTarget" "(Ljava/lang/String;)Landroid/transition/Transition;"
  :ret :jobject
  :args ((target-name :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/transition/Transition;" "targetNames" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      target-name)
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "removeTarget" "(Ljava/lang/Class;)Landroid/transition/Transition;"
  :ret :jobject
  :args ((target :jclass))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/transition/Transition;" "targetTypes" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      target)
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "removeTarget"
  "(Landroid/view/View;)Landroid/transition/Transition;"
  :ret :jobject
  :args ((target :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/transition/Transition;" "targets" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      target)
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "excludeTarget" "(IZ)Landroid/transition/Transition;" :ret :jobject
  :args ((target-id :jint) (exclude :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/transition/Transition;" "excludeTarget"
  "(Ljava/lang/String;Z)Landroid/transition/Transition;"
  :ret :jobject
  :args ((target-name :jstring) (exclude :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/transition/Transition;" "excludeTarget"
  "(Landroid/view/View;Z)Landroid/transition/Transition;"
  :ret :jobject
  :args ((target :jobject) (exclude :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/transition/Transition;" "excludeTarget"
  "(Ljava/lang/Class;Z)Landroid/transition/Transition;"
  :ret :jobject
  :args ((type :jclass) (exclude :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/transition/Transition;" "excludeChildren" "(IZ)Landroid/transition/Transition;" :ret
  :jobject :args
  ((target-id :jint) (exclude :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/transition/Transition;" "excludeChildren"
  "(Landroid/view/View;Z)Landroid/transition/Transition;"
  :ret :jobject
  :args ((target :jobject) (exclude :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/transition/Transition;" "excludeChildren"
  "(Ljava/lang/Class;Z)Landroid/transition/Transition;"
  :ret :jobject
  :args ((type :jclass) (exclude :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/transition/Transition;" "getTargetIds" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/transition/Transition;" "targetIds" "Ljava/util/ArrayList;"))))
(defjava "Landroid/transition/Transition;" "getTargets" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/transition/Transition;" "targets" "Ljava/util/ArrayList;"))))
(defjava "Landroid/transition/Transition;" "getTargetNames" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/transition/Transition;" "targetNames" "Ljava/util/ArrayList;"))))
(defjava "Landroid/transition/Transition;" "getTargetTypes" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-iget-object this "Landroid/transition/Transition;" "targetTypes" "Ljava/util/ArrayList;"))
        %new-1))))
(defjava "Landroid/transition/Transition;" "addListener"
  "(Landroid/transition/Transition$TransitionListener;)Landroid/transition/Transition;"
  :ret :jobject
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/transition/Transition;" "listeners" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      listener)
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "removeListener"
  "(Landroid/transition/Transition$TransitionListener;)Landroid/transition/Transition;"
  :ret :jobject
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/transition/Transition;" "listeners" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      listener)
    (return-from method this)))
(defjava "Landroid/transition/Transition;" "setEpicenterCallback"
  "(Landroid/transition/Transition$EpicenterCallback;)V"
  :ret :void
  :args ((epicenter-callback :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/transition/Transition;" "epicenterCallback"
      "Landroid/transition/Transition$EpicenterCallback;"
      epicenter-callback)))
(defjava "Landroid/transition/Transition;" "getEpicenterCallback"
  "()Landroid/transition/Transition$EpicenterCallback;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/transition/Transition;" "epicenterCallback"
        "Landroid/transition/Transition$EpicenterCallback;"))))
(defjava "Landroid/transition/Transition;" "getEpicenter" "()Landroid/graphics/Rect;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/transition/Transition;" "epicenterCallback"
            "Landroid/transition/Transition$EpicenterCallback;"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/transition/Transition;" "epicenterCallback"
            "Landroid/transition/Transition$EpicenterCallback;")
          "Landroid/transition/Transition$EpicenterCallback;"
          "onGetEpicenter"
          "(Landroid/transition/Transition;)Landroid/graphics/Rect;"
          this)
        0))))
(defjava "Landroid/transition/Transition;" "runAtOnce" "()V" :ret :void :args
  ()
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (let ((%new-4 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/transition/Transition;" "listeners" "Ljava/util/ArrayList;")) %new-4) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (l 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq l (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-interface l "Landroid/transition/Transition$TransitionListener;" "onTransitionStart"
              "(Landroid/transition/Transition;Z)V"
              this
              0)))))
    (let
      ((%iterator-7 (dex-invoke-virtual (let ((%new-8 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-8 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/transition/Transition;" "listeners" "Ljava/util/ArrayList;")) %new-8) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (l-2 0))
      (block break-5
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-7 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-5))
          (setq l-2 (dex-invoke-interface %iterator-7 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-6
            (dex-invoke-interface l-2 "Landroid/transition/Transition$TransitionListener;" "onTransitionEnd"
              "(Landroid/transition/Transition;Z)V"
              this
              0)))))))
(defjava "Landroid/transition/Transition;" "clone" "()Landroid/transition/Transition;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (dex-try
      (let
        ((t% (dex-check-cast "Landroid/transition/Transition;" (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))))
        (dex-iput-object t% "Landroid/transition/Transition;" "targetIds" "Ljava/util/ArrayList;"
          (let
            ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
            (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
              (dex-iget-object this "Landroid/transition/Transition;" "targetIds" "Ljava/util/ArrayList;"))
            %new-1))
        (dex-iput-object t% "Landroid/transition/Transition;" "targets" "Ljava/util/ArrayList;"
          (let
            ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
            (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
              (dex-iget-object this "Landroid/transition/Transition;" "targets" "Ljava/util/ArrayList;"))
            %new-2))
        (dex-iput-object t% "Landroid/transition/Transition;" "targetNames" "Ljava/util/ArrayList;"
          (let
            ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
            (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
              (dex-iget-object this "Landroid/transition/Transition;" "targetNames" "Ljava/util/ArrayList;"))
            %new-3))
        (dex-iput-object t% "Landroid/transition/Transition;" "targetTypes" "Ljava/util/ArrayList;"
          (let
            ((%new-4 (dex-new-instance "Ljava/util/ArrayList;")))
            (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
              (dex-iget-object this "Landroid/transition/Transition;" "targetTypes" "Ljava/util/ArrayList;"))
            %new-4))
        (dex-iput-object t% "Landroid/transition/Transition;" "listeners" "Ljava/util/ArrayList;"
          (let
            ((%new-5 (dex-new-instance "Ljava/util/ArrayList;")))
            (dex-invoke-direct %new-5 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
              (dex-iget-object this "Landroid/transition/Transition;" "listeners" "Ljava/util/ArrayList;"))
            %new-5))
        (return-from method t%))
      (:catch
        ("Ljava/lang/CloneNotSupportedException;")
        e
        (dex-throw
          (let
            ((%new-6 (dex-new-instance "Ljava/lang/AssertionError;")))
            (dex-invoke-direct %new-6 "Ljava/lang/AssertionError;" "<init>" "(Ljava/lang/Object;)V" e)
            %new-6))))))
(defjava "Landroid/transition/Transition;" "toString" "()Ljava/lang/String;" :ret :jstring :args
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
            (dex-invoke-virtual this "Landroid/transition/Transition;" "getClass" "()Ljava/lang/Class;")
            "Ljava/lang/Class;"
            "getSimpleName"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "@"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;"
            (dex-invoke-virtual this "Landroid/transition/Transition;" "hashCode" "()I")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/transition/Transition$TransitionListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/transition/Transition.java"
  :outer "Landroid/transition/Transition;")
(defjava "Landroid/transition/Transition$TransitionListener;" "onTransitionStart"
  "(Landroid/transition/Transition;)V"
  :ret :void
  :args ((transition :jobject))
  :access (:public :abstract))
(defjava "Landroid/transition/Transition$TransitionListener;" "onTransitionEnd"
  "(Landroid/transition/Transition;)V"
  :ret :void
  :args ((transition :jobject))
  :access (:public :abstract))
(defjava "Landroid/transition/Transition$TransitionListener;" "onTransitionCancel"
  "(Landroid/transition/Transition;)V"
  :ret :void
  :args ((transition :jobject))
  :access (:public :abstract))
(defjava "Landroid/transition/Transition$TransitionListener;" "onTransitionPause"
  "(Landroid/transition/Transition;)V"
  :ret :void
  :args ((transition :jobject))
  :access (:public :abstract))
(defjava "Landroid/transition/Transition$TransitionListener;" "onTransitionResume"
  "(Landroid/transition/Transition;)V"
  :ret :void
  :args ((transition :jobject))
  :access (:public :abstract))
(defjava "Landroid/transition/Transition$TransitionListener;" "onTransitionStart"
  "(Landroid/transition/Transition;Z)V"
  :ret :void
  :args ((transition :jobject) (is-reverse :jboolean))
  :access (:public)
  (block method
    (dex-invoke-interface this "Landroid/transition/Transition$TransitionListener;" "onTransitionStart"
      "(Landroid/transition/Transition;)V"
      transition)))
(defjava "Landroid/transition/Transition$TransitionListener;" "onTransitionEnd"
  "(Landroid/transition/Transition;Z)V"
  :ret :void
  :args ((transition :jobject) (is-reverse :jboolean))
  :access (:public)
  (block method
    (dex-invoke-interface this "Landroid/transition/Transition$TransitionListener;" "onTransitionEnd"
      "(Landroid/transition/Transition;)V"
      transition)))
(defjava-class "Landroid/transition/Transition$EpicenterCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/transition/Transition.java"
  :outer "Landroid/transition/Transition;")
(defjava "Landroid/transition/Transition$EpicenterCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/transition/Transition$EpicenterCallback;" "onGetEpicenter"
  "(Landroid/transition/Transition;)Landroid/graphics/Rect;"
  :ret :jobject
  :args ((transition :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/transition/TransitionManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/transition/TransitionManager.java")
(defjava-field "Landroid/transition/TransitionManager;" "transitions" "Ljava/util/HashMap;" :type :jobject
  :access (:private :final))
(defjava "Landroid/transition/TransitionManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/transition/TransitionManager;" "transitions" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/transition/TransitionManager;" "beginDelayedTransition" "(Landroid/view/ViewGroup;)V" :ret
  :void :args
  ((scene-root :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Landroid/transition/TransitionManager;" "beginDelayedTransition"
      "(Landroid/view/ViewGroup;Landroid/transition/Transition;)V"
      scene-root
      0)))
(defjava "Landroid/transition/TransitionManager;" "beginDelayedTransition"
  "(Landroid/view/ViewGroup;Landroid/transition/Transition;)V"
  :ret :void
  :args ((scene-root :jobject) (transition :jobject))
  :access (:public :static)
  (block method
    (when (or (dex-if-eqz transition) (dex-if-eqz scene-root)) (return-from method))
    (let
      ((t% (dex-invoke-virtual transition "Landroid/transition/Transition;" "clone" "()Landroid/transition/Transition;")))
      (dex-invoke-virtual scene-root "Landroid/view/ViewGroup;" "post" "(Ljava/lang/Runnable;)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-virtual "Landroid/transition/Transition;" "runAtOnce" "()V")
          t%)))))
(defjava "Landroid/transition/TransitionManager;" "endTransitions" "(Landroid/view/ViewGroup;)V" :ret :void
  :args ((scene-root :jobject))
  :access (:public :static)
  (block method))
(defjava "Landroid/transition/TransitionManager;" "go" "(Landroid/transition/Scene;)V" :ret :void :args
  ((scene :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-static "Landroid/transition/TransitionManager;" "go"
      "(Landroid/transition/Scene;Landroid/transition/Transition;)V"
      scene
      (let
        ((%new-1 (dex-new-instance "Landroid/transition/AutoTransition;")))
        (dex-invoke-direct %new-1 "Landroid/transition/AutoTransition;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/transition/TransitionManager;" "go"
  "(Landroid/transition/Scene;Landroid/transition/Transition;)V"
  :ret :void
  :args ((scene :jobject) (transition :jobject))
  :access (:public :static)
  (block method
    (dex-invoke-virtual scene "Landroid/transition/Scene;" "enter" "()V")
    (when
      (dex-if-nez transition)
      (dex-invoke-virtual
        (dex-invoke-virtual scene "Landroid/transition/Scene;" "getSceneRoot" "()Landroid/view/ViewGroup;")
        "Landroid/view/ViewGroup;"
        "post"
        "(Ljava/lang/Runnable;)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-virtual "Landroid/transition/Transition;" "runAtOnce" "()V")
          (dex-invoke-virtual transition "Landroid/transition/Transition;" "clone"
            "()Landroid/transition/Transition;"))))))
(defjava "Landroid/transition/TransitionManager;" "setTransition"
  "(Landroid/transition/Scene;Landroid/transition/Transition;)V"
  :ret :void
  :args ((scene :jobject) (transition :jobject))
  :access (:public)
  (block method
    (dex-check-cast "Landroid/transition/Transition;"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/transition/TransitionManager;" "transitions" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        scene
        transition))))
(defjava "Landroid/transition/TransitionManager;" "setTransition"
  "(Landroid/transition/Scene;Landroid/transition/Scene;Landroid/transition/Transition;)V"
  :ret :void
  :args ((from-scene :jobject) (to-scene :jobject) (transition :jobject))
  :access (:public)
  (block method
    (dex-check-cast "Landroid/transition/Transition;"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/transition/TransitionManager;" "transitions" "Ljava/util/HashMap;")
        "Ljava/util/HashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        to-scene
        transition))))
(defjava "Landroid/transition/TransitionManager;" "transitionTo" "(Landroid/transition/Scene;)V" :ret :void
  :args ((scene :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Landroid/transition/TransitionManager;" "go"
      "(Landroid/transition/Scene;Landroid/transition/Transition;)V"
      scene
      (dex-check-cast "Landroid/transition/Transition;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/transition/TransitionManager;" "transitions" "Ljava/util/HashMap;")
          "Ljava/util/HashMap;"
          "get"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          scene)))))
(defjava-class "Landroid/transition/TransitionSet;" :super "Landroid/transition/Transition;" :access
  (:public)
  :source "android/transition/TransitionSet.java")
(defjava-field "Landroid/transition/TransitionSet;" "ORDERING_TOGETHER" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/transition/TransitionSet;" "ORDERING_SEQUENTIAL" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;" :type :jobject
  :access (:private))
(defjava-field "Landroid/transition/TransitionSet;" "ordering" "I" :type :jint :access (:private))
(defjava "Landroid/transition/TransitionSet;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/Transition;" "<init>" "()V")
    (dex-iput-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput this "Landroid/transition/TransitionSet;" "ordering" "I"
      (dex-sget "Landroid/transition/TransitionSet;" "ORDERING_TOGETHER" "I"))))
(defjava "Landroid/transition/TransitionSet;" "<init>"
  "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
  :ret :void
  :args ((context :jobject) (attrs :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/Transition;" "<init>"
      "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
      context
      attrs)
    (dex-iput-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput this "Landroid/transition/TransitionSet;" "ordering" "I"
      (dex-sget "Landroid/transition/TransitionSet;" "ORDERING_TOGETHER" "I"))))
(defjava "Landroid/transition/TransitionSet;" "setOrdering" "(I)Landroid/transition/TransitionSet;" :ret
  :jobject :args
  ((ordering :jint))
  :access (:public)
  (block method
    (when
      (and
        (dex-if-ne ordering (dex-sget "Landroid/transition/TransitionSet;" "ORDERING_TOGETHER" "I"))
        (dex-if-ne ordering (dex-sget "Landroid/transition/TransitionSet;" "ORDERING_SEQUENTIAL" "I")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/util/AndroidRuntimeException;")))
          (dex-invoke-direct %new-2 "Landroid/util/AndroidRuntimeException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Invalid parameter for TransitionSet ordering: "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(I)Ljava/lang/StringBuilder;"
                ordering)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (dex-iput this "Landroid/transition/TransitionSet;" "ordering" "I" ordering)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "getOrdering" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/transition/TransitionSet;" "ordering" "I"))))
(defjava "Landroid/transition/TransitionSet;" "addTransition"
  "(Landroid/transition/Transition;)Landroid/transition/TransitionSet;"
  :ret :jobject
  :args ((transition :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez transition)
      (progn
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "add"
          "(Ljava/lang/Object;)Z"
          transition)
        (when
          (dex-if-gez
            (dex-cmp-long
              (dex-invoke-virtual this "Landroid/transition/TransitionSet;" "getDuration" "()J")
              (dex-int-to-long 0)))
          (dex-invoke-virtual transition "Landroid/transition/Transition;" "setDuration"
            "(J)Landroid/transition/Transition;"
            (dex-invoke-virtual this "Landroid/transition/TransitionSet;" "getDuration" "()J")))
        (when
          (dex-if-nez
            (dex-invoke-virtual this "Landroid/transition/TransitionSet;" "getInterpolator"
              "()Landroid/animation/TimeInterpolator;"))
          (dex-invoke-virtual transition "Landroid/transition/Transition;" "setInterpolator"
            "(Landroid/animation/TimeInterpolator;)Landroid/transition/Transition;"
            (dex-invoke-virtual this "Landroid/transition/TransitionSet;" "getInterpolator"
              "()Landroid/animation/TimeInterpolator;")))))
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "removeTransition"
  "(Landroid/transition/Transition;)Landroid/transition/TransitionSet;"
  :ret :jobject
  :args ((transition :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      transition)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "getTransitionCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/transition/TransitionSet;" "getTransitionAt" "(I)Landroid/transition/Transition;" :ret
  :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (and
          (dex-if-gez index)
          (dex-if-lt index
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "size"
              "()I")))
        (dex-check-cast "Landroid/transition/Transition;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "get"
            "(I)Ljava/lang/Object;"
            index))
        0))))
(defjava "Landroid/transition/TransitionSet;" "setDuration" "(J)Landroid/transition/TransitionSet;" :ret
  :jobject :args
  ((duration :jlong))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/transition/Transition;" "setDuration" "(J)Landroid/transition/Transition;"
      duration)
    (when
      (dex-if-gez (dex-cmp-long duration (dex-int-to-long 0)))
      (let
        ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
          (t% 0))
        (block break-1
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-1))
            (setq t% (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-2
              (dex-invoke-virtual t% "Landroid/transition/Transition;" "setDuration"
                "(J)Landroid/transition/Transition;"
                duration))))))
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "setStartDelay" "(J)Landroid/transition/TransitionSet;" :ret
  :jobject :args
  ((start-delay :jlong))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/transition/Transition;" "setStartDelay"
      "(J)Landroid/transition/Transition;"
      start-delay)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "setInterpolator"
  "(Landroid/animation/TimeInterpolator;)Landroid/transition/TransitionSet;"
  :ret :jobject
  :args ((interpolator :jobject))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/transition/Transition;" "setInterpolator"
      "(Landroid/animation/TimeInterpolator;)Landroid/transition/Transition;"
      interpolator)
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (t% 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq t% (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual t% "Landroid/transition/Transition;" "setInterpolator"
              "(Landroid/animation/TimeInterpolator;)Landroid/transition/Transition;"
              interpolator)))))
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "addTarget"
  "(Landroid/view/View;)Landroid/transition/TransitionSet;"
  :ret :jobject
  :args ((target :jobject))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (t% 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq t% (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual t% "Landroid/transition/Transition;" "addTarget"
              "(Landroid/view/View;)Landroid/transition/Transition;"
              target)))))
    (dex-invoke-super this "Landroid/transition/Transition;" "addTarget"
      "(Landroid/view/View;)Landroid/transition/Transition;"
      target)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "addTarget" "(I)Landroid/transition/TransitionSet;" :ret :jobject
  :args ((target-id :jint))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (t% 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq t% (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual t% "Landroid/transition/Transition;" "addTarget"
              "(I)Landroid/transition/Transition;"
              target-id)))))
    (dex-invoke-super this "Landroid/transition/Transition;" "addTarget" "(I)Landroid/transition/Transition;"
      target-id)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "addTarget"
  "(Ljava/lang/String;)Landroid/transition/TransitionSet;"
  :ret :jobject
  :args ((target-name :jstring))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (t% 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq t% (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual t% "Landroid/transition/Transition;" "addTarget"
              "(Ljava/lang/String;)Landroid/transition/Transition;"
              target-name)))))
    (dex-invoke-super this "Landroid/transition/Transition;" "addTarget"
      "(Ljava/lang/String;)Landroid/transition/Transition;"
      target-name)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "addTarget"
  "(Ljava/lang/Class;)Landroid/transition/TransitionSet;"
  :ret :jobject
  :args ((target-type :jclass))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (t% 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq t% (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual t% "Landroid/transition/Transition;" "addTarget"
              "(Ljava/lang/Class;)Landroid/transition/Transition;"
              target-type)))))
    (dex-invoke-super this "Landroid/transition/Transition;" "addTarget"
      "(Ljava/lang/Class;)Landroid/transition/Transition;"
      target-type)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "removeTarget"
  "(Landroid/view/View;)Landroid/transition/TransitionSet;"
  :ret :jobject
  :args ((target :jobject))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (t% 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq t% (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual t% "Landroid/transition/Transition;" "removeTarget"
              "(Landroid/view/View;)Landroid/transition/Transition;"
              target)))))
    (dex-invoke-super this "Landroid/transition/Transition;" "removeTarget"
      "(Landroid/view/View;)Landroid/transition/Transition;"
      target)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "removeTarget" "(I)Landroid/transition/TransitionSet;" :ret
  :jobject :args
  ((target-id :jint))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (t% 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq t% (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual t% "Landroid/transition/Transition;" "removeTarget"
              "(I)Landroid/transition/Transition;"
              target-id)))))
    (dex-invoke-super this "Landroid/transition/Transition;" "removeTarget"
      "(I)Landroid/transition/Transition;"
      target-id)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "removeTarget"
  "(Ljava/lang/String;)Landroid/transition/TransitionSet;"
  :ret :jobject
  :args ((target-name :jstring))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (t% 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq t% (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual t% "Landroid/transition/Transition;" "removeTarget"
              "(Ljava/lang/String;)Landroid/transition/Transition;"
              target-name)))))
    (dex-invoke-super this "Landroid/transition/Transition;" "removeTarget"
      "(Ljava/lang/String;)Landroid/transition/Transition;"
      target-name)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "removeTarget"
  "(Ljava/lang/Class;)Landroid/transition/TransitionSet;"
  :ret :jobject
  :args ((target :jclass))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (t% 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq t% (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual t% "Landroid/transition/Transition;" "removeTarget"
              "(Ljava/lang/Class;)Landroid/transition/Transition;"
              target)))))
    (dex-invoke-super this "Landroid/transition/Transition;" "removeTarget"
      "(Ljava/lang/Class;)Landroid/transition/Transition;"
      target)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "addListener"
  "(Landroid/transition/Transition$TransitionListener;)Landroid/transition/TransitionSet;"
  :ret :jobject
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/transition/Transition;" "addListener"
      "(Landroid/transition/Transition$TransitionListener;)Landroid/transition/Transition;"
      listener)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "removeListener"
  "(Landroid/transition/Transition$TransitionListener;)Landroid/transition/TransitionSet;"
  :ret :jobject
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/transition/Transition;" "removeListener"
      "(Landroid/transition/Transition$TransitionListener;)Landroid/transition/Transition;"
      listener)
    (return-from method this)))
(defjava "Landroid/transition/TransitionSet;" "runAtOnce" "()V" :ret :void :args
  ()
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (let ((%new-4 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/transition/Transition;" "listeners" "Ljava/util/ArrayList;")) %new-4) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (l 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq l (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-interface l "Landroid/transition/Transition$TransitionListener;" "onTransitionStart"
              "(Landroid/transition/Transition;Z)V"
              this
              0)))))
    (let
      ((%iterator-7 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (t% 0))
      (block break-5
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-7 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-5))
          (setq t% (dex-invoke-interface %iterator-7 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-6 (dex-invoke-virtual t% "Landroid/transition/Transition;" "runAtOnce" "()V")))))
    (let
      ((%iterator-10 (dex-invoke-virtual (let ((%new-11 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-11 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/transition/Transition;" "listeners" "Ljava/util/ArrayList;")) %new-11) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (l-2 0))
      (block break-8
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-10 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-8))
          (setq l-2 (dex-invoke-interface %iterator-10 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-9
            (dex-invoke-interface l-2 "Landroid/transition/Transition$TransitionListener;" "onTransitionEnd"
              "(Landroid/transition/Transition;Z)V"
              this
              0)))))))
(defjava "Landroid/transition/TransitionSet;" "clone" "()Landroid/transition/TransitionSet;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (let
      ((s (dex-check-cast "Landroid/transition/TransitionSet;" (dex-invoke-super this "Landroid/transition/Transition;" "clone" "()Landroid/transition/Transition;"))))
      (dex-iput-object s "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;"
        (let
          ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
          %new-1))
      (let
        ((%iterator-4 (dex-invoke-virtual (dex-iget-object this "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
          (t% 0))
        (block break-2
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-2))
            (setq t% (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-3
              (dex-invoke-virtual
                (dex-iget-object s "Landroid/transition/TransitionSet;" "transitions" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "add"
                "(Ljava/lang/Object;)Z"
                (dex-invoke-virtual t% "Landroid/transition/Transition;" "clone"
                  "()Landroid/transition/Transition;"))))))
      (return-from method s))))
(defjava-class "Landroid/transition/Visibility;" :super "Landroid/transition/Transition;" :access
  (:public :abstract)
  :source "android/transition/Visibility.java")
(defjava-field "Landroid/transition/Visibility;" "MODE_IN" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/transition/Visibility;" "MODE_OUT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/transition/Visibility;" "mode" "I" :type :jint :access (:private))
(defjava "Landroid/transition/Visibility;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/Transition;" "<init>" "()V")
    (dex-iput this "Landroid/transition/Visibility;" "mode" "I"
      (dex-or-int
        (dex-sget "Landroid/transition/Visibility;" "MODE_IN" "I")
        (dex-sget "Landroid/transition/Visibility;" "MODE_OUT" "I")))))
(defjava "Landroid/transition/Visibility;" "<init>" "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
  :ret :void
  :args ((context :jobject) (attrs :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/transition/Transition;" "<init>"
      "(Landroid/content/Context;Landroid/util/AttributeSet;)V"
      context
      attrs)
    (dex-iput this "Landroid/transition/Visibility;" "mode" "I"
      (dex-or-int
        (dex-sget "Landroid/transition/Visibility;" "MODE_IN" "I")
        (dex-sget "Landroid/transition/Visibility;" "MODE_OUT" "I")))))
(defjava "Landroid/transition/Visibility;" "setMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-and-int mode
          (dex-not-int
            (dex-or-int
              (dex-sget "Landroid/transition/Visibility;" "MODE_IN" "I")
              (dex-sget "Landroid/transition/Visibility;" "MODE_OUT" "I")))))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Only MODE_IN and MODE_OUT flags are allowed"))
          %new-1)))
    (dex-iput this "Landroid/transition/Visibility;" "mode" "I" mode)))
(defjava "Landroid/transition/Visibility;" "getMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/transition/Visibility;" "mode" "I"))))
