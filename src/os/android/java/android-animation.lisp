;;;; android-animation.lisp - Java classes of android-animation, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/animation/Animator;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public :abstract)
  :source "android/animation/Animator.java")
(defjava-field "Landroid/animation/Animator;" "DURATION_INFINITE" "J" :type :jlong :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;" :type :jobject)
(defjava "Landroid/animation/Animator;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/animation/Animator;" "start" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/animation/Animator;" "cancel" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/animation/Animator;" "end" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/animation/Animator;" "pause" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/animation/Animator;" "resume" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/animation/Animator;" "isPaused" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/animation/Animator;" "getStartDelay" "()J" :ret :jlong :args
  ()
  :access (:public :abstract))
(defjava "Landroid/animation/Animator;" "setStartDelay" "(J)V" :ret :void :args
  ((start-delay :jlong))
  :access (:public :abstract))
(defjava "Landroid/animation/Animator;" "setDuration" "(J)Landroid/animation/Animator;" :ret :jobject :args
  ((duration :jlong))
  :access (:public :abstract))
(defjava "Landroid/animation/Animator;" "getDuration" "()J" :ret :jlong :args () :access (:public :abstract))
(defjava "Landroid/animation/Animator;" "getTotalDuration" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-long
        (dex-invoke-virtual this "Landroid/animation/Animator;" "getStartDelay" "()J")
        (dex-invoke-virtual this "Landroid/animation/Animator;" "getDuration" "()J")))))
(defjava "Landroid/animation/Animator;" "setInterpolator" "(Landroid/animation/TimeInterpolator;)V" :ret :void
  :args ((value :jobject))
  :access (:public :abstract))
(defjava "Landroid/animation/Animator;" "getInterpolator" "()Landroid/animation/TimeInterpolator;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/animation/Animator;" "isRunning" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/animation/Animator;" "isStarted" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Landroid/animation/Animator;" "isRunning" "()Z"))))
(defjava "Landroid/animation/Animator;" "addListener" "(Landroid/animation/Animator$AnimatorListener;)V" :ret
  :void :args
  ((listener :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
      (dex-iput-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"
        (let
          ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      listener)))
(defjava "Landroid/animation/Animator;" "removeListener" "(Landroid/animation/Animator$AnimatorListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "remove"
        "(Ljava/lang/Object;)Z"
        listener))))
(defjava "Landroid/animation/Animator;" "getListeners" "()Ljava/util/ArrayList;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))))
(defjava "Landroid/animation/Animator;" "addPauseListener"
  "(Landroid/animation/Animator$AnimatorPauseListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/animation/Animator;" "removePauseListener"
  "(Landroid/animation/Animator$AnimatorPauseListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/animation/Animator;" "removeAllListeners" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-iput-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;" 0)))
(defjava "Landroid/animation/Animator;" "setTarget" "(Ljava/lang/Object;)V" :ret :void :args
  ((target :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/animation/Animator;" "setupStartValues" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/animation/Animator;" "setupEndValues" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/animation/Animator;" "clone" "()Landroid/animation/Animator;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (dex-try
      (return-from method
        (dex-check-cast "Landroid/animation/Animator;"
          (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;")))
      (:catch
        ("Ljava/lang/CloneNotSupportedException;")
        e
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/AssertionError;")))
            (dex-invoke-direct %new-1 "Ljava/lang/AssertionError;" "<init>" "(Ljava/lang/Object;)V" e)
            %new-1))))))
(defjava-class "Landroid/animation/Animator$AnimatorListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/animation/Animator.java"
  :outer "Landroid/animation/Animator;")
(defjava "Landroid/animation/Animator$AnimatorListener;" "onAnimationStart" "(Landroid/animation/Animator;Z)V"
  :ret :void
  :args ((animation :jobject) (is-reverse :jboolean))
  :access (:public)
  (block method
    (dex-invoke-interface this "Landroid/animation/Animator$AnimatorListener;" "onAnimationStart"
      "(Landroid/animation/Animator;)V"
      animation)))
(defjava "Landroid/animation/Animator$AnimatorListener;" "onAnimationEnd" "(Landroid/animation/Animator;Z)V"
  :ret :void
  :args ((animation :jobject) (is-reverse :jboolean))
  :access (:public)
  (block method
    (dex-invoke-interface this "Landroid/animation/Animator$AnimatorListener;" "onAnimationEnd"
      "(Landroid/animation/Animator;)V"
      animation)))
(defjava "Landroid/animation/Animator$AnimatorListener;" "onAnimationStart" "(Landroid/animation/Animator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public :abstract))
(defjava "Landroid/animation/Animator$AnimatorListener;" "onAnimationEnd" "(Landroid/animation/Animator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public :abstract))
(defjava "Landroid/animation/Animator$AnimatorListener;" "onAnimationCancel" "(Landroid/animation/Animator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public :abstract))
(defjava "Landroid/animation/Animator$AnimatorListener;" "onAnimationRepeat" "(Landroid/animation/Animator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/animation/Animator$AnimatorPauseListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/animation/Animator.java"
  :outer "Landroid/animation/Animator;")
(defjava "Landroid/animation/Animator$AnimatorPauseListener;" "onAnimationPause"
  "(Landroid/animation/Animator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public :abstract))
(defjava "Landroid/animation/Animator$AnimatorPauseListener;" "onAnimationResume"
  "(Landroid/animation/Animator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/animation/AnimatorInflater;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/animation/AnimatorInflater.java")
(defjava-field "Landroid/animation/AnimatorInflater;" "ANDROID" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string "http://schemas.android.com/apk/res/android"))
(defjava "Landroid/animation/AnimatorInflater;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/animation/AnimatorInflater;" "loadAnimator"
  "(Landroid/content/Context;I)Landroid/animation/Animator;"
  :ret :jobject
  :args ((context :jobject) (id :jint))
  :access (:public :static)
  (let
    ((n 0))
    (block method
      (dex-try-with
        ((p (dex-invoke-virtual (dex-invoke-virtual context "Landroid/content/Context;" "getResources" "()Landroid/content/res/Resources;") "Landroid/content/res/Resources;" "getAnimation" "(I)Landroid/content/res/XmlResourceParser;" id)))
        (let
          ((e 0))
          (block break-1
            (loop
              (unless
                (and
                  (dex-if-ne
                    (setq e (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "next" "()I"))
                    (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
                  (dex-if-ne e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I")))
                (return-from break-1))
              (block continue-2 (progn))))
          (when
            (dex-if-ne e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
            (dex-throw
              (let
                ((%new-4 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;")))
                (dex-invoke-direct %new-4 "Landroid/content/res/Resources$NotFoundException;" "<init>"
                  "(Ljava/lang/String;)V"
                  (let
                    ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "Animator resource ID #0x"))
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id))
                    (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;")))
                %new-4)))
          (return-from method
            (dex-invoke-static "Landroid/animation/AnimatorInflater;" "read"
              "(Landroid/content/Context;Landroid/content/res/XmlResourceParser;)Landroid/animation/Animator;"
              context
              p)))
        (:catch
          ("Ljava/lang/Exception;")
          ex
          (when
            (let
              ((%object-5 ex))
              (and
                (dex-if-nez (dex-instance-of %object-5 "Landroid/content/res/Resources$NotFoundException;"))
                (progn
                  (setq n (dex-check-cast "Landroid/content/res/Resources$NotFoundException;" %object-5))
                  t)))
            (dex-throw n))
          (let
            ((n-2 (let ((%new-7 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;"))) (dex-invoke-direct %new-7 "Landroid/content/res/Resources$NotFoundException;" "<init>" "(Ljava/lang/String;)V" (let ((%builder-6 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-6 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "Can't load animation resource ID #0x")) (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id)) (dex-invoke-virtual %builder-6 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))) %new-7)))
            (dex-invoke-virtual n-2 "Landroid/content/res/Resources$NotFoundException;" "initCause"
              "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
              ex)
            (dex-throw n-2)))))))
(defjava "Landroid/animation/AnimatorInflater;" "loadStateListAnimator"
  "(Landroid/content/Context;I)Landroid/animation/StateListAnimator;"
  :ret :jobject
  :args ((context :jobject) (id :jint))
  :access (:public :static)
  (let
    ((n 0))
    (block method
      (dex-try-with
        ((p (dex-invoke-virtual (dex-invoke-virtual context "Landroid/content/Context;" "getResources" "()Landroid/content/res/Resources;") "Landroid/content/res/Resources;" "getAnimation" "(I)Landroid/content/res/XmlResourceParser;" id)))
        (let
          ((list (let ((%new-1 (dex-new-instance "Landroid/animation/StateListAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/StateListAnimator;" "<init>" "()V") %new-1)))
          (let
            ((e 0))
            (block break-2
              (loop
                (unless
                  (dex-if-ne
                    (setq e (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "next" "()I"))
                    (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I"))
                  (return-from break-2))
                (block continue-3
                  (progn
                    (when
                      (or
                        (dex-if-ne e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
                        (not
                          (dex-if-nez
                            (dex-invoke-virtual
                              (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getName"
                                "()Ljava/lang/String;")
                              "Ljava/lang/String;"
                              "equals"
                              "(Ljava/lang/Object;)Z"
                              (dex-const-string "item")))))
                      (return-from continue-3))
                    (let
                      ((states (let ((%new-4 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "()V") %new-4)))
                      (let*
                        ((i 0))
                        (block break-5
                          (loop
                            (unless
                              (dex-if-lt i
                                (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;"
                                  "getAttributeCount"
                                  "()I"))
                              (return-from break-5))
                            (block continue-6
                              (let
                                ((name (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getAttributeNameResource" "(I)I" i)))
                                (when
                                  (or
                                    (dex-if-eqz name)
                                    (not
                                      (dex-if-nez
                                        (dex-invoke-virtual
                                          (dex-invoke-static "Ljava/lang/String;" "valueOf"
                                            "(Ljava/lang/Object;)Ljava/lang/String;"
                                            (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;"
                                              "getAttributeName"
                                              "(I)Ljava/lang/String;"
                                              i))
                                          "Ljava/lang/String;"
                                          "startsWith"
                                          "(Ljava/lang/String;)Z"
                                          (dex-const-string "state_")))))
                                  (return-from continue-6))
                                (dex-invoke-virtual states "Ljava/util/ArrayList;" "add"
                                  "(Ljava/lang/Object;)Z"
                                  (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
                                    (if
                                      (dex-if-nez
                                        (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;"
                                          "getAttributeBooleanValue"
                                          "(IZ)Z"
                                          i
                                          0))
                                      name
                                      (dex-neg-int name))))))
                            (setq i (dex-add-int i 1)))))
                      (let
                        ((depth (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getDepth" "()I")))
                        (let
                          ((animator 0))
                          (block break-8
                            (loop
                              (unless
                                (and
                                  (dex-if-ne
                                    (setq e
                                      (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "next"
                                        "()I"))
                                    (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I"))
                                  (or
                                    (dex-if-ne e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I"))
                                    (dex-if-gt
                                      (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;"
                                        "getDepth"
                                        "()I")
                                      depth)))
                                (return-from break-8))
                              (block continue-9
                                (when
                                  (and
                                    (dex-if-eq e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
                                    (dex-if-eqz animator))
                                  (setq animator
                                    (dex-invoke-static "Landroid/animation/AnimatorInflater;" "read"
                                      "(Landroid/content/Context;Landroid/content/res/XmlResourceParser;)Landroid/animation/Animator;"
                                      context
                                      p))))))
                          (when
                            (dex-if-nez animator)
                            (dex-invoke-virtual list "Landroid/animation/StateListAnimator;" "addState"
                              "([ILandroid/animation/Animator;)V"
                              (dex-invoke-interface
                                (dex-invoke-interface
                                  (dex-invoke-virtual states "Ljava/util/ArrayList;" "stream"
                                    "()Ljava/util/stream/Stream;")
                                  "Ljava/util/stream/Stream;"
                                  "mapToInt"
                                  "(Ljava/util/function/ToIntFunction;)Ljava/util/stream/IntStream;"
                                  (dex-invoke-custom "Ljava/util/function/ToIntFunction;" "applyAsInt"
                                    "(Ljava/lang/Object;)I"
                                    (:invoke-virtual "Ljava/lang/Integer;" "intValue" "()I")))
                                "Ljava/util/stream/IntStream;"
                                "toArray"
                                "()[I")
                              animator)))))))))
            (return-from method list)))
        (:catch
          ("Ljava/lang/Exception;")
          ex
          (when
            (let
              ((%object-10 ex))
              (and
                (dex-if-nez (dex-instance-of %object-10 "Landroid/content/res/Resources$NotFoundException;"))
                (progn
                  (setq n (dex-check-cast "Landroid/content/res/Resources$NotFoundException;" %object-10))
                  t)))
            (dex-throw n))
          (let
            ((n-2 (let ((%new-12 (dex-new-instance "Landroid/content/res/Resources$NotFoundException;"))) (dex-invoke-direct %new-12 "Landroid/content/res/Resources$NotFoundException;" "<init>" "(Ljava/lang/String;)V" (let ((%builder-11 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-11 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "Can't load state list animator resource ID #0x")) (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-invoke-static "Ljava/lang/Integer;" "toHexString" "(I)Ljava/lang/String;" id)) (dex-invoke-virtual %builder-11 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))) %new-12)))
            (dex-invoke-virtual n-2 "Landroid/content/res/Resources$NotFoundException;" "initCause"
              "(Ljava/lang/Throwable;)Ljava/lang/Throwable;"
              ex)
            (dex-throw n-2)))))))
(defjava "Landroid/animation/AnimatorInflater;" "read"
  "(Landroid/content/Context;Landroid/content/res/XmlResourceParser;)Landroid/animation/Animator;"
  :ret :jobject
  :args ((context :jobject) (p :jobject))
  :access (:private :static)
  (let
    ((s-2 0) (o 0))
    (block method
      (let
        ((tag (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getName" "()Ljava/lang/String;")))
        (let
          ((depth (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getDepth" "()I")))
          (let
            ((children (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
            (let
              ((holders (let ((%new-2 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V") %new-2)))
              (let
                ((result 0))
                (if
                  (dex-if-nez
                    (dex-invoke-virtual tag "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                      (dex-const-string "set")))
                  (let
                    ((s (let ((%new-3 (dex-new-instance "Landroid/animation/AnimatorSet;"))) (dex-invoke-direct %new-3 "Landroid/animation/AnimatorSet;" "<init>" "()V") %new-3)))
                    (setq result s))
                  (let
                    ((v (if (dex-if-nez (dex-invoke-virtual tag "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z" (dex-const-string "objectAnimator"))) (let ((%new-4 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-4 "Landroid/animation/ObjectAnimator;" "<init>" "()V") %new-4) (let ((%new-5 (dex-new-instance "Landroid/animation/ValueAnimator;"))) (dex-invoke-direct %new-5 "Landroid/animation/ValueAnimator;" "<init>" "()V") %new-5))))
                    (dex-invoke-virtual v "Landroid/animation/ValueAnimator;" "setDuration"
                      "(J)Landroid/animation/ValueAnimator;"
                      (dex-int-to-long
                        (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;"
                          "getAttributeIntValue"
                          "(Ljava/lang/String;Ljava/lang/String;I)I"
                          (dex-sget-object "Landroid/animation/AnimatorInflater;" "ANDROID"
                            "Ljava/lang/String;")
                          (dex-const-string "duration")
                          300)))
                    (dex-invoke-virtual v "Landroid/animation/ValueAnimator;" "setStartDelay" "(J)V"
                      (dex-int-to-long
                        (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;"
                          "getAttributeIntValue"
                          "(Ljava/lang/String;Ljava/lang/String;I)I"
                          (dex-sget-object "Landroid/animation/AnimatorInflater;" "ANDROID"
                            "Ljava/lang/String;")
                          (dex-const-string "startOffset")
                          0)))
                    (dex-invoke-virtual v "Landroid/animation/ValueAnimator;" "setRepeatCount" "(I)V"
                      (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getAttributeIntValue"
                        "(Ljava/lang/String;Ljava/lang/String;I)I"
                        (dex-sget-object "Landroid/animation/AnimatorInflater;" "ANDROID" "Ljava/lang/String;")
                        (dex-const-string "repeatCount")
                        0))
                    (dex-invoke-virtual v "Landroid/animation/ValueAnimator;" "setRepeatMode" "(I)V"
                      (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getAttributeIntValue"
                        "(Ljava/lang/String;Ljava/lang/String;I)I"
                        (dex-sget-object "Landroid/animation/AnimatorInflater;" "ANDROID" "Ljava/lang/String;")
                        (dex-const-string "repeatMode")
                        (dex-sget "Landroid/animation/ValueAnimator;" "RESTART" "I")))
                    (let
                      ((interpolator (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getAttributeResourceValue" "(Ljava/lang/String;Ljava/lang/String;I)I" (dex-sget-object "Landroid/animation/AnimatorInflater;" "ANDROID" "Ljava/lang/String;") (dex-const-string "interpolator") 0)))
                      (when
                        (dex-if-nez interpolator)
                        (dex-invoke-virtual v "Landroid/animation/ValueAnimator;" "setInterpolator"
                          "(Landroid/animation/TimeInterpolator;)V"
                          (dex-invoke-static "Landroid/view/animation/AnimationUtils;" "loadInterpolator"
                            "(Landroid/content/Context;I)Landroid/view/animation/Interpolator;"
                            context
                            interpolator)))
                      (let
                        ((h (dex-invoke-static "Landroid/animation/AnimatorInflater;" "holder" "(Landroid/content/res/XmlResourceParser;Ljava/lang/String;)Landroid/animation/PropertyValuesHolder;" p (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getAttributeValue" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/animation/AnimatorInflater;" "ANDROID" "Ljava/lang/String;") (dex-const-string "propertyName")))))
                        (when
                          (dex-if-nez h)
                          (dex-invoke-virtual holders "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" h))
                        (setq result v)))))
                (let
                  ((e 0))
                  (block break-6
                    (loop
                      (unless
                        (and
                          (dex-if-ne
                            (setq e
                              (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "next" "()I"))
                            (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_DOCUMENT" "I"))
                          (or
                            (dex-if-ne e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "END_TAG" "I"))
                            (dex-if-gt
                              (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getDepth"
                                "()I")
                              depth)))
                        (return-from break-6))
                      (block continue-7
                        (progn
                          (when
                            (dex-if-ne e (dex-sget "Lorg/xmlpull/v1/XmlPullParser;" "START_TAG" "I"))
                            (return-from continue-7))
                          (if
                            (dex-if-nez
                              (dex-invoke-virtual
                                (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getName"
                                  "()Ljava/lang/String;")
                                "Ljava/lang/String;"
                                "equals"
                                "(Ljava/lang/Object;)Z"
                                (dex-const-string "propertyValuesHolder")))
                            (let
                              ((h-2 (dex-invoke-static "Landroid/animation/AnimatorInflater;" "holder" "(Landroid/content/res/XmlResourceParser;Ljava/lang/String;)Landroid/animation/PropertyValuesHolder;" p (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getAttributeValue" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/animation/AnimatorInflater;" "ANDROID" "Ljava/lang/String;") (dex-const-string "propertyName")))))
                              (when
                                (dex-if-nez h-2)
                                (dex-invoke-virtual holders "Ljava/util/ArrayList;" "add"
                                  "(Ljava/lang/Object;)Z"
                                  h-2)))
                            (when
                              (dex-if-nez (dex-instance-of result "Landroid/animation/AnimatorSet;"))
                              (dex-invoke-virtual children "Ljava/util/ArrayList;" "add"
                                "(Ljava/lang/Object;)Z"
                                (dex-invoke-static "Landroid/animation/AnimatorInflater;" "read"
                                  "(Landroid/content/Context;Landroid/content/res/XmlResourceParser;)Landroid/animation/Animator;"
                                  context
                                  p))))))))
                  (if
                    (let
                      ((%object-8 result))
                      (and
                        (dex-if-nez (dex-instance-of %object-8 "Landroid/animation/AnimatorSet;"))
                        (progn (setq s-2 (dex-check-cast "Landroid/animation/AnimatorSet;" %object-8)) t)))
                    (let
                      ((items (dex-check-cast "[Landroid/animation/Animator;" (dex-invoke-virtual children "Ljava/util/ArrayList;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;" (dex-new-array "[Landroid/animation/Animator;" 0)))))
                      (if
                        (dex-if-eq
                          (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;"
                            "getAttributeIntValue"
                            "(Ljava/lang/String;Ljava/lang/String;I)I"
                            (dex-sget-object "Landroid/animation/AnimatorInflater;" "ANDROID"
                              "Ljava/lang/String;")
                            (dex-const-string "ordering")
                            0)
                          1)
                        (dex-invoke-virtual s-2 "Landroid/animation/AnimatorSet;" "playSequentially"
                          "([Landroid/animation/Animator;)V"
                          items)
                        (dex-invoke-virtual s-2 "Landroid/animation/AnimatorSet;" "playTogether"
                          "([Landroid/animation/Animator;)V"
                          items)))
                    (when
                      (not (dex-if-nez (dex-invoke-virtual holders "Ljava/util/ArrayList;" "isEmpty" "()Z")))
                      (progn
                        (dex-invoke-virtual
                          (dex-check-cast "Landroid/animation/ValueAnimator;" result)
                          "Landroid/animation/ValueAnimator;"
                          "setValues"
                          "([Landroid/animation/PropertyValuesHolder;)V"
                          (dex-check-cast "[Landroid/animation/PropertyValuesHolder;"
                            (dex-invoke-virtual holders "Ljava/util/ArrayList;" "toArray"
                              "([Ljava/lang/Object;)[Ljava/lang/Object;"
                              (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 0))))
                        (when
                          (and
                            (let
                              ((%object-9 result))
                              (and
                                (dex-if-nez (dex-instance-of %object-9 "Landroid/animation/ObjectAnimator;"))
                                (progn
                                  (setq o (dex-check-cast "Landroid/animation/ObjectAnimator;" %object-9))
                                  t)))
                            (dex-if-eqz
                              (dex-invoke-virtual o "Landroid/animation/ObjectAnimator;" "getPropertyName"
                                "()Ljava/lang/String;")))
                          (dex-invoke-virtual o "Landroid/animation/ObjectAnimator;" "setPropertyName"
                            "(Ljava/lang/String;)V"
                            (dex-invoke-virtual
                              (dex-check-cast "Landroid/animation/PropertyValuesHolder;"
                                (dex-invoke-virtual holders "Ljava/util/ArrayList;" "get"
                                  "(I)Ljava/lang/Object;"
                                  0))
                              "Landroid/animation/PropertyValuesHolder;"
                              "getPropertyName"
                              "()Ljava/lang/String;"))))))
                  (return-from method result))))))))))
(defjava "Landroid/animation/AnimatorInflater;" "holder"
  "(Landroid/content/res/XmlResourceParser;Ljava/lang/String;)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((p :jobject) (name :jstring))
  :access (:private :static)
  (block method
    (let
      ((type (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getAttributeIntValue" "(Ljava/lang/String;Ljava/lang/String;I)I" (dex-sget-object "Landroid/animation/AnimatorInflater;" "ANDROID" "Ljava/lang/String;") (dex-const-string "valueType") 0)))
      (let
        ((from (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getAttributeValue" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/animation/AnimatorInflater;" "ANDROID" "Ljava/lang/String;") (dex-const-string "valueFrom"))))
        (let
          ((to (dex-invoke-interface p "Landroid/content/res/XmlResourceParser;" "getAttributeValue" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/animation/AnimatorInflater;" "ANDROID" "Ljava/lang/String;") (dex-const-string "valueTo"))))
          (when (and (dex-if-eqz to) (dex-if-eqz from)) (return-from method 0))
          (let
            ((color (b2i (or (or (dex-if-eq type 3) (and (dex-if-nez to) (dex-if-nez (dex-invoke-virtual to "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" (dex-const-string "#"))))) (and (dex-if-nez from) (dex-if-nez (dex-invoke-virtual from "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" (dex-const-string "#"))))))))
            (setq name (if (dex-if-nez name) name (dex-const-string "")))
            (when
              (or (dex-if-nez color) (dex-if-eq type 1))
              (let
                ((v (if (and (dex-if-nez from) (dex-if-nez to)) (let ((%array-1 (dex-new-array "[I" 2))) (dex-aput %array-1 0 (dex-double-to-int (dex-invoke-static "Landroid/animation/AnimatorInflater;" "number" "(Ljava/lang/String;Z)D" from color))) (dex-aput %array-1 1 (dex-double-to-int (dex-invoke-static "Landroid/animation/AnimatorInflater;" "number" "(Ljava/lang/String;Z)D" to color))) %array-1) (let ((%array-2 (dex-new-array "[I" 1))) (dex-aput %array-2 0 (dex-double-to-int (dex-invoke-static "Landroid/animation/AnimatorInflater;" "number" "(Ljava/lang/String;Z)D" (if (dex-if-nez to) to from) color))) %array-2))))
                (let
                  ((h (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofInt" "(Ljava/lang/String;[I)Landroid/animation/PropertyValuesHolder;" name v)))
                  (when
                    (dex-if-nez color)
                    (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setEvaluator"
                      "(Landroid/animation/TypeEvaluator;)V"
                      (dex-invoke-static "Landroid/animation/ArgbEvaluator;" "getInstance"
                        "()Landroid/animation/ArgbEvaluator;")))
                  (return-from method h))))
            (let
              ((v-2 (if (and (dex-if-nez from) (dex-if-nez to)) (let ((%array-3 (dex-new-array "[F" 2))) (dex-aput %array-3 0 (dex-double-to-float (dex-invoke-static "Landroid/animation/AnimatorInflater;" "number" "(Ljava/lang/String;Z)D" from 0))) (dex-aput %array-3 1 (dex-double-to-float (dex-invoke-static "Landroid/animation/AnimatorInflater;" "number" "(Ljava/lang/String;Z)D" to 0))) %array-3) (let ((%array-4 (dex-new-array "[F" 1))) (dex-aput %array-4 0 (dex-double-to-float (dex-invoke-static "Landroid/animation/AnimatorInflater;" "number" "(Ljava/lang/String;Z)D" (if (dex-if-nez to) to from) 0))) %array-4))))
              (return-from method
                (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofFloat"
                  "(Ljava/lang/String;[F)Landroid/animation/PropertyValuesHolder;"
                  name
                  v-2)))))))))
(defjava "Landroid/animation/AnimatorInflater;" "number" "(Ljava/lang/String;Z)D" :ret :jdouble :args
  ((s :jstring) (color :jboolean))
  :access (:private :static)
  (block method
    (dex-try
      (progn
        (when
          (dex-if-nez
            (dex-invoke-virtual s "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
              (dex-const-string "#")))
          (let
            ((v (dex-invoke-static "Ljava/lang/Long;" "parseLong" "(Ljava/lang/String;I)J" (dex-invoke-virtual s "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 1) 16)))
            (return-from method
              (dex-int-to-double
                (dex-long-to-int
                  (if
                    (dex-if-le (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I") 7)
                    (dex-or-long v 4278190080)
                    v))))))
        (let
          ((end 0))
          (block break-1
            (loop
              (unless
                (and
                  (dex-if-lt end (dex-invoke-virtual s "Ljava/lang/String;" "length" "()I"))
                  (dex-if-gez
                    (dex-invoke-virtual
                      (dex-const-string "+-.0123456789eE")
                      "Ljava/lang/String;"
                      "indexOf"
                      "(I)I"
                      (dex-invoke-virtual s "Ljava/lang/String;" "charAt" "(I)C" end))))
                (return-from break-1))
              (block continue-2 (setq end (dex-add-int end 1)))))
          (let
            ((v-2 (dex-invoke-static "Ljava/lang/Double;" "parseDouble" "(Ljava/lang/String;)D" (dex-invoke-virtual s "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 end))))
            (let
              ((unit (dex-invoke-virtual s "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" end)))
              (when
                (or
                  (or
                    (dex-if-nez
                      (dex-invoke-virtual unit "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                        (dex-const-string "dip")))
                    (dex-if-nez
                      (dex-invoke-virtual unit "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                        (dex-const-string "dp"))))
                  (dex-if-nez
                    (dex-invoke-virtual unit "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                      (dex-const-string "sp"))))
                (setq v-2
                  (dex-mul-double v-2
                    (dex-float-to-double
                      (dex-iget
                        (dex-invoke-static "Lsnx/android/Device;" "metrics" "()Landroid/util/DisplayMetrics;")
                        "Landroid/util/DisplayMetrics;"
                        "density"
                        "F")))))
              (return-from method v-2)))))
      (:catch ("Ljava/lang/RuntimeException;") e (return-from method (dex-int-to-double 0))))))
(defjava-class "Landroid/animation/AnimatorListenerAdapter;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/animation/Animator$AnimatorListener;" "Landroid/animation/Animator$AnimatorPauseListener;")
  :access (:public :abstract)
  :source "android/animation/AnimatorListenerAdapter.java")
(defjava "Landroid/animation/AnimatorListenerAdapter;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/animation/AnimatorListenerAdapter;" "onAnimationCancel" "(Landroid/animation/Animator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/animation/AnimatorListenerAdapter;" "onAnimationEnd" "(Landroid/animation/Animator;)V" :ret
  :void :args
  ((animation :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/animation/AnimatorListenerAdapter;" "onAnimationRepeat" "(Landroid/animation/Animator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/animation/AnimatorListenerAdapter;" "onAnimationStart" "(Landroid/animation/Animator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/animation/AnimatorListenerAdapter;" "onAnimationPause" "(Landroid/animation/Animator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/animation/AnimatorListenerAdapter;" "onAnimationResume" "(Landroid/animation/Animator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/animation/AnimatorSet;" :super "Landroid/animation/Animator;" :access
  (:public :final)
  :source "android/animation/AnimatorSet.java")
(defjava-field "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;" :type :jobject :access
  (:private))
(defjava-field "Landroid/animation/AnimatorSet;" "after" "Ljava/util/ArrayList;" :type :jobject :access
  (:private))
(defjava-field "Landroid/animation/AnimatorSet;" "done" "Ljava/util/ArrayList;" :type :jobject :access
  (:private))
(defjava-field "Landroid/animation/AnimatorSet;" "duration" "J" :type :jlong :access (:private))
(defjava-field "Landroid/animation/AnimatorSet;" "startDelay" "J" :type :jlong :access (:private))
(defjava-field "Landroid/animation/AnimatorSet;" "interpolator" "Landroid/animation/TimeInterpolator;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/animation/AnimatorSet;" "started" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/animation/AnimatorSet;" "childListener" "Landroid/animation/AnimatorListenerAdapter;"
  :type :jobject
  :access (:private))
(defjava "Landroid/animation/AnimatorSet;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/animation/Animator;" "<init>" "()V")
    (dex-iput-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/animation/AnimatorSet;" "after" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/animation/AnimatorSet;" "done" "Ljava/util/ArrayList;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))
    (dex-iput-wide this "Landroid/animation/AnimatorSet;" "duration" "J" (dex-int-to-long -1))
    (dex-iput-object this "Landroid/animation/AnimatorSet;" "childListener"
      "Landroid/animation/AnimatorListenerAdapter;"
      (let
        ((%new-4 (dex-new-instance "Landroid/animation/AnimatorSet$1;")))
        (dex-invoke-direct %new-4 "Landroid/animation/AnimatorSet$1;" "<init>"
          "(Landroid/animation/AnimatorSet;)V"
          this)
        %new-4))))
(defjava "Landroid/animation/AnimatorSet;" "add" "(Landroid/animation/Animator;Landroid/animation/Animator;)V"
  :ret :void
  :args ((a :jobject) (dependency :jobject))
  :access (:private)
  (block method
    (let
      ((i (dex-invoke-virtual (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "indexOf" "(Ljava/lang/Object;)I" a)))
      (if
        (dex-if-ltz i)
        (progn
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "add"
            "(Ljava/lang/Object;)Z"
            a)
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/animation/AnimatorSet;" "after" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "add"
            "(Ljava/lang/Object;)Z"
            dependency))
        (when
          (dex-if-nez dependency)
          (dex-check-cast "Landroid/animation/Animator;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/animation/AnimatorSet;" "after" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "set"
              "(ILjava/lang/Object;)Ljava/lang/Object;"
              i
              dependency)))))))
(defjava "Landroid/animation/AnimatorSet;" "play"
  "(Landroid/animation/Animator;)Landroid/animation/AnimatorSet$Builder;"
  :ret :jobject
  :args ((anim :jobject))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez anim)
        (let
          ((%new-1 (dex-new-instance "Landroid/animation/AnimatorSet$Builder;")))
          (dex-invoke-direct %new-1 "Landroid/animation/AnimatorSet$Builder;" "<init>"
            "(Landroid/animation/AnimatorSet;Landroid/animation/Animator;)V"
            this
            anim)
          %new-1)
        0))))
(defjava "Landroid/animation/AnimatorSet;" "playTogether" "([Landroid/animation/Animator;)V" :ret :void :args
  ((items :jarray))
  :access (:public :varargs)
  (block method
    (let
      ((%array-3 items) (%i-4 0) (a 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq a (dex-aget-object %array-3 %i-4))
          (block continue-2
            (dex-invoke-direct this "Landroid/animation/AnimatorSet;" "add"
              "(Landroid/animation/Animator;Landroid/animation/Animator;)V"
              a
              0))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/animation/AnimatorSet;" "playTogether" "(Ljava/util/Collection;)V" :ret :void :args
  ((items :jobject))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-interface items "Ljava/util/Collection;" "iterator" "()Ljava/util/Iterator;"))
        (a 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq a (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-direct this "Landroid/animation/AnimatorSet;" "add"
              "(Landroid/animation/Animator;Landroid/animation/Animator;)V"
              a
              0)))))))
(defjava "Landroid/animation/AnimatorSet;" "playSequentially" "([Landroid/animation/Animator;)V" :ret :void
  :args ((items :jarray))
  :access (:public :varargs)
  (block method
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless (dex-if-lt i (dex-array-length items)) (return-from break-1))
          (block continue-2
            (dex-invoke-direct this "Landroid/animation/AnimatorSet;" "add"
              "(Landroid/animation/Animator;Landroid/animation/Animator;)V"
              (dex-aget-object items i)
              (if (dex-if-gtz i) (dex-aget-object items (dex-sub-int i 1)) 0)))
          (setq i (dex-add-int i 1)))))))
(defjava "Landroid/animation/AnimatorSet;" "playSequentially" "(Ljava/util/List;)V" :ret :void :args
  ((items :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/animation/AnimatorSet;" "playSequentially"
      "([Landroid/animation/Animator;)V"
      (dex-check-cast "[Landroid/animation/Animator;"
        (dex-invoke-interface items "Ljava/util/List;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;"
          (dex-new-array "[Landroid/animation/Animator;" 0))))))
(defjava "Landroid/animation/AnimatorSet;" "getChildAnimations" "()Ljava/util/ArrayList;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
          (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;"))
        %new-1))))
(defjava "Landroid/animation/AnimatorSet;" "setDuration" "(J)Landroid/animation/AnimatorSet;" :ret :jobject
  :args ((duration :jlong))
  :access (:public)
  (block method
    (when
      (dex-if-ltz (dex-cmp-long duration (dex-int-to-long 0)))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "duration must be a value of zero or greater"))
          %new-1)))
    (dex-iput-wide this "Landroid/animation/AnimatorSet;" "duration" "J" duration)
    (return-from method this)))
(defjava "Landroid/animation/AnimatorSet;" "getDuration" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/animation/AnimatorSet;" "duration" "J"))))
(defjava "Landroid/animation/AnimatorSet;" "getStartDelay" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/animation/AnimatorSet;" "startDelay" "J"))))
(defjava "Landroid/animation/AnimatorSet;" "setStartDelay" "(J)V" :ret :void :args
  ((start-delay :jlong))
  :access (:public)
  (block method (dex-iput-wide this "Landroid/animation/AnimatorSet;" "startDelay" "J" start-delay)))
(defjava "Landroid/animation/AnimatorSet;" "setInterpolator" "(Landroid/animation/TimeInterpolator;)V" :ret
  :void :args
  ((interpolator :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/animation/AnimatorSet;" "interpolator"
      "Landroid/animation/TimeInterpolator;"
      interpolator)))
(defjava "Landroid/animation/AnimatorSet;" "getInterpolator" "()Landroid/animation/TimeInterpolator;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/animation/AnimatorSet;" "interpolator"
        "Landroid/animation/TimeInterpolator;"))))
(defjava "Landroid/animation/AnimatorSet;" "setTarget" "(Ljava/lang/Object;)V" :ret :void :args
  ((target :jobject))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (a 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq a (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual a "Landroid/animation/Animator;" "setTarget" "(Ljava/lang/Object;)V" target)))))))
(defjava "Landroid/animation/AnimatorSet;" "isStarted" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/animation/AnimatorSet;" "started" "Z"))))
(defjava "Landroid/animation/AnimatorSet;" "isRunning" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (a 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq a (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (when
              (dex-if-nez (dex-invoke-virtual a "Landroid/animation/Animator;" "isRunning" "()Z"))
              (return-from method 1))))))
    (return-from method 0)))
(defjava "Landroid/animation/AnimatorSet;" "start" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/animation/AnimatorSet;" "started" "Z"))
      (return-from method))
    (dex-iput-boolean this "Landroid/animation/AnimatorSet;" "started" "Z" 1)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/animation/AnimatorSet;" "done" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (a 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq a (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (progn
              (when
                (dex-if-gez
                  (dex-cmp-long
                    (dex-iget-wide this "Landroid/animation/AnimatorSet;" "duration" "J")
                    (dex-int-to-long 0)))
                (dex-invoke-virtual a "Landroid/animation/Animator;" "setDuration"
                  "(J)Landroid/animation/Animator;"
                  (dex-iget-wide this "Landroid/animation/AnimatorSet;" "duration" "J")))
              (when
                (dex-if-nez
                  (dex-iget-object this "Landroid/animation/AnimatorSet;" "interpolator"
                    "Landroid/animation/TimeInterpolator;"))
                (dex-invoke-virtual a "Landroid/animation/Animator;" "setInterpolator"
                  "(Landroid/animation/TimeInterpolator;)V"
                  (dex-iget-object this "Landroid/animation/AnimatorSet;" "interpolator"
                    "Landroid/animation/TimeInterpolator;")))
              (dex-invoke-virtual a "Landroid/animation/Animator;" "removeListener"
                "(Landroid/animation/Animator$AnimatorListener;)V"
                (dex-iget-object this "Landroid/animation/AnimatorSet;" "childListener"
                  "Landroid/animation/AnimatorListenerAdapter;"))
              (dex-invoke-virtual a "Landroid/animation/Animator;" "addListener"
                "(Landroid/animation/Animator$AnimatorListener;)V"
                (dex-iget-object this "Landroid/animation/AnimatorSet;" "childListener"
                  "Landroid/animation/AnimatorListenerAdapter;")))))))
    (when
      (dex-if-nez (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
      (let
        ((%iterator-6 (dex-invoke-virtual (let ((%new-7 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-7 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;")) %new-7) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
          (l 0))
        (block break-4
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-4))
            (setq l (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-5
              (dex-invoke-interface l "Landroid/animation/Animator$AnimatorListener;" "onAnimationStart"
                "(Landroid/animation/Animator;)V"
                this))))))
    (if
      (dex-if-gtz
        (dex-cmp-long
          (dex-iget-wide this "Landroid/animation/AnimatorSet;" "startDelay" "J")
          (dex-int-to-long 0)))
      (dex-invoke-virtual
        (let
          ((%new-8 (dex-new-instance "Landroid/os/Handler;")))
          (dex-invoke-direct %new-8 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
            (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
          %new-8)
        "Landroid/os/Handler;"
        "postDelayed"
        "(Ljava/lang/Runnable;J)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-virtual "Landroid/animation/AnimatorSet;" "startRoots" "()V")
          this)
        (dex-iget-wide this "Landroid/animation/AnimatorSet;" "startDelay" "J"))
      (dex-invoke-direct this "Landroid/animation/AnimatorSet;" "startRoots" "()V"))))
(defjava "Landroid/animation/AnimatorSet;" "startRoots" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/animation/AnimatorSet;" "started" "Z")))
      (return-from method))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "size"
                "()I"))
            (return-from break-1))
          (block continue-2
            (when
              (dex-if-eqz
                (dex-check-cast "Landroid/animation/Animator;"
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/animation/AnimatorSet;" "after" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "get"
                    "(I)Ljava/lang/Object;"
                    i)))
              (dex-invoke-virtual
                (dex-check-cast "Landroid/animation/Animator;"
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "get"
                    "(I)Ljava/lang/Object;"
                    i))
                "Landroid/animation/Animator;"
                "start"
                "()V")))
          (setq i (dex-add-int i 1)))))
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "isEmpty"
          "()Z"))
      (dex-invoke-direct this "Landroid/animation/AnimatorSet;" "finish" "()V"))))
(defjava "Landroid/animation/AnimatorSet;" "childEnded" "(Landroid/animation/Animator;)V" :ret :void :args
  ((a :jobject))
  :access (:private)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/animation/AnimatorSet;" "started" "Z")))
      (return-from method))
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/animation/AnimatorSet;" "done" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "contains"
            "(Ljava/lang/Object;)Z"
            a)))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/animation/AnimatorSet;" "done" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        a))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless
            (dex-if-lt i
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "size"
                "()I"))
            (return-from break-1))
          (block continue-2
            (when
              (and
                (dex-if-eq
                  (dex-check-cast "Landroid/animation/Animator;"
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/animation/AnimatorSet;" "after" "Ljava/util/ArrayList;")
                      "Ljava/util/ArrayList;"
                      "get"
                      "(I)Ljava/lang/Object;"
                      i))
                  a)
                (not
                  (dex-if-nez
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/animation/AnimatorSet;" "done" "Ljava/util/ArrayList;")
                      "Ljava/util/ArrayList;"
                      "contains"
                      "(Ljava/lang/Object;)Z"
                      (dex-check-cast "Landroid/animation/Animator;"
                        (dex-invoke-virtual
                          (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes"
                            "Ljava/util/ArrayList;")
                          "Ljava/util/ArrayList;"
                          "get"
                          "(I)Ljava/lang/Object;"
                          i))))))
              (dex-invoke-virtual
                (dex-check-cast "Landroid/animation/Animator;"
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "get"
                    "(I)Ljava/lang/Object;"
                    i))
                "Landroid/animation/Animator;"
                "start"
                "()V")))
          (setq i (dex-add-int i 1)))))
    (when
      (dex-if-eq
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/animation/AnimatorSet;" "done" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "size"
          "()I")
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "size"
          "()I"))
      (dex-invoke-direct this "Landroid/animation/AnimatorSet;" "finish" "()V"))))
(defjava "Landroid/animation/AnimatorSet;" "finish" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (dex-iput-boolean this "Landroid/animation/AnimatorSet;" "started" "Z" 0)
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (a 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq a (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual a "Landroid/animation/Animator;" "removeListener"
              "(Landroid/animation/Animator$AnimatorListener;)V"
              (dex-iget-object this "Landroid/animation/AnimatorSet;" "childListener"
                "Landroid/animation/AnimatorListenerAdapter;"))))))
    (when
      (dex-if-nez (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
      (let
        ((%iterator-6 (dex-invoke-virtual (let ((%new-7 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-7 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;")) %new-7) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
          (l 0))
        (block break-4
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-4))
            (setq l (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-5
              (dex-invoke-interface l "Landroid/animation/Animator$AnimatorListener;" "onAnimationEnd"
                "(Landroid/animation/Animator;)V"
                this))))))))
(defjava "Landroid/animation/AnimatorSet;" "cancel" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/animation/AnimatorSet;" "started" "Z")))
      (return-from method))
    (dex-iput-boolean this "Landroid/animation/AnimatorSet;" "started" "Z" 0)
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (a 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq a (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (when
              (dex-if-nez (dex-invoke-virtual a "Landroid/animation/Animator;" "isRunning" "()Z"))
              (dex-invoke-virtual a "Landroid/animation/Animator;" "cancel" "()V"))))))
    (let
      ((%iterator-6 (dex-invoke-virtual (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (a-2 0))
      (block break-4
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-4))
          (setq a-2 (dex-invoke-interface %iterator-6 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-5
            (dex-invoke-virtual a-2 "Landroid/animation/Animator;" "removeListener"
              "(Landroid/animation/Animator$AnimatorListener;)V"
              (dex-iget-object this "Landroid/animation/AnimatorSet;" "childListener"
                "Landroid/animation/AnimatorListenerAdapter;"))))))
    (when
      (dex-if-nez (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
      (let
        ((%iterator-9 (dex-invoke-virtual (let ((%new-10 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-10 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;")) %new-10) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
          (l 0))
        (block break-7
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-9 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-7))
            (setq l (dex-invoke-interface %iterator-9 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-8
              (progn
                (dex-invoke-interface l "Landroid/animation/Animator$AnimatorListener;" "onAnimationCancel"
                  "(Landroid/animation/Animator;)V"
                  this)
                (dex-invoke-interface l "Landroid/animation/Animator$AnimatorListener;" "onAnimationEnd"
                  "(Landroid/animation/Animator;)V"
                  this)))))))))
(defjava "Landroid/animation/AnimatorSet;" "end" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/animation/AnimatorSet;" "started" "Z")))
      (dex-invoke-virtual this "Landroid/animation/AnimatorSet;" "start" "()V"))
    (let
      ((%iterator-3 (dex-invoke-virtual (let ((%new-4 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;")) %new-4) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (a 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq a (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (progn
              (when
                (not (dex-if-nez (dex-iget-boolean this "Landroid/animation/AnimatorSet;" "started" "Z")))
                (return-from break-1))
              (when
                (dex-if-nez
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/animation/AnimatorSet;" "done" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "contains"
                    "(Ljava/lang/Object;)Z"
                    a))
                (return-from continue-2))
              (when
                (not (dex-if-nez (dex-invoke-virtual a "Landroid/animation/Animator;" "isRunning" "()Z")))
                (dex-invoke-virtual a "Landroid/animation/Animator;" "start" "()V"))
              (dex-invoke-virtual a "Landroid/animation/Animator;" "end" "()V")
              (when
                (not
                  (dex-if-nez
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/animation/AnimatorSet;" "done" "Ljava/util/ArrayList;")
                      "Ljava/util/ArrayList;"
                      "contains"
                      "(Ljava/lang/Object;)Z"
                      a)))
                (dex-invoke-direct this "Landroid/animation/AnimatorSet;" "childEnded"
                  "(Landroid/animation/Animator;)V"
                  a)))))))))
(defjava "Landroid/animation/AnimatorSet;" "clone" "()Landroid/animation/AnimatorSet;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((s (dex-check-cast "Landroid/animation/AnimatorSet;" (dex-invoke-super this "Landroid/animation/Animator;" "clone" "()Landroid/animation/Animator;"))))
      (dex-iput-object s "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;"
        (let
          ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
          %new-1))
      (dex-iput-object s "Landroid/animation/AnimatorSet;" "after" "Ljava/util/ArrayList;"
        (let
          ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
          %new-2))
      (dex-iput-object s "Landroid/animation/AnimatorSet;" "done" "Ljava/util/ArrayList;"
        (let
          ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
          %new-3))
      (dex-iput-boolean s "Landroid/animation/AnimatorSet;" "started" "Z" 0)
      (when
        (dex-if-nez (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
        (dex-iput-object s "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"
          (let
            ((%new-4 (dex-new-instance "Ljava/util/ArrayList;")))
            (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
              (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
            %new-4)))
      (dex-iput-object s "Landroid/animation/AnimatorSet;" "childListener"
        "Landroid/animation/AnimatorListenerAdapter;"
        (let
          ((%new-5 (dex-new-instance "Landroid/animation/AnimatorSet$2;")))
          (dex-invoke-direct %new-5 "Landroid/animation/AnimatorSet$2;" "<init>"
            "(Landroid/animation/AnimatorSet;Landroid/animation/AnimatorSet;)V"
            this
            s)
          %new-5))
      (let
        ((%iterator-8 (dex-invoke-virtual (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
          (a 0))
        (block break-6
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-8 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-6))
            (setq a (dex-invoke-interface %iterator-8 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-7
              (let
                ((c (dex-invoke-virtual a "Landroid/animation/Animator;" "clone" "()Landroid/animation/Animator;")))
                (dex-invoke-virtual c "Landroid/animation/Animator;" "removeListener"
                  "(Landroid/animation/Animator$AnimatorListener;)V"
                  (dex-iget-object this "Landroid/animation/AnimatorSet;" "childListener"
                    "Landroid/animation/AnimatorListenerAdapter;"))
                (dex-invoke-virtual
                  (dex-iget-object s "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;")
                  "Ljava/util/ArrayList;"
                  "add"
                  "(Ljava/lang/Object;)Z"
                  c))))))
      (let
        ((%iterator-11 (dex-invoke-virtual (dex-iget-object this "Landroid/animation/AnimatorSet;" "after" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
          (d 0))
        (block break-9
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-11 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-9))
            (setq d (dex-invoke-interface %iterator-11 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-10
              (dex-invoke-virtual
                (dex-iget-object s "Landroid/animation/AnimatorSet;" "after" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "add"
                "(Ljava/lang/Object;)Z"
                (if
                  (dex-if-nez d)
                  (dex-check-cast "Landroid/animation/Animator;"
                    (dex-invoke-virtual
                      (dex-iget-object s "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;")
                      "Ljava/util/ArrayList;"
                      "get"
                      "(I)Ljava/lang/Object;"
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/animation/AnimatorSet;" "nodes" "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "indexOf"
                        "(Ljava/lang/Object;)I"
                        d)))
                  0))))))
      (return-from method s))))
(defjava-class "Landroid/animation/AnimatorSet$1;" :super "Landroid/animation/AnimatorListenerAdapter;" :source
  "android/animation/AnimatorSet.java")
(defjava-field "Landroid/animation/AnimatorSet$1;" "this$0" "Landroid/animation/AnimatorSet;" :type :jobject
  :access (:final :synthetic))
(defjava "Landroid/animation/AnimatorSet$1;" "<init>" "(Landroid/animation/AnimatorSet;)V" :ret :void :args
  ((%outer :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/animation/AnimatorSet$1;" "this$0" "Landroid/animation/AnimatorSet;" %outer)
    (dex-invoke-direct this "Landroid/animation/AnimatorListenerAdapter;" "<init>" "()V")))
(defjava "Landroid/animation/AnimatorSet$1;" "onAnimationEnd" "(Landroid/animation/Animator;)V" :ret :void
  :args ((animation :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct
      (dex-iget-object this "Landroid/animation/AnimatorSet$1;" "this$0" "Landroid/animation/AnimatorSet;")
      "Landroid/animation/AnimatorSet;"
      "childEnded"
      "(Landroid/animation/Animator;)V"
      animation)))
(defjava-class "Landroid/animation/AnimatorSet$Builder;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/animation/AnimatorSet.java"
  :outer "Landroid/animation/AnimatorSet;")
(defjava-field "Landroid/animation/AnimatorSet$Builder;" "this$0" "Landroid/animation/AnimatorSet;" :type
  :jobject :access
  (:final :synthetic))
(defjava-field "Landroid/animation/AnimatorSet$Builder;" "anchor" "Landroid/animation/Animator;" :type :jobject
  :access (:private :final))
(defjava "Landroid/animation/AnimatorSet$Builder;" "<init>"
  "(Landroid/animation/AnimatorSet;Landroid/animation/Animator;)V"
  :ret :void
  :args ((%outer :jobject) (anchor :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/animation/AnimatorSet$Builder;" "this$0" "Landroid/animation/AnimatorSet;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/animation/AnimatorSet$Builder;" "anchor" "Landroid/animation/Animator;"
      anchor)
    (dex-invoke-direct
      (dex-iget-object this "Landroid/animation/AnimatorSet$Builder;" "this$0"
        "Landroid/animation/AnimatorSet;")
      "Landroid/animation/AnimatorSet;"
      "add"
      "(Landroid/animation/Animator;Landroid/animation/Animator;)V"
      anchor
      0)))
(defjava "Landroid/animation/AnimatorSet$Builder;" "with"
  "(Landroid/animation/Animator;)Landroid/animation/AnimatorSet$Builder;"
  :ret :jobject
  :args ((anim :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct
      (dex-iget-object this "Landroid/animation/AnimatorSet$Builder;" "this$0"
        "Landroid/animation/AnimatorSet;")
      "Landroid/animation/AnimatorSet;"
      "add"
      "(Landroid/animation/Animator;Landroid/animation/Animator;)V"
      anim
      (dex-check-cast "Landroid/animation/Animator;"
        (dex-invoke-virtual
          (dex-iget-object
            (dex-iget-object this "Landroid/animation/AnimatorSet$Builder;" "this$0"
              "Landroid/animation/AnimatorSet;")
            "Landroid/animation/AnimatorSet;"
            "after"
            "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "get"
          "(I)Ljava/lang/Object;"
          (dex-invoke-virtual
            (dex-iget-object
              (dex-iget-object this "Landroid/animation/AnimatorSet$Builder;" "this$0"
                "Landroid/animation/AnimatorSet;")
              "Landroid/animation/AnimatorSet;"
              "nodes"
              "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "indexOf"
            "(Ljava/lang/Object;)I"
            (dex-iget-object this "Landroid/animation/AnimatorSet$Builder;" "anchor"
              "Landroid/animation/Animator;")))))
    (return-from method this)))
(defjava "Landroid/animation/AnimatorSet$Builder;" "before"
  "(Landroid/animation/Animator;)Landroid/animation/AnimatorSet$Builder;"
  :ret :jobject
  :args ((anim :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct
      (dex-iget-object this "Landroid/animation/AnimatorSet$Builder;" "this$0"
        "Landroid/animation/AnimatorSet;")
      "Landroid/animation/AnimatorSet;"
      "add"
      "(Landroid/animation/Animator;Landroid/animation/Animator;)V"
      anim
      (dex-iget-object this "Landroid/animation/AnimatorSet$Builder;" "anchor" "Landroid/animation/Animator;"))
    (return-from method this)))
(defjava "Landroid/animation/AnimatorSet$Builder;" "after"
  "(Landroid/animation/Animator;)Landroid/animation/AnimatorSet$Builder;"
  :ret :jobject
  :args ((anim :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct
      (dex-iget-object this "Landroid/animation/AnimatorSet$Builder;" "this$0"
        "Landroid/animation/AnimatorSet;")
      "Landroid/animation/AnimatorSet;"
      "add"
      "(Landroid/animation/Animator;Landroid/animation/Animator;)V"
      anim
      0)
    (dex-check-cast "Landroid/animation/Animator;"
      (dex-invoke-virtual
        (dex-iget-object
          (dex-iget-object this "Landroid/animation/AnimatorSet$Builder;" "this$0"
            "Landroid/animation/AnimatorSet;")
          "Landroid/animation/AnimatorSet;"
          "after"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "set"
        "(ILjava/lang/Object;)Ljava/lang/Object;"
        (dex-invoke-virtual
          (dex-iget-object
            (dex-iget-object this "Landroid/animation/AnimatorSet$Builder;" "this$0"
              "Landroid/animation/AnimatorSet;")
            "Landroid/animation/AnimatorSet;"
            "nodes"
            "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "indexOf"
          "(Ljava/lang/Object;)I"
          (dex-iget-object this "Landroid/animation/AnimatorSet$Builder;" "anchor"
            "Landroid/animation/Animator;"))
        anim))
    (return-from method this)))
(defjava "Landroid/animation/AnimatorSet$Builder;" "after" "(J)Landroid/animation/AnimatorSet$Builder;" :ret
  :jobject :args
  ((delay :jlong))
  :access (:public)
  (block method
    (let
      ((wait (dex-invoke-static "Landroid/animation/ValueAnimator;" "ofFloat" "([F)Landroid/animation/ValueAnimator;" (let ((%varargs-1 (dex-new-array "[F" 2))) (dex-aput %varargs-1 0 (dex-int-to-float 0)) (dex-aput %varargs-1 1 (dex-int-to-float 1)) %varargs-1))))
      (dex-invoke-virtual wait "Landroid/animation/ValueAnimator;" "setDuration"
        "(J)Landroid/animation/ValueAnimator;"
        delay)
      (return-from method
        (dex-invoke-virtual this "Landroid/animation/AnimatorSet$Builder;" "after"
          "(Landroid/animation/Animator;)Landroid/animation/AnimatorSet$Builder;"
          wait)))))
(defjava-class "Landroid/animation/AnimatorSet$2;" :super "Landroid/animation/AnimatorListenerAdapter;" :source
  "android/animation/AnimatorSet.java")
(defjava-field "Landroid/animation/AnimatorSet$2;" "this$0" "Landroid/animation/AnimatorSet;" :type :jobject
  :access (:final :synthetic))
(defjava-field "Landroid/animation/AnimatorSet$2;" "val$s" "Landroid/animation/AnimatorSet;" :type :jobject
  :access (:final :synthetic))
(defjava "Landroid/animation/AnimatorSet$2;" "<init>"
  "(Landroid/animation/AnimatorSet;Landroid/animation/AnimatorSet;)V"
  :ret :void
  :args ((%outer :jobject) (s :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/animation/AnimatorSet$2;" "this$0" "Landroid/animation/AnimatorSet;" %outer)
    (dex-iput-object this "Landroid/animation/AnimatorSet$2;" "val$s" "Landroid/animation/AnimatorSet;" s)
    (dex-invoke-direct this "Landroid/animation/AnimatorListenerAdapter;" "<init>" "()V")))
(defjava "Landroid/animation/AnimatorSet$2;" "onAnimationEnd" "(Landroid/animation/Animator;)V" :ret :void
  :args ((animation :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct
      (dex-iget-object this "Landroid/animation/AnimatorSet$2;" "val$s" "Landroid/animation/AnimatorSet;")
      "Landroid/animation/AnimatorSet;"
      "childEnded"
      "(Landroid/animation/Animator;)V"
      animation)))
(defjava-class "Landroid/animation/ArgbEvaluator;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/animation/TypeEvaluator;")
  :access (:public)
  :source "android/animation/ArgbEvaluator.java")
(defjava-field "Landroid/animation/ArgbEvaluator;" "INSTANCE" "Landroid/animation/ArgbEvaluator;" :type
  :jobject :access
  (:private :static :final))
(defjava "Landroid/animation/ArgbEvaluator;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/animation/ArgbEvaluator;" "getInstance" "()Landroid/animation/ArgbEvaluator;" :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/animation/ArgbEvaluator;" "INSTANCE" "Landroid/animation/ArgbEvaluator;"))))
(defjava "Landroid/animation/ArgbEvaluator;" "evaluate"
  "(FLjava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
  :ret :jobject
  :args ((fraction :jfloat) (start-value :jobject) (end-value :jobject))
  :access (:public)
  (block method
    (let
      ((a (dex-invoke-virtual (dex-check-cast "Ljava/lang/Integer;" start-value) "Ljava/lang/Integer;" "intValue" "()I")))
      (let
        ((b (dex-invoke-virtual (dex-check-cast "Ljava/lang/Integer;" end-value) "Ljava/lang/Integer;" "intValue" "()I")))
        (let
          ((r 0))
          (let*
            ((shift 0))
            (block break-1
              (loop
                (unless (dex-if-lt shift 32) (return-from break-1))
                (block continue-2
                  (let
                    ((x (dex-div-float (dex-int-to-float (dex-and-int (dex-ushr-int a shift) 255)) (dex-const-float #x437F0000))))
                    (let
                      ((y (dex-div-float (dex-int-to-float (dex-and-int (dex-ushr-int b shift) 255)) (dex-const-float #x437F0000))))
                      (let
                        ((v 0))
                        (if
                          (dex-if-eq shift 24)
                          (setq v (dex-add-float x (dex-mul-float fraction (dex-sub-float y x))))
                          (setq v
                            (dex-double-to-float
                              (dex-invoke-static "Ljava/lang/Math;" "pow" "(DD)D"
                                (dex-add-double
                                  (dex-invoke-static "Ljava/lang/Math;" "pow" "(DD)D"
                                    (dex-float-to-double x)
                                    (dex-const-double #x400199999999999A))
                                  (dex-mul-double
                                    (dex-float-to-double fraction)
                                    (dex-sub-double
                                      (dex-invoke-static "Ljava/lang/Math;" "pow" "(DD)D"
                                        (dex-float-to-double y)
                                        (dex-const-double #x400199999999999A))
                                      (dex-invoke-static "Ljava/lang/Math;" "pow" "(DD)D"
                                        (dex-float-to-double x)
                                        (dex-const-double #x400199999999999A)))))
                                (dex-div-double (dex-int-to-double 1) (dex-const-double #x400199999999999A))))))
                        (setq r
                          (dex-or-int r
                            (dex-shl-int
                              (dex-invoke-static "Ljava/lang/Math;" "round" "(F)I"
                                (dex-mul-float
                                  (dex-invoke-static "Ljava/lang/Math;" "max" "(FF)F"
                                    (dex-int-to-float 0)
                                    (dex-invoke-static "Ljava/lang/Math;" "min" "(FF)F"
                                      (dex-int-to-float 1)
                                      v))
                                  (dex-int-to-float 255)))
                              shift)))))))
                (setq shift (dex-add-int shift 8)))))
          (return-from method (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" r)))))))
(defjava "Landroid/animation/ArgbEvaluator;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/animation/ArgbEvaluator;" "INSTANCE" "Landroid/animation/ArgbEvaluator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/animation/ArgbEvaluator;")))
        (dex-invoke-direct %new-1 "Landroid/animation/ArgbEvaluator;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/animation/FloatEvaluator;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/animation/TypeEvaluator;")
  :access (:public)
  :source "android/animation/FloatEvaluator.java")
(defjava "Landroid/animation/FloatEvaluator;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/animation/FloatEvaluator;" "evaluate"
  "(FLjava/lang/Number;Ljava/lang/Number;)Ljava/lang/Float;"
  :ret :jobject
  :args ((fraction :jfloat) (start-value :jobject) (end-value :jobject))
  :access (:public)
  (block method
    (let
      ((start (dex-invoke-virtual start-value "Ljava/lang/Number;" "floatValue" "()F")))
      (return-from method
        (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;"
          (dex-add-float start
            (dex-mul-float fraction
              (dex-sub-float (dex-invoke-virtual end-value "Ljava/lang/Number;" "floatValue" "()F") start))))))))
(defjava-class "Landroid/animation/IntEvaluator;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/animation/TypeEvaluator;")
  :access (:public)
  :source "android/animation/IntEvaluator.java")
(defjava "Landroid/animation/IntEvaluator;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/animation/IntEvaluator;" "evaluate"
  "(FLjava/lang/Integer;Ljava/lang/Integer;)Ljava/lang/Integer;"
  :ret :jobject
  :args ((fraction :jfloat) (start-value :jobject) (end-value :jobject))
  :access (:public)
  (block method
    (let
      ((start (dex-invoke-virtual start-value "Ljava/lang/Integer;" "intValue" "()I")))
      (return-from method
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
          (dex-float-to-int
            (dex-add-float
              (dex-int-to-float start)
              (dex-mul-float fraction
                (dex-int-to-float
                  (dex-sub-int (dex-invoke-virtual end-value "Ljava/lang/Integer;" "intValue" "()I") start))))))))))
(defjava-class "Landroid/animation/Keyframe;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public :abstract)
  :source "android/animation/Keyframe.java")
(defjava-field "Landroid/animation/Keyframe;" "fraction" "F" :type :jfloat)
(defjava-field "Landroid/animation/Keyframe;" "type" "Ljava/lang/Class;" :type :jclass)
(defjava-field "Landroid/animation/Keyframe;" "hasValue" "Z" :type :jboolean)
(defjava-field "Landroid/animation/Keyframe;" "interpolator" "Landroid/animation/TimeInterpolator;" :type
  :jobject :access
  (:private))
(defjava "Landroid/animation/Keyframe;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/animation/Keyframe;" "ofFloat" "(FF)Landroid/animation/Keyframe;" :ret :jobject :args
  ((fraction :jfloat) (value :jfloat))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/animation/Keyframe$Simple;")))
        (dex-invoke-direct %new-1 "Landroid/animation/Keyframe$Simple;" "<init>"
          "(FLjava/lang/Class;Ljava/lang/Object;)V"
          fraction
          (dex-const-class "F")
          (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;" value))
        %new-1))))
(defjava "Landroid/animation/Keyframe;" "ofFloat" "(F)Landroid/animation/Keyframe;" :ret :jobject :args
  ((fraction :jfloat))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/animation/Keyframe$Simple;")))
        (dex-invoke-direct %new-1 "Landroid/animation/Keyframe$Simple;" "<init>"
          "(FLjava/lang/Class;Ljava/lang/Object;)V"
          fraction
          (dex-const-class "F")
          0)
        %new-1))))
(defjava "Landroid/animation/Keyframe;" "ofInt" "(FI)Landroid/animation/Keyframe;" :ret :jobject :args
  ((fraction :jfloat) (value :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/animation/Keyframe$Simple;")))
        (dex-invoke-direct %new-1 "Landroid/animation/Keyframe$Simple;" "<init>"
          "(FLjava/lang/Class;Ljava/lang/Object;)V"
          fraction
          (dex-const-class "I")
          (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" value))
        %new-1))))
(defjava "Landroid/animation/Keyframe;" "ofInt" "(F)Landroid/animation/Keyframe;" :ret :jobject :args
  ((fraction :jfloat))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/animation/Keyframe$Simple;")))
        (dex-invoke-direct %new-1 "Landroid/animation/Keyframe$Simple;" "<init>"
          "(FLjava/lang/Class;Ljava/lang/Object;)V"
          fraction
          (dex-const-class "I")
          0)
        %new-1))))
(defjava "Landroid/animation/Keyframe;" "ofObject" "(FLjava/lang/Object;)Landroid/animation/Keyframe;" :ret
  :jobject :args
  ((fraction :jfloat) (value :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/animation/Keyframe$Simple;")))
        (dex-invoke-direct %new-1 "Landroid/animation/Keyframe$Simple;" "<init>"
          "(FLjava/lang/Class;Ljava/lang/Object;)V"
          fraction
          (dex-const-class "Ljava/lang/Object;")
          value)
        %new-1))))
(defjava "Landroid/animation/Keyframe;" "ofObject" "(F)Landroid/animation/Keyframe;" :ret :jobject :args
  ((fraction :jfloat))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/animation/Keyframe$Simple;")))
        (dex-invoke-direct %new-1 "Landroid/animation/Keyframe$Simple;" "<init>"
          "(FLjava/lang/Class;Ljava/lang/Object;)V"
          fraction
          (dex-const-class "Ljava/lang/Object;")
          0)
        %new-1))))
(defjava "Landroid/animation/Keyframe;" "hasValue" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/animation/Keyframe;" "hasValue" "Z"))))
(defjava "Landroid/animation/Keyframe;" "getValue" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/animation/Keyframe;" "setValue" "(Ljava/lang/Object;)V" :ret :void :args
  ((value :jobject))
  :access (:public :abstract))
(defjava "Landroid/animation/Keyframe;" "getFraction" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/animation/Keyframe;" "fraction" "F"))))
(defjava "Landroid/animation/Keyframe;" "setFraction" "(F)V" :ret :void :args
  ((fraction :jfloat))
  :access (:public)
  (block method (dex-iput this "Landroid/animation/Keyframe;" "fraction" "F" fraction)))
(defjava "Landroid/animation/Keyframe;" "getInterpolator" "()Landroid/animation/TimeInterpolator;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/animation/Keyframe;" "interpolator"
        "Landroid/animation/TimeInterpolator;"))))
(defjava "Landroid/animation/Keyframe;" "setInterpolator" "(Landroid/animation/TimeInterpolator;)V" :ret :void
  :args ((interpolator :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/animation/Keyframe;" "interpolator" "Landroid/animation/TimeInterpolator;"
      interpolator)))
(defjava "Landroid/animation/Keyframe;" "getType" "()Ljava/lang/Class;" :ret :jclass :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/animation/Keyframe;" "type" "Ljava/lang/Class;"))))
(defjava "Landroid/animation/Keyframe;" "clone" "()Landroid/animation/Keyframe;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/animation/Keyframe$Simple;" :super "Landroid/animation/Keyframe;" :access
  (:private :static :final)
  :source "android/animation/Keyframe.java"
  :outer "Landroid/animation/Keyframe;")
(defjava-field "Landroid/animation/Keyframe$Simple;" "value" "Ljava/lang/Object;" :type :jobject :access
  (:private))
(defjava "Landroid/animation/Keyframe$Simple;" "<init>" "(FLjava/lang/Class;Ljava/lang/Object;)V" :ret :void
  :args ((fraction :jfloat) (type :jclass) (value :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/animation/Keyframe;" "<init>" "()V")
    (dex-iput this "Landroid/animation/Keyframe;" "fraction" "F" fraction)
    (dex-iput-object this "Landroid/animation/Keyframe;" "type" "Ljava/lang/Class;" type)
    (dex-invoke-virtual this "Landroid/animation/Keyframe$Simple;" "setValue" "(Ljava/lang/Object;)V" value)
    (dex-iput-boolean this "Landroid/animation/Keyframe;" "hasValue" "Z" (b2i (dex-if-nez value)))))
(defjava "Landroid/animation/Keyframe$Simple;" "getValue" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/animation/Keyframe$Simple;" "value" "Ljava/lang/Object;"))
      (return-from method
        (dex-iget-object this "Landroid/animation/Keyframe$Simple;" "value" "Ljava/lang/Object;")))
    (return-from method
      (if
        (dex-if-eq
          (dex-iget-object this "Landroid/animation/Keyframe;" "type" "Ljava/lang/Class;")
          (dex-const-class "F"))
        (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;" (dex-const-float #x0))
        (if
          (dex-if-eq
            (dex-iget-object this "Landroid/animation/Keyframe;" "type" "Ljava/lang/Class;")
            (dex-const-class "I"))
          (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" 0)
          0)))))
(defjava "Landroid/animation/Keyframe$Simple;" "setValue" "(Ljava/lang/Object;)V" :ret :void :args
  ((value :jobject))
  :access (:public)
  (let
    ((n 0) (n-2 0))
    (block method
      (if
        (and
          (let
            ((%object-1 value))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Number;"))
              (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-1)) t)))
          (dex-if-eq
            (dex-iget-object this "Landroid/animation/Keyframe;" "type" "Ljava/lang/Class;")
            (dex-const-class "F")))
        (setq value
          (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;"
            (dex-invoke-virtual n "Ljava/lang/Number;" "floatValue" "()F")))
        (when
          (and
            (let
              ((%object-2 value))
              (and
                (dex-if-nez (dex-instance-of %object-2 "Ljava/lang/Number;"))
                (progn (setq n-2 (dex-check-cast "Ljava/lang/Number;" %object-2)) t)))
            (dex-if-eq
              (dex-iget-object this "Landroid/animation/Keyframe;" "type" "Ljava/lang/Class;")
              (dex-const-class "I")))
          (setq value
            (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
              (dex-invoke-virtual n-2 "Ljava/lang/Number;" "intValue" "()I")))))
      (dex-iput-object this "Landroid/animation/Keyframe$Simple;" "value" "Ljava/lang/Object;" value)
      (dex-iput-boolean this "Landroid/animation/Keyframe;" "hasValue" "Z" (b2i (dex-if-nez value))))))
(defjava "Landroid/animation/Keyframe$Simple;" "clone" "()Landroid/animation/Keyframe;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((k (let ((%new-1 (dex-new-instance "Landroid/animation/Keyframe$Simple;"))) (dex-invoke-direct %new-1 "Landroid/animation/Keyframe$Simple;" "<init>" "(FLjava/lang/Class;Ljava/lang/Object;)V" (dex-iget this "Landroid/animation/Keyframe;" "fraction" "F") (dex-iget-object this "Landroid/animation/Keyframe;" "type" "Ljava/lang/Class;") (dex-iget-object this "Landroid/animation/Keyframe$Simple;" "value" "Ljava/lang/Object;")) %new-1)))
      (dex-invoke-virtual k "Landroid/animation/Keyframe$Simple;" "setInterpolator"
        "(Landroid/animation/TimeInterpolator;)V"
        (dex-invoke-virtual this "Landroid/animation/Keyframe$Simple;" "getInterpolator"
          "()Landroid/animation/TimeInterpolator;"))
      (return-from method k))))
(defjava-class "Landroid/animation/LayoutTransition;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/animation/LayoutTransition.java")
(defjava-field "Landroid/animation/LayoutTransition;" "CHANGE_APPEARING" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/animation/LayoutTransition;" "CHANGE_DISAPPEARING" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/animation/LayoutTransition;" "APPEARING" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/animation/LayoutTransition;" "DISAPPEARING" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/animation/LayoutTransition;" "CHANGING" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava "Landroid/animation/LayoutTransition;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/animation/LayoutTransition;" "enableTransitionType" "(I)V" :ret :void :args
  ((transition-type :jint))
  :access (:public)
  (block method))
(defjava "Landroid/animation/LayoutTransition;" "disableTransitionType" "(I)V" :ret :void :args
  ((transition-type :jint))
  :access (:public)
  (block method))
(defjava "Landroid/animation/LayoutTransition;" "setDuration" "(J)V" :ret :void :args
  ((duration :jlong))
  :access (:public)
  (block method))
(defjava "Landroid/animation/LayoutTransition;" "setAnimateParentHierarchy" "(Z)V" :ret :void :args
  ((animate-parent-hierarchy :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/animation/LayoutTransition;" "isChangingLayout" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/animation/ObjectAnimator;" :super "Landroid/animation/ValueAnimator;" :access
  (:public :final)
  :source "android/animation/ObjectAnimator.java")
(defjava-field "Landroid/animation/ObjectAnimator;" "autoCancelled" "Ljava/util/Set;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/animation/ObjectAnimator;" "target" "Ljava/lang/Object;" :type :jobject :access
  (:private))
(defjava-field "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/animation/ObjectAnimator;" "autoCancel" "Z" :type :jboolean :access (:private))
(defjava "Landroid/animation/ObjectAnimator;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/animation/ValueAnimator;" "<init>" "()V")))
(defjava "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" :ret :void
  :args ((target :jobject) (property-name :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Landroid/animation/ValueAnimator;" "<init>" "()V")
    (dex-iput-object this "Landroid/animation/ObjectAnimator;" "target" "Ljava/lang/Object;" target)
    (dex-iput-object this "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;"
      property-name)))
(defjava "Landroid/animation/ObjectAnimator;" "ofFloat"
  "(Ljava/lang/Object;Ljava/lang/String;[F)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (property-name :jstring) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target property-name) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-2 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofFloat"
              "(Ljava/lang/String;[F)Landroid/animation/PropertyValuesHolder;"
              property-name
              values))
          %varargs-2))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofFloat"
  "(Ljava/lang/Object;Landroid/util/Property;[F)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (property :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target (dex-invoke-virtual property "Landroid/util/Property;" "getName" "()Ljava/lang/String;")) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-2 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofFloat"
              "(Landroid/util/Property;[F)Landroid/animation/PropertyValuesHolder;"
              property
              values))
          %varargs-2))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofInt"
  "(Ljava/lang/Object;Ljava/lang/String;[I)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (property-name :jstring) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target property-name) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-2 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofInt"
              "(Ljava/lang/String;[I)Landroid/animation/PropertyValuesHolder;"
              property-name
              values))
          %varargs-2))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofInt"
  "(Ljava/lang/Object;Landroid/util/Property;[I)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (property :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target (dex-invoke-virtual property "Landroid/util/Property;" "getName" "()Ljava/lang/String;")) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-2 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofInt"
              "(Landroid/util/Property;[I)Landroid/animation/PropertyValuesHolder;"
              property
              values))
          %varargs-2))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofArgb"
  "(Ljava/lang/Object;Ljava/lang/String;[I)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (property-name :jstring) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (dex-invoke-static "Landroid/animation/ObjectAnimator;" "ofInt" "(Ljava/lang/Object;Ljava/lang/String;[I)Landroid/animation/ObjectAnimator;" target property-name values)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setEvaluator"
        "(Landroid/animation/TypeEvaluator;)V"
        (dex-invoke-static "Landroid/animation/ArgbEvaluator;" "getInstance"
          "()Landroid/animation/ArgbEvaluator;"))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofObject"
  "(Ljava/lang/Object;Ljava/lang/String;Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (property-name :jstring) (evaluator :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target property-name) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-2 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofObject"
              "(Ljava/lang/String;Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/PropertyValuesHolder;"
              property-name
              evaluator
              values))
          %varargs-2))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofObject"
  "(Ljava/lang/Object;Landroid/util/Property;Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (property :jobject) (evaluator :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target (dex-invoke-virtual property "Landroid/util/Property;" "getName" "()Ljava/lang/String;")) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-2 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofObject"
              "(Landroid/util/Property;Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/PropertyValuesHolder;"
              property
              evaluator
              values))
          %varargs-2))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofObject"
  "(Ljava/lang/Object;Landroid/util/Property;Landroid/animation/TypeConverter;Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (property :jobject) (converter :jobject) (evaluator :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target (dex-invoke-virtual property "Landroid/util/Property;" "getName" "()Ljava/lang/String;")) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-2 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofObject"
              "(Landroid/util/Property;Landroid/animation/TypeConverter;Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/PropertyValuesHolder;"
              property
              converter
              evaluator
              values))
          %varargs-2))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofObject"
  "(Ljava/lang/Object;Ljava/lang/String;Landroid/animation/TypeConverter;Landroid/graphics/Path;)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (property-name :jstring) (converter :jobject) (path :jobject))
  :access (:public :static)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target property-name) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-2 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofObject"
              "(Ljava/lang/String;Landroid/animation/TypeConverter;Landroid/graphics/Path;)Landroid/animation/PropertyValuesHolder;"
              property-name
              converter
              path))
          %varargs-2))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofObject"
  "(Ljava/lang/Object;Landroid/util/Property;Landroid/animation/TypeConverter;Landroid/graphics/Path;)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (property :jobject) (converter :jobject) (path :jobject))
  :access (:public :static)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target (dex-invoke-virtual property "Landroid/util/Property;" "getName" "()Ljava/lang/String;")) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-2 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofObject"
              "(Landroid/util/Property;Landroid/animation/TypeConverter;Landroid/graphics/Path;)Landroid/animation/PropertyValuesHolder;"
              property
              converter
              path))
          %varargs-2))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofFloat"
  "(Ljava/lang/Object;Ljava/lang/String;Ljava/lang/String;Landroid/graphics/Path;)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (x-property-name :jstring) (y-property-name :jstring) (path :jobject))
  :access (:public :static)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target 0) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-2 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 2)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofPathAxis"
              "(Ljava/lang/String;Landroid/util/Property;Landroid/graphics/Path;I)Landroid/animation/PropertyValuesHolder;"
              x-property-name
              0
              path
              0))
          (dex-aput-object %varargs-2 1
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofPathAxis"
              "(Ljava/lang/String;Landroid/util/Property;Landroid/graphics/Path;I)Landroid/animation/PropertyValuesHolder;"
              y-property-name
              0
              path
              1))
          %varargs-2))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofFloat"
  "(Ljava/lang/Object;Landroid/util/Property;Landroid/util/Property;Landroid/graphics/Path;)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (x-property :jobject) (y-property :jobject) (path :jobject))
  :access (:public :static)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target 0) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-2 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 2)))
          (dex-aput-object %varargs-2 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofPathAxis"
              "(Ljava/lang/String;Landroid/util/Property;Landroid/graphics/Path;I)Landroid/animation/PropertyValuesHolder;"
              0
              x-property
              path
              0))
          (dex-aput-object %varargs-2 1
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofPathAxis"
              "(Ljava/lang/String;Landroid/util/Property;Landroid/graphics/Path;I)Landroid/animation/PropertyValuesHolder;"
              0
              y-property
              path
              1))
          %varargs-2))
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "ofPropertyValuesHolder"
  "(Ljava/lang/Object;[Landroid/animation/PropertyValuesHolder;)Landroid/animation/ObjectAnimator;"
  :ret :jobject
  :args ((target :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ObjectAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ObjectAnimator;" "<init>" "(Ljava/lang/Object;Ljava/lang/String;)V" target 0) %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        values)
      (return-from method a))))
(defjava "Landroid/animation/ObjectAnimator;" "setPropertyName" "(Ljava/lang/String;)V" :ret :void :args
  ((property-name :jstring))
  :access (:public)
  (block method
    (when
      (and
        (dex-if-nez
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;"))
        (dex-if-gtz
          (dex-array-length
            (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
              "[Landroid/animation/PropertyValuesHolder;"))))
      (dex-invoke-virtual
        (dex-aget-object
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;")
          0)
        "Landroid/animation/PropertyValuesHolder;"
        "setPropertyName"
        "(Ljava/lang/String;)V"
        property-name))
    (dex-iput-object this "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;"
      property-name)))
(defjava "Landroid/animation/ObjectAnimator;" "setProperty" "(Landroid/util/Property;)V" :ret :void :args
  ((property :jobject))
  :access (:public)
  (block method
    (when
      (and
        (dex-if-nez
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;"))
        (dex-if-gtz
          (dex-array-length
            (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
              "[Landroid/animation/PropertyValuesHolder;"))))
      (dex-invoke-virtual
        (dex-aget-object
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;")
          0)
        "Landroid/animation/PropertyValuesHolder;"
        "setProperty"
        "(Landroid/util/Property;)V"
        property))
    (dex-iput-object this "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;"
      (dex-invoke-virtual property "Landroid/util/Property;" "getName" "()Ljava/lang/String;"))))
(defjava "Landroid/animation/ObjectAnimator;" "getPropertyName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (when
      (or
        (or
          (dex-if-nez
            (dex-iget-object this "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;"))
          (dex-if-eqz
            (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
              "[Landroid/animation/PropertyValuesHolder;")))
        (dex-if-eqz
          (dex-array-length
            (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
              "[Landroid/animation/PropertyValuesHolder;"))))
      (return-from method
        (dex-iget-object this "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;")))
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (let
        ((%array-4 (dex-iget-object this "Landroid/animation/ValueAnimator;" "values" "[Landroid/animation/PropertyValuesHolder;"))
          (%i-5 0)
          (h 0))
        (block break-2
          (loop
            (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
            (setq h (dex-aget-object %array-4 %i-5))
            (block continue-3
              (dex-invoke-virtual
                (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (if
                    (dex-if-eqz (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "length" "()I"))
                    (dex-const-string "")
                    (dex-const-string ",")))
                "Ljava/lang/StringBuilder;"
                "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "getPropertyName"
                  "()Ljava/lang/String;")))
            (setq %i-5 (dex-add-int %i-5 1)))))
      (return-from method
        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/animation/ObjectAnimator;" "setFloatValues" "([F)V" :ret :void :args
  ((v :jarray))
  :access (:public :varargs)
  (block method
    (dex-invoke-super this "Landroid/animation/ValueAnimator;" "setFloatValues" "([F)V" v)
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;"))
      (dex-invoke-virtual
        (dex-aget-object
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;")
          0)
        "Landroid/animation/PropertyValuesHolder;"
        "setPropertyName"
        "(Ljava/lang/String;)V"
        (dex-iget-object this "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;")))))
(defjava "Landroid/animation/ObjectAnimator;" "setIntValues" "([I)V" :ret :void :args
  ((v :jarray))
  :access (:public :varargs)
  (block method
    (dex-invoke-super this "Landroid/animation/ValueAnimator;" "setIntValues" "([I)V" v)
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;"))
      (dex-invoke-virtual
        (dex-aget-object
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;")
          0)
        "Landroid/animation/PropertyValuesHolder;"
        "setPropertyName"
        "(Ljava/lang/String;)V"
        (dex-iget-object this "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;")))))
(defjava "Landroid/animation/ObjectAnimator;" "setObjectValues" "([Ljava/lang/Object;)V" :ret :void :args
  ((v :jarray))
  :access (:public :varargs)
  (block method
    (dex-invoke-super this "Landroid/animation/ValueAnimator;" "setObjectValues" "([Ljava/lang/Object;)V" v)
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;"))
      (dex-invoke-virtual
        (dex-aget-object
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;")
          0)
        "Landroid/animation/PropertyValuesHolder;"
        "setPropertyName"
        "(Ljava/lang/String;)V"
        (dex-iget-object this "Landroid/animation/ObjectAnimator;" "propertyName" "Ljava/lang/String;")))))
(defjava "Landroid/animation/ObjectAnimator;" "getTarget" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/animation/ObjectAnimator;" "target" "Ljava/lang/Object;"))))
(defjava "Landroid/animation/ObjectAnimator;" "setTarget" "(Ljava/lang/Object;)V" :ret :void :args
  ((target :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget-object this "Landroid/animation/ObjectAnimator;" "target" "Ljava/lang/Object;")
        target)
      (progn
        (when
          (dex-if-nez (dex-invoke-virtual this "Landroid/animation/ObjectAnimator;" "isStarted" "()Z"))
          (dex-invoke-virtual this "Landroid/animation/ObjectAnimator;" "cancel" "()V"))
        (dex-iput-object this "Landroid/animation/ObjectAnimator;" "target" "Ljava/lang/Object;" target)))))
(defjava "Landroid/animation/ObjectAnimator;" "setAutoCancel" "(Z)V" :ret :void :args
  ((cancel :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/animation/ObjectAnimator;" "autoCancel" "Z" cancel)))
(defjava "Landroid/animation/ObjectAnimator;" "setDuration" "(J)Landroid/animation/ObjectAnimator;" :ret
  :jobject :args
  ((duration :jlong))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/animation/ValueAnimator;" "setDuration"
      "(J)Landroid/animation/ValueAnimator;"
      duration)
    (return-from method this)))
(defjava "Landroid/animation/ObjectAnimator;" "setupStartValues" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
          "[Landroid/animation/PropertyValuesHolder;"))
      (let
        ((%array-3 (dex-iget-object this "Landroid/animation/ValueAnimator;" "values" "[Landroid/animation/PropertyValuesHolder;"))
          (%i-4 0)
          (h 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
            (setq h (dex-aget-object %array-3 %i-4))
            (block continue-2
              (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setupStart"
                "(Ljava/lang/Object;)V"
                (dex-iget-object this "Landroid/animation/ObjectAnimator;" "target" "Ljava/lang/Object;")))
            (setq %i-4 (dex-add-int %i-4 1))))))))
(defjava "Landroid/animation/ObjectAnimator;" "start" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/animation/ObjectAnimator;" "autoCancel" "Z"))
      (progn
        (let
          ((%array-3 (dex-check-cast "[Landroid/animation/ObjectAnimator;" (dex-invoke-interface (dex-sget-object "Landroid/animation/ObjectAnimator;" "autoCancelled" "Ljava/util/Set;") "Ljava/util/Set;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;" (dex-new-array "[Landroid/animation/ObjectAnimator;" 0))))
            (%i-4 0)
            (a 0))
          (block break-1
            (loop
              (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
              (setq a (dex-aget-object %array-3 %i-4))
              (block continue-2
                (when
                  (and
                    (and
                      (and
                        (dex-if-ne a this)
                        (dex-if-nez
                          (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "isRunning" "()Z")))
                      (dex-if-eq
                        (dex-iget-object a "Landroid/animation/ObjectAnimator;" "target" "Ljava/lang/Object;")
                        (dex-iget-object this "Landroid/animation/ObjectAnimator;" "target"
                          "Ljava/lang/Object;")))
                    (dex-if-nez
                      (dex-invoke-static "Ljava/util/Objects;" "equals"
                        "(Ljava/lang/Object;Ljava/lang/Object;)Z"
                        (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "getPropertyName"
                          "()Ljava/lang/String;")
                        (dex-invoke-virtual this "Landroid/animation/ObjectAnimator;" "getPropertyName"
                          "()Ljava/lang/String;"))))
                  (dex-invoke-virtual a "Landroid/animation/ObjectAnimator;" "cancel" "()V")))
              (setq %i-4 (dex-add-int %i-4 1)))))
        (dex-invoke-interface
          (dex-sget-object "Landroid/animation/ObjectAnimator;" "autoCancelled" "Ljava/util/Set;")
          "Ljava/util/Set;"
          "add"
          "(Ljava/lang/Object;)Z"
          this)))
    (dex-invoke-virtual this "Landroid/animation/ObjectAnimator;" "setupStartValues" "()V")
    (dex-invoke-super this "Landroid/animation/ValueAnimator;" "start" "()V")))
(defjava "Landroid/animation/ObjectAnimator;" "animateValue" "(F)V" :ret :void :args
  ((fraction :jfloat))
  (block method
    (when
      (or
        (dex-if-eqz (dex-iget-object this "Landroid/animation/ObjectAnimator;" "target" "Ljava/lang/Object;"))
        (dex-if-eqz
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;")))
      (return-from method))
    (let
      ((t% (dex-invoke-interface (dex-invoke-virtual this "Landroid/animation/ObjectAnimator;" "getInterpolator" "()Landroid/animation/TimeInterpolator;") "Landroid/animation/TimeInterpolator;" "getInterpolation" "(F)F" fraction)))
      (let
        ((%array-3 (dex-iget-object this "Landroid/animation/ValueAnimator;" "values" "[Landroid/animation/PropertyValuesHolder;"))
          (%i-4 0)
          (h 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
            (setq h (dex-aget-object %array-3 %i-4))
            (block continue-2
              (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "apply"
                "(Ljava/lang/Object;Ljava/lang/Object;)V"
                (dex-iget-object this "Landroid/animation/ObjectAnimator;" "target" "Ljava/lang/Object;")
                (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "value"
                  "(F)Ljava/lang/Object;"
                  t%)))
            (setq %i-4 (dex-add-int %i-4 1))))))))
(defjava "Landroid/animation/ObjectAnimator;" "clone" "()Landroid/animation/ObjectAnimator;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/animation/ObjectAnimator;"
        (dex-invoke-super this "Landroid/animation/ValueAnimator;" "clone"
          "()Landroid/animation/ValueAnimator;")))))
(defjava "Landroid/animation/ObjectAnimator;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "ObjectAnimator{"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual this "Landroid/animation/ObjectAnimator;" "getPropertyName"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/animation/ObjectAnimator;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/animation/ObjectAnimator;" "autoCancelled" "Ljava/util/Set;"
      (dex-invoke-static "Ljava/util/Collections;" "newSetFromMap" "(Ljava/util/Map;)Ljava/util/Set;"
        (let
          ((%new-1 (dex-new-instance "Ljava/util/WeakHashMap;")))
          (dex-invoke-direct %new-1 "Ljava/util/WeakHashMap;" "<init>" "()V")
          %new-1)))))
(defjava-class "Landroid/animation/PointFEvaluator;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/animation/TypeEvaluator;")
  :access (:public)
  :source "android/animation/PointFEvaluator.java")
(defjava-field "Landroid/animation/PointFEvaluator;" "reuse" "Landroid/graphics/PointF;" :type :jobject :access
  (:private :final))
(defjava "Landroid/animation/PointFEvaluator;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/animation/PointFEvaluator;" "reuse" "Landroid/graphics/PointF;" 0)))
(defjava "Landroid/animation/PointFEvaluator;" "<init>" "(Landroid/graphics/PointF;)V" :ret :void :args
  ((reuse :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/animation/PointFEvaluator;" "reuse" "Landroid/graphics/PointF;" reuse)))
(defjava "Landroid/animation/PointFEvaluator;" "evaluate"
  "(FLandroid/graphics/PointF;Landroid/graphics/PointF;)Landroid/graphics/PointF;"
  :ret :jobject
  :args ((fraction :jfloat) (start-value :jobject) (end-value :jobject))
  :access (:public)
  (block method
    (let
      ((x (dex-add-float (dex-iget start-value "Landroid/graphics/PointF;" "x" "F") (dex-mul-float fraction (dex-sub-float (dex-iget end-value "Landroid/graphics/PointF;" "x" "F") (dex-iget start-value "Landroid/graphics/PointF;" "x" "F"))))))
      (let
        ((y (dex-add-float (dex-iget start-value "Landroid/graphics/PointF;" "y" "F") (dex-mul-float fraction (dex-sub-float (dex-iget end-value "Landroid/graphics/PointF;" "y" "F") (dex-iget start-value "Landroid/graphics/PointF;" "y" "F"))))))
        (when
          (dex-if-eqz
            (dex-iget-object this "Landroid/animation/PointFEvaluator;" "reuse" "Landroid/graphics/PointF;"))
          (return-from method
            (let
              ((%new-1 (dex-new-instance "Landroid/graphics/PointF;")))
              (dex-invoke-direct %new-1 "Landroid/graphics/PointF;" "<init>" "(FF)V" x y)
              %new-1)))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/animation/PointFEvaluator;" "reuse" "Landroid/graphics/PointF;")
          "Landroid/graphics/PointF;"
          "set"
          "(FF)V"
          x
          y)
        (return-from method
          (dex-iget-object this "Landroid/animation/PointFEvaluator;" "reuse" "Landroid/graphics/PointF;"))))))
(defjava-class "Landroid/animation/PropertyValuesHolder;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public)
  :source "android/animation/PropertyValuesHolder.java")
(defjava-field "Landroid/animation/PropertyValuesHolder;" "propertyName" "Ljava/lang/String;" :type :jstring
  :access (:private))
(defjava-field "Landroid/animation/PropertyValuesHolder;" "property" "Landroid/util/Property;" :type :jobject
  :access (:private))
(defjava-field "Landroid/animation/PropertyValuesHolder;" "keyframes" "[Landroid/animation/Keyframe;" :type
  :jarray :access
  (:private))
(defjava-field "Landroid/animation/PropertyValuesHolder;" "evaluator" "Landroid/animation/TypeEvaluator;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/animation/PropertyValuesHolder;" "setter" "Ljava/lang/reflect/Method;" :type :jobject
  :access (:private))
(defjava-field "Landroid/animation/PropertyValuesHolder;" "getter" "Ljava/lang/reflect/Method;" :type :jobject
  :access (:private))
(defjava-field "Landroid/animation/PropertyValuesHolder;" "setterClass" "Ljava/lang/Class;" :type :jclass
  :access (:private))
(defjava-field "Landroid/animation/PropertyValuesHolder;" "converter" "Landroid/animation/TypeConverter;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/animation/PropertyValuesHolder;" "pathX" "[F" :type :jarray :access (:private))
(defjava-field "Landroid/animation/PropertyValuesHolder;" "pathY" "[F" :type :jarray :access (:private))
(defjava-field "Landroid/animation/PropertyValuesHolder;" "pathDistance" "[F" :type :jarray :access
  (:private))
(defjava-field "Landroid/animation/PropertyValuesHolder;" "axis" "I" :type :jint :access (:private))
(defjava "Landroid/animation/PropertyValuesHolder;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((property-name :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "keyframes"
      "[Landroid/animation/Keyframe;"
      (dex-new-array "[Landroid/animation/Keyframe;" 0))
    (dex-iput this "Landroid/animation/PropertyValuesHolder;" "axis" "I" -1)
    (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "propertyName" "Ljava/lang/String;"
      property-name)))
(defjava "Landroid/animation/PropertyValuesHolder;" "<init>" "(Landroid/util/Property;)V" :ret :void :args
  ((property :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "keyframes"
      "[Landroid/animation/Keyframe;"
      (dex-new-array "[Landroid/animation/Keyframe;" 0))
    (dex-iput this "Landroid/animation/PropertyValuesHolder;" "axis" "I" -1)
    (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "property" "Landroid/util/Property;"
      property)
    (when
      (dex-if-nez property)
      (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "propertyName" "Ljava/lang/String;"
        (dex-invoke-virtual property "Landroid/util/Property;" "getName" "()Ljava/lang/String;")))))
(defjava "Landroid/animation/PropertyValuesHolder;" "ofFloat"
  "(Ljava/lang/String;[F)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((property-name :jstring) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((h (let ((%new-1 (dex-new-instance "Landroid/animation/PropertyValuesHolder;"))) (dex-invoke-direct %new-1 "Landroid/animation/PropertyValuesHolder;" "<init>" "(Ljava/lang/String;)V" property-name) %new-1)))
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setFloatValues" "([F)V" values)
      (return-from method h))))
(defjava "Landroid/animation/PropertyValuesHolder;" "ofFloat"
  "(Landroid/util/Property;[F)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((property :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((h (let ((%new-1 (dex-new-instance "Landroid/animation/PropertyValuesHolder;"))) (dex-invoke-direct %new-1 "Landroid/animation/PropertyValuesHolder;" "<init>" "(Landroid/util/Property;)V" property) %new-1)))
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setFloatValues" "([F)V" values)
      (return-from method h))))
(defjava "Landroid/animation/PropertyValuesHolder;" "ofInt"
  "(Ljava/lang/String;[I)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((property-name :jstring) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((h (let ((%new-1 (dex-new-instance "Landroid/animation/PropertyValuesHolder;"))) (dex-invoke-direct %new-1 "Landroid/animation/PropertyValuesHolder;" "<init>" "(Ljava/lang/String;)V" property-name) %new-1)))
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setIntValues" "([I)V" values)
      (return-from method h))))
(defjava "Landroid/animation/PropertyValuesHolder;" "ofInt"
  "(Landroid/util/Property;[I)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((property :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((h (let ((%new-1 (dex-new-instance "Landroid/animation/PropertyValuesHolder;"))) (dex-invoke-direct %new-1 "Landroid/animation/PropertyValuesHolder;" "<init>" "(Landroid/util/Property;)V" property) %new-1)))
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setIntValues" "([I)V" values)
      (return-from method h))))
(defjava "Landroid/animation/PropertyValuesHolder;" "ofObject"
  "(Ljava/lang/String;Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((property-name :jstring) (evaluator :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((h (let ((%new-1 (dex-new-instance "Landroid/animation/PropertyValuesHolder;"))) (dex-invoke-direct %new-1 "Landroid/animation/PropertyValuesHolder;" "<init>" "(Ljava/lang/String;)V" property-name) %new-1)))
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setObjectValues"
        "([Ljava/lang/Object;)V"
        values)
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setEvaluator"
        "(Landroid/animation/TypeEvaluator;)V"
        evaluator)
      (return-from method h))))
(defjava "Landroid/animation/PropertyValuesHolder;" "ofObject"
  "(Landroid/util/Property;Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((property :jobject) (evaluator :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((h (let ((%new-1 (dex-new-instance "Landroid/animation/PropertyValuesHolder;"))) (dex-invoke-direct %new-1 "Landroid/animation/PropertyValuesHolder;" "<init>" "(Landroid/util/Property;)V" property) %new-1)))
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setObjectValues"
        "([Ljava/lang/Object;)V"
        values)
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setEvaluator"
        "(Landroid/animation/TypeEvaluator;)V"
        evaluator)
      (return-from method h))))
(defjava "Landroid/animation/PropertyValuesHolder;" "ofObject"
  "(Landroid/util/Property;Landroid/animation/TypeConverter;Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((property :jobject) (converter :jobject) (evaluator :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((h (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofObject" "(Landroid/util/Property;Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/PropertyValuesHolder;" property evaluator values)))
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setConverter"
        "(Landroid/animation/TypeConverter;)V"
        converter)
      (return-from method h))))
(defjava "Landroid/animation/PropertyValuesHolder;" "ofObject"
  "(Ljava/lang/String;Landroid/animation/TypeConverter;Landroid/graphics/Path;)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((property-name :jstring) (converter :jobject) (path :jobject))
  :access (:public :static)
  (block method
    (let
      ((h (let ((%new-1 (dex-new-instance "Landroid/animation/PropertyValuesHolder;"))) (dex-invoke-direct %new-1 "Landroid/animation/PropertyValuesHolder;" "<init>" "(Ljava/lang/String;)V" property-name) %new-1)))
      (dex-invoke-direct h "Landroid/animation/PropertyValuesHolder;" "setPath" "(Landroid/graphics/Path;I)V"
        path
        -1)
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setConverter"
        "(Landroid/animation/TypeConverter;)V"
        converter)
      (return-from method h))))
(defjava "Landroid/animation/PropertyValuesHolder;" "ofObject"
  "(Landroid/util/Property;Landroid/animation/TypeConverter;Landroid/graphics/Path;)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((property :jobject) (converter :jobject) (path :jobject))
  :access (:public :static)
  (block method
    (let
      ((h (let ((%new-1 (dex-new-instance "Landroid/animation/PropertyValuesHolder;"))) (dex-invoke-direct %new-1 "Landroid/animation/PropertyValuesHolder;" "<init>" "(Landroid/util/Property;)V" property) %new-1)))
      (dex-invoke-direct h "Landroid/animation/PropertyValuesHolder;" "setPath" "(Landroid/graphics/Path;I)V"
        path
        -1)
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setConverter"
        "(Landroid/animation/TypeConverter;)V"
        converter)
      (return-from method h))))
(defjava "Landroid/animation/PropertyValuesHolder;" "ofPathAxis"
  "(Ljava/lang/String;Landroid/util/Property;Landroid/graphics/Path;I)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((property-name :jstring) (property :jobject) (path :jobject) (axis :jint))
  :access (:static)
  (block method
    (let
      ((h (if (dex-if-nez property) (let ((%new-1 (dex-new-instance "Landroid/animation/PropertyValuesHolder;"))) (dex-invoke-direct %new-1 "Landroid/animation/PropertyValuesHolder;" "<init>" "(Landroid/util/Property;)V" property) %new-1) (let ((%new-2 (dex-new-instance "Landroid/animation/PropertyValuesHolder;"))) (dex-invoke-direct %new-2 "Landroid/animation/PropertyValuesHolder;" "<init>" "(Ljava/lang/String;)V" property-name) %new-2))))
      (dex-invoke-direct h "Landroid/animation/PropertyValuesHolder;" "setPath" "(Landroid/graphics/Path;I)V"
        path
        axis)
      (return-from method h))))
(defjava "Landroid/animation/PropertyValuesHolder;" "ofKeyframe"
  "(Ljava/lang/String;[Landroid/animation/Keyframe;)Landroid/animation/PropertyValuesHolder;"
  :ret :jobject
  :args ((property-name :jstring) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((h (let ((%new-1 (dex-new-instance "Landroid/animation/PropertyValuesHolder;"))) (dex-invoke-direct %new-1 "Landroid/animation/PropertyValuesHolder;" "<init>" "(Ljava/lang/String;)V" property-name) %new-1)))
      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setKeyframes"
        "([Landroid/animation/Keyframe;)V"
        values)
      (return-from method h))))
(defjava "Landroid/animation/PropertyValuesHolder;" "setFloatValues" "([F)V" :ret :void :args
  ((values :jarray))
  :access (:public :varargs)
  (block method
    (dex-invoke-direct this "Landroid/animation/PropertyValuesHolder;" "frames"
      "(ILjava/util/function/IntFunction;Landroid/animation/Keyframe;)V"
      (dex-array-length values)
      (dex-invoke-custom "Ljava/util/function/IntFunction;" "apply" "(I)Ljava/lang/Object;"
        (:invoke-static "Landroid/animation/PropertyValuesHolder;" "lambda$setFloatValues$0"
          "([FI)Landroid/animation/Keyframe;")
        values)
      (dex-invoke-static "Landroid/animation/Keyframe;" "ofFloat" "(F)Landroid/animation/Keyframe;"
        (dex-int-to-float 0)))))
(defjava "Landroid/animation/PropertyValuesHolder;" "setIntValues" "([I)V" :ret :void :args
  ((values :jarray))
  :access (:public :varargs)
  (block method
    (dex-invoke-direct this "Landroid/animation/PropertyValuesHolder;" "frames"
      "(ILjava/util/function/IntFunction;Landroid/animation/Keyframe;)V"
      (dex-array-length values)
      (dex-invoke-custom "Ljava/util/function/IntFunction;" "apply" "(I)Ljava/lang/Object;"
        (:invoke-static "Landroid/animation/PropertyValuesHolder;" "lambda$setIntValues$1"
          "([II)Landroid/animation/Keyframe;")
        values)
      (dex-invoke-static "Landroid/animation/Keyframe;" "ofInt" "(F)Landroid/animation/Keyframe;"
        (dex-int-to-float 0)))))
(defjava "Landroid/animation/PropertyValuesHolder;" "setObjectValues" "([Ljava/lang/Object;)V" :ret :void :args
  ((values :jarray))
  :access (:public :varargs)
  (block method
    (dex-invoke-direct this "Landroid/animation/PropertyValuesHolder;" "frames"
      "(ILjava/util/function/IntFunction;Landroid/animation/Keyframe;)V"
      (dex-array-length values)
      (dex-invoke-custom "Ljava/util/function/IntFunction;" "apply" "(I)Ljava/lang/Object;"
        (:invoke-static "Landroid/animation/PropertyValuesHolder;" "lambda$setObjectValues$2"
          "([Ljava/lang/Object;I)Landroid/animation/Keyframe;")
        values)
      (dex-invoke-static "Landroid/animation/Keyframe;" "ofObject" "(F)Landroid/animation/Keyframe;"
        (dex-int-to-float 0)))))
(defjava "Landroid/animation/PropertyValuesHolder;" "setKeyframes" "([Landroid/animation/Keyframe;)V" :ret
  :void :args
  ((values :jarray))
  :access (:public :varargs)
  (block method
    (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "keyframes"
      "[Landroid/animation/Keyframe;"
      (dex-new-array "[Landroid/animation/Keyframe;" (dex-array-length values)))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless (dex-if-lt i (dex-array-length values)) (return-from break-1))
          (block continue-2
            (let*
              ((%array-3 (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "keyframes" "[Landroid/animation/Keyframe;"))
                (%index-4 i))
              (dex-aput-object %array-3 %index-4
                (dex-invoke-virtual
                  (dex-aget-object values i)
                  "Landroid/animation/Keyframe;"
                  "clone"
                  "()Landroid/animation/Keyframe;"))))
          (setq i (dex-add-int i 1)))))))
(defjava "Landroid/animation/PropertyValuesHolder;" "frames"
  "(ILjava/util/function/IntFunction;Landroid/animation/Keyframe;)V"
  :ret :void
  :args ((n :jint) (make :jobject) (start :jobject))
  :access (:private)
  (block method
    (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "keyframes"
      "[Landroid/animation/Keyframe;"
      (dex-new-array "[Landroid/animation/Keyframe;" (if (dex-if-eq n 1) 2 n)))
    (let*
      ((i 0))
      (block break-1
        (loop
          (unless (dex-if-lt i n) (return-from break-1))
          (block continue-2
            (let
              ((k (dex-check-cast "Landroid/animation/Keyframe;" (dex-invoke-interface make "Ljava/util/function/IntFunction;" "apply" "(I)Ljava/lang/Object;" i))))
              (dex-invoke-virtual k "Landroid/animation/Keyframe;" "setFraction" "(F)V"
                (if
                  (dex-if-eq n 1)
                  (dex-int-to-float 1)
                  (dex-div-float (dex-int-to-float i) (dex-int-to-float (dex-sub-int n 1)))))
              (let*
                ((%array-3 (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "keyframes" "[Landroid/animation/Keyframe;"))
                  (%index-4
                    (dex-add-int
                      (dex-sub-int
                        (dex-array-length
                          (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "keyframes"
                            "[Landroid/animation/Keyframe;"))
                        n)
                      i)))
                (dex-aput-object %array-3 %index-4 k))))
          (setq i (dex-add-int i 1)))))
    (when
      (dex-if-eq n 1)
      (let*
        ((%array-6 (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "keyframes" "[Landroid/animation/Keyframe;"))
          (%index-7 0))
        (dex-aput-object %array-6 %index-7 start)))))
(defjava "Landroid/animation/PropertyValuesHolder;" "setEvaluator" "(Landroid/animation/TypeEvaluator;)V" :ret
  :void :args
  ((evaluator :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "evaluator"
      "Landroid/animation/TypeEvaluator;"
      evaluator)))
(defjava "Landroid/animation/PropertyValuesHolder;" "setConverter" "(Landroid/animation/TypeConverter;)V" :ret
  :void :args
  ((converter :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "converter"
      "Landroid/animation/TypeConverter;"
      converter)))
(defjava "Landroid/animation/PropertyValuesHolder;" "setPath" "(Landroid/graphics/Path;I)V" :ret :void :args
  ((path :jobject) (axis :jint))
  :access (:private)
  (block method
    (dex-iput this "Landroid/animation/PropertyValuesHolder;" "axis" "I" axis)
    (let
      ((points (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (let
        ((measure (let ((%new-2 (dex-new-instance "Landroid/graphics/PathMeasure;"))) (dex-invoke-direct %new-2 "Landroid/graphics/PathMeasure;" "<init>" "(Landroid/graphics/Path;Z)V" path 0) %new-2)))
        (let
          ((total (dex-int-to-float 0)))
          (let
            ((pos (dex-new-array "[F" 2)))
            (block break-3
              (loop
                (block continue-4
                  (let
                    ((length (dex-invoke-virtual measure "Landroid/graphics/PathMeasure;" "getLength" "()F")))
                    (let
                      ((steps (if (dex-if-gtz (dex-cmpl-float length (dex-int-to-float 0))) (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 1 (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I" 256 (dex-double-to-int (dex-invoke-static "Ljava/lang/Math;" "ceil" "(D)D" (dex-float-to-double (dex-div-float length (dex-int-to-float 4))))))) 0)))
                      (let*
                        ((i 0))
                        (block break-5
                          (loop
                            (unless (dex-if-le i steps) (return-from break-5))
                            (block continue-6
                              (let
                                ((d (dex-div-float (dex-mul-float length (dex-int-to-float i)) (dex-int-to-float steps))))
                                (when
                                  (not
                                    (dex-if-nez
                                      (dex-invoke-virtual measure "Landroid/graphics/PathMeasure;" "getPosTan"
                                        "(F[F[F)Z"
                                        d
                                        pos
                                        0)))
                                  (return-from break-5))
                                (dex-invoke-virtual points "Ljava/util/ArrayList;" "add"
                                  "(Ljava/lang/Object;)Z"
                                  (let
                                    ((%array-7 (dex-new-array "[F" 3)))
                                    (dex-aput %array-7 0 (dex-aget pos 0))
                                    (dex-aput %array-7 1 (dex-aget pos 1))
                                    (dex-aput %array-7 2 (dex-add-float total d))
                                    %array-7))))
                            (setq i (dex-add-int i 1)))))
                      (setq total (dex-add-float total length)))))
                (unless
                  (dex-if-nez
                    (dex-invoke-virtual measure "Landroid/graphics/PathMeasure;" "nextContour" "()Z"))
                  (return-from break-3))))
            (let
              ((n (dex-invoke-virtual points "Ljava/util/ArrayList;" "size" "()I")))
              (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "pathX" "[F"
                (dex-new-array "[F" n))
              (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "pathY" "[F"
                (dex-new-array "[F" n))
              (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "pathDistance" "[F"
                (dex-new-array "[F" n))
              (let*
                ((i-2 0))
                (block break-9
                  (loop
                    (unless (dex-if-lt i-2 n) (return-from break-9))
                    (block continue-10
                      (progn
                        (let*
                          ((%array-11 (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathX" "[F"))
                            (%index-12 i-2))
                          (dex-aput %array-11 %index-12
                            (dex-aget
                              (dex-check-cast "[F"
                                (dex-invoke-virtual points "Ljava/util/ArrayList;" "get"
                                  "(I)Ljava/lang/Object;"
                                  i-2))
                              0)))
                        (let*
                          ((%array-13 (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathY" "[F"))
                            (%index-14 i-2))
                          (dex-aput %array-13 %index-14
                            (dex-aget
                              (dex-check-cast "[F"
                                (dex-invoke-virtual points "Ljava/util/ArrayList;" "get"
                                  "(I)Ljava/lang/Object;"
                                  i-2))
                              1)))
                        (let*
                          ((%array-15 (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathDistance" "[F"))
                            (%index-16 i-2))
                          (dex-aput %array-15 %index-16
                            (dex-aget
                              (dex-check-cast "[F"
                                (dex-invoke-virtual points "Ljava/util/ArrayList;" "get"
                                  "(I)Ljava/lang/Object;"
                                  i-2))
                              2)))))
                    (setq i-2 (dex-add-int i-2 1)))))
              (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "keyframes"
                "[Landroid/animation/Keyframe;"
                (dex-new-array "[Landroid/animation/Keyframe;" 0)))))))))
(defjava "Landroid/animation/PropertyValuesHolder;" "pathPoint" "(F)Landroid/graphics/PointF;" :ret :jobject
  :args ((t% :jfloat))
  :access (:private)
  (block method
    (let
      ((n (dex-array-length (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathDistance" "[F"))))
      (when
        (dex-if-eqz n)
        (return-from method
          (let
            ((%new-1 (dex-new-instance "Landroid/graphics/PointF;")))
            (dex-invoke-direct %new-1 "Landroid/graphics/PointF;" "<init>" "()V")
            %new-1)))
      (let
        ((d (dex-mul-float (dex-invoke-static "Ljava/lang/Math;" "max" "(FF)F" (dex-int-to-float 0) (dex-invoke-static "Ljava/lang/Math;" "min" "(FF)F" (dex-int-to-float 1) t%)) (dex-aget (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathDistance" "[F") (dex-sub-int n 1)))))
        (let
          ((i 1))
          (block break-2
            (loop
              (unless
                (and
                  (dex-if-lt i (dex-sub-int n 1))
                  (dex-if-ltz
                    (dex-cmpg-float
                      (dex-aget
                        (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathDistance" "[F")
                        i)
                      d)))
                (return-from break-2))
              (block continue-3 (setq i (dex-add-int i 1)))))
          (when
            (dex-if-eq n 1)
            (return-from method
              (let
                ((%new-5 (dex-new-instance "Landroid/graphics/PointF;")))
                (dex-invoke-direct %new-5 "Landroid/graphics/PointF;" "<init>" "(FF)V"
                  (dex-aget (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathX" "[F") 0)
                  (dex-aget (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathY" "[F") 0))
                %new-5)))
          (let
            ((span (dex-sub-float (dex-aget (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathDistance" "[F") i) (dex-aget (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathDistance" "[F") (dex-sub-int i 1)))))
            (let
              ((f (if (dex-if-gtz (dex-cmpl-float span (dex-int-to-float 0))) (dex-div-float (dex-sub-float d (dex-aget (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathDistance" "[F") (dex-sub-int i 1))) span) (dex-int-to-float 1))))
              (return-from method
                (let
                  ((%new-6 (dex-new-instance "Landroid/graphics/PointF;")))
                  (dex-invoke-direct %new-6 "Landroid/graphics/PointF;" "<init>" "(FF)V"
                    (dex-add-float
                      (dex-aget
                        (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathX" "[F")
                        (dex-sub-int i 1))
                      (dex-mul-float f
                        (dex-sub-float
                          (dex-aget
                            (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathX" "[F")
                            i)
                          (dex-aget
                            (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathX" "[F")
                            (dex-sub-int i 1)))))
                    (dex-add-float
                      (dex-aget
                        (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathY" "[F")
                        (dex-sub-int i 1))
                      (dex-mul-float f
                        (dex-sub-float
                          (dex-aget
                            (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathY" "[F")
                            i)
                          (dex-aget
                            (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathY" "[F")
                            (dex-sub-int i 1))))))
                  %new-6)))))))))
(defjava "Landroid/animation/PropertyValuesHolder;" "setPropertyName" "(Ljava/lang/String;)V" :ret :void :args
  ((property-name :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "propertyName" "Ljava/lang/String;"
      property-name)
    (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "setter" "Ljava/lang/reflect/Method;"
      (let
        ((%value-1 0))
        (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "getter" "Ljava/lang/reflect/Method;"
          %value-1)
        %value-1))))
(defjava "Landroid/animation/PropertyValuesHolder;" "getPropertyName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "propertyName" "Ljava/lang/String;"))))
(defjava "Landroid/animation/PropertyValuesHolder;" "setProperty" "(Landroid/util/Property;)V" :ret :void :args
  ((property :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "property" "Landroid/util/Property;"
      property)))
(defjava "Landroid/animation/PropertyValuesHolder;" "value" "(F)Ljava/lang/Object;" :ret :jobject :args
  ((t% :jfloat))
  (let
    ((p-2 0) (q 0) (p-3 0) (q-2 0))
    (block method
      (when
        (dex-if-nez (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "pathDistance" "[F"))
        (let
          ((p (dex-invoke-direct this "Landroid/animation/PropertyValuesHolder;" "pathPoint" "(F)Landroid/graphics/PointF;" t%)))
          (return-from method
            (if
              (dex-if-eqz (dex-iget this "Landroid/animation/PropertyValuesHolder;" "axis" "I"))
              (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;"
                (dex-iget p "Landroid/graphics/PointF;" "x" "F"))
              (if
                (dex-if-eq (dex-iget this "Landroid/animation/PropertyValuesHolder;" "axis" "I") 1)
                (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;"
                  (dex-iget p "Landroid/graphics/PointF;" "y" "F"))
                p)))))
      (let
        ((k (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "keyframes" "[Landroid/animation/Keyframe;")))
        (when (dex-if-eqz (dex-array-length k)) (return-from method 0))
        (when
          (dex-if-eq (dex-array-length k) 1)
          (return-from method
            (dex-invoke-virtual
              (dex-aget-object k 0)
              "Landroid/animation/Keyframe;"
              "getValue"
              "()Ljava/lang/Object;")))
        (let
          ((i 1))
          (block break-1
            (loop
              (unless
                (and
                  (dex-if-lt i (dex-sub-int (dex-array-length k) 1))
                  (dex-if-gtz
                    (dex-cmpl-float t%
                      (dex-invoke-virtual
                        (dex-aget-object k i)
                        "Landroid/animation/Keyframe;"
                        "getFraction"
                        "()F"))))
                (return-from break-1))
              (block continue-2 (setq i (dex-add-int i 1)))))
          (let
            ((a (dex-aget-object k (dex-sub-int i 1))))
            (let
              ((b (dex-aget-object k i)))
              (let
                ((span (dex-sub-float (dex-invoke-virtual b "Landroid/animation/Keyframe;" "getFraction" "()F") (dex-invoke-virtual a "Landroid/animation/Keyframe;" "getFraction" "()F"))))
                (let
                  ((f (if (dex-if-eqz (dex-cmpl-float span (dex-int-to-float 0))) (dex-int-to-float 1) (dex-div-float (dex-sub-float t% (dex-invoke-virtual a "Landroid/animation/Keyframe;" "getFraction" "()F")) span))))
                  (when
                    (dex-if-nez
                      (dex-invoke-virtual b "Landroid/animation/Keyframe;" "getInterpolator"
                        "()Landroid/animation/TimeInterpolator;"))
                    (setq f
                      (dex-invoke-interface
                        (dex-invoke-virtual b "Landroid/animation/Keyframe;" "getInterpolator"
                          "()Landroid/animation/TimeInterpolator;")
                        "Landroid/animation/TimeInterpolator;"
                        "getInterpolation"
                        "(F)F"
                        f)))
                  (let
                    ((x (dex-invoke-virtual a "Landroid/animation/Keyframe;" "getValue" "()Ljava/lang/Object;")))
                    (let
                      ((y (dex-invoke-virtual b "Landroid/animation/Keyframe;" "getValue" "()Ljava/lang/Object;")))
                      (when
                        (dex-if-nez
                          (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "evaluator"
                            "Landroid/animation/TypeEvaluator;"))
                        (return-from method
                          (dex-invoke-interface
                            (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "evaluator"
                              "Landroid/animation/TypeEvaluator;")
                            "Landroid/animation/TypeEvaluator;"
                            "evaluate"
                            "(FLjava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                            f
                            x
                            y)))
                      (when
                        (and
                          (let
                            ((%object-4 x))
                            (and
                              (dex-if-nez (dex-instance-of %object-4 "Ljava/lang/Integer;"))
                              (progn (setq p-2 (dex-check-cast "Ljava/lang/Integer;" %object-4)) t)))
                          (let
                            ((%object-5 y))
                            (and
                              (dex-if-nez (dex-instance-of %object-5 "Ljava/lang/Integer;"))
                              (progn (setq q (dex-check-cast "Ljava/lang/Integer;" %object-5)) t))))
                        (return-from method
                          (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
                            (dex-float-to-int
                              (dex-add-float
                                (dex-int-to-float
                                  (dex-invoke-virtual p-2 "Ljava/lang/Integer;" "intValue" "()I"))
                                (dex-mul-float f
                                  (dex-int-to-float
                                    (dex-sub-int
                                      (dex-invoke-virtual q "Ljava/lang/Integer;" "intValue" "()I")
                                      (dex-invoke-virtual p-2 "Ljava/lang/Integer;" "intValue" "()I")))))))))
                      (when
                        (and
                          (let
                            ((%object-6 x))
                            (and
                              (dex-if-nez (dex-instance-of %object-6 "Ljava/lang/Number;"))
                              (progn (setq p-3 (dex-check-cast "Ljava/lang/Number;" %object-6)) t)))
                          (let
                            ((%object-7 y))
                            (and
                              (dex-if-nez (dex-instance-of %object-7 "Ljava/lang/Number;"))
                              (progn (setq q-2 (dex-check-cast "Ljava/lang/Number;" %object-7)) t))))
                        (return-from method
                          (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;"
                            (dex-add-float
                              (dex-invoke-virtual p-3 "Ljava/lang/Number;" "floatValue" "()F")
                              (dex-mul-float f
                                (dex-sub-float
                                  (dex-invoke-virtual q-2 "Ljava/lang/Number;" "floatValue" "()F")
                                  (dex-invoke-virtual p-3 "Ljava/lang/Number;" "floatValue" "()F")))))))
                      (return-from method (if (dex-if-ltz (dex-cmpg-float f (dex-int-to-float 1))) x y)))))))))))))
(defjava "Landroid/animation/PropertyValuesHolder;" "setupStart" "(Ljava/lang/Object;)V" :ret :void :args
  ((target :jobject))
  (block method
    (when (dex-if-eqz target) (return-from method))
    (let
      ((%array-6 (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "keyframes" "[Landroid/animation/Keyframe;"))
        (%i-7 0)
        (k 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-7 (dex-array-length %array-6)) (return-from break-1))
          (setq k (dex-aget-object %array-6 %i-7))
          (block continue-2
            (progn
              (when
                (dex-if-nez (dex-invoke-virtual k "Landroid/animation/Keyframe;" "hasValue" "()Z"))
                (return-from continue-2))
              (let
                ((v 0))
                (dex-try
                  (if
                    (dex-if-nez
                      (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "property"
                        "Landroid/util/Property;"))
                    (setq v
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "property"
                          "Landroid/util/Property;")
                        "Landroid/util/Property;"
                        "get"
                        "(Ljava/lang/Object;)Ljava/lang/Object;"
                        target))
                    (progn
                      (when
                        (dex-if-eqz
                          (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "getter"
                            "Ljava/lang/reflect/Method;"))
                        (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "getter"
                          "Ljava/lang/reflect/Method;"
                          (dex-invoke-virtual
                            (dex-invoke-virtual target "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")
                            "Ljava/lang/Class;"
                            "getMethod"
                            "(Ljava/lang/String;[Ljava/lang/Class;)Ljava/lang/reflect/Method;"
                            (let
                              ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;")))
                              (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V")
                              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                (dex-const-string "get"))
                              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append"
                                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                                (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "capital"
                                  "(Ljava/lang/String;)Ljava/lang/String;"
                                  (dex-iget-object this "Landroid/animation/PropertyValuesHolder;"
                                    "propertyName"
                                    "Ljava/lang/String;")))
                              (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString"
                                "()Ljava/lang/String;"))
                            (let ((%varargs-4 (dex-new-array "[Ljava/lang/Class;" 0))) %varargs-4))))
                      (setq v
                        (dex-invoke-virtual
                          (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "getter"
                            "Ljava/lang/reflect/Method;")
                          "Ljava/lang/reflect/Method;"
                          "invoke"
                          "(Ljava/lang/Object;[Ljava/lang/Object;)Ljava/lang/Object;"
                          target
                          (let ((%varargs-5 (dex-new-array "[Ljava/lang/Object;" 0))) %varargs-5)))))
                  (:catch ("Ljava/lang/ReflectiveOperationException;" "Ljava/lang/RuntimeException;") e))
                (when
                  (dex-if-nez v)
                  (dex-invoke-virtual k "Landroid/animation/Keyframe;" "setValue" "(Ljava/lang/Object;)V" v)))))
          (setq %i-7 (dex-add-int %i-7 1)))))))
(defjava "Landroid/animation/PropertyValuesHolder;" "apply" "(Ljava/lang/Object;Ljava/lang/Object;)V" :ret
  :void :args
  ((target :jobject) (value :jobject))
  (let
    ((n 0) (n-2 0))
    (block method
      (when (or (dex-if-eqz target) (dex-if-eqz value)) (return-from method))
      (when
        (dex-if-nez
          (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "converter"
            "Landroid/animation/TypeConverter;"))
        (setq value
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "converter"
              "Landroid/animation/TypeConverter;")
            "Landroid/animation/TypeConverter;"
            "convert"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            value)))
      (when
        (dex-if-nez
          (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "property" "Landroid/util/Property;"))
        (progn
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "property"
              "Landroid/util/Property;")
            "Landroid/util/Property;"
            "set"
            "(Ljava/lang/Object;Ljava/lang/Object;)V"
            target
            value)
          (return-from method)))
      (dex-try
        (progn
          (when
            (or
              (dex-if-eqz
                (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "setter"
                  "Ljava/lang/reflect/Method;"))
              (dex-if-ne
                (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "setterClass"
                  "Ljava/lang/Class;")
                (dex-invoke-virtual target "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;")))
            (progn
              (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "setter"
                "Ljava/lang/reflect/Method;"
                0)
              (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "setterClass"
                "Ljava/lang/Class;"
                (dex-invoke-virtual target "Ljava/lang/Object;" "getClass" "()Ljava/lang/Class;"))
              (let
                ((name (let ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-const-string "set")) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "capital" "(Ljava/lang/String;)Ljava/lang/String;" (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "propertyName" "Ljava/lang/String;"))) (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
                (let
                  ((%array-4 (dex-invoke-virtual (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "setterClass" "Ljava/lang/Class;") "Ljava/lang/Class;" "getMethods" "()[Ljava/lang/reflect/Method;"))
                    (%i-5 0)
                    (m 0))
                  (block break-2
                    (loop
                      (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-2))
                      (setq m (dex-aget-object %array-4 %i-5))
                      (block continue-3
                        (progn
                          (when
                            (or
                              (not
                                (dex-if-nez
                                  (dex-invoke-virtual
                                    (dex-invoke-virtual m "Ljava/lang/reflect/Method;" "getName"
                                      "()Ljava/lang/String;")
                                    "Ljava/lang/String;"
                                    "equals"
                                    "(Ljava/lang/Object;)Z"
                                    name)))
                              (dex-if-ne
                                (dex-invoke-virtual m "Ljava/lang/reflect/Method;" "getParameterCount" "()I")
                                1))
                            (return-from continue-3))
                          (let
                            ((p (dex-aget-object (dex-invoke-virtual m "Ljava/lang/reflect/Method;" "getParameterTypes" "()[Ljava/lang/Class;") 0)))
                            (when
                              (or
                                (or
                                  (dex-if-eqz
                                    (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "setter"
                                      "Ljava/lang/reflect/Method;"))
                                  (and
                                    (dex-if-nez (dex-instance-of value "Ljava/lang/Float;"))
                                    (dex-if-eq p (dex-const-class "F"))))
                                (and
                                  (dex-if-nez (dex-instance-of value "Ljava/lang/Integer;"))
                                  (dex-if-eq p (dex-const-class "I"))))
                              (dex-iput-object this "Landroid/animation/PropertyValuesHolder;" "setter"
                                "Ljava/lang/reflect/Method;"
                                m)))))
                      (setq %i-5 (dex-add-int %i-5 1)))))
                (when
                  (dex-if-eqz
                    (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "setter"
                      "Ljava/lang/reflect/Method;"))
                  (return-from method)))))
          (let
            ((p-2 (dex-aget-object (dex-invoke-virtual (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "setter" "Ljava/lang/reflect/Method;") "Ljava/lang/reflect/Method;" "getParameterTypes" "()[Ljava/lang/Class;") 0)))
            (if
              (and
                (dex-if-eq p-2 (dex-const-class "F"))
                (let
                  ((%object-6 value))
                  (and
                    (dex-if-nez (dex-instance-of %object-6 "Ljava/lang/Number;"))
                    (progn (setq n (dex-check-cast "Ljava/lang/Number;" %object-6)) t))))
              (setq value
                (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;"
                  (dex-invoke-virtual n "Ljava/lang/Number;" "floatValue" "()F")))
              (when
                (and
                  (dex-if-eq p-2 (dex-const-class "I"))
                  (let
                    ((%object-7 value))
                    (and
                      (dex-if-nez (dex-instance-of %object-7 "Ljava/lang/Number;"))
                      (progn (setq n-2 (dex-check-cast "Ljava/lang/Number;" %object-7)) t))))
                (setq value
                  (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
                    (dex-invoke-virtual n-2 "Ljava/lang/Number;" "intValue" "()I")))))
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "setter"
                "Ljava/lang/reflect/Method;")
              "Ljava/lang/reflect/Method;"
              "invoke"
              "(Ljava/lang/Object;[Ljava/lang/Object;)Ljava/lang/Object;"
              target
              (let
                ((%varargs-8 (dex-new-array "[Ljava/lang/Object;" 1)))
                (dex-aput-object %varargs-8 0 value)
                %varargs-8))))
        (:catch ("Ljava/lang/ReflectiveOperationException;" "Ljava/lang/RuntimeException;") e)))))
(defjava "Landroid/animation/PropertyValuesHolder;" "capital" "(Ljava/lang/String;)Ljava/lang/String;" :ret
  :jstring :args
  ((s :jstring))
  :access (:private :static)
  (block method
    (return-from method
      (if
        (or (dex-if-eqz s) (dex-if-nez (dex-invoke-virtual s "Ljava/lang/String;" "isEmpty" "()Z")))
        (dex-const-string "")
        (let
          ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;"
            (dex-invoke-static "Ljava/lang/Character;" "toUpperCase" "(C)C"
              (dex-invoke-virtual s "Ljava/lang/String;" "charAt" "(I)C" 0)))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-invoke-virtual s "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;" 1))
          (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))))
(defjava "Landroid/animation/PropertyValuesHolder;" "clone" "()Landroid/animation/PropertyValuesHolder;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (dex-try
      (let
        ((h (dex-check-cast "Landroid/animation/PropertyValuesHolder;" (dex-invoke-super this "Ljava/lang/Object;" "clone" "()Ljava/lang/Object;"))))
        (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "setKeyframes"
          "([Landroid/animation/Keyframe;)V"
          (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "keyframes"
            "[Landroid/animation/Keyframe;"))
        (return-from method h))
      (:catch
        ("Ljava/lang/CloneNotSupportedException;")
        e
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/AssertionError;")))
            (dex-invoke-direct %new-1 "Ljava/lang/AssertionError;" "<init>" "(Ljava/lang/Object;)V" e)
            %new-1))))))
(defjava "Landroid/animation/PropertyValuesHolder;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "propertyName" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ": "))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-array-length
            (dex-iget-object this "Landroid/animation/PropertyValuesHolder;" "keyframes"
              "[Landroid/animation/Keyframe;")))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " keyframes"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/animation/PropertyValuesHolder;" "lambda$setFloatValues$0"
  "([FI)Landroid/animation/Keyframe;"
  :ret :jobject
  :args ((values :jarray) (i :jint))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/animation/Keyframe;" "ofFloat" "(FF)Landroid/animation/Keyframe;"
        (dex-int-to-float 0)
        (dex-aget values i)))))
(defjava "Landroid/animation/PropertyValuesHolder;" "lambda$setIntValues$1" "([II)Landroid/animation/Keyframe;"
  :ret :jobject
  :args ((values :jarray) (i :jint))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/animation/Keyframe;" "ofInt" "(FI)Landroid/animation/Keyframe;"
        (dex-int-to-float 0)
        (dex-aget values i)))))
(defjava "Landroid/animation/PropertyValuesHolder;" "lambda$setObjectValues$2"
  "([Ljava/lang/Object;I)Landroid/animation/Keyframe;"
  :ret :jobject
  :args ((values :jarray) (i :jint))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/animation/Keyframe;" "ofObject"
        "(FLjava/lang/Object;)Landroid/animation/Keyframe;"
        (dex-int-to-float 0)
        (dex-aget-object values i)))))
(defjava-class "Landroid/animation/RectEvaluator;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/animation/TypeEvaluator;")
  :access (:public)
  :source "android/animation/RectEvaluator.java")
(defjava-field "Landroid/animation/RectEvaluator;" "reuse" "Landroid/graphics/Rect;" :type :jobject :access
  (:private :final))
(defjava "Landroid/animation/RectEvaluator;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/animation/RectEvaluator;" "reuse" "Landroid/graphics/Rect;" 0)))
(defjava "Landroid/animation/RectEvaluator;" "<init>" "(Landroid/graphics/Rect;)V" :ret :void :args
  ((reuse :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/animation/RectEvaluator;" "reuse" "Landroid/graphics/Rect;" reuse)))
(defjava "Landroid/animation/RectEvaluator;" "evaluate"
  "(FLandroid/graphics/Rect;Landroid/graphics/Rect;)Landroid/graphics/Rect;"
  :ret :jobject
  :args ((fraction :jfloat) (start-value :jobject) (end-value :jobject))
  :access (:public)
  (block method
    (let
      ((l (dex-add-int (dex-iget start-value "Landroid/graphics/Rect;" "left" "I") (dex-float-to-int (dex-mul-float (dex-int-to-float (dex-sub-int (dex-iget end-value "Landroid/graphics/Rect;" "left" "I") (dex-iget start-value "Landroid/graphics/Rect;" "left" "I"))) fraction)))))
      (let
        ((t% (dex-add-int (dex-iget start-value "Landroid/graphics/Rect;" "top" "I") (dex-float-to-int (dex-mul-float (dex-int-to-float (dex-sub-int (dex-iget end-value "Landroid/graphics/Rect;" "top" "I") (dex-iget start-value "Landroid/graphics/Rect;" "top" "I"))) fraction)))))
        (let
          ((r (dex-add-int (dex-iget start-value "Landroid/graphics/Rect;" "right" "I") (dex-float-to-int (dex-mul-float (dex-int-to-float (dex-sub-int (dex-iget end-value "Landroid/graphics/Rect;" "right" "I") (dex-iget start-value "Landroid/graphics/Rect;" "right" "I"))) fraction)))))
          (let
            ((b (dex-add-int (dex-iget start-value "Landroid/graphics/Rect;" "bottom" "I") (dex-float-to-int (dex-mul-float (dex-int-to-float (dex-sub-int (dex-iget end-value "Landroid/graphics/Rect;" "bottom" "I") (dex-iget start-value "Landroid/graphics/Rect;" "bottom" "I"))) fraction)))))
            (when
              (dex-if-eqz
                (dex-iget-object this "Landroid/animation/RectEvaluator;" "reuse" "Landroid/graphics/Rect;"))
              (return-from method
                (let
                  ((%new-1 (dex-new-instance "Landroid/graphics/Rect;")))
                  (dex-invoke-direct %new-1 "Landroid/graphics/Rect;" "<init>" "(IIII)V" l t% r b)
                  %new-1)))
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/animation/RectEvaluator;" "reuse" "Landroid/graphics/Rect;")
              "Landroid/graphics/Rect;"
              "set"
              "(IIII)V"
              l
              t%
              r
              b)
            (return-from method
              (dex-iget-object this "Landroid/animation/RectEvaluator;" "reuse" "Landroid/graphics/Rect;"))))))))
(defjava-class "Landroid/animation/StateListAnimator;" :super "Ljava/lang/Object;" :interfaces
  ("Ljava/lang/Cloneable;")
  :access (:public)
  :source "android/animation/StateListAnimator.java")
(defjava-field "Landroid/animation/StateListAnimator;" "specs" "Ljava/util/ArrayList;" :type :jobject :access
  (:private))
(defjava-field "Landroid/animation/StateListAnimator;" "animators" "Ljava/util/ArrayList;" :type :jobject
  :access (:private))
(defjava "Landroid/animation/StateListAnimator;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/animation/StateListAnimator;" "specs" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/animation/StateListAnimator;" "animators" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))))
(defjava "Landroid/animation/StateListAnimator;" "addState" "([ILandroid/animation/Animator;)V" :ret :void
  :args ((specs :jarray) (animator :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/animation/StateListAnimator;" "specs" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      specs)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/animation/StateListAnimator;" "animators" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      animator)))
(defjava "Landroid/animation/StateListAnimator;" "jumpToCurrentState" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/animation/StateListAnimator;" "animators" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (a 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq a (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (when
              (dex-if-nez (dex-invoke-virtual a "Landroid/animation/Animator;" "isRunning" "()Z"))
              (dex-invoke-virtual a "Landroid/animation/Animator;" "end" "()V"))))))))
(defjava "Landroid/animation/StateListAnimator;" "clone" "()Landroid/animation/StateListAnimator;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((s (let ((%new-1 (dex-new-instance "Landroid/animation/StateListAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/StateListAnimator;" "<init>" "()V") %new-1)))
      (let*
        ((i 0))
        (block break-2
          (loop
            (unless
              (dex-if-lt i
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/animation/StateListAnimator;" "animators"
                    "Ljava/util/ArrayList;")
                  "Ljava/util/ArrayList;"
                  "size"
                  "()I"))
              (return-from break-2))
            (block continue-3
              (dex-invoke-virtual s "Landroid/animation/StateListAnimator;" "addState"
                "([ILandroid/animation/Animator;)V"
                (dex-check-cast "[I"
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/animation/StateListAnimator;" "specs"
                      "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "get"
                    "(I)Ljava/lang/Object;"
                    i))
                (dex-invoke-virtual
                  (dex-check-cast "Landroid/animation/Animator;"
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/animation/StateListAnimator;" "animators"
                        "Ljava/util/ArrayList;")
                      "Ljava/util/ArrayList;"
                      "get"
                      "(I)Ljava/lang/Object;"
                      i))
                  "Landroid/animation/Animator;"
                  "clone"
                  "()Landroid/animation/Animator;")))
            (setq i (dex-add-int i 1)))))
      (return-from method s))))
(defjava-class "Landroid/animation/TimeInterpolator;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/animation/TimeInterpolator.java")
(defjava "Landroid/animation/TimeInterpolator;" "getInterpolation" "(F)F" :ret :jfloat :args
  ((input :jfloat))
  :access (:public :abstract))
(defjava-class "Landroid/animation/TypeConverter;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/animation/TypeConverter.java")
(defjava-field "Landroid/animation/TypeConverter;" "fromClass" "Ljava/lang/Class;" :type :jclass :access
  (:private :final))
(defjava-field "Landroid/animation/TypeConverter;" "toClass" "Ljava/lang/Class;" :type :jclass :access
  (:private :final))
(defjava "Landroid/animation/TypeConverter;" "<init>" "(Ljava/lang/Class;Ljava/lang/Class;)V" :ret :void :args
  ((from-class :jclass) (to-class :jclass))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/animation/TypeConverter;" "fromClass" "Ljava/lang/Class;" from-class)
    (dex-iput-object this "Landroid/animation/TypeConverter;" "toClass" "Ljava/lang/Class;" to-class)))
(defjava "Landroid/animation/TypeConverter;" "convert" "(Ljava/lang/Object;)Ljava/lang/Object;" :ret :jobject
  :args ((value :jobject))
  :access (:public :abstract))
(defjava "Landroid/animation/TypeConverter;" "getTargetType" "()Ljava/lang/Class;" :ret :jclass :args
  ()
  (block method
    (return-from method
      (dex-iget-object this "Landroid/animation/TypeConverter;" "toClass" "Ljava/lang/Class;"))))
(defjava "Landroid/animation/TypeConverter;" "getSourceType" "()Ljava/lang/Class;" :ret :jclass :args
  ()
  (block method
    (return-from method
      (dex-iget-object this "Landroid/animation/TypeConverter;" "fromClass" "Ljava/lang/Class;"))))
(defjava-class "Landroid/animation/TypeEvaluator;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/animation/TypeEvaluator.java")
(defjava "Landroid/animation/TypeEvaluator;" "evaluate"
  "(FLjava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
  :ret :jobject
  :args ((fraction :jfloat) (start-value :jobject) (end-value :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/animation/ValueAnimator;" :super "Landroid/animation/Animator;" :access
  (:public)
  :source "android/animation/ValueAnimator.java")
(defjava-field "Landroid/animation/ValueAnimator;" "RESTART" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/animation/ValueAnimator;" "REVERSE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/animation/ValueAnimator;" "INFINITE" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/animation/ValueAnimator;" "durationScale" "F" :type :jfloat :access
  (:private :static))
(defjava-field "Landroid/animation/ValueAnimator;" "duration" "J" :type :jlong :access (:private))
(defjava-field "Landroid/animation/ValueAnimator;" "startDelay" "J" :type :jlong :access (:private))
(defjava-field "Landroid/animation/ValueAnimator;" "startTime" "J" :type :jlong :access (:private))
(defjava-field "Landroid/animation/ValueAnimator;" "values" "[Landroid/animation/PropertyValuesHolder;" :type
  :jarray)
(defjava-field "Landroid/animation/ValueAnimator;" "interpolator" "Landroid/animation/TimeInterpolator;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/animation/ValueAnimator;" "fraction" "F" :type :jfloat :access (:private))
(defjava-field "Landroid/animation/ValueAnimator;" "running" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/animation/ValueAnimator;" "repeatCount" "I" :type :jint :access (:private))
(defjava-field "Landroid/animation/ValueAnimator;" "repeatMode" "I" :type :jint :access (:private))
(defjava-field "Landroid/animation/ValueAnimator;" "updateListeners" "Ljava/util/ArrayList;" :type :jobject
  :access (:private))
(defjava-field "Landroid/animation/ValueAnimator;" "frame" "Landroid/view/Choreographer$FrameCallback;" :type
  :jobject :access
  (:private))
(defjava "Landroid/animation/ValueAnimator;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/animation/Animator;" "<init>" "()V")
    (dex-iput-wide this "Landroid/animation/ValueAnimator;" "duration" "J" (dex-int-to-long 300))
    (dex-iput-wide this "Landroid/animation/ValueAnimator;" "startTime" "J" (dex-int-to-long -1))
    (dex-iput-object this "Landroid/animation/ValueAnimator;" "interpolator"
      "Landroid/animation/TimeInterpolator;"
      (dex-invoke-custom "Landroid/animation/TimeInterpolator;" "getInterpolation" "(F)F"
        (:invoke-static "Landroid/animation/ValueAnimator;" "lambda$new$0" "(F)F")))
    (dex-iput this "Landroid/animation/ValueAnimator;" "repeatMode" "I"
      (dex-sget "Landroid/animation/ValueAnimator;" "RESTART" "I"))
    (dex-iput-object this "Landroid/animation/ValueAnimator;" "updateListeners" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/animation/ValueAnimator;" "frame"
      "Landroid/view/Choreographer$FrameCallback;"
      (dex-invoke-custom "Landroid/view/Choreographer$FrameCallback;" "doFrame" "(J)V"
        (:invoke-virtual "Landroid/animation/ValueAnimator;" "doFrame" "(J)V")
        this))))
(defjava "Landroid/animation/ValueAnimator;" "ofFloat" "([F)Landroid/animation/ValueAnimator;" :ret :jobject
  :args ((values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ValueAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ValueAnimator;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ValueAnimator;" "setFloatValues" "([F)V" values)
      (return-from method a))))
(defjava "Landroid/animation/ValueAnimator;" "ofInt" "([I)Landroid/animation/ValueAnimator;" :ret :jobject
  :args ((values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ValueAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ValueAnimator;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ValueAnimator;" "setIntValues" "([I)V" values)
      (return-from method a))))
(defjava "Landroid/animation/ValueAnimator;" "getDurationScale" "()F" :ret :jfloat :args
  ()
  :access (:public :static)
  (block method (return-from method (dex-sget "Landroid/animation/ValueAnimator;" "durationScale" "F"))))
(defjava "Landroid/animation/ValueAnimator;" "areAnimatorsEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (b2i
        (dex-if-nez
          (dex-cmpl-float
            (dex-sget "Landroid/animation/ValueAnimator;" "durationScale" "F")
            (dex-int-to-float 0)))))))
(defjava "Landroid/animation/ValueAnimator;" "registerDurationScaleChangeListener"
  "(Landroid/animation/ValueAnimator$DurationScaleChangeListener;)Z"
  :ret :jboolean
  :args ((listener :jobject))
  :access (:public :static)
  (block method (return-from method 1)))
(defjava "Landroid/animation/ValueAnimator;" "unregisterDurationScaleChangeListener"
  "(Landroid/animation/ValueAnimator$DurationScaleChangeListener;)Z"
  :ret :jboolean
  :args ((listener :jobject))
  :access (:public :static)
  (block method (return-from method 1)))
(defjava "Landroid/animation/ValueAnimator;" "ofArgb" "([I)Landroid/animation/ValueAnimator;" :ret :jobject
  :args ((values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (dex-invoke-static "Landroid/animation/ValueAnimator;" "ofInt" "([I)Landroid/animation/ValueAnimator;" values)))
      (dex-invoke-virtual a "Landroid/animation/ValueAnimator;" "setEvaluator"
        "(Landroid/animation/TypeEvaluator;)V"
        (dex-invoke-static "Landroid/animation/ArgbEvaluator;" "getInstance"
          "()Landroid/animation/ArgbEvaluator;"))
      (return-from method a))))
(defjava "Landroid/animation/ValueAnimator;" "ofObject"
  "(Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/ValueAnimator;"
  :ret :jobject
  :args ((evaluator :jobject) (values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ValueAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ValueAnimator;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ValueAnimator;" "setObjectValues" "([Ljava/lang/Object;)V"
        values)
      (dex-invoke-virtual a "Landroid/animation/ValueAnimator;" "setEvaluator"
        "(Landroid/animation/TypeEvaluator;)V"
        evaluator)
      (return-from method a))))
(defjava "Landroid/animation/ValueAnimator;" "ofPropertyValuesHolder"
  "([Landroid/animation/PropertyValuesHolder;)Landroid/animation/ValueAnimator;"
  :ret :jobject
  :args ((values :jarray))
  :access (:public :static :varargs)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/animation/ValueAnimator;"))) (dex-invoke-direct %new-1 "Landroid/animation/ValueAnimator;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual a "Landroid/animation/ValueAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        values)
      (return-from method a))))
(defjava "Landroid/animation/ValueAnimator;" "setFloatValues" "([F)V" :ret :void :args
  ((v :jarray))
  :access (:public :varargs)
  (block method
    (if
      (or
        (dex-if-eqz
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;"))
        (dex-if-eqz
          (dex-array-length
            (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
              "[Landroid/animation/PropertyValuesHolder;"))))
      (dex-invoke-virtual this "Landroid/animation/ValueAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-1 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-1 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofFloat"
              "(Ljava/lang/String;[F)Landroid/animation/PropertyValuesHolder;"
              (dex-const-string "")
              v))
          %varargs-1))
      (dex-invoke-virtual
        (dex-aget-object
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;")
          0)
        "Landroid/animation/PropertyValuesHolder;"
        "setFloatValues"
        "([F)V"
        v))))
(defjava "Landroid/animation/ValueAnimator;" "setIntValues" "([I)V" :ret :void :args
  ((v :jarray))
  :access (:public :varargs)
  (block method
    (if
      (or
        (dex-if-eqz
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;"))
        (dex-if-eqz
          (dex-array-length
            (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
              "[Landroid/animation/PropertyValuesHolder;"))))
      (dex-invoke-virtual this "Landroid/animation/ValueAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-1 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-1 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofInt"
              "(Ljava/lang/String;[I)Landroid/animation/PropertyValuesHolder;"
              (dex-const-string "")
              v))
          %varargs-1))
      (dex-invoke-virtual
        (dex-aget-object
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;")
          0)
        "Landroid/animation/PropertyValuesHolder;"
        "setIntValues"
        "([I)V"
        v))))
(defjava "Landroid/animation/ValueAnimator;" "setObjectValues" "([Ljava/lang/Object;)V" :ret :void :args
  ((v :jarray))
  :access (:public :varargs)
  (block method
    (if
      (or
        (dex-if-eqz
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;"))
        (dex-if-eqz
          (dex-array-length
            (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
              "[Landroid/animation/PropertyValuesHolder;"))))
      (dex-invoke-virtual this "Landroid/animation/ValueAnimator;" "setValues"
        "([Landroid/animation/PropertyValuesHolder;)V"
        (let
          ((%varargs-1 (dex-new-array "[Landroid/animation/PropertyValuesHolder;" 1)))
          (dex-aput-object %varargs-1 0
            (dex-invoke-static "Landroid/animation/PropertyValuesHolder;" "ofObject"
              "(Ljava/lang/String;Landroid/animation/TypeEvaluator;[Ljava/lang/Object;)Landroid/animation/PropertyValuesHolder;"
              (dex-const-string "")
              0
              v))
          %varargs-1))
      (dex-invoke-virtual
        (dex-aget-object
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;")
          0)
        "Landroid/animation/PropertyValuesHolder;"
        "setObjectValues"
        "([Ljava/lang/Object;)V"
        v))))
(defjava "Landroid/animation/ValueAnimator;" "setValues" "([Landroid/animation/PropertyValuesHolder;)V" :ret
  :void :args
  ((values :jarray))
  :access (:public :varargs)
  (block method
    (dex-iput-object this "Landroid/animation/ValueAnimator;" "values"
      "[Landroid/animation/PropertyValuesHolder;"
      values)))
(defjava "Landroid/animation/ValueAnimator;" "getValues" "()[Landroid/animation/PropertyValuesHolder;" :ret
  :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
        "[Landroid/animation/PropertyValuesHolder;"))))
(defjava "Landroid/animation/ValueAnimator;" "setEvaluator" "(Landroid/animation/TypeEvaluator;)V" :ret :void
  :args ((value :jobject))
  :access (:public)
  (block method
    (when
      (and
        (and
          (dex-if-nez value)
          (dex-if-nez
            (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
              "[Landroid/animation/PropertyValuesHolder;")))
        (dex-if-gtz
          (dex-array-length
            (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
              "[Landroid/animation/PropertyValuesHolder;"))))
      (dex-invoke-virtual
        (dex-aget-object
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;")
          0)
        "Landroid/animation/PropertyValuesHolder;"
        "setEvaluator"
        "(Landroid/animation/TypeEvaluator;)V"
        value))))
(defjava "Landroid/animation/ValueAnimator;" "setDuration" "(J)Landroid/animation/ValueAnimator;" :ret :jobject
  :args ((duration :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/animation/ValueAnimator;" "duration" "J" duration)
    (return-from method this)))
(defjava "Landroid/animation/ValueAnimator;" "getDuration" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/animation/ValueAnimator;" "duration" "J"))))
(defjava "Landroid/animation/ValueAnimator;" "getStartDelay" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/animation/ValueAnimator;" "startDelay" "J"))))
(defjava "Landroid/animation/ValueAnimator;" "setStartDelay" "(J)V" :ret :void :args
  ((start-delay :jlong))
  :access (:public)
  (block method (dex-iput-wide this "Landroid/animation/ValueAnimator;" "startDelay" "J" start-delay)))
(defjava "Landroid/animation/ValueAnimator;" "setInterpolator" "(Landroid/animation/TimeInterpolator;)V" :ret
  :void :args
  ((value :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/animation/ValueAnimator;" "interpolator"
      "Landroid/animation/TimeInterpolator;"
      (if
        (dex-if-nez value)
        value
        (dex-invoke-custom "Landroid/animation/TimeInterpolator;" "getInterpolation" "(F)F"
          (:invoke-static "Landroid/animation/ValueAnimator;" "lambda$setInterpolator$1" "(F)F"))))))
(defjava "Landroid/animation/ValueAnimator;" "getInterpolator" "()Landroid/animation/TimeInterpolator;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/animation/ValueAnimator;" "interpolator"
        "Landroid/animation/TimeInterpolator;"))))
(defjava "Landroid/animation/ValueAnimator;" "setRepeatCount" "(I)V" :ret :void :args
  ((value :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/animation/ValueAnimator;" "repeatCount" "I" value)))
(defjava "Landroid/animation/ValueAnimator;" "getRepeatCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/animation/ValueAnimator;" "repeatCount" "I"))))
(defjava "Landroid/animation/ValueAnimator;" "setRepeatMode" "(I)V" :ret :void :args
  ((value :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/animation/ValueAnimator;" "repeatMode" "I" value)))
(defjava "Landroid/animation/ValueAnimator;" "getRepeatMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/animation/ValueAnimator;" "repeatMode" "I"))))
(defjava "Landroid/animation/ValueAnimator;" "isRunning" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/animation/ValueAnimator;" "running" "Z"))))
(defjava "Landroid/animation/ValueAnimator;" "addUpdateListener"
  "(Landroid/animation/ValueAnimator$AnimatorUpdateListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/animation/ValueAnimator;" "updateListeners" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      listener)))
(defjava "Landroid/animation/ValueAnimator;" "removeUpdateListener"
  "(Landroid/animation/ValueAnimator$AnimatorUpdateListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/animation/ValueAnimator;" "updateListeners" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "remove"
      "(Ljava/lang/Object;)Z"
      listener)))
(defjava "Landroid/animation/ValueAnimator;" "removeAllUpdateListeners" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/animation/ValueAnimator;" "updateListeners" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "clear"
      "()V")))
(defjava "Landroid/animation/ValueAnimator;" "getAnimatedFraction" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/animation/ValueAnimator;" "fraction" "F"))))
(defjava "Landroid/animation/ValueAnimator;" "getAnimatedValue" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((t% (dex-invoke-interface (dex-iget-object this "Landroid/animation/ValueAnimator;" "interpolator" "Landroid/animation/TimeInterpolator;") "Landroid/animation/TimeInterpolator;" "getInterpolation" "(F)F" (dex-iget this "Landroid/animation/ValueAnimator;" "fraction" "F"))))
      (return-from method
        (if
          (and
            (dex-if-nez
              (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
                "[Landroid/animation/PropertyValuesHolder;"))
            (dex-if-gtz
              (dex-array-length
                (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
                  "[Landroid/animation/PropertyValuesHolder;"))))
          (dex-invoke-virtual
            (dex-aget-object
              (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
                "[Landroid/animation/PropertyValuesHolder;")
              0)
            "Landroid/animation/PropertyValuesHolder;"
            "value"
            "(F)Ljava/lang/Object;"
            t%)
          (dex-invoke-static "Ljava/lang/Float;" "valueOf" "(F)Ljava/lang/Float;" t%))))))
(defjava "Landroid/animation/ValueAnimator;" "getAnimatedValue" "(Ljava/lang/String;)Ljava/lang/Object;" :ret
  :jobject :args
  ((property-name :jstring))
  :access (:public)
  (block method
    (let
      ((t% (dex-invoke-interface (dex-iget-object this "Landroid/animation/ValueAnimator;" "interpolator" "Landroid/animation/TimeInterpolator;") "Landroid/animation/TimeInterpolator;" "getInterpolation" "(F)F" (dex-iget this "Landroid/animation/ValueAnimator;" "fraction" "F"))))
      (when
        (dex-if-nez
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;"))
        (let
          ((%array-3 (dex-iget-object this "Landroid/animation/ValueAnimator;" "values" "[Landroid/animation/PropertyValuesHolder;"))
            (%i-4 0)
            (h 0))
          (block break-1
            (loop
              (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
              (setq h (dex-aget-object %array-3 %i-4))
              (block continue-2
                (when
                  (dex-if-nez
                    (dex-invoke-virtual
                      (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "getPropertyName"
                        "()Ljava/lang/String;")
                      "Ljava/lang/String;"
                      "equals"
                      "(Ljava/lang/Object;)Z"
                      property-name))
                  (return-from method
                    (dex-invoke-virtual h "Landroid/animation/PropertyValuesHolder;" "value"
                      "(F)Ljava/lang/Object;"
                      t%))))
              (setq %i-4 (dex-add-int %i-4 1))))))
      (return-from method 0))))
(defjava "Landroid/animation/ValueAnimator;" "animateValue" "(F)V" :ret :void :args
  ((fraction :jfloat))
  (block method))
(defjava "Landroid/animation/ValueAnimator;" "getCurrentPlayTime" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-ltz
          (dex-cmp-long
            (dex-iget-wide this "Landroid/animation/ValueAnimator;" "startTime" "J")
            (dex-int-to-long 0)))
        (dex-int-to-long 0)
        (dex-sub-long
          (dex-invoke-static "Landroid/os/SystemClock;" "uptimeMillis" "()J")
          (dex-iget-wide this "Landroid/animation/ValueAnimator;" "startTime" "J"))))))
(defjava "Landroid/animation/ValueAnimator;" "setCurrentPlayTime" "(J)V" :ret :void :args
  ((play-time :jlong))
  :access (:public)
  (block method
    (dex-iput this "Landroid/animation/ValueAnimator;" "fraction" "F"
      (if
        (dex-if-eqz
          (dex-cmp-long
            (dex-iget-wide this "Landroid/animation/ValueAnimator;" "duration" "J")
            (dex-int-to-long 0)))
        (dex-int-to-float 1)
        (dex-invoke-static "Ljava/lang/Math;" "min" "(FF)F"
          (dex-int-to-float 1)
          (dex-div-float
            (dex-long-to-float play-time)
            (dex-long-to-float (dex-iget-wide this "Landroid/animation/ValueAnimator;" "duration" "J"))))))))
(defjava "Landroid/animation/ValueAnimator;" "setCurrentFraction" "(F)V" :ret :void :args
  ((fraction :jfloat))
  :access (:public)
  (block method (dex-iput this "Landroid/animation/ValueAnimator;" "fraction" "F" fraction)))
(defjava "Landroid/animation/ValueAnimator;" "start" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/animation/ValueAnimator;" "running" "Z" 1)
    (dex-iput-wide this "Landroid/animation/ValueAnimator;" "startTime" "J" (dex-int-to-long -1))
    (when
      (dex-if-nez (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
      (let
        ((%iterator-3 (dex-invoke-virtual (let ((%new-4 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;")) %new-4) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
          (l 0))
        (block break-1
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-1))
            (setq l (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-2
              (dex-invoke-interface l "Landroid/animation/Animator$AnimatorListener;" "onAnimationStart"
                "(Landroid/animation/Animator;)V"
                this))))))
    (dex-invoke-virtual
      (dex-invoke-static "Landroid/view/Choreographer;" "getInstance" "()Landroid/view/Choreographer;")
      "Landroid/view/Choreographer;"
      "postFrameCallback"
      "(Landroid/view/Choreographer$FrameCallback;)V"
      (dex-iget-object this "Landroid/animation/ValueAnimator;" "frame"
        "Landroid/view/Choreographer$FrameCallback;"))))
(defjava "Landroid/animation/ValueAnimator;" "doFrame" "(J)V" :ret :void :args
  ((frame-time-nanos :jlong))
  :access (:private)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/animation/ValueAnimator;" "running" "Z")))
      (return-from method))
    (let
      ((now (dex-div-long frame-time-nanos (dex-int-to-long 1000000))))
      (when
        (dex-if-ltz
          (dex-cmp-long
            (dex-iget-wide this "Landroid/animation/ValueAnimator;" "startTime" "J")
            (dex-int-to-long 0)))
        (dex-iput-wide this "Landroid/animation/ValueAnimator;" "startTime" "J"
          (dex-add-long now (dex-iget-wide this "Landroid/animation/ValueAnimator;" "startDelay" "J"))))
      (let
        ((scaled (dex-float-to-long (dex-mul-float (dex-long-to-float (dex-iget-wide this "Landroid/animation/ValueAnimator;" "duration" "J")) (dex-sget "Landroid/animation/ValueAnimator;" "durationScale" "F")))))
        (dex-iput this "Landroid/animation/ValueAnimator;" "fraction" "F"
          (if
            (dex-if-lez (dex-cmp-long scaled (dex-int-to-long 0)))
            (dex-int-to-float 1)
            (dex-invoke-static "Ljava/lang/Math;" "max" "(FF)F"
              (dex-int-to-float 0)
              (dex-invoke-static "Ljava/lang/Math;" "min" "(FF)F"
                (dex-int-to-float 1)
                (dex-div-float
                  (dex-long-to-float
                    (dex-sub-long now
                      (dex-iget-wide this "Landroid/animation/ValueAnimator;" "startTime" "J")))
                  (dex-long-to-float scaled))))))
        (dex-invoke-virtual this "Landroid/animation/ValueAnimator;" "animateValue" "(F)V"
          (dex-iget this "Landroid/animation/ValueAnimator;" "fraction" "F"))
        (let
          ((%iterator-3 (dex-invoke-virtual (let ((%new-4 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/animation/ValueAnimator;" "updateListeners" "Ljava/util/ArrayList;")) %new-4) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
            (l 0))
          (block break-1
            (loop
              (unless
                (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
                (return-from break-1))
              (setq l (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
              (block continue-2
                (dex-invoke-interface l "Landroid/animation/ValueAnimator$AnimatorUpdateListener;"
                  "onAnimationUpdate"
                  "(Landroid/animation/ValueAnimator;)V"
                  this)))))
        (if
          (dex-if-gez
            (dex-cmpl-float
              (dex-iget this "Landroid/animation/ValueAnimator;" "fraction" "F")
              (dex-int-to-float 1)))
          (dex-invoke-virtual this "Landroid/animation/ValueAnimator;" "end" "()V")
          (dex-invoke-virtual
            (dex-invoke-static "Landroid/view/Choreographer;" "getInstance" "()Landroid/view/Choreographer;")
            "Landroid/view/Choreographer;"
            "postFrameCallback"
            "(Landroid/view/Choreographer$FrameCallback;)V"
            (dex-iget-object this "Landroid/animation/ValueAnimator;" "frame"
              "Landroid/view/Choreographer$FrameCallback;")))))))
(defjava "Landroid/animation/ValueAnimator;" "cancel" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/animation/ValueAnimator;" "running" "Z")))
      (return-from method))
    (dex-iput-boolean this "Landroid/animation/ValueAnimator;" "running" "Z" 0)
    (when
      (dex-if-nez (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
      (let
        ((%iterator-3 (dex-invoke-virtual (let ((%new-4 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;")) %new-4) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
          (l 0))
        (block break-1
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-1))
            (setq l (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-2
              (progn
                (dex-invoke-interface l "Landroid/animation/Animator$AnimatorListener;" "onAnimationCancel"
                  "(Landroid/animation/Animator;)V"
                  this)
                (dex-invoke-interface l "Landroid/animation/Animator$AnimatorListener;" "onAnimationEnd"
                  "(Landroid/animation/Animator;)V"
                  this)))))))))
(defjava "Landroid/animation/ValueAnimator;" "end" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/animation/ValueAnimator;" "running" "Z")))
      (return-from method))
    (dex-iput-boolean this "Landroid/animation/ValueAnimator;" "running" "Z" 0)
    (dex-iput this "Landroid/animation/ValueAnimator;" "fraction" "F" (dex-int-to-float 1))
    (dex-invoke-virtual this "Landroid/animation/ValueAnimator;" "animateValue" "(F)V"
      (dex-iget this "Landroid/animation/ValueAnimator;" "fraction" "F"))
    (let
      ((%iterator-3 (dex-invoke-virtual (let ((%new-4 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-4 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/animation/ValueAnimator;" "updateListeners" "Ljava/util/ArrayList;")) %new-4) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (l 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq l (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-interface l "Landroid/animation/ValueAnimator$AnimatorUpdateListener;"
              "onAnimationUpdate"
              "(Landroid/animation/ValueAnimator;)V"
              this)))))
    (when
      (dex-if-nez (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
      (let
        ((%iterator-7 (dex-invoke-virtual (let ((%new-8 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-8 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V" (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;")) %new-8) "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
          (l-2 0))
        (block break-5
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-7 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-5))
            (setq l-2 (dex-invoke-interface %iterator-7 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-6
              (dex-invoke-interface l-2 "Landroid/animation/Animator$AnimatorListener;" "onAnimationEnd"
                "(Landroid/animation/Animator;)V"
                this))))))))
(defjava "Landroid/animation/ValueAnimator;" "reverse" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/animation/ValueAnimator;" "start" "()V")))
(defjava "Landroid/animation/ValueAnimator;" "clone" "()Landroid/animation/ValueAnimator;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((a (dex-check-cast "Landroid/animation/ValueAnimator;" (dex-invoke-super this "Landroid/animation/Animator;" "clone" "()Landroid/animation/Animator;"))))
      (dex-iput-object a "Landroid/animation/ValueAnimator;" "updateListeners" "Ljava/util/ArrayList;"
        (let
          ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
            (dex-iget-object this "Landroid/animation/ValueAnimator;" "updateListeners" "Ljava/util/ArrayList;"))
          %new-1))
      (when
        (dex-if-nez (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
        (dex-iput-object a "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"
          (let
            ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
            (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
              (dex-iget-object this "Landroid/animation/Animator;" "listeners" "Ljava/util/ArrayList;"))
            %new-2)))
      (dex-iput-object a "Landroid/animation/ValueAnimator;" "frame"
        "Landroid/view/Choreographer$FrameCallback;"
        (dex-invoke-custom "Landroid/view/Choreographer$FrameCallback;" "doFrame" "(J)V"
          (:invoke-virtual "Landroid/animation/ValueAnimator;" "doFrame" "(J)V")
          a))
      (dex-iput-boolean a "Landroid/animation/ValueAnimator;" "running" "Z" 0)
      (dex-iput-wide a "Landroid/animation/ValueAnimator;" "startTime" "J" (dex-int-to-long -1))
      (when
        (dex-if-nez
          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;"))
        (progn
          (dex-iput-object a "Landroid/animation/ValueAnimator;" "values"
            "[Landroid/animation/PropertyValuesHolder;"
            (dex-new-array "[Landroid/animation/PropertyValuesHolder;"
              (dex-array-length
                (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
                  "[Landroid/animation/PropertyValuesHolder;"))))
          (let*
            ((i 0))
            (block break-3
              (loop
                (unless
                  (dex-if-lt i
                    (dex-array-length
                      (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
                        "[Landroid/animation/PropertyValuesHolder;")))
                  (return-from break-3))
                (block continue-4
                  (let*
                    ((%array-5 (dex-iget-object a "Landroid/animation/ValueAnimator;" "values" "[Landroid/animation/PropertyValuesHolder;"))
                      (%index-6 i))
                    (dex-aput-object %array-5 %index-6
                      (dex-invoke-virtual
                        (dex-aget-object
                          (dex-iget-object this "Landroid/animation/ValueAnimator;" "values"
                            "[Landroid/animation/PropertyValuesHolder;")
                          i)
                        "Landroid/animation/PropertyValuesHolder;"
                        "clone"
                        "()Landroid/animation/PropertyValuesHolder;"))))
                (setq i (dex-add-int i 1)))))))
      (return-from method a))))
(defjava "Landroid/animation/ValueAnimator;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method (dex-sput "Landroid/animation/ValueAnimator;" "durationScale" "F" (dex-int-to-float 1))))
(defjava "Landroid/animation/ValueAnimator;" "lambda$new$0" "(F)F" :ret :jfloat :args
  ((t% :jfloat))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-add-float
        (dex-double-to-float
          (dex-div-double
            (dex-invoke-static "Ljava/lang/Math;" "cos" "(D)D"
              (dex-mul-double
                (dex-float-to-double (dex-add-float t% (dex-int-to-float 1)))
                (dex-sget-wide "Ljava/lang/Math;" "PI" "D")))
            (dex-int-to-double 2)))
        (dex-const-float #x3F000000)))))
(defjava "Landroid/animation/ValueAnimator;" "lambda$setInterpolator$1" "(F)F" :ret :jfloat :args
  ((t% :jfloat))
  :access (:private :static :synthetic)
  (block method (return-from method t%)))
(defjava-class "Landroid/animation/ValueAnimator$AnimatorUpdateListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/animation/ValueAnimator.java"
  :outer "Landroid/animation/ValueAnimator;")
(defjava "Landroid/animation/ValueAnimator$AnimatorUpdateListener;" "onAnimationUpdate"
  "(Landroid/animation/ValueAnimator;)V"
  :ret :void
  :args ((animation :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/animation/ValueAnimator$DurationScaleChangeListener;" :super "Ljava/lang/Object;"
  :access (:public :static :abstract :interface)
  :source "android/animation/ValueAnimator.java"
  :outer "Landroid/animation/ValueAnimator;")
(defjava "Landroid/animation/ValueAnimator$DurationScaleChangeListener;" "onChanged" "(F)V" :ret :void :args
  ((scale :jfloat))
  :access (:public :abstract))
