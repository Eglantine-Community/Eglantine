;;;; android-app.lisp - Java classes of android-app, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/app/ActionBar;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/app/ActionBar.java")
(defjava "Landroid/app/ActionBar;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/ActionBar;" "show" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Landroid/app/ActionBar;" "hide" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Landroid/app/ActionBar;" "isShowing" "()Z" :ret :jboolean :args () :access (:public :abstract))
(defjava "Landroid/app/ActionBar;" "getDisplayOptions" "()I" :ret :jint :args () :access (:public :abstract))
(defjava "Landroid/app/ActionBar;" "getThemedContext" "()Landroid/content/Context;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/ActionBar;" "setHomeActionContentDescription" "(I)V" :ret :void :args
  ((res-id :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/ActionBar;" "setHomeAsUpIndicator" "(Landroid/graphics/drawable/Drawable;)V" :ret :void
  :args ((indicator :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/app/Activity;" :super "Landroid/view/ContextThemeWrapper;" :interfaces
  ("Landroid/view/LayoutInflater$Factory2;" "Landroid/view/Window$Callback;" "Landroid/view/KeyEvent$Callback;"
    "Landroid/view/View$OnCreateContextMenuListener;"
    "Landroid/content/ComponentCallbacks2;")
  :access (:public)
  :source "android/app/Activity.java")
(defjava-field "Landroid/app/Activity;" "RESULT_CANCELED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Activity;" "RESULT_OK" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/app/Activity;" "RESULT_FIRST_USER" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Activity;" "DEFAULT_KEYS_DISABLE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Activity;" "DEFAULT_KEYS_DIALER" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Activity;" "DEFAULT_KEYS_SHORTCUT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/Activity;" "DEFAULT_KEYS_SEARCH_LOCAL" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/Activity;" "DEFAULT_KEYS_SEARCH_GLOBAL" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/Activity;" "OVERRIDE_TRANSITION_OPEN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Activity;" "OVERRIDE_TRANSITION_CLOSE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Activity;" "FOCUSED_STATE_SET" "[I" :type :jarray :access
  (:protected :static :final))
(defjava-field "Landroid/app/Activity;" "application" "Landroid/app/Application;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/Activity;" "intent" "Landroid/content/Intent;" :type :jobject :access (:private))
(defjava-field "Landroid/app/Activity;" "info" "Landroid/content/pm/ActivityInfo;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/Activity;" "applied" "Landroid/content/res/Configuration;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Activity;" "component" "Landroid/content/ComponentName;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/Activity;" "window" "Landroid/view/Window;" :type :jobject :access (:private))
(defjava-field "Landroid/app/Activity;" "windowManager" "Landroid/view/WindowManager;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/Activity;" "title" "Ljava/lang/CharSequence;" :type :jobject :access (:private))
(defjava-field "Landroid/app/Activity;" "called" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Activity;" "finished" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Activity;" "resumed" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Activity;" "stopped" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Activity;" "destroyed" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Activity;" "changingConfigurations" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Activity;" "visible" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Activity;" "windowAdded" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Activity;" "lastNonConfigurationInstance" "Ljava/lang/Object;" :type :jobject
  :access (:private))
(defjava-field "Landroid/app/Activity;" "lifecycleCallbacks" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Activity;" "fragmentManager" "Landroid/app/FragmentManager;" :type :jobject
  :access (:private))
(defjava-field "Landroid/app/Activity;" "resultCode" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/Activity;" "requestedOrientation" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/Activity;" "resultData" "Landroid/content/Intent;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/Activity;" "parent" "Landroid/app/Activity;" :type :jobject :access (:private))
(defjava-field "Landroid/app/Activity;" "mediaController" "Landroid/media/session/MediaController;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/app/Activity;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/Activity;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/view/ContextThemeWrapper;" "<init>" "(Landroid/content/Context;I)V" 0 0)
    (dex-iput-object this "Landroid/app/Activity;" "applied" "Landroid/content/res/Configuration;"
      (dex-invoke-static "Lsnx/android/Device;" "configuration" "()Landroid/content/res/Configuration;"))
    (dex-iput-boolean this "Landroid/app/Activity;" "stopped" "Z" 1)
    (dex-iput-boolean this "Landroid/app/Activity;" "visible" "Z" 1)
    (dex-iput-object this "Landroid/app/Activity;" "lifecycleCallbacks" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput this "Landroid/app/Activity;" "resultCode" "I"
      (dex-sget "Landroid/app/Activity;" "RESULT_CANCELED" "I"))
    (dex-iput this "Landroid/app/Activity;" "requestedOrientation" "I"
      (dex-sget "Landroid/content/pm/ActivityInfo;" "SCREEN_ORIENTATION_UNSPECIFIED" "I"))
    (dex-iput-object this "Landroid/app/Activity;" "handler" "Landroid/os/Handler;"
      (let
        ((%new-2 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-2 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
          (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
        %new-2))))
(defjava "Landroid/app/Activity;" "attach"
  "(Landroid/content/Context;Landroid/app/Application;Landroid/content/Intent;Landroid/content/pm/ActivityInfo;Landroid/view/WindowManager;Ljava/lang/Object;)V"
  :ret :void
  :args ((base :jobject)
          (app :jobject)
          (intent :jobject)
          (info :jobject)
          (wm :jobject)
          (last-non-config :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "attachBaseContext" "(Landroid/content/Context;)V" base)
    (dex-iput-object this "Landroid/app/Activity;" "application" "Landroid/app/Application;" app)
    (dex-iput-object this "Landroid/app/Activity;" "intent" "Landroid/content/Intent;" intent)
    (dex-iput-object this "Landroid/app/Activity;" "info" "Landroid/content/pm/ActivityInfo;" info)
    (dex-iput-object this "Landroid/app/Activity;" "component" "Landroid/content/ComponentName;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/ComponentName;")))
        (dex-invoke-direct %new-1 "Landroid/content/ComponentName;" "<init>"
          "(Ljava/lang/String;Ljava/lang/String;)V"
          (dex-iget-object info "Landroid/content/pm/PackageItemInfo;" "packageName" "Ljava/lang/String;")
          (dex-iget-object info "Landroid/content/pm/PackageItemInfo;" "name" "Ljava/lang/String;"))
        %new-1))
    (dex-iput-object this "Landroid/app/Activity;" "title" "Ljava/lang/CharSequence;"
      (dex-invoke-virtual info "Landroid/content/pm/ActivityInfo;" "loadLabel"
        "(Landroid/content/pm/PackageManager;)Ljava/lang/CharSequence;"
        (dex-invoke-virtual base "Landroid/content/Context;" "getPackageManager"
          "()Landroid/content/pm/PackageManager;")))
    (dex-iput-object this "Landroid/app/Activity;" "lastNonConfigurationInstance" "Ljava/lang/Object;"
      last-non-config)
    (dex-iput-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;"
      (let
        ((%new-2 (dex-new-instance "Landroid/view/Window;")))
        (dex-invoke-direct %new-2 "Landroid/view/Window;" "<init>" "(Landroid/content/Context;)V" this)
        %new-2))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;")
      "Landroid/view/Window;"
      "setCallback"
      "(Landroid/view/Window$Callback;)V"
      this)
    (dex-invoke-virtual
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "getLayoutInflater"
        "()Landroid/view/LayoutInflater;")
      "Landroid/view/LayoutInflater;"
      "setPrivateFactory"
      "(Landroid/view/LayoutInflater$Factory2;)V"
      this)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;")
      "Landroid/view/Window;"
      "setWindowManager"
      "(Landroid/view/WindowManager;Landroid/os/IBinder;Ljava/lang/String;)V"
      wm
      (let
        ((%new-3 (dex-new-instance "Landroid/os/Binder;")))
        (dex-invoke-direct %new-3 "Landroid/os/Binder;" "<init>" "()V")
        %new-3)
      (dex-iget-object info "Landroid/content/pm/PackageItemInfo;" "name" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/app/Activity;" "windowManager" "Landroid/view/WindowManager;" wm)
    (when
      (dex-if-nez (dex-iget info "Landroid/content/pm/ActivityInfo;" "softInputMode" "I"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "setSoftInputMode"
        "(I)V"
        (dex-iget info "Landroid/content/pm/ActivityInfo;" "softInputMode" "I")))
    (dex-invoke-virtual
      (dex-check-cast "Landroid/window/OnBackInvokedDispatcher$Default;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;")
          "Landroid/view/Window;"
          "getOnBackInvokedDispatcher"
          "()Landroid/window/OnBackInvokedDispatcher;"))
      "Landroid/window/OnBackInvokedDispatcher$Default;"
      "setFallback"
      "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-virtual "Landroid/app/Activity;" "onBackPressed" "()V")
        this))
    (dex-iput-object this "Landroid/app/Activity;" "fragmentManager" "Landroid/app/FragmentManager;"
      (let
        ((%new-4 (dex-new-instance "Landroid/app/FragmentManager;")))
        (dex-invoke-direct %new-4 "Landroid/app/FragmentManager;" "<init>" "(Landroid/app/Activity;)V" this)
        %new-4))
    (let
      ((theme (dex-invoke-virtual info "Landroid/content/pm/ActivityInfo;" "getThemeResource" "()I")))
      (when (dex-if-nez theme) (dex-invoke-virtual this "Landroid/app/Activity;" "setTheme" "(I)V" theme)))))
(defjava "Landroid/app/Activity;" "getIntent" "()Landroid/content/Intent;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Activity;" "intent" "Landroid/content/Intent;"))))
(defjava "Landroid/app/Activity;" "appliedConfiguration" "()Landroid/content/res/Configuration;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/res/Configuration;")))
        (dex-invoke-direct %new-1 "Landroid/content/res/Configuration;" "<init>"
          "(Landroid/content/res/Configuration;)V"
          (dex-iget-object this "Landroid/app/Activity;" "applied" "Landroid/content/res/Configuration;"))
        %new-1))))
(defjava "Landroid/app/Activity;" "applyConfiguration" "(Landroid/content/res/Configuration;)V" :ret :void
  :args ((config :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Activity;" "applied" "Landroid/content/res/Configuration;")
      "Landroid/content/res/Configuration;"
      "setTo"
      "(Landroid/content/res/Configuration;)V"
      config)))
(defjava "Landroid/app/Activity;" "setIntent" "(Landroid/content/Intent;)V" :ret :void :args
  ((new-intent :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Activity;" "intent" "Landroid/content/Intent;" new-intent)))
(defjava "Landroid/app/Activity;" "getApplication" "()Landroid/app/Application;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Activity;" "application" "Landroid/app/Application;"))))
(defjava "Landroid/app/Activity;" "isChild" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (b2i (dex-if-nez (dex-iget-object this "Landroid/app/Activity;" "parent" "Landroid/app/Activity;"))))))
(defjava "Landroid/app/Activity;" "getParent" "()Landroid/app/Activity;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Activity;" "parent" "Landroid/app/Activity;"))))
(defjava "Landroid/app/Activity;" "getWindowManager" "()Landroid/view/WindowManager;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Activity;" "windowManager" "Landroid/view/WindowManager;"))))
(defjava "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;"))))
(defjava "Landroid/app/Activity;" "requestWindowFeature" "(I)Z" :ret :jboolean :args
  ((feature-id :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
        "Landroid/view/Window;"
        "requestFeature"
        "(I)Z"
        feature-id))))
(defjava "Landroid/app/Activity;" "getOnBackInvokedDispatcher" "()Landroid/window/OnBackInvokedDispatcher;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "getOnBackInvokedDispatcher"
        "()Landroid/window/OnBackInvokedDispatcher;"))))
(defjava "Landroid/app/Activity;" "getComponentName" "()Landroid/content/ComponentName;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Activity;" "component" "Landroid/content/ComponentName;"))))
(defjava "Landroid/app/Activity;" "getCallingActivity" "()Landroid/content/ComponentName;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "getCallingPackage" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "getReferrer" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "getTaskId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/app/Activity;" "isTaskRoot" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/app/Activity;" "moveTaskToBack" "(Z)Z" :ret :jboolean :args
  ((non-root :jboolean))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "getCurrentFocus" "()Landroid/view/View;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;")
          "Landroid/view/Window;"
          "getCurrentFocus"
          "()Landroid/view/View;")
        0))))
(defjava "Landroid/app/Activity;" "getFragmentManager" "()Landroid/app/FragmentManager;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Activity;" "fragmentManager" "Landroid/app/FragmentManager;"))))
(defjava "Landroid/app/Activity;" "getActionBar" "()Landroid/app/ActionBar;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "getMenuInflater" "()Landroid/view/MenuInflater;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/view/MenuInflater;")))
        (dex-invoke-direct %new-1 "Landroid/view/MenuInflater;" "<init>" "(Landroid/content/Context;)V" this)
        %new-1))))
(defjava "Landroid/app/Activity;" "getLayoutInflater" "()Landroid/view/LayoutInflater;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
        "Landroid/view/Window;"
        "getLayoutInflater"
        "()Landroid/view/LayoutInflater;"))))
(defjava "Landroid/app/Activity;" "getTitle" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Activity;" "title" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/Activity;" "setTitle" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((title :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Activity;" "title" "Ljava/lang/CharSequence;" title)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;")
      "Landroid/view/Window;"
      "setTitle"
      "(Ljava/lang/CharSequence;)V"
      title)))
(defjava "Landroid/app/Activity;" "setTitle" "(I)V" :ret :void :args
  ((title-id :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "setTitle" "(Ljava/lang/CharSequence;)V"
      (dex-invoke-virtual this "Landroid/app/Activity;" "getText" "(I)Ljava/lang/CharSequence;" title-id))))
(defjava "Landroid/app/Activity;" "setTitleColor" "(I)V" :ret :void :args
  ((text-color :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "getTitleColor" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "isFinishing" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/Activity;" "finished" "Z"))))
(defjava "Landroid/app/Activity;" "isDestroyed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/Activity;" "destroyed" "Z"))))
(defjava "Landroid/app/Activity;" "isChangingConfigurations" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/app/Activity;" "changingConfigurations" "Z"))))
(defjava "Landroid/app/Activity;" "isInMultiWindowMode" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "isInPictureInPictureMode" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "enterPictureInPictureMode" "(Landroid/app/PictureInPictureParams;)Z" :ret
  :jboolean :args
  ((params :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "setPictureInPictureParams" "(Landroid/app/PictureInPictureParams;)V" :ret
  :void :args
  ((params :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "isVoiceInteraction" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "isVoiceInteractionRoot" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "isLaunchedFromBubble" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "isActivityTransitionRunning" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "getLastNonConfigurationInstance" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Activity;" "lastNonConfigurationInstance" "Ljava/lang/Object;"))))
(defjava "Landroid/app/Activity;" "onRetainNonConfigurationInstance" "()Ljava/lang/Object;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "runOnUiThread" "(Ljava/lang/Runnable;)V" :ret :void :args
  ((action :jobject))
  :access (:public :final)
  (block method
    (if
      (dex-if-eq
        (dex-invoke-static "Landroid/os/Looper;" "myLooper" "()Landroid/os/Looper;")
        (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
      (dex-invoke-interface action "Ljava/lang/Runnable;" "run" "()V")
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Activity;" "handler" "Landroid/os/Handler;")
        "Landroid/os/Handler;"
        "post"
        "(Ljava/lang/Runnable;)Z"
        action))))
(defjava "Landroid/app/Activity;" "setRequestedOrientation" "(I)V" :ret :void :args
  ((requested-orientation :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/app/Activity;" "requestedOrientation" "I" requested-orientation)
    (dex-invoke-static "Lsnx/android/Device;" "rotate" "(I)V" requested-orientation)))
(defjava "Landroid/app/Activity;" "getRequestedOrientation" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/Activity;" "requestedOrientation" "I"))))
(defjava "Landroid/app/Activity;" "setVisible" "(Z)V" :ret :void :args
  ((visible :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/Activity;" "visible" "Z" visible)))
(defjava "Landroid/app/Activity;" "setShowWhenLocked" "(Z)V" :ret :void :args
  ((show-when-locked :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setTurnScreenOn" "(Z)V" :ret :void :args
  ((turn-screen-on :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setInheritShowWhenLocked" "(Z)V" :ret :void :args
  ((inherit-show-when-locked :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setTaskDescription" "(Landroid/app/ActivityManager$TaskDescription;)V" :ret
  :void :args
  ((task-description :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setVolumeControlStream" "(I)V" :ret :void :args
  ((stream-type :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setDefaultKeyMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setFinishOnTouchOutside" "(Z)V" :ret :void :args
  ((finish :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setLocusContext" "(Landroid/content/LocusId;Landroid/os/Bundle;)V" :ret
  :void :args
  ((locus-id :jobject) (bundle :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setVrModeEnabled" "(ZLandroid/content/ComponentName;)V" :ret :void :args
  ((enabled :jboolean) (requested-component :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setMediaController" "(Landroid/media/session/MediaController;)V" :ret :void
  :args ((controller :jobject))
  :access (:public :final)
  (block method
    (dex-iput-object this "Landroid/app/Activity;" "mediaController" "Landroid/media/session/MediaController;"
      controller)))
(defjava "Landroid/app/Activity;" "getMediaController" "()Landroid/media/session/MediaController;" :ret
  :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Activity;" "mediaController"
        "Landroid/media/session/MediaController;"))))
(defjava "Landroid/app/Activity;" "requestDragAndDropPermissions"
  "(Landroid/view/DragEvent;)Landroid/view/DragAndDropPermissions;"
  :ret :jobject
  :args ((event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "getLocalClassName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((pkg (dex-invoke-virtual this "Landroid/app/Activity;" "getPackageName" "()Ljava/lang/String;")))
      (let
        ((cls (dex-invoke-virtual (dex-iget-object this "Landroid/app/Activity;" "component" "Landroid/content/ComponentName;") "Landroid/content/ComponentName;" "getClassName" "()Ljava/lang/String;")))
        (return-from method
          (if
            (and
              (and
                (dex-if-nez
                  (dex-invoke-virtual cls "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z" pkg))
                (dex-if-gt
                  (dex-invoke-virtual cls "Ljava/lang/String;" "length" "()I")
                  (dex-invoke-virtual pkg "Ljava/lang/String;" "length" "()I")))
              (dex-if-eq
                (dex-invoke-virtual cls "Ljava/lang/String;" "charAt" "(I)C"
                  (dex-invoke-virtual pkg "Ljava/lang/String;" "length" "()I"))
                46))
            (dex-invoke-virtual cls "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
              (dex-add-int (dex-invoke-virtual pkg "Ljava/lang/String;" "length" "()I") 1))
            cls))))))
(defjava "Landroid/app/Activity;" "setRecentsScreenshotEnabled" "(Z)V" :ret :void :args
  ((enabled :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setTranslucent" "(Z)V" :ret :void :args
  ((translucent :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "reportFullyDrawn" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "overridePendingTransition" "(II)V" :ret :void :args
  ((enter-anim :jint) (exit-anim :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "overridePendingTransition" "(III)V" :ret :void :args
  ((enter-anim :jint) (exit-anim :jint) (background-color :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "overrideActivityTransition" "(III)V" :ret :void :args
  ((override-type :jint) (enter-anim :jint) (exit-anim :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "overrideActivityTransition" "(IIII)V" :ret :void :args
  ((override-type :jint) (enter-anim :jint) (exit-anim :jint) (background-color :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "clearOverrideActivityTransition" "(I)V" :ret :void :args
  ((override-type :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "postponeEnterTransition" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "startPostponedEnterTransition" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setEnterSharedElementCallback" "(Landroid/app/SharedElementCallback;)V" :ret
  :void :args
  ((callback :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setExitSharedElementCallback" "(Landroid/app/SharedElementCallback;)V" :ret
  :void :args
  ((callback :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "recreate" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-static "Lsnx/android/app/Activities;" "recreate" "(Landroid/app/Activity;)V" this)))
(defjava "Landroid/app/Activity;" "registerActivityLifecycleCallbacks"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/Activity;" "lifecycleCallbacks" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Activity;" "lifecycleCallbacks" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "add"
          "(Ljava/lang/Object;)Z"
          callback)
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/Activity;" "unregisterActivityLifecycleCallbacks"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/Activity;" "lifecycleCallbacks" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Activity;" "lifecycleCallbacks" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "remove"
          "(Ljava/lang/Object;)Z"
          callback)
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/Activity;" "getSystemService" "(Ljava/lang/String;)Ljava/lang/Object;" :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-sget-object "Landroid/content/Context;" "WINDOW_SERVICE" "Ljava/lang/String;")
          "Ljava/lang/String;"
          "equals"
          "(Ljava/lang/Object;)Z"
          name))
      (return-from method
        (dex-iget-object this "Landroid/app/Activity;" "windowManager" "Landroid/view/WindowManager;")))
    (return-from method
      (dex-invoke-super this "Landroid/view/ContextThemeWrapper;" "getSystemService"
        "(Ljava/lang/String;)Ljava/lang/Object;"
        name))))
(defjava "Landroid/app/Activity;" "findViewById" "(I)Landroid/view/View;" :ret :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
        "Landroid/view/Window;"
        "findViewById"
        "(I)Landroid/view/View;"
        id))))
(defjava "Landroid/app/Activity;" "requireViewById" "(I)Landroid/view/View;" :ret :jobject :args
  ((id :jint))
  :access (:public :final)
  (block method
    (let
      ((v (dex-invoke-virtual this "Landroid/app/Activity;" "findViewById" "(I)Landroid/view/View;" id)))
      (when
        (dex-if-eqz v)
        (dex-throw
          (let
            ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
              (dex-const-string "ID does not reference a View inside this Activity"))
            %new-1)))
      (return-from method v))))
(defjava "Landroid/app/Activity;" "setContentView" "(I)V" :ret :void :args
  ((layout-res-id :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
      "Landroid/view/Window;"
      "setContentView"
      "(I)V"
      layout-res-id)))
(defjava "Landroid/app/Activity;" "getPreferences" "(I)Landroid/content/SharedPreferences;" :ret :jobject :args
  ((mode :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Activity;" "getSharedPreferences"
        "(Ljava/lang/String;I)Landroid/content/SharedPreferences;"
        (dex-invoke-virtual this "Landroid/app/Activity;" "getLocalClassName" "()Ljava/lang/String;")
        mode))))
(defjava "Landroid/app/Activity;" "setContentView" "(Landroid/view/View;)V" :ret :void :args
  ((view :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
      "Landroid/view/Window;"
      "setContentView"
      "(Landroid/view/View;)V"
      view)))
(defjava "Landroid/app/Activity;" "setContentView"
  "(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V"
  :ret :void
  :args ((view :jobject) (params :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
      "Landroid/view/Window;"
      "setContentView"
      "(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V"
      view
      params)))
(defjava "Landroid/app/Activity;" "addContentView"
  "(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V"
  :ret :void
  :args ((view :jobject) (params :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
      "Landroid/view/Window;"
      "addContentView"
      "(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V"
      view
      params)))
(defjava "Landroid/app/Activity;" "callbacks" "()[Landroid/app/Application$ActivityLifecycleCallbacks;" :ret
  :jarray :args
  ()
  :access (:private)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/Activity;" "lifecycleCallbacks" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (dex-check-cast "[Landroid/app/Application$ActivityLifecycleCallbacks;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Activity;" "lifecycleCallbacks" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "toArray"
              "([Ljava/lang/Object;)[Ljava/lang/Object;"
              (dex-new-array "[Landroid/app/Application$ActivityLifecycleCallbacks;" 0))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/Activity;" "up" "(Landroid/app/Activity$Each;)V" :ret :void :args
  ((e :jobject))
  :access (:private)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Activity;" "application" "Landroid/app/Application;"))
      (let
        ((%array-3 (dex-invoke-virtual (dex-iget-object this "Landroid/app/Activity;" "application" "Landroid/app/Application;") "Landroid/app/Application;" "activityCallbacks" "()[Landroid/app/Application$ActivityLifecycleCallbacks;"))
          (%i-4 0)
          (c 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
            (setq c (dex-aget-object %array-3 %i-4))
            (block continue-2
              (dex-invoke-interface e "Landroid/app/Activity$Each;" "run"
                "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
                c))
            (setq %i-4 (dex-add-int %i-4 1))))))
    (let
      ((%array-7 (dex-invoke-direct this "Landroid/app/Activity;" "callbacks" "()[Landroid/app/Application$ActivityLifecycleCallbacks;"))
        (%i-8 0)
        (c-2 0))
      (block break-5
        (loop
          (unless (dex-if-lt %i-8 (dex-array-length %array-7)) (return-from break-5))
          (setq c-2 (dex-aget-object %array-7 %i-8))
          (block continue-6
            (dex-invoke-interface e "Landroid/app/Activity$Each;" "run"
              "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
              c-2))
          (setq %i-8 (dex-add-int %i-8 1)))))))
(defjava "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V" :ret :void :args
  ((e :jobject))
  :access (:private)
  (block method
    (let
      ((own (dex-invoke-direct this "Landroid/app/Activity;" "callbacks" "()[Landroid/app/Application$ActivityLifecycleCallbacks;")))
      (let*
        ((i (dex-sub-int (dex-array-length own) 1)))
        (block break-1
          (loop
            (unless (dex-if-gez i) (return-from break-1))
            (block continue-2
              (dex-invoke-interface e "Landroid/app/Activity$Each;" "run"
                "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
                (dex-aget-object own i)))
            (setq i (dex-sub-int i 1)))))
      (when
        (dex-if-nez (dex-iget-object this "Landroid/app/Activity;" "application" "Landroid/app/Application;"))
        (let
          ((app (dex-invoke-virtual (dex-iget-object this "Landroid/app/Activity;" "application" "Landroid/app/Application;") "Landroid/app/Application;" "activityCallbacks" "()[Landroid/app/Application$ActivityLifecycleCallbacks;")))
          (let*
            ((i-2 (dex-sub-int (dex-array-length app) 1)))
            (block break-4
              (loop
                (unless (dex-if-gez i-2) (return-from break-4))
                (block continue-5
                  (dex-invoke-interface e "Landroid/app/Activity$Each;" "run"
                    "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
                    (dex-aget-object app i-2)))
                (setq i-2 (dex-sub-int i-2 1))))))))))
(defjava "Landroid/app/Activity;" "check" "(Ljava/lang/String;)V" :ret :void :args
  ((what :jstring))
  :access (:private)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/app/Activity;" "called" "Z")))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Landroid/app/SuperNotCalledException;")))
          (dex-invoke-direct %new-2 "Landroid/app/SuperNotCalledException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Activity "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/app/Activity;" "component" "Landroid/content/ComponentName;")
                  "Landroid/content/ComponentName;"
                  "toShortString"
                  "()Ljava/lang/String;"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " did not call through to super."))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                what)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "()"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))))
(defjava "Landroid/app/Activity;" "performCreate" "(Landroid/os/Bundle;)V" :ret :void :args
  ((icicle :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "up" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performCreate$0"
          "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this
        icicle))
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 0)
    (dex-invoke-virtual this "Landroid/app/Activity;" "onCreate" "(Landroid/os/Bundle;)V" icicle)
    (dex-invoke-direct this "Landroid/app/Activity;" "check" "(Ljava/lang/String;)V"
      (dex-const-string "onCreate"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Activity;" "fragmentManager" "Landroid/app/FragmentManager;")
      "Landroid/app/FragmentManager;"
      "dispatchCreate"
      "()V")
    (dex-invoke-direct this "Landroid/app/Activity;" "up" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performCreate$1"
          "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this
        icicle))))
(defjava "Landroid/app/Activity;" "performStart" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "up" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performStart$2"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 0)
    (dex-invoke-virtual this "Landroid/app/Activity;" "onStart" "()V")
    (dex-invoke-direct this "Landroid/app/Activity;" "check" "(Ljava/lang/String;)V"
      (dex-const-string "onStart"))
    (dex-iput-boolean this "Landroid/app/Activity;" "stopped" "Z" 0)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Activity;" "fragmentManager" "Landroid/app/FragmentManager;")
      "Landroid/app/FragmentManager;"
      "dispatchStart"
      "()V")
    (dex-invoke-direct this "Landroid/app/Activity;" "up" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performStart$3"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))))
(defjava "Landroid/app/Activity;" "performRestoreInstanceState" "(Landroid/os/Bundle;)V" :ret :void :args
  ((state :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onRestoreInstanceState" "(Landroid/os/Bundle;)V" state)))
(defjava "Landroid/app/Activity;" "performPostCreate" "(Landroid/os/Bundle;)V" :ret :void :args
  ((icicle :jobject))
  :access (:public :final)
  (block method
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 0)
    (dex-invoke-virtual this "Landroid/app/Activity;" "onPostCreate" "(Landroid/os/Bundle;)V" icicle)
    (dex-invoke-direct this "Landroid/app/Activity;" "check" "(Ljava/lang/String;)V"
      (dex-const-string "onPostCreate"))))
(defjava "Landroid/app/Activity;" "performResume" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "up" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performResume$4"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 0)
    (dex-invoke-virtual this "Landroid/app/Activity;" "onResume" "()V")
    (dex-invoke-direct this "Landroid/app/Activity;" "check" "(Ljava/lang/String;)V"
      (dex-const-string "onResume"))
    (dex-iput-boolean this "Landroid/app/Activity;" "resumed" "Z" 1)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Activity;" "fragmentManager" "Landroid/app/FragmentManager;")
      "Landroid/app/FragmentManager;"
      "dispatchResume"
      "()V")
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 0)
    (dex-invoke-virtual this "Landroid/app/Activity;" "onPostResume" "()V")
    (dex-invoke-direct this "Landroid/app/Activity;" "check" "(Ljava/lang/String;)V"
      (dex-const-string "onPostResume"))
    (dex-invoke-direct this "Landroid/app/Activity;" "up" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performResume$5"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))))
(defjava "Landroid/app/Activity;" "makeVisible" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method
    (when
      (or
        (dex-if-nez (dex-iget-boolean this "Landroid/app/Activity;" "windowAdded" "Z"))
        (not (dex-if-nez (dex-iget-boolean this "Landroid/app/Activity;" "visible" "Z"))))
      (return-from method))
    (dex-iput-boolean this "Landroid/app/Activity;" "windowAdded" "Z" 1)
    (let*
      ((%object-1 (dex-invoke-virtual (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;") "Landroid/view/Window;" "getAttributes" "()Landroid/view/WindowManager$LayoutParams;")))
      (dex-iput %object-1 "Landroid/view/WindowManager$LayoutParams;" "type" "I"
        (dex-sget "Landroid/view/WindowManager$LayoutParams;" "TYPE_BASE_APPLICATION" "I")))
    (dex-invoke-interface
      (dex-iget-object this "Landroid/app/Activity;" "windowManager" "Landroid/view/WindowManager;")
      "Landroid/view/WindowManager;"
      "addView"
      "(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "getDecorView"
        "()Landroid/view/View;")
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "getAttributes"
        "()Landroid/view/WindowManager$LayoutParams;"))))
(defjava "Landroid/app/Activity;" "performPause" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performPause$6"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Activity;" "fragmentManager" "Landroid/app/FragmentManager;")
      "Landroid/app/FragmentManager;"
      "dispatchPause"
      "()V")
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 0)
    (dex-invoke-virtual this "Landroid/app/Activity;" "onPause" "()V")
    (dex-invoke-direct this "Landroid/app/Activity;" "check" "(Ljava/lang/String;)V"
      (dex-const-string "onPause"))
    (dex-iput-boolean this "Landroid/app/Activity;" "resumed" "Z" 0)
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performPause$7"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))))
(defjava "Landroid/app/Activity;" "performSaveInstanceState" "(Landroid/os/Bundle;)V" :ret :void :args
  ((out-state :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performSaveInstanceState$8"
          "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this
        out-state))
    (dex-invoke-virtual this "Landroid/app/Activity;" "onSaveInstanceState" "(Landroid/os/Bundle;)V" out-state)
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performSaveInstanceState$9"
          "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this
        out-state))))
(defjava "Landroid/app/Activity;" "performStop" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performStop$10"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Activity;" "fragmentManager" "Landroid/app/FragmentManager;")
      "Landroid/app/FragmentManager;"
      "dispatchStop"
      "()V")
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 0)
    (dex-invoke-virtual this "Landroid/app/Activity;" "onStop" "()V")
    (dex-invoke-direct this "Landroid/app/Activity;" "check" "(Ljava/lang/String;)V"
      (dex-const-string "onStop"))
    (dex-iput-boolean this "Landroid/app/Activity;" "stopped" "Z" 1)
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performStop$11"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))))
(defjava "Landroid/app/Activity;" "performDestroy" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performDestroy$12"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))
    (dex-iput-boolean this "Landroid/app/Activity;" "destroyed" "Z" 1)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Activity;" "fragmentManager" "Landroid/app/FragmentManager;")
      "Landroid/app/FragmentManager;"
      "dispatchDestroy"
      "()V")
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 0)
    (dex-invoke-virtual this "Landroid/app/Activity;" "onDestroy" "()V")
    (dex-invoke-direct this "Landroid/app/Activity;" "check" "(Ljava/lang/String;)V"
      (dex-const-string "onDestroy"))
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/app/Activity;" "windowAdded" "Z"))
      (dex-invoke-interface
        (dex-iget-object this "Landroid/app/Activity;" "windowManager" "Landroid/view/WindowManager;")
        "Landroid/view/WindowManager;"
        "removeViewImmediate"
        "(Landroid/view/View;)V"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Activity;" "window" "Landroid/view/Window;")
          "Landroid/view/Window;"
          "getDecorView"
          "()Landroid/view/View;")))
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$performDestroy$13"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))))
(defjava "Landroid/app/Activity;" "performNewIntent" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onNewIntent" "(Landroid/content/Intent;)V" intent)))
(defjava "Landroid/app/Activity;" "performActivityResult" "(IILandroid/content/Intent;)V" :ret :void :args
  ((request-code :jint) (result-code :jint) (data :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onActivityResult" "(IILandroid/content/Intent;)V"
      request-code
      result-code
      data)))
(defjava "Landroid/app/Activity;" "setChangingConfigurations" "(Z)V" :ret :void :args
  ((changing :jboolean))
  :access (:public :final)
  (block method (dex-iput-boolean this "Landroid/app/Activity;" "changingConfigurations" "Z" changing)))
(defjava "Landroid/app/Activity;" "resultCode" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/app/Activity;" "resultCode" "I"))))
(defjava "Landroid/app/Activity;" "stoppedState" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/Activity;" "stopped" "Z"))))
(defjava "Landroid/app/Activity;" "resultData" "()Landroid/content/Intent;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Activity;" "resultData" "Landroid/content/Intent;"))))
(defjava "Landroid/app/Activity;" "activityInfo" "()Landroid/content/pm/ActivityInfo;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Activity;" "info" "Landroid/content/pm/ActivityInfo;"))))
(defjava "Landroid/app/Activity;" "onCreate" "(Landroid/os/Bundle;)V" :ret :void :args
  ((saved-instance-state :jobject))
  :access (:protected)
  (block method
    (when
      (dex-if-nez saved-instance-state)
      (let
        ((w (dex-invoke-virtual saved-instance-state "Landroid/os/Bundle;" "getBundle" "(Ljava/lang/String;)Landroid/os/Bundle;" (dex-const-string "android:viewHierarchyState"))))
        (when
          (dex-if-nez w)
          (dex-invoke-virtual
            (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
            "Landroid/view/Window;"
            "restoreHierarchyState"
            "(Landroid/os/Bundle;)V"
            w))))
    (dex-invoke-direct this "Landroid/app/Activity;" "up" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$onCreate$14"
          "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this
        saved-instance-state))
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onCreate" "(Landroid/os/Bundle;Landroid/os/PersistableBundle;)V" :ret :void
  :args ((saved-instance-state :jobject) (persistent-state :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onCreate" "(Landroid/os/Bundle;)V" saved-instance-state)))
(defjava "Landroid/app/Activity;" "onRestoreInstanceState" "(Landroid/os/Bundle;)V" :ret :void :args
  ((saved-instance-state :jobject))
  :access (:protected)
  (block method))
(defjava "Landroid/app/Activity;" "onRestoreInstanceState"
  "(Landroid/os/Bundle;Landroid/os/PersistableBundle;)V"
  :ret :void
  :args ((saved-instance-state :jobject) (persistent-state :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onRestoreInstanceState" "(Landroid/os/Bundle;)V"
      saved-instance-state)))
(defjava "Landroid/app/Activity;" "onPostCreate" "(Landroid/os/Bundle;)V" :ret :void :args
  ((saved-instance-state :jobject))
  :access (:protected)
  (block method (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onPostCreate" "(Landroid/os/Bundle;Landroid/os/PersistableBundle;)V" :ret
  :void :args
  ((saved-instance-state :jobject) (persistent-state :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onPostCreate" "(Landroid/os/Bundle;)V"
      saved-instance-state)))
(defjava "Landroid/app/Activity;" "onStart" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "up" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$onStart$15"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onRestart" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onStateNotSaved" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onResume" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "up" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$onResume$16"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onPostResume" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onTopResumedActivityChanged" "(Z)V" :ret :void :args
  ((is-top-resumed-activity :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onNewIntent" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:protected)
  (block method))
(defjava "Landroid/app/Activity;" "onSaveInstanceState" "(Landroid/os/Bundle;)V" :ret :void :args
  ((out-state :jobject))
  :access (:protected)
  (block method
    (dex-invoke-virtual out-state "Landroid/os/Bundle;" "putBundle" "(Ljava/lang/String;Landroid/os/Bundle;)V"
      (dex-const-string "android:viewHierarchyState")
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
        "Landroid/view/Window;"
        "saveHierarchyState"
        "()Landroid/os/Bundle;"))
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$onSaveInstanceState$17"
          "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this
        out-state))))
(defjava "Landroid/app/Activity;" "onSaveInstanceState" "(Landroid/os/Bundle;Landroid/os/PersistableBundle;)V"
  :ret :void
  :args ((out-state :jobject) (out-persistent-state :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onSaveInstanceState" "(Landroid/os/Bundle;)V" out-state)))
(defjava "Landroid/app/Activity;" "onPause" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$onPause$18"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onUserLeaveHint" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method))
(defjava "Landroid/app/Activity;" "onStop" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$onStop$19"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onDestroy" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-direct this "Landroid/app/Activity;" "down" "(Landroid/app/Activity$Each;)V"
      (dex-invoke-custom "Landroid/app/Activity$Each;" "run"
        "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
        (:invoke-direct "Landroid/app/Activity;" "lambda$onDestroy$20"
          "(Landroid/app/Application$ActivityLifecycleCallbacks;)V")
        this))
    (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onConfigurationChanged" "(Landroid/content/res/Configuration;)V" :ret :void
  :args ((new-config :jobject))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onLowMemory" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onTrimMemory" "(I)V" :ret :void :args
  ((level :jint))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/Activity;" "called" "Z" 1)))
(defjava "Landroid/app/Activity;" "onMultiWindowModeChanged" "(ZLandroid/content/res/Configuration;)V" :ret
  :void :args
  ((is-in-multi-window-mode :jboolean) (new-config :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onMultiWindowModeChanged" "(Z)V" is-in-multi-window-mode)))
(defjava "Landroid/app/Activity;" "onMultiWindowModeChanged" "(Z)V" :ret :void :args
  ((is-in-multi-window-mode :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onPictureInPictureModeChanged" "(ZLandroid/content/res/Configuration;)V"
  :ret :void
  :args ((is-in-picture-in-picture-mode :jboolean) (new-config :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onPictureInPictureModeChanged" "(Z)V"
      is-in-picture-in-picture-mode)))
(defjava "Landroid/app/Activity;" "onPictureInPictureModeChanged" "(Z)V" :ret :void :args
  ((is-in-picture-in-picture-mode :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onPictureInPictureRequested" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onProvideAssistData" "(Landroid/os/Bundle;)V" :ret :void :args
  ((data :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onEnterAnimationComplete" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onLocalVoiceInteractionStarted" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onLocalVoiceInteractionStopped" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "finish" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when (dex-if-nez (dex-iget-boolean this "Landroid/app/Activity;" "finished" "Z")) (return-from method))
    (dex-iput-boolean this "Landroid/app/Activity;" "finished" "Z" 1)
    (dex-invoke-static "Lsnx/android/app/Activities;" "finish" "(Landroid/app/Activity;)V" this)))
(defjava "Landroid/app/Activity;" "finishAffinity" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/app/Activity;" "finish" "()V")))
(defjava "Landroid/app/Activity;" "finishAfterTransition" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/app/Activity;" "finish" "()V")))
(defjava "Landroid/app/Activity;" "finishAndRemoveTask" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/app/Activity;" "finish" "()V")))
(defjava "Landroid/app/Activity;" "finishActivity" "(I)V" :ret :void :args
  ((request-code :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "setResult" "(I)V" :ret :void :args
  ((result-code :jint))
  :access (:public :final)
  (block method (dex-iput this "Landroid/app/Activity;" "resultCode" "I" result-code)))
(defjava "Landroid/app/Activity;" "setResult" "(ILandroid/content/Intent;)V" :ret :void :args
  ((result-code :jint) (data :jobject))
  :access (:public :final)
  (block method
    (dex-iput this "Landroid/app/Activity;" "resultCode" "I" result-code)
    (dex-iput-object this "Landroid/app/Activity;" "resultData" "Landroid/content/Intent;" data)))
(defjava "Landroid/app/Activity;" "onActivityResult" "(IILandroid/content/Intent;)V" :ret :void :args
  ((request-code :jint) (result-code :jint) (data :jobject))
  :access (:protected)
  (block method))
(defjava "Landroid/app/Activity;" "onActivityReenter" "(ILandroid/content/Intent;)V" :ret :void :args
  ((result-code :jint) (data :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "startActivity" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "startActivity"
      "(Landroid/content/Intent;Landroid/os/Bundle;)V"
      intent
      0)))
(defjava "Landroid/app/Activity;" "startActivity" "(Landroid/content/Intent;Landroid/os/Bundle;)V" :ret :void
  :args ((intent :jobject) (options :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "startActivityForResult"
      "(Landroid/content/Intent;ILandroid/os/Bundle;)V"
      intent
      -1
      options)))
(defjava "Landroid/app/Activity;" "startActivityForResult" "(Landroid/content/Intent;I)V" :ret :void :args
  ((intent :jobject) (request-code :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "startActivityForResult"
      "(Landroid/content/Intent;ILandroid/os/Bundle;)V"
      intent
      request-code
      0)))
(defjava "Landroid/app/Activity;" "startActivityForResult" "(Landroid/content/Intent;ILandroid/os/Bundle;)V"
  :ret :void
  :args ((intent :jobject) (request-code :jint) (options :jobject))
  :access (:public)
  (block method
    (dex-invoke-static "Lsnx/android/app/Activities;" "start"
      "(Landroid/app/Activity;Landroid/content/Intent;ILandroid/os/Bundle;)V"
      this
      intent
      request-code
      options)))
(defjava "Landroid/app/Activity;" "startActivityIfNeeded" "(Landroid/content/Intent;I)Z" :ret :jboolean :args
  ((intent :jobject) (request-code :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "startActivityForResult" "(Landroid/content/Intent;I)V"
      intent
      request-code)
    (return-from method 1)))
(defjava "Landroid/app/Activity;" "startIntentSenderForResult"
  "(Landroid/content/IntentSender;ILandroid/content/Intent;IIILandroid/os/Bundle;)V"
  :ret :void
  :args ((intent :jobject)
          (request-code :jint)
          (fill-in-intent :jobject)
          (flags-mask :jint)
          (flags-values :jint)
          (extra-flags :jint)
          (options :jobject))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Landroid/content/IntentSender$SendIntentException;")))
        (dex-invoke-direct %new-1 "Landroid/content/IntentSender$SendIntentException;" "<init>"
          "(Ljava/lang/String;)V"
          (dex-const-string "snx: no intent senders"))
        %new-1))))
(defjava "Landroid/app/Activity;" "startIntentSenderForResult"
  "(Landroid/content/IntentSender;ILandroid/content/Intent;III)V"
  :ret :void
  :args ((intent :jobject)
          (request-code :jint)
          (fill-in-intent :jobject)
          (flags-mask :jint)
          (flags-values :jint)
          (extra-flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "startIntentSenderForResult"
      "(Landroid/content/IntentSender;ILandroid/content/Intent;IIILandroid/os/Bundle;)V"
      intent
      request-code
      fill-in-intent
      flags-mask
      flags-values
      extra-flags
      0)))
(defjava "Landroid/app/Activity;" "requestPermissions" "([Ljava/lang/String;I)V" :ret :void :args
  ((permissions :jarray) (request-code :jint))
  :access (:public :final)
  (block method
    (let
      ((results (dex-new-array "[I" (dex-array-length permissions))))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Activity;" "handler" "Landroid/os/Handler;")
        "Landroid/os/Handler;"
        "post"
        "(Ljava/lang/Runnable;)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-direct "Landroid/app/Activity;" "lambda$requestPermissions$21" "(I[Ljava/lang/String;[I)V")
          this
          request-code
          permissions
          results)))))
(defjava "Landroid/app/Activity;" "requestPermissions" "([Ljava/lang/String;II)V" :ret :void :args
  ((permissions :jarray) (request-code :jint) (device-id :jint))
  :access (:public :final)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "requestPermissions" "([Ljava/lang/String;I)V"
      permissions
      request-code)))
(defjava "Landroid/app/Activity;" "onRequestPermissionsResult" "(I[Ljava/lang/String;[I)V" :ret :void :args
  ((request-code :jint) (permissions :jarray) (grant-results :jarray))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onRequestPermissionsResult" "(I[Ljava/lang/String;[II)V" :ret :void :args
  ((request-code :jint) (permissions :jarray) (grant-results :jarray) (device-id :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onRequestPermissionsResult" "(I[Ljava/lang/String;[I)V"
      request-code
      permissions
      grant-results)))
(defjava "Landroid/app/Activity;" "shouldShowRequestPermissionRationale" "(Ljava/lang/String;)Z" :ret :jboolean
  :args ((permission :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "shouldShowRequestPermissionRationale" "(Ljava/lang/String;I)Z" :ret
  :jboolean :args
  ((permission :jstring) (device-id :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onUserInteraction" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "dispatchTouchEvent" "(Landroid/view/MotionEvent;)Z" :ret :jboolean :args
  ((ev :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eq
        (dex-invoke-virtual ev "Landroid/view/MotionEvent;" "getAction" "()I")
        (dex-sget "Landroid/view/MotionEvent;" "ACTION_DOWN" "I"))
      (dex-invoke-virtual this "Landroid/app/Activity;" "onUserInteraction" "()V"))
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
          "Landroid/view/Window;"
          "superDispatchTouchEvent"
          "(Landroid/view/MotionEvent;)Z"
          ev))
      (return-from method 1))
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Activity;" "onTouchEvent" "(Landroid/view/MotionEvent;)Z" ev))))
(defjava "Landroid/app/Activity;" "dispatchKeyEvent" "(Landroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((event :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onUserInteraction" "()V")
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
          "Landroid/view/Window;"
          "superDispatchKeyEvent"
          "(Landroid/view/KeyEvent;)Z"
          event))
      (return-from method 1))
    (let
      ((decor (dex-invoke-virtual (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;") "Landroid/view/Window;" "getDecorView" "()Landroid/view/View;")))
      (return-from method
        (dex-invoke-virtual event "Landroid/view/KeyEvent;" "dispatch"
          "(Landroid/view/KeyEvent$Callback;Landroid/view/KeyEvent$DispatcherState;Ljava/lang/Object;)Z"
          this
          (if
            (dex-if-nez decor)
            (dex-invoke-virtual decor "Landroid/view/View;" "getKeyDispatcherState"
              "()Landroid/view/KeyEvent$DispatcherState;")
            0)
          this)))))
(defjava "Landroid/app/Activity;" "dispatchKeyShortcutEvent" "(Landroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((event :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onUserInteraction" "()V")
    (return-from method
      (b2i
        (or
          (dex-if-nez
            (dex-invoke-virtual
              (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
              "Landroid/view/Window;"
              "superDispatchKeyShortcutEvent"
              "(Landroid/view/KeyEvent;)Z"
              event))
          (dex-if-nez
            (dex-invoke-virtual this "Landroid/app/Activity;" "onKeyShortcut" "(ILandroid/view/KeyEvent;)Z"
              (dex-invoke-virtual event "Landroid/view/KeyEvent;" "getKeyCode" "()I")
              event)))))))
(defjava "Landroid/app/Activity;" "dispatchTrackballEvent" "(Landroid/view/MotionEvent;)Z" :ret :jboolean :args
  ((ev :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Activity;" "onTrackballEvent" "(Landroid/view/MotionEvent;)Z" ev))))
(defjava "Landroid/app/Activity;" "dispatchGenericMotionEvent" "(Landroid/view/MotionEvent;)Z" :ret :jboolean
  :args ((ev :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onUserInteraction" "()V")
    (return-from method
      (b2i
        (or
          (dex-if-nez
            (dex-invoke-virtual
              (dex-invoke-virtual this "Landroid/app/Activity;" "getWindow" "()Landroid/view/Window;")
              "Landroid/view/Window;"
              "superDispatchGenericMotionEvent"
              "(Landroid/view/MotionEvent;)Z"
              ev))
          (dex-if-nez
            (dex-invoke-virtual this "Landroid/app/Activity;" "onGenericMotionEvent"
              "(Landroid/view/MotionEvent;)Z"
              ev)))))))
(defjava "Landroid/app/Activity;" "dispatchPopulateAccessibilityEvent"
  "(Landroid/view/accessibility/AccessibilityEvent;)Z"
  :ret :jboolean
  :args ((event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onTouchEvent" "(Landroid/view/MotionEvent;)Z" :ret :jboolean :args
  ((event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onTrackballEvent" "(Landroid/view/MotionEvent;)Z" :ret :jboolean :args
  ((event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onGenericMotionEvent" "(Landroid/view/MotionEvent;)Z" :ret :jboolean :args
  ((event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onKeyShortcut" "(ILandroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((key-code :jint) (event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onKeyDown" "(ILandroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((key-code :jint) (event :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_BACK" "I"))
      (progn
        (dex-invoke-virtual event "Landroid/view/KeyEvent;" "startTracking" "()V")
        (return-from method 1)))
    (return-from method 0)))
(defjava "Landroid/app/Activity;" "onKeyLongPress" "(ILandroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((key-code :jint) (event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onKeyUp" "(ILandroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((key-code :jint) (event :jobject))
  :access (:public)
  (let
    ((dd 0))
    (block method
      (when
        (and
          (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_BACK" "I"))
          (not (dex-if-nez (dex-invoke-virtual event "Landroid/view/KeyEvent;" "isCanceled" "()Z"))))
        (let
          ((d (dex-invoke-virtual this "Landroid/app/Activity;" "getOnBackInvokedDispatcher" "()Landroid/window/OnBackInvokedDispatcher;")))
          (if
            (let
              ((%object-1 d))
              (and
                (dex-if-nez (dex-instance-of %object-1 "Landroid/window/OnBackInvokedDispatcher$Default;"))
                (progn
                  (setq dd (dex-check-cast "Landroid/window/OnBackInvokedDispatcher$Default;" %object-1))
                  t)))
            (dex-invoke-virtual dd "Landroid/window/OnBackInvokedDispatcher$Default;" "invoke" "()Z")
            (dex-invoke-virtual this "Landroid/app/Activity;" "onBackPressed" "()V"))
          (return-from method 1)))
      (return-from method 0))))
(defjava "Landroid/app/Activity;" "onKeyMultiple" "(IILandroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((key-code :jint) (repeat-count :jint) (event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onBackPressed" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Activity;" "fragmentManager" "Landroid/app/FragmentManager;")
          "Landroid/app/FragmentManager;"
          "popBackStackImmediate"
          "()Z"))
      (return-from method))
    (dex-invoke-virtual this "Landroid/app/Activity;" "finishAfterTransition" "()V")))
(defjava "Landroid/app/Activity;" "onNavigateUp" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/app/Activity;" "finish" "()V") (return-from method 1)))
(defjava "Landroid/app/Activity;" "getParentActivityIntent" "()Landroid/content/Intent;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((name (dex-iget-object (dex-iget-object this "Landroid/app/Activity;" "info" "Landroid/content/pm/ActivityInfo;") "Landroid/content/pm/ActivityInfo;" "parentActivityName" "Ljava/lang/String;")))
      (return-from method
        (if
          (dex-if-nez name)
          (dex-invoke-virtual
            (let
              ((%new-1 (dex-new-instance "Landroid/content/Intent;")))
              (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "()V")
              %new-1)
            "Landroid/content/Intent;"
            "setClassName"
            "(Landroid/content/Context;Ljava/lang/String;)Landroid/content/Intent;"
            this
            name)
          0)))))
(defjava "Landroid/app/Activity;" "shouldUpRecreateTask" "(Landroid/content/Intent;)Z" :ret :jboolean :args
  ((target-intent :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "navigateUpTo" "(Landroid/content/Intent;)Z" :ret :jboolean :args
  ((up-intent :jobject))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/app/Activity;" "finish" "()V") (return-from method 0)))
(defjava "Landroid/app/Activity;" "onSearchRequested" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onSearchRequested" "(Landroid/view/SearchEvent;)Z" :ret :jboolean :args
  ((search-event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onPointerCaptureChanged" "(Z)V" :ret :void :args
  ((has-capture :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onCreatePanelView" "(I)Landroid/view/View;" :ret :jobject :args
  ((feature-id :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onCreatePanelMenu" "(ILandroid/view/Menu;)Z" :ret :jboolean :args
  ((feature-id :jint) (menu :jobject))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-eq feature-id (dex-sget "Landroid/view/Window;" "FEATURE_OPTIONS_PANEL" "I"))
          (dex-if-nez
            (dex-invoke-virtual this "Landroid/app/Activity;" "onCreateOptionsMenu" "(Landroid/view/Menu;)Z"
              menu)))))))
(defjava "Landroid/app/Activity;" "onPreparePanel" "(ILandroid/view/View;Landroid/view/Menu;)Z" :ret :jboolean
  :args ((feature-id :jint) (view :jobject) (menu :jobject))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-eq feature-id (dex-sget "Landroid/view/Window;" "FEATURE_OPTIONS_PANEL" "I"))
          (dex-if-nez
            (dex-invoke-virtual this "Landroid/app/Activity;" "onPrepareOptionsMenu" "(Landroid/view/Menu;)Z"
              menu)))))))
(defjava "Landroid/app/Activity;" "onMenuOpened" "(ILandroid/view/Menu;)Z" :ret :jboolean :args
  ((feature-id :jint) (menu :jobject))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/app/Activity;" "onMenuItemSelected" "(ILandroid/view/MenuItem;)Z" :ret :jboolean :args
  ((feature-id :jint) (item :jobject))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-eq feature-id (dex-sget "Landroid/view/Window;" "FEATURE_OPTIONS_PANEL" "I"))
          (dex-if-nez
            (dex-invoke-virtual this "Landroid/app/Activity;" "onOptionsItemSelected"
              "(Landroid/view/MenuItem;)Z"
              item)))))))
(defjava "Landroid/app/Activity;" "onPanelClosed" "(ILandroid/view/Menu;)V" :ret :void :args
  ((feature-id :jint) (menu :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onCreateOptionsMenu" "(Landroid/view/Menu;)Z" :ret :jboolean :args
  ((menu :jobject))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/app/Activity;" "onPrepareOptionsMenu" "(Landroid/view/Menu;)Z" :ret :jboolean :args
  ((menu :jobject))
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/app/Activity;" "onOptionsItemSelected" "(Landroid/view/MenuItem;)Z" :ret :jboolean :args
  ((item :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "invalidateOptionsMenu" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "openOptionsMenu" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "closeOptionsMenu" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onWindowAttributesChanged" "(Landroid/view/WindowManager$LayoutParams;)V"
  :ret :void
  :args ((params :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onContentChanged" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onWindowFocusChanged" "(Z)V" :ret :void :args
  ((has-focus :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onAttachedToWindow" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onDetachedFromWindow" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onWindowStartingActionMode"
  "(Landroid/view/ActionMode$Callback;)Landroid/view/ActionMode;"
  :ret :jobject
  :args ((callback :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onWindowStartingActionMode"
  "(Landroid/view/ActionMode$Callback;I)Landroid/view/ActionMode;"
  :ret :jobject
  :args ((callback :jobject) (type :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onActionModeStarted" "(Landroid/view/ActionMode;)V" :ret :void :args
  ((mode :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onActionModeFinished" "(Landroid/view/ActionMode;)V" :ret :void :args
  ((mode :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "startActionMode"
  "(Landroid/view/ActionMode$Callback;)Landroid/view/ActionMode;"
  :ret :jobject
  :args ((callback :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "startActionMode"
  "(Landroid/view/ActionMode$Callback;I)Landroid/view/ActionMode;"
  :ret :jobject
  :args ((callback :jobject) (type :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onCreateContextMenu"
  "(Landroid/view/ContextMenu;Landroid/view/View;Landroid/view/ContextMenu$ContextMenuInfo;)V"
  :ret :void
  :args ((menu :jobject) (v :jobject) (menu-info :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "registerForContextMenu" "(Landroid/view/View;)V" :ret :void :args
  ((view :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "unregisterForContextMenu" "(Landroid/view/View;)V" :ret :void :args
  ((view :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Activity;" "onCreateView"
  "(Ljava/lang/String;Landroid/content/Context;Landroid/util/AttributeSet;)Landroid/view/View;"
  :ret :jobject
  :args ((name :jstring) (context :jobject) (attrs :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onCreateView"
  "(Landroid/view/View;Ljava/lang/String;Landroid/content/Context;Landroid/util/AttributeSet;)Landroid/view/View;"
  :ret :jobject
  :args ((parent :jobject) (name :jstring) (context :jobject) (attrs :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Activity;" "onApplyThemeResource" "(Landroid/content/res/Resources$Theme;IZ)V" :ret
  :void :args
  ((theme :jobject) (resid :jint) (first :jboolean))
  :access (:protected)
  (block method
    (dex-invoke-super this "Landroid/view/ContextThemeWrapper;" "onApplyThemeResource"
      "(Landroid/content/res/Resources$Theme;IZ)V"
      theme
      resid
      first)))
(defjava "Landroid/app/Activity;" "isResumed" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/Activity;" "resumed" "Z"))))
(defjava "Landroid/app/Activity;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/app/Activity;" "FOCUSED_STATE_SET" "[I"
      (let ((%array-1 (dex-new-array "[I" 1))) (dex-aput %array-1 0 16842908) %array-1))))
(defjava "Landroid/app/Activity;" "lambda$performCreate$0"
  "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((icicle :jobject) (c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPreCreated"
      "(Landroid/app/Activity;Landroid/os/Bundle;)V"
      this
      icicle)))
(defjava "Landroid/app/Activity;" "lambda$performCreate$1"
  "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((icicle :jobject) (c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostCreated"
      "(Landroid/app/Activity;Landroid/os/Bundle;)V"
      this
      icicle)))
(defjava "Landroid/app/Activity;" "lambda$performStart$2"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPreStarted"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$performStart$3"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostStarted"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$performResume$4"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPreResumed"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$performResume$5"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostResumed"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$performPause$6"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPrePaused"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$performPause$7"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostPaused"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$performSaveInstanceState$8"
  "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((out-state :jobject) (c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;"
      "onActivityPreSaveInstanceState"
      "(Landroid/app/Activity;Landroid/os/Bundle;)V"
      this
      out-state)))
(defjava "Landroid/app/Activity;" "lambda$performSaveInstanceState$9"
  "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((out-state :jobject) (c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;"
      "onActivityPostSaveInstanceState"
      "(Landroid/app/Activity;Landroid/os/Bundle;)V"
      this
      out-state)))
(defjava "Landroid/app/Activity;" "lambda$performStop$10"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPreStopped"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$performStop$11"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostStopped"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$performDestroy$12"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPreDestroyed"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$performDestroy$13"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostDestroyed"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$onCreate$14"
  "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((saved-instance-state :jobject) (c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityCreated"
      "(Landroid/app/Activity;Landroid/os/Bundle;)V"
      this
      saved-instance-state)))
(defjava "Landroid/app/Activity;" "lambda$onStart$15" "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityStarted"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$onResume$16"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityResumed"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$onSaveInstanceState$17"
  "(Landroid/os/Bundle;Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((out-state :jobject) (c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;"
      "onActivitySaveInstanceState"
      "(Landroid/app/Activity;Landroid/os/Bundle;)V"
      this
      out-state)))
(defjava "Landroid/app/Activity;" "lambda$onPause$18" "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPaused"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$onStop$19" "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityStopped"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$onDestroy$20"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((c :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-interface c "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityDestroyed"
      "(Landroid/app/Activity;)V"
      this)))
(defjava "Landroid/app/Activity;" "lambda$requestPermissions$21" "(I[Ljava/lang/String;[I)V" :ret :void :args
  ((request-code :jint) (permissions :jarray) (results :jarray))
  :access (:private :synthetic)
  (block method
    (dex-invoke-virtual this "Landroid/app/Activity;" "onRequestPermissionsResult" "(I[Ljava/lang/String;[I)V"
      request-code
      permissions
      results)))
(defjava-class "Landroid/app/Activity$Each;" :super "Ljava/lang/Object;" :access
  (:private :static :abstract :interface)
  :source "android/app/Activity.java"
  :outer "Landroid/app/Activity;")
(defjava "Landroid/app/Activity$Each;" "run" "(Landroid/app/Application$ActivityLifecycleCallbacks;)V" :ret
  :void :args
  ((c :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/app/ActivityManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/ActivityManager.java")
(defjava-field "Landroid/app/ActivityManager;" "RECENT_WITH_EXCLUDED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava "Landroid/app/ActivityManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/ActivityManager;" "getRunningAppProcesses" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((i (let ((%new-2 (dex-new-instance "Landroid/app/ActivityManager$RunningAppProcessInfo;"))) (dex-invoke-direct %new-2 "Landroid/app/ActivityManager$RunningAppProcessInfo;" "<init>" "(Ljava/lang/String;I[Ljava/lang/String;)V" (dex-invoke-static "Lsnx/android/Main;" "processName" "()Ljava/lang/String;") (dex-invoke-static "Landroid/os/Process;" "myPid" "()I") (let ((%array-1 (dex-new-array "[Ljava/lang/String;" 1))) (dex-aput-object %array-1 0 (dex-invoke-static "Lsnx/android/Main;" "processName" "()Ljava/lang/String;")) %array-1)) %new-2)))
      (dex-iput i "Landroid/app/ActivityManager$RunningAppProcessInfo;" "uid" "I"
        (dex-invoke-static "Landroid/os/Process;" "myUid" "()I"))
      (return-from method
        (dex-invoke-static "Ljava/util/Collections;" "singletonList" "(Ljava/lang/Object;)Ljava/util/List;" i)))))
(defjava "Landroid/app/ActivityManager;" "getMyMemoryState"
  "(Landroid/app/ActivityManager$RunningAppProcessInfo;)V"
  :ret :void
  :args ((out-state :jobject))
  :access (:public :static)
  (block method
    (dex-iput-object out-state "Landroid/app/ActivityManager$RunningAppProcessInfo;" "processName"
      "Ljava/lang/String;"
      (dex-invoke-static "Lsnx/android/Main;" "processName" "()Ljava/lang/String;"))
    (dex-iput out-state "Landroid/app/ActivityManager$RunningAppProcessInfo;" "pid" "I"
      (dex-invoke-static "Landroid/os/Process;" "myPid" "()I"))
    (dex-iput out-state "Landroid/app/ActivityManager$RunningAppProcessInfo;" "importance" "I"
      (dex-sget "Landroid/app/ActivityManager$RunningAppProcessInfo;" "IMPORTANCE_FOREGROUND" "I"))))
(defjava "Landroid/app/ActivityManager;" "getMemoryInfo" "(Landroid/app/ActivityManager$MemoryInfo;)V" :ret
  :void :args
  ((out-info :jobject))
  :access (:public)
  (block method
    (let
      ((r (dex-invoke-static "Ljava/lang/Runtime;" "getRuntime" "()Ljava/lang/Runtime;")))
      (dex-iput-wide out-info "Landroid/app/ActivityManager$MemoryInfo;" "totalMem" "J" (dex-shl-long 8 30))
      (dex-iput-wide out-info "Landroid/app/ActivityManager$MemoryInfo;" "advertisedMem" "J"
        (dex-iget-wide out-info "Landroid/app/ActivityManager$MemoryInfo;" "totalMem" "J"))
      (dex-iput-wide out-info "Landroid/app/ActivityManager$MemoryInfo;" "availMem" "J" (dex-shl-long 4 30))
      (dex-iput-wide out-info "Landroid/app/ActivityManager$MemoryInfo;" "threshold" "J"
        (dex-shl-long 256 20))
      (dex-iput-boolean out-info "Landroid/app/ActivityManager$MemoryInfo;" "lowMemory" "Z" 0))))
(defjava "Landroid/app/ActivityManager;" "getMemoryClass" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-long-to-int
        (dex-invoke-static "Ljava/lang/Math;" "min" "(JJ)J"
          (dex-int-to-long 512)
          (dex-shr-long
            (dex-invoke-virtual
              (dex-invoke-static "Ljava/lang/Runtime;" "getRuntime" "()Ljava/lang/Runtime;")
              "Ljava/lang/Runtime;"
              "maxMemory"
              "()J")
            20))))))
(defjava "Landroid/app/ActivityManager;" "getLargeMemoryClass" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Landroid/app/ActivityManager;" "getMemoryClass" "()I"))))
(defjava "Landroid/app/ActivityManager;" "isLowRamDevice" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/ActivityManager;" "isRunningInUserTestHarness" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/app/ActivityManager;" "isUserAMonkey" "()Z" :ret :jboolean :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/app/ActivityManager;" "isBackgroundRestricted" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/ActivityManager;" "clearApplicationUserData" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/ActivityManager;" "getHistoricalProcessExitReasons"
  "(Ljava/lang/String;II)Ljava/util/List;"
  :ret :jobject
  :args ((package-name :jstring) (pid :jint) (max-num :jint))
  :access (:public)
  (block method
    (return-from method (dex-invoke-static "Ljava/util/Collections;" "emptyList" "()Ljava/util/List;"))))
(defjava "Landroid/app/ActivityManager;" "getAppTasks" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-static "Ljava/util/Collections;" "emptyList" "()Ljava/util/List;"))))
(defjava "Landroid/app/ActivityManager;" "getProcessesInErrorState" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/ActivityManager;" "getRunningTasks" "(I)Ljava/util/List;" :ret :jobject :args
  ((max-num :jint))
  :access (:public)
  (block method
    (let
      ((c (dex-invoke-static "Lsnx/android/app/App;" "application" "()Landroid/app/Application;")))
      (let
        ((launch (if (dex-if-nez c) (dex-invoke-virtual (dex-invoke-virtual c "Landroid/content/Context;" "getPackageManager" "()Landroid/content/pm/PackageManager;") "Landroid/content/pm/PackageManager;" "getLaunchIntentForPackage" "(Ljava/lang/String;)Landroid/content/Intent;" (dex-invoke-virtual c "Landroid/content/Context;" "getPackageName" "()Ljava/lang/String;")) 0)))
        (when
          (or (dex-if-lez max-num) (dex-if-eqz launch))
          (return-from method (dex-invoke-static "Ljava/util/Collections;" "emptyList" "()Ljava/util/List;")))
        (let
          ((t% (let ((%new-1 (dex-new-instance "Landroid/app/ActivityManager$RunningTaskInfo;"))) (dex-invoke-direct %new-1 "Landroid/app/ActivityManager$RunningTaskInfo;" "<init>" "()V") %new-1)))
          (dex-iput t% "Landroid/app/ActivityManager$RunningTaskInfo;" "id" "I"
            (let
              ((%value-2 1))
              (dex-iput t% "Landroid/app/ActivityManager$RunningTaskInfo;" "taskId" "I" %value-2)
              %value-2))
          (dex-iput-object t% "Landroid/app/ActivityManager$RunningTaskInfo;" "baseIntent"
            "Landroid/content/Intent;"
            launch)
          (dex-iput-object t% "Landroid/app/ActivityManager$RunningTaskInfo;" "baseActivity"
            "Landroid/content/ComponentName;"
            (let
              ((%value-3 (dex-invoke-virtual launch "Landroid/content/Intent;" "getComponent" "()Landroid/content/ComponentName;")))
              (dex-iput-object t% "Landroid/app/ActivityManager$RunningTaskInfo;" "topActivity"
                "Landroid/content/ComponentName;"
                %value-3)
              %value-3))
          (return-from method
            (dex-invoke-static "Ljava/util/Collections;" "singletonList" "(Ljava/lang/Object;)Ljava/util/List;"
              t%)))))))
(defjava "Landroid/app/ActivityManager;" "isActivityStartAllowedOnDisplay"
  "(Landroid/content/Context;ILandroid/content/Intent;)Z"
  :ret :jboolean
  :args ((context :jobject) (display-id :jint) (intent :jobject))
  :access (:public)
  (block method
    (return-from method
      (b2i (dex-if-eq display-id (dex-sget "Landroid/view/Display;" "DEFAULT_DISPLAY" "I"))))))
(defjava "Landroid/app/ActivityManager;" "moveTaskToFront" "(II)V" :ret :void :args
  ((task-id :jint) (flags :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/ActivityManager;" "moveTaskToFront" "(IILandroid/os/Bundle;)V" :ret :void :args
  ((task-id :jint) (flags :jint) (options :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/ActivityManager;" "setProcessStateSummary" "([B)V" :ret :void :args
  ((state :jarray))
  :access (:public)
  (block method
    (when
      (and (dex-if-nez state) (dex-if-gt (dex-array-length state) 128))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "State size is too large"))
          %new-1)))))
(defjava "Landroid/app/ActivityManager;" "getLauncherLargeIconDensity" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget
        (dex-invoke-static "Lsnx/android/Device;" "metrics" "()Landroid/util/DisplayMetrics;")
        "Landroid/util/DisplayMetrics;"
        "densityDpi"
        "I"))))
(defjava "Landroid/app/ActivityManager;" "getLauncherLargeIconSize" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 48)))
(defjava-class "Landroid/app/ActivityManager$RunningAppProcessInfo;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/ActivityManager.java"
  :outer "Landroid/app/ActivityManager;")
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "IMPORTANCE_FOREGROUND" "I" :type :jint
  :access (:public :static :final)
  :value 100)
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "IMPORTANCE_VISIBLE" "I" :type :jint
  :access (:public :static :final)
  :value 200)
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "IMPORTANCE_SERVICE" "I" :type :jint
  :access (:public :static :final)
  :value 300)
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "IMPORTANCE_CACHED" "I" :type :jint
  :access (:public :static :final)
  :value 400)
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "IMPORTANCE_GONE" "I" :type :jint :access
  (:public :static :final)
  :value 1000)
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "processName" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "pid" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "uid" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "importance" "I" :type :jint :access
  (:public))
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "lastTrimLevel" "I" :type :jint :access
  (:public))
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "importanceReasonCode" "I" :type :jint
  :access (:public))
(defjava-field "Landroid/app/ActivityManager$RunningAppProcessInfo;" "pkgList" "[Ljava/lang/String;" :type
  :jarray :access
  (:public))
(defjava "Landroid/app/ActivityManager$RunningAppProcessInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/app/ActivityManager$RunningAppProcessInfo;" "importance" "I"
      (dex-sget "Landroid/app/ActivityManager$RunningAppProcessInfo;" "IMPORTANCE_FOREGROUND" "I"))))
(defjava "Landroid/app/ActivityManager$RunningAppProcessInfo;" "<init>"
  "(Ljava/lang/String;I[Ljava/lang/String;)V"
  :ret :void
  :args ((process-name :jstring) (pid :jint) (pkg-list :jarray))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/app/ActivityManager$RunningAppProcessInfo;" "importance" "I"
      (dex-sget "Landroid/app/ActivityManager$RunningAppProcessInfo;" "IMPORTANCE_FOREGROUND" "I"))
    (dex-iput-object this "Landroid/app/ActivityManager$RunningAppProcessInfo;" "processName"
      "Ljava/lang/String;"
      process-name)
    (dex-iput this "Landroid/app/ActivityManager$RunningAppProcessInfo;" "pid" "I" pid)
    (dex-iput-object this "Landroid/app/ActivityManager$RunningAppProcessInfo;" "pkgList" "[Ljava/lang/String;"
      pkg-list)))
(defjava-class "Landroid/app/ActivityManager$MemoryInfo;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/ActivityManager.java"
  :outer "Landroid/app/ActivityManager;")
(defjava-field "Landroid/app/ActivityManager$MemoryInfo;" "advertisedMem" "J" :type :jlong :access (:public))
(defjava-field "Landroid/app/ActivityManager$MemoryInfo;" "availMem" "J" :type :jlong :access (:public))
(defjava-field "Landroid/app/ActivityManager$MemoryInfo;" "totalMem" "J" :type :jlong :access (:public))
(defjava-field "Landroid/app/ActivityManager$MemoryInfo;" "threshold" "J" :type :jlong :access (:public))
(defjava-field "Landroid/app/ActivityManager$MemoryInfo;" "lowMemory" "Z" :type :jboolean :access (:public))
(defjava "Landroid/app/ActivityManager$MemoryInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/app/ActivityManager$ProcessErrorStateInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static)
  :source "android/app/ActivityManager.java"
  :outer "Landroid/app/ActivityManager;")
(defjava-field "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "NO_ERROR" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "CRASHED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "NOT_RESPONDING" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "condition" "I" :type :jint :access
  (:public))
(defjava-field "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "pid" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "uid" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "processName" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "tag" "Ljava/lang/String;" :type :jstring
  :access (:public))
(defjava-field "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "shortMsg" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "longMsg" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "stackTrace" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/ActivityManager$ProcessErrorStateInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret
  :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/ActivityManager$RunningTaskInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static)
  :source "android/app/ActivityManager.java"
  :outer "Landroid/app/ActivityManager;")
(defjava-field "Landroid/app/ActivityManager$RunningTaskInfo;" "id" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/ActivityManager$RunningTaskInfo;" "taskId" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/ActivityManager$RunningTaskInfo;" "numActivities" "I" :type :jint :access
  (:public))
(defjava-field "Landroid/app/ActivityManager$RunningTaskInfo;" "numRunning" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/ActivityManager$RunningTaskInfo;" "baseActivity" "Landroid/content/ComponentName;"
  :type :jobject
  :access (:public))
(defjava-field "Landroid/app/ActivityManager$RunningTaskInfo;" "topActivity" "Landroid/content/ComponentName;"
  :type :jobject
  :access (:public))
(defjava-field "Landroid/app/ActivityManager$RunningTaskInfo;" "baseIntent" "Landroid/content/Intent;" :type
  :jobject :access
  (:public))
(defjava-field "Landroid/app/ActivityManager$RunningTaskInfo;" "isRunning" "Z" :type :jboolean :access
  (:public))
(defjava "Landroid/app/ActivityManager$RunningTaskInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/app/ActivityManager$RunningTaskInfo;" "numActivities" "I" 1)
    (dex-iput this "Landroid/app/ActivityManager$RunningTaskInfo;" "numRunning" "I" 1)
    (dex-iput-boolean this "Landroid/app/ActivityManager$RunningTaskInfo;" "isRunning" "Z" 1)))
(defjava "Landroid/app/ActivityManager$RunningTaskInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/ActivityManager$RunningTaskInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void
  :args ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/ActivityManager$TaskDescription;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/ActivityManager.java"
  :outer "Landroid/app/ActivityManager;")
(defjava "Landroid/app/ActivityManager$TaskDescription;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/ActivityManager$TaskDescription;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((label :jstring))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/app/ActivityManager$TaskDescription$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/ActivityManager.java"
  :outer "Landroid/app/ActivityManager$TaskDescription;")
(defjava "Landroid/app/ActivityManager$TaskDescription$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/ActivityManager$TaskDescription$Builder;" "setLabel"
  "(Ljava/lang/String;)Landroid/app/ActivityManager$TaskDescription$Builder;"
  :ret :jobject
  :args ((label :jstring))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/ActivityManager$TaskDescription$Builder;" "setPrimaryColor"
  "(I)Landroid/app/ActivityManager$TaskDescription$Builder;"
  :ret :jobject
  :args ((color :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/ActivityManager$TaskDescription$Builder;" "build"
  "()Landroid/app/ActivityManager$TaskDescription;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/ActivityManager$TaskDescription;")))
        (dex-invoke-direct %new-1 "Landroid/app/ActivityManager$TaskDescription;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/app/ActivityOptions;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/ActivityOptions.java")
(defjava-field "Landroid/app/ActivityOptions;" "MODE_BACKGROUND_ACTIVITY_START_SYSTEM_DEFINED" "I" :type :jint
  :access (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/ActivityOptions;" "MODE_BACKGROUND_ACTIVITY_START_ALLOWED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/ActivityOptions;" "MODE_BACKGROUND_ACTIVITY_START_DENIED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/ActivityOptions;" "MODE_BACKGROUND_ACTIVITY_START_ALLOW_ALWAYS" "I" :type :jint
  :access (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/ActivityOptions;" "KEY_LAUNCH_BOUNDS" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string "android:activity.launchBounds"))
(defjava-field "Landroid/app/ActivityOptions;" "KEY_LAUNCH_DISPLAY_ID" "Ljava/lang/String;" :type :jstring
  :access (:private :static :final)
  :value (dex-const-string "android.activity.launchDisplayId"))
(defjava-field "Landroid/app/ActivityOptions;" "KEY_PENDING_INTENT_BACKGROUND_ACTIVITY_START_MODE"
  "Ljava/lang/String;"
  :type :jstring
  :access (:private :static :final)
  :value (dex-const-string "android.pendingIntent.backgroundActivityAllowed"))
(defjava-field "Landroid/app/ActivityOptions;" "launchBounds" "Landroid/graphics/Rect;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/ActivityOptions;" "launchDisplayId" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/ActivityOptions;" "backgroundStartMode" "I" :type :jint :access (:private))
(defjava "Landroid/app/ActivityOptions;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/app/ActivityOptions;" "launchDisplayId" "I" -1)
    (dex-iput this "Landroid/app/ActivityOptions;" "backgroundStartMode" "I"
      (dex-sget "Landroid/app/ActivityOptions;" "MODE_BACKGROUND_ACTIVITY_START_SYSTEM_DEFINED" "I"))))
(defjava "Landroid/app/ActivityOptions;" "makeBasic" "()Landroid/app/ActivityOptions;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/ActivityOptions;")))
        (dex-invoke-direct %new-1 "Landroid/app/ActivityOptions;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/ActivityOptions;" "makeCustomAnimation"
  "(Landroid/content/Context;II)Landroid/app/ActivityOptions;"
  :ret :jobject
  :args ((context :jobject) (enter-res-id :jint) (exit-res-id :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/ActivityOptions;")))
        (dex-invoke-direct %new-1 "Landroid/app/ActivityOptions;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/ActivityOptions;" "makeScaleUpAnimation"
  "(Landroid/view/View;IIII)Landroid/app/ActivityOptions;"
  :ret :jobject
  :args ((source :jobject) (start-x :jint) (start-y :jint) (width :jint) (height :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/ActivityOptions;")))
        (dex-invoke-direct %new-1 "Landroid/app/ActivityOptions;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/ActivityOptions;" "makeClipRevealAnimation"
  "(Landroid/view/View;IIII)Landroid/app/ActivityOptions;"
  :ret :jobject
  :args ((source :jobject) (start-x :jint) (start-y :jint) (width :jint) (height :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/ActivityOptions;")))
        (dex-invoke-direct %new-1 "Landroid/app/ActivityOptions;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/ActivityOptions;" "makeThumbnailScaleUpAnimation"
  "(Landroid/view/View;Landroid/graphics/Bitmap;II)Landroid/app/ActivityOptions;"
  :ret :jobject
  :args ((source :jobject) (thumbnail :jobject) (start-x :jint) (start-y :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/ActivityOptions;")))
        (dex-invoke-direct %new-1 "Landroid/app/ActivityOptions;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/ActivityOptions;" "makeSceneTransitionAnimation"
  "(Landroid/app/Activity;Landroid/view/View;Ljava/lang/String;)Landroid/app/ActivityOptions;"
  :ret :jobject
  :args ((activity :jobject) (shared-element :jobject) (shared-element-name :jstring))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/ActivityOptions;")))
        (dex-invoke-direct %new-1 "Landroid/app/ActivityOptions;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/ActivityOptions;" "makeSceneTransitionAnimation"
  "(Landroid/app/Activity;[Landroid/util/Pair;)Landroid/app/ActivityOptions;"
  :ret :jobject
  :args ((activity :jobject) (shared-elements :jarray))
  :access (:public :static :varargs)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/ActivityOptions;")))
        (dex-invoke-direct %new-1 "Landroid/app/ActivityOptions;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/ActivityOptions;" "makeTaskLaunchBehind" "()Landroid/app/ActivityOptions;" :ret :jobject
  :args ()
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/ActivityOptions;")))
        (dex-invoke-direct %new-1 "Landroid/app/ActivityOptions;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/ActivityOptions;" "getLaunchBounds" "()Landroid/graphics/Rect;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/ActivityOptions;" "launchBounds" "Landroid/graphics/Rect;"))))
(defjava "Landroid/app/ActivityOptions;" "setLaunchBounds"
  "(Landroid/graphics/Rect;)Landroid/app/ActivityOptions;"
  :ret :jobject
  :args ((screen-space-pixel-rect :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/ActivityOptions;" "launchBounds" "Landroid/graphics/Rect;"
      (if
        (dex-if-nez screen-space-pixel-rect)
        (let
          ((%new-1 (dex-new-instance "Landroid/graphics/Rect;")))
          (dex-invoke-direct %new-1 "Landroid/graphics/Rect;" "<init>" "(Landroid/graphics/Rect;)V"
            screen-space-pixel-rect)
          %new-1)
        0))
    (return-from method this)))
(defjava "Landroid/app/ActivityOptions;" "getLaunchDisplayId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/ActivityOptions;" "launchDisplayId" "I"))))
(defjava "Landroid/app/ActivityOptions;" "setLaunchDisplayId" "(I)Landroid/app/ActivityOptions;" :ret :jobject
  :args ((launch-display-id :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/app/ActivityOptions;" "launchDisplayId" "I" launch-display-id)
    (return-from method this)))
(defjava "Landroid/app/ActivityOptions;" "setPendingIntentBackgroundActivityStartMode"
  "(I)Landroid/app/ActivityOptions;"
  :ret :jobject
  :args ((state :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/app/ActivityOptions;" "backgroundStartMode" "I" state)
    (return-from method this)))
(defjava "Landroid/app/ActivityOptions;" "getPendingIntentBackgroundActivityStartMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/app/ActivityOptions;" "backgroundStartMode" "I"))))
(defjava "Landroid/app/ActivityOptions;" "requestUsageTimeReport" "(Landroid/app/PendingIntent;)V" :ret :void
  :args ((receiver :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/ActivityOptions;" "update" "(Landroid/app/ActivityOptions;)V" :ret :void :args
  ((other-options :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object other-options "Landroid/app/ActivityOptions;" "launchBounds" "Landroid/graphics/Rect;"))
      (dex-iput-object this "Landroid/app/ActivityOptions;" "launchBounds" "Landroid/graphics/Rect;"
        (dex-iget-object other-options "Landroid/app/ActivityOptions;" "launchBounds" "Landroid/graphics/Rect;")))
    (when
      (dex-if-ne (dex-iget other-options "Landroid/app/ActivityOptions;" "launchDisplayId" "I") -1)
      (dex-iput this "Landroid/app/ActivityOptions;" "launchDisplayId" "I"
        (dex-iget other-options "Landroid/app/ActivityOptions;" "launchDisplayId" "I")))
    (when
      (dex-if-ne
        (dex-iget other-options "Landroid/app/ActivityOptions;" "backgroundStartMode" "I")
        (dex-sget "Landroid/app/ActivityOptions;" "MODE_BACKGROUND_ACTIVITY_START_SYSTEM_DEFINED" "I"))
      (dex-iput this "Landroid/app/ActivityOptions;" "backgroundStartMode" "I"
        (dex-iget other-options "Landroid/app/ActivityOptions;" "backgroundStartMode" "I")))))
(defjava "Landroid/app/ActivityOptions;" "toBundle" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Landroid/os/Bundle;"))) (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V") %new-1)))
      (when
        (dex-if-nez
          (dex-iget-object this "Landroid/app/ActivityOptions;" "launchBounds" "Landroid/graphics/Rect;"))
        (dex-invoke-virtual b "Landroid/os/Bundle;" "putParcelable"
          "(Ljava/lang/String;Landroid/os/Parcelable;)V"
          (dex-sget-object "Landroid/app/ActivityOptions;" "KEY_LAUNCH_BOUNDS" "Ljava/lang/String;")
          (dex-iget-object this "Landroid/app/ActivityOptions;" "launchBounds" "Landroid/graphics/Rect;")))
      (when
        (dex-if-ne (dex-iget this "Landroid/app/ActivityOptions;" "launchDisplayId" "I") -1)
        (dex-invoke-virtual b "Landroid/os/Bundle;" "putInt" "(Ljava/lang/String;I)V"
          (dex-sget-object "Landroid/app/ActivityOptions;" "KEY_LAUNCH_DISPLAY_ID" "Ljava/lang/String;")
          (dex-iget this "Landroid/app/ActivityOptions;" "launchDisplayId" "I")))
      (when
        (dex-if-ne
          (dex-iget this "Landroid/app/ActivityOptions;" "backgroundStartMode" "I")
          (dex-sget "Landroid/app/ActivityOptions;" "MODE_BACKGROUND_ACTIVITY_START_SYSTEM_DEFINED" "I"))
        (dex-invoke-virtual b "Landroid/os/Bundle;" "putInt" "(Ljava/lang/String;I)V"
          (dex-sget-object "Landroid/app/ActivityOptions;" "KEY_PENDING_INTENT_BACKGROUND_ACTIVITY_START_MODE"
            "Ljava/lang/String;")
          (dex-iget this "Landroid/app/ActivityOptions;" "backgroundStartMode" "I")))
      (return-from method b))))
(defjava "Landroid/app/ActivityOptions;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "ActivityOptions("))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual this "Landroid/app/ActivityOptions;" "hashCode" "()I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "), launchBounds="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/app/ActivityOptions;" "launchBounds" "Landroid/graphics/Rect;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ", launchDisplayId="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/app/ActivityOptions;" "launchDisplayId" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/app/AlarmManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/AlarmManager.java")
(defjava-field "Landroid/app/AlarmManager;" "RTC_WAKEUP" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/AlarmManager;" "RTC" "I" :type :jint :access (:public :static :final) :value 1)
(defjava-field "Landroid/app/AlarmManager;" "ELAPSED_REALTIME_WAKEUP" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/AlarmManager;" "ELAPSED_REALTIME" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/AlarmManager;" "INTERVAL_FIFTEEN_MINUTES" "J" :type :jlong :access
  (:public :static :final)
  :value 900000)
(defjava-field "Landroid/app/AlarmManager;" "INTERVAL_HALF_HOUR" "J" :type :jlong :access
  (:public :static :final)
  :value 1800000)
(defjava-field "Landroid/app/AlarmManager;" "INTERVAL_HOUR" "J" :type :jlong :access
  (:public :static :final)
  :value 3600000)
(defjava-field "Landroid/app/AlarmManager;" "INTERVAL_DAY" "J" :type :jlong :access
  (:public :static :final)
  :value 86400000)
(defjava-field "Landroid/app/AlarmManager;" "alarms" "Ljava/util/HashMap;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/AlarmManager;" "nextClock" "Landroid/app/AlarmManager$AlarmClockInfo;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/app/AlarmManager;" "nextClockOperation" "Landroid/app/PendingIntent;" :type :jobject
  :access (:private))
(defjava-field "Landroid/app/AlarmManager;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/AlarmManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/AlarmManager;" "alarms" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/AlarmManager;" "handler" "Landroid/os/Handler;"
      (let
        ((%new-2 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-2 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
          (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
        %new-2))))
(defjava "Landroid/app/AlarmManager;" "delay" "(IJ)J" :ret :jlong :args
  ((type :jint) (trigger-at-millis :jlong))
  :access (:private)
  (block method
    (let
      ((now (if (or (dex-if-eq type (dex-sget "Landroid/app/AlarmManager;" "RTC" "I")) (dex-if-eq type (dex-sget "Landroid/app/AlarmManager;" "RTC_WAKEUP" "I"))) (dex-invoke-static "Ljava/lang/System;" "currentTimeMillis" "()J") (dex-invoke-static "Landroid/os/SystemClock;" "elapsedRealtime" "()J"))))
      (return-from method
        (dex-invoke-static "Ljava/lang/Math;" "max" "(JJ)J"
          (dex-int-to-long 0)
          (dex-sub-long trigger-at-millis now))))))
(defjava "Landroid/app/AlarmManager;" "set" "(IJLandroid/app/PendingIntent;)V" :ret :void :args
  ((type :jint) (trigger-at-millis :jlong) (operation :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/AlarmManager;" "cancel" "(Landroid/app/PendingIntent;)V" operation)
    (let
      ((r (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V" (:invoke-direct "Landroid/app/AlarmManager;" "lambda$set$0" "(Landroid/app/PendingIntent;)V") this operation)))
      (let
        ((%monitor-1 (dex-iget-object this "Landroid/app/AlarmManager;" "alarms" "Ljava/util/HashMap;")))
        (dex-monitor-enter %monitor-1)
        (unwind-protect
          (dex-check-cast "Ljava/lang/Runnable;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/AlarmManager;" "alarms" "Ljava/util/HashMap;")
              "Ljava/util/HashMap;"
              "put"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
              operation
              r))
          (dex-monitor-exit %monitor-1)))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/AlarmManager;" "handler" "Landroid/os/Handler;")
        "Landroid/os/Handler;"
        "postDelayed"
        "(Ljava/lang/Runnable;J)Z"
        r
        (dex-invoke-direct this "Landroid/app/AlarmManager;" "delay" "(IJ)J" type trigger-at-millis)))))
(defjava "Landroid/app/AlarmManager;" "setExact" "(IJLandroid/app/PendingIntent;)V" :ret :void :args
  ((type :jint) (trigger-at-millis :jlong) (operation :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/AlarmManager;" "set" "(IJLandroid/app/PendingIntent;)V" type
      trigger-at-millis
      operation)))
(defjava "Landroid/app/AlarmManager;" "setExactAndAllowWhileIdle" "(IJLandroid/app/PendingIntent;)V" :ret :void
  :args ((type :jint) (trigger-at-millis :jlong) (operation :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/AlarmManager;" "set" "(IJLandroid/app/PendingIntent;)V" type
      trigger-at-millis
      operation)))
(defjava "Landroid/app/AlarmManager;" "setAndAllowWhileIdle" "(IJLandroid/app/PendingIntent;)V" :ret :void
  :args ((type :jint) (trigger-at-millis :jlong) (operation :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/AlarmManager;" "set" "(IJLandroid/app/PendingIntent;)V" type
      trigger-at-millis
      operation)))
(defjava "Landroid/app/AlarmManager;" "setWindow" "(IJJLandroid/app/PendingIntent;)V" :ret :void :args
  ((type :jint) (window-start-millis :jlong) (window-length-millis :jlong) (operation :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/AlarmManager;" "set" "(IJLandroid/app/PendingIntent;)V" type
      window-start-millis
      operation)))
(defjava "Landroid/app/AlarmManager;" "setRepeating" "(IJJLandroid/app/PendingIntent;)V" :ret :void :args
  ((type :jint) (trigger-at-millis :jlong) (interval-millis :jlong) (operation :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/AlarmManager;" "set" "(IJLandroid/app/PendingIntent;)V" type
      trigger-at-millis
      operation)))
(defjava "Landroid/app/AlarmManager;" "setInexactRepeating" "(IJJLandroid/app/PendingIntent;)V" :ret :void
  :args ((type :jint) (trigger-at-millis :jlong) (interval-millis :jlong) (operation :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/AlarmManager;" "set" "(IJLandroid/app/PendingIntent;)V" type
      trigger-at-millis
      operation)))
(defjava "Landroid/app/AlarmManager;" "cancel" "(Landroid/app/PendingIntent;)V" :ret :void :args
  ((operation :jobject))
  :access (:public)
  (block method
    (let
      ((r 0))
      (let
        ((%monitor-1 (dex-iget-object this "Landroid/app/AlarmManager;" "alarms" "Ljava/util/HashMap;")))
        (dex-monitor-enter %monitor-1)
        (unwind-protect
          (setq r
            (dex-check-cast "Ljava/lang/Runnable;"
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/app/AlarmManager;" "alarms" "Ljava/util/HashMap;")
                "Ljava/util/HashMap;"
                "remove"
                "(Ljava/lang/Object;)Ljava/lang/Object;"
                operation)))
          (dex-monitor-exit %monitor-1)))
      (when
        (dex-if-nez r)
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/AlarmManager;" "handler" "Landroid/os/Handler;")
          "Landroid/os/Handler;"
          "removeCallbacks"
          "(Ljava/lang/Runnable;)V"
          r)))))
(defjava "Landroid/app/AlarmManager;" "canScheduleExactAlarms" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/app/AlarmManager;" "setAlarmClock"
  "(Landroid/app/AlarmManager$AlarmClockInfo;Landroid/app/PendingIntent;)V"
  :ret :void
  :args ((info :jobject) (operation :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/AlarmManager;" "set" "(IJLandroid/app/PendingIntent;)V"
      (dex-sget "Landroid/app/AlarmManager;" "RTC_WAKEUP" "I")
      (dex-invoke-virtual info "Landroid/app/AlarmManager$AlarmClockInfo;" "getTriggerTime" "()J")
      operation)
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/AlarmManager;" "alarms" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-iput-object this "Landroid/app/AlarmManager;" "nextClock"
            "Landroid/app/AlarmManager$AlarmClockInfo;"
            info)
          (dex-iput-object this "Landroid/app/AlarmManager;" "nextClockOperation" "Landroid/app/PendingIntent;"
            operation))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/AlarmManager;" "getNextAlarmClock" "()Landroid/app/AlarmManager$AlarmClockInfo;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/AlarmManager;" "alarms" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (if
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/app/AlarmManager;" "alarms" "Ljava/util/HashMap;")
                "Ljava/util/HashMap;"
                "containsKey"
                "(Ljava/lang/Object;)Z"
                (dex-iget-object this "Landroid/app/AlarmManager;" "nextClockOperation"
                  "Landroid/app/PendingIntent;")))
            (dex-iget-object this "Landroid/app/AlarmManager;" "nextClock"
              "Landroid/app/AlarmManager$AlarmClockInfo;")
            0))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/AlarmManager;" "lambda$set$0" "(Landroid/app/PendingIntent;)V" :ret :void :args
  ((operation :jobject))
  :access (:private :synthetic)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/AlarmManager;" "alarms" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-check-cast "Ljava/lang/Runnable;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/AlarmManager;" "alarms" "Ljava/util/HashMap;")
            "Ljava/util/HashMap;"
            "remove"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            operation))
        (dex-monitor-exit %monitor-1)))
    (dex-invoke-virtual operation "Landroid/app/PendingIntent;" "sendQuietly" "()V")))
(defjava-class "Landroid/app/AlarmManager$AlarmClockInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static :final)
  :source "android/app/AlarmManager.java"
  :outer "Landroid/app/AlarmManager;")
(defjava-field "Landroid/app/AlarmManager$AlarmClockInfo;" "triggerTime" "J" :type :jlong :access
  (:private :final))
(defjava-field "Landroid/app/AlarmManager$AlarmClockInfo;" "showIntent" "Landroid/app/PendingIntent;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/app/AlarmManager$AlarmClockInfo;" "<init>" "(JLandroid/app/PendingIntent;)V" :ret :void
  :args ((trigger-time :jlong) (show-intent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-wide this "Landroid/app/AlarmManager$AlarmClockInfo;" "triggerTime" "J" trigger-time)
    (dex-iput-object this "Landroid/app/AlarmManager$AlarmClockInfo;" "showIntent"
      "Landroid/app/PendingIntent;"
      show-intent)))
(defjava "Landroid/app/AlarmManager$AlarmClockInfo;" "getTriggerTime" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-wide this "Landroid/app/AlarmManager$AlarmClockInfo;" "triggerTime" "J"))))
(defjava "Landroid/app/AlarmManager$AlarmClockInfo;" "getShowIntent" "()Landroid/app/PendingIntent;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/AlarmManager$AlarmClockInfo;" "showIntent"
        "Landroid/app/PendingIntent;"))))
(defjava "Landroid/app/AlarmManager$AlarmClockInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/AlarmManager$AlarmClockInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/AlertDialog;" :super "Landroid/app/Dialog;" :interfaces
  ("Landroid/content/DialogInterface;")
  :access (:public)
  :source "android/app/AlertDialog.java")
(defjava-field "Landroid/app/AlertDialog;" "title" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/AlertDialog;" "message" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/AlertDialog;" "view" "Landroid/view/View;" :type :jobject :access (:private))
(defjava-field "Landroid/app/AlertDialog;" "titleView" "Landroid/widget/TextView;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/AlertDialog;" "messageView" "Landroid/widget/TextView;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/AlertDialog;" "buttonText" "[Ljava/lang/CharSequence;" :type :jarray :access
  (:private :final))
(defjava-field "Landroid/app/AlertDialog;" "buttonListener"
  "[Landroid/content/DialogInterface$OnClickListener;"
  :type :jarray
  :access (:private :final))
(defjava-field "Landroid/app/AlertDialog;" "buttons" "[Landroid/widget/Button;" :type :jarray :access
  (:private :final))
(defjava "Landroid/app/AlertDialog;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/AlertDialog;" "<init>" "(Landroid/content/Context;I)V" context 0)))
(defjava "Landroid/app/AlertDialog;" "<init>" "(Landroid/content/Context;I)V" :ret :void :args
  ((context :jobject) (theme-res-id :jint))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Dialog;" "<init>" "(Landroid/content/Context;I)V" context
      theme-res-id)
    (dex-iput-object this "Landroid/app/AlertDialog;" "buttonText" "[Ljava/lang/CharSequence;"
      (dex-new-array "[Ljava/lang/CharSequence;" 3))
    (dex-iput-object this "Landroid/app/AlertDialog;" "buttonListener"
      "[Landroid/content/DialogInterface$OnClickListener;"
      (dex-new-array "[Landroid/content/DialogInterface$OnClickListener;" 3))
    (dex-iput-object this "Landroid/app/AlertDialog;" "buttons" "[Landroid/widget/Button;"
      (dex-new-array "[Landroid/widget/Button;" 3))))
(defjava "Landroid/app/AlertDialog;" "<init>"
  "(Landroid/content/Context;ZLandroid/content/DialogInterface$OnCancelListener;)V"
  :ret :void
  :args ((context :jobject) (cancelable :jboolean) (cancel-listener :jobject))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Dialog;" "<init>"
      "(Landroid/content/Context;ZLandroid/content/DialogInterface$OnCancelListener;)V"
      context
      cancelable
      cancel-listener)
    (dex-iput-object this "Landroid/app/AlertDialog;" "buttonText" "[Ljava/lang/CharSequence;"
      (dex-new-array "[Ljava/lang/CharSequence;" 3))
    (dex-iput-object this "Landroid/app/AlertDialog;" "buttonListener"
      "[Landroid/content/DialogInterface$OnClickListener;"
      (dex-new-array "[Landroid/content/DialogInterface$OnClickListener;" 3))
    (dex-iput-object this "Landroid/app/AlertDialog;" "buttons" "[Landroid/widget/Button;"
      (dex-new-array "[Landroid/widget/Button;" 3))))
(defjava "Landroid/app/AlertDialog;" "setTitle" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((title :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/AlertDialog;" "title" "Ljava/lang/CharSequence;" title)
    (dex-invoke-super this "Landroid/app/Dialog;" "setTitle" "(Ljava/lang/CharSequence;)V" title)
    (dex-invoke-static "Landroid/app/AlertDialog;" "display"
      "(Landroid/widget/TextView;Ljava/lang/CharSequence;)V"
      (dex-iget-object this "Landroid/app/AlertDialog;" "titleView" "Landroid/widget/TextView;")
      title)))
(defjava "Landroid/app/AlertDialog;" "setMessage" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((message :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/AlertDialog;" "message" "Ljava/lang/CharSequence;" message)
    (dex-invoke-static "Landroid/app/AlertDialog;" "display"
      "(Landroid/widget/TextView;Ljava/lang/CharSequence;)V"
      (dex-iget-object this "Landroid/app/AlertDialog;" "messageView" "Landroid/widget/TextView;")
      message)))
(defjava "Landroid/app/AlertDialog;" "setView" "(Landroid/view/View;)V" :ret :void :args
  ((view :jobject))
  :access (:public)
  (block method (dex-iput-object this "Landroid/app/AlertDialog;" "view" "Landroid/view/View;" view)))
(defjava "Landroid/app/AlertDialog;" "setView" "(Landroid/view/View;IIII)V" :ret :void :args
  ((view :jobject)
    (view-spacing-left :jint)
    (view-spacing-top :jint)
    (view-spacing-right :jint)
    (view-spacing-bottom :jint))
  :access (:public)
  (block method
    (when
      (dex-if-nez view)
      (dex-invoke-virtual view "Landroid/view/View;" "setPadding" "(IIII)V" view-spacing-left view-spacing-top
        view-spacing-right
        view-spacing-bottom))
    (dex-iput-object this "Landroid/app/AlertDialog;" "view" "Landroid/view/View;" view)))
(defjava "Landroid/app/AlertDialog;" "setButton"
  "(ILjava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)V"
  :ret :void
  :args ((which-button :jint) (text :jobject) (listener :jobject))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-static "Landroid/app/AlertDialog;" "slot" "(I)I" which-button)))
      (let*
        ((%array-1 (dex-iget-object this "Landroid/app/AlertDialog;" "buttonText" "[Ljava/lang/CharSequence;"))
          (%index-2 i))
        (dex-aput-object %array-1 %index-2 text))
      (let*
        ((%array-3 (dex-iget-object this "Landroid/app/AlertDialog;" "buttonListener" "[Landroid/content/DialogInterface$OnClickListener;"))
          (%index-4 i))
        (dex-aput-object %array-3 %index-4 listener)))))
(defjava "Landroid/app/AlertDialog;" "getButton" "(I)Landroid/widget/Button;" :ret :jobject :args
  ((which-button :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-aget-object
        (dex-iget-object this "Landroid/app/AlertDialog;" "buttons" "[Landroid/widget/Button;")
        (dex-invoke-static "Landroid/app/AlertDialog;" "slot" "(I)I" which-button)))))
(defjava "Landroid/app/AlertDialog;" "setIcon" "(I)V" :ret :void :args
  ((res-id :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/AlertDialog;" "setIcon" "(Landroid/graphics/drawable/Drawable;)V" :ret :void :args
  ((icon :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/AlertDialog;" "slot" "(I)I" :ret :jint :args
  ((which :jint))
  :access (:private :static)
  (block method (return-from method (dex-sub-int -1 which))))
(defjava "Landroid/app/AlertDialog;" "display" "(Landroid/widget/TextView;Ljava/lang/CharSequence;)V" :ret
  :void :args
  ((v :jobject) (text :jobject))
  :access (:private :static)
  (block method
    (when (dex-if-eqz v) (return-from method))
    (dex-invoke-virtual v "Landroid/widget/TextView;" "setText" "(Ljava/lang/CharSequence;)V" text)
    (dex-invoke-virtual v "Landroid/widget/TextView;" "setVisibility" "(I)V"
      (if
        (and
          (dex-if-nez text)
          (dex-if-gtz (dex-invoke-interface text "Ljava/lang/CharSequence;" "length" "()I")))
        (dex-sget "Landroid/view/View;" "VISIBLE" "I")
        (dex-sget "Landroid/view/View;" "GONE" "I")))))
(defjava "Landroid/app/AlertDialog;" "onCreate" "(Landroid/os/Bundle;)V" :ret :void :args
  ((saved-instance-state :jobject))
  :access (:protected)
  (block method
    (dex-invoke-super this "Landroid/app/Dialog;" "onCreate" "(Landroid/os/Bundle;)V" saved-instance-state)
    (let
      ((c (dex-invoke-virtual this "Landroid/app/AlertDialog;" "getContext" "()Landroid/content/Context;")))
      (let
        ((pad (dex-float-to-int (dex-mul-float (dex-int-to-float 24) (dex-iget (dex-invoke-virtual (dex-invoke-virtual c "Landroid/content/Context;" "getResources" "()Landroid/content/res/Resources;") "Landroid/content/res/Resources;" "getDisplayMetrics" "()Landroid/util/DisplayMetrics;") "Landroid/util/DisplayMetrics;" "density" "F")))))
        (let
          ((root (let ((%new-1 (dex-new-instance "Landroid/widget/LinearLayout;"))) (dex-invoke-direct %new-1 "Landroid/widget/LinearLayout;" "<init>" "(Landroid/content/Context;)V" c) %new-1)))
          (dex-invoke-virtual root "Landroid/widget/LinearLayout;" "setOrientation" "(I)V"
            (dex-sget "Landroid/widget/LinearLayout;" "VERTICAL" "I"))
          (dex-invoke-virtual root "Landroid/widget/LinearLayout;" "setPadding" "(IIII)V" pad pad pad
            (dex-div-int pad 3))
          (dex-iput-object this "Landroid/app/AlertDialog;" "titleView" "Landroid/widget/TextView;"
            (let
              ((%new-2 (dex-new-instance "Landroid/widget/TextView;")))
              (dex-invoke-direct %new-2 "Landroid/widget/TextView;" "<init>" "(Landroid/content/Context;)V" c)
              %new-2))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/AlertDialog;" "titleView" "Landroid/widget/TextView;")
            "Landroid/widget/TextView;"
            "setTextSize"
            "(F)V"
            (dex-int-to-float 20))
          (dex-invoke-static "Landroid/app/AlertDialog;" "display"
            "(Landroid/widget/TextView;Ljava/lang/CharSequence;)V"
            (dex-iget-object this "Landroid/app/AlertDialog;" "titleView" "Landroid/widget/TextView;")
            (dex-iget-object this "Landroid/app/AlertDialog;" "title" "Ljava/lang/CharSequence;"))
          (dex-invoke-virtual root "Landroid/widget/LinearLayout;" "addView" "(Landroid/view/View;)V"
            (dex-iget-object this "Landroid/app/AlertDialog;" "titleView" "Landroid/widget/TextView;"))
          (dex-iput-object this "Landroid/app/AlertDialog;" "messageView" "Landroid/widget/TextView;"
            (let
              ((%new-3 (dex-new-instance "Landroid/widget/TextView;")))
              (dex-invoke-direct %new-3 "Landroid/widget/TextView;" "<init>" "(Landroid/content/Context;)V" c)
              %new-3))
          (dex-invoke-static "Landroid/app/AlertDialog;" "display"
            "(Landroid/widget/TextView;Ljava/lang/CharSequence;)V"
            (dex-iget-object this "Landroid/app/AlertDialog;" "messageView" "Landroid/widget/TextView;")
            (dex-iget-object this "Landroid/app/AlertDialog;" "message" "Ljava/lang/CharSequence;"))
          (dex-invoke-virtual root "Landroid/widget/LinearLayout;" "addView" "(Landroid/view/View;)V"
            (dex-iget-object this "Landroid/app/AlertDialog;" "messageView" "Landroid/widget/TextView;"))
          (when
            (dex-if-nez (dex-iget-object this "Landroid/app/AlertDialog;" "view" "Landroid/view/View;"))
            (dex-invoke-virtual root "Landroid/widget/LinearLayout;" "addView" "(Landroid/view/View;)V"
              (dex-iget-object this "Landroid/app/AlertDialog;" "view" "Landroid/view/View;")))
          (let
            ((bar (let ((%new-4 (dex-new-instance "Landroid/widget/LinearLayout;"))) (dex-invoke-direct %new-4 "Landroid/widget/LinearLayout;" "<init>" "(Landroid/content/Context;)V" c) %new-4)))
            (dex-invoke-virtual bar "Landroid/widget/LinearLayout;" "setOrientation" "(I)V"
              (dex-sget "Landroid/widget/LinearLayout;" "HORIZONTAL" "I"))
            (let
              ((%array-10 (let ((%array-12 (dex-new-array "[I" 3))) (dex-aput %array-12 0 (dex-sget "Landroid/content/DialogInterface;" "BUTTON_NEUTRAL" "I")) (dex-aput %array-12 1 (dex-sget "Landroid/content/DialogInterface;" "BUTTON_NEGATIVE" "I")) (dex-aput %array-12 2 (dex-sget "Landroid/content/DialogInterface;" "BUTTON_POSITIVE" "I")) %array-12))
                (%i-11 0)
                (which 0))
              (block break-5
                (loop
                  (unless (dex-if-lt %i-11 (dex-array-length %array-10)) (return-from break-5))
                  (setq which (dex-aget %array-10 %i-11))
                  (block continue-6
                    (let
                      ((i (dex-invoke-static "Landroid/app/AlertDialog;" "slot" "(I)I" which)))
                      (when
                        (dex-if-eqz
                          (dex-aget-object
                            (dex-iget-object this "Landroid/app/AlertDialog;" "buttonText"
                              "[Ljava/lang/CharSequence;")
                            i))
                        (return-from continue-6))
                      (let
                        ((b (let ((%new-7 (dex-new-instance "Landroid/widget/Button;"))) (dex-invoke-direct %new-7 "Landroid/widget/Button;" "<init>" "(Landroid/content/Context;)V" c) %new-7)))
                        (dex-invoke-virtual b "Landroid/widget/Button;" "setText" "(Ljava/lang/CharSequence;)V"
                          (dex-aget-object
                            (dex-iget-object this "Landroid/app/AlertDialog;" "buttonText"
                              "[Ljava/lang/CharSequence;")
                            i))
                        (dex-invoke-virtual b "Landroid/widget/Button;" "setOnClickListener"
                          "(Landroid/view/View$OnClickListener;)V"
                          (dex-invoke-custom "Landroid/view/View$OnClickListener;" "onClick"
                            "(Landroid/view/View;)V"
                            (:invoke-direct "Landroid/app/AlertDialog;" "lambda$onCreate$0"
                              "(IILandroid/view/View;)V")
                            this
                            i
                            which))
                        (let*
                          ((%array-8 (dex-iget-object this "Landroid/app/AlertDialog;" "buttons" "[Landroid/widget/Button;"))
                            (%index-9 i))
                          (dex-aput-object %array-8 %index-9 b))
                        (dex-invoke-virtual bar "Landroid/widget/LinearLayout;" "addView"
                          "(Landroid/view/View;)V"
                          b))))
                  (setq %i-11 (dex-add-int %i-11 1)))))
            (dex-invoke-virtual root "Landroid/widget/LinearLayout;" "addView" "(Landroid/view/View;)V" bar)
            (dex-invoke-virtual this "Landroid/app/AlertDialog;" "setContentView" "(Landroid/view/View;)V" root)))))))
(defjava "Landroid/app/AlertDialog;" "lambda$onCreate$0" "(IILandroid/view/View;)V" :ret :void :args
  ((i :jint) (which :jint) (v :jobject))
  :access (:private :synthetic)
  (block method
    (when
      (dex-if-nez
        (dex-aget-object
          (dex-iget-object this "Landroid/app/AlertDialog;" "buttonListener"
            "[Landroid/content/DialogInterface$OnClickListener;")
          i))
      (dex-invoke-interface
        (dex-aget-object
          (dex-iget-object this "Landroid/app/AlertDialog;" "buttonListener"
            "[Landroid/content/DialogInterface$OnClickListener;")
          i)
        "Landroid/content/DialogInterface$OnClickListener;"
        "onClick"
        "(Landroid/content/DialogInterface;I)V"
        this
        which))
    (dex-invoke-virtual this "Landroid/app/AlertDialog;" "dismiss" "()V")))
(defjava-class "Landroid/app/AlertDialog$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/AlertDialog.java"
  :outer "Landroid/app/AlertDialog;")
(defjava-field "Landroid/app/AlertDialog$Builder;" "context" "Landroid/content/Context;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/AlertDialog$Builder;" "themeResId" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/app/AlertDialog$Builder;" "title" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/AlertDialog$Builder;" "message" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/AlertDialog$Builder;" "view" "Landroid/view/View;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/AlertDialog$Builder;" "viewLayoutResId" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/AlertDialog$Builder;" "buttonText" "[Ljava/lang/CharSequence;" :type :jarray
  :access (:private :final))
(defjava-field "Landroid/app/AlertDialog$Builder;" "buttonListener"
  "[Landroid/content/DialogInterface$OnClickListener;"
  :type :jarray
  :access (:private :final))
(defjava-field "Landroid/app/AlertDialog$Builder;" "cancelable" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/AlertDialog$Builder;" "onCancel"
  "Landroid/content/DialogInterface$OnCancelListener;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/app/AlertDialog$Builder;" "onDismiss"
  "Landroid/content/DialogInterface$OnDismissListener;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/app/AlertDialog$Builder;" "onKey" "Landroid/content/DialogInterface$OnKeyListener;"
  :type :jobject
  :access (:private))
(defjava "Landroid/app/AlertDialog$Builder;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/AlertDialog$Builder;" "<init>" "(Landroid/content/Context;I)V"
      context
      0)))
(defjava "Landroid/app/AlertDialog$Builder;" "<init>" "(Landroid/content/Context;I)V" :ret :void :args
  ((context :jobject) (theme-res-id :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/AlertDialog$Builder;" "buttonText" "[Ljava/lang/CharSequence;"
      (dex-new-array "[Ljava/lang/CharSequence;" 3))
    (dex-iput-object this "Landroid/app/AlertDialog$Builder;" "buttonListener"
      "[Landroid/content/DialogInterface$OnClickListener;"
      (dex-new-array "[Landroid/content/DialogInterface$OnClickListener;" 3))
    (dex-iput-boolean this "Landroid/app/AlertDialog$Builder;" "cancelable" "Z" 1)
    (dex-iput-object this "Landroid/app/AlertDialog$Builder;" "context" "Landroid/content/Context;" context)
    (dex-iput this "Landroid/app/AlertDialog$Builder;" "themeResId" "I" theme-res-id)))
(defjava "Landroid/app/AlertDialog$Builder;" "getContext" "()Landroid/content/Context;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "context" "Landroid/content/Context;"))))
(defjava "Landroid/app/AlertDialog$Builder;" "setTitle"
  "(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((title :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/AlertDialog$Builder;" "title" "Ljava/lang/CharSequence;" title)
    (return-from method this)))
(defjava "Landroid/app/AlertDialog$Builder;" "setTitle" "(I)Landroid/app/AlertDialog$Builder;" :ret :jobject
  :args ((title-id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/AlertDialog$Builder;" "setTitle"
        "(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "context" "Landroid/content/Context;")
          "Landroid/content/Context;"
          "getText"
          "(I)Ljava/lang/CharSequence;"
          title-id)))))
(defjava "Landroid/app/AlertDialog$Builder;" "setMessage"
  "(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((message :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/AlertDialog$Builder;" "message" "Ljava/lang/CharSequence;" message)
    (return-from method this)))
(defjava "Landroid/app/AlertDialog$Builder;" "setMessage" "(I)Landroid/app/AlertDialog$Builder;" :ret :jobject
  :args ((message-id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/AlertDialog$Builder;" "setMessage"
        "(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "context" "Landroid/content/Context;")
          "Landroid/content/Context;"
          "getText"
          "(I)Ljava/lang/CharSequence;"
          message-id)))))
(defjava "Landroid/app/AlertDialog$Builder;" "setIcon" "(I)Landroid/app/AlertDialog$Builder;" :ret :jobject
  :args ((icon-id :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/AlertDialog$Builder;" "setIcon"
  "(Landroid/graphics/drawable/Drawable;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((icon :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/AlertDialog$Builder;" "button"
  "(ILjava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((which :jint) (text :jobject) (listener :jobject))
  :access (:private)
  (block method
    (let*
      ((%array-1 (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "buttonText" "[Ljava/lang/CharSequence;"))
        (%index-2 (dex-invoke-static "Landroid/app/AlertDialog;" "slot" "(I)I" which)))
      (dex-aput-object %array-1 %index-2 text))
    (let*
      ((%array-3 (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "buttonListener" "[Landroid/content/DialogInterface$OnClickListener;"))
        (%index-4 (dex-invoke-static "Landroid/app/AlertDialog;" "slot" "(I)I" which)))
      (dex-aput-object %array-3 %index-4 listener))
    (return-from method this)))
(defjava "Landroid/app/AlertDialog$Builder;" "setPositiveButton"
  "(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((text :jobject) (listener :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/AlertDialog$Builder;" "button"
        "(ILjava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
        (dex-sget "Landroid/content/DialogInterface;" "BUTTON_POSITIVE" "I")
        text
        listener))))
(defjava "Landroid/app/AlertDialog$Builder;" "setPositiveButton"
  "(ILandroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((text-id :jint) (listener :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/AlertDialog$Builder;" "setPositiveButton"
        "(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "context" "Landroid/content/Context;")
          "Landroid/content/Context;"
          "getText"
          "(I)Ljava/lang/CharSequence;"
          text-id)
        listener))))
(defjava "Landroid/app/AlertDialog$Builder;" "setNegativeButton"
  "(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((text :jobject) (listener :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/AlertDialog$Builder;" "button"
        "(ILjava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
        (dex-sget "Landroid/content/DialogInterface;" "BUTTON_NEGATIVE" "I")
        text
        listener))))
(defjava "Landroid/app/AlertDialog$Builder;" "setNegativeButton"
  "(ILandroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((text-id :jint) (listener :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/AlertDialog$Builder;" "setNegativeButton"
        "(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "context" "Landroid/content/Context;")
          "Landroid/content/Context;"
          "getText"
          "(I)Ljava/lang/CharSequence;"
          text-id)
        listener))))
(defjava "Landroid/app/AlertDialog$Builder;" "setNeutralButton"
  "(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((text :jobject) (listener :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/AlertDialog$Builder;" "button"
        "(ILjava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
        (dex-sget "Landroid/content/DialogInterface;" "BUTTON_NEUTRAL" "I")
        text
        listener))))
(defjava "Landroid/app/AlertDialog$Builder;" "setNeutralButton"
  "(ILandroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((text-id :jint) (listener :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/AlertDialog$Builder;" "setNeutralButton"
        "(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "context" "Landroid/content/Context;")
          "Landroid/content/Context;"
          "getText"
          "(I)Ljava/lang/CharSequence;"
          text-id)
        listener))))
(defjava "Landroid/app/AlertDialog$Builder;" "setCancelable" "(Z)Landroid/app/AlertDialog$Builder;" :ret
  :jobject :args
  ((cancelable :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/AlertDialog$Builder;" "cancelable" "Z" cancelable)
    (return-from method this)))
(defjava "Landroid/app/AlertDialog$Builder;" "setOnCancelListener"
  "(Landroid/content/DialogInterface$OnCancelListener;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((on-cancel-listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/AlertDialog$Builder;" "onCancel"
      "Landroid/content/DialogInterface$OnCancelListener;"
      on-cancel-listener)
    (return-from method this)))
(defjava "Landroid/app/AlertDialog$Builder;" "setOnDismissListener"
  "(Landroid/content/DialogInterface$OnDismissListener;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((on-dismiss-listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/AlertDialog$Builder;" "onDismiss"
      "Landroid/content/DialogInterface$OnDismissListener;"
      on-dismiss-listener)
    (return-from method this)))
(defjava "Landroid/app/AlertDialog$Builder;" "setOnKeyListener"
  "(Landroid/content/DialogInterface$OnKeyListener;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((on-key-listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/AlertDialog$Builder;" "onKey"
      "Landroid/content/DialogInterface$OnKeyListener;"
      on-key-listener)
    (return-from method this)))
(defjava "Landroid/app/AlertDialog$Builder;" "setView" "(Landroid/view/View;)Landroid/app/AlertDialog$Builder;"
  :ret :jobject
  :args ((view :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/AlertDialog$Builder;" "view" "Landroid/view/View;" view)
    (dex-iput this "Landroid/app/AlertDialog$Builder;" "viewLayoutResId" "I" 0)
    (return-from method this)))
(defjava "Landroid/app/AlertDialog$Builder;" "setView" "(I)Landroid/app/AlertDialog$Builder;" :ret :jobject
  :args ((layout-res-id :jint))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/AlertDialog$Builder;" "view" "Landroid/view/View;" 0)
    (dex-iput this "Landroid/app/AlertDialog$Builder;" "viewLayoutResId" "I" layout-res-id)
    (return-from method this)))
(defjava "Landroid/app/AlertDialog$Builder;" "create" "()Landroid/app/AlertDialog;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((d (let ((%new-1 (dex-new-instance "Landroid/app/AlertDialog;"))) (dex-invoke-direct %new-1 "Landroid/app/AlertDialog;" "<init>" "(Landroid/content/Context;I)V" (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "context" "Landroid/content/Context;") (dex-iget this "Landroid/app/AlertDialog$Builder;" "themeResId" "I")) %new-1)))
      (when
        (dex-if-nez
          (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "title" "Ljava/lang/CharSequence;"))
        (dex-invoke-virtual d "Landroid/app/AlertDialog;" "setTitle" "(Ljava/lang/CharSequence;)V"
          (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "title" "Ljava/lang/CharSequence;")))
      (dex-invoke-virtual d "Landroid/app/AlertDialog;" "setMessage" "(Ljava/lang/CharSequence;)V"
        (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "message" "Ljava/lang/CharSequence;"))
      (dex-invoke-virtual d "Landroid/app/AlertDialog;" "setView" "(Landroid/view/View;)V"
        (if
          (dex-if-nez (dex-iget this "Landroid/app/AlertDialog$Builder;" "viewLayoutResId" "I"))
          (dex-invoke-virtual
            (dex-invoke-static "Landroid/view/LayoutInflater;" "from"
              "(Landroid/content/Context;)Landroid/view/LayoutInflater;"
              (dex-invoke-virtual d "Landroid/app/AlertDialog;" "getContext" "()Landroid/content/Context;"))
            "Landroid/view/LayoutInflater;"
            "inflate"
            "(ILandroid/view/ViewGroup;)Landroid/view/View;"
            (dex-iget this "Landroid/app/AlertDialog$Builder;" "viewLayoutResId" "I")
            0)
          (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "view" "Landroid/view/View;")))
      (let*
        ((i 0))
        (block break-2
          (loop
            (unless (dex-if-lt i 3) (return-from break-2))
            (block continue-3
              (when
                (dex-if-nez
                  (dex-aget-object
                    (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "buttonText"
                      "[Ljava/lang/CharSequence;")
                    i))
                (dex-invoke-virtual d "Landroid/app/AlertDialog;" "setButton"
                  "(ILjava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)V"
                  (dex-sub-int -1 i)
                  (dex-aget-object
                    (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "buttonText"
                      "[Ljava/lang/CharSequence;")
                    i)
                  (dex-aget-object
                    (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "buttonListener"
                      "[Landroid/content/DialogInterface$OnClickListener;")
                    i))))
            (setq i (dex-add-int i 1)))))
      (dex-invoke-virtual d "Landroid/app/AlertDialog;" "setCancelable" "(Z)V"
        (dex-iget-boolean this "Landroid/app/AlertDialog$Builder;" "cancelable" "Z"))
      (when
        (dex-if-nez (dex-iget-boolean this "Landroid/app/AlertDialog$Builder;" "cancelable" "Z"))
        (dex-invoke-virtual d "Landroid/app/AlertDialog;" "setCanceledOnTouchOutside" "(Z)V" 1))
      (dex-invoke-virtual d "Landroid/app/AlertDialog;" "setOnCancelListener"
        "(Landroid/content/DialogInterface$OnCancelListener;)V"
        (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "onCancel"
          "Landroid/content/DialogInterface$OnCancelListener;"))
      (dex-invoke-virtual d "Landroid/app/AlertDialog;" "setOnDismissListener"
        "(Landroid/content/DialogInterface$OnDismissListener;)V"
        (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "onDismiss"
          "Landroid/content/DialogInterface$OnDismissListener;"))
      (dex-invoke-virtual d "Landroid/app/AlertDialog;" "setOnKeyListener"
        "(Landroid/content/DialogInterface$OnKeyListener;)V"
        (dex-iget-object this "Landroid/app/AlertDialog$Builder;" "onKey"
          "Landroid/content/DialogInterface$OnKeyListener;"))
      (return-from method d))))
(defjava "Landroid/app/AlertDialog$Builder;" "show" "()Landroid/app/AlertDialog;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((d (dex-invoke-virtual this "Landroid/app/AlertDialog$Builder;" "create" "()Landroid/app/AlertDialog;")))
      (dex-invoke-virtual d "Landroid/app/AlertDialog;" "show" "()V")
      (return-from method d))))
(defjava-class "Landroid/app/AppComponentFactory;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/AppComponentFactory.java")
(defjava-field "Landroid/app/AppComponentFactory;" "DEFAULT" "Landroid/app/AppComponentFactory;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/app/AppComponentFactory;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/AppComponentFactory;" "make"
  "(Ljava/lang/ClassLoader;Ljava/lang/String;)Ljava/lang/Object;"
  :ret :jobject
  :args ((cl :jobject) (class-name :jstring))
  :access (:private :static)
  (block method
    (dex-try
      (return-from method
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-static "Ljava/lang/Class;" "forName"
              "(Ljava/lang/String;ZLjava/lang/ClassLoader;)Ljava/lang/Class;"
              class-name
              0
              cl)
            "Ljava/lang/Class;"
            "getDeclaredConstructor"
            "([Ljava/lang/Class;)Ljava/lang/reflect/Constructor;"
            (let ((%varargs-2 (dex-new-array "[Ljava/lang/Class;" 0))) %varargs-2))
          "Ljava/lang/reflect/Constructor;"
          "newInstance"
          "([Ljava/lang/Object;)Ljava/lang/Object;"
          (let ((%varargs-1 (dex-new-array "[Ljava/lang/Object;" 0))) %varargs-1)))
      (:catch
        ("Ljava/lang/reflect/InvocationTargetException;")
        e
        (dex-throw
          (let
            ((%new-3 (dex-new-instance "Ljava/lang/RuntimeException;")))
            (dex-invoke-direct %new-3 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/Throwable;)V"
              (dex-invoke-virtual e "Ljava/lang/reflect/InvocationTargetException;" "getCause"
                "()Ljava/lang/Throwable;"))
            %new-3)))
      (:catch
        ("Ljava/lang/NoSuchMethodException;")
        e-2
        (dex-throw
          (let
            ((%new-5 (dex-new-instance "Ljava/lang/InstantiationException;")))
            (dex-invoke-direct %new-5 "Ljava/lang/InstantiationException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-4 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-4 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  class-name)
                (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string " has no constructor without arguments"))
                (dex-invoke-virtual %builder-4 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-5))))))
(defjava "Landroid/app/AppComponentFactory;" "instantiateClassLoader"
  "(Ljava/lang/ClassLoader;Landroid/content/pm/ApplicationInfo;)Ljava/lang/ClassLoader;"
  :ret :jobject
  :args ((cl :jobject) (a-info :jobject))
  :access (:public)
  (block method (return-from method cl)))
(defjava "Landroid/app/AppComponentFactory;" "instantiateApplication"
  "(Ljava/lang/ClassLoader;Ljava/lang/String;)Landroid/app/Application;"
  :ret :jobject
  :args ((cl :jobject) (class-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/app/Application;"
        (dex-invoke-static "Landroid/app/AppComponentFactory;" "make"
          "(Ljava/lang/ClassLoader;Ljava/lang/String;)Ljava/lang/Object;"
          cl
          class-name)))))
(defjava "Landroid/app/AppComponentFactory;" "instantiateActivity"
  "(Ljava/lang/ClassLoader;Ljava/lang/String;Landroid/content/Intent;)Landroid/app/Activity;"
  :ret :jobject
  :args ((cl :jobject) (class-name :jstring) (intent :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/app/Activity;"
        (dex-invoke-static "Landroid/app/AppComponentFactory;" "make"
          "(Ljava/lang/ClassLoader;Ljava/lang/String;)Ljava/lang/Object;"
          cl
          class-name)))))
(defjava "Landroid/app/AppComponentFactory;" "instantiateReceiver"
  "(Ljava/lang/ClassLoader;Ljava/lang/String;Landroid/content/Intent;)Landroid/content/BroadcastReceiver;"
  :ret :jobject
  :args ((cl :jobject) (class-name :jstring) (intent :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/content/BroadcastReceiver;"
        (dex-invoke-static "Landroid/app/AppComponentFactory;" "make"
          "(Ljava/lang/ClassLoader;Ljava/lang/String;)Ljava/lang/Object;"
          cl
          class-name)))))
(defjava "Landroid/app/AppComponentFactory;" "instantiateService"
  "(Ljava/lang/ClassLoader;Ljava/lang/String;Landroid/content/Intent;)Landroid/app/Service;"
  :ret :jobject
  :args ((cl :jobject) (class-name :jstring) (intent :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/app/Service;"
        (dex-invoke-static "Landroid/app/AppComponentFactory;" "make"
          "(Ljava/lang/ClassLoader;Ljava/lang/String;)Ljava/lang/Object;"
          cl
          class-name)))))
(defjava "Landroid/app/AppComponentFactory;" "instantiateProvider"
  "(Ljava/lang/ClassLoader;Ljava/lang/String;)Landroid/content/ContentProvider;"
  :ret :jobject
  :args ((cl :jobject) (class-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/content/ContentProvider;"
        (dex-invoke-static "Landroid/app/AppComponentFactory;" "make"
          "(Ljava/lang/ClassLoader;Ljava/lang/String;)Ljava/lang/Object;"
          cl
          class-name)))))
(defjava "Landroid/app/AppComponentFactory;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/app/AppComponentFactory;" "DEFAULT" "Landroid/app/AppComponentFactory;"
      (let
        ((%new-1 (dex-new-instance "Landroid/app/AppComponentFactory;")))
        (dex-invoke-direct %new-1 "Landroid/app/AppComponentFactory;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/app/AppOpsManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/AppOpsManager.java")
(defjava-field "Landroid/app/AppOpsManager;" "MODE_ALLOWED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/AppOpsManager;" "MODE_IGNORED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/AppOpsManager;" "MODE_ERRORED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/AppOpsManager;" "MODE_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava "Landroid/app/AppOpsManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/AppOpsManager;" "noteOp" "(Ljava/lang/String;ILjava/lang/String;)I" :ret :jint :args
  ((op :jstring) (uid :jint) (package-name :jstring))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/app/AppOpsManager;" "MODE_ALLOWED" "I"))))
(defjava "Landroid/app/AppOpsManager;" "permissionToOp" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((permission :jstring))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/app/AppOpsManager;" "noteOpNoThrow" "(Ljava/lang/String;ILjava/lang/String;)I" :ret :jint
  :args ((op :jstring) (uid :jint) (package-name :jstring))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/app/AppOpsManager;" "MODE_ALLOWED" "I"))))
(defjava "Landroid/app/AppOpsManager;" "noteProxyOp" "(Ljava/lang/String;Ljava/lang/String;)I" :ret :jint :args
  ((op :jstring) (proxied-package-name :jstring))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/app/AppOpsManager;" "MODE_ALLOWED" "I"))))
(defjava "Landroid/app/AppOpsManager;" "noteOpNoThrow"
  "(Ljava/lang/String;ILjava/lang/String;Ljava/lang/String;Ljava/lang/String;)I"
  :ret :jint
  :args ((op :jstring) (uid :jint) (package-name :jstring) (attribution-tag :jstring) (message :jstring))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/app/AppOpsManager;" "MODE_ALLOWED" "I"))))
(defjava "Landroid/app/AppOpsManager;" "noteProxyOpNoThrow" "(Ljava/lang/String;Ljava/lang/String;)I" :ret
  :jint :args
  ((op :jstring) (proxied-package-name :jstring))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/app/AppOpsManager;" "MODE_ALLOWED" "I"))))
(defjava "Landroid/app/AppOpsManager;" "noteProxyOpNoThrow" "(Ljava/lang/String;Ljava/lang/String;I)I" :ret
  :jint :args
  ((op :jstring) (proxied-package-name :jstring) (proxied-uid :jint))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/app/AppOpsManager;" "MODE_ALLOWED" "I"))))
(defjava "Landroid/app/AppOpsManager;" "unsafeCheckOpNoThrow" "(Ljava/lang/String;ILjava/lang/String;)I" :ret
  :jint :args
  ((op :jstring) (uid :jint) (package-name :jstring))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/app/AppOpsManager;" "MODE_ALLOWED" "I"))))
(defjava "Landroid/app/AppOpsManager;" "checkOpNoThrow" "(Ljava/lang/String;ILjava/lang/String;)I" :ret :jint
  :args ((op :jstring) (uid :jint) (package-name :jstring))
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/app/AppOpsManager;" "MODE_ALLOWED" "I"))))
(defjava "Landroid/app/AppOpsManager;" "checkPackage" "(ILjava/lang/String;)V" :ret :void :args
  ((uid :jint) (package-name :jstring))
  :access (:public)
  (block method))
(defjava-class "Landroid/app/Application;" :super "Landroid/content/ContextWrapper;" :interfaces
  ("Landroid/content/ComponentCallbacks2;")
  :access (:public)
  :source "android/app/Application.java")
(defjava-field "Landroid/app/Application;" "activityCallbacks" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Application;" "componentCallbacks" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Application;" "assistListeners" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/Application;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/ContextWrapper;" "<init>" "(Landroid/content/Context;)V" 0)
    (dex-iput-object this "Landroid/app/Application;" "activityCallbacks" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/Application;" "componentCallbacks" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/app/Application;" "assistListeners" "Ljava/util/ArrayList;"
      (let
        ((%new-3 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-3 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-3))))
(defjava "Landroid/app/Application;" "attachContext" "(Landroid/content/Context;)V" :ret :void :args
  ((base :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-virtual this "Landroid/app/Application;" "attachBaseContext" "(Landroid/content/Context;)V"
      base)))
(defjava "Landroid/app/Application;" "onCreate" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Application;" "onTerminate" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Application;" "onConfigurationChanged" "(Landroid/content/res/Configuration;)V" :ret
  :void :args
  ((new-config :jobject))
  :access (:public)
  (block method
    (let
      ((%array-3 (dex-invoke-direct this "Landroid/app/Application;" "componentCallbacks" "()[Landroid/content/ComponentCallbacks;"))
        (%i-4 0)
        (c 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq c (dex-aget-object %array-3 %i-4))
          (block continue-2
            (dex-invoke-interface c "Landroid/content/ComponentCallbacks;" "onConfigurationChanged"
              "(Landroid/content/res/Configuration;)V"
              new-config))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/app/Application;" "onLowMemory" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%array-3 (dex-invoke-direct this "Landroid/app/Application;" "componentCallbacks" "()[Landroid/content/ComponentCallbacks;"))
        (%i-4 0)
        (c 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq c (dex-aget-object %array-3 %i-4))
          (block continue-2
            (dex-invoke-interface c "Landroid/content/ComponentCallbacks;" "onLowMemory" "()V"))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/app/Application;" "onTrimMemory" "(I)V" :ret :void :args
  ((level :jint))
  :access (:public)
  (let
    ((c2 0))
    (block method
      (let
        ((%array-4 (dex-invoke-direct this "Landroid/app/Application;" "componentCallbacks" "()[Landroid/content/ComponentCallbacks;"))
          (%i-5 0)
          (c 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-5 (dex-array-length %array-4)) (return-from break-1))
            (setq c (dex-aget-object %array-4 %i-5))
            (block continue-2
              (when
                (let
                  ((%object-3 c))
                  (and
                    (dex-if-nez (dex-instance-of %object-3 "Landroid/content/ComponentCallbacks2;"))
                    (progn (setq c2 (dex-check-cast "Landroid/content/ComponentCallbacks2;" %object-3)) t)))
                (dex-invoke-interface c2 "Landroid/content/ComponentCallbacks2;" "onTrimMemory" "(I)V" level)))
            (setq %i-5 (dex-add-int %i-5 1))))))))
(defjava "Landroid/app/Application;" "componentCallbacks" "()[Landroid/content/ComponentCallbacks;" :ret
  :jarray :args
  ()
  :access (:private)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/Application;" "componentCallbacks" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (dex-check-cast "[Landroid/content/ComponentCallbacks;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Application;" "componentCallbacks" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "toArray"
              "([Ljava/lang/Object;)[Ljava/lang/Object;"
              (dex-new-array "[Landroid/content/ComponentCallbacks;" 0))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/Application;" "registerComponentCallbacks" "(Landroid/content/ComponentCallbacks;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/Application;" "componentCallbacks" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Application;" "componentCallbacks" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "add"
          "(Ljava/lang/Object;)Z"
          callback)
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/Application;" "unregisterComponentCallbacks" "(Landroid/content/ComponentCallbacks;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/Application;" "componentCallbacks" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Application;" "componentCallbacks" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "remove"
          "(Ljava/lang/Object;)Z"
          callback)
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/Application;" "registerActivityLifecycleCallbacks"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/Application;" "activityCallbacks" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Application;" "activityCallbacks" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "add"
          "(Ljava/lang/Object;)Z"
          callback)
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/Application;" "unregisterActivityLifecycleCallbacks"
  "(Landroid/app/Application$ActivityLifecycleCallbacks;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/Application;" "activityCallbacks" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Application;" "activityCallbacks" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "remove"
          "(Ljava/lang/Object;)Z"
          callback)
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/Application;" "registerOnProvideAssistDataListener"
  "(Landroid/app/Application$OnProvideAssistDataListener;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/Application;" "assistListeners" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Application;" "assistListeners" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "add"
          "(Ljava/lang/Object;)Z"
          callback)
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/Application;" "unregisterOnProvideAssistDataListener"
  "(Landroid/app/Application$OnProvideAssistDataListener;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/Application;" "assistListeners" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Application;" "assistListeners" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "remove"
          "(Ljava/lang/Object;)Z"
          callback)
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/Application;" "getProcessName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :static)
  (block method
    (return-from method (dex-invoke-static "Lsnx/android/Main;" "processName" "()Ljava/lang/String;"))))
(defjava "Landroid/app/Application;" "activityCallbacks"
  "()[Landroid/app/Application$ActivityLifecycleCallbacks;"
  :ret :jarray
  :args ()
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/Application;" "activityCallbacks" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (dex-check-cast "[Landroid/app/Application$ActivityLifecycleCallbacks;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Application;" "activityCallbacks" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "toArray"
              "([Ljava/lang/Object;)[Ljava/lang/Object;"
              (dex-new-array "[Landroid/app/Application$ActivityLifecycleCallbacks;" 0))))
        (dex-monitor-exit %monitor-1)))))
(defjava-class "Landroid/app/Application$ActivityLifecycleCallbacks;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/app/Application.java"
  :outer "Landroid/app/Application;")
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPreCreated"
  "(Landroid/app/Activity;Landroid/os/Bundle;)V"
  :ret :void
  :args ((activity :jobject) (saved-instance-state :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityCreated"
  "(Landroid/app/Activity;Landroid/os/Bundle;)V"
  :ret :void
  :args ((activity :jobject) (saved-instance-state :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostCreated"
  "(Landroid/app/Activity;Landroid/os/Bundle;)V"
  :ret :void
  :args ((activity :jobject) (saved-instance-state :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPreStarted"
  "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityStarted" "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostStarted"
  "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPreResumed"
  "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityResumed" "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostResumed"
  "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPrePaused"
  "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPaused" "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostPaused"
  "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPreStopped"
  "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityStopped" "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostStopped"
  "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPreSaveInstanceState"
  "(Landroid/app/Activity;Landroid/os/Bundle;)V"
  :ret :void
  :args ((activity :jobject) (out-state :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivitySaveInstanceState"
  "(Landroid/app/Activity;Landroid/os/Bundle;)V"
  :ret :void
  :args ((activity :jobject) (out-state :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostSaveInstanceState"
  "(Landroid/app/Activity;Landroid/os/Bundle;)V"
  :ret :void
  :args ((activity :jobject) (out-state :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPreDestroyed"
  "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityDestroyed"
  "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/Application$ActivityLifecycleCallbacks;" "onActivityPostDestroyed"
  "(Landroid/app/Activity;)V"
  :ret :void
  :args ((activity :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/app/Application$OnProvideAssistDataListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/app/Application.java"
  :outer "Landroid/app/Application;")
(defjava "Landroid/app/Application$OnProvideAssistDataListener;" "onProvideAssistData"
  "(Landroid/app/Activity;Landroid/os/Bundle;)V"
  :ret :void
  :args ((activity :jobject) (data :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/app/ApplicationErrorReport;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/app/ApplicationErrorReport.java")
(defjava-field "Landroid/app/ApplicationErrorReport;" "TYPE_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/ApplicationErrorReport;" "TYPE_CRASH" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/ApplicationErrorReport;" "TYPE_ANR" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/ApplicationErrorReport;" "TYPE_BATTERY" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/ApplicationErrorReport;" "TYPE_RUNNING_SERVICE" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/app/ApplicationErrorReport;" "type" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/ApplicationErrorReport;" "packageName" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/app/ApplicationErrorReport;" "installerPackageName" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/app/ApplicationErrorReport;" "processName" "Ljava/lang/String;" :type :jstring :access
  (:public))
(defjava-field "Landroid/app/ApplicationErrorReport;" "time" "J" :type :jlong :access (:public))
(defjava-field "Landroid/app/ApplicationErrorReport;" "systemApp" "Z" :type :jboolean :access (:public))
(defjava-field "Landroid/app/ApplicationErrorReport;" "crashInfo"
  "Landroid/app/ApplicationErrorReport$CrashInfo;"
  :type :jobject
  :access (:public))
(defjava-field "Landroid/app/ApplicationErrorReport;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type
  :jobject :access
  (:public :static :final))
(defjava "Landroid/app/ApplicationErrorReport;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/ApplicationErrorReport;" "getErrorReportReceiver"
  "(Landroid/content/Context;Ljava/lang/String;I)Landroid/content/ComponentName;"
  :ret :jobject
  :args ((context :jobject) (package-name :jstring) (app-flags :jint))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/app/ApplicationErrorReport;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/ApplicationErrorReport;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (dex-iget this "Landroid/app/ApplicationErrorReport;" "type" "I"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/app/ApplicationErrorReport;" "packageName" "Ljava/lang/String;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/app/ApplicationErrorReport;" "installerPackageName" "Ljava/lang/String;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeString" "(Ljava/lang/String;)V"
      (dex-iget-object this "Landroid/app/ApplicationErrorReport;" "processName" "Ljava/lang/String;"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeLong" "(J)V"
      (dex-iget-wide this "Landroid/app/ApplicationErrorReport;" "time" "J"))
    (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeInt" "(I)V"
      (if (dex-if-nez (dex-iget-boolean this "Landroid/app/ApplicationErrorReport;" "systemApp" "Z")) 1 0))))
(defjava "Landroid/app/ApplicationErrorReport;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/app/ApplicationErrorReport;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/app/ApplicationErrorReport$1;")))
        (dex-invoke-direct %new-1 "Landroid/app/ApplicationErrorReport$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/app/ApplicationErrorReport$CrashInfo;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/ApplicationErrorReport.java"
  :outer "Landroid/app/ApplicationErrorReport;")
(defjava-field "Landroid/app/ApplicationErrorReport$CrashInfo;" "exceptionClassName" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/app/ApplicationErrorReport$CrashInfo;" "exceptionMessage" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/app/ApplicationErrorReport$CrashInfo;" "throwFileName" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/app/ApplicationErrorReport$CrashInfo;" "throwClassName" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/app/ApplicationErrorReport$CrashInfo;" "throwMethodName" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/app/ApplicationErrorReport$CrashInfo;" "stackTrace" "Ljava/lang/String;" :type
  :jstring :access
  (:public))
(defjava-field "Landroid/app/ApplicationErrorReport$CrashInfo;" "throwLineNumber" "I" :type :jint :access
  (:public))
(defjava "Landroid/app/ApplicationErrorReport$CrashInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/ApplicationErrorReport$CrashInfo;" "<init>" "(Ljava/lang/Throwable;)V" :ret :void :args
  ((tr :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (let
      ((sw (let ((%new-1 (dex-new-instance "Ljava/io/StringWriter;"))) (dex-invoke-direct %new-1 "Ljava/io/StringWriter;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual tr "Ljava/lang/Throwable;" "printStackTrace" "(Ljava/io/PrintWriter;)V"
        (let
          ((%new-2 (dex-new-instance "Ljava/io/PrintWriter;")))
          (dex-invoke-direct %new-2 "Ljava/io/PrintWriter;" "<init>" "(Ljava/io/Writer;)V" sw)
          %new-2))
      (dex-iput-object this "Landroid/app/ApplicationErrorReport$CrashInfo;" "stackTrace" "Ljava/lang/String;"
        (dex-invoke-virtual sw "Ljava/io/StringWriter;" "toString" "()Ljava/lang/String;"))
      (let
        ((root tr))
        (block break-3
          (loop
            (unless
              (dex-if-nez
                (dex-invoke-virtual root "Ljava/lang/Throwable;" "getCause" "()Ljava/lang/Throwable;"))
              (return-from break-3))
            (block continue-4
              (setq root
                (dex-invoke-virtual root "Ljava/lang/Throwable;" "getCause" "()Ljava/lang/Throwable;")))))
        (dex-iput-object this "Landroid/app/ApplicationErrorReport$CrashInfo;" "exceptionClassName"
          "Ljava/lang/String;"
          (dex-invoke-virtual
            (dex-invoke-virtual root "Ljava/lang/Throwable;" "getClass" "()Ljava/lang/Class;")
            "Ljava/lang/Class;"
            "getName"
            "()Ljava/lang/String;"))
        (dex-iput-object this "Landroid/app/ApplicationErrorReport$CrashInfo;" "exceptionMessage"
          "Ljava/lang/String;"
          (dex-invoke-virtual root "Ljava/lang/Throwable;" "getMessage" "()Ljava/lang/String;"))
        (let
          ((trace (dex-invoke-virtual root "Ljava/lang/Throwable;" "getStackTrace" "()[Ljava/lang/StackTraceElement;")))
          (when
            (dex-if-gtz (dex-array-length trace))
            (progn
              (dex-iput-object this "Landroid/app/ApplicationErrorReport$CrashInfo;" "throwFileName"
                "Ljava/lang/String;"
                (dex-invoke-virtual
                  (dex-aget-object trace 0)
                  "Ljava/lang/StackTraceElement;"
                  "getFileName"
                  "()Ljava/lang/String;"))
              (dex-iput-object this "Landroid/app/ApplicationErrorReport$CrashInfo;" "throwClassName"
                "Ljava/lang/String;"
                (dex-invoke-virtual
                  (dex-aget-object trace 0)
                  "Ljava/lang/StackTraceElement;"
                  "getClassName"
                  "()Ljava/lang/String;"))
              (dex-iput-object this "Landroid/app/ApplicationErrorReport$CrashInfo;" "throwMethodName"
                "Ljava/lang/String;"
                (dex-invoke-virtual
                  (dex-aget-object trace 0)
                  "Ljava/lang/StackTraceElement;"
                  "getMethodName"
                  "()Ljava/lang/String;"))
              (dex-iput this "Landroid/app/ApplicationErrorReport$CrashInfo;" "throwLineNumber" "I"
                (dex-invoke-virtual
                  (dex-aget-object trace 0)
                  "Ljava/lang/StackTraceElement;"
                  "getLineNumber"
                  "()I")))))))))
(defjava-class "Landroid/app/ApplicationErrorReport$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/app/ApplicationErrorReport.java")
(defjava "Landroid/app/ApplicationErrorReport$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/ApplicationErrorReport$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/app/ApplicationErrorReport;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (let
      ((r (let ((%new-1 (dex-new-instance "Landroid/app/ApplicationErrorReport;"))) (dex-invoke-direct %new-1 "Landroid/app/ApplicationErrorReport;" "<init>" "()V") %new-1)))
      (dex-iput r "Landroid/app/ApplicationErrorReport;" "type" "I"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I"))
      (dex-iput-object r "Landroid/app/ApplicationErrorReport;" "packageName" "Ljava/lang/String;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))
      (dex-iput-object r "Landroid/app/ApplicationErrorReport;" "installerPackageName" "Ljava/lang/String;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))
      (dex-iput-object r "Landroid/app/ApplicationErrorReport;" "processName" "Ljava/lang/String;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readString" "()Ljava/lang/String;"))
      (dex-iput-wide r "Landroid/app/ApplicationErrorReport;" "time" "J"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readLong" "()J"))
      (dex-iput-boolean r "Landroid/app/ApplicationErrorReport;" "systemApp" "Z"
        (b2i (dex-if-nez (dex-invoke-virtual in "Landroid/os/Parcel;" "readInt" "()I"))))
      (return-from method r))))
(defjava "Landroid/app/ApplicationErrorReport$1;" "newArray" "(I)[Landroid/app/ApplicationErrorReport;" :ret
  :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/app/ApplicationErrorReport;" size))))
(defjava-class "Landroid/app/ApplicationExitInfo;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/app/ApplicationExitInfo.java")
(defjava-field "Landroid/app/ApplicationExitInfo;" "REASON_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/ApplicationExitInfo;" "REASON_EXIT_SELF" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/ApplicationExitInfo;" "REASON_SIGNALED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/ApplicationExitInfo;" "REASON_LOW_MEMORY" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/ApplicationExitInfo;" "REASON_CRASH" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/ApplicationExitInfo;" "REASON_CRASH_NATIVE" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/app/ApplicationExitInfo;" "REASON_ANR" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/app/ApplicationExitInfo;" "REASON_USER_REQUESTED" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava "Landroid/app/ApplicationExitInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/ApplicationExitInfo;" "getReason" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/app/ApplicationExitInfo;" "REASON_UNKNOWN" "I"))))
(defjava "Landroid/app/ApplicationExitInfo;" "getTimestamp" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/app/ApplicationExitInfo;" "getPid" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/ApplicationExitInfo;" "getDescription" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/ApplicationExitInfo;" "getProcessName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/ApplicationExitInfo;" "getImportance" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget "Landroid/app/ActivityManager$RunningAppProcessInfo;" "IMPORTANCE_GONE" "I"))))
(defjava "Landroid/app/ApplicationExitInfo;" "getPss" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/app/ApplicationExitInfo;" "getRss" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-long 0))))
(defjava "Landroid/app/ApplicationExitInfo;" "getTraceInputStream" "()Ljava/io/InputStream;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/app/Dialog;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/content/DialogInterface;" "Landroid/view/Window$Callback;" "Landroid/view/KeyEvent$Callback;")
  :access (:public)
  :source "android/app/Dialog.java")
(defjava-field "Landroid/app/Dialog;" "context" "Landroid/content/Context;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Dialog;" "window" "Landroid/view/Window;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Dialog;" "windowManager" "Landroid/view/WindowManager;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Dialog;" "created" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Dialog;" "showing" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Dialog;" "cancelable" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Dialog;" "canceledOnTouchOutside" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Dialog;" "DISMISS" "I" :type :jint :access (:private :static :final) :value 67)
(defjava-field "Landroid/app/Dialog;" "CANCEL" "I" :type :jint :access (:private :static :final) :value 68)
(defjava-field "Landroid/app/Dialog;" "SHOW" "I" :type :jint :access (:private :static :final) :value 69)
(defjava-field "Landroid/app/Dialog;" "listeners" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Dialog;" "cancelMessage" "Landroid/os/Message;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/Dialog;" "showMessage" "Landroid/os/Message;" :type :jobject :access (:private))
(defjava-field "Landroid/app/Dialog;" "onKey" "Landroid/content/DialogInterface$OnKeyListener;" :type :jobject
  :access (:private))
(defjava-field "Landroid/app/Dialog;" "owner" "Landroid/app/Activity;" :type :jobject :access (:private))
(defjava-field "Landroid/app/Dialog;" "dismissMessage" "Landroid/os/Message;" :type :jobject :access
  (:private))
(defjava "Landroid/app/Dialog;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Dialog;" "<init>" "(Landroid/content/Context;I)V" context 0)))
(defjava "Landroid/app/Dialog;" "<init>" "(Landroid/content/Context;I)V" :ret :void :args
  ((context :jobject) (theme-res-id :jint))
  :access (:public :constructor)
  (let
    ((activity 0) (w 0))
    (block method
      (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
      (dex-iput-boolean this "Landroid/app/Dialog;" "cancelable" "Z" 1)
      (dex-iput-boolean this "Landroid/app/Dialog;" "canceledOnTouchOutside" "Z" 1)
      (dex-iput-object this "Landroid/app/Dialog;" "listeners" "Landroid/os/Handler;"
        (let
          ((%new-1 (dex-new-instance "Landroid/app/Dialog$1;")))
          (dex-invoke-direct %new-1 "Landroid/app/Dialog$1;" "<init>"
            "(Landroid/app/Dialog;Landroid/os/Looper;)V"
            this
            (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
          %new-1))
      (dex-iput-object this "Landroid/app/Dialog;" "context" "Landroid/content/Context;"
        (if
          (dex-if-nez theme-res-id)
          (let
            ((%new-2 (dex-new-instance "Landroid/view/ContextThemeWrapper;")))
            (dex-invoke-direct %new-2 "Landroid/view/ContextThemeWrapper;" "<init>"
              "(Landroid/content/Context;I)V"
              context
              theme-res-id)
            %new-2)
          context))
      (dex-iput-object this "Landroid/app/Dialog;" "windowManager" "Landroid/view/WindowManager;"
        (dex-check-cast "Landroid/view/WindowManager;"
          (dex-invoke-virtual context "Landroid/content/Context;" "getSystemService"
            "(Ljava/lang/String;)Ljava/lang/Object;"
            (dex-sget-object "Landroid/content/Context;" "WINDOW_SERVICE" "Ljava/lang/String;"))))
      (dex-iput-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;"
        (let
          ((%new-3 (dex-new-instance "Landroid/view/Window;")))
          (dex-invoke-direct %new-3 "Landroid/view/Window;" "<init>" "(Landroid/content/Context;)V"
            (dex-iget-object this "Landroid/app/Dialog;" "context" "Landroid/content/Context;"))
          %new-3))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "setCallback"
        "(Landroid/view/Window$Callback;)V"
        this)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "setWindowManager"
        "(Landroid/view/WindowManager;Landroid/os/IBinder;Ljava/lang/String;)V"
        (dex-iget-object this "Landroid/app/Dialog;" "windowManager" "Landroid/view/WindowManager;")
        0
        0)
      (let
        ((a (dex-invoke-virtual (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;") "Landroid/view/Window;" "getAttributes" "()Landroid/view/WindowManager$LayoutParams;")))
        (dex-iput a "Landroid/view/ViewGroup$LayoutParams;" "width" "I"
          (dex-sget "Landroid/view/ViewGroup$LayoutParams;" "WRAP_CONTENT" "I"))
        (dex-iput a "Landroid/view/ViewGroup$LayoutParams;" "height" "I"
          (dex-sget "Landroid/view/ViewGroup$LayoutParams;" "WRAP_CONTENT" "I"))
        (dex-iput a "Landroid/view/WindowManager$LayoutParams;" "type" "I"
          (dex-sget "Landroid/view/WindowManager$LayoutParams;" "TYPE_APPLICATION_ATTACHED_DIALOG" "I"))
        (let*
          ((c context))
          (block break-4
            (loop
              (unless
                (and
                  (dex-if-eqz (dex-iget-object this "Landroid/app/Dialog;" "owner" "Landroid/app/Activity;"))
                  (dex-if-nez c))
                (return-from break-4))
              (block continue-5
                (when
                  (let
                    ((%object-6 c))
                    (and
                      (dex-if-nez (dex-instance-of %object-6 "Landroid/app/Activity;"))
                      (progn (setq activity (dex-check-cast "Landroid/app/Activity;" %object-6)) t)))
                  (dex-iput-object this "Landroid/app/Dialog;" "owner" "Landroid/app/Activity;" activity)))
              (setq c
                (if
                  (let
                    ((%object-7 c))
                    (and
                      (dex-if-nez (dex-instance-of %object-7 "Landroid/content/ContextWrapper;"))
                      (progn (setq w (dex-check-cast "Landroid/content/ContextWrapper;" %object-7)) t)))
                  (dex-invoke-virtual w "Landroid/content/ContextWrapper;" "getBaseContext"
                    "()Landroid/content/Context;")
                  0)))))
        (when
          (and
            (dex-if-nez (dex-iget-object this "Landroid/app/Dialog;" "owner" "Landroid/app/Activity;"))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/app/Dialog;" "owner" "Landroid/app/Activity;")
                "Landroid/app/Activity;"
                "getWindow"
                "()Landroid/view/Window;")))
          (dex-iput-object a "Landroid/view/WindowManager$LayoutParams;" "token" "Landroid/os/IBinder;"
            (dex-iget-object
              (dex-invoke-virtual
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/app/Dialog;" "owner" "Landroid/app/Activity;")
                  "Landroid/app/Activity;"
                  "getWindow"
                  "()Landroid/view/Window;")
                "Landroid/view/Window;"
                "getAttributes"
                "()Landroid/view/WindowManager$LayoutParams;")
              "Landroid/view/WindowManager$LayoutParams;"
              "token"
              "Landroid/os/IBinder;")))
        (dex-invoke-virtual
          (dex-check-cast "Landroid/window/OnBackInvokedDispatcher$Default;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
              "Landroid/view/Window;"
              "getOnBackInvokedDispatcher"
              "()Landroid/window/OnBackInvokedDispatcher;"))
          "Landroid/window/OnBackInvokedDispatcher$Default;"
          "setFallback"
          "(Ljava/lang/Runnable;)V"
          (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
            (:invoke-virtual "Landroid/app/Dialog;" "onBackPressed" "()V")
            this))))))
(defjava "Landroid/app/Dialog;" "<init>"
  "(Landroid/content/Context;ZLandroid/content/DialogInterface$OnCancelListener;)V"
  :ret :void
  :args ((context :jobject) (cancelable :jboolean) (cancel-listener :jobject))
  :access (:protected :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Dialog;" "<init>" "(Landroid/content/Context;)V" context)
    (dex-iput-boolean this "Landroid/app/Dialog;" "cancelable" "Z" cancelable)
    (dex-invoke-virtual this "Landroid/app/Dialog;" "setOnCancelListener"
      "(Landroid/content/DialogInterface$OnCancelListener;)V"
      cancel-listener)))
(defjava "Landroid/app/Dialog;" "getContext" "()Landroid/content/Context;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Dialog;" "context" "Landroid/content/Context;"))))
(defjava "Landroid/app/Dialog;" "getOwnerActivity" "()Landroid/app/Activity;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Dialog;" "owner" "Landroid/app/Activity;"))))
(defjava "Landroid/app/Dialog;" "setOwnerActivity" "(Landroid/app/Activity;)V" :ret :void :args
  ((activity :jobject))
  :access (:public :final)
  (block method (dex-iput-object this "Landroid/app/Dialog;" "owner" "Landroid/app/Activity;" activity)))
(defjava "Landroid/app/Dialog;" "getWindow" "()Landroid/view/Window;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;"))))
(defjava "Landroid/app/Dialog;" "getLayoutInflater" "()Landroid/view/LayoutInflater;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "getLayoutInflater"
        "()Landroid/view/LayoutInflater;"))))
(defjava "Landroid/app/Dialog;" "getOnBackInvokedDispatcher" "()Landroid/window/OnBackInvokedDispatcher;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "getOnBackInvokedDispatcher"
        "()Landroid/window/OnBackInvokedDispatcher;"))))
(defjava "Landroid/app/Dialog;" "isShowing" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/Dialog;" "showing" "Z"))))
(defjava "Landroid/app/Dialog;" "getCurrentFocus" "()Landroid/view/View;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "getCurrentFocus"
        "()Landroid/view/View;"))))
(defjava "Landroid/app/Dialog;" "findViewById" "(I)Landroid/view/View;" :ret :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "findViewById"
        "(I)Landroid/view/View;"
        id))))
(defjava "Landroid/app/Dialog;" "requireViewById" "(I)Landroid/view/View;" :ret :jobject :args
  ((id :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "requireViewById"
        "(I)Landroid/view/View;"
        id))))
(defjava "Landroid/app/Dialog;" "setContentView" "(I)V" :ret :void :args
  ((layout-res-id :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
      "Landroid/view/Window;"
      "setContentView"
      "(I)V"
      layout-res-id)))
(defjava "Landroid/app/Dialog;" "setContentView" "(Landroid/view/View;)V" :ret :void :args
  ((view :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
      "Landroid/view/Window;"
      "setContentView"
      "(Landroid/view/View;)V"
      view)))
(defjava "Landroid/app/Dialog;" "setContentView" "(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V"
  :ret :void
  :args ((view :jobject) (params :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
      "Landroid/view/Window;"
      "setContentView"
      "(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V"
      view
      params)))
(defjava "Landroid/app/Dialog;" "addContentView" "(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V"
  :ret :void
  :args ((view :jobject) (params :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
      "Landroid/view/Window;"
      "addContentView"
      "(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V"
      view
      params)))
(defjava "Landroid/app/Dialog;" "setTitle" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((title :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
      "Landroid/view/Window;"
      "setTitle"
      "(Ljava/lang/CharSequence;)V"
      title)))
(defjava "Landroid/app/Dialog;" "setTitle" "(I)V" :ret :void :args
  ((title-id :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Dialog;" "setTitle" "(Ljava/lang/CharSequence;)V"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "context" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getText"
        "(I)Ljava/lang/CharSequence;"
        title-id))))
(defjava "Landroid/app/Dialog;" "setCancelable" "(Z)V" :ret :void :args
  ((flag :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/Dialog;" "cancelable" "Z" flag)))
(defjava "Landroid/app/Dialog;" "setCanceledOnTouchOutside" "(Z)V" :ret :void :args
  ((cancel :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/Dialog;" "canceledOnTouchOutside" "Z" cancel)))
(defjava "Landroid/app/Dialog;" "setOnCancelListener" "(Landroid/content/DialogInterface$OnCancelListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Dialog;" "cancelMessage" "Landroid/os/Message;"
      (if
        (dex-if-nez listener)
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Dialog;" "listeners" "Landroid/os/Handler;")
          "Landroid/os/Handler;"
          "obtainMessage"
          "(ILjava/lang/Object;)Landroid/os/Message;"
          (dex-sget "Landroid/app/Dialog;" "CANCEL" "I")
          listener)
        0))))
(defjava "Landroid/app/Dialog;" "setOnDismissListener" "(Landroid/content/DialogInterface$OnDismissListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Dialog;" "dismissMessage" "Landroid/os/Message;"
      (if
        (dex-if-nez listener)
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Dialog;" "listeners" "Landroid/os/Handler;")
          "Landroid/os/Handler;"
          "obtainMessage"
          "(ILjava/lang/Object;)Landroid/os/Message;"
          (dex-sget "Landroid/app/Dialog;" "DISMISS" "I")
          listener)
        0))))
(defjava "Landroid/app/Dialog;" "setOnShowListener" "(Landroid/content/DialogInterface$OnShowListener;)V" :ret
  :void :args
  ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Dialog;" "showMessage" "Landroid/os/Message;"
      (if
        (dex-if-nez listener)
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Dialog;" "listeners" "Landroid/os/Handler;")
          "Landroid/os/Handler;"
          "obtainMessage"
          "(ILjava/lang/Object;)Landroid/os/Message;"
          (dex-sget "Landroid/app/Dialog;" "SHOW" "I")
          listener)
        0))))
(defjava "Landroid/app/Dialog;" "setCancelMessage" "(Landroid/os/Message;)V" :ret :void :args
  ((msg :jobject))
  :access (:public)
  (block method (dex-iput-object this "Landroid/app/Dialog;" "cancelMessage" "Landroid/os/Message;" msg)))
(defjava "Landroid/app/Dialog;" "setOnKeyListener" "(Landroid/content/DialogInterface$OnKeyListener;)V" :ret
  :void :args
  ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Dialog;" "onKey" "Landroid/content/DialogInterface$OnKeyListener;"
      listener)))
(defjava "Landroid/app/Dialog;" "setDismissMessage" "(Landroid/os/Message;)V" :ret :void :args
  ((msg :jobject))
  :access (:public)
  (block method (dex-iput-object this "Landroid/app/Dialog;" "dismissMessage" "Landroid/os/Message;" msg)))
(defjava "Landroid/app/Dialog;" "requestWindowFeature" "(I)Z" :ret :jboolean :args
  ((feature-id :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "requestFeature"
        "(I)Z"
        feature-id))))
(defjava "Landroid/app/Dialog;" "create" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/app/Dialog;" "created" "Z")))
      (progn
        (dex-iput-boolean this "Landroid/app/Dialog;" "created" "Z" 1)
        (dex-invoke-virtual this "Landroid/app/Dialog;" "onCreate" "(Landroid/os/Bundle;)V" 0)))))
(defjava "Landroid/app/Dialog;" "onCreate" "(Landroid/os/Bundle;)V" :ret :void :args
  ((saved-instance-state :jobject))
  :access (:protected)
  (block method))
(defjava "Landroid/app/Dialog;" "onStart" "()V" :ret :void :args () :access (:protected) (block method))
(defjava "Landroid/app/Dialog;" "onStop" "()V" :ret :void :args () :access (:protected) (block method))
(defjava "Landroid/app/Dialog;" "onSaveInstanceState" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/Dialog;" "onRestoreInstanceState" "(Landroid/os/Bundle;)V" :ret :void :args
  ((saved-instance-state :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Dialog;" "show" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/app/Dialog;" "showing" "Z"))
      (progn
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
            "Landroid/view/Window;"
            "getDecorView"
            "()Landroid/view/View;")
          "Landroid/view/View;"
          "setVisibility"
          "(I)V"
          (dex-sget "Landroid/view/View;" "VISIBLE" "I"))
        (return-from method)))
    (dex-invoke-virtual this "Landroid/app/Dialog;" "create" "()V")
    (dex-invoke-virtual this "Landroid/app/Dialog;" "onStart" "()V")
    (dex-invoke-interface
      (dex-iget-object this "Landroid/app/Dialog;" "windowManager" "Landroid/view/WindowManager;")
      "Landroid/view/WindowManager;"
      "addView"
      "(Landroid/view/View;Landroid/view/ViewGroup$LayoutParams;)V"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "getDecorView"
        "()Landroid/view/View;")
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "getAttributes"
        "()Landroid/view/WindowManager$LayoutParams;"))
    (dex-iput-boolean this "Landroid/app/Dialog;" "showing" "Z" 1)
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Dialog;" "showMessage" "Landroid/os/Message;"))
      (dex-invoke-virtual
        (dex-invoke-static "Landroid/os/Message;" "obtain" "(Landroid/os/Message;)Landroid/os/Message;"
          (dex-iget-object this "Landroid/app/Dialog;" "showMessage" "Landroid/os/Message;"))
        "Landroid/os/Message;"
        "sendToTarget"
        "()V"))))
(defjava "Landroid/app/Dialog;" "hide" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "getDecorView"
        "()Landroid/view/View;")
      "Landroid/view/View;"
      "setVisibility"
      "(I)V"
      (dex-sget "Landroid/view/View;" "GONE" "I"))))
(defjava "Landroid/app/Dialog;" "dismiss" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/app/Dialog;" "showing" "Z")))
      (return-from method))
    (dex-invoke-interface
      (dex-iget-object this "Landroid/app/Dialog;" "windowManager" "Landroid/view/WindowManager;")
      "Landroid/view/WindowManager;"
      "removeViewImmediate"
      "(Landroid/view/View;)V"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "getDecorView"
        "()Landroid/view/View;"))
    (dex-iput-boolean this "Landroid/app/Dialog;" "showing" "Z" 0)
    (dex-invoke-virtual this "Landroid/app/Dialog;" "onStop" "()V")
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Dialog;" "dismissMessage" "Landroid/os/Message;"))
      (dex-invoke-virtual
        (dex-invoke-static "Landroid/os/Message;" "obtain" "(Landroid/os/Message;)Landroid/os/Message;"
          (dex-iget-object this "Landroid/app/Dialog;" "dismissMessage" "Landroid/os/Message;"))
        "Landroid/os/Message;"
        "sendToTarget"
        "()V"))))
(defjava "Landroid/app/Dialog;" "cancel" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Dialog;" "cancelMessage" "Landroid/os/Message;"))
      (dex-invoke-virtual
        (dex-invoke-static "Landroid/os/Message;" "obtain" "(Landroid/os/Message;)Landroid/os/Message;"
          (dex-iget-object this "Landroid/app/Dialog;" "cancelMessage" "Landroid/os/Message;"))
        "Landroid/os/Message;"
        "sendToTarget"
        "()V"))
    (dex-invoke-virtual this "Landroid/app/Dialog;" "dismiss" "()V")))
(defjava "Landroid/app/Dialog;" "onBackPressed" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/app/Dialog;" "cancelable" "Z"))
      (dex-invoke-virtual this "Landroid/app/Dialog;" "cancel" "()V"))))
(defjava "Landroid/app/Dialog;" "onTouchEvent" "(Landroid/view/MotionEvent;)Z" :ret :jboolean :args
  ((event :jobject))
  :access (:public)
  (block method
    (when
      (and
        (and
          (dex-if-nez (dex-iget-boolean this "Landroid/app/Dialog;" "cancelable" "Z"))
          (dex-if-nez (dex-iget-boolean this "Landroid/app/Dialog;" "canceledOnTouchOutside" "Z")))
        (dex-if-eq
          (dex-invoke-virtual event "Landroid/view/MotionEvent;" "getAction" "()I")
          (dex-sget "Landroid/view/MotionEvent;" "ACTION_UP" "I")))
      (let
        ((d (dex-invoke-virtual (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;") "Landroid/view/Window;" "getDecorView" "()Landroid/view/View;")))
        (when
          (or
            (or
              (or
                (dex-if-ltz
                  (dex-cmpg-float
                    (dex-invoke-virtual event "Landroid/view/MotionEvent;" "getX" "()F")
                    (dex-int-to-float 0)))
                (dex-if-ltz
                  (dex-cmpg-float
                    (dex-invoke-virtual event "Landroid/view/MotionEvent;" "getY" "()F")
                    (dex-int-to-float 0))))
              (dex-if-gez
                (dex-cmpl-float
                  (dex-invoke-virtual event "Landroid/view/MotionEvent;" "getX" "()F")
                  (dex-int-to-float (dex-invoke-virtual d "Landroid/view/View;" "getWidth" "()I")))))
            (dex-if-gez
              (dex-cmpl-float
                (dex-invoke-virtual event "Landroid/view/MotionEvent;" "getY" "()F")
                (dex-int-to-float (dex-invoke-virtual d "Landroid/view/View;" "getHeight" "()I")))))
          (progn (dex-invoke-virtual this "Landroid/app/Dialog;" "cancel" "()V") (return-from method 1)))))
    (return-from method 0)))
(defjava "Landroid/app/Dialog;" "dispatchTouchEvent" "(Landroid/view/MotionEvent;)Z" :ret :jboolean :args
  ((ev :jobject))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (or
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
              "Landroid/view/Window;"
              "superDispatchTouchEvent"
              "(Landroid/view/MotionEvent;)Z"
              ev))
          (dex-if-nez
            (dex-invoke-virtual this "Landroid/app/Dialog;" "onTouchEvent" "(Landroid/view/MotionEvent;)Z" ev)))))))
(defjava "Landroid/app/Dialog;" "dispatchKeyEvent" "(Landroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((event :jobject))
  :access (:public)
  (block method
    (when
      (and
        (dex-if-nez
          (dex-iget-object this "Landroid/app/Dialog;" "onKey"
            "Landroid/content/DialogInterface$OnKeyListener;"))
        (dex-if-nez
          (dex-invoke-interface
            (dex-iget-object this "Landroid/app/Dialog;" "onKey"
              "Landroid/content/DialogInterface$OnKeyListener;")
            "Landroid/content/DialogInterface$OnKeyListener;"
            "onKey"
            "(Landroid/content/DialogInterface;ILandroid/view/KeyEvent;)Z"
            this
            (dex-invoke-virtual event "Landroid/view/KeyEvent;" "getKeyCode" "()I")
            event)))
      (return-from method 1))
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
          "Landroid/view/Window;"
          "superDispatchKeyEvent"
          "(Landroid/view/KeyEvent;)Z"
          event))
      (return-from method 1))
    (return-from method
      (dex-invoke-virtual event "Landroid/view/KeyEvent;" "dispatch"
        "(Landroid/view/KeyEvent$Callback;Landroid/view/KeyEvent$DispatcherState;Ljava/lang/Object;)Z"
        this
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
            "Landroid/view/Window;"
            "getDecorView"
            "()Landroid/view/View;")
          "Landroid/view/View;"
          "getKeyDispatcherState"
          "()Landroid/view/KeyEvent$DispatcherState;")
        this))))
(defjava "Landroid/app/Dialog;" "dispatchKeyShortcutEvent" "(Landroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((event :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "superDispatchKeyShortcutEvent"
        "(Landroid/view/KeyEvent;)Z"
        event))))
(defjava "Landroid/app/Dialog;" "dispatchTrackballEvent" "(Landroid/view/MotionEvent;)Z" :ret :jboolean :args
  ((ev :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "dispatchGenericMotionEvent" "(Landroid/view/MotionEvent;)Z" :ret :jboolean
  :args ((ev :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Dialog;" "window" "Landroid/view/Window;")
        "Landroid/view/Window;"
        "superDispatchGenericMotionEvent"
        "(Landroid/view/MotionEvent;)Z"
        ev))))
(defjava "Landroid/app/Dialog;" "dispatchPopulateAccessibilityEvent"
  "(Landroid/view/accessibility/AccessibilityEvent;)Z"
  :ret :jboolean
  :args ((event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onKeyDown" "(ILandroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((key-code :jint) (event :jobject))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_BACK" "I"))
        (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_ESCAPE" "I")))
      (progn
        (dex-invoke-virtual event "Landroid/view/KeyEvent;" "startTracking" "()V")
        (return-from method 1)))
    (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onKeyLongPress" "(ILandroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((key-code :jint) (event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onKeyUp" "(ILandroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((key-code :jint) (event :jobject))
  :access (:public)
  (block method
    (when
      (and
        (or
          (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_BACK" "I"))
          (dex-if-eq key-code (dex-sget "Landroid/view/KeyEvent;" "KEYCODE_ESCAPE" "I")))
        (not (dex-if-nez (dex-invoke-virtual event "Landroid/view/KeyEvent;" "isCanceled" "()Z"))))
      (progn
        (dex-invoke-virtual
          (dex-check-cast "Landroid/window/OnBackInvokedDispatcher$Default;"
            (dex-invoke-virtual this "Landroid/app/Dialog;" "getOnBackInvokedDispatcher"
              "()Landroid/window/OnBackInvokedDispatcher;"))
          "Landroid/window/OnBackInvokedDispatcher$Default;"
          "invoke"
          "()Z")
        (return-from method 1)))
    (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onKeyMultiple" "(IILandroid/view/KeyEvent;)Z" :ret :jboolean :args
  ((key-code :jint) (repeat-count :jint) (event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onCreatePanelView" "(I)Landroid/view/View;" :ret :jobject :args
  ((feature-id :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onCreatePanelMenu" "(ILandroid/view/Menu;)Z" :ret :jboolean :args
  ((feature-id :jint) (menu :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onPreparePanel" "(ILandroid/view/View;Landroid/view/Menu;)Z" :ret :jboolean
  :args ((feature-id :jint) (view :jobject) (menu :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onMenuOpened" "(ILandroid/view/Menu;)Z" :ret :jboolean :args
  ((feature-id :jint) (menu :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onMenuItemSelected" "(ILandroid/view/MenuItem;)Z" :ret :jboolean :args
  ((feature-id :jint) (item :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onWindowAttributesChanged" "(Landroid/view/WindowManager$LayoutParams;)V" :ret
  :void :args
  ((params :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Dialog;" "onContentChanged" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Dialog;" "onWindowFocusChanged" "(Z)V" :ret :void :args
  ((has-focus :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Dialog;" "onAttachedToWindow" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Dialog;" "onDetachedFromWindow" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Dialog;" "onPanelClosed" "(ILandroid/view/Menu;)V" :ret :void :args
  ((feature-id :jint) (menu :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Dialog;" "onSearchRequested" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onSearchRequested" "(Landroid/view/SearchEvent;)Z" :ret :jboolean :args
  ((search-event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onWindowStartingActionMode"
  "(Landroid/view/ActionMode$Callback;)Landroid/view/ActionMode;"
  :ret :jobject
  :args ((callback :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onWindowStartingActionMode"
  "(Landroid/view/ActionMode$Callback;I)Landroid/view/ActionMode;"
  :ret :jobject
  :args ((callback :jobject) (type :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Dialog;" "onActionModeStarted" "(Landroid/view/ActionMode;)V" :ret :void :args
  ((mode :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Dialog;" "onActionModeFinished" "(Landroid/view/ActionMode;)V" :ret :void :args
  ((mode :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/app/Dialog$1;" :super "Landroid/os/Handler;" :source "android/app/Dialog.java")
(defjava-field "Landroid/app/Dialog$1;" "this$0" "Landroid/app/Dialog;" :type :jobject :access
  (:final :synthetic))
(defjava "Landroid/app/Dialog$1;" "<init>" "(Landroid/app/Dialog;Landroid/os/Looper;)V" :ret :void :args
  ((%outer :jobject) (looper :jobject))
  :access (:constructor)
  (block method
    (dex-iput-object this "Landroid/app/Dialog$1;" "this$0" "Landroid/app/Dialog;" %outer)
    (dex-invoke-direct this "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V" looper)))
(defjava "Landroid/app/Dialog$1;" "handleMessage" "(Landroid/os/Message;)V" :ret :void :args
  ((msg :jobject))
  :access (:public)
  (block method
    (block break-1
      (let
        ((%switch-2 (dex-iget msg "Landroid/os/Message;" "what" "I")))
        (tagbody
          (dex-sparse-switch %switch-2 ((67) case-3) ((68) case-4) ((69) case-5) (:default case-6))
          case-3
          (dex-invoke-interface
            (dex-check-cast "Landroid/content/DialogInterface$OnDismissListener;"
              (dex-iget-object msg "Landroid/os/Message;" "obj" "Ljava/lang/Object;"))
            "Landroid/content/DialogInterface$OnDismissListener;"
            "onDismiss"
            "(Landroid/content/DialogInterface;)V"
            (dex-iget-object this "Landroid/app/Dialog$1;" "this$0" "Landroid/app/Dialog;"))
          (return-from break-1)
          case-4
          (dex-invoke-interface
            (dex-check-cast "Landroid/content/DialogInterface$OnCancelListener;"
              (dex-iget-object msg "Landroid/os/Message;" "obj" "Ljava/lang/Object;"))
            "Landroid/content/DialogInterface$OnCancelListener;"
            "onCancel"
            "(Landroid/content/DialogInterface;)V"
            (dex-iget-object this "Landroid/app/Dialog$1;" "this$0" "Landroid/app/Dialog;"))
          (return-from break-1)
          case-5
          (dex-invoke-interface
            (dex-check-cast "Landroid/content/DialogInterface$OnShowListener;"
              (dex-iget-object msg "Landroid/os/Message;" "obj" "Ljava/lang/Object;"))
            "Landroid/content/DialogInterface$OnShowListener;"
            "onShow"
            "(Landroid/content/DialogInterface;)V"
            (dex-iget-object this "Landroid/app/Dialog$1;" "this$0" "Landroid/app/Dialog;"))
          (return-from break-1)
          case-6
          (return-from break-1))))))
(defjava-class "Landroid/app/DialogFragment;" :super "Landroid/app/Fragment;" :interfaces
  ("Landroid/content/DialogInterface$OnCancelListener;" "Landroid/content/DialogInterface$OnDismissListener;")
  :access (:public)
  :source "android/app/DialogFragment.java")
(defjava-field "Landroid/app/DialogFragment;" "STYLE_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/DialogFragment;" "STYLE_NO_TITLE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/DialogFragment;" "STYLE_NO_FRAME" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/DialogFragment;" "STYLE_NO_INPUT" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/DialogFragment;" "theme" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/DialogFragment;" "cancelable" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/DialogFragment;" "showsDialog" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/DialogFragment;" "dismissed" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/DialogFragment;" "destroyed" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;" :type :jobject :access
  (:private))
(defjava "Landroid/app/DialogFragment;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Fragment;" "<init>" "()V")
    (dex-iput-boolean this "Landroid/app/DialogFragment;" "cancelable" "Z" 1)
    (dex-iput-boolean this "Landroid/app/DialogFragment;" "showsDialog" "Z" 1)
    (dex-iput-boolean this "Landroid/app/DialogFragment;" "dismissed" "Z" 1)))
(defjava "Landroid/app/DialogFragment;" "setStyle" "(II)V" :ret :void :args
  ((style :jint) (theme :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/app/DialogFragment;" "theme" "I" theme)))
(defjava "Landroid/app/DialogFragment;" "getTheme" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/DialogFragment;" "theme" "I"))))
(defjava "Landroid/app/DialogFragment;" "setCancelable" "(Z)V" :ret :void :args
  ((cancelable :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/DialogFragment;" "cancelable" "Z" cancelable)
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;")
        "Landroid/app/Dialog;"
        "setCancelable"
        "(Z)V"
        cancelable))))
(defjava "Landroid/app/DialogFragment;" "isCancelable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/DialogFragment;" "cancelable" "Z"))))
(defjava "Landroid/app/DialogFragment;" "setShowsDialog" "(Z)V" :ret :void :args
  ((shows-dialog :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/DialogFragment;" "showsDialog" "Z" shows-dialog)))
(defjava "Landroid/app/DialogFragment;" "getShowsDialog" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/DialogFragment;" "showsDialog" "Z"))))
(defjava "Landroid/app/DialogFragment;" "getDialog" "()Landroid/app/Dialog;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;"))))
(defjava "Landroid/app/DialogFragment;" "onCreateDialog" "(Landroid/os/Bundle;)Landroid/app/Dialog;" :ret
  :jobject :args
  ((saved-instance-state :jobject))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/Dialog;")))
        (dex-invoke-direct %new-1 "Landroid/app/Dialog;" "<init>" "(Landroid/content/Context;I)V"
          (dex-invoke-virtual this "Landroid/app/DialogFragment;" "getActivity" "()Landroid/app/Activity;")
          (dex-invoke-virtual this "Landroid/app/DialogFragment;" "getTheme" "()I"))
        %new-1))))
(defjava "Landroid/app/DialogFragment;" "show" "(Landroid/app/FragmentManager;Ljava/lang/String;)V" :ret :void
  :args ((manager :jobject) (tag :jstring))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/DialogFragment;" "dismissed" "Z" 0)
    (dex-invoke-virtual
      (dex-invoke-virtual
        (dex-invoke-virtual manager "Landroid/app/FragmentManager;" "beginTransaction"
          "()Landroid/app/FragmentTransaction;")
        "Landroid/app/FragmentTransaction;"
        "add"
        "(Landroid/app/Fragment;Ljava/lang/String;)Landroid/app/FragmentTransaction;"
        this
        tag)
      "Landroid/app/FragmentTransaction;"
      "commit"
      "()I")))
(defjava "Landroid/app/DialogFragment;" "show" "(Landroid/app/FragmentTransaction;Ljava/lang/String;)I" :ret
  :jint :args
  ((transaction :jobject) (tag :jstring))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/DialogFragment;" "dismissed" "Z" 0)
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual transaction "Landroid/app/FragmentTransaction;" "add"
          "(Landroid/app/Fragment;Ljava/lang/String;)Landroid/app/FragmentTransaction;"
          this
          tag)
        "Landroid/app/FragmentTransaction;"
        "commit"
        "()I"))))
(defjava "Landroid/app/DialogFragment;" "dismiss" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-direct this "Landroid/app/DialogFragment;" "dismissInternal" "()V")))
(defjava "Landroid/app/DialogFragment;" "dismissAllowingStateLoss" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-direct this "Landroid/app/DialogFragment;" "dismissInternal" "()V")))
(defjava "Landroid/app/DialogFragment;" "dismissInternal" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/app/DialogFragment;" "dismissed" "Z"))
      (return-from method))
    (dex-iput-boolean this "Landroid/app/DialogFragment;" "dismissed" "Z" 1)
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;")
        "Landroid/app/Dialog;"
        "dismiss"
        "()V"))
    (let
      ((m (dex-invoke-virtual this "Landroid/app/DialogFragment;" "getFragmentManager" "()Landroid/app/FragmentManager;")))
      (when
        (dex-if-nez m)
        (dex-invoke-virtual m "Landroid/app/FragmentManager;" "remove" "(Landroid/app/Fragment;)V" this)))))
(defjava "Landroid/app/DialogFragment;" "onActivityCreated" "(Landroid/os/Bundle;)V" :ret :void :args
  ((saved-instance-state :jobject))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/app/Fragment;" "onActivityCreated" "(Landroid/os/Bundle;)V"
      saved-instance-state)
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/app/DialogFragment;" "showsDialog" "Z")))
      (return-from method))
    (dex-iput-boolean this "Landroid/app/DialogFragment;" "destroyed" "Z" 0)
    (dex-iput-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;"
      (dex-invoke-virtual this "Landroid/app/DialogFragment;" "onCreateDialog"
        "(Landroid/os/Bundle;)Landroid/app/Dialog;"
        saved-instance-state))
    (let
      ((view (dex-invoke-virtual this "Landroid/app/DialogFragment;" "getView" "()Landroid/view/View;")))
      (when
        (dex-if-nez view)
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;")
          "Landroid/app/Dialog;"
          "setContentView"
          "(Landroid/view/View;)V"
          view))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;")
        "Landroid/app/Dialog;"
        "setOwnerActivity"
        "(Landroid/app/Activity;)V"
        (dex-invoke-virtual this "Landroid/app/DialogFragment;" "getActivity" "()Landroid/app/Activity;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;")
        "Landroid/app/Dialog;"
        "setCancelable"
        "(Z)V"
        (dex-iget-boolean this "Landroid/app/DialogFragment;" "cancelable" "Z"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;")
        "Landroid/app/Dialog;"
        "setOnCancelListener"
        "(Landroid/content/DialogInterface$OnCancelListener;)V"
        this)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;")
        "Landroid/app/Dialog;"
        "setOnDismissListener"
        "(Landroid/content/DialogInterface$OnDismissListener;)V"
        this))))
(defjava "Landroid/app/DialogFragment;" "onStart" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/app/Fragment;" "onStart" "()V")
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;")
        "Landroid/app/Dialog;"
        "show"
        "()V"))))
(defjava "Landroid/app/DialogFragment;" "onStop" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/app/Fragment;" "onStop" "()V")
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;")
        "Landroid/app/Dialog;"
        "hide"
        "()V"))))
(defjava "Landroid/app/DialogFragment;" "onCreate" "(Landroid/os/Bundle;)V" :ret :void :args
  ((saved-instance-state :jobject))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/app/Fragment;" "onCreate" "(Landroid/os/Bundle;)V" saved-instance-state)))
(defjava "Landroid/app/DialogFragment;" "onDestroy" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;"))
      (progn
        (dex-iput-boolean this "Landroid/app/DialogFragment;" "destroyed" "Z" 1)
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;")
          "Landroid/app/Dialog;"
          "dismiss"
          "()V")
        (dex-iput-object this "Landroid/app/DialogFragment;" "dialog" "Landroid/app/Dialog;" 0)))
    (dex-invoke-super this "Landroid/app/Fragment;" "onDestroy" "()V")))
(defjava "Landroid/app/DialogFragment;" "onDetach" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/app/Fragment;" "onDetach" "()V")
    (dex-iput-boolean this "Landroid/app/DialogFragment;" "dismissed" "Z" 1)))
(defjava "Landroid/app/DialogFragment;" "onCancel" "(Landroid/content/DialogInterface;)V" :ret :void :args
  ((dialog :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/DialogFragment;" "onDismiss" "(Landroid/content/DialogInterface;)V" :ret :void :args
  ((dialog :jobject))
  :access (:public)
  (block method
    (when
      (not (dex-if-nez (dex-iget-boolean this "Landroid/app/DialogFragment;" "destroyed" "Z")))
      (dex-invoke-direct this "Landroid/app/DialogFragment;" "dismissInternal" "()V"))))
(defjava-class "Landroid/app/DownloadManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/DownloadManager.java")
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_ID" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "_id"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_TITLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "title"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_DESCRIPTION" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "description"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_URI" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "uri"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_MEDIA_TYPE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "media_type"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_TOTAL_SIZE_BYTES" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "total_size"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_LOCAL_URI" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "local_uri"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_STATUS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "status"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_REASON" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "reason"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_BYTES_DOWNLOADED_SO_FAR" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "bytes_so_far"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_LAST_MODIFIED_TIMESTAMP" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "last_modified_timestamp"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_MEDIAPROVIDER_URI" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "mediaprovider_uri"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMN_LOCAL_FILENAME" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "local_filename"))
(defjava-field "Landroid/app/DownloadManager;" "STATUS_PENDING" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/DownloadManager;" "STATUS_RUNNING" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/DownloadManager;" "STATUS_PAUSED" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/DownloadManager;" "STATUS_SUCCESSFUL" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/app/DownloadManager;" "STATUS_FAILED" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/app/DownloadManager;" "ERROR_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 1000)
(defjava-field "Landroid/app/DownloadManager;" "ERROR_FILE_ERROR" "I" :type :jint :access
  (:public :static :final)
  :value 1001)
(defjava-field "Landroid/app/DownloadManager;" "ERROR_UNHANDLED_HTTP_CODE" "I" :type :jint :access
  (:public :static :final)
  :value 1002)
(defjava-field "Landroid/app/DownloadManager;" "ERROR_HTTP_DATA_ERROR" "I" :type :jint :access
  (:public :static :final)
  :value 1004)
(defjava-field "Landroid/app/DownloadManager;" "ERROR_TOO_MANY_REDIRECTS" "I" :type :jint :access
  (:public :static :final)
  :value 1005)
(defjava-field "Landroid/app/DownloadManager;" "ERROR_INSUFFICIENT_SPACE" "I" :type :jint :access
  (:public :static :final)
  :value 1006)
(defjava-field "Landroid/app/DownloadManager;" "ERROR_DEVICE_NOT_FOUND" "I" :type :jint :access
  (:public :static :final)
  :value 1007)
(defjava-field "Landroid/app/DownloadManager;" "ERROR_CANNOT_RESUME" "I" :type :jint :access
  (:public :static :final)
  :value 1008)
(defjava-field "Landroid/app/DownloadManager;" "ERROR_FILE_ALREADY_EXISTS" "I" :type :jint :access
  (:public :static :final)
  :value 1009)
(defjava-field "Landroid/app/DownloadManager;" "PAUSED_WAITING_TO_RETRY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/DownloadManager;" "PAUSED_WAITING_FOR_NETWORK" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/DownloadManager;" "PAUSED_QUEUED_FOR_WIFI" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/DownloadManager;" "PAUSED_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/DownloadManager;" "ACTION_DOWNLOAD_COMPLETE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.action.DOWNLOAD_COMPLETE"))
(defjava-field "Landroid/app/DownloadManager;" "ACTION_NOTIFICATION_CLICKED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.intent.action.DOWNLOAD_NOTIFICATION_CLICKED"))
(defjava-field "Landroid/app/DownloadManager;" "ACTION_VIEW_DOWNLOADS" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.intent.action.VIEW_DOWNLOADS"))
(defjava-field "Landroid/app/DownloadManager;" "EXTRA_DOWNLOAD_ID" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "extra_download_id"))
(defjava-field "Landroid/app/DownloadManager;" "EXTRA_NOTIFICATION_CLICK_DOWNLOAD_IDS" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "extra_click_download_ids"))
(defjava-field "Landroid/app/DownloadManager;" "INTENT_EXTRAS_SORT_BY_SIZE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.app.DownloadManager.extra_sortBySize"))
(defjava-field "Landroid/app/DownloadManager;" "COLUMNS" "[Ljava/lang/String;" :type :jarray :access
  (:private :static :final))
(defjava-field "Landroid/app/DownloadManager;" "downloads" "Ljava/util/LinkedHashMap;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/app/DownloadManager;" "nextId" "J" :type :jlong :access (:private :static))
(defjava "Landroid/app/DownloadManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/DownloadManager;" "enqueue" "(Landroid/app/DownloadManager$Request;)J" :ret :jlong :args
  ((request :jobject))
  :access (:public)
  (block method
    (let
      ((id 0))
      (let
        ((%monitor-1 (dex-sget-object "Landroid/app/DownloadManager;" "downloads" "Ljava/util/LinkedHashMap;")))
        (dex-monitor-enter %monitor-1)
        (unwind-protect
          (progn
            (setq id
              (let*
                ((%old-2 (dex-sget-wide "Landroid/app/DownloadManager;" "nextId" "J"))
                  (%new-3 (dex-add-long %old-2 1)))
                (dex-sput-wide "Landroid/app/DownloadManager;" "nextId" "J" %new-3)
                %old-2))
            (dex-check-cast "[Ljava/lang/Object;"
              (dex-invoke-virtual
                (dex-sget-object "Landroid/app/DownloadManager;" "downloads" "Ljava/util/LinkedHashMap;")
                "Ljava/util/LinkedHashMap;"
                "put"
                "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" id)
                (let
                  ((%array-4 (dex-new-array "[Ljava/lang/Object;" 12)))
                  (dex-aput-object %array-4 0
                    (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" id))
                  (dex-aput-object %array-4 1
                    (if
                      (dex-if-nez
                        (dex-iget-object request "Landroid/app/DownloadManager$Request;" "title"
                          "Ljava/lang/CharSequence;"))
                      (dex-invoke-interface
                        (dex-iget-object request "Landroid/app/DownloadManager$Request;" "title"
                          "Ljava/lang/CharSequence;")
                        "Ljava/lang/CharSequence;"
                        "toString"
                        "()Ljava/lang/String;")
                      0))
                  (dex-aput-object %array-4 2
                    (if
                      (dex-if-nez
                        (dex-iget-object request "Landroid/app/DownloadManager$Request;" "description"
                          "Ljava/lang/CharSequence;"))
                      (dex-invoke-interface
                        (dex-iget-object request "Landroid/app/DownloadManager$Request;" "description"
                          "Ljava/lang/CharSequence;")
                        "Ljava/lang/CharSequence;"
                        "toString"
                        "()Ljava/lang/String;")
                      0))
                  (dex-aput-object %array-4 3
                    (dex-invoke-virtual
                      (dex-iget-object request "Landroid/app/DownloadManager$Request;" "uri"
                        "Landroid/net/Uri;")
                      "Landroid/net/Uri;"
                      "toString"
                      "()Ljava/lang/String;"))
                  (dex-aput-object %array-4 4
                    (dex-iget-object request "Landroid/app/DownloadManager$Request;" "mimeType"
                      "Ljava/lang/String;"))
                  (dex-aput-object %array-4 5
                    (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" -1))
                  (dex-aput-object %array-4 6 0)
                  (dex-aput-object %array-4 7
                    (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
                      (dex-sget "Landroid/app/DownloadManager;" "STATUS_FAILED" "I")))
                  (dex-aput-object %array-4 8
                    (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;"
                      (dex-sget "Landroid/app/DownloadManager;" "ERROR_UNKNOWN" "I")))
                  (dex-aput-object %array-4 9
                    (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" 0))
                  (dex-aput-object %array-4 10
                    (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;"
                      (dex-invoke-static "Ljava/lang/System;" "currentTimeMillis" "()J")))
                  (dex-aput-object %array-4 11 0)
                  %array-4))))
          (dex-monitor-exit %monitor-1)))
      (let
        ((app (dex-invoke-static "Lsnx/android/app/App;" "application" "()Landroid/app/Application;")))
        (when
          (dex-if-nez app)
          (let
            ((done (dex-invoke-virtual (dex-invoke-virtual (let ((%new-5 (dex-new-instance "Landroid/content/Intent;"))) (dex-invoke-direct %new-5 "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;)V" (dex-sget-object "Landroid/app/DownloadManager;" "ACTION_DOWNLOAD_COMPLETE" "Ljava/lang/String;")) %new-5) "Landroid/content/Intent;" "setPackage" "(Ljava/lang/String;)Landroid/content/Intent;" (dex-invoke-virtual app "Landroid/content/Context;" "getPackageName" "()Ljava/lang/String;")) "Landroid/content/Intent;" "putExtra" "(Ljava/lang/String;J)Landroid/content/Intent;" (dex-sget-object "Landroid/app/DownloadManager;" "EXTRA_DOWNLOAD_ID" "Ljava/lang/String;") id)))
            (dex-invoke-virtual
              (let
                ((%new-6 (dex-new-instance "Landroid/os/Handler;")))
                (dex-invoke-direct %new-6 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
                  (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
                %new-6)
              "Landroid/os/Handler;"
              "post"
              "(Ljava/lang/Runnable;)Z"
              (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
                (:invoke-static "Landroid/app/DownloadManager;" "lambda$enqueue$0"
                  "(Landroid/content/Context;Landroid/content/Intent;)V")
                app
                done))))
        (return-from method id)))))
(defjava "Landroid/app/DownloadManager;" "remove" "([J)I" :ret :jint :args
  ((ids :jarray))
  :access (:public :varargs)
  (block method
    (let
      ((n 0))
      (let
        ((%monitor-1 (dex-sget-object "Landroid/app/DownloadManager;" "downloads" "Ljava/util/LinkedHashMap;")))
        (dex-monitor-enter %monitor-1)
        (unwind-protect
          (let
            ((%array-5 ids) (%i-6 0) (id 0))
            (block break-2
              (loop
                (unless (dex-if-lt %i-6 (dex-array-length %array-5)) (return-from break-2))
                (setq id (dex-aget-wide %array-5 %i-6))
                (block continue-3
                  (when
                    (dex-if-nez
                      (dex-check-cast "[Ljava/lang/Object;"
                        (dex-invoke-virtual
                          (dex-sget-object "Landroid/app/DownloadManager;" "downloads"
                            "Ljava/util/LinkedHashMap;")
                          "Ljava/util/LinkedHashMap;"
                          "remove"
                          "(Ljava/lang/Object;)Ljava/lang/Object;"
                          (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" id))))
                    (setq n (dex-add-int n 1))))
                (setq %i-6 (dex-add-int %i-6 1)))))
          (dex-monitor-exit %monitor-1)))
      (return-from method n))))
(defjava "Landroid/app/DownloadManager;" "query"
  "(Landroid/app/DownloadManager$Query;)Landroid/database/Cursor;"
  :ret :jobject
  :args ((query :jobject))
  :access (:public)
  (block method
    (let
      ((c (let ((%new-1 (dex-new-instance "Landroid/database/MatrixCursor;"))) (dex-invoke-direct %new-1 "Landroid/database/MatrixCursor;" "<init>" "([Ljava/lang/String;)V" (dex-sget-object "Landroid/app/DownloadManager;" "COLUMNS" "[Ljava/lang/String;")) %new-1)))
      (let
        ((%monitor-2 (dex-sget-object "Landroid/app/DownloadManager;" "downloads" "Ljava/util/LinkedHashMap;")))
        (dex-monitor-enter %monitor-2)
        (unwind-protect
          (let
            ((%iterator-5 (dex-invoke-interface (dex-invoke-virtual (dex-sget-object "Landroid/app/DownloadManager;" "downloads" "Ljava/util/LinkedHashMap;") "Ljava/util/LinkedHashMap;" "values" "()Ljava/util/Collection;") "Ljava/util/Collection;" "iterator" "()Ljava/util/Iterator;"))
              (row 0))
            (block break-3
              (loop
                (unless
                  (dex-if-nez (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
                  (return-from break-3))
                (setq row
                  (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                (block continue-4
                  (when
                    (dex-if-nez
                      (dex-invoke-virtual query "Landroid/app/DownloadManager$Query;" "matches"
                        "([Ljava/lang/Object;)Z"
                        row))
                    (dex-invoke-virtual c "Landroid/database/MatrixCursor;" "addRow" "([Ljava/lang/Object;)V"
                      row))))))
          (dex-monitor-exit %monitor-2)))
      (return-from method c))))
(defjava "Landroid/app/DownloadManager;" "getUriForDownloadedFile" "(J)Landroid/net/Uri;" :ret :jobject :args
  ((id :jlong))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/DownloadManager;" "getMimeTypeForDownloadedFile" "(J)Ljava/lang/String;" :ret :jstring
  :args ((id :jlong))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/DownloadManager;" "openDownloadedFile" "(J)Landroid/os/ParcelFileDescriptor;" :ret
  :jobject :args
  ((id :jlong))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/io/FileNotFoundException;")))
        (dex-invoke-direct %new-2 "Ljava/io/FileNotFoundException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "No file found for download "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(J)Ljava/lang/StringBuilder;"
              id)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/app/DownloadManager;" "getMaxBytesOverMobile" "(Landroid/content/Context;)Ljava/lang/Long;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/app/DownloadManager;" "getRecommendedMaxBytesOverMobile"
  "(Landroid/content/Context;)Ljava/lang/Long;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/app/DownloadManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/app/DownloadManager;" "COLUMNS" "[Ljava/lang/String;"
      (let
        ((%array-1 (dex-new-array "[Ljava/lang/String;" 12)))
        (dex-aput-object %array-1 0
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_ID" "Ljava/lang/String;"))
        (dex-aput-object %array-1 1
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_TITLE" "Ljava/lang/String;"))
        (dex-aput-object %array-1 2
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_DESCRIPTION" "Ljava/lang/String;"))
        (dex-aput-object %array-1 3
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_URI" "Ljava/lang/String;"))
        (dex-aput-object %array-1 4
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_MEDIA_TYPE" "Ljava/lang/String;"))
        (dex-aput-object %array-1 5
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_TOTAL_SIZE_BYTES" "Ljava/lang/String;"))
        (dex-aput-object %array-1 6
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_LOCAL_URI" "Ljava/lang/String;"))
        (dex-aput-object %array-1 7
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_STATUS" "Ljava/lang/String;"))
        (dex-aput-object %array-1 8
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_REASON" "Ljava/lang/String;"))
        (dex-aput-object %array-1 9
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_BYTES_DOWNLOADED_SO_FAR"
            "Ljava/lang/String;"))
        (dex-aput-object %array-1 10
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_LAST_MODIFIED_TIMESTAMP"
            "Ljava/lang/String;"))
        (dex-aput-object %array-1 11
          (dex-sget-object "Landroid/app/DownloadManager;" "COLUMN_MEDIAPROVIDER_URI" "Ljava/lang/String;"))
        %array-1))
    (dex-sput-object "Landroid/app/DownloadManager;" "downloads" "Ljava/util/LinkedHashMap;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-2 "Ljava/util/LinkedHashMap;" "<init>" "()V")
        %new-2))
    (dex-sput-wide "Landroid/app/DownloadManager;" "nextId" "J" (dex-int-to-long 1))))
(defjava "Landroid/app/DownloadManager;" "lambda$enqueue$0"
  "(Landroid/content/Context;Landroid/content/Intent;)V"
  :ret :void
  :args ((app :jobject) (done :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual app "Landroid/content/Context;" "sendBroadcast" "(Landroid/content/Intent;)V" done)))
(defjava-class "Landroid/app/DownloadManager$Request;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/DownloadManager.java"
  :outer "Landroid/app/DownloadManager;")
(defjava-field "Landroid/app/DownloadManager$Request;" "NETWORK_MOBILE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/DownloadManager$Request;" "NETWORK_WIFI" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/DownloadManager$Request;" "VISIBILITY_VISIBLE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/DownloadManager$Request;" "VISIBILITY_VISIBLE_NOTIFY_COMPLETED" "I" :type :jint
  :access (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/DownloadManager$Request;" "VISIBILITY_HIDDEN" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/DownloadManager$Request;" "VISIBILITY_VISIBLE_NOTIFY_ONLY_COMPLETION" "I" :type
  :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/DownloadManager$Request;" "uri" "Landroid/net/Uri;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/DownloadManager$Request;" "title" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private))
(defjava-field "Landroid/app/DownloadManager$Request;" "description" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private))
(defjava-field "Landroid/app/DownloadManager$Request;" "mimeType" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava "Landroid/app/DownloadManager$Request;" "<init>" "(Landroid/net/Uri;)V" :ret :void :args
  ((uri :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (when
      (dex-if-eqz uri)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "()V")
          %new-1)))
    (let
      ((scheme (dex-invoke-virtual uri "Landroid/net/Uri;" "getScheme" "()Ljava/lang/String;")))
      (when
        (or
          (dex-if-eqz scheme)
          (not
            (or
              (dex-if-nez
                (dex-invoke-virtual scheme "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                  (dex-const-string "http")))
              (dex-if-nez
                (dex-invoke-virtual scheme "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                  (dex-const-string "https"))))))
        (dex-throw
          (let
            ((%new-3 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
            (dex-invoke-direct %new-3 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Can only download HTTP/HTTPS URIs: "))
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  uri)
                (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-3)))
      (dex-iput-object this "Landroid/app/DownloadManager$Request;" "uri" "Landroid/net/Uri;" uri))))
(defjava "Landroid/app/DownloadManager$Request;" "setTitle"
  "(Ljava/lang/CharSequence;)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((title :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/DownloadManager$Request;" "title" "Ljava/lang/CharSequence;" title)
    (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setDescription"
  "(Ljava/lang/CharSequence;)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((description :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/DownloadManager$Request;" "description" "Ljava/lang/CharSequence;"
      description)
    (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setMimeType"
  "(Ljava/lang/String;)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((mime-type :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/DownloadManager$Request;" "mimeType" "Ljava/lang/String;" mime-type)
    (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "addRequestHeader"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((header :jstring) (value :jstring))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setDestinationUri"
  "(Landroid/net/Uri;)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((uri :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setDestinationInExternalFilesDir"
  "(Landroid/content/Context;Ljava/lang/String;Ljava/lang/String;)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((context :jobject) (dir-type :jstring) (sub-path :jstring))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setDestinationInExternalPublicDir"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((dir-type :jstring) (sub-path :jstring))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setNotificationVisibility"
  "(I)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((visibility :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setShowRunningNotification"
  "(Z)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((show :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setAllowedNetworkTypes"
  "(I)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((flags :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setAllowedOverMetered"
  "(Z)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((allow :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setAllowedOverRoaming"
  "(Z)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((allowed :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setRequiresCharging"
  "(Z)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((requires-charging :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setRequiresDeviceIdle"
  "(Z)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((requires-device-idle :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "setVisibleInDownloadsUi"
  "(Z)Landroid/app/DownloadManager$Request;"
  :ret :jobject
  :args ((is-visible :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/DownloadManager$Request;" "allowScanningByMediaScanner" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/app/DownloadManager$Query;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/DownloadManager.java"
  :outer "Landroid/app/DownloadManager;")
(defjava-field "Landroid/app/DownloadManager$Query;" "ids" "[J" :type :jarray :access (:private))
(defjava-field "Landroid/app/DownloadManager$Query;" "statusFlags" "I" :type :jint :access (:private))
(defjava "Landroid/app/DownloadManager$Query;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/DownloadManager$Query;" "setFilterById" "([J)Landroid/app/DownloadManager$Query;" :ret
  :jobject :args
  ((ids :jarray))
  :access (:public :varargs)
  (block method
    (dex-iput-object this "Landroid/app/DownloadManager$Query;" "ids" "[J" ids)
    (return-from method this)))
(defjava "Landroid/app/DownloadManager$Query;" "setFilterByStatus" "(I)Landroid/app/DownloadManager$Query;"
  :ret :jobject
  :args ((flags :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/app/DownloadManager$Query;" "statusFlags" "I" flags)
    (return-from method this)))
(defjava "Landroid/app/DownloadManager$Query;" "matches" "([Ljava/lang/Object;)Z" :ret :jboolean :args
  ((row :jarray))
  (block method
    (when
      (and
        (dex-if-nez (dex-iget this "Landroid/app/DownloadManager$Query;" "statusFlags" "I"))
        (dex-if-eqz
          (dex-and-int
            (dex-invoke-virtual
              (dex-check-cast "Ljava/lang/Integer;" (dex-aget-object row 7))
              "Ljava/lang/Integer;"
              "intValue"
              "()I")
            (dex-iget this "Landroid/app/DownloadManager$Query;" "statusFlags" "I"))))
      (return-from method 0))
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/app/DownloadManager$Query;" "ids" "[J"))
      (return-from method 1))
    (let
      ((%array-3 (dex-iget-object this "Landroid/app/DownloadManager$Query;" "ids" "[J")) (%i-4 0) (id 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq id (dex-aget-wide %array-3 %i-4))
          (block continue-2
            (when
              (dex-if-eqz
                (dex-cmp-long id
                  (dex-invoke-virtual
                    (dex-check-cast "Ljava/lang/Long;" (dex-aget-object row 0))
                    "Ljava/lang/Long;"
                    "longValue"
                    "()J")))
              (return-from method 1)))
          (setq %i-4 (dex-add-int %i-4 1)))))
    (return-from method 0)))
(defjava-class "Landroid/app/ForegroundServiceStartNotAllowedException;" :super
  "Landroid/app/ServiceStartNotAllowedException;"
  :access (:public :final)
  :source "android/app/ForegroundServiceStartNotAllowedException.java")
(defjava "Landroid/app/ForegroundServiceStartNotAllowedException;" "<init>" "(Ljava/lang/String;)V" :ret :void
  :args ((message :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/ServiceStartNotAllowedException;" "<init>" "(Ljava/lang/String;)V"
      message)))
(defjava-class "Landroid/app/Fragment;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/content/ComponentCallbacks2;" "Landroid/view/View$OnCreateContextMenuListener;")
  :access (:public)
  :source "android/app/Fragment.java")
(defjava-field "Landroid/app/Fragment;" "activity" "Landroid/app/Activity;" :type :jobject)
(defjava-field "Landroid/app/Fragment;" "parent" "Landroid/app/Fragment;" :type :jobject)
(defjava-field "Landroid/app/Fragment;" "tag" "Ljava/lang/String;" :type :jstring)
(defjava-field "Landroid/app/Fragment;" "id" "I" :type :jint)
(defjava-field "Landroid/app/Fragment;" "state" "I" :type :jint)
(defjava-field "Landroid/app/Fragment;" "added" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Fragment;" "retain" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Fragment;" "userVisibleHint" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Fragment;" "arguments" "Landroid/os/Bundle;" :type :jobject :access (:private))
(defjava-field "Landroid/app/Fragment;" "view" "Landroid/view/View;" :type :jobject :access (:private))
(defjava-field "Landroid/app/Fragment;" "target" "Landroid/app/Fragment;" :type :jobject :access (:private))
(defjava-field "Landroid/app/Fragment;" "targetRequestCode" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;" :type :jobject :access
  (:private))
(defjava "Landroid/app/Fragment;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-boolean this "Landroid/app/Fragment;" "userVisibleHint" "Z" 1)))
(defjava "Landroid/app/Fragment;" "getActivity" "()Landroid/app/Activity;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Fragment;" "activity" "Landroid/app/Activity;"))))
(defjava "Landroid/app/Fragment;" "getContext" "()Landroid/content/Context;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Fragment;" "activity" "Landroid/app/Activity;"))))
(defjava "Landroid/app/Fragment;" "host" "()Landroid/app/Activity;" :ret :jobject :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/app/Fragment;" "activity" "Landroid/app/Activity;"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (let
              ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
              (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string "Fragment "))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                this)
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                (dex-const-string " not attached to Activity"))
              (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
          %new-2)))
    (return-from method (dex-iget-object this "Landroid/app/Fragment;" "activity" "Landroid/app/Activity;"))))
(defjava "Landroid/app/Fragment;" "getResources" "()Landroid/content/res/Resources;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-direct this "Landroid/app/Fragment;" "host" "()Landroid/app/Activity;")
        "Landroid/app/Activity;"
        "getResources"
        "()Landroid/content/res/Resources;"))))
(defjava "Landroid/app/Fragment;" "getText" "(I)Ljava/lang/CharSequence;" :ret :jobject :args
  ((res-id :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/app/Fragment;" "getResources" "()Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "getText"
        "(I)Ljava/lang/CharSequence;"
        res-id))))
(defjava "Landroid/app/Fragment;" "getString" "(I)Ljava/lang/String;" :ret :jstring :args
  ((res-id :jint))
  :access (:public :final)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/app/Fragment;" "getResources" "()Landroid/content/res/Resources;")
        "Landroid/content/res/Resources;"
        "getString"
        "(I)Ljava/lang/String;"
        res-id))))
(defjava "Landroid/app/Fragment;" "getTag" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Fragment;" "tag" "Ljava/lang/String;"))))
(defjava "Landroid/app/Fragment;" "getId" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/app/Fragment;" "id" "I"))))
(defjava "Landroid/app/Fragment;" "isAdded" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/Fragment;" "added" "Z"))))
(defjava "Landroid/app/Fragment;" "isDetached" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method (b2i (not (dex-if-nez (dex-iget-boolean this "Landroid/app/Fragment;" "added" "Z")))))))
(defjava "Landroid/app/Fragment;" "isRemoving" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/app/Fragment;" "isResumed" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method (b2i (dex-if-eq (dex-iget this "Landroid/app/Fragment;" "state" "I") 3)))))
(defjava "Landroid/app/Fragment;" "isHidden" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/app/Fragment;" "isInLayout" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/app/Fragment;" "isVisible" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (and
              (dex-if-nez (dex-iget-boolean this "Landroid/app/Fragment;" "added" "Z"))
              (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "view" "Landroid/view/View;")))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/app/Fragment;" "view" "Landroid/view/View;")
                "Landroid/view/View;"
                "isAttachedToWindow"
                "()Z")))
          (dex-if-eq
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Fragment;" "view" "Landroid/view/View;")
              "Landroid/view/View;"
              "getVisibility"
              "()I")
            (dex-sget "Landroid/view/View;" "VISIBLE" "I")))))))
(defjava "Landroid/app/Fragment;" "getFragmentManager" "()Landroid/app/FragmentManager;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (if
        (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "parent" "Landroid/app/Fragment;"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Fragment;" "parent" "Landroid/app/Fragment;")
          "Landroid/app/Fragment;"
          "getChildFragmentManager"
          "()Landroid/app/FragmentManager;")
        (if
          (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "activity" "Landroid/app/Activity;"))
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/Fragment;" "activity" "Landroid/app/Activity;")
            "Landroid/app/Activity;"
            "getFragmentManager"
            "()Landroid/app/FragmentManager;")
          0)))))
(defjava "Landroid/app/Fragment;" "getChildFragmentManager" "()Landroid/app/FragmentManager;" :ret :jobject
  :args ()
  :access (:public :final)
  (block method
    (when
      (dex-if-eqz (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;"))
      (progn
        (when
          (dex-if-eqz (dex-iget-object this "Landroid/app/Fragment;" "activity" "Landroid/app/Activity;"))
          (dex-throw
            (let
              ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
              (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
                (let
                  ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                  (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string "Fragment "))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                    this)
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                    "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                    (dex-const-string " has not been attached yet."))
                  (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
              %new-2)))
        (dex-iput-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;"
          (let
            ((%new-3 (dex-new-instance "Landroid/app/FragmentManager;")))
            (dex-invoke-direct %new-3 "Landroid/app/FragmentManager;" "<init>"
              "(Landroid/app/Activity;Landroid/app/Fragment;)V"
              (dex-iget-object this "Landroid/app/Fragment;" "activity" "Landroid/app/Activity;")
              this)
            %new-3))
        (let*
          ((%object-4 (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;")))
          (dex-iput %object-4 "Landroid/app/FragmentManager;" "state" "I"
            (dex-iget this "Landroid/app/Fragment;" "state" "I")))))
    (return-from method
      (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;"))))
(defjava "Landroid/app/Fragment;" "getParentFragment" "()Landroid/app/Fragment;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Fragment;" "parent" "Landroid/app/Fragment;"))))
(defjava "Landroid/app/Fragment;" "setArguments" "(Landroid/os/Bundle;)V" :ret :void :args
  ((args :jobject))
  :access (:public)
  (block method (dex-iput-object this "Landroid/app/Fragment;" "arguments" "Landroid/os/Bundle;" args)))
(defjava "Landroid/app/Fragment;" "getArguments" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Fragment;" "arguments" "Landroid/os/Bundle;"))))
(defjava "Landroid/app/Fragment;" "setRetainInstance" "(Z)V" :ret :void :args
  ((retain :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/Fragment;" "retain" "Z" retain)))
(defjava "Landroid/app/Fragment;" "getRetainInstance" "()Z" :ret :jboolean :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/Fragment;" "retain" "Z"))))
(defjava "Landroid/app/Fragment;" "setTargetFragment" "(Landroid/app/Fragment;I)V" :ret :void :args
  ((fragment :jobject) (request-code :jint))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Fragment;" "target" "Landroid/app/Fragment;" fragment)
    (dex-iput this "Landroid/app/Fragment;" "targetRequestCode" "I" request-code)))
(defjava "Landroid/app/Fragment;" "getTargetFragment" "()Landroid/app/Fragment;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Fragment;" "target" "Landroid/app/Fragment;"))))
(defjava "Landroid/app/Fragment;" "getTargetRequestCode" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method (dex-iget this "Landroid/app/Fragment;" "targetRequestCode" "I"))))
(defjava "Landroid/app/Fragment;" "setUserVisibleHint" "(Z)V" :ret :void :args
  ((is-visible-to-user :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/Fragment;" "userVisibleHint" "Z" is-visible-to-user)))
(defjava "Landroid/app/Fragment;" "getUserVisibleHint" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/Fragment;" "userVisibleHint" "Z"))))
(defjava "Landroid/app/Fragment;" "setHasOptionsMenu" "(Z)V" :ret :void :args
  ((has-menu :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "setMenuVisibility" "(Z)V" :ret :void :args
  ((menu-visible :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "getView" "()Landroid/view/View;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Fragment;" "view" "Landroid/view/View;"))))
(defjava "Landroid/app/Fragment;" "onAttach" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "onAttach" "(Landroid/app/Activity;)V" :ret :void :args
  ((activity :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "onCreate" "(Landroid/os/Bundle;)V" :ret :void :args
  ((saved-instance-state :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "onCreateView"
  "(Landroid/view/LayoutInflater;Landroid/view/ViewGroup;Landroid/os/Bundle;)Landroid/view/View;"
  :ret :jobject
  :args ((inflater :jobject) (container :jobject) (saved-instance-state :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Fragment;" "onViewCreated" "(Landroid/view/View;Landroid/os/Bundle;)V" :ret :void :args
  ((view :jobject) (saved-instance-state :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "onActivityCreated" "(Landroid/os/Bundle;)V" :ret :void :args
  ((saved-instance-state :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "onStart" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Fragment;" "onResume" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Fragment;" "onPause" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Fragment;" "onStop" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Fragment;" "onDestroyView" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Fragment;" "onDestroy" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Fragment;" "onDetach" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Fragment;" "onSaveInstanceState" "(Landroid/os/Bundle;)V" :ret :void :args
  ((out-state :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "onHiddenChanged" "(Z)V" :ret :void :args
  ((hidden :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "onConfigurationChanged" "(Landroid/content/res/Configuration;)V" :ret :void
  :args ((new-config :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "onLowMemory" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Fragment;" "onTrimMemory" "(I)V" :ret :void :args
  ((level :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "onActivityResult" "(IILandroid/content/Intent;)V" :ret :void :args
  ((request-code :jint) (result-code :jint) (data :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Fragment;" "startActivity" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/app/Fragment;" "host" "()Landroid/app/Activity;")
      "Landroid/app/Activity;"
      "startActivity"
      "(Landroid/content/Intent;)V"
      intent)))
(defjava "Landroid/app/Fragment;" "startActivity" "(Landroid/content/Intent;Landroid/os/Bundle;)V" :ret :void
  :args ((intent :jobject) (options :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/app/Fragment;" "host" "()Landroid/app/Activity;")
      "Landroid/app/Activity;"
      "startActivity"
      "(Landroid/content/Intent;Landroid/os/Bundle;)V"
      intent
      options)))
(defjava "Landroid/app/Fragment;" "startActivityForResult" "(Landroid/content/Intent;I)V" :ret :void :args
  ((intent :jobject) (request-code :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/app/Fragment;" "host" "()Landroid/app/Activity;")
      "Landroid/app/Activity;"
      "startActivityForResult"
      "(Landroid/content/Intent;I)V"
      intent
      request-code)))
(defjava "Landroid/app/Fragment;" "startActivityForResult" "(Landroid/content/Intent;ILandroid/os/Bundle;)V"
  :ret :void
  :args ((intent :jobject) (request-code :jint) (options :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/app/Fragment;" "host" "()Landroid/app/Activity;")
      "Landroid/app/Activity;"
      "startActivityForResult"
      "(Landroid/content/Intent;ILandroid/os/Bundle;)V"
      intent
      request-code
      options)))
(defjava "Landroid/app/Fragment;" "registerForContextMenu" "(Landroid/view/View;)V" :ret :void :args
  ((view :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual view "Landroid/view/View;" "setOnCreateContextMenuListener"
      "(Landroid/view/View$OnCreateContextMenuListener;)V"
      this)))
(defjava "Landroid/app/Fragment;" "unregisterForContextMenu" "(Landroid/view/View;)V" :ret :void :args
  ((view :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual view "Landroid/view/View;" "setOnCreateContextMenuListener"
      "(Landroid/view/View$OnCreateContextMenuListener;)V"
      0)))
(defjava "Landroid/app/Fragment;" "onCreateContextMenu"
  "(Landroid/view/ContextMenu;Landroid/view/View;Landroid/view/ContextMenu$ContextMenuInfo;)V"
  :ret :void
  :args ((menu :jobject) (v :jobject) (menu-info :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-invoke-direct this "Landroid/app/Fragment;" "host" "()Landroid/app/Activity;")
      "Landroid/app/Activity;"
      "onCreateContextMenu"
      "(Landroid/view/ContextMenu;Landroid/view/View;Landroid/view/ContextMenu$ContextMenuInfo;)V"
      menu
      v
      menu-info)))
(defjava "Landroid/app/Fragment;" "dump"
  "(Ljava/lang/String;Ljava/io/FileDescriptor;Ljava/io/PrintWriter;[Ljava/lang/String;)V"
  :ret :void
  :args ((prefix :jstring) (fd :jobject) (writer :jobject) (args :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual writer "Ljava/io/PrintWriter;" "print" "(Ljava/lang/String;)V" prefix)
    (dex-invoke-virtual writer "Ljava/io/PrintWriter;" "println" "(Ljava/lang/String;)V"
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-invoke-virtual
            (dex-invoke-virtual this "Landroid/app/Fragment;" "getClass" "()Ljava/lang/Class;")
            "Ljava/lang/Class;"
            "getName"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " id="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/app/Fragment;" "id" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " tag="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/app/Fragment;" "tag" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " state="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/app/Fragment;" "state" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " added="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(Z)Ljava/lang/StringBuilder;"
          (dex-iget-boolean this "Landroid/app/Fragment;" "added" "Z"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string " view="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/app/Fragment;" "view" "Landroid/view/View;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;")
        "Landroid/app/FragmentManager;"
        "dump"
        "(Ljava/lang/String;Ljava/io/FileDescriptor;Ljava/io/PrintWriter;[Ljava/lang/String;)V"
        (let
          ((%builder-2 (dex-new-instance "Ljava/lang/StringBuilder;")))
          (dex-invoke-direct %builder-2 "Ljava/lang/StringBuilder;" "<init>" "()V")
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            prefix)
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "append"
            "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
            (dex-const-string "  "))
          (dex-invoke-virtual %builder-2 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))
        fd
        writer
        args))))
(defjava "Landroid/app/Fragment;" "attach" "(Landroid/app/Activity;)V" :ret :void :args
  ((a :jobject))
  (block method
    (dex-iput-object this "Landroid/app/Fragment;" "activity" "Landroid/app/Activity;" a)
    (dex-iput-boolean this "Landroid/app/Fragment;" "added" "Z" 1)
    (dex-invoke-virtual this "Landroid/app/Fragment;" "onAttach" "(Landroid/content/Context;)V" a)
    (dex-invoke-virtual this "Landroid/app/Fragment;" "onAttach" "(Landroid/app/Activity;)V" a)
    (dex-invoke-virtual this "Landroid/app/Fragment;" "onCreate" "(Landroid/os/Bundle;)V" 0)
    (dex-iput-object this "Landroid/app/Fragment;" "view" "Landroid/view/View;"
      (dex-invoke-virtual this "Landroid/app/Fragment;" "onCreateView"
        "(Landroid/view/LayoutInflater;Landroid/view/ViewGroup;Landroid/os/Bundle;)Landroid/view/View;"
        (dex-invoke-virtual a "Landroid/app/Activity;" "getLayoutInflater" "()Landroid/view/LayoutInflater;")
        0
        0))
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "view" "Landroid/view/View;"))
      (dex-invoke-virtual this "Landroid/app/Fragment;" "onViewCreated"
        "(Landroid/view/View;Landroid/os/Bundle;)V"
        (dex-iget-object this "Landroid/app/Fragment;" "view" "Landroid/view/View;")
        0))))
(defjava "Landroid/app/Fragment;" "performActivityCreated" "()V" :ret :void :args
  ()
  (block method
    (dex-iput this "Landroid/app/Fragment;" "state" "I" 1)
    (dex-invoke-virtual this "Landroid/app/Fragment;" "onActivityCreated" "(Landroid/os/Bundle;)V" 0)
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;")
        "Landroid/app/FragmentManager;"
        "dispatchCreate"
        "()V"))))
(defjava "Landroid/app/Fragment;" "performStart" "()V" :ret :void :args
  ()
  (block method
    (dex-iput this "Landroid/app/Fragment;" "state" "I" 2)
    (dex-invoke-virtual this "Landroid/app/Fragment;" "onStart" "()V")
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;")
        "Landroid/app/FragmentManager;"
        "dispatchStart"
        "()V"))))
(defjava "Landroid/app/Fragment;" "performResume" "()V" :ret :void :args
  ()
  (block method
    (dex-iput this "Landroid/app/Fragment;" "state" "I" 3)
    (dex-invoke-virtual this "Landroid/app/Fragment;" "onResume" "()V")
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;")
        "Landroid/app/FragmentManager;"
        "dispatchResume"
        "()V"))))
(defjava "Landroid/app/Fragment;" "performPause" "()V" :ret :void :args
  ()
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;")
        "Landroid/app/FragmentManager;"
        "dispatchPause"
        "()V"))
    (dex-iput this "Landroid/app/Fragment;" "state" "I" 2)
    (dex-invoke-virtual this "Landroid/app/Fragment;" "onPause" "()V")))
(defjava "Landroid/app/Fragment;" "performStop" "()V" :ret :void :args
  ()
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;")
        "Landroid/app/FragmentManager;"
        "dispatchStop"
        "()V"))
    (dex-iput this "Landroid/app/Fragment;" "state" "I" 1)
    (dex-invoke-virtual this "Landroid/app/Fragment;" "onStop" "()V")))
(defjava "Landroid/app/Fragment;" "performDestroy" "()V" :ret :void :args
  ()
  (block method
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;"))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Fragment;" "children" "Landroid/app/FragmentManager;")
        "Landroid/app/FragmentManager;"
        "dispatchDestroy"
        "()V"))
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Fragment;" "view" "Landroid/view/View;"))
      (progn
        (dex-invoke-virtual this "Landroid/app/Fragment;" "onDestroyView" "()V")
        (dex-iput-object this "Landroid/app/Fragment;" "view" "Landroid/view/View;" 0)))
    (dex-invoke-virtual this "Landroid/app/Fragment;" "onDestroy" "()V")
    (dex-iput-boolean this "Landroid/app/Fragment;" "added" "Z" 0)
    (dex-invoke-virtual this "Landroid/app/Fragment;" "onDetach" "()V")))
(defjava-class "Landroid/app/FragmentManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/FragmentManager.java")
(defjava-field "Landroid/app/FragmentManager;" "activity" "Landroid/app/Activity;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/FragmentManager;" "parent" "Landroid/app/Fragment;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/FragmentManager;" "fragments" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/FragmentManager;" "pending" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/FragmentManager;" "state" "I" :type :jint)
(defjava "Landroid/app/FragmentManager;" "<init>" "(Landroid/app/Activity;)V" :ret :void :args
  ((activity :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/FragmentManager;" "<init>"
      "(Landroid/app/Activity;Landroid/app/Fragment;)V"
      activity
      0)))
(defjava "Landroid/app/FragmentManager;" "<init>" "(Landroid/app/Activity;Landroid/app/Fragment;)V" :ret :void
  :args ((activity :jobject) (parent :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/FragmentManager;" "fragments" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/FragmentManager;" "pending" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/app/FragmentManager;" "activity" "Landroid/app/Activity;" activity)
    (dex-iput-object this "Landroid/app/FragmentManager;" "parent" "Landroid/app/Fragment;" parent)))
(defjava "Landroid/app/FragmentManager;" "beginTransaction" "()Landroid/app/FragmentTransaction;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/FragmentTransaction;")))
        (dex-invoke-direct %new-1 "Landroid/app/FragmentTransaction;" "<init>"
          "(Landroid/app/FragmentManager;)V"
          this)
        %new-1))))
(defjava "Landroid/app/FragmentManager;" "enqueue" "(Landroid/app/FragmentTransaction;)V" :ret :void :args
  ((t% :jobject))
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/FragmentManager;" "pending" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      t%)))
(defjava "Landroid/app/FragmentManager;" "executePendingTransactions" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (let
      ((any (b2i (not (dex-if-nez (dex-invoke-virtual (dex-iget-object this "Landroid/app/FragmentManager;" "pending" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "isEmpty" "()Z"))))))
      (block break-1
        (loop
          (unless
            (not
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/app/FragmentManager;" "pending" "Ljava/util/ArrayList;")
                  "Ljava/util/ArrayList;"
                  "isEmpty"
                  "()Z")))
            (return-from break-1))
          (block continue-2
            (let
              ((%iterator-5 (dex-invoke-virtual (dex-iget-object (dex-check-cast "Landroid/app/FragmentTransaction;" (dex-invoke-virtual (dex-iget-object this "Landroid/app/FragmentManager;" "pending" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "remove" "(I)Ljava/lang/Object;" 0)) "Landroid/app/FragmentTransaction;" "added" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
                (f 0))
              (block break-3
                (loop
                  (unless
                    (dex-if-nez (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
                    (return-from break-3))
                  (setq f
                    (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                  (block continue-4
                    (progn
                      (dex-invoke-virtual
                        (dex-iget-object this "Landroid/app/FragmentManager;" "fragments"
                          "Ljava/util/ArrayList;")
                        "Ljava/util/ArrayList;"
                        "add"
                        "(Ljava/lang/Object;)Z"
                        f)
                      (dex-iput-object f "Landroid/app/Fragment;" "parent" "Landroid/app/Fragment;"
                        (dex-iget-object this "Landroid/app/FragmentManager;" "parent" "Landroid/app/Fragment;"))
                      (dex-invoke-virtual f "Landroid/app/Fragment;" "attach" "(Landroid/app/Activity;)V"
                        (dex-iget-object this "Landroid/app/FragmentManager;" "activity"
                          "Landroid/app/Activity;"))
                      (when
                        (dex-if-ge (dex-iget this "Landroid/app/FragmentManager;" "state" "I") 1)
                        (dex-invoke-virtual f "Landroid/app/Fragment;" "performActivityCreated" "()V"))
                      (when
                        (dex-if-ge (dex-iget this "Landroid/app/FragmentManager;" "state" "I") 2)
                        (dex-invoke-virtual f "Landroid/app/Fragment;" "performStart" "()V"))
                      (when
                        (dex-if-ge (dex-iget this "Landroid/app/FragmentManager;" "state" "I") 3)
                        (dex-invoke-virtual f "Landroid/app/Fragment;" "performResume" "()V"))))))))))
      (return-from method any))))
(defjava "Landroid/app/FragmentManager;" "remove" "(Landroid/app/Fragment;)V" :ret :void :args
  ((f :jobject))
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/FragmentManager;" "fragments" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "remove"
            "(Ljava/lang/Object;)Z"
            f)))
      (return-from method))
    (when
      (dex-if-ge (dex-iget f "Landroid/app/Fragment;" "state" "I") 3)
      (dex-invoke-virtual f "Landroid/app/Fragment;" "performPause" "()V"))
    (when
      (dex-if-ge (dex-iget f "Landroid/app/Fragment;" "state" "I") 2)
      (dex-invoke-virtual f "Landroid/app/Fragment;" "performStop" "()V"))
    (dex-invoke-virtual f "Landroid/app/Fragment;" "performDestroy" "()V")))
(defjava "Landroid/app/FragmentManager;" "findFragmentByTag" "(Ljava/lang/String;)Landroid/app/Fragment;" :ret
  :jobject :args
  ((tag :jstring))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/app/FragmentManager;" "fragments" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (f 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq f (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (when
              (and
                (dex-if-nez tag)
                (dex-if-nez
                  (dex-invoke-virtual tag "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                    (dex-iget-object f "Landroid/app/Fragment;" "tag" "Ljava/lang/String;"))))
              (return-from method f))))))
    (let
      ((%iterator-9 (dex-invoke-virtual (dex-iget-object this "Landroid/app/FragmentManager;" "pending" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (t% 0))
      (block break-4
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-9 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-4))
          (setq t% (dex-invoke-interface %iterator-9 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-5
            (let
              ((%iterator-8 (dex-invoke-virtual (dex-iget-object t% "Landroid/app/FragmentTransaction;" "added" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
                (f-2 0))
              (block break-6
                (loop
                  (unless
                    (dex-if-nez (dex-invoke-interface %iterator-8 "Ljava/util/Iterator;" "hasNext" "()Z"))
                    (return-from break-6))
                  (setq f-2
                    (dex-invoke-interface %iterator-8 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                  (block continue-7
                    (when
                      (and
                        (dex-if-nez tag)
                        (dex-if-nez
                          (dex-invoke-virtual tag "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                            (dex-iget-object f-2 "Landroid/app/Fragment;" "tag" "Ljava/lang/String;"))))
                      (return-from method f-2))))))))))
    (return-from method 0)))
(defjava "Landroid/app/FragmentManager;" "findFragmentById" "(I)Landroid/app/Fragment;" :ret :jobject :args
  ((id :jint))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-virtual (dex-iget-object this "Landroid/app/FragmentManager;" "fragments" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
        (f 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq f (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (when
              (and (dex-if-nez id) (dex-if-eq (dex-iget f "Landroid/app/Fragment;" "id" "I") id))
              (return-from method f))))))
    (return-from method 0)))
(defjava "Landroid/app/FragmentManager;" "putFragment"
  "(Landroid/os/Bundle;Ljava/lang/String;Landroid/app/Fragment;)V"
  :ret :void
  :args ((bundle :jobject) (key :jstring) (fragment :jobject))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-virtual (dex-iget-object this "Landroid/app/FragmentManager;" "fragments" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "indexOf" "(Ljava/lang/Object;)I" fragment)))
      (when
        (dex-if-ltz i)
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Fragment "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
                  fragment)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string " is not currently in the FragmentManager"))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (dex-invoke-virtual bundle "Landroid/os/Bundle;" "putInt" "(Ljava/lang/String;I)V" key i))))
(defjava "Landroid/app/FragmentManager;" "getFragment"
  "(Landroid/os/Bundle;Ljava/lang/String;)Landroid/app/Fragment;"
  :ret :jobject
  :args ((bundle :jobject) (key :jstring))
  :access (:public)
  (block method
    (let
      ((i (dex-invoke-virtual bundle "Landroid/os/Bundle;" "getInt" "(Ljava/lang/String;I)I" key -1)))
      (when (dex-if-eq i -1) (return-from method 0))
      (when
        (dex-if-ge i
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/FragmentManager;" "fragments" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "size"
            "()I"))
        (dex-throw
          (let
            ((%new-2 (dex-new-instance "Ljava/lang/IllegalStateException;")))
            (dex-invoke-direct %new-2 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
              (let
                ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string "Fragment no longer exists for key "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  key)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-const-string ": index "))
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                  "(I)Ljava/lang/StringBuilder;"
                  i)
                (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
            %new-2)))
      (return-from method
        (dex-check-cast "Landroid/app/Fragment;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/FragmentManager;" "fragments" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "get"
            "(I)Ljava/lang/Object;"
            i))))))
(defjava "Landroid/app/FragmentManager;" "popBackStackImmediate" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/FragmentManager;" "popBackStack" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/FragmentManager;" "getBackStackEntryCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/FragmentManager;" "isDestroyed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (b2i (dex-if-ltz (dex-iget this "Landroid/app/FragmentManager;" "state" "I"))))))
(defjava "Landroid/app/FragmentManager;" "dump"
  "(Ljava/lang/String;Ljava/io/FileDescriptor;Ljava/io/PrintWriter;[Ljava/lang/String;)V"
  :ret :void
  :args ((prefix :jstring) (fd :jobject) (writer :jobject) (args :jarray))
  :access (:public)
  (block method
    (let
      ((%array-3 (dex-invoke-direct this "Landroid/app/FragmentManager;" "list" "()[Landroid/app/Fragment;"))
        (%i-4 0)
        (f 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq f (dex-aget-object %array-3 %i-4))
          (block continue-2
            (dex-invoke-virtual f "Landroid/app/Fragment;" "dump"
              "(Ljava/lang/String;Ljava/io/FileDescriptor;Ljava/io/PrintWriter;[Ljava/lang/String;)V"
              prefix
              fd
              writer
              args))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/app/FragmentManager;" "dispatchCreate" "()V" :ret :void :args
  ()
  (block method
    (dex-invoke-virtual this "Landroid/app/FragmentManager;" "executePendingTransactions" "()Z")
    (dex-iput this "Landroid/app/FragmentManager;" "state" "I" 1)
    (let
      ((%array-3 (dex-invoke-direct this "Landroid/app/FragmentManager;" "list" "()[Landroid/app/Fragment;"))
        (%i-4 0)
        (f 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq f (dex-aget-object %array-3 %i-4))
          (block continue-2 (dex-invoke-virtual f "Landroid/app/Fragment;" "performActivityCreated" "()V"))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/app/FragmentManager;" "dispatchStart" "()V" :ret :void :args
  ()
  (block method
    (dex-invoke-virtual this "Landroid/app/FragmentManager;" "executePendingTransactions" "()Z")
    (dex-iput this "Landroid/app/FragmentManager;" "state" "I" 2)
    (let
      ((%array-3 (dex-invoke-direct this "Landroid/app/FragmentManager;" "list" "()[Landroid/app/Fragment;"))
        (%i-4 0)
        (f 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq f (dex-aget-object %array-3 %i-4))
          (block continue-2 (dex-invoke-virtual f "Landroid/app/Fragment;" "performStart" "()V"))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/app/FragmentManager;" "dispatchResume" "()V" :ret :void :args
  ()
  (block method
    (dex-invoke-virtual this "Landroid/app/FragmentManager;" "executePendingTransactions" "()Z")
    (dex-iput this "Landroid/app/FragmentManager;" "state" "I" 3)
    (let
      ((%array-3 (dex-invoke-direct this "Landroid/app/FragmentManager;" "list" "()[Landroid/app/Fragment;"))
        (%i-4 0)
        (f 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq f (dex-aget-object %array-3 %i-4))
          (block continue-2 (dex-invoke-virtual f "Landroid/app/Fragment;" "performResume" "()V"))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/app/FragmentManager;" "dispatchPause" "()V" :ret :void :args
  ()
  (block method
    (dex-iput this "Landroid/app/FragmentManager;" "state" "I" 2)
    (let
      ((%array-3 (dex-invoke-direct this "Landroid/app/FragmentManager;" "list" "()[Landroid/app/Fragment;"))
        (%i-4 0)
        (f 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq f (dex-aget-object %array-3 %i-4))
          (block continue-2 (dex-invoke-virtual f "Landroid/app/Fragment;" "performPause" "()V"))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/app/FragmentManager;" "dispatchStop" "()V" :ret :void :args
  ()
  (block method
    (dex-iput this "Landroid/app/FragmentManager;" "state" "I" 1)
    (let
      ((%array-3 (dex-invoke-direct this "Landroid/app/FragmentManager;" "list" "()[Landroid/app/Fragment;"))
        (%i-4 0)
        (f 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq f (dex-aget-object %array-3 %i-4))
          (block continue-2 (dex-invoke-virtual f "Landroid/app/Fragment;" "performStop" "()V"))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/app/FragmentManager;" "dispatchDestroy" "()V" :ret :void :args
  ()
  (block method
    (dex-iput this "Landroid/app/FragmentManager;" "state" "I" -1)
    (let
      ((%array-3 (dex-invoke-direct this "Landroid/app/FragmentManager;" "list" "()[Landroid/app/Fragment;"))
        (%i-4 0)
        (f 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq f (dex-aget-object %array-3 %i-4))
          (block continue-2 (dex-invoke-virtual f "Landroid/app/Fragment;" "performDestroy" "()V"))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/app/FragmentManager;" "list" "()[Landroid/app/Fragment;" :ret :jarray :args
  ()
  :access (:private)
  (block method
    (return-from method
      (dex-check-cast "[Landroid/app/Fragment;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/FragmentManager;" "fragments" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "toArray"
          "([Ljava/lang/Object;)[Ljava/lang/Object;"
          (dex-new-array "[Landroid/app/Fragment;" 0))))))
(defjava-class "Landroid/app/FragmentTransaction;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/FragmentTransaction.java")
(defjava-field "Landroid/app/FragmentTransaction;" "manager" "Landroid/app/FragmentManager;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/FragmentTransaction;" "added" "Ljava/util/ArrayList;" :type :jobject :access
  (:final))
(defjava "Landroid/app/FragmentTransaction;" "<init>" "(Landroid/app/FragmentManager;)V" :ret :void :args
  ((manager :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/FragmentTransaction;" "added" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/FragmentTransaction;" "manager" "Landroid/app/FragmentManager;" manager)))
(defjava "Landroid/app/FragmentTransaction;" "add"
  "(Landroid/app/Fragment;Ljava/lang/String;)Landroid/app/FragmentTransaction;"
  :ret :jobject
  :args ((fragment :jobject) (tag :jstring))
  :access (:public)
  (block method
    (dex-iput-object fragment "Landroid/app/Fragment;" "tag" "Ljava/lang/String;" tag)
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/FragmentTransaction;" "added" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      fragment)
    (return-from method this)))
(defjava "Landroid/app/FragmentTransaction;" "add" "(ILandroid/app/Fragment;)Landroid/app/FragmentTransaction;"
  :ret :jobject
  :args ((container-view-id :jint) (fragment :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/FragmentTransaction;" "add"
        "(Landroid/app/Fragment;Ljava/lang/String;)Landroid/app/FragmentTransaction;"
        fragment
        0))))
(defjava "Landroid/app/FragmentTransaction;" "add"
  "(ILandroid/app/Fragment;Ljava/lang/String;)Landroid/app/FragmentTransaction;"
  :ret :jobject
  :args ((container-view-id :jint) (fragment :jobject) (tag :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/FragmentTransaction;" "add"
        "(Landroid/app/Fragment;Ljava/lang/String;)Landroid/app/FragmentTransaction;"
        fragment
        tag))))
(defjava "Landroid/app/FragmentTransaction;" "remove"
  "(Landroid/app/Fragment;)Landroid/app/FragmentTransaction;"
  :ret :jobject
  :args ((fragment :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/FragmentTransaction;" "replace"
  "(ILandroid/app/Fragment;)Landroid/app/FragmentTransaction;"
  :ret :jobject
  :args ((container-view-id :jint) (fragment :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/FragmentTransaction;" "add"
        "(Landroid/app/Fragment;Ljava/lang/String;)Landroid/app/FragmentTransaction;"
        fragment
        0))))
(defjava "Landroid/app/FragmentTransaction;" "addToBackStack"
  "(Ljava/lang/String;)Landroid/app/FragmentTransaction;"
  :ret :jobject
  :args ((name :jstring))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/FragmentTransaction;" "commit" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/FragmentTransaction;" "manager" "Landroid/app/FragmentManager;")
      "Landroid/app/FragmentManager;"
      "enqueue"
      "(Landroid/app/FragmentTransaction;)V"
      this)
    (return-from method 0)))
(defjava "Landroid/app/FragmentTransaction;" "commitAllowingStateLoss" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-virtual this "Landroid/app/FragmentTransaction;" "commit" "()I"))))
(defjava "Landroid/app/FragmentTransaction;" "commitNow" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/FragmentTransaction;" "commit" "()I")
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/FragmentTransaction;" "manager" "Landroid/app/FragmentManager;")
      "Landroid/app/FragmentManager;"
      "executePendingTransactions"
      "()Z")))
(defjava "Landroid/app/FragmentTransaction;" "commitNowAllowingStateLoss" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/app/FragmentTransaction;" "commitNow" "()V")))
(defjava-class "Landroid/app/IntentService;" :super "Landroid/app/Service;" :access
  (:public :abstract)
  :source "android/app/IntentService.java")
(defjava-field "Landroid/app/IntentService;" "name" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/app/IntentService;" "redelivery" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/IntentService;" "lastStartId" "I" :type :jint :access (:private :volatile))
(defjava-field "Landroid/app/IntentService;" "thread" "Landroid/os/HandlerThread;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/IntentService;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private))
(defjava "Landroid/app/IntentService;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Service;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/IntentService;" "name" "Ljava/lang/String;" name)))
(defjava "Landroid/app/IntentService;" "setIntentRedelivery" "(Z)V" :ret :void :args
  ((enabled :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/IntentService;" "redelivery" "Z" enabled)))
(defjava "Landroid/app/IntentService;" "onCreate" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/app/Service;" "onCreate" "()V")
    (dex-iput-object this "Landroid/app/IntentService;" "thread" "Landroid/os/HandlerThread;"
      (let
        ((%new-2 (dex-new-instance "Landroid/os/HandlerThread;")))
        (dex-invoke-direct %new-2 "Landroid/os/HandlerThread;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "IntentService["))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-iget-object this "Landroid/app/IntentService;" "name" "Ljava/lang/String;"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "]"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/IntentService;" "thread" "Landroid/os/HandlerThread;")
      "Landroid/os/HandlerThread;"
      "start"
      "()V")
    (dex-iput-object this "Landroid/app/IntentService;" "handler" "Landroid/os/Handler;"
      (let
        ((%new-3 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-3 "Landroid/os/Handler;" "<init>"
          "(Landroid/os/Looper;Landroid/os/Handler$Callback;)V"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/IntentService;" "thread" "Landroid/os/HandlerThread;")
            "Landroid/os/HandlerThread;"
            "getLooper"
            "()Landroid/os/Looper;")
          (dex-invoke-custom "Landroid/os/Handler$Callback;" "handleMessage" "(Landroid/os/Message;)Z"
            (:invoke-direct "Landroid/app/IntentService;" "lambda$onCreate$0" "(Landroid/os/Message;)Z")
            this))
        %new-3))))
(defjava "Landroid/app/IntentService;" "onStart" "(Landroid/content/Intent;I)V" :ret :void :args
  ((intent :jobject) (start-id :jint))
  :access (:public)
  (block method
    (let
      ((m (dex-invoke-virtual (dex-iget-object this "Landroid/app/IntentService;" "handler" "Landroid/os/Handler;") "Landroid/os/Handler;" "obtainMessage" "(ILjava/lang/Object;)Landroid/os/Message;" 0 intent)))
      (dex-iput m "Landroid/os/Message;" "arg1" "I"
        (let
          ((%value-1 start-id))
          (dex-iput this "Landroid/app/IntentService;" "lastStartId" "I" %value-1)
          %value-1))
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/IntentService;" "handler" "Landroid/os/Handler;")
        "Landroid/os/Handler;"
        "sendMessage"
        "(Landroid/os/Message;)Z"
        m))))
(defjava "Landroid/app/IntentService;" "onStartCommand" "(Landroid/content/Intent;II)I" :ret :jint :args
  ((intent :jobject) (flags :jint) (start-id :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/IntentService;" "onStart" "(Landroid/content/Intent;I)V" intent
      start-id)
    (return-from method
      (if
        (dex-if-nez (dex-iget-boolean this "Landroid/app/IntentService;" "redelivery" "Z"))
        (dex-sget "Landroid/app/Service;" "START_REDELIVER_INTENT" "I")
        (dex-sget "Landroid/app/Service;" "START_NOT_STICKY" "I")))))
(defjava "Landroid/app/IntentService;" "onDestroy" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/IntentService;" "thread" "Landroid/os/HandlerThread;")
      "Landroid/os/HandlerThread;"
      "quit"
      "()Z")))
(defjava "Landroid/app/IntentService;" "onBind" "(Landroid/content/Intent;)Landroid/os/IBinder;" :ret :jobject
  :args ((intent :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/IntentService;" "onHandleIntent" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:protected :abstract))
(defjava "Landroid/app/IntentService;" "lambda$onCreate$0" "(Landroid/os/Message;)Z" :ret :jboolean :args
  ((msg :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-virtual this "Landroid/app/IntentService;" "onHandleIntent" "(Landroid/content/Intent;)V"
      (dex-check-cast "Landroid/content/Intent;"
        (dex-iget-object msg "Landroid/os/Message;" "obj" "Ljava/lang/Object;")))
    (when
      (dex-if-eq
        (dex-iget msg "Landroid/os/Message;" "arg1" "I")
        (dex-iget this "Landroid/app/IntentService;" "lastStartId" "I"))
      (dex-invoke-virtual this "Landroid/app/IntentService;" "stopSelf" "(I)V"
        (dex-iget msg "Landroid/os/Message;" "arg1" "I")))
    (return-from method 1)))
(defjava-class "Landroid/app/KeyguardManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/KeyguardManager.java")
(defjava "Landroid/app/KeyguardManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/KeyguardManager;" "isKeyguardLocked" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/KeyguardManager;" "isKeyguardSecure" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/KeyguardManager;" "isDeviceLocked" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/KeyguardManager;" "isDeviceSecure" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/KeyguardManager;" "inKeyguardRestrictedInputMode" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/app/LocaleManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/LocaleManager.java")
(defjava-field "Landroid/app/LocaleManager;" "applicationLocales" "Landroid/os/LocaleList;" :type :jobject
  :access (:private))
(defjava "Landroid/app/LocaleManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/LocaleManager;" "applicationLocales" "Landroid/os/LocaleList;"
      (dex-invoke-static "Landroid/os/LocaleList;" "getEmptyLocaleList" "()Landroid/os/LocaleList;"))))
(defjava "Landroid/app/LocaleManager;" "getSystemLocales" "()Landroid/os/LocaleList;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/os/LocaleList;" "getDefault" "()Landroid/os/LocaleList;"))))
(defjava "Landroid/app/LocaleManager;" "getApplicationLocales" "()Landroid/os/LocaleList;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/LocaleManager;" "applicationLocales" "Landroid/os/LocaleList;"))))
(defjava "Landroid/app/LocaleManager;" "getApplicationLocales" "(Ljava/lang/String;)Landroid/os/LocaleList;"
  :ret :jobject
  :args ((app-package-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/LocaleManager;" "applicationLocales" "Landroid/os/LocaleList;"))))
(defjava "Landroid/app/LocaleManager;" "setApplicationLocales" "(Landroid/os/LocaleList;)V" :ret :void :args
  ((locales :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/LocaleManager;" "applicationLocales" "Landroid/os/LocaleList;" locales)))
(defjava-class "Landroid/app/NativeActivity;" :super "Landroid/app/Activity;" :interfaces
  ("Landroid/view/SurfaceHolder$Callback2;" "Landroid/view/ViewTreeObserver$OnGlobalLayoutListener;"
    "Landroid/view/InputQueue$Callback;")
  :access (:public)
  :source "android/app/NativeActivity.java")
(defjava-field "Landroid/app/NativeActivity;" "META_DATA_LIB_NAME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.lib_name"))
(defjava-field "Landroid/app/NativeActivity;" "META_DATA_FUNC_NAME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.func_name"))
(defjava-field "Landroid/app/NativeActivity;" "ON_START" "I" :type :jint :access
  (:private :static :final)
  :value 0)
(defjava-field "Landroid/app/NativeActivity;" "ON_RESUME" "I" :type :jint :access
  (:private :static :final)
  :value 1)
(defjava-field "Landroid/app/NativeActivity;" "ON_PAUSE" "I" :type :jint :access
  (:private :static :final)
  :value 3)
(defjava-field "Landroid/app/NativeActivity;" "ON_STOP" "I" :type :jint :access
  (:private :static :final)
  :value 4)
(defjava-field "Landroid/app/NativeActivity;" "ON_DESTROY" "I" :type :jint :access
  (:private :static :final)
  :value 5)
(defjava-field "Landroid/app/NativeActivity;" "ON_WINDOW_FOCUS_CHANGED" "I" :type :jint :access
  (:private :static :final)
  :value 6)
(defjava-field "Landroid/app/NativeActivity;" "ON_INPUT_QUEUE_CREATED" "I" :type :jint :access
  (:private :static :final)
  :value 11)
(defjava-field "Landroid/app/NativeActivity;" "ON_INPUT_QUEUE_DESTROYED" "I" :type :jint :access
  (:private :static :final)
  :value 12)
(defjava-field "Landroid/app/NativeActivity;" "ON_CONFIGURATION_CHANGED" "I" :type :jint :access
  (:private :static :final)
  :value 14)
(defjava-field "Landroid/app/NativeActivity;" "ON_LOW_MEMORY" "I" :type :jint :access
  (:private :static :final)
  :value 15)
(defjava-field "Landroid/app/NativeActivity;" "activity" "J" :type :jlong :access (:private))
(defjava "Landroid/app/NativeActivity;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/app/Activity;" "<init>" "()V")))
(defjava "Landroid/app/NativeActivity;" "onCreate" "(Landroid/os/Bundle;)V" :ret :void :args
  ((saved-instance-state :jobject))
  :access (:protected)
  (block method
    (dex-invoke-super this "Landroid/app/Activity;" "onCreate" "(Landroid/os/Bundle;)V" saved-instance-state)
    (let
      ((meta (dex-iget-object (dex-invoke-virtual this "Landroid/app/NativeActivity;" "activityInfo" "()Landroid/content/pm/ActivityInfo;") "Landroid/content/pm/PackageItemInfo;" "metaData" "Landroid/os/Bundle;")))
      (let
        ((lib (if (dex-if-nez meta) (dex-invoke-virtual meta "Landroid/os/Bundle;" "getString" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/app/NativeActivity;" "META_DATA_LIB_NAME" "Ljava/lang/String;") (dex-const-string "main")) (dex-const-string "main"))))
        (let
          ((func (if (dex-if-nez meta) (dex-invoke-virtual meta "Landroid/os/Bundle;" "getString" "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;" (dex-sget-object "Landroid/app/NativeActivity;" "META_DATA_FUNC_NAME" "Ljava/lang/String;") (dex-const-string "ANativeActivity_onCreate")) (dex-const-string "ANativeActivity_onCreate"))))
          (dex-invoke-static "Lsnx/dalvik/Runtime;" "loadLibrary" "(Ljava/lang/String;)V" lib)
          (let
            ((external (dex-invoke-virtual this "Landroid/app/NativeActivity;" "getExternalFilesDir" "(Ljava/lang/String;)Ljava/io/File;" 0)))
            (dex-iput-wide this "Landroid/app/NativeActivity;" "activity" "J"
              (dex-invoke-static "Lsnx/android/nativebridge/NativeBridge;" "activityCreate"
                "(Ljava/lang/Object;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;I)J"
                this
                func
                (dex-invoke-virtual
                  (dex-invoke-virtual this "Landroid/app/NativeActivity;" "getFilesDir" "()Ljava/io/File;")
                  "Ljava/io/File;"
                  "getPath"
                  "()Ljava/lang/String;")
                (if
                  (dex-if-nez external)
                  (dex-invoke-virtual external "Ljava/io/File;" "getPath" "()Ljava/lang/String;")
                  0)
                (dex-sget "Landroid/os/Build$VERSION;" "SDK_INT" "I")))
            (when
              (dex-if-eqz
                (dex-cmp-long
                  (dex-iget-wide this "Landroid/app/NativeActivity;" "activity" "J")
                  (dex-int-to-long 0)))
              (progn
                (dex-invoke-static "Landroid/util/Log;" "w" "(Ljava/lang/String;Ljava/lang/String;)I"
                  (dex-const-string "NativeActivity")
                  (let
                    ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
                    (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string "ANativeActivity is not supported: lib"))
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      lib)
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-const-string ".so is loaded, its entry point does not run"))
                    (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString"
                      "()Ljava/lang/String;")))
                (return-from method)))
            (dex-invoke-virtual
              (dex-invoke-virtual this "Landroid/app/NativeActivity;" "getWindow" "()Landroid/view/Window;")
              "Landroid/view/Window;"
              "takeInputQueue"
              "(Landroid/view/InputQueue$Callback;)V"
              this)))))))
(defjava "Landroid/app/NativeActivity;" "call" "(IJ)V" :ret :void :args
  ((callback :jint) (argument :jlong))
  :access (:private)
  (block method
    (when
      (dex-if-nez
        (dex-cmp-long (dex-iget-wide this "Landroid/app/NativeActivity;" "activity" "J") (dex-int-to-long 0)))
      (dex-invoke-static "Lsnx/android/nativebridge/NativeBridge;" "activityCall" "(JIJ)V"
        (dex-iget-wide this "Landroid/app/NativeActivity;" "activity" "J")
        callback
        argument))))
(defjava "Landroid/app/NativeActivity;" "onStart" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-super this "Landroid/app/Activity;" "onStart" "()V")
    (dex-invoke-direct this "Landroid/app/NativeActivity;" "call" "(IJ)V"
      (dex-sget "Landroid/app/NativeActivity;" "ON_START" "I")
      (dex-int-to-long 0))))
(defjava "Landroid/app/NativeActivity;" "onResume" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-super this "Landroid/app/Activity;" "onResume" "()V")
    (dex-invoke-direct this "Landroid/app/NativeActivity;" "call" "(IJ)V"
      (dex-sget "Landroid/app/NativeActivity;" "ON_RESUME" "I")
      (dex-int-to-long 0))))
(defjava "Landroid/app/NativeActivity;" "onPause" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-direct this "Landroid/app/NativeActivity;" "call" "(IJ)V"
      (dex-sget "Landroid/app/NativeActivity;" "ON_PAUSE" "I")
      (dex-int-to-long 0))
    (dex-invoke-super this "Landroid/app/Activity;" "onPause" "()V")))
(defjava "Landroid/app/NativeActivity;" "onStop" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-direct this "Landroid/app/NativeActivity;" "call" "(IJ)V"
      (dex-sget "Landroid/app/NativeActivity;" "ON_STOP" "I")
      (dex-int-to-long 0))
    (dex-invoke-super this "Landroid/app/Activity;" "onStop" "()V")))
(defjava "Landroid/app/NativeActivity;" "onDestroy" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (dex-invoke-virtual
      (dex-invoke-virtual this "Landroid/app/NativeActivity;" "getWindow" "()Landroid/view/Window;")
      "Landroid/view/Window;"
      "takeInputQueue"
      "(Landroid/view/InputQueue$Callback;)V"
      0)
    (dex-invoke-direct this "Landroid/app/NativeActivity;" "call" "(IJ)V"
      (dex-sget "Landroid/app/NativeActivity;" "ON_DESTROY" "I")
      (dex-int-to-long 0))
    (dex-invoke-super this "Landroid/app/Activity;" "onDestroy" "()V")))
(defjava "Landroid/app/NativeActivity;" "onWindowFocusChanged" "(Z)V" :ret :void :args
  ((has-focus :jboolean))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/app/Activity;" "onWindowFocusChanged" "(Z)V" has-focus)
    (dex-invoke-direct this "Landroid/app/NativeActivity;" "call" "(IJ)V"
      (dex-sget "Landroid/app/NativeActivity;" "ON_WINDOW_FOCUS_CHANGED" "I")
      (dex-int-to-long (if (dex-if-nez has-focus) 1 0)))))
(defjava "Landroid/app/NativeActivity;" "onConfigurationChanged" "(Landroid/content/res/Configuration;)V" :ret
  :void :args
  ((new-config :jobject))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/app/Activity;" "onConfigurationChanged"
      "(Landroid/content/res/Configuration;)V"
      new-config)
    (dex-invoke-direct this "Landroid/app/NativeActivity;" "call" "(IJ)V"
      (dex-sget "Landroid/app/NativeActivity;" "ON_CONFIGURATION_CHANGED" "I")
      (dex-int-to-long 0))))
(defjava "Landroid/app/NativeActivity;" "onLowMemory" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/app/Activity;" "onLowMemory" "()V")
    (dex-invoke-direct this "Landroid/app/NativeActivity;" "call" "(IJ)V"
      (dex-sget "Landroid/app/NativeActivity;" "ON_LOW_MEMORY" "I")
      (dex-int-to-long 0))))
(defjava "Landroid/app/NativeActivity;" "onInputQueueCreated" "(Landroid/view/InputQueue;)V" :ret :void :args
  ((queue :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/app/NativeActivity;" "call" "(IJ)V"
      (dex-sget "Landroid/app/NativeActivity;" "ON_INPUT_QUEUE_CREATED" "I")
      (dex-invoke-virtual queue "Landroid/view/InputQueue;" "handle" "()J"))))
(defjava "Landroid/app/NativeActivity;" "onInputQueueDestroyed" "(Landroid/view/InputQueue;)V" :ret :void :args
  ((queue :jobject))
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/app/NativeActivity;" "call" "(IJ)V"
      (dex-sget "Landroid/app/NativeActivity;" "ON_INPUT_QUEUE_DESTROYED" "I")
      (dex-invoke-virtual queue "Landroid/view/InputQueue;" "handle" "()J"))))
(defjava "Landroid/app/NativeActivity;" "surfaceCreated" "(Landroid/view/SurfaceHolder;)V" :ret :void :args
  ((holder :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/NativeActivity;" "surfaceChanged" "(Landroid/view/SurfaceHolder;III)V" :ret :void :args
  ((holder :jobject) (format :jint) (width :jint) (height :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/NativeActivity;" "surfaceRedrawNeeded" "(Landroid/view/SurfaceHolder;)V" :ret :void
  :args ((holder :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/NativeActivity;" "surfaceDestroyed" "(Landroid/view/SurfaceHolder;)V" :ret :void :args
  ((holder :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/NativeActivity;" "onGlobalLayout" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/app/Notification;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/app/Notification.java")
(defjava-field "Landroid/app/Notification;" "FLAG_SHOW_LIGHTS" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Notification;" "FLAG_ONGOING_EVENT" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/Notification;" "FLAG_INSISTENT" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/Notification;" "FLAG_ONLY_ALERT_ONCE" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/app/Notification;" "FLAG_AUTO_CANCEL" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/app/Notification;" "FLAG_NO_CLEAR" "I" :type :jint :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/app/Notification;" "FLAG_FOREGROUND_SERVICE" "I" :type :jint :access
  (:public :static :final)
  :value 64)
(defjava-field "Landroid/app/Notification;" "FLAG_HIGH_PRIORITY" "I" :type :jint :access
  (:public :static :final)
  :value 128)
(defjava-field "Landroid/app/Notification;" "FLAG_LOCAL_ONLY" "I" :type :jint :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/app/Notification;" "FLAG_GROUP_SUMMARY" "I" :type :jint :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/app/Notification;" "FLAG_BUBBLE" "I" :type :jint :access
  (:public :static :final)
  :value 4096)
(defjava-field "Landroid/app/Notification;" "DEFAULT_ALL" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/app/Notification;" "DEFAULT_SOUND" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Notification;" "DEFAULT_VIBRATE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/Notification;" "DEFAULT_LIGHTS" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/Notification;" "STREAM_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/app/Notification;" "COLOR_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Notification;" "PRIORITY_MIN" "I" :type :jint :access
  (:public :static :final)
  :value -2)
(defjava-field "Landroid/app/Notification;" "PRIORITY_LOW" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/app/Notification;" "PRIORITY_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Notification;" "PRIORITY_HIGH" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Notification;" "PRIORITY_MAX" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/Notification;" "VISIBILITY_SECRET" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/app/Notification;" "VISIBILITY_PRIVATE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Notification;" "VISIBILITY_PUBLIC" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Notification;" "BADGE_ICON_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Notification;" "BADGE_ICON_SMALL" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Notification;" "BADGE_ICON_LARGE" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/Notification;" "GROUP_ALERT_ALL" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Notification;" "GROUP_ALERT_SUMMARY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Notification;" "GROUP_ALERT_CHILDREN" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/Notification;" "FOREGROUND_SERVICE_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Notification;" "FOREGROUND_SERVICE_IMMEDIATE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Notification;" "FOREGROUND_SERVICE_DEFERRED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/Notification;" "CATEGORY_PROGRESS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "progress"))
(defjava-field "Landroid/app/Notification;" "CATEGORY_SERVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "service"))
(defjava-field "Landroid/app/Notification;" "EXTRA_TITLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.title"))
(defjava-field "Landroid/app/Notification;" "EXTRA_TITLE_BIG" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.title.big"))
(defjava-field "Landroid/app/Notification;" "EXTRA_TEXT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.text"))
(defjava-field "Landroid/app/Notification;" "EXTRA_SUB_TEXT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.subText"))
(defjava-field "Landroid/app/Notification;" "EXTRA_INFO_TEXT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.infoText"))
(defjava-field "Landroid/app/Notification;" "EXTRA_SUMMARY_TEXT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.summaryText"))
(defjava-field "Landroid/app/Notification;" "EXTRA_BIG_TEXT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.bigText"))
(defjava-field "Landroid/app/Notification;" "EXTRA_TEXT_LINES" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.textLines"))
(defjava-field "Landroid/app/Notification;" "EXTRA_PROGRESS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.progress"))
(defjava-field "Landroid/app/Notification;" "EXTRA_PROGRESS_MAX" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.progressMax"))
(defjava-field "Landroid/app/Notification;" "EXTRA_PROGRESS_INDETERMINATE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.progressIndeterminate"))
(defjava-field "Landroid/app/Notification;" "EXTRA_SHOW_WHEN" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.showWhen"))
(defjava-field "Landroid/app/Notification;" "EXTRA_SHOW_CHRONOMETER" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.showChronometer"))
(defjava-field "Landroid/app/Notification;" "EXTRA_COLORIZED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.colorized"))
(defjava-field "Landroid/app/Notification;" "EXTRA_PEOPLE_LIST" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.people.list"))
(defjava-field "Landroid/app/Notification;" "EXTRA_REMOTE_INPUT_HISTORY" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.remoteInputHistory"))
(defjava-field "Landroid/app/Notification;" "EXTRA_TEMPLATE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.template"))
(defjava-field "Landroid/app/Notification;" "EXTRA_PICTURE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.picture"))
(defjava-field "Landroid/app/Notification;" "EXTRA_PICTURE_ICON" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.pictureIcon"))
(defjava-field "Landroid/app/Notification;" "EXTRA_PICTURE_CONTENT_DESCRIPTION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.pictureContentDescription"))
(defjava-field "Landroid/app/Notification;" "EXTRA_SHOW_BIG_PICTURE_WHEN_COLLAPSED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.showBigPictureWhenCollapsed"))
(defjava-field "Landroid/app/Notification;" "EXTRA_LARGE_ICON_BIG" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.largeIcon.big"))
(defjava-field "Landroid/app/Notification;" "EXTRA_MEDIA_SESSION" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.mediaSession"))
(defjava-field "Landroid/app/Notification;" "EXTRA_COMPACT_ACTIONS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.compactActions"))
(defjava-field "Landroid/app/Notification;" "EXTRA_MESSAGES" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.messages"))
(defjava-field "Landroid/app/Notification;" "EXTRA_HISTORIC_MESSAGES" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.messages.historic"))
(defjava-field "Landroid/app/Notification;" "EXTRA_CONVERSATION_TITLE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.conversationTitle"))
(defjava-field "Landroid/app/Notification;" "EXTRA_IS_GROUP_CONVERSATION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.isGroupConversation"))
(defjava-field "Landroid/app/Notification;" "EXTRA_MESSAGING_PERSON" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.messagingUser"))
(defjava-field "Landroid/app/Notification;" "AUDIO_ATTRIBUTES_DEFAULT" "Landroid/media/AudioAttributes;" :type
  :jobject :access
  (:public :static :final))
(defjava-field "Landroid/app/Notification;" "flags" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "icon" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "iconLevel" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "number" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "defaults" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "color" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "priority" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "visibility" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "audioStreamType" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "ledARGB" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "ledOnMS" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "ledOffMS" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification;" "when" "J" :type :jlong :access (:public))
(defjava-field "Landroid/app/Notification;" "vibrate" "[J" :type :jarray :access (:public))
(defjava-field "Landroid/app/Notification;" "tickerText" "Ljava/lang/CharSequence;" :type :jobject :access
  (:public))
(defjava-field "Landroid/app/Notification;" "category" "Ljava/lang/String;" :type :jstring :access (:public))
(defjava-field "Landroid/app/Notification;" "contentIntent" "Landroid/app/PendingIntent;" :type :jobject
  :access (:public))
(defjava-field "Landroid/app/Notification;" "deleteIntent" "Landroid/app/PendingIntent;" :type :jobject :access
  (:public))
(defjava-field "Landroid/app/Notification;" "fullScreenIntent" "Landroid/app/PendingIntent;" :type :jobject
  :access (:public))
(defjava-field "Landroid/app/Notification;" "contentView" "Landroid/widget/RemoteViews;" :type :jobject :access
  (:public))
(defjava-field "Landroid/app/Notification;" "bigContentView" "Landroid/widget/RemoteViews;" :type :jobject
  :access (:public))
(defjava-field "Landroid/app/Notification;" "headsUpContentView" "Landroid/widget/RemoteViews;" :type :jobject
  :access (:public))
(defjava-field "Landroid/app/Notification;" "largeIcon" "Landroid/graphics/Bitmap;" :type :jobject :access
  (:public))
(defjava-field "Landroid/app/Notification;" "sound" "Landroid/net/Uri;" :type :jobject :access (:public))
(defjava-field "Landroid/app/Notification;" "audioAttributes" "Landroid/media/AudioAttributes;" :type :jobject
  :access (:public))
(defjava-field "Landroid/app/Notification;" "publicVersion" "Landroid/app/Notification;" :type :jobject :access
  (:public))
(defjava-field "Landroid/app/Notification;" "actions" "[Landroid/app/Notification$Action;" :type :jarray
  :access (:public))
(defjava-field "Landroid/app/Notification;" "extras" "Landroid/os/Bundle;" :type :jobject :access (:public))
(defjava-field "Landroid/app/Notification;" "channelId" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/app/Notification;" "group" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/app/Notification;" "sortKey" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/app/Notification;" "shortcutId" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/app/Notification;" "settingsText" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/Notification;" "locusId" "Landroid/content/LocusId;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/Notification;" "bubbleMetadata" "Landroid/app/Notification$BubbleMetadata;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/app/Notification;" "smallIcon" "Landroid/graphics/drawable/Icon;" :type :jobject
  :access (:private))
(defjava-field "Landroid/app/Notification;" "timeoutAfter" "J" :type :jlong :access (:private))
(defjava-field "Landroid/app/Notification;" "badgeIconType" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/Notification;" "groupAlertBehavior" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/Notification;" "allowSystemGeneratedContextualActions" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/app/Notification;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/app/Notification;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/app/Notification;" "color" "I"
      (dex-sget "Landroid/app/Notification;" "COLOR_DEFAULT" "I"))
    (dex-iput this "Landroid/app/Notification;" "priority" "I"
      (dex-sget "Landroid/app/Notification;" "PRIORITY_DEFAULT" "I"))
    (dex-iput this "Landroid/app/Notification;" "visibility" "I"
      (dex-sget "Landroid/app/Notification;" "VISIBILITY_PRIVATE" "I"))
    (dex-iput this "Landroid/app/Notification;" "audioStreamType" "I"
      (dex-sget "Landroid/app/Notification;" "STREAM_DEFAULT" "I"))
    (dex-iput-wide this "Landroid/app/Notification;" "when" "J"
      (dex-invoke-static "Ljava/lang/System;" "currentTimeMillis" "()J"))
    (dex-iput-object this "Landroid/app/Notification;" "audioAttributes" "Landroid/media/AudioAttributes;"
      (dex-sget-object "Landroid/app/Notification;" "AUDIO_ATTRIBUTES_DEFAULT"
        "Landroid/media/AudioAttributes;"))
    (dex-iput-object this "Landroid/app/Notification;" "extras" "Landroid/os/Bundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))
    (dex-iput this "Landroid/app/Notification;" "badgeIconType" "I"
      (dex-sget "Landroid/app/Notification;" "BADGE_ICON_NONE" "I"))
    (dex-iput this "Landroid/app/Notification;" "groupAlertBehavior" "I"
      (dex-sget "Landroid/app/Notification;" "GROUP_ALERT_ALL" "I"))
    (dex-iput-boolean this "Landroid/app/Notification;" "allowSystemGeneratedContextualActions" "Z" 1)))
(defjava "Landroid/app/Notification;" "getChannelId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Notification;" "channelId" "Ljava/lang/String;"))))
(defjava "Landroid/app/Notification;" "getGroup" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Notification;" "group" "Ljava/lang/String;"))))
(defjava "Landroid/app/Notification;" "getSortKey" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Notification;" "sortKey" "Ljava/lang/String;"))))
(defjava "Landroid/app/Notification;" "getShortcutId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Notification;" "shortcutId" "Ljava/lang/String;"))))
(defjava "Landroid/app/Notification;" "getSettingsText" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification;" "settingsText" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/Notification;" "getLocusId" "()Landroid/content/LocusId;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification;" "locusId" "Landroid/content/LocusId;"))))
(defjava "Landroid/app/Notification;" "getBubbleMetadata" "()Landroid/app/Notification$BubbleMetadata;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification;" "bubbleMetadata"
        "Landroid/app/Notification$BubbleMetadata;"))))
(defjava "Landroid/app/Notification;" "getSmallIcon" "()Landroid/graphics/drawable/Icon;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification;" "smallIcon" "Landroid/graphics/drawable/Icon;"))))
(defjava "Landroid/app/Notification;" "getTimeoutAfter" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/app/Notification;" "timeoutAfter" "J"))))
(defjava "Landroid/app/Notification;" "getBadgeIconType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/Notification;" "badgeIconType" "I"))))
(defjava "Landroid/app/Notification;" "getGroupAlertBehavior" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/Notification;" "groupAlertBehavior" "I"))))
(defjava "Landroid/app/Notification;" "getAllowSystemGeneratedContextualActions" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/app/Notification;" "allowSystemGeneratedContextualActions" "Z"))))
(defjava "Landroid/app/Notification;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Notification;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (f :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/app/Notification;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/app/Notification;" "AUDIO_ATTRIBUTES_DEFAULT" "Landroid/media/AudioAttributes;"
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual
            (let
              ((%new-1 (dex-new-instance "Landroid/media/AudioAttributes$Builder;")))
              (dex-invoke-direct %new-1 "Landroid/media/AudioAttributes$Builder;" "<init>" "()V")
              %new-1)
            "Landroid/media/AudioAttributes$Builder;"
            "setContentType"
            "(I)Landroid/media/AudioAttributes$Builder;"
            4)
          "Landroid/media/AudioAttributes$Builder;"
          "setUsage"
          "(I)Landroid/media/AudioAttributes$Builder;"
          5)
        "Landroid/media/AudioAttributes$Builder;"
        "build"
        "()Landroid/media/AudioAttributes;"))
    (dex-sput-object "Landroid/app/Notification;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-2 (dex-new-instance "Landroid/app/Notification$1;")))
        (dex-invoke-direct %new-2 "Landroid/app/Notification$1;" "<init>" "()V")
        %new-2))))
(defjava-class "Landroid/app/Notification$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/app/Notification.java")
(defjava "Landroid/app/Notification$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/Notification$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/app/Notification;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/app/Notification;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/app/Notification$1;" "newArray" "(I)[Landroid/app/Notification;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/app/Notification;" size))))
(defjava-class "Landroid/app/Notification$Action;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification;")
(defjava-field "Landroid/app/Notification$Action;" "SEMANTIC_ACTION_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Notification$Action;" "SEMANTIC_ACTION_REPLY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Notification$Action;" "SEMANTIC_ACTION_MARK_AS_READ" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/Notification$Action;" "SEMANTIC_ACTION_MARK_AS_UNREAD" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/Notification$Action;" "SEMANTIC_ACTION_DELETE" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/Notification$Action;" "SEMANTIC_ACTION_ARCHIVE" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/app/Notification$Action;" "SEMANTIC_ACTION_MUTE" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/app/Notification$Action;" "SEMANTIC_ACTION_UNMUTE" "I" :type :jint :access
  (:public :static :final)
  :value 7)
(defjava-field "Landroid/app/Notification$Action;" "SEMANTIC_ACTION_THUMBS_UP" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/app/Notification$Action;" "SEMANTIC_ACTION_THUMBS_DOWN" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/app/Notification$Action;" "SEMANTIC_ACTION_CALL" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/app/Notification$Action;" "icon" "I" :type :jint :access (:public))
(defjava-field "Landroid/app/Notification$Action;" "title" "Ljava/lang/CharSequence;" :type :jobject :access
  (:public))
(defjava-field "Landroid/app/Notification$Action;" "actionIntent" "Landroid/app/PendingIntent;" :type :jobject
  :access (:public))
(defjava-field "Landroid/app/Notification$Action;" "iconObject" "Landroid/graphics/drawable/Icon;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/app/Notification$Action;" "extras" "Landroid/os/Bundle;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/Notification$Action;" "remoteInputs" "[Landroid/app/RemoteInput;" :type :jarray
  :access (:private))
(defjava-field "Landroid/app/Notification$Action;" "allowGeneratedReplies" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/app/Notification$Action;" "contextual" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Notification$Action;" "authenticationRequired" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/app/Notification$Action;" "semanticAction" "I" :type :jint :access (:private))
(defjava "Landroid/app/Notification$Action;" "<init>" "(ILjava/lang/CharSequence;Landroid/app/PendingIntent;)V"
  :ret :void
  :args ((icon :jint) (title :jobject) (intent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$Action;" "<init>"
      "(Landroid/graphics/drawable/Icon;Ljava/lang/CharSequence;Landroid/app/PendingIntent;)V"
      (if
        (dex-if-nez icon)
        (dex-invoke-static "Landroid/graphics/drawable/Icon;" "createWithResource"
          "(Ljava/lang/String;I)Landroid/graphics/drawable/Icon;"
          (dex-const-string "")
          icon)
        0)
      title
      intent)
    (dex-iput this "Landroid/app/Notification$Action;" "icon" "I" icon)))
(defjava "Landroid/app/Notification$Action;" "<init>"
  "(Landroid/graphics/drawable/Icon;Ljava/lang/CharSequence;Landroid/app/PendingIntent;)V"
  :ret :void
  :args ((icon :jobject) (title :jobject) (intent :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-boolean this "Landroid/app/Notification$Action;" "allowGeneratedReplies" "Z" 1)
    (dex-iput-object this "Landroid/app/Notification$Action;" "iconObject" "Landroid/graphics/drawable/Icon;"
      icon)
    (dex-iput-object this "Landroid/app/Notification$Action;" "title" "Ljava/lang/CharSequence;" title)
    (dex-iput-object this "Landroid/app/Notification$Action;" "actionIntent" "Landroid/app/PendingIntent;"
      intent)
    (dex-iput-object this "Landroid/app/Notification$Action;" "extras" "Landroid/os/Bundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/Notification$Action;" "getIcon" "()Landroid/graphics/drawable/Icon;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$Action;" "iconObject" "Landroid/graphics/drawable/Icon;"))))
(defjava "Landroid/app/Notification$Action;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$Action;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/app/Notification$Action;" "getRemoteInputs" "()[Landroid/app/RemoteInput;" :ret :jarray
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$Action;" "remoteInputs" "[Landroid/app/RemoteInput;"))))
(defjava "Landroid/app/Notification$Action;" "getAllowGeneratedReplies" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/app/Notification$Action;" "allowGeneratedReplies" "Z"))))
(defjava "Landroid/app/Notification$Action;" "getSemanticAction" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/Notification$Action;" "semanticAction" "I"))))
(defjava "Landroid/app/Notification$Action;" "isContextual" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/app/Notification$Action;" "contextual" "Z"))))
(defjava "Landroid/app/Notification$Action;" "isAuthenticationRequired" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/app/Notification$Action;" "authenticationRequired" "Z"))))
(defjava "Landroid/app/Notification$Action;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Notification$Action;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (f :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/Notification$Action$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification$Action;")
(defjava-field "Landroid/app/Notification$Action$Builder;" "icon" "Landroid/graphics/drawable/Icon;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Notification$Action$Builder;" "title" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/Notification$Action$Builder;" "intent" "Landroid/app/PendingIntent;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Notification$Action$Builder;" "extras" "Landroid/os/Bundle;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/Notification$Action$Builder;" "remoteInputs" "Ljava/util/ArrayList;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Notification$Action$Builder;" "allowGeneratedReplies" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/app/Notification$Action$Builder;" "contextual" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/app/Notification$Action$Builder;" "authenticationRequired" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/app/Notification$Action$Builder;" "semanticAction" "I" :type :jint :access
  (:private))
(defjava "Landroid/app/Notification$Action$Builder;" "<init>"
  "(Landroid/graphics/drawable/Icon;Ljava/lang/CharSequence;Landroid/app/PendingIntent;)V"
  :ret :void
  :args ((icon :jobject) (title :jobject) (intent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/Notification$Action$Builder;" "extras" "Landroid/os/Bundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/Notification$Action$Builder;" "remoteInputs" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-boolean this "Landroid/app/Notification$Action$Builder;" "allowGeneratedReplies" "Z" 1)
    (dex-iput-object this "Landroid/app/Notification$Action$Builder;" "icon" "Landroid/graphics/drawable/Icon;"
      icon)
    (dex-iput-object this "Landroid/app/Notification$Action$Builder;" "title" "Ljava/lang/CharSequence;" title)
    (dex-iput-object this "Landroid/app/Notification$Action$Builder;" "intent" "Landroid/app/PendingIntent;"
      intent)))
(defjava "Landroid/app/Notification$Action$Builder;" "<init>"
  "(ILjava/lang/CharSequence;Landroid/app/PendingIntent;)V"
  :ret :void
  :args ((icon :jint) (title :jobject) (intent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$Action$Builder;" "<init>"
      "(Landroid/graphics/drawable/Icon;Ljava/lang/CharSequence;Landroid/app/PendingIntent;)V"
      (if
        (dex-if-nez icon)
        (dex-invoke-static "Landroid/graphics/drawable/Icon;" "createWithResource"
          "(Ljava/lang/String;I)Landroid/graphics/drawable/Icon;"
          (dex-const-string "")
          icon)
        0)
      title
      intent)))
(defjava "Landroid/app/Notification$Action$Builder;" "<init>" "(Landroid/app/Notification$Action;)V" :ret :void
  :args ((action :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$Action$Builder;" "<init>"
      "(Landroid/graphics/drawable/Icon;Ljava/lang/CharSequence;Landroid/app/PendingIntent;)V"
      (dex-iget-object action "Landroid/app/Notification$Action;" "iconObject"
        "Landroid/graphics/drawable/Icon;")
      (dex-iget-object action "Landroid/app/Notification$Action;" "title" "Ljava/lang/CharSequence;")
      (dex-iget-object action "Landroid/app/Notification$Action;" "actionIntent" "Landroid/app/PendingIntent;"))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "extras" "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putAll"
      "(Landroid/os/Bundle;)V"
      (dex-iget-object action "Landroid/app/Notification$Action;" "extras" "Landroid/os/Bundle;"))
    (when
      (dex-if-nez
        (dex-iget-object action "Landroid/app/Notification$Action;" "remoteInputs" "[Landroid/app/RemoteInput;"))
      (let
        ((%array-3 (dex-iget-object action "Landroid/app/Notification$Action;" "remoteInputs" "[Landroid/app/RemoteInput;"))
          (%i-4 0)
          (r 0))
        (block break-1
          (loop
            (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
            (setq r (dex-aget-object %array-3 %i-4))
            (block continue-2
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "remoteInputs"
                  "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "add"
                "(Ljava/lang/Object;)Z"
                r))
            (setq %i-4 (dex-add-int %i-4 1))))))
    (dex-iput-boolean this "Landroid/app/Notification$Action$Builder;" "allowGeneratedReplies" "Z"
      (dex-iget-boolean action "Landroid/app/Notification$Action;" "allowGeneratedReplies" "Z"))
    (dex-iput this "Landroid/app/Notification$Action$Builder;" "semanticAction" "I"
      (dex-iget action "Landroid/app/Notification$Action;" "semanticAction" "I"))
    (dex-iput-boolean this "Landroid/app/Notification$Action$Builder;" "contextual" "Z"
      (dex-iget-boolean action "Landroid/app/Notification$Action;" "contextual" "Z"))
    (dex-iput-boolean this "Landroid/app/Notification$Action$Builder;" "authenticationRequired" "Z"
      (dex-iget-boolean action "Landroid/app/Notification$Action;" "authenticationRequired" "Z"))))
(defjava "Landroid/app/Notification$Action$Builder;" "addExtras"
  "(Landroid/os/Bundle;)Landroid/app/Notification$Action$Builder;"
  :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez extras)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "extras" "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "putAll"
        "(Landroid/os/Bundle;)V"
        extras))
    (return-from method this)))
(defjava "Landroid/app/Notification$Action$Builder;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/app/Notification$Action$Builder;" "addRemoteInput"
  "(Landroid/app/RemoteInput;)Landroid/app/Notification$Action$Builder;"
  :ret :jobject
  :args ((remote-input :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "remoteInputs" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      remote-input)
    (return-from method this)))
(defjava "Landroid/app/Notification$Action$Builder;" "setAllowGeneratedReplies"
  "(Z)Landroid/app/Notification$Action$Builder;"
  :ret :jobject
  :args ((allow-generated-replies :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/Notification$Action$Builder;" "allowGeneratedReplies" "Z"
      allow-generated-replies)
    (return-from method this)))
(defjava "Landroid/app/Notification$Action$Builder;" "setSemanticAction"
  "(I)Landroid/app/Notification$Action$Builder;"
  :ret :jobject
  :args ((semantic-action :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/app/Notification$Action$Builder;" "semanticAction" "I" semantic-action)
    (return-from method this)))
(defjava "Landroid/app/Notification$Action$Builder;" "setContextual"
  "(Z)Landroid/app/Notification$Action$Builder;"
  :ret :jobject
  :args ((is-contextual :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/Notification$Action$Builder;" "contextual" "Z" is-contextual)
    (return-from method this)))
(defjava "Landroid/app/Notification$Action$Builder;" "setAuthenticationRequired"
  "(Z)Landroid/app/Notification$Action$Builder;"
  :ret :jobject
  :args ((authentication-required :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/Notification$Action$Builder;" "authenticationRequired" "Z"
      authentication-required)
    (return-from method this)))
(defjava "Landroid/app/Notification$Action$Builder;" "build" "()Landroid/app/Notification$Action;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/app/Notification$Action;"))) (dex-invoke-direct %new-1 "Landroid/app/Notification$Action;" "<init>" "(Landroid/graphics/drawable/Icon;Ljava/lang/CharSequence;Landroid/app/PendingIntent;)V" (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "icon" "Landroid/graphics/drawable/Icon;") (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "title" "Ljava/lang/CharSequence;") (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "intent" "Landroid/app/PendingIntent;")) %new-1)))
      (when
        (and
          (dex-if-nez
            (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "icon"
              "Landroid/graphics/drawable/Icon;"))
          (dex-if-eq
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "icon"
                "Landroid/graphics/drawable/Icon;")
              "Landroid/graphics/drawable/Icon;"
              "getType"
              "()I")
            (dex-sget "Landroid/graphics/drawable/Icon;" "TYPE_RESOURCE" "I")))
        (dex-iput a "Landroid/app/Notification$Action;" "icon" "I"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "icon"
              "Landroid/graphics/drawable/Icon;")
            "Landroid/graphics/drawable/Icon;"
            "getResId"
            "()I")))
      (dex-invoke-virtual
        (dex-iget-object a "Landroid/app/Notification$Action;" "extras" "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "putAll"
        "(Landroid/os/Bundle;)V"
        (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "extras" "Landroid/os/Bundle;"))
      (dex-iput-object a "Landroid/app/Notification$Action;" "remoteInputs" "[Landroid/app/RemoteInput;"
        (if
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "remoteInputs"
                "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "isEmpty"
              "()Z"))
          0
          (dex-check-cast "[Landroid/app/RemoteInput;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Notification$Action$Builder;" "remoteInputs"
                "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "toArray"
              "([Ljava/lang/Object;)[Ljava/lang/Object;"
              (dex-new-array "[Landroid/app/RemoteInput;" 0)))))
      (dex-iput-boolean a "Landroid/app/Notification$Action;" "allowGeneratedReplies" "Z"
        (dex-iget-boolean this "Landroid/app/Notification$Action$Builder;" "allowGeneratedReplies" "Z"))
      (dex-iput a "Landroid/app/Notification$Action;" "semanticAction" "I"
        (dex-iget this "Landroid/app/Notification$Action$Builder;" "semanticAction" "I"))
      (dex-iput-boolean a "Landroid/app/Notification$Action;" "contextual" "Z"
        (dex-iget-boolean this "Landroid/app/Notification$Action$Builder;" "contextual" "Z"))
      (dex-iput-boolean a "Landroid/app/Notification$Action;" "authenticationRequired" "Z"
        (dex-iget-boolean this "Landroid/app/Notification$Action$Builder;" "authenticationRequired" "Z"))
      (return-from method a))))
(defjava-class "Landroid/app/Notification$BubbleMetadata;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :static :final)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification;")
(defjava-field "Landroid/app/Notification$BubbleMetadata;" "intent" "Landroid/app/PendingIntent;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/app/Notification$BubbleMetadata;" "deleteIntent" "Landroid/app/PendingIntent;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/app/Notification$BubbleMetadata;" "icon" "Landroid/graphics/drawable/Icon;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/app/Notification$BubbleMetadata;" "shortcutId" "Ljava/lang/String;" :type :jstring
  :access (:private))
(defjava-field "Landroid/app/Notification$BubbleMetadata;" "desiredHeight" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/Notification$BubbleMetadata;" "desiredHeightResId" "I" :type :jint :access
  (:private))
(defjava-field "Landroid/app/Notification$BubbleMetadata;" "autoExpand" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/app/Notification$BubbleMetadata;" "suppressNotification" "Z" :type :jboolean :access
  (:private))
(defjava "Landroid/app/Notification$BubbleMetadata;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/Notification$BubbleMetadata;" "getIntent" "()Landroid/app/PendingIntent;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$BubbleMetadata;" "intent" "Landroid/app/PendingIntent;"))))
(defjava "Landroid/app/Notification$BubbleMetadata;" "getDeleteIntent" "()Landroid/app/PendingIntent;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$BubbleMetadata;" "deleteIntent"
        "Landroid/app/PendingIntent;"))))
(defjava "Landroid/app/Notification$BubbleMetadata;" "getIcon" "()Landroid/graphics/drawable/Icon;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$BubbleMetadata;" "icon"
        "Landroid/graphics/drawable/Icon;"))))
(defjava "Landroid/app/Notification$BubbleMetadata;" "getShortcutId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$BubbleMetadata;" "shortcutId" "Ljava/lang/String;"))))
(defjava "Landroid/app/Notification$BubbleMetadata;" "getDesiredHeight" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/app/Notification$BubbleMetadata;" "desiredHeight" "I"))))
(defjava "Landroid/app/Notification$BubbleMetadata;" "getDesiredHeightResId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/app/Notification$BubbleMetadata;" "desiredHeightResId" "I"))))
(defjava "Landroid/app/Notification$BubbleMetadata;" "getAutoExpandBubble" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/app/Notification$BubbleMetadata;" "autoExpand" "Z"))))
(defjava "Landroid/app/Notification$BubbleMetadata;" "isNotificationSuppressed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/app/Notification$BubbleMetadata;" "suppressNotification" "Z"))))
(defjava "Landroid/app/Notification$BubbleMetadata;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Notification$BubbleMetadata;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (f :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/Notification$BubbleMetadata$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification$BubbleMetadata;")
(defjava-field "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
  "Landroid/app/Notification$BubbleMetadata;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/app/Notification$BubbleMetadata$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
      "Landroid/app/Notification$BubbleMetadata;"
      (let
        ((%new-1 (dex-new-instance "Landroid/app/Notification$BubbleMetadata;")))
        (dex-invoke-direct %new-1 "Landroid/app/Notification$BubbleMetadata;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/Notification$BubbleMetadata$Builder;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((shortcut-id :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
      "Landroid/app/Notification$BubbleMetadata;"
      (let
        ((%new-1 (dex-new-instance "Landroid/app/Notification$BubbleMetadata;")))
        (dex-invoke-direct %new-1 "Landroid/app/Notification$BubbleMetadata;" "<init>" "()V")
        %new-1))
    (let*
      ((%object-2 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput-object %object-2 "Landroid/app/Notification$BubbleMetadata;" "shortcutId" "Ljava/lang/String;"
        shortcut-id))))
(defjava "Landroid/app/Notification$BubbleMetadata$Builder;" "<init>"
  "(Landroid/app/PendingIntent;Landroid/graphics/drawable/Icon;)V"
  :ret :void
  :args ((intent :jobject) (icon :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
      "Landroid/app/Notification$BubbleMetadata;"
      (let
        ((%new-1 (dex-new-instance "Landroid/app/Notification$BubbleMetadata;")))
        (dex-invoke-direct %new-1 "Landroid/app/Notification$BubbleMetadata;" "<init>" "()V")
        %new-1))
    (let*
      ((%object-2 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput-object %object-2 "Landroid/app/Notification$BubbleMetadata;" "intent"
        "Landroid/app/PendingIntent;"
        intent))
    (let*
      ((%object-3 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput-object %object-3 "Landroid/app/Notification$BubbleMetadata;" "icon"
        "Landroid/graphics/drawable/Icon;"
        icon))))
(defjava "Landroid/app/Notification$BubbleMetadata$Builder;" "setIntent"
  "(Landroid/app/PendingIntent;)Landroid/app/Notification$BubbleMetadata$Builder;"
  :ret :jobject
  :args ((intent :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput-object %object-1 "Landroid/app/Notification$BubbleMetadata;" "intent"
        "Landroid/app/PendingIntent;"
        intent))
    (return-from method this)))
(defjava "Landroid/app/Notification$BubbleMetadata$Builder;" "setIcon"
  "(Landroid/graphics/drawable/Icon;)Landroid/app/Notification$BubbleMetadata$Builder;"
  :ret :jobject
  :args ((icon :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput-object %object-1 "Landroid/app/Notification$BubbleMetadata;" "icon"
        "Landroid/graphics/drawable/Icon;"
        icon))
    (return-from method this)))
(defjava "Landroid/app/Notification$BubbleMetadata$Builder;" "setDeleteIntent"
  "(Landroid/app/PendingIntent;)Landroid/app/Notification$BubbleMetadata$Builder;"
  :ret :jobject
  :args ((delete-intent :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput-object %object-1 "Landroid/app/Notification$BubbleMetadata;" "deleteIntent"
        "Landroid/app/PendingIntent;"
        delete-intent))
    (return-from method this)))
(defjava "Landroid/app/Notification$BubbleMetadata$Builder;" "setDesiredHeight"
  "(I)Landroid/app/Notification$BubbleMetadata$Builder;"
  :ret :jobject
  :args ((height :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput %object-1 "Landroid/app/Notification$BubbleMetadata;" "desiredHeight" "I"
        (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" height 0)))
    (let*
      ((%object-2 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput %object-2 "Landroid/app/Notification$BubbleMetadata;" "desiredHeightResId" "I" 0))
    (return-from method this)))
(defjava "Landroid/app/Notification$BubbleMetadata$Builder;" "setDesiredHeightResId"
  "(I)Landroid/app/Notification$BubbleMetadata$Builder;"
  :ret :jobject
  :args ((height-res-id :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput %object-1 "Landroid/app/Notification$BubbleMetadata;" "desiredHeightResId" "I" height-res-id))
    (let*
      ((%object-2 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput %object-2 "Landroid/app/Notification$BubbleMetadata;" "desiredHeight" "I" 0))
    (return-from method this)))
(defjava "Landroid/app/Notification$BubbleMetadata$Builder;" "setAutoExpandBubble"
  "(Z)Landroid/app/Notification$BubbleMetadata$Builder;"
  :ret :jobject
  :args ((should-expand :jboolean))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput-boolean %object-1 "Landroid/app/Notification$BubbleMetadata;" "autoExpand" "Z" should-expand))
    (return-from method this)))
(defjava "Landroid/app/Notification$BubbleMetadata$Builder;" "setSuppressNotification"
  "(Z)Landroid/app/Notification$BubbleMetadata$Builder;"
  :ret :jobject
  :args ((should-suppress-notif :jboolean))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m" "Landroid/app/Notification$BubbleMetadata;")))
      (dex-iput-boolean %object-1 "Landroid/app/Notification$BubbleMetadata;" "suppressNotification" "Z"
        should-suppress-notif))
    (return-from method this)))
(defjava "Landroid/app/Notification$BubbleMetadata$Builder;" "build"
  "()Landroid/app/Notification$BubbleMetadata;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Landroid/app/Notification$BubbleMetadata;"))) (dex-invoke-direct %new-1 "Landroid/app/Notification$BubbleMetadata;" "<init>" "()V") %new-1)))
      (dex-iput-object b "Landroid/app/Notification$BubbleMetadata;" "intent" "Landroid/app/PendingIntent;"
        (dex-iget-object
          (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
            "Landroid/app/Notification$BubbleMetadata;")
          "Landroid/app/Notification$BubbleMetadata;"
          "intent"
          "Landroid/app/PendingIntent;"))
      (dex-iput-object b "Landroid/app/Notification$BubbleMetadata;" "deleteIntent"
        "Landroid/app/PendingIntent;"
        (dex-iget-object
          (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
            "Landroid/app/Notification$BubbleMetadata;")
          "Landroid/app/Notification$BubbleMetadata;"
          "deleteIntent"
          "Landroid/app/PendingIntent;"))
      (dex-iput-object b "Landroid/app/Notification$BubbleMetadata;" "icon" "Landroid/graphics/drawable/Icon;"
        (dex-iget-object
          (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
            "Landroid/app/Notification$BubbleMetadata;")
          "Landroid/app/Notification$BubbleMetadata;"
          "icon"
          "Landroid/graphics/drawable/Icon;"))
      (dex-iput-object b "Landroid/app/Notification$BubbleMetadata;" "shortcutId" "Ljava/lang/String;"
        (dex-iget-object
          (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
            "Landroid/app/Notification$BubbleMetadata;")
          "Landroid/app/Notification$BubbleMetadata;"
          "shortcutId"
          "Ljava/lang/String;"))
      (dex-iput b "Landroid/app/Notification$BubbleMetadata;" "desiredHeight" "I"
        (dex-iget
          (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
            "Landroid/app/Notification$BubbleMetadata;")
          "Landroid/app/Notification$BubbleMetadata;"
          "desiredHeight"
          "I"))
      (dex-iput b "Landroid/app/Notification$BubbleMetadata;" "desiredHeightResId" "I"
        (dex-iget
          (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
            "Landroid/app/Notification$BubbleMetadata;")
          "Landroid/app/Notification$BubbleMetadata;"
          "desiredHeightResId"
          "I"))
      (dex-iput-boolean b "Landroid/app/Notification$BubbleMetadata;" "autoExpand" "Z"
        (dex-iget-boolean
          (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
            "Landroid/app/Notification$BubbleMetadata;")
          "Landroid/app/Notification$BubbleMetadata;"
          "autoExpand"
          "Z"))
      (dex-iput-boolean b "Landroid/app/Notification$BubbleMetadata;" "suppressNotification" "Z"
        (dex-iget-boolean
          (dex-iget-object this "Landroid/app/Notification$BubbleMetadata$Builder;" "m"
            "Landroid/app/Notification$BubbleMetadata;")
          "Landroid/app/Notification$BubbleMetadata;"
          "suppressNotification"
          "Z"))
      (return-from method b))))
(defjava-class "Landroid/app/Notification$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification;")
(defjava-field "Landroid/app/Notification$Builder;" "context" "Landroid/content/Context;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Notification$Builder;" "actions" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Notification$Builder;" "people" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Notification$Builder;" "style" "Landroid/app/Notification$Style;" :type :jobject
  :access (:private))
(defjava "Landroid/app/Notification$Builder;" "<init>" "(Landroid/content/Context;Ljava/lang/String;)V" :ret
  :void :args
  ((context :jobject) (channel-id :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$Builder;" "<init>"
      "(Landroid/content/Context;Landroid/app/Notification;)V"
      context
      (let
        ((%new-1 (dex-new-instance "Landroid/app/Notification;")))
        (dex-invoke-direct %new-1 "Landroid/app/Notification;" "<init>" "()V")
        %new-1))
    (let*
      ((%object-2 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-2 "Landroid/app/Notification;" "channelId" "Ljava/lang/String;" channel-id))))
(defjava "Landroid/app/Notification$Builder;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$Builder;" "<init>"
      "(Landroid/content/Context;Ljava/lang/String;)V"
      context
      0)))
(defjava "Landroid/app/Notification$Builder;" "<init>" "(Landroid/content/Context;Landroid/app/Notification;)V"
  :ret :void
  :args ((context :jobject) (n :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/Notification$Builder;" "actions" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/Notification$Builder;" "people" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/app/Notification$Builder;" "context" "Landroid/content/Context;" context)
    (dex-iput-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;" n)
    (when
      (dex-if-nez
        (dex-iget-object n "Landroid/app/Notification;" "actions" "[Landroid/app/Notification$Action;"))
      (let
        ((%array-5 (dex-iget-object n "Landroid/app/Notification;" "actions" "[Landroid/app/Notification$Action;"))
          (%i-6 0)
          (a 0))
        (block break-3
          (loop
            (unless (dex-if-lt %i-6 (dex-array-length %array-5)) (return-from break-3))
            (setq a (dex-aget-object %array-5 %i-6))
            (block continue-4
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/app/Notification$Builder;" "actions" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "add"
                "(Ljava/lang/Object;)Z"
                a))
            (setq %i-6 (dex-add-int %i-6 1))))))))
(defjava "Landroid/app/Notification$Builder;" "recoverBuilder"
  "(Landroid/content/Context;Landroid/app/Notification;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((context :jobject) (n :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/Notification$Builder;")))
        (dex-invoke-direct %new-1 "Landroid/app/Notification$Builder;" "<init>"
          "(Landroid/content/Context;Landroid/app/Notification;)V"
          context
          n)
        %new-1))))
(defjava "Landroid/app/Notification$Builder;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;"))))
(defjava "Landroid/app/Notification$Builder;" "setExtras"
  "(Landroid/os/Bundle;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez extras)
      (dex-invoke-virtual
        (dex-iget-object
          (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
          "Landroid/app/Notification;"
          "extras"
          "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "putAll"
        "(Landroid/os/Bundle;)V"
        extras))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "addExtras"
  "(Landroid/os/Bundle;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Notification$Builder;" "setExtras"
        "(Landroid/os/Bundle;)Landroid/app/Notification$Builder;"
        extras))))
(defjava "Landroid/app/Notification$Builder;" "setChannelId"
  "(Ljava/lang/String;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((channel-id :jstring))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "channelId" "Ljava/lang/String;" channel-id))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setSmallIcon" "(I)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((icon :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Notification$Builder;" "setSmallIcon"
        "(Landroid/graphics/drawable/Icon;)Landroid/app/Notification$Builder;"
        (if
          (dex-if-nez icon)
          (dex-invoke-static "Landroid/graphics/drawable/Icon;" "createWithResource"
            "(Landroid/content/Context;I)Landroid/graphics/drawable/Icon;"
            (dex-iget-object this "Landroid/app/Notification$Builder;" "context" "Landroid/content/Context;")
            icon)
          0)))))
(defjava "Landroid/app/Notification$Builder;" "setSmallIcon" "(II)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((icon :jint) (level :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-1 "Landroid/app/Notification;" "iconLevel" "I" level))
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Notification$Builder;" "setSmallIcon"
        "(I)Landroid/app/Notification$Builder;"
        icon))))
(defjava "Landroid/app/Notification$Builder;" "setSmallIcon"
  "(Landroid/graphics/drawable/Icon;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((icon :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "smallIcon" "Landroid/graphics/drawable/Icon;"
        icon))
    (let*
      ((%object-2 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-2 "Landroid/app/Notification;" "icon" "I"
        (if
          (and
            (dex-if-nez icon)
            (dex-if-eq
              (dex-invoke-virtual icon "Landroid/graphics/drawable/Icon;" "getType" "()I")
              (dex-sget "Landroid/graphics/drawable/Icon;" "TYPE_RESOURCE" "I")))
          (dex-invoke-virtual icon "Landroid/graphics/drawable/Icon;" "getResId" "()I")
          0)))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setLargeIcon"
  "(Landroid/graphics/Bitmap;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((b :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "largeIcon" "Landroid/graphics/Bitmap;" b))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setLargeIcon"
  "(Landroid/graphics/drawable/Icon;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((icon :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setContentTitle"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((title :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putCharSequence"
      "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_TITLE" "Ljava/lang/String;")
      title)
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setContentText"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((text :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putCharSequence"
      "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_TEXT" "Ljava/lang/String;")
      text)
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setSubText"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((text :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putCharSequence"
      "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_SUB_TEXT" "Ljava/lang/String;")
      text)
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setContentInfo"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((info :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putCharSequence"
      "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_INFO_TEXT" "Ljava/lang/String;")
      info)
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setSettingsText"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((text :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "settingsText" "Ljava/lang/CharSequence;" text))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setTicker"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((ticker :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "tickerText" "Ljava/lang/CharSequence;" ticker))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setTicker"
  "(Ljava/lang/CharSequence;Landroid/widget/RemoteViews;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((ticker-text :jobject) (views :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Notification$Builder;" "setTicker"
        "(Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;"
        ticker-text))))
(defjava "Landroid/app/Notification$Builder;" "setOngoing" "(Z)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((ongoing :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/Notification$Builder;" "flag"
        "(IZ)Landroid/app/Notification$Builder;"
        (dex-sget "Landroid/app/Notification;" "FLAG_ONGOING_EVENT" "I")
        ongoing))))
(defjava "Landroid/app/Notification$Builder;" "setAutoCancel" "(Z)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((auto-cancel :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/Notification$Builder;" "flag"
        "(IZ)Landroid/app/Notification$Builder;"
        (dex-sget "Landroid/app/Notification;" "FLAG_AUTO_CANCEL" "I")
        auto-cancel))))
(defjava "Landroid/app/Notification$Builder;" "setOnlyAlertOnce" "(Z)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((only-alert-once :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/Notification$Builder;" "flag"
        "(IZ)Landroid/app/Notification$Builder;"
        (dex-sget "Landroid/app/Notification;" "FLAG_ONLY_ALERT_ONCE" "I")
        only-alert-once))))
(defjava "Landroid/app/Notification$Builder;" "setLocalOnly" "(Z)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((local-only :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/Notification$Builder;" "flag"
        "(IZ)Landroid/app/Notification$Builder;"
        (dex-sget "Landroid/app/Notification;" "FLAG_LOCAL_ONLY" "I")
        local-only))))
(defjava "Landroid/app/Notification$Builder;" "setGroupSummary" "(Z)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((is-group-summary :jboolean))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/Notification$Builder;" "flag"
        "(IZ)Landroid/app/Notification$Builder;"
        (dex-sget "Landroid/app/Notification;" "FLAG_GROUP_SUMMARY" "I")
        is-group-summary))))
(defjava "Landroid/app/Notification$Builder;" "flag" "(IZ)Landroid/app/Notification$Builder;" :ret :jobject
  :args ((mask :jint) (value :jboolean))
  :access (:private)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-1 "Landroid/app/Notification;" "flags" "I"
        (if
          (dex-if-nez value)
          (dex-or-int
            (dex-iget
              (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
              "Landroid/app/Notification;"
              "flags"
              "I")
            mask)
          (dex-and-int
            (dex-iget
              (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
              "Landroid/app/Notification;"
              "flags"
              "I")
            (dex-not-int mask)))))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setContentIntent"
  "(Landroid/app/PendingIntent;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((intent :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "contentIntent" "Landroid/app/PendingIntent;"
        intent))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setDeleteIntent"
  "(Landroid/app/PendingIntent;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((intent :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "deleteIntent" "Landroid/app/PendingIntent;"
        intent))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setFullScreenIntent"
  "(Landroid/app/PendingIntent;Z)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((intent :jobject) (high-priority :jboolean))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "fullScreenIntent" "Landroid/app/PendingIntent;"
        intent))
    (return-from method
      (dex-invoke-direct this "Landroid/app/Notification$Builder;" "flag"
        "(IZ)Landroid/app/Notification$Builder;"
        (dex-sget "Landroid/app/Notification;" "FLAG_HIGH_PRIORITY" "I")
        high-priority))))
(defjava "Landroid/app/Notification$Builder;" "setProgress" "(IIZ)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((max :jint) (progress :jint) (indeterminate :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putInt"
      "(Ljava/lang/String;I)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_PROGRESS" "Ljava/lang/String;")
      progress)
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putInt"
      "(Ljava/lang/String;I)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_PROGRESS_MAX" "Ljava/lang/String;")
      max)
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putBoolean"
      "(Ljava/lang/String;Z)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_PROGRESS_INDETERMINATE" "Ljava/lang/String;")
      indeterminate)
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setCategory"
  "(Ljava/lang/String;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((category :jstring))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "category" "Ljava/lang/String;" category))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "addAction"
  "(ILjava/lang/CharSequence;Landroid/app/PendingIntent;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((icon :jint) (title :jobject) (intent :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Notification$Builder;" "addAction"
        "(Landroid/app/Notification$Action;)Landroid/app/Notification$Builder;"
        (let
          ((%new-1 (dex-new-instance "Landroid/app/Notification$Action;")))
          (dex-invoke-direct %new-1 "Landroid/app/Notification$Action;" "<init>"
            "(ILjava/lang/CharSequence;Landroid/app/PendingIntent;)V"
            icon
            title
            intent)
          %new-1)))))
(defjava "Landroid/app/Notification$Builder;" "addAction"
  "(Landroid/app/Notification$Action;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((action :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez action)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Notification$Builder;" "actions" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        action))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "addPerson"
  "(Landroid/app/Person;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((person :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez person)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Notification$Builder;" "people" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "add"
        "(Ljava/lang/Object;)Z"
        person))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "addPerson"
  "(Ljava/lang/String;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((uri :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Notification$Builder;" "addPerson"
        "(Landroid/app/Person;)Landroid/app/Notification$Builder;"
        (dex-invoke-virtual
          (dex-invoke-virtual
            (let
              ((%new-1 (dex-new-instance "Landroid/app/Person$Builder;")))
              (dex-invoke-direct %new-1 "Landroid/app/Person$Builder;" "<init>" "()V")
              %new-1)
            "Landroid/app/Person$Builder;"
            "setUri"
            "(Ljava/lang/String;)Landroid/app/Person$Builder;"
            uri)
          "Landroid/app/Person$Builder;"
          "build"
          "()Landroid/app/Person;")))))
(defjava "Landroid/app/Notification$Builder;" "setStyle"
  "(Landroid/app/Notification$Style;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((style :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget-object this "Landroid/app/Notification$Builder;" "style" "Landroid/app/Notification$Style;")
        style)
      (progn
        (dex-iput-object this "Landroid/app/Notification$Builder;" "style" "Landroid/app/Notification$Style;"
          style)
        (when
          (dex-if-nez style)
          (dex-invoke-virtual style "Landroid/app/Notification$Style;" "setBuilder"
            "(Landroid/app/Notification$Builder;)V"
            this))))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setWhen" "(J)Landroid/app/Notification$Builder;" :ret :jobject
  :args ((when :jlong))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-wide %object-1 "Landroid/app/Notification;" "when" "J" when))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setShowWhen" "(Z)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((show :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putBoolean"
      "(Ljava/lang/String;Z)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_SHOW_WHEN" "Ljava/lang/String;")
      show)
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setUsesChronometer" "(Z)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((b :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putBoolean"
      "(Ljava/lang/String;Z)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_SHOW_CHRONOMETER" "Ljava/lang/String;")
      b)
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setNumber" "(I)Landroid/app/Notification$Builder;" :ret :jobject
  :args ((number :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-1 "Landroid/app/Notification;" "number" "I" number))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setColor" "(I)Landroid/app/Notification$Builder;" :ret :jobject
  :args ((argb :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-1 "Landroid/app/Notification;" "color" "I" argb))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setColorized" "(Z)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((colorize :jboolean))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putBoolean"
      "(Ljava/lang/String;Z)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_COLORIZED" "Ljava/lang/String;")
      colorize)
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setDefaults" "(I)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((defaults :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-1 "Landroid/app/Notification;" "defaults" "I" defaults))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setPriority" "(I)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((pri :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-1 "Landroid/app/Notification;" "priority" "I" pri))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setVisibility" "(I)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((visibility :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-1 "Landroid/app/Notification;" "visibility" "I" visibility))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setPublicVersion"
  "(Landroid/app/Notification;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((n :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "publicVersion" "Landroid/app/Notification;" n))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setSound"
  "(Landroid/net/Uri;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((sound :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "sound" "Landroid/net/Uri;" sound))
    (let*
      ((%object-2 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-2 "Landroid/app/Notification;" "audioAttributes"
        "Landroid/media/AudioAttributes;"
        (dex-sget-object "Landroid/app/Notification;" "AUDIO_ATTRIBUTES_DEFAULT"
          "Landroid/media/AudioAttributes;")))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setSound"
  "(Landroid/net/Uri;Landroid/media/AudioAttributes;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((sound :jobject) (audio-attributes :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "sound" "Landroid/net/Uri;" sound))
    (let*
      ((%object-2 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-2 "Landroid/app/Notification;" "audioAttributes"
        "Landroid/media/AudioAttributes;"
        audio-attributes))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setVibrate" "([J)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((pattern :jarray))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "vibrate" "[J" pattern))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setLights" "(III)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((argb :jint) (on-ms :jint) (off-ms :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-1 "Landroid/app/Notification;" "ledARGB" "I" argb))
    (let*
      ((%object-2 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-2 "Landroid/app/Notification;" "ledOnMS" "I" on-ms))
    (let*
      ((%object-3 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-3 "Landroid/app/Notification;" "ledOffMS" "I" off-ms))
    (return-from method
      (dex-invoke-direct this "Landroid/app/Notification$Builder;" "flag"
        "(IZ)Landroid/app/Notification$Builder;"
        (dex-sget "Landroid/app/Notification;" "FLAG_SHOW_LIGHTS" "I")
        (b2i (or (or (dex-if-nez argb) (dex-if-nez on-ms)) (dex-if-nez off-ms)))))))
(defjava "Landroid/app/Notification$Builder;" "setGroup"
  "(Ljava/lang/String;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((group-key :jstring))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "group" "Ljava/lang/String;" group-key))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setGroupAlertBehavior" "(I)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((group-alert-behavior :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-1 "Landroid/app/Notification;" "groupAlertBehavior" "I" group-alert-behavior))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setSortKey"
  "(Ljava/lang/String;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((sort-key :jstring))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "sortKey" "Ljava/lang/String;" sort-key))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setShortcutId"
  "(Ljava/lang/String;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((shortcut-id :jstring))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "shortcutId" "Ljava/lang/String;" shortcut-id))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setLocusId"
  "(Landroid/content/LocusId;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((locus-id :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "locusId" "Landroid/content/LocusId;" locus-id))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setBubbleMetadata"
  "(Landroid/app/Notification$BubbleMetadata;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((data :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "bubbleMetadata"
        "Landroid/app/Notification$BubbleMetadata;"
        data))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setBadgeIconType" "(I)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((icon :jint))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput %object-1 "Landroid/app/Notification;" "badgeIconType" "I" icon))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setTimeoutAfter" "(J)Landroid/app/Notification$Builder;" :ret
  :jobject :args
  ((duration-ms :jlong))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-wide %object-1 "Landroid/app/Notification;" "timeoutAfter" "J" duration-ms))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setForegroundServiceBehavior"
  "(I)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((behavior :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setAllowSystemGeneratedContextualActions"
  "(Z)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((allowed :jboolean))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-boolean %object-1 "Landroid/app/Notification;" "allowSystemGeneratedContextualActions" "Z"
        allowed))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setRemoteInputHistory"
  "([Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((text :jarray))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "extras"
        "Landroid/os/Bundle;")
      "Landroid/os/Bundle;"
      "putCharSequenceArray"
      "(Ljava/lang/String;[Ljava/lang/CharSequence;)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_REMOTE_INPUT_HISTORY" "Ljava/lang/String;")
      text)
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setContent"
  "(Landroid/widget/RemoteViews;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((views :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Notification$Builder;" "setCustomContentView"
        "(Landroid/widget/RemoteViews;)Landroid/app/Notification$Builder;"
        views))))
(defjava "Landroid/app/Notification$Builder;" "setCustomContentView"
  "(Landroid/widget/RemoteViews;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((content-view :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "contentView" "Landroid/widget/RemoteViews;"
        content-view))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setCustomBigContentView"
  "(Landroid/widget/RemoteViews;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((content-view :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "bigContentView" "Landroid/widget/RemoteViews;"
        content-view))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "setCustomHeadsUpContentView"
  "(Landroid/widget/RemoteViews;)Landroid/app/Notification$Builder;"
  :ret :jobject
  :args ((content-view :jobject))
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "headsUpContentView"
        "Landroid/widget/RemoteViews;"
        content-view))
    (return-from method this)))
(defjava "Landroid/app/Notification$Builder;" "createContentView" "()Landroid/widget/RemoteViews;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "contentView"
        "Landroid/widget/RemoteViews;"))))
(defjava "Landroid/app/Notification$Builder;" "createBigContentView" "()Landroid/widget/RemoteViews;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "bigContentView"
        "Landroid/widget/RemoteViews;"))))
(defjava "Landroid/app/Notification$Builder;" "createHeadsUpContentView" "()Landroid/widget/RemoteViews;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
        "Landroid/app/Notification;"
        "headsUpContentView"
        "Landroid/widget/RemoteViews;"))))
(defjava "Landroid/app/Notification$Builder;" "build" "()Landroid/app/Notification;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let*
      ((%object-1 (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")))
      (dex-iput-object %object-1 "Landroid/app/Notification;" "actions" "[Landroid/app/Notification$Action;"
        (if
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Notification$Builder;" "actions" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "isEmpty"
              "()Z"))
          0
          (dex-check-cast "[Landroid/app/Notification$Action;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Notification$Builder;" "actions" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "toArray"
              "([Ljava/lang/Object;)[Ljava/lang/Object;"
              (dex-new-array "[Landroid/app/Notification$Action;" 0))))))
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/Notification$Builder;" "people" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "isEmpty"
            "()Z")))
      (dex-invoke-virtual
        (dex-iget-object
          (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
          "Landroid/app/Notification;"
          "extras"
          "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "putParcelableArrayList"
        "(Ljava/lang/String;Ljava/util/ArrayList;)V"
        (dex-sget-object "Landroid/app/Notification;" "EXTRA_PEOPLE_LIST" "Ljava/lang/String;")
        (let
          ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
          (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
            (dex-iget-object this "Landroid/app/Notification$Builder;" "people" "Ljava/util/ArrayList;"))
          %new-2)))
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/app/Notification$Builder;" "style" "Landroid/app/Notification$Style;"))
      (progn
        (dex-invoke-virtual
          (dex-iget-object
            (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
            "Landroid/app/Notification;"
            "extras"
            "Landroid/os/Bundle;")
          "Landroid/os/Bundle;"
          "putString"
          "(Ljava/lang/String;Ljava/lang/String;)V"
          (dex-sget-object "Landroid/app/Notification;" "EXTRA_TEMPLATE" "Ljava/lang/String;")
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/Notification$Builder;" "style"
                "Landroid/app/Notification$Style;")
              "Landroid/app/Notification$Style;"
              "getClass"
              "()Ljava/lang/Class;")
            "Ljava/lang/Class;"
            "getName"
            "()Ljava/lang/String;"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Notification$Builder;" "style" "Landroid/app/Notification$Style;")
          "Landroid/app/Notification$Style;"
          "addExtras"
          "(Landroid/os/Bundle;)V"
          (dex-iget-object
            (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;")
            "Landroid/app/Notification;"
            "extras"
            "Landroid/os/Bundle;"))))
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$Builder;" "n" "Landroid/app/Notification;"))))
(defjava "Landroid/app/Notification$Builder;" "getNotification" "()Landroid/app/Notification;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Notification$Builder;" "build" "()Landroid/app/Notification;"))))
(defjava-class "Landroid/app/Notification$Style;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification;")
(defjava-field "Landroid/app/Notification$Style;" "mBuilder" "Landroid/app/Notification$Builder;" :type
  :jobject :access
  (:protected))
(defjava-field "Landroid/app/Notification$Style;" "bigContentTitle" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private))
(defjava-field "Landroid/app/Notification$Style;" "summaryText" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private))
(defjava "Landroid/app/Notification$Style;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/Notification$Style;" "internalSetBigContentTitle" "(Ljava/lang/CharSequence;)V" :ret
  :void :args
  ((title :jobject))
  :access (:protected)
  (block method
    (dex-iput-object this "Landroid/app/Notification$Style;" "bigContentTitle" "Ljava/lang/CharSequence;" title)))
(defjava "Landroid/app/Notification$Style;" "internalSetSummaryText" "(Ljava/lang/CharSequence;)V" :ret :void
  :args ((cs :jobject))
  :access (:protected)
  (block method
    (dex-iput-object this "Landroid/app/Notification$Style;" "summaryText" "Ljava/lang/CharSequence;" cs)))
(defjava "Landroid/app/Notification$Style;" "setBuilder" "(Landroid/app/Notification$Builder;)V" :ret :void
  :args ((builder :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-ne
        (dex-iget-object this "Landroid/app/Notification$Style;" "mBuilder"
          "Landroid/app/Notification$Builder;")
        builder)
      (progn
        (dex-iput-object this "Landroid/app/Notification$Style;" "mBuilder"
          "Landroid/app/Notification$Builder;"
          builder)
        (when
          (dex-if-nez builder)
          (dex-invoke-virtual builder "Landroid/app/Notification$Builder;" "setStyle"
            "(Landroid/app/Notification$Style;)Landroid/app/Notification$Builder;"
            this))))))
(defjava "Landroid/app/Notification$Style;" "checkBuilder" "()V" :ret :void :args
  ()
  :access (:protected)
  (block method
    (when
      (dex-if-eqz
        (dex-iget-object this "Landroid/app/Notification$Style;" "mBuilder"
          "Landroid/app/Notification$Builder;"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Style requires a valid Builder object"))
          %new-1)))))
(defjava "Landroid/app/Notification$Style;" "build" "()Landroid/app/Notification;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Notification$Style;" "checkBuilder" "()V")
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Notification$Style;" "mBuilder"
          "Landroid/app/Notification$Builder;")
        "Landroid/app/Notification$Builder;"
        "build"
        "()Landroid/app/Notification;"))))
(defjava "Landroid/app/Notification$Style;" "addExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/app/Notification$Style;" "bigContentTitle" "Ljava/lang/CharSequence;"))
      (dex-invoke-virtual extras "Landroid/os/Bundle;" "putCharSequence"
        "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
        (dex-sget-object "Landroid/app/Notification;" "EXTRA_TITLE_BIG" "Ljava/lang/String;")
        (dex-iget-object this "Landroid/app/Notification$Style;" "bigContentTitle" "Ljava/lang/CharSequence;")))
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/app/Notification$Style;" "summaryText" "Ljava/lang/CharSequence;"))
      (dex-invoke-virtual extras "Landroid/os/Bundle;" "putCharSequence"
        "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
        (dex-sget-object "Landroid/app/Notification;" "EXTRA_SUMMARY_TEXT" "Ljava/lang/String;")
        (dex-iget-object this "Landroid/app/Notification$Style;" "summaryText" "Ljava/lang/CharSequence;")))))
(defjava-class "Landroid/app/Notification$BigTextStyle;" :super "Landroid/app/Notification$Style;" :access
  (:public :static)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification;")
(defjava-field "Landroid/app/Notification$BigTextStyle;" "bigText" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private))
(defjava "Landroid/app/Notification$BigTextStyle;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/app/Notification$Style;" "<init>" "()V")))
(defjava "Landroid/app/Notification$BigTextStyle;" "<init>" "(Landroid/app/Notification$Builder;)V" :ret :void
  :args ((builder :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$Style;" "<init>" "()V")
    (dex-invoke-virtual this "Landroid/app/Notification$BigTextStyle;" "setBuilder"
      "(Landroid/app/Notification$Builder;)V"
      builder)))
(defjava "Landroid/app/Notification$BigTextStyle;" "setBigContentTitle"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$BigTextStyle;"
  :ret :jobject
  :args ((title :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Notification$BigTextStyle;" "internalSetBigContentTitle"
      "(Ljava/lang/CharSequence;)V"
      title)
    (return-from method this)))
(defjava "Landroid/app/Notification$BigTextStyle;" "setSummaryText"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$BigTextStyle;"
  :ret :jobject
  :args ((cs :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Notification$BigTextStyle;" "internalSetSummaryText"
      "(Ljava/lang/CharSequence;)V"
      cs)
    (return-from method this)))
(defjava "Landroid/app/Notification$BigTextStyle;" "bigText"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$BigTextStyle;"
  :ret :jobject
  :args ((cs :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Notification$BigTextStyle;" "bigText" "Ljava/lang/CharSequence;" cs)
    (return-from method this)))
(defjava "Landroid/app/Notification$BigTextStyle;" "addExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  (block method
    (dex-invoke-super this "Landroid/app/Notification$Style;" "addExtras" "(Landroid/os/Bundle;)V" extras)
    (dex-invoke-virtual extras "Landroid/os/Bundle;" "putCharSequence"
      "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_BIG_TEXT" "Ljava/lang/String;")
      (dex-iget-object this "Landroid/app/Notification$BigTextStyle;" "bigText" "Ljava/lang/CharSequence;"))))
(defjava-class "Landroid/app/Notification$BigPictureStyle;" :super "Landroid/app/Notification$Style;" :access
  (:public :static)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification;")
(defjava-field "Landroid/app/Notification$BigPictureStyle;" "picture" "Landroid/graphics/drawable/Icon;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/app/Notification$BigPictureStyle;" "contentDescription" "Ljava/lang/CharSequence;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/app/Notification$BigPictureStyle;" "showWhenCollapsed" "Z" :type :jboolean :access
  (:private))
(defjava "Landroid/app/Notification$BigPictureStyle;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/app/Notification$Style;" "<init>" "()V")))
(defjava "Landroid/app/Notification$BigPictureStyle;" "<init>" "(Landroid/app/Notification$Builder;)V" :ret
  :void :args
  ((builder :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$Style;" "<init>" "()V")
    (dex-invoke-virtual this "Landroid/app/Notification$BigPictureStyle;" "setBuilder"
      "(Landroid/app/Notification$Builder;)V"
      builder)))
(defjava "Landroid/app/Notification$BigPictureStyle;" "setBigContentTitle"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$BigPictureStyle;"
  :ret :jobject
  :args ((title :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Notification$BigPictureStyle;" "internalSetBigContentTitle"
      "(Ljava/lang/CharSequence;)V"
      title)
    (return-from method this)))
(defjava "Landroid/app/Notification$BigPictureStyle;" "setSummaryText"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$BigPictureStyle;"
  :ret :jobject
  :args ((cs :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Notification$BigPictureStyle;" "internalSetSummaryText"
      "(Ljava/lang/CharSequence;)V"
      cs)
    (return-from method this)))
(defjava "Landroid/app/Notification$BigPictureStyle;" "setContentDescription"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$BigPictureStyle;"
  :ret :jobject
  :args ((content-description :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Notification$BigPictureStyle;" "contentDescription"
      "Ljava/lang/CharSequence;"
      content-description)
    (return-from method this)))
(defjava "Landroid/app/Notification$BigPictureStyle;" "bigPicture"
  "(Landroid/graphics/Bitmap;)Landroid/app/Notification$BigPictureStyle;"
  :ret :jobject
  :args ((b :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Notification$BigPictureStyle;" "picture"
      "Landroid/graphics/drawable/Icon;"
      (if
        (dex-if-nez b)
        (dex-invoke-static "Landroid/graphics/drawable/Icon;" "createWithBitmap"
          "(Landroid/graphics/Bitmap;)Landroid/graphics/drawable/Icon;"
          b)
        0))
    (return-from method this)))
(defjava "Landroid/app/Notification$BigPictureStyle;" "bigPicture"
  "(Landroid/graphics/drawable/Icon;)Landroid/app/Notification$BigPictureStyle;"
  :ret :jobject
  :args ((icon :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Notification$BigPictureStyle;" "picture"
      "Landroid/graphics/drawable/Icon;"
      icon)
    (return-from method this)))
(defjava "Landroid/app/Notification$BigPictureStyle;" "bigLargeIcon"
  "(Landroid/graphics/Bitmap;)Landroid/app/Notification$BigPictureStyle;"
  :ret :jobject
  :args ((b :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/Notification$BigPictureStyle;" "bigLargeIcon"
  "(Landroid/graphics/drawable/Icon;)Landroid/app/Notification$BigPictureStyle;"
  :ret :jobject
  :args ((icon :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/Notification$BigPictureStyle;" "showBigPictureWhenCollapsed"
  "(Z)Landroid/app/Notification$BigPictureStyle;"
  :ret :jobject
  :args ((show :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/Notification$BigPictureStyle;" "showWhenCollapsed" "Z" show)
    (return-from method this)))
(defjava "Landroid/app/Notification$BigPictureStyle;" "addExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  (block method
    (dex-invoke-super this "Landroid/app/Notification$Style;" "addExtras" "(Landroid/os/Bundle;)V" extras)
    (dex-invoke-virtual extras "Landroid/os/Bundle;" "putParcelable"
      "(Ljava/lang/String;Landroid/os/Parcelable;)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_PICTURE_ICON" "Ljava/lang/String;")
      (dex-iget-object this "Landroid/app/Notification$BigPictureStyle;" "picture"
        "Landroid/graphics/drawable/Icon;"))
    (dex-invoke-virtual extras "Landroid/os/Bundle;" "putCharSequence"
      "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_PICTURE_CONTENT_DESCRIPTION" "Ljava/lang/String;")
      (dex-iget-object this "Landroid/app/Notification$BigPictureStyle;" "contentDescription"
        "Ljava/lang/CharSequence;"))
    (dex-invoke-virtual extras "Landroid/os/Bundle;" "putBoolean" "(Ljava/lang/String;Z)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_SHOW_BIG_PICTURE_WHEN_COLLAPSED"
        "Ljava/lang/String;")
      (dex-iget-boolean this "Landroid/app/Notification$BigPictureStyle;" "showWhenCollapsed" "Z"))))
(defjava-class "Landroid/app/Notification$InboxStyle;" :super "Landroid/app/Notification$Style;" :access
  (:public :static)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification;")
(defjava-field "Landroid/app/Notification$InboxStyle;" "lines" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/Notification$InboxStyle;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$Style;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/Notification$InboxStyle;" "lines" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/Notification$InboxStyle;" "<init>" "(Landroid/app/Notification$Builder;)V" :ret :void
  :args ((builder :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$Style;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/Notification$InboxStyle;" "lines" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-invoke-virtual this "Landroid/app/Notification$InboxStyle;" "setBuilder"
      "(Landroid/app/Notification$Builder;)V"
      builder)))
(defjava "Landroid/app/Notification$InboxStyle;" "setBigContentTitle"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$InboxStyle;"
  :ret :jobject
  :args ((title :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Notification$InboxStyle;" "internalSetBigContentTitle"
      "(Ljava/lang/CharSequence;)V"
      title)
    (return-from method this)))
(defjava "Landroid/app/Notification$InboxStyle;" "setSummaryText"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$InboxStyle;"
  :ret :jobject
  :args ((cs :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Notification$InboxStyle;" "internalSetSummaryText"
      "(Ljava/lang/CharSequence;)V"
      cs)
    (return-from method this)))
(defjava "Landroid/app/Notification$InboxStyle;" "addLine"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$InboxStyle;"
  :ret :jobject
  :args ((cs :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/Notification$InboxStyle;" "lines" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      cs)
    (return-from method this)))
(defjava "Landroid/app/Notification$InboxStyle;" "addExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  (block method
    (dex-invoke-super this "Landroid/app/Notification$Style;" "addExtras" "(Landroid/os/Bundle;)V" extras)
    (dex-invoke-virtual extras "Landroid/os/Bundle;" "putCharSequenceArray"
      "(Ljava/lang/String;[Ljava/lang/CharSequence;)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_TEXT_LINES" "Ljava/lang/String;")
      (dex-check-cast "[Ljava/lang/CharSequence;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Notification$InboxStyle;" "lines" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "toArray"
          "([Ljava/lang/Object;)[Ljava/lang/Object;"
          (dex-new-array "[Ljava/lang/CharSequence;" 0))))))
(defjava-class "Landroid/app/Notification$MediaStyle;" :super "Landroid/app/Notification$Style;" :access
  (:public :static)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification;")
(defjava-field "Landroid/app/Notification$MediaStyle;" "token" "Landroid/media/session/MediaSession$Token;"
  :type :jobject
  :access (:private))
(defjava-field "Landroid/app/Notification$MediaStyle;" "compactActions" "[I" :type :jarray :access (:private))
(defjava "Landroid/app/Notification$MediaStyle;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/app/Notification$Style;" "<init>" "()V")))
(defjava "Landroid/app/Notification$MediaStyle;" "<init>" "(Landroid/app/Notification$Builder;)V" :ret :void
  :args ((builder :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$Style;" "<init>" "()V")
    (dex-invoke-virtual this "Landroid/app/Notification$MediaStyle;" "setBuilder"
      "(Landroid/app/Notification$Builder;)V"
      builder)))
(defjava "Landroid/app/Notification$MediaStyle;" "setMediaSession"
  "(Landroid/media/session/MediaSession$Token;)Landroid/app/Notification$MediaStyle;"
  :ret :jobject
  :args ((token :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Notification$MediaStyle;" "token"
      "Landroid/media/session/MediaSession$Token;"
      token)
    (return-from method this)))
(defjava "Landroid/app/Notification$MediaStyle;" "setShowActionsInCompactView"
  "([I)Landroid/app/Notification$MediaStyle;"
  :ret :jobject
  :args ((actions :jarray))
  :access (:public :varargs)
  (block method
    (dex-iput-object this "Landroid/app/Notification$MediaStyle;" "compactActions" "[I" actions)
    (return-from method this)))
(defjava "Landroid/app/Notification$MediaStyle;" "addExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  (block method
    (dex-invoke-super this "Landroid/app/Notification$Style;" "addExtras" "(Landroid/os/Bundle;)V" extras)
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/app/Notification$MediaStyle;" "token"
          "Landroid/media/session/MediaSession$Token;"))
      (dex-invoke-virtual extras "Landroid/os/Bundle;" "putParcelable"
        "(Ljava/lang/String;Landroid/os/Parcelable;)V"
        (dex-sget-object "Landroid/app/Notification;" "EXTRA_MEDIA_SESSION" "Ljava/lang/String;")
        (dex-iget-object this "Landroid/app/Notification$MediaStyle;" "token"
          "Landroid/media/session/MediaSession$Token;")))
    (when
      (dex-if-nez (dex-iget-object this "Landroid/app/Notification$MediaStyle;" "compactActions" "[I"))
      (dex-invoke-virtual extras "Landroid/os/Bundle;" "putIntArray" "(Ljava/lang/String;[I)V"
        (dex-sget-object "Landroid/app/Notification;" "EXTRA_COMPACT_ACTIONS" "Ljava/lang/String;")
        (dex-iget-object this "Landroid/app/Notification$MediaStyle;" "compactActions" "[I")))))
(defjava-class "Landroid/app/Notification$DecoratedCustomViewStyle;" :super "Landroid/app/Notification$Style;"
  :access (:public :static)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification;")
(defjava "Landroid/app/Notification$DecoratedCustomViewStyle;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/app/Notification$Style;" "<init>" "()V")))
(defjava-class "Landroid/app/Notification$DecoratedMediaCustomViewStyle;" :super
  "Landroid/app/Notification$MediaStyle;"
  :access (:public :static)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification;")
(defjava "Landroid/app/Notification$DecoratedMediaCustomViewStyle;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/app/Notification$MediaStyle;" "<init>" "()V")))
(defjava-class "Landroid/app/Notification$MessagingStyle;" :super "Landroid/app/Notification$Style;" :access
  (:public :static)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification;")
(defjava-field "Landroid/app/Notification$MessagingStyle;" "MAXIMUM_RETAINED_MESSAGES" "I" :type :jint :access
  (:public :static :final)
  :value 25)
(defjava-field "Landroid/app/Notification$MessagingStyle;" "user" "Landroid/app/Person;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Notification$MessagingStyle;" "messages" "Ljava/util/ArrayList;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/Notification$MessagingStyle;" "historicMessages" "Ljava/util/ArrayList;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Notification$MessagingStyle;" "conversationTitle" "Ljava/lang/CharSequence;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/app/Notification$MessagingStyle;" "groupConversation" "Z" :type :jboolean :access
  (:private))
(defjava "Landroid/app/Notification$MessagingStyle;" "<init>" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((user-display-name :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$MessagingStyle;" "<init>" "(Landroid/app/Person;)V"
      (dex-invoke-virtual
        (dex-invoke-virtual
          (let
            ((%new-1 (dex-new-instance "Landroid/app/Person$Builder;")))
            (dex-invoke-direct %new-1 "Landroid/app/Person$Builder;" "<init>" "()V")
            %new-1)
          "Landroid/app/Person$Builder;"
          "setName"
          "(Ljava/lang/CharSequence;)Landroid/app/Person$Builder;"
          user-display-name)
        "Landroid/app/Person$Builder;"
        "build"
        "()Landroid/app/Person;"))))
(defjava "Landroid/app/Notification$MessagingStyle;" "<init>" "(Landroid/app/Person;)V" :ret :void :args
  ((user :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$Style;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/Notification$MessagingStyle;" "messages" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/Notification$MessagingStyle;" "historicMessages"
      "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/app/Notification$MessagingStyle;" "user" "Landroid/app/Person;" user)))
(defjava "Landroid/app/Notification$MessagingStyle;" "getUser" "()Landroid/app/Person;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$MessagingStyle;" "user" "Landroid/app/Person;"))))
(defjava "Landroid/app/Notification$MessagingStyle;" "getUserDisplayName" "()Ljava/lang/CharSequence;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/Notification$MessagingStyle;" "user" "Landroid/app/Person;")
        "Landroid/app/Person;"
        "getName"
        "()Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/Notification$MessagingStyle;" "setConversationTitle"
  "(Ljava/lang/CharSequence;)Landroid/app/Notification$MessagingStyle;"
  :ret :jobject
  :args ((conversation-title :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Notification$MessagingStyle;" "conversationTitle"
      "Ljava/lang/CharSequence;"
      conversation-title)
    (return-from method this)))
(defjava "Landroid/app/Notification$MessagingStyle;" "getConversationTitle" "()Ljava/lang/CharSequence;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$MessagingStyle;" "conversationTitle"
        "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/Notification$MessagingStyle;" "setGroupConversation"
  "(Z)Landroid/app/Notification$MessagingStyle;"
  :ret :jobject
  :args ((is-group-conversation :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/Notification$MessagingStyle;" "groupConversation" "Z"
      is-group-conversation)
    (return-from method this)))
(defjava "Landroid/app/Notification$MessagingStyle;" "isGroupConversation" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-boolean this "Landroid/app/Notification$MessagingStyle;" "groupConversation" "Z"))))
(defjava "Landroid/app/Notification$MessagingStyle;" "addMessage"
  "(Ljava/lang/CharSequence;JLandroid/app/Person;)Landroid/app/Notification$MessagingStyle;"
  :ret :jobject
  :args ((text :jobject) (timestamp :jlong) (sender :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/Notification$MessagingStyle;" "addMessage"
        "(Landroid/app/Notification$MessagingStyle$Message;)Landroid/app/Notification$MessagingStyle;"
        (let
          ((%new-1 (dex-new-instance "Landroid/app/Notification$MessagingStyle$Message;")))
          (dex-invoke-direct %new-1 "Landroid/app/Notification$MessagingStyle$Message;" "<init>"
            "(Ljava/lang/CharSequence;JLandroid/app/Person;)V"
            text
            timestamp
            sender)
          %new-1)))))
(defjava "Landroid/app/Notification$MessagingStyle;" "addMessage"
  "(Landroid/app/Notification$MessagingStyle$Message;)Landroid/app/Notification$MessagingStyle;"
  :ret :jobject
  :args ((message :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/Notification$MessagingStyle;" "add"
        "(Ljava/util/ArrayList;Landroid/app/Notification$MessagingStyle$Message;)Landroid/app/Notification$MessagingStyle;"
        (dex-iget-object this "Landroid/app/Notification$MessagingStyle;" "messages" "Ljava/util/ArrayList;")
        message))))
(defjava "Landroid/app/Notification$MessagingStyle;" "addHistoricMessage"
  "(Landroid/app/Notification$MessagingStyle$Message;)Landroid/app/Notification$MessagingStyle;"
  :ret :jobject
  :args ((message :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/Notification$MessagingStyle;" "add"
        "(Ljava/util/ArrayList;Landroid/app/Notification$MessagingStyle$Message;)Landroid/app/Notification$MessagingStyle;"
        (dex-iget-object this "Landroid/app/Notification$MessagingStyle;" "historicMessages"
          "Ljava/util/ArrayList;")
        message))))
(defjava "Landroid/app/Notification$MessagingStyle;" "getMessages" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$MessagingStyle;" "messages" "Ljava/util/ArrayList;"))))
(defjava "Landroid/app/Notification$MessagingStyle;" "getHistoricMessages" "()Ljava/util/List;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$MessagingStyle;" "historicMessages"
        "Ljava/util/ArrayList;"))))
(defjava "Landroid/app/Notification$MessagingStyle;" "add"
  "(Ljava/util/ArrayList;Landroid/app/Notification$MessagingStyle$Message;)Landroid/app/Notification$MessagingStyle;"
  :ret :jobject
  :args ((list :jobject) (m :jobject))
  :access (:private)
  (block method
    (dex-invoke-virtual list "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" m)
    (when
      (dex-if-gt
        (dex-invoke-virtual list "Ljava/util/ArrayList;" "size" "()I")
        (dex-sget "Landroid/app/Notification$MessagingStyle;" "MAXIMUM_RETAINED_MESSAGES" "I"))
      (dex-check-cast "Landroid/app/Notification$MessagingStyle$Message;"
        (dex-invoke-virtual list "Ljava/util/ArrayList;" "remove" "(I)Ljava/lang/Object;" 0)))
    (return-from method this)))
(defjava "Landroid/app/Notification$MessagingStyle;" "addExtras" "(Landroid/os/Bundle;)V" :ret :void :args
  ((extras :jobject))
  (block method
    (dex-invoke-super this "Landroid/app/Notification$Style;" "addExtras" "(Landroid/os/Bundle;)V" extras)
    (dex-invoke-virtual extras "Landroid/os/Bundle;" "putParcelable"
      "(Ljava/lang/String;Landroid/os/Parcelable;)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_MESSAGING_PERSON" "Ljava/lang/String;")
      (dex-iget-object this "Landroid/app/Notification$MessagingStyle;" "user" "Landroid/app/Person;"))
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/app/Notification$MessagingStyle;" "conversationTitle"
          "Ljava/lang/CharSequence;"))
      (dex-invoke-virtual extras "Landroid/os/Bundle;" "putCharSequence"
        "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
        (dex-sget-object "Landroid/app/Notification;" "EXTRA_CONVERSATION_TITLE" "Ljava/lang/String;")
        (dex-iget-object this "Landroid/app/Notification$MessagingStyle;" "conversationTitle"
          "Ljava/lang/CharSequence;")))
    (dex-invoke-virtual extras "Landroid/os/Bundle;" "putBoolean" "(Ljava/lang/String;Z)V"
      (dex-sget-object "Landroid/app/Notification;" "EXTRA_IS_GROUP_CONVERSATION" "Ljava/lang/String;")
      (dex-iget-boolean this "Landroid/app/Notification$MessagingStyle;" "groupConversation" "Z"))))
(defjava-class "Landroid/app/Notification$MessagingStyle$Message;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/app/Notification.java"
  :outer "Landroid/app/Notification$MessagingStyle;")
(defjava-field "Landroid/app/Notification$MessagingStyle$Message;" "text" "Ljava/lang/CharSequence;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Notification$MessagingStyle$Message;" "timestamp" "J" :type :jlong :access
  (:private :final))
(defjava-field "Landroid/app/Notification$MessagingStyle$Message;" "sender" "Landroid/app/Person;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Notification$MessagingStyle$Message;" "extras" "Landroid/os/Bundle;" :type
  :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Notification$MessagingStyle$Message;" "dataMimeType" "Ljava/lang/String;" :type
  :jstring :access
  (:private))
(defjava-field "Landroid/app/Notification$MessagingStyle$Message;" "dataUri" "Landroid/net/Uri;" :type :jobject
  :access (:private))
(defjava "Landroid/app/Notification$MessagingStyle$Message;" "<init>"
  "(Ljava/lang/CharSequence;JLandroid/app/Person;)V"
  :ret :void
  :args ((text :jobject) (timestamp :jlong) (sender :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/Notification$MessagingStyle$Message;" "extras" "Landroid/os/Bundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/Notification$MessagingStyle$Message;" "text" "Ljava/lang/CharSequence;"
      text)
    (dex-iput-wide this "Landroid/app/Notification$MessagingStyle$Message;" "timestamp" "J" timestamp)
    (dex-iput-object this "Landroid/app/Notification$MessagingStyle$Message;" "sender" "Landroid/app/Person;"
      sender)))
(defjava "Landroid/app/Notification$MessagingStyle$Message;" "<init>"
  "(Ljava/lang/CharSequence;JLjava/lang/CharSequence;)V"
  :ret :void
  :args ((text :jobject) (timestamp :jlong) (sender :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Notification$MessagingStyle$Message;" "<init>"
      "(Ljava/lang/CharSequence;JLandroid/app/Person;)V"
      text
      timestamp
      (if
        (dex-if-nez sender)
        (dex-invoke-virtual
          (dex-invoke-virtual
            (let
              ((%new-1 (dex-new-instance "Landroid/app/Person$Builder;")))
              (dex-invoke-direct %new-1 "Landroid/app/Person$Builder;" "<init>" "()V")
              %new-1)
            "Landroid/app/Person$Builder;"
            "setName"
            "(Ljava/lang/CharSequence;)Landroid/app/Person$Builder;"
            sender)
          "Landroid/app/Person$Builder;"
          "build"
          "()Landroid/app/Person;")
        0))))
(defjava "Landroid/app/Notification$MessagingStyle$Message;" "setData"
  "(Ljava/lang/String;Landroid/net/Uri;)Landroid/app/Notification$MessagingStyle$Message;"
  :ret :jobject
  :args ((data-mime-type :jstring) (data-uri :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Notification$MessagingStyle$Message;" "dataMimeType"
      "Ljava/lang/String;"
      data-mime-type)
    (dex-iput-object this "Landroid/app/Notification$MessagingStyle$Message;" "dataUri" "Landroid/net/Uri;"
      data-uri)
    (return-from method this)))
(defjava "Landroid/app/Notification$MessagingStyle$Message;" "getText" "()Ljava/lang/CharSequence;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$MessagingStyle$Message;" "text"
        "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/Notification$MessagingStyle$Message;" "getTimestamp" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-wide this "Landroid/app/Notification$MessagingStyle$Message;" "timestamp" "J"))))
(defjava "Landroid/app/Notification$MessagingStyle$Message;" "getSenderPerson" "()Landroid/app/Person;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$MessagingStyle$Message;" "sender" "Landroid/app/Person;"))))
(defjava "Landroid/app/Notification$MessagingStyle$Message;" "getSender" "()Ljava/lang/CharSequence;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-iget-object this "Landroid/app/Notification$MessagingStyle$Message;" "sender"
            "Landroid/app/Person;"))
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/Notification$MessagingStyle$Message;" "sender"
            "Landroid/app/Person;")
          "Landroid/app/Person;"
          "getName"
          "()Ljava/lang/CharSequence;")
        0))))
(defjava "Landroid/app/Notification$MessagingStyle$Message;" "getDataMimeType" "()Ljava/lang/String;" :ret
  :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$MessagingStyle$Message;" "dataMimeType"
        "Ljava/lang/String;"))))
(defjava "Landroid/app/Notification$MessagingStyle$Message;" "getDataUri" "()Landroid/net/Uri;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$MessagingStyle$Message;" "dataUri" "Landroid/net/Uri;"))))
(defjava "Landroid/app/Notification$MessagingStyle$Message;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Notification$MessagingStyle$Message;" "extras" "Landroid/os/Bundle;"))))
(defjava-class "Landroid/app/NotificationChannel;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/app/NotificationChannel.java")
(defjava-field "Landroid/app/NotificationChannel;" "DEFAULT_CHANNEL_ID" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "miscellaneous"))
(defjava-field "Landroid/app/NotificationChannel;" "DEFAULT_SOUND" "Landroid/net/Uri;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/app/NotificationChannel;" "id" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/app/NotificationChannel;" "name" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/NotificationChannel;" "description" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/app/NotificationChannel;" "group" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/app/NotificationChannel;" "parentId" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/app/NotificationChannel;" "conversationId" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava-field "Landroid/app/NotificationChannel;" "importance" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/NotificationChannel;" "lightColor" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/NotificationChannel;" "lockscreenVisibility" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/NotificationChannel;" "showBadge" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/NotificationChannel;" "lights" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/NotificationChannel;" "vibration" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/NotificationChannel;" "vibrationPattern" "[J" :type :jarray :access (:private))
(defjava-field "Landroid/app/NotificationChannel;" "sound" "Landroid/net/Uri;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/NotificationChannel;" "audioAttributes" "Landroid/media/AudioAttributes;" :type
  :jobject :access
  (:private))
(defjava "Landroid/app/NotificationChannel;" "<init>" "(Ljava/lang/String;Ljava/lang/CharSequence;I)V" :ret
  :void :args
  ((id :jstring) (name :jobject) (importance :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/app/NotificationChannel;" "lockscreenVisibility" "I"
      (dex-sget "Landroid/app/NotificationManager;" "VISIBILITY_NO_OVERRIDE" "I"))
    (dex-iput-boolean this "Landroid/app/NotificationChannel;" "showBadge" "Z" 1)
    (dex-iput-object this "Landroid/app/NotificationChannel;" "sound" "Landroid/net/Uri;"
      (dex-sget-object "Landroid/app/NotificationChannel;" "DEFAULT_SOUND" "Landroid/net/Uri;"))
    (dex-iput-object this "Landroid/app/NotificationChannel;" "audioAttributes"
      "Landroid/media/AudioAttributes;"
      (dex-sget-object "Landroid/app/Notification;" "AUDIO_ATTRIBUTES_DEFAULT"
        "Landroid/media/AudioAttributes;"))
    (dex-iput-object this "Landroid/app/NotificationChannel;" "id" "Ljava/lang/String;" id)
    (dex-iput-object this "Landroid/app/NotificationChannel;" "name" "Ljava/lang/CharSequence;" name)
    (dex-iput this "Landroid/app/NotificationChannel;" "importance" "I" importance)))
(defjava "Landroid/app/NotificationChannel;" "getId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/NotificationChannel;" "id" "Ljava/lang/String;"))))
(defjava "Landroid/app/NotificationChannel;" "getName" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationChannel;" "name" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/NotificationChannel;" "setName" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((name :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/NotificationChannel;" "name" "Ljava/lang/CharSequence;" name)))
(defjava "Landroid/app/NotificationChannel;" "getImportance" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/NotificationChannel;" "importance" "I"))))
(defjava "Landroid/app/NotificationChannel;" "setImportance" "(I)V" :ret :void :args
  ((importance :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/app/NotificationChannel;" "importance" "I" importance)))
(defjava "Landroid/app/NotificationChannel;" "getDescription" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationChannel;" "description" "Ljava/lang/String;"))))
(defjava "Landroid/app/NotificationChannel;" "setDescription" "(Ljava/lang/String;)V" :ret :void :args
  ((description :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/NotificationChannel;" "description" "Ljava/lang/String;" description)))
(defjava "Landroid/app/NotificationChannel;" "getGroup" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationChannel;" "group" "Ljava/lang/String;"))))
(defjava "Landroid/app/NotificationChannel;" "setGroup" "(Ljava/lang/String;)V" :ret :void :args
  ((group-id :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/NotificationChannel;" "group" "Ljava/lang/String;" group-id)))
(defjava "Landroid/app/NotificationChannel;" "canShowBadge" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/app/NotificationChannel;" "showBadge" "Z"))))
(defjava "Landroid/app/NotificationChannel;" "setShowBadge" "(Z)V" :ret :void :args
  ((show-badge :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/NotificationChannel;" "showBadge" "Z" show-badge)))
(defjava "Landroid/app/NotificationChannel;" "canBubble" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/NotificationChannel;" "setAllowBubbles" "(Z)V" :ret :void :args
  ((allow-bubbles :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/NotificationChannel;" "canBypassDnd" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/NotificationChannel;" "setBypassDnd" "(Z)V" :ret :void :args
  ((bypass-dnd :jboolean))
  :access (:public)
  (block method))
(defjava "Landroid/app/NotificationChannel;" "enableLights" "(Z)V" :ret :void :args
  ((lights :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/NotificationChannel;" "lights" "Z" lights)))
(defjava "Landroid/app/NotificationChannel;" "shouldShowLights" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/NotificationChannel;" "lights" "Z"))))
(defjava "Landroid/app/NotificationChannel;" "setLightColor" "(I)V" :ret :void :args
  ((argb :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/app/NotificationChannel;" "lightColor" "I" argb)))
(defjava "Landroid/app/NotificationChannel;" "getLightColor" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/NotificationChannel;" "lightColor" "I"))))
(defjava "Landroid/app/NotificationChannel;" "enableVibration" "(Z)V" :ret :void :args
  ((vibration :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/NotificationChannel;" "vibration" "Z" vibration)))
(defjava "Landroid/app/NotificationChannel;" "shouldVibrate" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/app/NotificationChannel;" "vibration" "Z"))))
(defjava "Landroid/app/NotificationChannel;" "setVibrationPattern" "([J)V" :ret :void :args
  ((vibration-pattern :jarray))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/NotificationChannel;" "vibration" "Z"
      (b2i (and (dex-if-nez vibration-pattern) (dex-if-gtz (dex-array-length vibration-pattern)))))
    (dex-iput-object this "Landroid/app/NotificationChannel;" "vibrationPattern" "[J" vibration-pattern)))
(defjava "Landroid/app/NotificationChannel;" "getVibrationPattern" "()[J" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/NotificationChannel;" "vibrationPattern" "[J"))))
(defjava "Landroid/app/NotificationChannel;" "setSound" "(Landroid/net/Uri;Landroid/media/AudioAttributes;)V"
  :ret :void
  :args ((sound :jobject) (audio-attributes :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/NotificationChannel;" "sound" "Landroid/net/Uri;" sound)
    (dex-iput-object this "Landroid/app/NotificationChannel;" "audioAttributes"
      "Landroid/media/AudioAttributes;"
      audio-attributes)))
(defjava "Landroid/app/NotificationChannel;" "getSound" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationChannel;" "sound" "Landroid/net/Uri;"))))
(defjava "Landroid/app/NotificationChannel;" "getAudioAttributes" "()Landroid/media/AudioAttributes;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationChannel;" "audioAttributes"
        "Landroid/media/AudioAttributes;"))))
(defjava "Landroid/app/NotificationChannel;" "setLockscreenVisibility" "(I)V" :ret :void :args
  ((lockscreen-visibility :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/app/NotificationChannel;" "lockscreenVisibility" "I" lockscreen-visibility)))
(defjava "Landroid/app/NotificationChannel;" "getLockscreenVisibility" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/app/NotificationChannel;" "lockscreenVisibility" "I"))))
(defjava "Landroid/app/NotificationChannel;" "setConversationId" "(Ljava/lang/String;Ljava/lang/String;)V" :ret
  :void :args
  ((parent-channel-id :jstring) (conversation-id :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/NotificationChannel;" "parentId" "Ljava/lang/String;" parent-channel-id)
    (dex-iput-object this "Landroid/app/NotificationChannel;" "conversationId" "Ljava/lang/String;"
      conversation-id)))
(defjava "Landroid/app/NotificationChannel;" "getParentChannelId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationChannel;" "parentId" "Ljava/lang/String;"))))
(defjava "Landroid/app/NotificationChannel;" "getConversationId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationChannel;" "conversationId" "Ljava/lang/String;"))))
(defjava "Landroid/app/NotificationChannel;" "isImportantConversation" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/NotificationChannel;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/NotificationChannel;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (f :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/app/NotificationChannel;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/app/NotificationChannel;" "DEFAULT_SOUND" "Landroid/net/Uri;"
      (dex-invoke-static "Landroid/net/Uri;" "parse" "(Ljava/lang/String;)Landroid/net/Uri;"
        (dex-const-string "content://settings/system/notification_sound")))))
(defjava-class "Landroid/app/NotificationChannelGroup;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/app/NotificationChannelGroup.java")
(defjava-field "Landroid/app/NotificationChannelGroup;" "id" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/app/NotificationChannelGroup;" "name" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/NotificationChannelGroup;" "description" "Ljava/lang/String;" :type :jstring
  :access (:private))
(defjava-field "Landroid/app/NotificationChannelGroup;" "channels" "Ljava/util/ArrayList;" :type :jobject
  :access (:final))
(defjava "Landroid/app/NotificationChannelGroup;" "<init>" "(Ljava/lang/String;Ljava/lang/CharSequence;)V" :ret
  :void :args
  ((id :jstring) (name :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/NotificationChannelGroup;" "channels" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/NotificationChannelGroup;" "id" "Ljava/lang/String;" id)
    (dex-iput-object this "Landroid/app/NotificationChannelGroup;" "name" "Ljava/lang/CharSequence;" name)))
(defjava "Landroid/app/NotificationChannelGroup;" "getId" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationChannelGroup;" "id" "Ljava/lang/String;"))))
(defjava "Landroid/app/NotificationChannelGroup;" "getName" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationChannelGroup;" "name" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/NotificationChannelGroup;" "getDescription" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationChannelGroup;" "description" "Ljava/lang/String;"))))
(defjava "Landroid/app/NotificationChannelGroup;" "setDescription" "(Ljava/lang/String;)V" :ret :void :args
  ((description :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/NotificationChannelGroup;" "description" "Ljava/lang/String;"
      description)))
(defjava "Landroid/app/NotificationChannelGroup;" "getChannels" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationChannelGroup;" "channels" "Ljava/util/ArrayList;"))))
(defjava "Landroid/app/NotificationChannelGroup;" "isBlocked" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/NotificationChannelGroup;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/NotificationChannelGroup;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (f :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/NotificationManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/NotificationManager.java")
(defjava-field "Landroid/app/NotificationManager;" "IMPORTANCE_UNSPECIFIED" "I" :type :jint :access
  (:public :static :final)
  :value -1000)
(defjava-field "Landroid/app/NotificationManager;" "IMPORTANCE_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/NotificationManager;" "IMPORTANCE_MIN" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/NotificationManager;" "IMPORTANCE_LOW" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/NotificationManager;" "IMPORTANCE_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/NotificationManager;" "IMPORTANCE_HIGH" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/NotificationManager;" "IMPORTANCE_MAX" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/app/NotificationManager;" "VISIBILITY_NO_OVERRIDE" "I" :type :jint :access
  (:public :static :final)
  :value -1000)
(defjava-field "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/NotificationManager;" "groups" "Ljava/util/HashMap;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/NotificationManager;" "delegate" "Ljava/lang/String;" :type :jstring :access
  (:private))
(defjava "Landroid/app/NotificationManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/NotificationManager;" "groups" "Ljava/util/HashMap;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/HashMap;")))
        (dex-invoke-direct %new-2 "Ljava/util/HashMap;" "<init>" "()V")
        %new-2))))
(defjava "Landroid/app/NotificationManager;" "notify" "(ILandroid/app/Notification;)V" :ret :void :args
  ((id :jint) (notification :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/NotificationManager;" "notify" "(Ljava/lang/String;ILandroid/app/Notification;)V" :ret
  :void :args
  ((tag :jstring) (id :jint) (notification :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/NotificationManager;" "cancel" "(I)V" :ret :void :args
  ((id :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/NotificationManager;" "cancel" "(Ljava/lang/String;I)V" :ret :void :args
  ((tag :jstring) (id :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/NotificationManager;" "cancelAll" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/NotificationManager;" "createNotificationChannel" "(Landroid/app/NotificationChannel;)V"
  :ret :void
  :args ((channel :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-check-cast "Landroid/app/NotificationChannel;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")
            "Ljava/util/HashMap;"
            "put"
            "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
            (dex-invoke-virtual channel "Landroid/app/NotificationChannel;" "getId" "()Ljava/lang/String;")
            channel))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/NotificationManager;" "createNotificationChannels" "(Ljava/util/List;)V" :ret :void
  :args ((list :jobject))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-interface list "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;")) (c 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq c (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual this "Landroid/app/NotificationManager;" "createNotificationChannel"
              "(Landroid/app/NotificationChannel;)V"
              c)))))))
(defjava "Landroid/app/NotificationManager;" "getNotificationChannel"
  "(Ljava/lang/String;)Landroid/app/NotificationChannel;"
  :ret :jobject
  :args ((channel-id :jstring))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (dex-check-cast "Landroid/app/NotificationChannel;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")
              "Ljava/util/HashMap;"
              "get"
              "(Ljava/lang/Object;)Ljava/lang/Object;"
              channel-id)))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/NotificationManager;" "getNotificationChannel"
  "(Ljava/lang/String;Ljava/lang/String;)Landroid/app/NotificationChannel;"
  :ret :jobject
  :args ((channel-id :jstring) (conversation-id :jstring))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (let
            ((%iterator-4 (dex-invoke-interface (dex-invoke-virtual (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "values" "()Ljava/util/Collection;") "Ljava/util/Collection;" "iterator" "()Ljava/util/Iterator;"))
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
                      (and
                        (dex-if-nez
                          (dex-invoke-virtual channel-id "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
                            (dex-invoke-virtual c "Landroid/app/NotificationChannel;" "getParentChannelId"
                              "()Ljava/lang/String;")))
                        (dex-if-nez conversation-id))
                      (dex-if-nez
                        (dex-invoke-virtual conversation-id "Ljava/lang/String;" "equals"
                          "(Ljava/lang/Object;)Z"
                          (dex-invoke-virtual c "Landroid/app/NotificationChannel;" "getConversationId"
                            "()Ljava/lang/String;"))))
                    (return-from method c))))))
          (return-from method
            (dex-check-cast "Landroid/app/NotificationChannel;"
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")
                "Ljava/util/HashMap;"
                "get"
                "(Ljava/lang/Object;)Ljava/lang/Object;"
                channel-id))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/NotificationManager;" "getNotificationChannels" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (let
            ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
            (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "(Ljava/util/Collection;)V"
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")
                "Ljava/util/HashMap;"
                "values"
                "()Ljava/util/Collection;"))
            %new-2))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/NotificationManager;" "deleteNotificationChannel" "(Ljava/lang/String;)V" :ret :void
  :args ((channel-id :jstring))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-check-cast "Landroid/app/NotificationChannel;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")
            "Ljava/util/HashMap;"
            "remove"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            channel-id))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/NotificationManager;" "createNotificationChannelGroup"
  "(Landroid/app/NotificationChannelGroup;)V"
  :ret :void
  :args ((group :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-check-cast "Landroid/app/NotificationChannelGroup;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/NotificationManager;" "groups" "Ljava/util/HashMap;")
            "Ljava/util/HashMap;"
            "put"
            "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
            (dex-invoke-virtual group "Landroid/app/NotificationChannelGroup;" "getId" "()Ljava/lang/String;")
            group))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/NotificationManager;" "createNotificationChannelGroups" "(Ljava/util/List;)V" :ret :void
  :args ((list :jobject))
  :access (:public)
  (block method
    (let
      ((%iterator-3 (dex-invoke-interface list "Ljava/util/List;" "iterator" "()Ljava/util/Iterator;")) (g 0))
      (block break-1
        (loop
          (unless
            (dex-if-nez (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "hasNext" "()Z"))
            (return-from break-1))
          (setq g (dex-invoke-interface %iterator-3 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
          (block continue-2
            (dex-invoke-virtual this "Landroid/app/NotificationManager;" "createNotificationChannelGroup"
              "(Landroid/app/NotificationChannelGroup;)V"
              g)))))))
(defjava "Landroid/app/NotificationManager;" "deleteNotificationChannelGroup" "(Ljava/lang/String;)V" :ret
  :void :args
  ((group-id :jstring))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-check-cast "Landroid/app/NotificationChannelGroup;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/NotificationManager;" "groups" "Ljava/util/HashMap;")
              "Ljava/util/HashMap;"
              "remove"
              "(Ljava/lang/Object;)Ljava/lang/Object;"
              group-id))
          (dex-invoke-interface
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")
              "Ljava/util/HashMap;"
              "values"
              "()Ljava/util/Collection;")
            "Ljava/util/Collection;"
            "removeIf"
            "(Ljava/util/function/Predicate;)Z"
            (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
              (:invoke-static "Landroid/app/NotificationManager;" "lambda$deleteNotificationChannelGroup$0"
                "(Ljava/lang/String;Landroid/app/NotificationChannel;)Z")
              group-id)))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/NotificationManager;" "getNotificationChannelGroup"
  "(Ljava/lang/String;)Landroid/app/NotificationChannelGroup;"
  :ret :jobject
  :args ((channel-group-id :jstring))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (return-from method
          (dex-invoke-direct this "Landroid/app/NotificationManager;" "filled"
            "(Landroid/app/NotificationChannelGroup;)Landroid/app/NotificationChannelGroup;"
            (dex-check-cast "Landroid/app/NotificationChannelGroup;"
              (dex-invoke-virtual
                (dex-iget-object this "Landroid/app/NotificationManager;" "groups" "Ljava/util/HashMap;")
                "Ljava/util/HashMap;"
                "get"
                "(Ljava/lang/Object;)Ljava/lang/Object;"
                channel-group-id))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/NotificationManager;" "getNotificationChannelGroups" "()Ljava/util/List;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let
          ((list (let ((%new-2 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V") %new-2)))
          (let
            ((%iterator-5 (dex-invoke-interface (dex-invoke-virtual (dex-iget-object this "Landroid/app/NotificationManager;" "groups" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "values" "()Ljava/util/Collection;") "Ljava/util/Collection;" "iterator" "()Ljava/util/Iterator;"))
              (g 0))
            (block break-3
              (loop
                (unless
                  (dex-if-nez (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
                  (return-from break-3))
                (setq g
                  (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                (block continue-4
                  (dex-invoke-virtual list "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
                    (dex-invoke-direct this "Landroid/app/NotificationManager;" "filled"
                      "(Landroid/app/NotificationChannelGroup;)Landroid/app/NotificationChannelGroup;"
                      g))))))
          (return-from method list))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/NotificationManager;" "filled"
  "(Landroid/app/NotificationChannelGroup;)Landroid/app/NotificationChannelGroup;"
  :ret :jobject
  :args ((g :jobject))
  :access (:private)
  (block method
    (when (dex-if-eqz g) (return-from method 0))
    (let
      ((copy (let ((%new-1 (dex-new-instance "Landroid/app/NotificationChannelGroup;"))) (dex-invoke-direct %new-1 "Landroid/app/NotificationChannelGroup;" "<init>" "(Ljava/lang/String;Ljava/lang/CharSequence;)V" (dex-invoke-virtual g "Landroid/app/NotificationChannelGroup;" "getId" "()Ljava/lang/String;") (dex-invoke-virtual g "Landroid/app/NotificationChannelGroup;" "getName" "()Ljava/lang/CharSequence;")) %new-1)))
      (dex-invoke-virtual copy "Landroid/app/NotificationChannelGroup;" "setDescription"
        "(Ljava/lang/String;)V"
        (dex-invoke-virtual g "Landroid/app/NotificationChannelGroup;" "getDescription" "()Ljava/lang/String;"))
      (let
        ((%iterator-4 (dex-invoke-interface (dex-invoke-virtual (dex-iget-object this "Landroid/app/NotificationManager;" "channels" "Ljava/util/HashMap;") "Ljava/util/HashMap;" "values" "()Ljava/util/Collection;") "Ljava/util/Collection;" "iterator" "()Ljava/util/Iterator;"))
          (c 0))
        (block break-2
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-2))
            (setq c (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-3
              (when
                (dex-if-nez
                  (dex-invoke-virtual
                    (dex-invoke-virtual g "Landroid/app/NotificationChannelGroup;" "getId"
                      "()Ljava/lang/String;")
                    "Ljava/lang/String;"
                    "equals"
                    "(Ljava/lang/Object;)Z"
                    (dex-invoke-virtual c "Landroid/app/NotificationChannel;" "getGroup" "()Ljava/lang/String;")))
                (dex-invoke-virtual
                  (dex-iget-object copy "Landroid/app/NotificationChannelGroup;" "channels"
                    "Ljava/util/ArrayList;")
                  "Ljava/util/ArrayList;"
                  "add"
                  "(Ljava/lang/Object;)Z"
                  c))))))
      (return-from method copy))))
(defjava "Landroid/app/NotificationManager;" "areNotificationsEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/app/NotificationManager;" "getImportance" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/app/NotificationManager;" "IMPORTANCE_UNSPECIFIED" "I"))))
(defjava "Landroid/app/NotificationManager;" "setNotificationDelegate" "(Ljava/lang/String;)V" :ret :void :args
  ((delegate :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/NotificationManager;" "delegate" "Ljava/lang/String;" delegate)))
(defjava "Landroid/app/NotificationManager;" "getNotificationDelegate" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/NotificationManager;" "delegate" "Ljava/lang/String;"))))
(defjava "Landroid/app/NotificationManager;" "getActiveNotifications"
  "()[Landroid/service/notification/StatusBarNotification;"
  :ret :jarray
  :args ()
  :access (:public)
  (block method
    (return-from method (dex-new-array "[Landroid/service/notification/StatusBarNotification;" 0))))
(defjava "Landroid/app/NotificationManager;" "lambda$deleteNotificationChannelGroup$0"
  "(Ljava/lang/String;Landroid/app/NotificationChannel;)Z"
  :ret :jboolean
  :args ((group-id :jstring) (c :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (dex-invoke-virtual group-id "Ljava/lang/String;" "equals" "(Ljava/lang/Object;)Z"
        (dex-invoke-virtual c "Landroid/app/NotificationChannel;" "getGroup" "()Ljava/lang/String;")))))
(defjava-class "Landroid/app/PendingIntent;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/app/PendingIntent.java")
(defjava-field "Landroid/app/PendingIntent;" "FLAG_ONE_SHOT" "I" :type :jint :access
  (:public :static :final)
  :value 1073741824)
(defjava-field "Landroid/app/PendingIntent;" "FLAG_NO_CREATE" "I" :type :jint :access
  (:public :static :final)
  :value 536870912)
(defjava-field "Landroid/app/PendingIntent;" "FLAG_CANCEL_CURRENT" "I" :type :jint :access
  (:public :static :final)
  :value 268435456)
(defjava-field "Landroid/app/PendingIntent;" "FLAG_UPDATE_CURRENT" "I" :type :jint :access
  (:public :static :final)
  :value 134217728)
(defjava-field "Landroid/app/PendingIntent;" "FLAG_IMMUTABLE" "I" :type :jint :access
  (:public :static :final)
  :value 67108864)
(defjava-field "Landroid/app/PendingIntent;" "FLAG_MUTABLE" "I" :type :jint :access
  (:public :static :final)
  :value 33554432)
(defjava-field "Landroid/app/PendingIntent;" "FLAG_ALLOW_UNSAFE_IMPLICIT_INTENT" "I" :type :jint :access
  (:public :static :final)
  :value 16777216)
(defjava-field "Landroid/app/PendingIntent;" "context" "Landroid/content/Context;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/PendingIntent;" "intent" "Landroid/content/Intent;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/PendingIntent;" "kind" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/app/PendingIntent;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject :access
  (:public :static :final))
(defjava "Landroid/app/PendingIntent;" "<init>" "(Landroid/content/Context;Landroid/content/Intent;I)V" :ret
  :void :args
  ((context :jobject) (intent :jobject) (kind :jint))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/PendingIntent;" "context" "Landroid/content/Context;" context)
    (dex-iput-object this "Landroid/app/PendingIntent;" "intent" "Landroid/content/Intent;"
      (let
        ((%new-1 (dex-new-instance "Landroid/content/Intent;")))
        (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "(Landroid/content/Intent;)V" intent)
        %new-1))
    (dex-iput this "Landroid/app/PendingIntent;" "kind" "I" kind)))
(defjava "Landroid/app/PendingIntent;" "getActivity"
  "(Landroid/content/Context;ILandroid/content/Intent;I)Landroid/app/PendingIntent;"
  :ret :jobject
  :args ((context :jobject) (request-code :jint) (intent :jobject) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/PendingIntent;")))
        (dex-invoke-direct %new-1 "Landroid/app/PendingIntent;" "<init>"
          "(Landroid/content/Context;Landroid/content/Intent;I)V"
          context
          intent
          1)
        %new-1))))
(defjava "Landroid/app/PendingIntent;" "getActivity"
  "(Landroid/content/Context;ILandroid/content/Intent;ILandroid/os/Bundle;)Landroid/app/PendingIntent;"
  :ret :jobject
  :args ((context :jobject) (request-code :jint) (intent :jobject) (flags :jint) (options :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/PendingIntent;")))
        (dex-invoke-direct %new-1 "Landroid/app/PendingIntent;" "<init>"
          "(Landroid/content/Context;Landroid/content/Intent;I)V"
          context
          intent
          1)
        %new-1))))
(defjava "Landroid/app/PendingIntent;" "getActivities"
  "(Landroid/content/Context;I[Landroid/content/Intent;I)Landroid/app/PendingIntent;"
  :ret :jobject
  :args ((context :jobject) (request-code :jint) (intents :jarray) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/PendingIntent;")))
        (dex-invoke-direct %new-1 "Landroid/app/PendingIntent;" "<init>"
          "(Landroid/content/Context;Landroid/content/Intent;I)V"
          context
          (dex-aget-object intents (dex-sub-int (dex-array-length intents) 1))
          1)
        %new-1))))
(defjava "Landroid/app/PendingIntent;" "getActivities"
  "(Landroid/content/Context;I[Landroid/content/Intent;ILandroid/os/Bundle;)Landroid/app/PendingIntent;"
  :ret :jobject
  :args ((context :jobject) (request-code :jint) (intents :jarray) (flags :jint) (options :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/app/PendingIntent;" "getActivities"
        "(Landroid/content/Context;I[Landroid/content/Intent;I)Landroid/app/PendingIntent;"
        context
        request-code
        intents
        flags))))
(defjava "Landroid/app/PendingIntent;" "getBroadcast"
  "(Landroid/content/Context;ILandroid/content/Intent;I)Landroid/app/PendingIntent;"
  :ret :jobject
  :args ((context :jobject) (request-code :jint) (intent :jobject) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/PendingIntent;")))
        (dex-invoke-direct %new-1 "Landroid/app/PendingIntent;" "<init>"
          "(Landroid/content/Context;Landroid/content/Intent;I)V"
          context
          intent
          2)
        %new-1))))
(defjava "Landroid/app/PendingIntent;" "getService"
  "(Landroid/content/Context;ILandroid/content/Intent;I)Landroid/app/PendingIntent;"
  :ret :jobject
  :args ((context :jobject) (request-code :jint) (intent :jobject) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/PendingIntent;")))
        (dex-invoke-direct %new-1 "Landroid/app/PendingIntent;" "<init>"
          "(Landroid/content/Context;Landroid/content/Intent;I)V"
          context
          intent
          3)
        %new-1))))
(defjava "Landroid/app/PendingIntent;" "getForegroundService"
  "(Landroid/content/Context;ILandroid/content/Intent;I)Landroid/app/PendingIntent;"
  :ret :jobject
  :args ((context :jobject) (request-code :jint) (intent :jobject) (flags :jint))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/PendingIntent;")))
        (dex-invoke-direct %new-1 "Landroid/app/PendingIntent;" "<init>"
          "(Landroid/content/Context;Landroid/content/Intent;I)V"
          context
          intent
          3)
        %new-1))))
(defjava "Landroid/app/PendingIntent;" "send" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/app/PendingIntent;" "sendQuietly" "()V")))
(defjava "Landroid/app/PendingIntent;" "send" "(I)V" :ret :void :args
  ((code :jint))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/app/PendingIntent;" "sendQuietly" "()V")))
(defjava "Landroid/app/PendingIntent;" "send" "(Landroid/content/Context;ILandroid/content/Intent;)V" :ret
  :void :args
  ((context :jobject) (code :jint) (intent :jobject))
  :access (:public)
  (block method (dex-invoke-virtual this "Landroid/app/PendingIntent;" "sendQuietly" "()V")))
(defjava "Landroid/app/PendingIntent;" "sendQuietly" "()V" :ret :void :args
  ()
  (block method
    (block break-1
      (let
        ((%switch-2 (dex-iget this "Landroid/app/PendingIntent;" "kind" "I")))
        (tagbody
          (dex-sparse-switch %switch-2 ((1) case-3) ((2) case-5) (:default case-6))
          case-3
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/PendingIntent;" "context" "Landroid/content/Context;")
            "Landroid/content/Context;"
            "startActivity"
            "(Landroid/content/Intent;)V"
            (dex-invoke-virtual
              (let
                ((%new-4 (dex-new-instance "Landroid/content/Intent;")))
                (dex-invoke-direct %new-4 "Landroid/content/Intent;" "<init>" "(Landroid/content/Intent;)V"
                  (dex-iget-object this "Landroid/app/PendingIntent;" "intent" "Landroid/content/Intent;"))
                %new-4)
              "Landroid/content/Intent;"
              "addFlags"
              "(I)Landroid/content/Intent;"
              (dex-sget "Landroid/content/Intent;" "FLAG_ACTIVITY_NEW_TASK" "I")))
          (return-from break-1)
          case-5
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/PendingIntent;" "context" "Landroid/content/Context;")
            "Landroid/content/Context;"
            "sendBroadcast"
            "(Landroid/content/Intent;)V"
            (dex-iget-object this "Landroid/app/PendingIntent;" "intent" "Landroid/content/Intent;"))
          (return-from break-1)
          case-6
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/PendingIntent;" "context" "Landroid/content/Context;")
            "Landroid/content/Context;"
            "startService"
            "(Landroid/content/Intent;)Landroid/content/ComponentName;"
            (dex-iget-object this "Landroid/app/PendingIntent;" "intent" "Landroid/content/Intent;"))
          (return-from break-1))))))
(defjava "Landroid/app/PendingIntent;" "cancel" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/PendingIntent;" "getCreatorPackage" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/PendingIntent;" "context" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getPackageName"
        "()Ljava/lang/String;"))))
(defjava "Landroid/app/PendingIntent;" "getTargetPackage" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/PendingIntent;" "context" "Landroid/content/Context;")
        "Landroid/content/Context;"
        "getPackageName"
        "()Ljava/lang/String;"))))
(defjava "Landroid/app/PendingIntent;" "getCreatorUid" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-invoke-static "Landroid/os/Process;" "myUid" "()I"))))
(defjava "Landroid/app/PendingIntent;" "getIntentSender" "()Landroid/content/IntentSender;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/content/IntentSender;")))
        (dex-invoke-direct %new-1 "Landroid/content/IntentSender;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/PendingIntent;" "isImmutable" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/app/PendingIntent;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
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
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/app/PendingIntent;"))
                  (progn (setq p (dex-check-cast "Landroid/app/PendingIntent;" %object-1)) t)))
              (dex-if-eq
                (dex-iget p "Landroid/app/PendingIntent;" "kind" "I")
                (dex-iget this "Landroid/app/PendingIntent;" "kind" "I")))
            (dex-if-nez
              (dex-invoke-virtual
                (dex-iget-object p "Landroid/app/PendingIntent;" "intent" "Landroid/content/Intent;")
                "Landroid/content/Intent;"
                "filterEquals"
                "(Landroid/content/Intent;)Z"
                (dex-iget-object this "Landroid/app/PendingIntent;" "intent" "Landroid/content/Intent;")))))))))
(defjava "Landroid/app/PendingIntent;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-mul-int
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/PendingIntent;" "intent" "Landroid/content/Intent;")
            "Landroid/content/Intent;"
            "filterHashCode"
            "()I")
          4)
        (dex-iget this "Landroid/app/PendingIntent;" "kind" "I")))))
(defjava "Landroid/app/PendingIntent;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/PendingIntent;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/app/PendingIntent;" "writePendingIntentOrNullToParcel"
  "(Landroid/app/PendingIntent;Landroid/os/Parcel;)V"
  :ret :void
  :args ((sender :jobject) (out :jobject))
  :access (:public :static)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" sender)))
(defjava "Landroid/app/PendingIntent;" "readPendingIntentOrNullFromParcel"
  "(Landroid/os/Parcel;)Landroid/app/PendingIntent;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-check-cast "Landroid/app/PendingIntent;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/app/PendingIntent;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/app/PendingIntent;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/app/PendingIntent$1;")))
        (dex-invoke-direct %new-1 "Landroid/app/PendingIntent$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/app/PendingIntent$CanceledException;" :super "Landroid/util/AndroidException;" :access
  (:public :static)
  :source "android/app/PendingIntent.java"
  :outer "Landroid/app/PendingIntent;")
(defjava "Landroid/app/PendingIntent$CanceledException;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "()V")))
(defjava "Landroid/app/PendingIntent$CanceledException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((name :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidException;" "<init>" "(Ljava/lang/String;)V" name)))
(defjava-class "Landroid/app/PendingIntent$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/app/PendingIntent.java")
(defjava "Landroid/app/PendingIntent$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/PendingIntent$1;" "createFromParcel" "(Landroid/os/Parcel;)Landroid/app/PendingIntent;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/app/PendingIntent;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/app/PendingIntent$1;" "newArray" "(I)[Landroid/app/PendingIntent;" :ret :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/app/PendingIntent;" size))))
(defjava-class "Landroid/app/Person;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/app/Person.java")
(defjava-field "Landroid/app/Person;" "name" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Person;" "icon" "Landroid/graphics/drawable/Icon;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/Person;" "uri" "Ljava/lang/String;" :type :jstring :access (:private :final))
(defjava-field "Landroid/app/Person;" "key" "Ljava/lang/String;" :type :jstring :access (:private :final))
(defjava-field "Landroid/app/Person;" "bot" "Z" :type :jboolean :access (:private :final))
(defjava-field "Landroid/app/Person;" "important" "Z" :type :jboolean :access (:private :final))
(defjava "Landroid/app/Person;" "<init>" "(Landroid/app/Person$Builder;)V" :ret :void :args
  ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/Person;" "name" "Ljava/lang/CharSequence;"
      (dex-iget-object b "Landroid/app/Person$Builder;" "name" "Ljava/lang/CharSequence;"))
    (dex-iput-object this "Landroid/app/Person;" "icon" "Landroid/graphics/drawable/Icon;"
      (dex-iget-object b "Landroid/app/Person$Builder;" "icon" "Landroid/graphics/drawable/Icon;"))
    (dex-iput-object this "Landroid/app/Person;" "uri" "Ljava/lang/String;"
      (dex-iget-object b "Landroid/app/Person$Builder;" "uri" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/app/Person;" "key" "Ljava/lang/String;"
      (dex-iget-object b "Landroid/app/Person$Builder;" "key" "Ljava/lang/String;"))
    (dex-iput-boolean this "Landroid/app/Person;" "bot" "Z"
      (dex-iget-boolean b "Landroid/app/Person$Builder;" "bot" "Z"))
    (dex-iput-boolean this "Landroid/app/Person;" "important" "Z"
      (dex-iget-boolean b "Landroid/app/Person$Builder;" "important" "Z"))))
(defjava "Landroid/app/Person;" "toBuilder" "()Landroid/app/Person$Builder;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-invoke-virtual
                (dex-invoke-virtual
                  (let
                    ((%new-1 (dex-new-instance "Landroid/app/Person$Builder;")))
                    (dex-invoke-direct %new-1 "Landroid/app/Person$Builder;" "<init>" "()V")
                    %new-1)
                  "Landroid/app/Person$Builder;"
                  "setName"
                  "(Ljava/lang/CharSequence;)Landroid/app/Person$Builder;"
                  (dex-iget-object this "Landroid/app/Person;" "name" "Ljava/lang/CharSequence;"))
                "Landroid/app/Person$Builder;"
                "setIcon"
                "(Landroid/graphics/drawable/Icon;)Landroid/app/Person$Builder;"
                (dex-iget-object this "Landroid/app/Person;" "icon" "Landroid/graphics/drawable/Icon;"))
              "Landroid/app/Person$Builder;"
              "setUri"
              "(Ljava/lang/String;)Landroid/app/Person$Builder;"
              (dex-iget-object this "Landroid/app/Person;" "uri" "Ljava/lang/String;"))
            "Landroid/app/Person$Builder;"
            "setKey"
            "(Ljava/lang/String;)Landroid/app/Person$Builder;"
            (dex-iget-object this "Landroid/app/Person;" "key" "Ljava/lang/String;"))
          "Landroid/app/Person$Builder;"
          "setBot"
          "(Z)Landroid/app/Person$Builder;"
          (dex-iget-boolean this "Landroid/app/Person;" "bot" "Z"))
        "Landroid/app/Person$Builder;"
        "setImportant"
        "(Z)Landroid/app/Person$Builder;"
        (dex-iget-boolean this "Landroid/app/Person;" "important" "Z")))))
(defjava "Landroid/app/Person;" "getName" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/Person;" "name" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/Person;" "getIcon" "()Landroid/graphics/drawable/Icon;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Person;" "icon" "Landroid/graphics/drawable/Icon;"))))
(defjava "Landroid/app/Person;" "getUri" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-object this "Landroid/app/Person;" "uri" "Ljava/lang/String;"))))
(defjava "Landroid/app/Person;" "getKey" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-object this "Landroid/app/Person;" "key" "Ljava/lang/String;"))))
(defjava "Landroid/app/Person;" "isBot" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/Person;" "bot" "Z"))))
(defjava "Landroid/app/Person;" "isImportant" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/Person;" "important" "Z"))))
(defjava "Landroid/app/Person;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Person;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/Person$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/Person.java"
  :outer "Landroid/app/Person;")
(defjava-field "Landroid/app/Person$Builder;" "name" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/Person$Builder;" "icon" "Landroid/graphics/drawable/Icon;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/Person$Builder;" "uri" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/app/Person$Builder;" "key" "Ljava/lang/String;" :type :jstring :access (:private))
(defjava-field "Landroid/app/Person$Builder;" "bot" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/Person$Builder;" "important" "Z" :type :jboolean :access (:private))
(defjava "Landroid/app/Person$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/Person$Builder;" "setName" "(Ljava/lang/CharSequence;)Landroid/app/Person$Builder;" :ret
  :jobject :args
  ((name :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Person$Builder;" "name" "Ljava/lang/CharSequence;" name)
    (return-from method this)))
(defjava "Landroid/app/Person$Builder;" "setIcon"
  "(Landroid/graphics/drawable/Icon;)Landroid/app/Person$Builder;"
  :ret :jobject
  :args ((icon :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Person$Builder;" "icon" "Landroid/graphics/drawable/Icon;" icon)
    (return-from method this)))
(defjava "Landroid/app/Person$Builder;" "setUri" "(Ljava/lang/String;)Landroid/app/Person$Builder;" :ret
  :jobject :args
  ((uri :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Person$Builder;" "uri" "Ljava/lang/String;" uri)
    (return-from method this)))
(defjava "Landroid/app/Person$Builder;" "setKey" "(Ljava/lang/String;)Landroid/app/Person$Builder;" :ret
  :jobject :args
  ((key :jstring))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/Person$Builder;" "key" "Ljava/lang/String;" key)
    (return-from method this)))
(defjava "Landroid/app/Person$Builder;" "setImportant" "(Z)Landroid/app/Person$Builder;" :ret :jobject :args
  ((important :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/Person$Builder;" "important" "Z" important)
    (return-from method this)))
(defjava "Landroid/app/Person$Builder;" "setBot" "(Z)Landroid/app/Person$Builder;" :ret :jobject :args
  ((bot :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/Person$Builder;" "bot" "Z" bot)
    (return-from method this)))
(defjava "Landroid/app/Person$Builder;" "build" "()Landroid/app/Person;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/Person;")))
        (dex-invoke-direct %new-1 "Landroid/app/Person;" "<init>" "(Landroid/app/Person$Builder;)V" this)
        %new-1))))
(defjava-class "Landroid/app/PictureInPictureParams;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/app/PictureInPictureParams.java")
(defjava "Landroid/app/PictureInPictureParams;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/app/PictureInPictureParams$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/PictureInPictureParams.java"
  :outer "Landroid/app/PictureInPictureParams;")
(defjava "Landroid/app/PictureInPictureParams$Builder;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/PictureInPictureParams$Builder;" "setAspectRatio"
  "(Landroid/util/Rational;)Landroid/app/PictureInPictureParams$Builder;"
  :ret :jobject
  :args ((aspect-ratio :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/PictureInPictureParams$Builder;" "setSourceRectHint"
  "(Landroid/graphics/Rect;)Landroid/app/PictureInPictureParams$Builder;"
  :ret :jobject
  :args ((launch-bounds :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/PictureInPictureParams$Builder;" "setAutoEnterEnabled"
  "(Z)Landroid/app/PictureInPictureParams$Builder;"
  :ret :jobject
  :args ((auto-enter-enabled :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/PictureInPictureParams$Builder;" "build" "()Landroid/app/PictureInPictureParams;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/PictureInPictureParams;")))
        (dex-invoke-direct %new-1 "Landroid/app/PictureInPictureParams;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/app/Presentation;" :super "Landroid/app/Dialog;" :access
  (:public)
  :source "android/app/Presentation.java")
(defjava-field "Landroid/app/Presentation;" "display" "Landroid/view/Display;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/Presentation;" "<init>" "(Landroid/content/Context;Landroid/view/Display;)V" :ret :void
  :args ((outer-context :jobject) (display :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Presentation;" "<init>"
      "(Landroid/content/Context;Landroid/view/Display;I)V"
      outer-context
      display
      0)))
(defjava "Landroid/app/Presentation;" "<init>" "(Landroid/content/Context;Landroid/view/Display;I)V" :ret :void
  :args ((outer-context :jobject) (display :jobject) (theme :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Dialog;" "<init>" "(Landroid/content/Context;I)V"
      (dex-invoke-virtual outer-context "Landroid/content/Context;" "createDisplayContext"
        "(Landroid/view/Display;)Landroid/content/Context;"
        display)
      theme)
    (dex-iput-object this "Landroid/app/Presentation;" "display" "Landroid/view/Display;" display)
    (let*
      ((%object-1 (dex-invoke-virtual (dex-invoke-virtual this "Landroid/app/Presentation;" "getWindow" "()Landroid/view/Window;") "Landroid/view/Window;" "getAttributes" "()Landroid/view/WindowManager$LayoutParams;")))
      (dex-iput %object-1 "Landroid/view/ViewGroup$LayoutParams;" "width" "I"
        (dex-sget "Landroid/view/ViewGroup$LayoutParams;" "MATCH_PARENT" "I")))
    (let*
      ((%object-2 (dex-invoke-virtual (dex-invoke-virtual this "Landroid/app/Presentation;" "getWindow" "()Landroid/view/Window;") "Landroid/view/Window;" "getAttributes" "()Landroid/view/WindowManager$LayoutParams;")))
      (dex-iput %object-2 "Landroid/view/ViewGroup$LayoutParams;" "height" "I"
        (dex-sget "Landroid/view/ViewGroup$LayoutParams;" "MATCH_PARENT" "I")))))
(defjava "Landroid/app/Presentation;" "<init>" "(Landroid/content/Context;Landroid/view/Display;II)V" :ret
  :void :args
  ((outer-context :jobject) (display :jobject) (theme :jint) (type :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/Presentation;" "<init>"
      "(Landroid/content/Context;Landroid/view/Display;I)V"
      outer-context
      display
      theme)))
(defjava "Landroid/app/Presentation;" "getDisplay" "()Landroid/view/Display;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Presentation;" "display" "Landroid/view/Display;"))))
(defjava "Landroid/app/Presentation;" "getResources" "()Landroid/content/res/Resources;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual this "Landroid/app/Presentation;" "getContext" "()Landroid/content/Context;")
        "Landroid/content/Context;"
        "getResources"
        "()Landroid/content/res/Resources;"))))
(defjava "Landroid/app/Presentation;" "onDisplayRemoved" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Presentation;" "onDisplayChanged" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/Presentation;" "show" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/Presentation;" "display" "Landroid/view/Display;")
            "Landroid/view/Display;"
            "isValid"
            "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Landroid/view/WindowManager$InvalidDisplayException;")))
          (dex-invoke-direct %new-1 "Landroid/view/WindowManager$InvalidDisplayException;" "<init>"
            "(Ljava/lang/String;)V"
            (dex-const-string "Presentation's display is no longer valid"))
          %new-1)))
    (dex-invoke-super this "Landroid/app/Dialog;" "show" "()V")))
(defjava-class "Landroid/app/ProgressDialog;" :super "Landroid/app/AlertDialog;" :access
  (:public)
  :source "android/app/ProgressDialog.java")
(defjava-field "Landroid/app/ProgressDialog;" "STYLE_SPINNER" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/ProgressDialog;" "STYLE_HORIZONTAL" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/ProgressDialog;" "progress" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/ProgressDialog;" "secondaryProgress" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/ProgressDialog;" "max" "I" :type :jint :access (:private))
(defjava-field "Landroid/app/ProgressDialog;" "indeterminate" "Z" :type :jboolean :access (:private))
(defjava "Landroid/app/ProgressDialog;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/AlertDialog;" "<init>" "(Landroid/content/Context;)V" context)
    (dex-iput this "Landroid/app/ProgressDialog;" "max" "I" 100)))
(defjava "Landroid/app/ProgressDialog;" "<init>" "(Landroid/content/Context;I)V" :ret :void :args
  ((context :jobject) (theme :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/AlertDialog;" "<init>" "(Landroid/content/Context;I)V" context theme)
    (dex-iput this "Landroid/app/ProgressDialog;" "max" "I" 100)))
(defjava "Landroid/app/ProgressDialog;" "show"
  "(Landroid/content/Context;Ljava/lang/CharSequence;Ljava/lang/CharSequence;)Landroid/app/ProgressDialog;"
  :ret :jobject
  :args ((context :jobject) (title :jobject) (message :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/app/ProgressDialog;" "show"
        "(Landroid/content/Context;Ljava/lang/CharSequence;Ljava/lang/CharSequence;Z)Landroid/app/ProgressDialog;"
        context
        title
        message
        0))))
(defjava "Landroid/app/ProgressDialog;" "show"
  "(Landroid/content/Context;Ljava/lang/CharSequence;Ljava/lang/CharSequence;Z)Landroid/app/ProgressDialog;"
  :ret :jobject
  :args ((context :jobject) (title :jobject) (message :jobject) (indeterminate :jboolean))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/app/ProgressDialog;" "show"
        "(Landroid/content/Context;Ljava/lang/CharSequence;Ljava/lang/CharSequence;ZZLandroid/content/DialogInterface$OnCancelListener;)Landroid/app/ProgressDialog;"
        context
        title
        message
        indeterminate
        0
        0))))
(defjava "Landroid/app/ProgressDialog;" "show"
  "(Landroid/content/Context;Ljava/lang/CharSequence;Ljava/lang/CharSequence;ZZ)Landroid/app/ProgressDialog;"
  :ret :jobject
  :args ((context :jobject)
          (title :jobject)
          (message :jobject)
          (indeterminate :jboolean)
          (cancelable :jboolean))
  :access (:public :static)
  (block method
    (return-from method
      (dex-invoke-static "Landroid/app/ProgressDialog;" "show"
        "(Landroid/content/Context;Ljava/lang/CharSequence;Ljava/lang/CharSequence;ZZLandroid/content/DialogInterface$OnCancelListener;)Landroid/app/ProgressDialog;"
        context
        title
        message
        indeterminate
        cancelable
        0))))
(defjava "Landroid/app/ProgressDialog;" "show"
  "(Landroid/content/Context;Ljava/lang/CharSequence;Ljava/lang/CharSequence;ZZLandroid/content/DialogInterface$OnCancelListener;)Landroid/app/ProgressDialog;"
  :ret :jobject
  :args ((context :jobject)
          (title :jobject)
          (message :jobject)
          (indeterminate :jboolean)
          (cancelable :jboolean)
          (cancel-listener :jobject))
  :access (:public :static)
  (block method
    (let
      ((d (let ((%new-1 (dex-new-instance "Landroid/app/ProgressDialog;"))) (dex-invoke-direct %new-1 "Landroid/app/ProgressDialog;" "<init>" "(Landroid/content/Context;)V" context) %new-1)))
      (dex-invoke-virtual d "Landroid/app/ProgressDialog;" "setTitle" "(Ljava/lang/CharSequence;)V" title)
      (dex-invoke-virtual d "Landroid/app/ProgressDialog;" "setMessage" "(Ljava/lang/CharSequence;)V" message)
      (dex-invoke-virtual d "Landroid/app/ProgressDialog;" "setIndeterminate" "(Z)V" indeterminate)
      (dex-invoke-virtual d "Landroid/app/ProgressDialog;" "setCancelable" "(Z)V" cancelable)
      (dex-invoke-virtual d "Landroid/app/ProgressDialog;" "setOnCancelListener"
        "(Landroid/content/DialogInterface$OnCancelListener;)V"
        cancel-listener)
      (dex-invoke-virtual d "Landroid/app/ProgressDialog;" "show" "()V")
      (return-from method d))))
(defjava "Landroid/app/ProgressDialog;" "setMessage" "(Ljava/lang/CharSequence;)V" :ret :void :args
  ((message :jobject))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/app/AlertDialog;" "setMessage" "(Ljava/lang/CharSequence;)V" message)))
(defjava "Landroid/app/ProgressDialog;" "setProgress" "(I)V" :ret :void :args
  ((value :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/app/ProgressDialog;" "progress" "I"
      (dex-invoke-static "Ljava/lang/Math;" "max" "(II)I" 0
        (dex-invoke-static "Ljava/lang/Math;" "min" "(II)I"
          (dex-iget this "Landroid/app/ProgressDialog;" "max" "I")
          value)))))
(defjava "Landroid/app/ProgressDialog;" "getProgress" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/ProgressDialog;" "progress" "I"))))
(defjava "Landroid/app/ProgressDialog;" "setSecondaryProgress" "(I)V" :ret :void :args
  ((secondary-progress :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/app/ProgressDialog;" "secondaryProgress" "I" secondary-progress)))
(defjava "Landroid/app/ProgressDialog;" "getSecondaryProgress" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/ProgressDialog;" "secondaryProgress" "I"))))
(defjava "Landroid/app/ProgressDialog;" "setMax" "(I)V" :ret :void :args
  ((max :jint))
  :access (:public)
  (block method (dex-iput this "Landroid/app/ProgressDialog;" "max" "I" max)))
(defjava "Landroid/app/ProgressDialog;" "getMax" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/ProgressDialog;" "max" "I"))))
(defjava "Landroid/app/ProgressDialog;" "incrementProgressBy" "(I)V" :ret :void :args
  ((diff :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/ProgressDialog;" "setProgress" "(I)V"
      (dex-add-int (dex-iget this "Landroid/app/ProgressDialog;" "progress" "I") diff))))
(defjava "Landroid/app/ProgressDialog;" "incrementSecondaryProgressBy" "(I)V" :ret :void :args
  ((diff :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/app/ProgressDialog;" "secondaryProgress" "I"
      (dex-add-int (dex-iget this "Landroid/app/ProgressDialog;" "secondaryProgress" "I") diff))))
(defjava "Landroid/app/ProgressDialog;" "setIndeterminate" "(Z)V" :ret :void :args
  ((indeterminate :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/ProgressDialog;" "indeterminate" "Z" indeterminate)))
(defjava "Landroid/app/ProgressDialog;" "isIndeterminate" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/app/ProgressDialog;" "indeterminate" "Z"))))
(defjava "Landroid/app/ProgressDialog;" "setProgressStyle" "(I)V" :ret :void :args
  ((style :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/ProgressDialog;" "setProgressNumberFormat" "(Ljava/lang/String;)V" :ret :void :args
  ((format :jstring))
  :access (:public)
  (block method))
(defjava "Landroid/app/ProgressDialog;" "setProgressPercentFormat" "(Ljava/text/NumberFormat;)V" :ret :void
  :args ((format :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/ProgressDialog;" "setProgressDrawable" "(Landroid/graphics/drawable/Drawable;)V" :ret
  :void :args
  ((d :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/ProgressDialog;" "setIndeterminateDrawable" "(Landroid/graphics/drawable/Drawable;)V"
  :ret :void
  :args ((d :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/app/RemoteAction;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/app/RemoteAction.java")
(defjava-field "Landroid/app/RemoteAction;" "icon" "Landroid/graphics/drawable/Icon;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/RemoteAction;" "title" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/RemoteAction;" "contentDescription" "Ljava/lang/CharSequence;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/RemoteAction;" "actionIntent" "Landroid/app/PendingIntent;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/RemoteAction;" "enabled" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/app/RemoteAction;" "showIcon" "Z" :type :jboolean :access (:private))
(defjava "Landroid/app/RemoteAction;" "<init>"
  "(Landroid/graphics/drawable/Icon;Ljava/lang/CharSequence;Ljava/lang/CharSequence;Landroid/app/PendingIntent;)V"
  :ret :void
  :args ((icon :jobject) (title :jobject) (content-description :jobject) (intent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-boolean this "Landroid/app/RemoteAction;" "enabled" "Z" 1)
    (dex-iput-boolean this "Landroid/app/RemoteAction;" "showIcon" "Z" 1)
    (when
      (or (or (or (dex-if-eqz icon) (dex-if-eqz title)) (dex-if-eqz content-description)) (dex-if-eqz intent))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Expected icon, title, content description and action callback"))
          %new-1)))
    (dex-iput-object this "Landroid/app/RemoteAction;" "icon" "Landroid/graphics/drawable/Icon;" icon)
    (dex-iput-object this "Landroid/app/RemoteAction;" "title" "Ljava/lang/CharSequence;" title)
    (dex-iput-object this "Landroid/app/RemoteAction;" "contentDescription" "Ljava/lang/CharSequence;"
      content-description)
    (dex-iput-object this "Landroid/app/RemoteAction;" "actionIntent" "Landroid/app/PendingIntent;" intent)))
(defjava "Landroid/app/RemoteAction;" "getIcon" "()Landroid/graphics/drawable/Icon;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/RemoteAction;" "icon" "Landroid/graphics/drawable/Icon;"))))
(defjava "Landroid/app/RemoteAction;" "getTitle" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/RemoteAction;" "title" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/RemoteAction;" "getContentDescription" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/RemoteAction;" "contentDescription" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/RemoteAction;" "getActionIntent" "()Landroid/app/PendingIntent;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/RemoteAction;" "actionIntent" "Landroid/app/PendingIntent;"))))
(defjava "Landroid/app/RemoteAction;" "setEnabled" "(Z)V" :ret :void :args
  ((enabled :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/RemoteAction;" "enabled" "Z" enabled)))
(defjava "Landroid/app/RemoteAction;" "isEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/RemoteAction;" "enabled" "Z"))))
(defjava "Landroid/app/RemoteAction;" "setShouldShowIcon" "(Z)V" :ret :void :args
  ((should-show-icon :jboolean))
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/app/RemoteAction;" "showIcon" "Z" should-show-icon)))
(defjava "Landroid/app/RemoteAction;" "shouldShowIcon" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/RemoteAction;" "showIcon" "Z"))))
(defjava "Landroid/app/RemoteAction;" "clone" "()Landroid/app/RemoteAction;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((a (let ((%new-1 (dex-new-instance "Landroid/app/RemoteAction;"))) (dex-invoke-direct %new-1 "Landroid/app/RemoteAction;" "<init>" "(Landroid/graphics/drawable/Icon;Ljava/lang/CharSequence;Ljava/lang/CharSequence;Landroid/app/PendingIntent;)V" (dex-iget-object this "Landroid/app/RemoteAction;" "icon" "Landroid/graphics/drawable/Icon;") (dex-iget-object this "Landroid/app/RemoteAction;" "title" "Ljava/lang/CharSequence;") (dex-iget-object this "Landroid/app/RemoteAction;" "contentDescription" "Ljava/lang/CharSequence;") (dex-iget-object this "Landroid/app/RemoteAction;" "actionIntent" "Landroid/app/PendingIntent;")) %new-1)))
      (dex-iput-boolean a "Landroid/app/RemoteAction;" "enabled" "Z"
        (dex-iget-boolean this "Landroid/app/RemoteAction;" "enabled" "Z"))
      (dex-iput-boolean a "Landroid/app/RemoteAction;" "showIcon" "Z"
        (dex-iget-boolean this "Landroid/app/RemoteAction;" "showIcon" "Z"))
      (return-from method a))))
(defjava "Landroid/app/RemoteAction;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/RemoteAction;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/RemoteInput;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/app/RemoteInput.java")
(defjava-field "Landroid/app/RemoteInput;" "RESULTS_CLIP_LABEL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.remoteinput.results"))
(defjava-field "Landroid/app/RemoteInput;" "EXTRA_RESULTS_DATA" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.remoteinput.resultsData"))
(defjava-field "Landroid/app/RemoteInput;" "SOURCE_FREE_FORM_INPUT" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/RemoteInput;" "SOURCE_CHOICE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/RemoteInput;" "EDIT_CHOICES_BEFORE_SENDING_AUTO" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/RemoteInput;" "EDIT_CHOICES_BEFORE_SENDING_DISABLED" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/RemoteInput;" "EDIT_CHOICES_BEFORE_SENDING_ENABLED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/RemoteInput;" "EXTRA_DATA_TYPE_RESULTS_DATA" "Ljava/lang/String;" :type :jstring
  :access (:private :static :final)
  :value (dex-const-string "android.remoteinput.dataTypeResultsData"))
(defjava-field "Landroid/app/RemoteInput;" "EXTRA_RESULTS_SOURCE" "Ljava/lang/String;" :type :jstring :access
  (:private :static :final)
  :value (dex-const-string "android.remoteinput.resultsSource"))
(defjava-field "Landroid/app/RemoteInput;" "resultKey" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/app/RemoteInput;" "label" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/RemoteInput;" "choices" "[Ljava/lang/CharSequence;" :type :jarray :access
  (:private :final))
(defjava-field "Landroid/app/RemoteInput;" "allowFreeFormInput" "Z" :type :jboolean :access (:private :final))
(defjava-field "Landroid/app/RemoteInput;" "editChoicesBeforeSending" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/app/RemoteInput;" "extras" "Landroid/os/Bundle;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/RemoteInput;" "allowedDataTypes" "Ljava/util/Set;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/RemoteInput;" "<init>" "(Landroid/app/RemoteInput$Builder;)V" :ret :void :args
  ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/RemoteInput;" "resultKey" "Ljava/lang/String;"
      (dex-iget-object b "Landroid/app/RemoteInput$Builder;" "resultKey" "Ljava/lang/String;"))
    (dex-iput-object this "Landroid/app/RemoteInput;" "label" "Ljava/lang/CharSequence;"
      (dex-iget-object b "Landroid/app/RemoteInput$Builder;" "label" "Ljava/lang/CharSequence;"))
    (dex-iput-object this "Landroid/app/RemoteInput;" "choices" "[Ljava/lang/CharSequence;"
      (dex-iget-object b "Landroid/app/RemoteInput$Builder;" "choices" "[Ljava/lang/CharSequence;"))
    (dex-iput-boolean this "Landroid/app/RemoteInput;" "allowFreeFormInput" "Z"
      (dex-iget-boolean b "Landroid/app/RemoteInput$Builder;" "allowFreeFormInput" "Z"))
    (dex-iput this "Landroid/app/RemoteInput;" "editChoicesBeforeSending" "I"
      (dex-iget b "Landroid/app/RemoteInput$Builder;" "editChoicesBeforeSending" "I"))
    (dex-iput-object this "Landroid/app/RemoteInput;" "extras" "Landroid/os/Bundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "(Landroid/os/Bundle;)V"
          (dex-iget-object b "Landroid/app/RemoteInput$Builder;" "extras" "Landroid/os/Bundle;"))
        %new-1))
    (dex-iput-object this "Landroid/app/RemoteInput;" "allowedDataTypes" "Ljava/util/Set;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/HashSet;")))
        (dex-invoke-direct %new-2 "Ljava/util/HashSet;" "<init>" "(Ljava/util/Collection;)V"
          (dex-iget-object b "Landroid/app/RemoteInput$Builder;" "allowedDataTypes" "Ljava/util/HashSet;"))
        %new-2))))
(defjava "Landroid/app/RemoteInput;" "getResultKey" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/RemoteInput;" "resultKey" "Ljava/lang/String;"))))
(defjava "Landroid/app/RemoteInput;" "getLabel" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/RemoteInput;" "label" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/RemoteInput;" "getChoices" "()[Ljava/lang/CharSequence;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/RemoteInput;" "choices" "[Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/RemoteInput;" "getAllowedDataTypes" "()Ljava/util/Set;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/RemoteInput;" "allowedDataTypes" "Ljava/util/Set;"))))
(defjava "Landroid/app/RemoteInput;" "isDataOnly" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (and
            (not (dex-if-nez (dex-iget-boolean this "Landroid/app/RemoteInput;" "allowFreeFormInput" "Z")))
            (or
              (dex-if-eqz
                (dex-iget-object this "Landroid/app/RemoteInput;" "choices" "[Ljava/lang/CharSequence;"))
              (dex-if-eqz
                (dex-array-length
                  (dex-iget-object this "Landroid/app/RemoteInput;" "choices" "[Ljava/lang/CharSequence;")))))
          (not
            (dex-if-nez
              (dex-invoke-interface
                (dex-iget-object this "Landroid/app/RemoteInput;" "allowedDataTypes" "Ljava/util/Set;")
                "Ljava/util/Set;"
                "isEmpty"
                "()Z"))))))))
(defjava "Landroid/app/RemoteInput;" "getAllowFreeFormInput" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/app/RemoteInput;" "allowFreeFormInput" "Z"))))
(defjava "Landroid/app/RemoteInput;" "getEditChoicesBeforeSending" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/app/RemoteInput;" "editChoicesBeforeSending" "I"))))
(defjava "Landroid/app/RemoteInput;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/RemoteInput;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/app/RemoteInput;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/RemoteInput;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/app/RemoteInput;" "clipIntent" "(Landroid/content/Intent;)Landroid/content/Intent;" :ret
  :jobject :args
  ((intent :jobject))
  :access (:private :static)
  (block method
    (let
      ((clip (dex-invoke-virtual intent "Landroid/content/Intent;" "getClipData" "()Landroid/content/ClipData;")))
      (when
        (or
          (dex-if-eqz clip)
          (dex-if-eqz (dex-invoke-virtual clip "Landroid/content/ClipData;" "getItemCount" "()I")))
        (return-from method 0))
      (let
        ((d (dex-invoke-virtual clip "Landroid/content/ClipData;" "getDescription" "()Landroid/content/ClipDescription;")))
        (when
          (or
            (dex-if-eqz d)
            (not
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-sget-object "Landroid/app/RemoteInput;" "RESULTS_CLIP_LABEL" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  (dex-invoke-static "Ljava/lang/String;" "valueOf" "(Ljava/lang/Object;)Ljava/lang/String;"
                    (dex-invoke-virtual d "Landroid/content/ClipDescription;" "getLabel"
                      "()Ljava/lang/CharSequence;"))))))
          (return-from method 0))
        (return-from method
          (dex-invoke-virtual
            (dex-invoke-virtual clip "Landroid/content/ClipData;" "getItemAt"
              "(I)Landroid/content/ClipData$Item;"
              0)
            "Landroid/content/ClipData$Item;"
            "getIntent"
            "()Landroid/content/Intent;"))))))
(defjava "Landroid/app/RemoteInput;" "ensureClipIntent" "(Landroid/content/Intent;)Landroid/content/Intent;"
  :ret :jobject
  :args ((intent :jobject))
  :access (:private :static)
  (block method
    (let
      ((c (dex-invoke-static "Landroid/app/RemoteInput;" "clipIntent" "(Landroid/content/Intent;)Landroid/content/Intent;" intent)))
      (when
        (dex-if-eqz c)
        (progn
          (setq c
            (let
              ((%new-1 (dex-new-instance "Landroid/content/Intent;")))
              (dex-invoke-direct %new-1 "Landroid/content/Intent;" "<init>" "()V")
              %new-1))
          (dex-invoke-virtual intent "Landroid/content/Intent;" "setClipData" "(Landroid/content/ClipData;)V"
            (dex-invoke-static "Landroid/content/ClipData;" "newIntent"
              "(Ljava/lang/CharSequence;Landroid/content/Intent;)Landroid/content/ClipData;"
              (dex-sget-object "Landroid/app/RemoteInput;" "RESULTS_CLIP_LABEL" "Ljava/lang/String;")
              c))))
      (return-from method c))))
(defjava "Landroid/app/RemoteInput;" "getResultsFromIntent" "(Landroid/content/Intent;)Landroid/os/Bundle;"
  :ret :jobject
  :args ((intent :jobject))
  :access (:public :static)
  (block method
    (let
      ((c (dex-invoke-static "Landroid/app/RemoteInput;" "clipIntent" "(Landroid/content/Intent;)Landroid/content/Intent;" intent)))
      (return-from method
        (if
          (dex-if-nez c)
          (dex-invoke-virtual c "Landroid/content/Intent;" "getBundleExtra"
            "(Ljava/lang/String;)Landroid/os/Bundle;"
            (dex-sget-object "Landroid/app/RemoteInput;" "EXTRA_RESULTS_DATA" "Ljava/lang/String;"))
          0)))))
(defjava "Landroid/app/RemoteInput;" "getDataResultsFromIntent"
  "(Landroid/content/Intent;Ljava/lang/String;)Ljava/util/Map;"
  :ret :jobject
  :args ((intent :jobject) (remote-input-result-key :jstring))
  :access (:public :static)
  (block method
    (let
      ((c (dex-invoke-static "Landroid/app/RemoteInput;" "clipIntent" "(Landroid/content/Intent;)Landroid/content/Intent;" intent)))
      (when
        (or
          (dex-if-eqz c)
          (dex-if-eqz (dex-invoke-virtual c "Landroid/content/Intent;" "getExtras" "()Landroid/os/Bundle;")))
        (return-from method 0))
      (let
        ((results (let ((%new-1 (dex-new-instance "Ljava/util/HashMap;"))) (dex-invoke-direct %new-1 "Ljava/util/HashMap;" "<init>" "()V") %new-1)))
        (let
          ((%iterator-4 (dex-invoke-interface (dex-invoke-virtual (dex-invoke-virtual c "Landroid/content/Intent;" "getExtras" "()Landroid/os/Bundle;") "Landroid/os/Bundle;" "keySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
            (key 0))
          (block break-2
            (loop
              (unless
                (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
                (return-from break-2))
              (setq key
                (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
              (block continue-3
                (progn
                  (when
                    (not
                      (dex-if-nez
                        (dex-invoke-virtual key "Ljava/lang/String;" "startsWith" "(Ljava/lang/String;)Z"
                          (dex-sget-object "Landroid/app/RemoteInput;" "EXTRA_DATA_TYPE_RESULTS_DATA"
                            "Ljava/lang/String;"))))
                    (return-from continue-3))
                  (let
                    ((b (dex-invoke-virtual c "Landroid/content/Intent;" "getBundleExtra" "(Ljava/lang/String;)Landroid/os/Bundle;" key)))
                    (let
                      ((uri (if (dex-if-nez b) (dex-invoke-virtual b "Landroid/os/Bundle;" "getString" "(Ljava/lang/String;)Ljava/lang/String;" remote-input-result-key) 0)))
                      (when
                        (dex-if-nez uri)
                        (dex-check-cast "Landroid/net/Uri;"
                          (dex-invoke-virtual results "Ljava/util/HashMap;" "put"
                            "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                            (dex-invoke-virtual key "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                              (dex-invoke-virtual
                                (dex-sget-object "Landroid/app/RemoteInput;" "EXTRA_DATA_TYPE_RESULTS_DATA"
                                  "Ljava/lang/String;")
                                "Ljava/lang/String;"
                                "length"
                                "()I"))
                            (dex-invoke-static "Landroid/net/Uri;" "parse"
                              "(Ljava/lang/String;)Landroid/net/Uri;"
                              uri)))))))))))
        (return-from method
          (if (dex-if-nez (dex-invoke-virtual results "Ljava/util/HashMap;" "isEmpty" "()Z")) 0 results))))))
(defjava "Landroid/app/RemoteInput;" "addResultsToIntent"
  "([Landroid/app/RemoteInput;Landroid/content/Intent;Landroid/os/Bundle;)V"
  :ret :void
  :args ((remote-inputs :jarray) (intent :jobject) (results :jobject))
  :access (:public :static)
  (let
    ((cs 0))
    (block method
      (let
        ((c (dex-invoke-static "Landroid/app/RemoteInput;" "ensureClipIntent" "(Landroid/content/Intent;)Landroid/content/Intent;" intent)))
        (let
          ((out (dex-invoke-virtual c "Landroid/content/Intent;" "getBundleExtra" "(Ljava/lang/String;)Landroid/os/Bundle;" (dex-sget-object "Landroid/app/RemoteInput;" "EXTRA_RESULTS_DATA" "Ljava/lang/String;"))))
          (when
            (dex-if-eqz out)
            (setq out
              (let
                ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
                (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
                %new-1)))
          (let
            ((%array-5 remote-inputs) (%i-6 0) (r 0))
            (block break-2
              (loop
                (unless (dex-if-lt %i-6 (dex-array-length %array-5)) (return-from break-2))
                (setq r (dex-aget-object %array-5 %i-6))
                (block continue-3
                  (let
                    ((v (dex-invoke-virtual results "Landroid/os/Bundle;" "get" "(Ljava/lang/String;)Ljava/lang/Object;" (dex-invoke-virtual r "Landroid/app/RemoteInput;" "getResultKey" "()Ljava/lang/String;"))))
                    (when
                      (let
                        ((%object-4 v))
                        (and
                          (dex-if-nez (dex-instance-of %object-4 "Ljava/lang/CharSequence;"))
                          (progn (setq cs (dex-check-cast "Ljava/lang/CharSequence;" %object-4)) t)))
                      (dex-invoke-virtual out "Landroid/os/Bundle;" "putCharSequence"
                        "(Ljava/lang/String;Ljava/lang/CharSequence;)V"
                        (dex-invoke-virtual r "Landroid/app/RemoteInput;" "getResultKey" "()Ljava/lang/String;")
                        cs))))
                (setq %i-6 (dex-add-int %i-6 1)))))
          (dex-invoke-virtual c "Landroid/content/Intent;" "putExtra"
            "(Ljava/lang/String;Landroid/os/Bundle;)Landroid/content/Intent;"
            (dex-sget-object "Landroid/app/RemoteInput;" "EXTRA_RESULTS_DATA" "Ljava/lang/String;")
            out))))))
(defjava "Landroid/app/RemoteInput;" "addDataResultToIntent"
  "(Landroid/app/RemoteInput;Landroid/content/Intent;Ljava/util/Map;)V"
  :ret :void
  :args ((remote-input :jobject) (intent :jobject) (results :jobject))
  :access (:public :static)
  (block method
    (let
      ((c (dex-invoke-static "Landroid/app/RemoteInput;" "ensureClipIntent" "(Landroid/content/Intent;)Landroid/content/Intent;" intent)))
      (let
        ((%iterator-5 (dex-invoke-interface (dex-invoke-interface results "Ljava/util/Map;" "entrySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
          (e 0))
        (block break-1
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-1))
            (setq e (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-2
              (let
                ((key (let ((%builder-3 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %builder-3 "Ljava/lang/StringBuilder;" "<init>" "()V") (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-sget-object "Landroid/app/RemoteInput;" "EXTRA_DATA_TYPE_RESULTS_DATA" "Ljava/lang/String;")) (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "append" "(Ljava/lang/String;)Ljava/lang/StringBuilder;" (dex-check-cast "Ljava/lang/String;" (dex-invoke-interface e "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;"))) (dex-invoke-virtual %builder-3 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;"))))
                (let
                  ((b (dex-invoke-virtual c "Landroid/content/Intent;" "getBundleExtra" "(Ljava/lang/String;)Landroid/os/Bundle;" key)))
                  (when
                    (dex-if-eqz b)
                    (setq b
                      (let
                        ((%new-4 (dex-new-instance "Landroid/os/Bundle;")))
                        (dex-invoke-direct %new-4 "Landroid/os/Bundle;" "<init>" "()V")
                        %new-4)))
                  (dex-invoke-virtual b "Landroid/os/Bundle;" "putString"
                    "(Ljava/lang/String;Ljava/lang/String;)V"
                    (dex-invoke-virtual remote-input "Landroid/app/RemoteInput;" "getResultKey"
                      "()Ljava/lang/String;")
                    (dex-invoke-virtual
                      (dex-check-cast "Landroid/net/Uri;"
                        (dex-invoke-interface e "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;"))
                      "Landroid/net/Uri;"
                      "toString"
                      "()Ljava/lang/String;"))
                  (dex-invoke-virtual c "Landroid/content/Intent;" "putExtra"
                    "(Ljava/lang/String;Landroid/os/Bundle;)Landroid/content/Intent;"
                    key
                    b))))))))))
(defjava "Landroid/app/RemoteInput;" "setResultsSource" "(Landroid/content/Intent;I)V" :ret :void :args
  ((intent :jobject) (source :jint))
  :access (:public :static)
  (block method
    (dex-invoke-virtual
      (dex-invoke-static "Landroid/app/RemoteInput;" "ensureClipIntent"
        "(Landroid/content/Intent;)Landroid/content/Intent;"
        intent)
      "Landroid/content/Intent;"
      "putExtra"
      "(Ljava/lang/String;I)Landroid/content/Intent;"
      (dex-sget-object "Landroid/app/RemoteInput;" "EXTRA_RESULTS_SOURCE" "Ljava/lang/String;")
      source)))
(defjava "Landroid/app/RemoteInput;" "getResultsSource" "(Landroid/content/Intent;)I" :ret :jint :args
  ((intent :jobject))
  :access (:public :static)
  (block method
    (let
      ((c (dex-invoke-static "Landroid/app/RemoteInput;" "clipIntent" "(Landroid/content/Intent;)Landroid/content/Intent;" intent)))
      (return-from method
        (if
          (dex-if-nez c)
          (dex-invoke-virtual c "Landroid/content/Intent;" "getIntExtra" "(Ljava/lang/String;I)I"
            (dex-sget-object "Landroid/app/RemoteInput;" "EXTRA_RESULTS_SOURCE" "Ljava/lang/String;")
            (dex-sget "Landroid/app/RemoteInput;" "SOURCE_FREE_FORM_INPUT" "I"))
          (dex-sget "Landroid/app/RemoteInput;" "SOURCE_FREE_FORM_INPUT" "I"))))))
(defjava-class "Landroid/app/RemoteInput$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/app/RemoteInput.java"
  :outer "Landroid/app/RemoteInput;")
(defjava-field "Landroid/app/RemoteInput$Builder;" "resultKey" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/app/RemoteInput$Builder;" "extras" "Landroid/os/Bundle;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/RemoteInput$Builder;" "allowedDataTypes" "Ljava/util/HashSet;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/RemoteInput$Builder;" "label" "Ljava/lang/CharSequence;" :type :jobject :access
  (:private))
(defjava-field "Landroid/app/RemoteInput$Builder;" "choices" "[Ljava/lang/CharSequence;" :type :jarray :access
  (:private))
(defjava-field "Landroid/app/RemoteInput$Builder;" "allowFreeFormInput" "Z" :type :jboolean :access
  (:private))
(defjava-field "Landroid/app/RemoteInput$Builder;" "editChoicesBeforeSending" "I" :type :jint :access
  (:private))
(defjava "Landroid/app/RemoteInput$Builder;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((result-key :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/RemoteInput$Builder;" "extras" "Landroid/os/Bundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/RemoteInput$Builder;" "allowedDataTypes" "Ljava/util/HashSet;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/HashSet;")))
        (dex-invoke-direct %new-2 "Ljava/util/HashSet;" "<init>" "()V")
        %new-2))
    (dex-iput-boolean this "Landroid/app/RemoteInput$Builder;" "allowFreeFormInput" "Z" 1)
    (dex-iput this "Landroid/app/RemoteInput$Builder;" "editChoicesBeforeSending" "I"
      (dex-sget "Landroid/app/RemoteInput;" "EDIT_CHOICES_BEFORE_SENDING_AUTO" "I"))
    (when
      (dex-if-eqz result-key)
      (dex-throw
        (let
          ((%new-3 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-3 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Result key can't be null"))
          %new-3)))
    (dex-iput-object this "Landroid/app/RemoteInput$Builder;" "resultKey" "Ljava/lang/String;" result-key)))
(defjava "Landroid/app/RemoteInput$Builder;" "setLabel"
  "(Ljava/lang/CharSequence;)Landroid/app/RemoteInput$Builder;"
  :ret :jobject
  :args ((label :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/RemoteInput$Builder;" "label" "Ljava/lang/CharSequence;" label)
    (return-from method this)))
(defjava "Landroid/app/RemoteInput$Builder;" "setChoices"
  "([Ljava/lang/CharSequence;)Landroid/app/RemoteInput$Builder;"
  :ret :jobject
  :args ((choices :jarray))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/RemoteInput$Builder;" "choices" "[Ljava/lang/CharSequence;"
      (if
        (dex-if-nez choices)
        (dex-check-cast "[Ljava/lang/CharSequence;"
          (dex-invoke-virtual choices "[Ljava/lang/CharSequence;" "clone" "()Ljava/lang/Object;"))
        0))
    (return-from method this)))
(defjava "Landroid/app/RemoteInput$Builder;" "setAllowDataType"
  "(Ljava/lang/String;Z)Landroid/app/RemoteInput$Builder;"
  :ret :jobject
  :args ((mime-type :jstring) (do-allow :jboolean))
  :access (:public)
  (block method
    (if
      (dex-if-nez do-allow)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/RemoteInput$Builder;" "allowedDataTypes" "Ljava/util/HashSet;")
        "Ljava/util/HashSet;"
        "add"
        "(Ljava/lang/Object;)Z"
        mime-type)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/RemoteInput$Builder;" "allowedDataTypes" "Ljava/util/HashSet;")
        "Ljava/util/HashSet;"
        "remove"
        "(Ljava/lang/Object;)Z"
        mime-type))
    (return-from method this)))
(defjava "Landroid/app/RemoteInput$Builder;" "setAllowFreeFormInput" "(Z)Landroid/app/RemoteInput$Builder;"
  :ret :jobject
  :args ((allow-free-form-text-input :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/RemoteInput$Builder;" "allowFreeFormInput" "Z"
      allow-free-form-text-input)
    (return-from method this)))
(defjava "Landroid/app/RemoteInput$Builder;" "setEditChoicesBeforeSending"
  "(I)Landroid/app/RemoteInput$Builder;"
  :ret :jobject
  :args ((edit-choices-before-sending :jint))
  :access (:public)
  (block method
    (dex-iput this "Landroid/app/RemoteInput$Builder;" "editChoicesBeforeSending" "I"
      edit-choices-before-sending)
    (return-from method this)))
(defjava "Landroid/app/RemoteInput$Builder;" "addExtras"
  "(Landroid/os/Bundle;)Landroid/app/RemoteInput$Builder;"
  :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez extras)
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/RemoteInput$Builder;" "extras" "Landroid/os/Bundle;")
        "Landroid/os/Bundle;"
        "putAll"
        "(Landroid/os/Bundle;)V"
        extras))
    (return-from method this)))
(defjava "Landroid/app/RemoteInput$Builder;" "getExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/RemoteInput$Builder;" "extras" "Landroid/os/Bundle;"))))
(defjava "Landroid/app/RemoteInput$Builder;" "build" "()Landroid/app/RemoteInput;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/RemoteInput;")))
        (dex-invoke-direct %new-1 "Landroid/app/RemoteInput;" "<init>" "(Landroid/app/RemoteInput$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/app/SearchManager;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/content/DialogInterface$OnDismissListener;" "Landroid/content/DialogInterface$OnCancelListener;")
  :access (:public)
  :source "android/app/SearchManager.java")
(defjava-field "Landroid/app/SearchManager;" "MENU_KEY" "C" :type :jchar :access
  (:public :static :final)
  :value 115)
(defjava-field "Landroid/app/SearchManager;" "MENU_KEYCODE" "I" :type :jint :access
  (:public :static :final)
  :value 47)
(defjava-field "Landroid/app/SearchManager;" "FLAG_QUERY_REFINEMENT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/SearchManager;" "QUERY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "query"))
(defjava-field "Landroid/app/SearchManager;" "USER_QUERY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "user_query"))
(defjava-field "Landroid/app/SearchManager;" "APP_DATA" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "app_data"))
(defjava-field "Landroid/app/SearchManager;" "EXTRA_DATA_KEY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "intent_extra_data_key"))
(defjava-field "Landroid/app/SearchManager;" "ACTION_KEY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "action_key"))
(defjava-field "Landroid/app/SearchManager;" "ACTION_MSG" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "action_msg"))
(defjava-field "Landroid/app/SearchManager;" "EXTRA_SELECT_QUERY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "select_query"))
(defjava-field "Landroid/app/SearchManager;" "EXTRA_NEW_SEARCH" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "new_search"))
(defjava-field "Landroid/app/SearchManager;" "INTENT_ACTION_GLOBAL_SEARCH" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.search.action.GLOBAL_SEARCH"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_MIME_TYPE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "vnd.android.cursor.dir/vnd.android.search.suggest"))
(defjava-field "Landroid/app/SearchManager;" "SHORTCUT_MIME_TYPE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "vnd.android.cursor.item/vnd.android.search.suggest"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_URI_PATH_QUERY" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "search_suggest_query"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_URI_PATH_SHORTCUT" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "search_suggest_shortcut"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_FORMAT" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "suggest_format"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_TEXT_1" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "suggest_text_1"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_TEXT_2" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "suggest_text_2"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_TEXT_2_URL" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "suggest_text_2_url"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_ICON_1" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "suggest_icon_1"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_ICON_2" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "suggest_icon_2"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_INTENT_ACTION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "suggest_intent_action"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_INTENT_DATA" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "suggest_intent_data"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_INTENT_EXTRA_DATA" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "suggest_intent_extra_data"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_INTENT_DATA_ID" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "suggest_intent_data_id"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_QUERY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "suggest_intent_query"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_SHORTCUT_ID" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "suggest_shortcut_id"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_SPINNER_WHILE_REFRESHING" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "suggest_spinner_while_refreshing"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_COLUMN_FLAGS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "suggest_flags"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_NEVER_MAKE_SHORTCUT" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "_-1"))
(defjava-field "Landroid/app/SearchManager;" "SUGGEST_PARAMETER_LIMIT" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "limit"))
(defjava-field "Landroid/app/SearchManager;" "onDismiss" "Landroid/app/SearchManager$OnDismissListener;" :type
  :jobject :access
  (:private))
(defjava-field "Landroid/app/SearchManager;" "onCancel" "Landroid/app/SearchManager$OnCancelListener;" :type
  :jobject :access
  (:private))
(defjava "Landroid/app/SearchManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/SearchManager;" "startSearch"
  "(Ljava/lang/String;ZLandroid/content/ComponentName;Landroid/os/Bundle;Z)V"
  :ret :void
  :args ((initial-query :jstring)
          (select-initial-query :jboolean)
          (launch-activity :jobject)
          (app-search-data :jobject)
          (global-search :jboolean))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/app/SearchManager;" "onDismiss"
          "Landroid/app/SearchManager$OnDismissListener;"))
      (dex-invoke-interface
        (dex-iget-object this "Landroid/app/SearchManager;" "onDismiss"
          "Landroid/app/SearchManager$OnDismissListener;")
        "Landroid/app/SearchManager$OnDismissListener;"
        "onDismiss"
        "()V"))))
(defjava "Landroid/app/SearchManager;" "triggerSearch"
  "(Ljava/lang/String;Landroid/content/ComponentName;Landroid/os/Bundle;)V"
  :ret :void
  :args ((query :jstring) (launch-activity :jobject) (app-search-data :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/SearchManager;" "stopSearch" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/app/SearchManager;" "setOnDismissListener"
  "(Landroid/app/SearchManager$OnDismissListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/SearchManager;" "onDismiss"
      "Landroid/app/SearchManager$OnDismissListener;"
      listener)))
(defjava "Landroid/app/SearchManager;" "setOnCancelListener" "(Landroid/app/SearchManager$OnCancelListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/SearchManager;" "onCancel"
      "Landroid/app/SearchManager$OnCancelListener;"
      listener)))
(defjava "Landroid/app/SearchManager;" "onCancel" "(Landroid/content/DialogInterface;)V" :ret :void :args
  ((dialog :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/app/SearchManager;" "onCancel"
          "Landroid/app/SearchManager$OnCancelListener;"))
      (dex-invoke-interface
        (dex-iget-object this "Landroid/app/SearchManager;" "onCancel"
          "Landroid/app/SearchManager$OnCancelListener;")
        "Landroid/app/SearchManager$OnCancelListener;"
        "onCancel"
        "()V"))))
(defjava "Landroid/app/SearchManager;" "onDismiss" "(Landroid/content/DialogInterface;)V" :ret :void :args
  ((dialog :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-iget-object this "Landroid/app/SearchManager;" "onDismiss"
          "Landroid/app/SearchManager$OnDismissListener;"))
      (dex-invoke-interface
        (dex-iget-object this "Landroid/app/SearchManager;" "onDismiss"
          "Landroid/app/SearchManager$OnDismissListener;")
        "Landroid/app/SearchManager$OnDismissListener;"
        "onDismiss"
        "()V"))))
(defjava "Landroid/app/SearchManager;" "getSearchableInfo"
  "(Landroid/content/ComponentName;)Landroid/app/SearchableInfo;"
  :ret :jobject
  :args ((component-name :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchManager;" "getSearchablesInGlobalSearch" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-invoke-static "Ljava/util/Collections;" "emptyList" "()Ljava/util/List;"))))
(defjava "Landroid/app/SearchManager;" "getGlobalSearchActivity" "()Landroid/content/ComponentName;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchManager;" "getAssistIntent" "(Z)Landroid/content/Intent;" :ret :jobject :args
  ((incl-context :jboolean))
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/app/SearchManager$OnDismissListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/app/SearchManager.java"
  :outer "Landroid/app/SearchManager;")
(defjava "Landroid/app/SearchManager$OnDismissListener;" "onDismiss" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/app/SearchManager$OnCancelListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/app/SearchManager.java"
  :outer "Landroid/app/SearchManager;")
(defjava "Landroid/app/SearchManager$OnCancelListener;" "onCancel" "()V" :ret :void :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/app/SearchableInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/app/SearchableInfo.java")
(defjava-field "Landroid/app/SearchableInfo;" "searchActivity" "Landroid/content/ComponentName;" :type :jobject
  :access (:private :final))
(defjava "Landroid/app/SearchableInfo;" "<init>" "(Landroid/content/ComponentName;)V" :ret :void :args
  ((search-activity :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/SearchableInfo;" "searchActivity" "Landroid/content/ComponentName;"
      search-activity)))
(defjava "Landroid/app/SearchableInfo;" "getSearchActivity" "()Landroid/content/ComponentName;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/SearchableInfo;" "searchActivity" "Landroid/content/ComponentName;"))))
(defjava "Landroid/app/SearchableInfo;" "getSuggestAuthority" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getSuggestPath" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getSuggestSelection" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getSuggestIntentAction" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getSuggestIntentData" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getSuggestThreshold" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getHintId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getInputType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/app/SearchableInfo;" "getImeOptions" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 3)))
(defjava "Landroid/app/SearchableInfo;" "getVoiceSearchEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getVoiceSearchLaunchWebSearch" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getVoiceSearchLaunchRecognizer" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getVoiceLanguageModeId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getVoicePromptTextId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getVoiceLanguageId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getVoiceMaxResults" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "shouldRewriteQueryFromData" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "shouldRewriteQueryFromText" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "shouldIncludeInGlobalSearch" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "queryAfterZeroResults" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "autoUrlDetect" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "getSettingsDescriptionId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/SearchableInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/Service;" :super "Landroid/content/ContextWrapper;" :interfaces
  ("Landroid/content/ComponentCallbacks2;")
  :access (:public :abstract)
  :source "android/app/Service.java")
(defjava-field "Landroid/app/Service;" "START_STICKY_COMPATIBILITY" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Service;" "START_STICKY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Service;" "START_NOT_STICKY" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/Service;" "START_REDELIVER_INTENT" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/Service;" "START_CONTINUATION_MASK" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/app/Service;" "START_FLAG_REDELIVERY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Service;" "START_FLAG_RETRY" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/Service;" "STOP_FOREGROUND_REMOVE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/Service;" "STOP_FOREGROUND_DETACH" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/Service;" "STOP_FOREGROUND_LEGACY" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/Service;" "application" "Landroid/app/Application;" :type :jobject :access
  (:private))
(defjava "Landroid/app/Service;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/content/ContextWrapper;" "<init>" "(Landroid/content/Context;)V" 0)))
(defjava "Landroid/app/Service;" "attachService" "(Landroid/content/Context;Landroid/app/Application;)V" :ret
  :void :args
  ((base :jobject) (app :jobject))
  :access (:public :final)
  (block method
    (dex-invoke-virtual this "Landroid/app/Service;" "attachBaseContext" "(Landroid/content/Context;)V" base)
    (dex-iput-object this "Landroid/app/Service;" "application" "Landroid/app/Application;" app)))
(defjava "Landroid/app/Service;" "getApplication" "()Landroid/app/Application;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/Service;" "application" "Landroid/app/Application;"))))
(defjava "Landroid/app/Service;" "onCreate" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Service;" "onStart" "(Landroid/content/Intent;I)V" :ret :void :args
  ((intent :jobject) (start-id :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Service;" "onStartCommand" "(Landroid/content/Intent;II)I" :ret :jint :args
  ((intent :jobject) (flags :jint) (start-id :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/Service;" "onStart" "(Landroid/content/Intent;I)V" intent start-id)
    (return-from method (dex-sget "Landroid/app/Service;" "START_STICKY" "I"))))
(defjava "Landroid/app/Service;" "onDestroy" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Service;" "onConfigurationChanged" "(Landroid/content/res/Configuration;)V" :ret :void
  :args ((new-config :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Service;" "onLowMemory" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/Service;" "onTrimMemory" "(I)V" :ret :void :args
  ((level :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Service;" "onBind" "(Landroid/content/Intent;)Landroid/os/IBinder;" :ret :jobject :args
  ((intent :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/Service;" "onUnbind" "(Landroid/content/Intent;)Z" :ret :jboolean :args
  ((intent :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/Service;" "onRebind" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Service;" "onTaskRemoved" "(Landroid/content/Intent;)V" :ret :void :args
  ((root-intent :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/Service;" "onTimeout" "(I)V" :ret :void :args
  ((start-id :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Service;" "onTimeout" "(II)V" :ret :void :args
  ((start-id :jint) (fgs-type :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/Service;" "stopSelf" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method (dex-invoke-static "Lsnx/android/app/Services;" "stop" "(Landroid/app/Service;)V" this)))
(defjava "Landroid/app/Service;" "stopSelf" "(I)V" :ret :void :args
  ((start-id :jint))
  :access (:public :final)
  (block method (dex-invoke-virtual this "Landroid/app/Service;" "stopSelf" "()V")))
(defjava "Landroid/app/Service;" "stopSelfResult" "(I)Z" :ret :jboolean :args
  ((start-id :jint))
  :access (:public :final)
  (block method (dex-invoke-virtual this "Landroid/app/Service;" "stopSelf" "()V") (return-from method 1)))
(defjava "Landroid/app/Service;" "startForeground" "(ILandroid/app/Notification;)V" :ret :void :args
  ((id :jint) (notification :jobject))
  :access (:public :final)
  (block method))
(defjava "Landroid/app/Service;" "startForeground" "(ILandroid/app/Notification;I)V" :ret :void :args
  ((id :jint) (notification :jobject) (foreground-service-type :jint))
  :access (:public :final)
  (block method))
(defjava "Landroid/app/Service;" "stopForeground" "(Z)V" :ret :void :args
  ((remove-notification :jboolean))
  :access (:public :final)
  (block method))
(defjava "Landroid/app/Service;" "stopForeground" "(I)V" :ret :void :args
  ((notification-behavior :jint))
  :access (:public :final)
  (block method))
(defjava "Landroid/app/Service;" "getForegroundServiceType" "()I" :ret :jint :args
  ()
  :access (:public :final)
  (block method (return-from method 0)))
(defjava-class "Landroid/app/ServiceStartNotAllowedException;" :super "Ljava/lang/IllegalStateException;"
  :access (:public :abstract)
  :source "android/app/ServiceStartNotAllowedException.java")
(defjava "Landroid/app/ServiceStartNotAllowedException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((message :jstring))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V" message)))
(defjava-class "Landroid/app/SharedElementCallback;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/app/SharedElementCallback.java")
(defjava "Landroid/app/SharedElementCallback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/SharedElementCallback;" "onSharedElementsArrived"
  "(Ljava/util/List;Ljava/util/List;Landroid/app/SharedElementCallback$OnSharedElementsReadyListener;)V"
  :ret :void
  :args ((shared-element-names :jobject) (shared-elements :jobject) (listener :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface listener "Landroid/app/SharedElementCallback$OnSharedElementsReadyListener;"
      "onSharedElementsReady"
      "()V")))
(defjava-class "Landroid/app/SharedElementCallback$OnSharedElementsReadyListener;" :super "Ljava/lang/Object;"
  :access (:public :static :abstract :interface)
  :source "android/app/SharedElementCallback.java"
  :outer "Landroid/app/SharedElementCallback;")
(defjava "Landroid/app/SharedElementCallback$OnSharedElementsReadyListener;" "onSharedElementsReady" "()V" :ret
  :void :args
  ()
  :access (:public :abstract))
(defjava-class "Landroid/app/SuperNotCalledException;" :super "Landroid/util/AndroidRuntimeException;" :access
  (:public :final)
  :source "android/app/SuperNotCalledException.java")
(defjava "Landroid/app/SuperNotCalledException;" "<init>" "(Ljava/lang/String;)V" :ret :void :args
  ((msg :jstring))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/util/AndroidRuntimeException;" "<init>" "(Ljava/lang/String;)V" msg)))
(defjava-class "Landroid/app/TaskStackBuilder;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/TaskStackBuilder.java")
(defjava-field "Landroid/app/TaskStackBuilder;" "intents" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/TaskStackBuilder;" "source" "Landroid/content/Context;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/TaskStackBuilder;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((source :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/TaskStackBuilder;" "intents" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/TaskStackBuilder;" "source" "Landroid/content/Context;" source)))
(defjava "Landroid/app/TaskStackBuilder;" "create" "(Landroid/content/Context;)Landroid/app/TaskStackBuilder;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/TaskStackBuilder;")))
        (dex-invoke-direct %new-1 "Landroid/app/TaskStackBuilder;" "<init>" "(Landroid/content/Context;)V"
          context)
        %new-1))))
(defjava "Landroid/app/TaskStackBuilder;" "addNextIntent"
  "(Landroid/content/Intent;)Landroid/app/TaskStackBuilder;"
  :ret :jobject
  :args ((next-intent :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/TaskStackBuilder;" "intents" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      next-intent)
    (return-from method this)))
(defjava "Landroid/app/TaskStackBuilder;" "addNextIntentWithParentStack"
  "(Landroid/content/Intent;)Landroid/app/TaskStackBuilder;"
  :ret :jobject
  :args ((next-intent :jobject))
  :access (:public)
  (block method
    (let
      ((target (dex-invoke-virtual next-intent "Landroid/content/Intent;" "getComponent" "()Landroid/content/ComponentName;")))
      (when
        (dex-if-eqz target)
        (setq target
          (dex-invoke-virtual next-intent "Landroid/content/Intent;" "resolveActivity"
            "(Landroid/content/pm/PackageManager;)Landroid/content/ComponentName;"
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/TaskStackBuilder;" "source" "Landroid/content/Context;")
              "Landroid/content/Context;"
              "getPackageManager"
              "()Landroid/content/pm/PackageManager;"))))
      (when
        (dex-if-nez target)
        (dex-invoke-virtual this "Landroid/app/TaskStackBuilder;" "addParentStack"
          "(Landroid/content/ComponentName;)Landroid/app/TaskStackBuilder;"
          target))
      (dex-invoke-virtual this "Landroid/app/TaskStackBuilder;" "addNextIntent"
        "(Landroid/content/Intent;)Landroid/app/TaskStackBuilder;"
        next-intent)
      (return-from method this))))
(defjava "Landroid/app/TaskStackBuilder;" "addParentStack"
  "(Landroid/app/Activity;)Landroid/app/TaskStackBuilder;"
  :ret :jobject
  :args ((source-activity :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/TaskStackBuilder;" "addParentStack"
        "(Landroid/content/ComponentName;)Landroid/app/TaskStackBuilder;"
        (dex-invoke-virtual source-activity "Landroid/app/Activity;" "getComponentName"
          "()Landroid/content/ComponentName;")))))
(defjava "Landroid/app/TaskStackBuilder;" "addParentStack" "(Ljava/lang/Class;)Landroid/app/TaskStackBuilder;"
  :ret :jobject
  :args ((source-activity-class :jclass))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/TaskStackBuilder;" "addParentStack"
        "(Landroid/content/ComponentName;)Landroid/app/TaskStackBuilder;"
        (let
          ((%new-1 (dex-new-instance "Landroid/content/ComponentName;")))
          (dex-invoke-direct %new-1 "Landroid/content/ComponentName;" "<init>"
            "(Landroid/content/Context;Ljava/lang/Class;)V"
            (dex-iget-object this "Landroid/app/TaskStackBuilder;" "source" "Landroid/content/Context;")
            source-activity-class)
          %new-1)))))
(defjava "Landroid/app/TaskStackBuilder;" "addParentStack"
  "(Landroid/content/ComponentName;)Landroid/app/TaskStackBuilder;"
  :ret :jobject
  :args ((source-activity-name :jobject))
  :access (:public)
  (block method
    (let
      ((insert-at (dex-invoke-virtual (dex-iget-object this "Landroid/app/TaskStackBuilder;" "intents" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I")))
      (let
        ((pm (dex-invoke-virtual (dex-iget-object this "Landroid/app/TaskStackBuilder;" "source" "Landroid/content/Context;") "Landroid/content/Context;" "getPackageManager" "()Landroid/content/pm/PackageManager;")))
        (dex-try
          (let
            ((info (dex-invoke-virtual pm "Landroid/content/pm/PackageManager;" "getActivityInfo" "(Landroid/content/ComponentName;I)Landroid/content/pm/ActivityInfo;" source-activity-name 0)))
            (block break-1
              (loop
                (unless
                  (and
                    (dex-if-nez info)
                    (dex-if-nez
                      (dex-iget-object info "Landroid/content/pm/ActivityInfo;" "parentActivityName"
                        "Ljava/lang/String;")))
                  (return-from break-1))
                (block continue-2
                  (let
                    ((parent (let ((%new-3 (dex-new-instance "Landroid/content/ComponentName;"))) (dex-invoke-direct %new-3 "Landroid/content/ComponentName;" "<init>" "(Ljava/lang/String;Ljava/lang/String;)V" (dex-iget-object info "Landroid/content/pm/PackageItemInfo;" "packageName" "Ljava/lang/String;") (dex-iget-object info "Landroid/content/pm/ActivityInfo;" "parentActivityName" "Ljava/lang/String;")) %new-3)))
                    (dex-invoke-virtual
                      (dex-iget-object this "Landroid/app/TaskStackBuilder;" "intents" "Ljava/util/ArrayList;")
                      "Ljava/util/ArrayList;"
                      "add"
                      "(ILjava/lang/Object;)V"
                      insert-at
                      (dex-invoke-virtual
                        (let
                          ((%new-4 (dex-new-instance "Landroid/content/Intent;")))
                          (dex-invoke-direct %new-4 "Landroid/content/Intent;" "<init>" "()V")
                          %new-4)
                        "Landroid/content/Intent;"
                        "setComponent"
                        "(Landroid/content/ComponentName;)Landroid/content/Intent;"
                        parent))
                    (setq info
                      (dex-invoke-virtual pm "Landroid/content/pm/PackageManager;" "getActivityInfo"
                        "(Landroid/content/ComponentName;I)Landroid/content/pm/ActivityInfo;"
                        parent
                        0)))))))
          (:catch
            ("Landroid/content/pm/PackageManager$NameNotFoundException;")
            e
            (dex-throw
              (let
                ((%new-5 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
                (dex-invoke-direct %new-5 "Ljava/lang/IllegalArgumentException;" "<init>"
                  "(Ljava/lang/Throwable;)V"
                  e)
                %new-5))))
        (return-from method this)))))
(defjava "Landroid/app/TaskStackBuilder;" "getIntentCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/TaskStackBuilder;" "intents" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/app/TaskStackBuilder;" "getIntent" "(I)Landroid/content/Intent;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/TaskStackBuilder;" "editIntentAt" "(I)Landroid/content/Intent;"
        index))))
(defjava "Landroid/app/TaskStackBuilder;" "editIntentAt" "(I)Landroid/content/Intent;" :ret :jobject :args
  ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/content/Intent;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/TaskStackBuilder;" "intents" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "get"
          "(I)Ljava/lang/Object;"
          index)))))
(defjava "Landroid/app/TaskStackBuilder;" "getIntents" "()[Landroid/content/Intent;" :ret :jarray :args
  ()
  :access (:public)
  (block method
    (let
      ((out (dex-new-array "[Landroid/content/Intent;" (dex-invoke-virtual (dex-iget-object this "Landroid/app/TaskStackBuilder;" "intents" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "size" "()I"))))
      (when (dex-if-eqz (dex-array-length out)) (return-from method out))
      (let*
        ((%array-1 out) (%index-2 0))
        (dex-aput-object %array-1 %index-2
          (dex-invoke-virtual
            (let
              ((%new-3 (dex-new-instance "Landroid/content/Intent;")))
              (dex-invoke-direct %new-3 "Landroid/content/Intent;" "<init>" "(Landroid/content/Intent;)V"
                (dex-check-cast "Landroid/content/Intent;"
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/app/TaskStackBuilder;" "intents" "Ljava/util/ArrayList;")
                    "Ljava/util/ArrayList;"
                    "get"
                    "(I)Ljava/lang/Object;"
                    0)))
              %new-3)
            "Landroid/content/Intent;"
            "addFlags"
            "(I)Landroid/content/Intent;"
            (dex-or-int
              (dex-or-int
                (dex-sget "Landroid/content/Intent;" "FLAG_ACTIVITY_NEW_TASK" "I")
                (dex-sget "Landroid/content/Intent;" "FLAG_ACTIVITY_CLEAR_TASK" "I"))
              (dex-sget "Landroid/content/Intent;" "FLAG_ACTIVITY_TASK_ON_HOME" "I")))))
      (let*
        ((i 1))
        (block break-4
          (loop
            (unless (dex-if-lt i (dex-array-length out)) (return-from break-4))
            (block continue-5
              (let*
                ((%array-6 out) (%index-7 i))
                (dex-aput-object %array-6 %index-7
                  (let
                    ((%new-8 (dex-new-instance "Landroid/content/Intent;")))
                    (dex-invoke-direct %new-8 "Landroid/content/Intent;" "<init>" "(Landroid/content/Intent;)V"
                      (dex-check-cast "Landroid/content/Intent;"
                        (dex-invoke-virtual
                          (dex-iget-object this "Landroid/app/TaskStackBuilder;" "intents"
                            "Ljava/util/ArrayList;")
                          "Ljava/util/ArrayList;"
                          "get"
                          "(I)Ljava/lang/Object;"
                          i)))
                    %new-8))))
            (setq i (dex-add-int i 1)))))
      (return-from method out))))
(defjava "Landroid/app/TaskStackBuilder;" "startActivities" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/TaskStackBuilder;" "startActivities" "(Landroid/os/Bundle;)V" 0)))
(defjava "Landroid/app/TaskStackBuilder;" "startActivities" "(Landroid/os/Bundle;)V" :ret :void :args
  ((options :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/TaskStackBuilder;" "intents" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "isEmpty"
          "()Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "No intents added to TaskStackBuilder; cannot startActivities"))
          %new-1)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/TaskStackBuilder;" "source" "Landroid/content/Context;")
      "Landroid/content/Context;"
      "startActivities"
      "([Landroid/content/Intent;Landroid/os/Bundle;)V"
      (dex-invoke-virtual this "Landroid/app/TaskStackBuilder;" "getIntents" "()[Landroid/content/Intent;")
      options)))
(defjava "Landroid/app/TaskStackBuilder;" "getPendingIntent" "(II)Landroid/app/PendingIntent;" :ret :jobject
  :args ((request-code :jint) (flags :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/TaskStackBuilder;" "getPendingIntent"
        "(IILandroid/os/Bundle;)Landroid/app/PendingIntent;"
        request-code
        flags
        0))))
(defjava "Landroid/app/TaskStackBuilder;" "getPendingIntent"
  "(IILandroid/os/Bundle;)Landroid/app/PendingIntent;"
  :ret :jobject
  :args ((request-code :jint) (flags :jint) (options :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-nez
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/TaskStackBuilder;" "intents" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "isEmpty"
          "()Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "No intents added to TaskStackBuilder; cannot getPendingIntent"))
          %new-1)))
    (return-from method
      (dex-invoke-static "Landroid/app/PendingIntent;" "getActivities"
        "(Landroid/content/Context;I[Landroid/content/Intent;ILandroid/os/Bundle;)Landroid/app/PendingIntent;"
        (dex-iget-object this "Landroid/app/TaskStackBuilder;" "source" "Landroid/content/Context;")
        request-code
        (dex-invoke-virtual this "Landroid/app/TaskStackBuilder;" "getIntents" "()[Landroid/content/Intent;")
        flags
        options))))
(defjava-class "Landroid/app/UiModeManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/UiModeManager.java")
(defjava-field "Landroid/app/UiModeManager;" "MODE_NIGHT_AUTO" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/UiModeManager;" "MODE_NIGHT_NO" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/UiModeManager;" "MODE_NIGHT_YES" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/UiModeManager;" "MODE_NIGHT_CUSTOM" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava "Landroid/app/UiModeManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/UiModeManager;" "getCurrentModeType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/content/res/Configuration;" "UI_MODE_TYPE_NORMAL" "I"))))
(defjava "Landroid/app/UiModeManager;" "getNightMode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-invoke-virtual
            (dex-invoke-static "Lsnx/android/Device;" "configuration" "()Landroid/content/res/Configuration;")
            "Landroid/content/res/Configuration;"
            "isNightModeActive"
            "()Z"))
        (dex-sget "Landroid/app/UiModeManager;" "MODE_NIGHT_YES" "I")
        (dex-sget "Landroid/app/UiModeManager;" "MODE_NIGHT_NO" "I")))))
(defjava "Landroid/app/UiModeManager;" "setNightMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/UiModeManager;" "setApplicationNightMode" "(I)V" :ret :void :args
  ((mode :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/UiModeManager;" "getContrast" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-float 0))))
(defjava-class "Landroid/app/WallpaperManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/WallpaperManager.java")
(defjava-field "Landroid/app/WallpaperManager;" "FLAG_SYSTEM" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/WallpaperManager;" "FLAG_LOCK" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/WallpaperManager;" "ACTION_CHANGE_LIVE_WALLPAPER" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.service.wallpaper.CHANGE_LIVE_WALLPAPER"))
(defjava-field "Landroid/app/WallpaperManager;" "ACTION_LIVE_WALLPAPER_CHOOSER" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.service.wallpaper.LIVE_WALLPAPER_CHOOSER"))
(defjava-field "Landroid/app/WallpaperManager;" "EXTRA_LIVE_WALLPAPER_COMPONENT" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.service.wallpaper.extra.LIVE_WALLPAPER_COMPONENT"))
(defjava-field "Landroid/app/WallpaperManager;" "INSTANCE" "Landroid/app/WallpaperManager;" :type :jobject
  :access (:private :static :final))
(defjava "Landroid/app/WallpaperManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/WallpaperManager;" "getInstance"
  "(Landroid/content/Context;)Landroid/app/WallpaperManager;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/app/WallpaperManager;" "INSTANCE" "Landroid/app/WallpaperManager;"))))
(defjava "Landroid/app/WallpaperManager;" "isWallpaperSupported" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "isSetWallpaperAllowed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "getDrawable" "()Landroid/graphics/drawable/Drawable;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "getDrawable" "(I)Landroid/graphics/drawable/Drawable;" :ret :jobject
  :args ((which :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "peekDrawable" "()Landroid/graphics/drawable/Drawable;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "getFastDrawable" "()Landroid/graphics/drawable/Drawable;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "peekFastDrawable" "()Landroid/graphics/drawable/Drawable;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "getBuiltInDrawable" "()Landroid/graphics/drawable/Drawable;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "getWallpaperId" "(I)I" :ret :jint :args
  ((which :jint))
  :access (:public)
  (block method (return-from method -1)))
(defjava "Landroid/app/WallpaperManager;" "getDesiredMinimumWidth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "getDesiredMinimumHeight" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "suggestDesiredDimensions" "(II)V" :ret :void :args
  ((minimum-width :jint) (minimum-height :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/WallpaperManager;" "setBitmap" "(Landroid/graphics/Bitmap;)V" :ret :void :args
  ((bitmap :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/WallpaperManager;" "setBitmap" "(Landroid/graphics/Bitmap;Landroid/graphics/Rect;ZI)I"
  :ret :jint
  :args ((full-image :jobject) (visible-crop-hint :jobject) (allow-backup :jboolean) (which :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "setResource" "(I)V" :ret :void :args
  ((resid :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/WallpaperManager;" "setResource" "(II)I" :ret :jint :args
  ((resid :jint) (which :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/WallpaperManager;" "setStream" "(Ljava/io/InputStream;)V" :ret :void :args
  ((bitmap-data :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/WallpaperManager;" "clear" "()V" :ret :void :args () :access (:public) (block method))
(defjava "Landroid/app/WallpaperManager;" "clear" "(I)V" :ret :void :args
  ((which :jint))
  :access (:public)
  (block method))
(defjava "Landroid/app/WallpaperManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/app/WallpaperManager;" "INSTANCE" "Landroid/app/WallpaperManager;"
      (let
        ((%new-1 (dex-new-instance "Landroid/app/WallpaperManager;")))
        (dex-invoke-direct %new-1 "Landroid/app/WallpaperManager;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/app/admin/DevicePolicyManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/app/admin/DevicePolicyManager.java")
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "ACTION_ADD_DEVICE_ADMIN" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.action.ADD_DEVICE_ADMIN"))
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "ACTION_SET_NEW_PASSWORD" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.action.SET_NEW_PASSWORD"))
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "ACTION_START_ENCRYPTION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.action.START_ENCRYPTION"))
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "EXTRA_DEVICE_ADMIN" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.extra.DEVICE_ADMIN"))
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "EXTRA_ADD_EXPLANATION" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.extra.ADD_EXPLANATION"))
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "ENCRYPTION_STATUS_UNSUPPORTED" "I" :type :jint
  :access (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "ENCRYPTION_STATUS_INACTIVE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "ENCRYPTION_STATUS_ACTIVATING" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "ENCRYPTION_STATUS_ACTIVE" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "ENCRYPTION_STATUS_ACTIVE_DEFAULT_KEY" "I" :type :jint
  :access (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "ENCRYPTION_STATUS_ACTIVE_PER_USER" "I" :type :jint
  :access (:public :static :final)
  :value 5)
(defjava-field "Landroid/app/admin/DevicePolicyManager;" "PASSWORD_QUALITY_UNSPECIFIED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava "Landroid/app/admin/DevicePolicyManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/admin/DevicePolicyManager;" "isAdminActive" "(Landroid/content/ComponentName;)Z" :ret
  :jboolean :args
  ((admin :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/admin/DevicePolicyManager;" "getActiveAdmins" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/admin/DevicePolicyManager;" "isDeviceOwnerApp" "(Ljava/lang/String;)Z" :ret :jboolean
  :args ((package-name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/admin/DevicePolicyManager;" "isProfileOwnerApp" "(Ljava/lang/String;)Z" :ret :jboolean
  :args ((package-name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/admin/DevicePolicyManager;" "isDeviceManaged" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/admin/DevicePolicyManager;" "isLockTaskPermitted" "(Ljava/lang/String;)Z" :ret :jboolean
  :args ((package-name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/admin/DevicePolicyManager;" "getCameraDisabled" "(Landroid/content/ComponentName;)Z"
  :ret :jboolean
  :args ((admin :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/admin/DevicePolicyManager;" "getScreenCaptureDisabled"
  "(Landroid/content/ComponentName;)Z"
  :ret :jboolean
  :args ((admin :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/admin/DevicePolicyManager;" "getStorageEncryptionStatus" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget "Landroid/app/admin/DevicePolicyManager;" "ENCRYPTION_STATUS_UNSUPPORTED" "I"))))
(defjava "Landroid/app/admin/DevicePolicyManager;" "getPasswordQuality" "(Landroid/content/ComponentName;)I"
  :ret :jint
  :args ((admin :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-sget "Landroid/app/admin/DevicePolicyManager;" "PASSWORD_QUALITY_UNSPECIFIED" "I"))))
(defjava "Landroid/app/admin/DevicePolicyManager;" "isActivePasswordSufficient" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/app/admin/DevicePolicyManager;" "getKeyguardDisabledFeatures"
  "(Landroid/content/ComponentName;)I"
  :ret :jint
  :args ((admin :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/admin/DevicePolicyManager;" "getApplicationRestrictions"
  "(Landroid/content/ComponentName;Ljava/lang/String;)Landroid/os/Bundle;"
  :ret :jobject
  :args ((admin :jobject) (package-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/app/assist/AssistStructure;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/app/assist/AssistStructure.java")
(defjava-field "Landroid/app/assist/AssistStructure;" "windows" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/assist/AssistStructure;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/assist/AssistStructure;" "windows" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/assist/AssistStructure;" "getWindowNodeCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/assist/AssistStructure;" "windows" "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/app/assist/AssistStructure;" "getWindowNodeAt"
  "(I)Landroid/app/assist/AssistStructure$WindowNode;"
  :ret :jobject
  :args ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/app/assist/AssistStructure$WindowNode;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/assist/AssistStructure;" "windows" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "get"
          "(I)Ljava/lang/Object;"
          index)))))
(defjava "Landroid/app/assist/AssistStructure;" "getActivityComponent" "()Landroid/content/ComponentName;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/assist/AssistStructure;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/assist/AssistStructure;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/assist/AssistStructure$WindowNode;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/assist/AssistStructure.java"
  :outer "Landroid/app/assist/AssistStructure;")
(defjava-field "Landroid/app/assist/AssistStructure$WindowNode;" "root"
  "Landroid/app/assist/AssistStructure$ViewNode;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/assist/AssistStructure$WindowNode;" "title" "Ljava/lang/CharSequence;" :type
  :jobject :access
  (:private :final))
(defjava "Landroid/app/assist/AssistStructure$WindowNode;" "<init>"
  "(Landroid/app/assist/AssistStructure$ViewNode;Ljava/lang/CharSequence;)V"
  :ret :void
  :args ((root :jobject) (title :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/assist/AssistStructure$WindowNode;" "root"
      "Landroid/app/assist/AssistStructure$ViewNode;"
      root)
    (dex-iput-object this "Landroid/app/assist/AssistStructure$WindowNode;" "title" "Ljava/lang/CharSequence;"
      title)))
(defjava "Landroid/app/assist/AssistStructure$WindowNode;" "getRootViewNode"
  "()Landroid/app/assist/AssistStructure$ViewNode;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$WindowNode;" "root"
        "Landroid/app/assist/AssistStructure$ViewNode;"))))
(defjava "Landroid/app/assist/AssistStructure$WindowNode;" "getTitle" "()Ljava/lang/CharSequence;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$WindowNode;" "title"
        "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/assist/AssistStructure$WindowNode;" "getLeft" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/assist/AssistStructure$WindowNode;" "getTop" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/assist/AssistStructure$WindowNode;" "getWidth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/assist/AssistStructure$WindowNode;" "getHeight" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/assist/AssistStructure$WindowNode;" "getDisplayId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/app/assist/AssistStructure$ViewNode;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/assist/AssistStructure.java"
  :outer "Landroid/app/assist/AssistStructure;")
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "children" "Ljava/util/ArrayList;" :type
  :jobject :access
  (:final))
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "autofillId"
  "Landroid/view/autofill/AutofillId;"
  :type :jobject)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "autofillValue"
  "Landroid/view/autofill/AutofillValue;"
  :type :jobject)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "autofillHints" "[Ljava/lang/String;" :type
  :jarray)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "autofillOptions" "[Ljava/lang/CharSequence;"
  :type :jarray)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "className" "Ljava/lang/String;" :type :jstring)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "hint" "Ljava/lang/String;" :type :jstring)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "idEntry" "Ljava/lang/String;" :type :jstring)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "idPackage" "Ljava/lang/String;" :type :jstring)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "webDomain" "Ljava/lang/String;" :type :jstring)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "webScheme" "Ljava/lang/String;" :type :jstring)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "text" "Ljava/lang/CharSequence;" :type :jobject)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "contentDescription" "Ljava/lang/CharSequence;"
  :type :jobject)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "inputType" "I" :type :jint)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "id" "I" :type :jint)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "visibility" "I" :type :jint)
(defjava-field "Landroid/app/assist/AssistStructure$ViewNode;" "focused" "Z" :type :jboolean)
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/assist/AssistStructure$ViewNode;" "children" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput this "Landroid/app/assist/AssistStructure$ViewNode;" "id" "I"
      (dex-sget "Landroid/view/View;" "NO_ID" "I"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/assist/AssistStructure$ViewNode;" "id" "I"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getIdPackage" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "idPackage" "Ljava/lang/String;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getIdType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getIdEntry" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "idEntry" "Ljava/lang/String;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getAutofillId" "()Landroid/view/autofill/AutofillId;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "autofillId"
        "Landroid/view/autofill/AutofillId;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getAutofillType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getAutofillHints" "()[Ljava/lang/String;" :ret
  :jarray :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "autofillHints"
        "[Ljava/lang/String;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getAutofillValue"
  "()Landroid/view/autofill/AutofillValue;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "autofillValue"
        "Landroid/view/autofill/AutofillValue;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getAutofillOptions" "()[Ljava/lang/CharSequence;"
  :ret :jarray
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "autofillOptions"
        "[Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getInputType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/app/assist/AssistStructure$ViewNode;" "inputType" "I"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getClassName" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "className" "Ljava/lang/String;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getHint" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "hint" "Ljava/lang/String;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getText" "()Ljava/lang/CharSequence;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "text" "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getContentDescription" "()Ljava/lang/CharSequence;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "contentDescription"
        "Ljava/lang/CharSequence;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getWebDomain" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "webDomain" "Ljava/lang/String;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getWebScheme" "()Ljava/lang/String;" :ret :jstring
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "webScheme" "Ljava/lang/String;"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getHtmlInfo"
  "()Landroid/view/ViewStructure$HtmlInfo;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getVisibility" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget this "Landroid/app/assist/AssistStructure$ViewNode;" "visibility" "I"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "isFocused" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-boolean this "Landroid/app/assist/AssistStructure$ViewNode;" "focused" "Z"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getChildCount" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "children"
          "Ljava/util/ArrayList;")
        "Ljava/util/ArrayList;"
        "size"
        "()I"))))
(defjava "Landroid/app/assist/AssistStructure$ViewNode;" "getChildAt"
  "(I)Landroid/app/assist/AssistStructure$ViewNode;"
  :ret :jobject
  :args ((index :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/app/assist/AssistStructure$ViewNode;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/app/assist/AssistStructure$ViewNode;" "children"
            "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "get"
          "(I)Ljava/lang/Object;"
          index)))))
(defjava-class "Landroid/app/job/JobInfo;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/app/job/JobInfo.java")
(defjava-field "Landroid/app/job/JobInfo;" "NETWORK_TYPE_NONE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/job/JobInfo;" "NETWORK_TYPE_ANY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/job/JobInfo;" "NETWORK_TYPE_UNMETERED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/job/JobInfo;" "NETWORK_TYPE_NOT_ROAMING" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/job/JobInfo;" "NETWORK_TYPE_CELLULAR" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/job/JobInfo;" "NETWORK_TYPE_METERED" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/job/JobInfo;" "BACKOFF_POLICY_LINEAR" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/job/JobInfo;" "BACKOFF_POLICY_EXPONENTIAL" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/job/JobInfo;" "PRIORITY_MIN" "I" :type :jint :access
  (:public :static :final)
  :value 100)
(defjava-field "Landroid/app/job/JobInfo;" "PRIORITY_LOW" "I" :type :jint :access
  (:public :static :final)
  :value 200)
(defjava-field "Landroid/app/job/JobInfo;" "PRIORITY_DEFAULT" "I" :type :jint :access
  (:public :static :final)
  :value 300)
(defjava-field "Landroid/app/job/JobInfo;" "PRIORITY_HIGH" "I" :type :jint :access
  (:public :static :final)
  :value 400)
(defjava-field "Landroid/app/job/JobInfo;" "PRIORITY_MAX" "I" :type :jint :access
  (:public :static :final)
  :value 500)
(defjava-field "Landroid/app/job/JobInfo;" "DEFAULT_INITIAL_BACKOFF_MILLIS" "J" :type :jlong :access
  (:public :static :final)
  :value 30000)
(defjava-field "Landroid/app/job/JobInfo;" "MAX_BACKOFF_DELAY_MILLIS" "J" :type :jlong :access
  (:public :static :final)
  :value 18000000)
(defjava-field "Landroid/app/job/JobInfo;" "id" "I" :type :jint :access (:final))
(defjava-field "Landroid/app/job/JobInfo;" "service" "Landroid/content/ComponentName;" :type :jobject :access
  (:final))
(defjava-field "Landroid/app/job/JobInfo;" "extras" "Landroid/os/PersistableBundle;" :type :jobject :access
  (:final))
(defjava-field "Landroid/app/job/JobInfo;" "minLatency" "J" :type :jlong :access (:final))
(defjava-field "Landroid/app/job/JobInfo;" "overrideDeadline" "J" :type :jlong :access (:final))
(defjava-field "Landroid/app/job/JobInfo;" "persisted" "Z" :type :jboolean :access (:final))
(defjava "Landroid/app/job/JobInfo;" "<init>" "(Landroid/app/job/JobInfo$Builder;)V" :ret :void :args
  ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/app/job/JobInfo;" "id" "I"
      (dex-iget b "Landroid/app/job/JobInfo$Builder;" "id" "I"))
    (dex-iput-object this "Landroid/app/job/JobInfo;" "service" "Landroid/content/ComponentName;"
      (dex-iget-object b "Landroid/app/job/JobInfo$Builder;" "service" "Landroid/content/ComponentName;"))
    (dex-iput-object this "Landroid/app/job/JobInfo;" "extras" "Landroid/os/PersistableBundle;"
      (dex-iget-object b "Landroid/app/job/JobInfo$Builder;" "extras" "Landroid/os/PersistableBundle;"))
    (dex-iput-wide this "Landroid/app/job/JobInfo;" "minLatency" "J"
      (dex-iget-wide b "Landroid/app/job/JobInfo$Builder;" "minLatency" "J"))
    (dex-iput-wide this "Landroid/app/job/JobInfo;" "overrideDeadline" "J"
      (dex-iget-wide b "Landroid/app/job/JobInfo$Builder;" "overrideDeadline" "J"))
    (dex-iput-boolean this "Landroid/app/job/JobInfo;" "persisted" "Z"
      (dex-iget-boolean b "Landroid/app/job/JobInfo$Builder;" "persisted" "Z"))))
(defjava "Landroid/app/job/JobInfo;" "getId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/job/JobInfo;" "id" "I"))))
(defjava "Landroid/app/job/JobInfo;" "getService" "()Landroid/content/ComponentName;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/job/JobInfo;" "service" "Landroid/content/ComponentName;"))))
(defjava "Landroid/app/job/JobInfo;" "getExtras" "()Landroid/os/PersistableBundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/job/JobInfo;" "extras" "Landroid/os/PersistableBundle;"))))
(defjava "Landroid/app/job/JobInfo;" "getMinLatencyMillis" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/app/job/JobInfo;" "minLatency" "J"))))
(defjava "Landroid/app/job/JobInfo;" "getMaxExecutionDelayMillis" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-wide this "Landroid/app/job/JobInfo;" "overrideDeadline" "J"))))
(defjava "Landroid/app/job/JobInfo;" "isPersisted" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/app/job/JobInfo;" "persisted" "Z"))))
(defjava "Landroid/app/job/JobInfo;" "isPeriodic" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/job/JobInfo;" "getMinPeriodMillis" "()J" :ret :jlong :args
  ()
  :access (:public :static :final)
  (block method (return-from method (dex-int-to-long 900000))))
(defjava "Landroid/app/job/JobInfo;" "getMinFlexMillis" "()J" :ret :jlong :args
  ()
  :access (:public :static :final)
  (block method (return-from method (dex-int-to-long 300000))))
(defjava "Landroid/app/job/JobInfo;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/job/JobInfo;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/job/JobInfo$TriggerContentUri;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/app/job/JobInfo.java"
  :outer "Landroid/app/job/JobInfo;")
(defjava-field "Landroid/app/job/JobInfo$TriggerContentUri;" "FLAG_NOTIFY_FOR_DESCENDANTS" "I" :type :jint
  :access (:public :static :final)
  :value 1)
(defjava "Landroid/app/job/JobInfo$TriggerContentUri;" "<init>" "(Landroid/net/Uri;I)V" :ret :void :args
  ((uri :jobject) (flags :jint))
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/app/job/JobInfo$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static :final)
  :source "android/app/job/JobInfo.java"
  :outer "Landroid/app/job/JobInfo;")
(defjava-field "Landroid/app/job/JobInfo$Builder;" "id" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/app/job/JobInfo$Builder;" "service" "Landroid/content/ComponentName;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/job/JobInfo$Builder;" "extras" "Landroid/os/PersistableBundle;" :type :jobject
  :access (:private))
(defjava-field "Landroid/app/job/JobInfo$Builder;" "minLatency" "J" :type :jlong :access (:private))
(defjava-field "Landroid/app/job/JobInfo$Builder;" "overrideDeadline" "J" :type :jlong :access (:private))
(defjava-field "Landroid/app/job/JobInfo$Builder;" "persisted" "Z" :type :jboolean :access (:private))
(defjava "Landroid/app/job/JobInfo$Builder;" "<init>" "(ILandroid/content/ComponentName;)V" :ret :void :args
  ((job-id :jint) (job-service :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/job/JobInfo$Builder;" "extras" "Landroid/os/PersistableBundle;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/PersistableBundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/PersistableBundle;" "<init>" "()V")
        %new-1))
    (dex-iput this "Landroid/app/job/JobInfo$Builder;" "id" "I" job-id)
    (dex-iput-object this "Landroid/app/job/JobInfo$Builder;" "service" "Landroid/content/ComponentName;"
      job-service)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setExtras"
  "(Landroid/os/PersistableBundle;)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/app/job/JobInfo$Builder;" "extras" "Landroid/os/PersistableBundle;" extras)
    (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setTransientExtras"
  "(Landroid/os/Bundle;)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((extras :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setRequiredNetworkType" "(I)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((network-type :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setRequiredNetwork"
  "(Landroid/net/NetworkRequest;)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((network-request :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setRequiresCharging" "(Z)Landroid/app/job/JobInfo$Builder;" :ret
  :jobject :args
  ((requires-charging :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setRequiresBatteryNotLow" "(Z)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((battery-not-low :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setRequiresDeviceIdle" "(Z)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((requires-device-idle :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setRequiresStorageNotLow" "(Z)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((storage-not-low :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "addTriggerContentUri"
  "(Landroid/app/job/JobInfo$TriggerContentUri;)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((uri :jobject))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setTriggerContentUpdateDelay"
  "(J)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((duration-ms :jlong))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setTriggerContentMaxDelay" "(J)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((duration-ms :jlong))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setPeriodic" "(J)Landroid/app/job/JobInfo$Builder;" :ret :jobject
  :args ((interval-millis :jlong))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setPeriodic" "(JJ)Landroid/app/job/JobInfo$Builder;" :ret
  :jobject :args
  ((interval-millis :jlong) (flex-millis :jlong))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setMinimumLatency" "(J)Landroid/app/job/JobInfo$Builder;" :ret
  :jobject :args
  ((min-latency-millis :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/app/job/JobInfo$Builder;" "minLatency" "J" min-latency-millis)
    (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setOverrideDeadline" "(J)Landroid/app/job/JobInfo$Builder;" :ret
  :jobject :args
  ((max-execution-delay-millis :jlong))
  :access (:public)
  (block method
    (dex-iput-wide this "Landroid/app/job/JobInfo$Builder;" "overrideDeadline" "J" max-execution-delay-millis)
    (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setBackoffCriteria" "(JI)Landroid/app/job/JobInfo$Builder;" :ret
  :jobject :args
  ((initial-backoff-millis :jlong) (backoff-policy :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setExpedited" "(Z)Landroid/app/job/JobInfo$Builder;" :ret
  :jobject :args
  ((expedited :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setImportantWhileForeground"
  "(Z)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((important-while-foreground :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setPrefetch" "(Z)Landroid/app/job/JobInfo$Builder;" :ret :jobject
  :args ((prefetch :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setPersisted" "(Z)Landroid/app/job/JobInfo$Builder;" :ret
  :jobject :args
  ((is-persisted :jboolean))
  :access (:public)
  (block method
    (dex-iput-boolean this "Landroid/app/job/JobInfo$Builder;" "persisted" "Z" is-persisted)
    (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setPriority" "(I)Landroid/app/job/JobInfo$Builder;" :ret :jobject
  :args ((priority :jint))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "setTraceTag"
  "(Ljava/lang/String;)Landroid/app/job/JobInfo$Builder;"
  :ret :jobject
  :args ((tag :jstring))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/job/JobInfo$Builder;" "build" "()Landroid/app/job/JobInfo;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/job/JobInfo;")))
        (dex-invoke-direct %new-1 "Landroid/app/job/JobInfo;" "<init>" "(Landroid/app/job/JobInfo$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/app/job/JobParameters;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public)
  :source "android/app/job/JobParameters.java")
(defjava-field "Landroid/app/job/JobParameters;" "STOP_REASON_UNDEFINED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/job/JobParameters;" "STOP_REASON_CANCELLED_BY_APP" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/job/JobParameters;" "info" "Landroid/app/job/JobInfo;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/job/JobParameters;" "<init>" "(Landroid/app/job/JobInfo;)V" :ret :void :args
  ((info :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/job/JobParameters;" "info" "Landroid/app/job/JobInfo;" info)))
(defjava "Landroid/app/job/JobParameters;" "getJobId" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget
        (dex-iget-object this "Landroid/app/job/JobParameters;" "info" "Landroid/app/job/JobInfo;")
        "Landroid/app/job/JobInfo;"
        "id"
        "I"))))
(defjava "Landroid/app/job/JobParameters;" "info" "()Landroid/app/job/JobInfo;" :ret :jobject :args
  ()
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/job/JobParameters;" "info" "Landroid/app/job/JobInfo;"))))
(defjava "Landroid/app/job/JobParameters;" "getExtras" "()Landroid/os/PersistableBundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object
        (dex-iget-object this "Landroid/app/job/JobParameters;" "info" "Landroid/app/job/JobInfo;")
        "Landroid/app/job/JobInfo;"
        "extras"
        "Landroid/os/PersistableBundle;"))))
(defjava "Landroid/app/job/JobParameters;" "getTransientExtras" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/app/job/JobParameters;" "getNetwork" "()Landroid/net/Network;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/job/JobParameters;" "getTriggeredContentUris" "()[Landroid/net/Uri;" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/job/JobParameters;" "getTriggeredContentAuthorities" "()[Ljava/lang/String;" :ret
  :jarray :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/job/JobParameters;" "getStopReason" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/app/job/JobParameters;" "STOP_REASON_UNDEFINED" "I"))))
(defjava "Landroid/app/job/JobParameters;" "isOverrideDeadlineExpired" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/job/JobParameters;" "dequeueWork" "()Landroid/app/job/JobWorkItem;" :ret :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/job/JobParameters;" "completeWork" "(Landroid/app/job/JobWorkItem;)V" :ret :void :args
  ((work :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/job/JobParameters;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/job/JobParameters;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/job/JobScheduler;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/app/job/JobScheduler.java")
(defjava-field "Landroid/app/job/JobScheduler;" "RESULT_FAILURE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/job/JobScheduler;" "RESULT_SUCCESS" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :static :final))
(defjava-field "Landroid/app/job/JobScheduler;" "namespaces" "Ljava/util/IdentityHashMap;" :type :jobject
  :access (:private :static :final))
(defjava "Landroid/app/job/JobScheduler;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/job/JobScheduler;" "forNamespace" "(Ljava/lang/String;)Landroid/app/job/JobScheduler;"
  :ret :jobject
  :args ((namespace :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz namespace)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "namespace cannot be null"))
          %new-1)))
    (when
      (dex-if-nez (dex-invoke-virtual namespace "Ljava/lang/String;" "isEmpty" "()Z"))
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "namespace cannot be empty"))
          %new-2)))
    (return-from method this)))
(defjava "Landroid/app/job/JobScheduler;" "getNamespace" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/job/JobScheduler;" "schedule" "(Landroid/app/job/JobInfo;)I" :ret :jint :args
  ((job :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/job/JobScheduler;" "cancel" "(I)V" :ret :void :args
  ((job-id :jint))
  :access (:public :abstract))
(defjava "Landroid/app/job/JobScheduler;" "cancelAll" "()V" :ret :void :args () :access (:public :abstract))
(defjava "Landroid/app/job/JobScheduler;" "getAllPendingJobs" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/app/job/JobScheduler;" "getPendingJob" "(I)Landroid/app/job/JobInfo;" :ret :jobject :args
  ((job-id :jint))
  :access (:public :abstract))
(defjava "Landroid/app/job/JobScheduler;" "enqueue" "(Landroid/app/job/JobInfo;Landroid/app/job/JobWorkItem;)I"
  :ret :jint
  :args ((job :jobject) (work :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/app/job/JobScheduler;" "schedule" "(Landroid/app/job/JobInfo;)I" job))))
(defjava "Landroid/app/job/JobScheduler;" "finished" "(Landroid/app/job/JobParameters;)V" :ret :void :args
  ((params :jobject))
  :access (:static)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-invoke-virtual
            (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "removeIf"
            "(Ljava/util/function/Predicate;)Z"
            (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
              (:invoke-static "Landroid/app/job/JobScheduler;" "lambda$finished$0"
                "(Landroid/app/job/JobParameters;Landroid/app/job/JobInfo;)Z")
              params))
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-virtual
              (dex-sget-object "Landroid/app/job/JobScheduler;" "namespaces" "Ljava/util/IdentityHashMap;")
              "Ljava/util/IdentityHashMap;"
              "remove"
              "(Ljava/lang/Object;)Ljava/lang/Object;"
              (dex-invoke-virtual params "Landroid/app/job/JobParameters;" "info" "()Landroid/app/job/JobInfo;"))))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/job/JobScheduler;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-sput-object "Landroid/app/job/JobScheduler;" "namespaces" "Ljava/util/IdentityHashMap;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/IdentityHashMap;")))
        (dex-invoke-direct %new-2 "Ljava/util/IdentityHashMap;" "<init>" "()V")
        %new-2))))
(defjava "Landroid/app/job/JobScheduler;" "lambda$finished$0"
  "(Landroid/app/job/JobParameters;Landroid/app/job/JobInfo;)Z"
  :ret :jboolean
  :args ((params :jobject) (j :jobject))
  :access (:private :static :synthetic)
  (block method
    (return-from method
      (b2i
        (dex-if-eq j
          (dex-invoke-virtual params "Landroid/app/job/JobParameters;" "info" "()Landroid/app/job/JobInfo;"))))))
(defjava-class "Landroid/app/job/JobScheduler$Local;" :super "Landroid/app/job/JobScheduler;" :access
  (:public :static :final)
  :source "android/app/job/JobScheduler.java"
  :outer "Landroid/app/job/JobScheduler;")
(defjava-field "Landroid/app/job/JobScheduler$Local;" "context" "Landroid/content/Context;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/job/JobScheduler$Local;" "namespace" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/app/job/JobScheduler$Local;" "handler" "Landroid/os/Handler;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/job/JobScheduler$Local;" "<init>" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/job/JobScheduler$Local;" "<init>"
      "(Landroid/content/Context;Ljava/lang/String;)V"
      context
      0)))
(defjava "Landroid/app/job/JobScheduler$Local;" "<init>" "(Landroid/content/Context;Ljava/lang/String;)V" :ret
  :void :args
  ((context :jobject) (namespace :jstring))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/job/JobScheduler;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/job/JobScheduler$Local;" "handler" "Landroid/os/Handler;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Handler;")))
        (dex-invoke-direct %new-1 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V"
          (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;"))
        %new-1))
    (dex-iput-object this "Landroid/app/job/JobScheduler$Local;" "context" "Landroid/content/Context;" context)
    (dex-iput-object this "Landroid/app/job/JobScheduler$Local;" "namespace" "Ljava/lang/String;" namespace)))
(defjava "Landroid/app/job/JobScheduler$Local;" "forNamespace"
  "(Ljava/lang/String;)Landroid/app/job/JobScheduler;"
  :ret :jobject
  :args ((namespace :jstring))
  :access (:public)
  (block method
    (dex-invoke-super this "Landroid/app/job/JobScheduler;" "forNamespace"
      "(Ljava/lang/String;)Landroid/app/job/JobScheduler;"
      namespace)
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/job/JobScheduler$Local;")))
        (dex-invoke-direct %new-1 "Landroid/app/job/JobScheduler$Local;" "<init>"
          "(Landroid/content/Context;Ljava/lang/String;)V"
          (dex-iget-object this "Landroid/app/job/JobScheduler$Local;" "context" "Landroid/content/Context;")
          namespace)
        %new-1))))
(defjava "Landroid/app/job/JobScheduler$Local;" "getNamespace" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/job/JobScheduler$Local;" "namespace" "Ljava/lang/String;"))))
(defjava "Landroid/app/job/JobScheduler$Local;" "mine" "(Landroid/app/job/JobInfo;)Z" :ret :jboolean :args
  ((j :jobject))
  :access (:private)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/util/Objects;" "equals" "(Ljava/lang/Object;Ljava/lang/Object;)Z"
        (dex-check-cast "Ljava/lang/String;"
          (dex-invoke-virtual
            (dex-sget-object "Landroid/app/job/JobScheduler;" "namespaces" "Ljava/util/IdentityHashMap;")
            "Ljava/util/IdentityHashMap;"
            "get"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            j))
        (dex-iget-object this "Landroid/app/job/JobScheduler$Local;" "namespace" "Ljava/lang/String;")))))
(defjava "Landroid/app/job/JobScheduler$Local;" "schedule" "(Landroid/app/job/JobInfo;)I" :ret :jint :args
  ((job :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/app/job/JobScheduler$Local;" "cancel" "(I)V"
      (dex-iget job "Landroid/app/job/JobInfo;" "id" "I"))
    (let
      ((%monitor-1 (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (progn
          (dex-invoke-virtual
            (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "add"
            "(Ljava/lang/Object;)Z"
            job)
          (dex-check-cast "Ljava/lang/String;"
            (dex-invoke-virtual
              (dex-sget-object "Landroid/app/job/JobScheduler;" "namespaces" "Ljava/util/IdentityHashMap;")
              "Ljava/util/IdentityHashMap;"
              "put"
              "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
              job
              (dex-iget-object this "Landroid/app/job/JobScheduler$Local;" "namespace" "Ljava/lang/String;"))))
        (dex-monitor-exit %monitor-1)))
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/job/JobScheduler$Local;" "handler" "Landroid/os/Handler;")
      "Landroid/os/Handler;"
      "postDelayed"
      "(Ljava/lang/Runnable;J)Z"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-direct "Landroid/app/job/JobScheduler$Local;" "lambda$schedule$0"
          "(Landroid/app/job/JobInfo;)V")
        this
        job)
      (dex-iget-wide job "Landroid/app/job/JobInfo;" "minLatency" "J"))
    (return-from method (dex-sget "Landroid/app/job/JobScheduler;" "RESULT_SUCCESS" "I"))))
(defjava "Landroid/app/job/JobScheduler$Local;" "run" "(Landroid/app/job/JobInfo;)V" :ret :void :args
  ((job :jobject))
  :access (:private)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (when
          (not
            (dex-if-nez
              (dex-invoke-virtual
                (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "contains"
                "(Ljava/lang/Object;)Z"
                job)))
          (return-from method))
        (dex-monitor-exit %monitor-1)))
    (let
      ((service (dex-check-cast "Landroid/app/job/JobService;" (dex-invoke-static "Lsnx/android/app/Services;" "get" "(Landroid/content/ComponentName;)Landroid/app/Service;" (dex-iget-object job "Landroid/app/job/JobInfo;" "service" "Landroid/content/ComponentName;")))))
      (when
        (or
          (dex-if-eqz service)
          (not
            (dex-if-nez
              (dex-invoke-virtual service "Landroid/app/job/JobService;" "onStartJob"
                "(Landroid/app/job/JobParameters;)Z"
                (let
                  ((%new-2 (dex-new-instance "Landroid/app/job/JobParameters;")))
                  (dex-invoke-direct %new-2 "Landroid/app/job/JobParameters;" "<init>"
                    "(Landroid/app/job/JobInfo;)V"
                    job)
                  %new-2)))))
        (dex-invoke-static "Landroid/app/job/JobScheduler;" "finished" "(Landroid/app/job/JobParameters;)V"
          (let
            ((%new-3 (dex-new-instance "Landroid/app/job/JobParameters;")))
            (dex-invoke-direct %new-3 "Landroid/app/job/JobParameters;" "<init>" "(Landroid/app/job/JobInfo;)V"
              job)
            %new-3))))))
(defjava "Landroid/app/job/JobScheduler$Local;" "cancel" "(I)V" :ret :void :args
  ((job-id :jint))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "removeIf"
          "(Ljava/util/function/Predicate;)Z"
          (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
            (:invoke-direct "Landroid/app/job/JobScheduler$Local;" "lambda$cancel$1"
              "(ILandroid/app/job/JobInfo;)Z")
            this
            job-id))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/job/JobScheduler$Local;" "cancelAll" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "removeIf"
          "(Ljava/util/function/Predicate;)Z"
          (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
            (:invoke-direct "Landroid/app/job/JobScheduler$Local;" "lambda$cancelAll$2"
              "(Landroid/app/job/JobInfo;)Z")
            this))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/job/JobScheduler$Local;" "getAllPendingJobs" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let
          ((out (let ((%new-2 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V") %new-2)))
          (let
            ((%iterator-5 (dex-invoke-virtual (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
              (j 0))
            (block break-3
              (loop
                (unless
                  (dex-if-nez (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
                  (return-from break-3))
                (setq j
                  (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                (block continue-4
                  (when
                    (dex-if-nez
                      (dex-invoke-direct this "Landroid/app/job/JobScheduler$Local;" "mine"
                        "(Landroid/app/job/JobInfo;)Z"
                        j))
                    (dex-invoke-virtual out "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" j))))))
          (return-from method out))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/app/job/JobScheduler$Local;" "getPendingJob" "(I)Landroid/app/job/JobInfo;" :ret :jobject
  :args ((job-id :jint))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let
          ((%iterator-4 (dex-invoke-virtual (dex-sget-object "Landroid/app/job/JobScheduler;" "pending" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
            (j 0))
          (block break-2
            (loop
              (unless
                (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
                (return-from break-2))
              (setq j (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
              (block continue-3
                (when
                  (and
                    (dex-if-eq (dex-iget j "Landroid/app/job/JobInfo;" "id" "I") job-id)
                    (dex-if-nez
                      (dex-invoke-direct this "Landroid/app/job/JobScheduler$Local;" "mine"
                        "(Landroid/app/job/JobInfo;)Z"
                        j)))
                  (return-from method j))))))
        (dex-monitor-exit %monitor-1)))
    (return-from method 0)))
(defjava "Landroid/app/job/JobScheduler$Local;" "lambda$schedule$0" "(Landroid/app/job/JobInfo;)V" :ret :void
  :args ((job :jobject))
  :access (:private :synthetic)
  (block method
    (dex-invoke-direct this "Landroid/app/job/JobScheduler$Local;" "run" "(Landroid/app/job/JobInfo;)V" job)))
(defjava "Landroid/app/job/JobScheduler$Local;" "lambda$cancel$1" "(ILandroid/app/job/JobInfo;)Z" :ret
  :jboolean :args
  ((job-id :jint) (j :jobject))
  :access (:private :synthetic)
  (block method
    (let
      ((gone (b2i (and (dex-if-eq (dex-iget j "Landroid/app/job/JobInfo;" "id" "I") job-id) (dex-if-nez (dex-invoke-direct this "Landroid/app/job/JobScheduler$Local;" "mine" "(Landroid/app/job/JobInfo;)Z" j))))))
      (when
        (dex-if-nez gone)
        (dex-check-cast "Ljava/lang/String;"
          (dex-invoke-virtual
            (dex-sget-object "Landroid/app/job/JobScheduler;" "namespaces" "Ljava/util/IdentityHashMap;")
            "Ljava/util/IdentityHashMap;"
            "remove"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            j)))
      (return-from method gone))))
(defjava "Landroid/app/job/JobScheduler$Local;" "lambda$cancelAll$2" "(Landroid/app/job/JobInfo;)Z" :ret
  :jboolean :args
  ((j :jobject))
  :access (:private :synthetic)
  (block method
    (let
      ((gone (dex-invoke-direct this "Landroid/app/job/JobScheduler$Local;" "mine" "(Landroid/app/job/JobInfo;)Z" j)))
      (when
        (dex-if-nez gone)
        (dex-check-cast "Ljava/lang/String;"
          (dex-invoke-virtual
            (dex-sget-object "Landroid/app/job/JobScheduler;" "namespaces" "Ljava/util/IdentityHashMap;")
            "Ljava/util/IdentityHashMap;"
            "remove"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            j)))
      (return-from method gone))))
(defjava-class "Landroid/app/job/JobService;" :super "Landroid/app/Service;" :access
  (:public :abstract)
  :source "android/app/job/JobService.java")
(defjava-field "Landroid/app/job/JobService;" "PERMISSION_BIND" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.permission.BIND_JOB_SERVICE"))
(defjava-field "Landroid/app/job/JobService;" "JOB_END_NOTIFICATION_POLICY_DETACH" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/job/JobService;" "JOB_END_NOTIFICATION_POLICY_REMOVE" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava "Landroid/app/job/JobService;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/app/Service;" "<init>" "()V")))
(defjava "Landroid/app/job/JobService;" "onBind" "(Landroid/content/Intent;)Landroid/os/IBinder;" :ret :jobject
  :args ((intent :jobject))
  :access (:public :final)
  (block method (return-from method 0)))
(defjava "Landroid/app/job/JobService;" "onStartJob" "(Landroid/app/job/JobParameters;)Z" :ret :jboolean :args
  ((params :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/job/JobService;" "onStopJob" "(Landroid/app/job/JobParameters;)Z" :ret :jboolean :args
  ((params :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/job/JobService;" "onNetworkChanged" "(Landroid/app/job/JobParameters;)V" :ret :void
  :args ((params :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/job/JobService;" "jobFinished" "(Landroid/app/job/JobParameters;Z)V" :ret :void :args
  ((params :jobject) (wants-reschedule :jboolean))
  :access (:public :final)
  (block method
    (dex-invoke-static "Landroid/app/job/JobScheduler;" "finished" "(Landroid/app/job/JobParameters;)V" params)))
(defjava-class "Landroid/app/job/JobServiceEngine;" :super "Ljava/lang/Object;" :access
  (:public :abstract)
  :source "android/app/job/JobServiceEngine.java")
(defjava-field "Landroid/app/job/JobServiceEngine;" "binder" "Landroid/os/IBinder;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/job/JobServiceEngine;" "<init>" "(Landroid/app/Service;)V" :ret :void :args
  ((service :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/job/JobServiceEngine;" "binder" "Landroid/os/IBinder;"
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Binder;")))
        (dex-invoke-direct %new-1 "Landroid/os/Binder;" "<init>" "()V")
        %new-1))
    (when
      (dex-if-eqz service)
      (dex-throw
        (let
          ((%new-2 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-2 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "service"))
          %new-2)))))
(defjava "Landroid/app/job/JobServiceEngine;" "getBinder" "()Landroid/os/IBinder;" :ret :jobject :args
  ()
  :access (:public :final)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/job/JobServiceEngine;" "binder" "Landroid/os/IBinder;"))))
(defjava "Landroid/app/job/JobServiceEngine;" "onStartJob" "(Landroid/app/job/JobParameters;)Z" :ret :jboolean
  :args ((params :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/job/JobServiceEngine;" "onStopJob" "(Landroid/app/job/JobParameters;)Z" :ret :jboolean
  :args ((params :jobject))
  :access (:public :abstract))
(defjava "Landroid/app/job/JobServiceEngine;" "onNetworkChanged" "(Landroid/app/job/JobParameters;)V" :ret
  :void :args
  ((params :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/app/job/JobServiceEngine;" "jobFinished" "(Landroid/app/job/JobParameters;Z)V" :ret :void
  :args ((params :jobject) (wants-reschedule :jboolean))
  :access (:public)
  (block method
    (when
      (dex-if-eqz params)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/NullPointerException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/NullPointerException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "params"))
          %new-1)))
    (dex-invoke-static "Landroid/app/job/JobScheduler;" "finished" "(Landroid/app/job/JobParameters;)V" params)))
(defjava-class "Landroid/app/job/JobWorkItem;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/app/job/JobWorkItem.java")
(defjava-field "Landroid/app/job/JobWorkItem;" "intent" "Landroid/content/Intent;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/job/JobWorkItem;" "<init>" "(Landroid/content/Intent;)V" :ret :void :args
  ((intent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/job/JobWorkItem;" "intent" "Landroid/content/Intent;" intent)))
(defjava "Landroid/app/job/JobWorkItem;" "getIntent" "()Landroid/content/Intent;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/job/JobWorkItem;" "intent" "Landroid/content/Intent;"))))
(defjava-class "Landroid/app/role/RoleManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/app/role/RoleManager.java")
(defjava-field "Landroid/app/role/RoleManager;" "ROLE_ASSISTANT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.role.ASSISTANT"))
(defjava-field "Landroid/app/role/RoleManager;" "ROLE_BROWSER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.role.BROWSER"))
(defjava-field "Landroid/app/role/RoleManager;" "ROLE_CALL_REDIRECTION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.app.role.CALL_REDIRECTION"))
(defjava-field "Landroid/app/role/RoleManager;" "ROLE_CALL_SCREENING" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.app.role.CALL_SCREENING"))
(defjava-field "Landroid/app/role/RoleManager;" "ROLE_DIALER" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.role.DIALER"))
(defjava-field "Landroid/app/role/RoleManager;" "ROLE_EMERGENCY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.role.EMERGENCY"))
(defjava-field "Landroid/app/role/RoleManager;" "ROLE_HOME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.role.HOME"))
(defjava-field "Landroid/app/role/RoleManager;" "ROLE_SMS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.role.SMS"))
(defjava-field "Landroid/app/role/RoleManager;" "ROLE_NOTES" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.role.NOTES"))
(defjava-field "Landroid/app/role/RoleManager;" "ROLE_WALLET" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.role.WALLET"))
(defjava-field "Landroid/app/role/RoleManager;" "ACTION_REQUEST_ROLE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.app.role.action.REQUEST_ROLE"))
(defjava-field "Landroid/app/role/RoleManager;" "EXTRA_ROLE_NAME" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.role.extra.ROLE_NAME"))
(defjava-field "Landroid/app/role/RoleManager;" "ROLES" "Ljava/util/Set;" :type :jobject :access
  (:private :static :final))
(defjava "Landroid/app/role/RoleManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/role/RoleManager;" "isRoleAvailable" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((role-name :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-sget-object "Landroid/app/role/RoleManager;" "ROLES" "Ljava/util/Set;")
        "Ljava/util/Set;"
        "contains"
        "(Ljava/lang/Object;)Z"
        role-name))))
(defjava "Landroid/app/role/RoleManager;" "isRoleHeld" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((role-name :jstring))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/role/RoleManager;" "createRequestRoleIntent"
  "(Ljava/lang/String;)Landroid/content/Intent;"
  :ret :jobject
  :args ((role-name :jstring))
  :access (:public)
  (block method
    (when
      (or
        (dex-if-eqz role-name)
        (dex-if-nez (dex-invoke-virtual role-name "Ljava/lang/String;" "isEmpty" "()Z")))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "roleName cannot be null or empty"))
          %new-1)))
    (return-from method
      (dex-invoke-virtual
        (dex-invoke-virtual
          (let
            ((%new-2 (dex-new-instance "Landroid/content/Intent;")))
            (dex-invoke-direct %new-2 "Landroid/content/Intent;" "<init>" "(Ljava/lang/String;)V"
              (dex-sget-object "Landroid/app/role/RoleManager;" "ACTION_REQUEST_ROLE" "Ljava/lang/String;"))
            %new-2)
          "Landroid/content/Intent;"
          "setPackage"
          "(Ljava/lang/String;)Landroid/content/Intent;"
          (dex-const-string "com.android.permissioncontroller"))
        "Landroid/content/Intent;"
        "putExtra"
        "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;"
        (dex-sget-object "Landroid/app/role/RoleManager;" "EXTRA_ROLE_NAME" "Ljava/lang/String;")
        role-name))))
(defjava "Landroid/app/role/RoleManager;" "getRoleHolders" "(Ljava/lang/String;)Ljava/util/List;" :ret :jobject
  :args ((role-name :jstring))
  :access (:public)
  (block method (return-from method (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;"))))
(defjava "Landroid/app/role/RoleManager;" "getRoleHoldersAsUser"
  "(Ljava/lang/String;Landroid/os/UserHandle;)Ljava/util/List;"
  :ret :jobject
  :args ((role-name :jstring) (user :jobject))
  :access (:public)
  (block method (return-from method (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;"))))
(defjava "Landroid/app/role/RoleManager;" "addRoleHolderAsUser"
  "(Ljava/lang/String;Ljava/lang/String;ILandroid/os/UserHandle;Ljava/util/concurrent/Executor;Ljava/util/function/Consumer;)V"
  :ret :void
  :args ((role-name :jstring)
          (package-name :jstring)
          (flags :jint)
          (user :jobject)
          (executor :jobject)
          (callback :jobject))
  :access (:public)
  (block method
    (dex-invoke-interface executor "Ljava/util/concurrent/Executor;" "execute" "(Ljava/lang/Runnable;)V"
      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
        (:invoke-static "Landroid/app/role/RoleManager;" "lambda$addRoleHolderAsUser$0"
          "(Ljava/util/function/Consumer;)V")
        callback))))
(defjava "Landroid/app/role/RoleManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/app/role/RoleManager;" "ROLES" "Ljava/util/Set;"
      (dex-invoke-static "Ljava/util/Set;" "of"
        "(Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;Ljava/lang/Object;)Ljava/util/Set;"
        (dex-sget-object "Landroid/app/role/RoleManager;" "ROLE_ASSISTANT" "Ljava/lang/String;")
        (dex-sget-object "Landroid/app/role/RoleManager;" "ROLE_BROWSER" "Ljava/lang/String;")
        (dex-sget-object "Landroid/app/role/RoleManager;" "ROLE_CALL_REDIRECTION" "Ljava/lang/String;")
        (dex-sget-object "Landroid/app/role/RoleManager;" "ROLE_CALL_SCREENING" "Ljava/lang/String;")
        (dex-sget-object "Landroid/app/role/RoleManager;" "ROLE_DIALER" "Ljava/lang/String;")
        (dex-sget-object "Landroid/app/role/RoleManager;" "ROLE_EMERGENCY" "Ljava/lang/String;")
        (dex-sget-object "Landroid/app/role/RoleManager;" "ROLE_HOME" "Ljava/lang/String;")
        (dex-sget-object "Landroid/app/role/RoleManager;" "ROLE_SMS" "Ljava/lang/String;")
        (dex-sget-object "Landroid/app/role/RoleManager;" "ROLE_NOTES" "Ljava/lang/String;")
        (dex-sget-object "Landroid/app/role/RoleManager;" "ROLE_WALLET" "Ljava/lang/String;")))))
(defjava "Landroid/app/role/RoleManager;" "lambda$addRoleHolderAsUser$0" "(Ljava/util/function/Consumer;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-interface callback "Ljava/util/function/Consumer;" "accept" "(Ljava/lang/Object;)V"
      (dex-invoke-static "Ljava/lang/Boolean;" "valueOf" "(Z)Ljava/lang/Boolean;" 0))))
(defjava-class "Landroid/app/slice/Slice;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/app/slice/Slice.java")
(defjava-field "Landroid/app/slice/Slice;" "HINT_TITLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "title"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_LIST" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "list"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_LIST_ITEM" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "list_item"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_LARGE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "large"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_ACTIONS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "actions"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_SELECTED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "selected"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_NO_TINT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "no_tint"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_SHORTCUT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "shortcut"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_TOGGLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "toggle"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_HORIZONTAL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "horizontal"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_PARTIAL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "partial"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_SEE_MORE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "see_more"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_KEYWORDS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "keywords"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_ERROR" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "error"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_TTL" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "ttl"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_LAST_UPDATED" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "last_updated"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_PERMISSION_REQUEST" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "permission_request"))
(defjava-field "Landroid/app/slice/Slice;" "HINT_SUMMARY" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "summary"))
(defjava-field "Landroid/app/slice/Slice;" "SUBTYPE_COLOR" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "color"))
(defjava-field "Landroid/app/slice/Slice;" "SUBTYPE_CONTENT_DESCRIPTION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "content_description"))
(defjava-field "Landroid/app/slice/Slice;" "SUBTYPE_MAX" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "max"))
(defjava-field "Landroid/app/slice/Slice;" "SUBTYPE_MESSAGE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "message"))
(defjava-field "Landroid/app/slice/Slice;" "SUBTYPE_SOURCE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "source"))
(defjava-field "Landroid/app/slice/Slice;" "SUBTYPE_TOGGLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "toggle"))
(defjava-field "Landroid/app/slice/Slice;" "SUBTYPE_VALUE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "value"))
(defjava-field "Landroid/app/slice/Slice;" "SUBTYPE_LAYOUT_DIRECTION" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "layout_direction"))
(defjava-field "Landroid/app/slice/Slice;" "SUBTYPE_MILLIS" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "millis"))
(defjava-field "Landroid/app/slice/Slice;" "SUBTYPE_RANGE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "range"))
(defjava-field "Landroid/app/slice/Slice;" "EXTRA_TOGGLE_STATE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.slice.extra.TOGGLE_STATE"))
(defjava-field "Landroid/app/slice/Slice;" "EXTRA_RANGE_VALUE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.app.slice.extra.RANGE_VALUE"))
(defjava-field "Landroid/app/slice/Slice;" "uri" "Landroid/net/Uri;" :type :jobject :access (:private :final))
(defjava-field "Landroid/app/slice/Slice;" "spec" "Landroid/app/slice/SliceSpec;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/slice/Slice;" "hints" "Ljava/util/List;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/slice/Slice;" "items" "Ljava/util/List;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/slice/Slice;" "<init>" "(Landroid/app/slice/Slice$Builder;)V" :ret :void :args
  ((b :jobject))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/slice/Slice;" "uri" "Landroid/net/Uri;"
      (dex-iget-object b "Landroid/app/slice/Slice$Builder;" "uri" "Landroid/net/Uri;"))
    (dex-iput-object this "Landroid/app/slice/Slice;" "spec" "Landroid/app/slice/SliceSpec;"
      (dex-iget-object b "Landroid/app/slice/Slice$Builder;" "spec" "Landroid/app/slice/SliceSpec;"))
    (dex-iput-object this "Landroid/app/slice/Slice;" "hints" "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
        (dex-iget-object b "Landroid/app/slice/Slice$Builder;" "hints" "Ljava/util/ArrayList;")))
    (dex-iput-object this "Landroid/app/slice/Slice;" "items" "Ljava/util/List;"
      (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;"
        (dex-iget-object b "Landroid/app/slice/Slice$Builder;" "items" "Ljava/util/ArrayList;")))))
(defjava "Landroid/app/slice/Slice;" "getUri" "()Landroid/net/Uri;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/slice/Slice;" "uri" "Landroid/net/Uri;"))))
(defjava "Landroid/app/slice/Slice;" "getSpec" "()Landroid/app/slice/SliceSpec;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/slice/Slice;" "spec" "Landroid/app/slice/SliceSpec;"))))
(defjava "Landroid/app/slice/Slice;" "getHints" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/slice/Slice;" "hints" "Ljava/util/List;"))))
(defjava "Landroid/app/slice/Slice;" "getItems" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/slice/Slice;" "items" "Ljava/util/List;"))))
(defjava "Landroid/app/slice/Slice;" "isCallerNeeded" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/slice/Slice;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/slice/Slice;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/slice/Slice$Builder;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/app/slice/Slice.java"
  :outer "Landroid/app/slice/Slice;")
(defjava-field "Landroid/app/slice/Slice$Builder;" "uri" "Landroid/net/Uri;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/slice/Slice$Builder;" "spec" "Landroid/app/slice/SliceSpec;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/app/slice/Slice$Builder;" "hints" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/slice/Slice$Builder;" "items" "Ljava/util/ArrayList;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/slice/Slice$Builder;" "<init>" "(Landroid/net/Uri;Landroid/app/slice/SliceSpec;)V" :ret
  :void :args
  ((uri :jobject) (spec :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/slice/Slice$Builder;" "hints" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-iput-object this "Landroid/app/slice/Slice$Builder;" "items" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-iput-object this "Landroid/app/slice/Slice$Builder;" "uri" "Landroid/net/Uri;" uri)
    (dex-iput-object this "Landroid/app/slice/Slice$Builder;" "spec" "Landroid/app/slice/SliceSpec;" spec)))
(defjava "Landroid/app/slice/Slice$Builder;" "<init>" "(Landroid/app/slice/Slice$Builder;)V" :ret :void :args
  ((parent :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Landroid/app/slice/Slice$Builder;" "<init>"
      "(Landroid/net/Uri;Landroid/app/slice/SliceSpec;)V"
      (dex-invoke-virtual
        (dex-invoke-virtual
          (dex-invoke-virtual
            (dex-invoke-virtual
              (dex-iget-object parent "Landroid/app/slice/Slice$Builder;" "uri" "Landroid/net/Uri;")
              "Landroid/net/Uri;"
              "buildUpon"
              "()Landroid/net/Uri$Builder;")
            "Landroid/net/Uri$Builder;"
            "appendPath"
            "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
            (dex-const-string "_gen"))
          "Landroid/net/Uri$Builder;"
          "appendPath"
          "(Ljava/lang/String;)Landroid/net/Uri$Builder;"
          (dex-invoke-static "Ljava/lang/String;" "valueOf" "(I)Ljava/lang/String;"
            (dex-invoke-virtual
              (dex-iget-object parent "Landroid/app/slice/Slice$Builder;" "items" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "size"
              "()I")))
        "Landroid/net/Uri$Builder;"
        "build"
        "()Landroid/net/Uri;")
      (dex-iget-object parent "Landroid/app/slice/Slice$Builder;" "spec" "Landroid/app/slice/SliceSpec;"))))
(defjava "Landroid/app/slice/Slice$Builder;" "setCallerNeeded" "(Z)Landroid/app/slice/Slice$Builder;" :ret
  :jobject :args
  ((caller-needed :jboolean))
  :access (:public)
  (block method (return-from method this)))
(defjava "Landroid/app/slice/Slice$Builder;" "addHints" "(Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
  :ret :jobject
  :args ((hints :jobject))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/slice/Slice$Builder;" "hints" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "addAll"
      "(Ljava/util/Collection;)Z"
      hints)
    (return-from method this)))
(defjava "Landroid/app/slice/Slice$Builder;" "add"
  "(Ljava/lang/Object;Landroid/app/slice/Slice;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
  :ret :jobject
  :args ((value :jobject) (slice :jobject) (format :jstring) (sub-type :jstring) (hints :jobject))
  :access (:private)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/app/slice/Slice$Builder;" "items" "Ljava/util/ArrayList;")
      "Ljava/util/ArrayList;"
      "add"
      "(Ljava/lang/Object;)Z"
      (let
        ((%new-1 (dex-new-instance "Landroid/app/slice/SliceItem;")))
        (dex-invoke-direct %new-1 "Landroid/app/slice/SliceItem;" "<init>"
          "(Ljava/lang/Object;Landroid/app/slice/Slice;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;)V"
          value
          slice
          format
          sub-type
          hints)
        %new-1))
    (return-from method this)))
(defjava "Landroid/app/slice/Slice$Builder;" "addSubSlice"
  "(Landroid/app/slice/Slice;Ljava/lang/String;)Landroid/app/slice/Slice$Builder;"
  :ret :jobject
  :args ((slice :jobject) (sub-type :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/slice/Slice$Builder;" "add"
        "(Ljava/lang/Object;Landroid/app/slice/Slice;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
        0
        slice
        (dex-sget-object "Landroid/app/slice/SliceItem;" "FORMAT_SLICE" "Ljava/lang/String;")
        sub-type
        (dex-invoke-virtual slice "Landroid/app/slice/Slice;" "getHints" "()Ljava/util/List;")))))
(defjava "Landroid/app/slice/Slice$Builder;" "addAction"
  "(Landroid/app/PendingIntent;Landroid/app/slice/Slice;Ljava/lang/String;)Landroid/app/slice/Slice$Builder;"
  :ret :jobject
  :args ((action :jobject) (s :jobject) (sub-type :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/slice/Slice$Builder;" "add"
        "(Ljava/lang/Object;Landroid/app/slice/Slice;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
        action
        s
        (dex-sget-object "Landroid/app/slice/SliceItem;" "FORMAT_ACTION" "Ljava/lang/String;")
        sub-type
        (if
          (dex-if-nez s)
          (dex-invoke-virtual s "Landroid/app/slice/Slice;" "getHints" "()Ljava/util/List;")
          0)))))
(defjava "Landroid/app/slice/Slice$Builder;" "addText"
  "(Ljava/lang/CharSequence;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
  :ret :jobject
  :args ((text :jobject) (sub-type :jstring) (hints :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/slice/Slice$Builder;" "add"
        "(Ljava/lang/Object;Landroid/app/slice/Slice;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
        text
        0
        (dex-sget-object "Landroid/app/slice/SliceItem;" "FORMAT_TEXT" "Ljava/lang/String;")
        sub-type
        hints))))
(defjava "Landroid/app/slice/Slice$Builder;" "addIcon"
  "(Landroid/graphics/drawable/Icon;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
  :ret :jobject
  :args ((icon :jobject) (sub-type :jstring) (hints :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/slice/Slice$Builder;" "add"
        "(Ljava/lang/Object;Landroid/app/slice/Slice;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
        icon
        0
        (dex-sget-object "Landroid/app/slice/SliceItem;" "FORMAT_IMAGE" "Ljava/lang/String;")
        sub-type
        hints))))
(defjava "Landroid/app/slice/Slice$Builder;" "addRemoteInput"
  "(Landroid/app/RemoteInput;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
  :ret :jobject
  :args ((remote-input :jobject) (sub-type :jstring) (hints :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/slice/Slice$Builder;" "add"
        "(Ljava/lang/Object;Landroid/app/slice/Slice;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
        remote-input
        0
        (dex-sget-object "Landroid/app/slice/SliceItem;" "FORMAT_REMOTE_INPUT" "Ljava/lang/String;")
        sub-type
        hints))))
(defjava "Landroid/app/slice/Slice$Builder;" "addInt"
  "(ILjava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
  :ret :jobject
  :args ((value :jint) (sub-type :jstring) (hints :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/slice/Slice$Builder;" "add"
        "(Ljava/lang/Object;Landroid/app/slice/Slice;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
        (dex-invoke-static "Ljava/lang/Integer;" "valueOf" "(I)Ljava/lang/Integer;" value)
        0
        (dex-sget-object "Landroid/app/slice/SliceItem;" "FORMAT_INT" "Ljava/lang/String;")
        sub-type
        hints))))
(defjava "Landroid/app/slice/Slice$Builder;" "addLong"
  "(JLjava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
  :ret :jobject
  :args ((value :jlong) (sub-type :jstring) (hints :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/slice/Slice$Builder;" "add"
        "(Ljava/lang/Object;Landroid/app/slice/Slice;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
        (dex-invoke-static "Ljava/lang/Long;" "valueOf" "(J)Ljava/lang/Long;" value)
        0
        (dex-sget-object "Landroid/app/slice/SliceItem;" "FORMAT_LONG" "Ljava/lang/String;")
        sub-type
        hints))))
(defjava "Landroid/app/slice/Slice$Builder;" "addBundle"
  "(Landroid/os/Bundle;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
  :ret :jobject
  :args ((bundle :jobject) (sub-type :jstring) (hints :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-direct this "Landroid/app/slice/Slice$Builder;" "add"
        "(Ljava/lang/Object;Landroid/app/slice/Slice;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;)Landroid/app/slice/Slice$Builder;"
        bundle
        0
        (dex-sget-object "Landroid/app/slice/SliceItem;" "FORMAT_BUNDLE" "Ljava/lang/String;")
        sub-type
        hints))))
(defjava "Landroid/app/slice/Slice$Builder;" "build" "()Landroid/app/slice/Slice;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/app/slice/Slice;")))
        (dex-invoke-direct %new-1 "Landroid/app/slice/Slice;" "<init>" "(Landroid/app/slice/Slice$Builder;)V"
          this)
        %new-1))))
(defjava-class "Landroid/app/slice/SliceItem;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/app/slice/SliceItem.java")
(defjava-field "Landroid/app/slice/SliceItem;" "FORMAT_SLICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "slice"))
(defjava-field "Landroid/app/slice/SliceItem;" "FORMAT_TEXT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "text"))
(defjava-field "Landroid/app/slice/SliceItem;" "FORMAT_IMAGE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "image"))
(defjava-field "Landroid/app/slice/SliceItem;" "FORMAT_ACTION" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "action"))
(defjava-field "Landroid/app/slice/SliceItem;" "FORMAT_INT" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "int"))
(defjava-field "Landroid/app/slice/SliceItem;" "FORMAT_LONG" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "long"))
(defjava-field "Landroid/app/slice/SliceItem;" "FORMAT_REMOTE_INPUT" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "input"))
(defjava-field "Landroid/app/slice/SliceItem;" "FORMAT_BUNDLE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "bundle"))
(defjava-field "Landroid/app/slice/SliceItem;" "value" "Ljava/lang/Object;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/slice/SliceItem;" "slice" "Landroid/app/slice/Slice;" :type :jobject :access
  (:private :final))
(defjava-field "Landroid/app/slice/SliceItem;" "format" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/app/slice/SliceItem;" "subType" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/app/slice/SliceItem;" "hints" "Ljava/util/List;" :type :jobject :access
  (:private :final))
(defjava "Landroid/app/slice/SliceItem;" "<init>"
  "(Ljava/lang/Object;Landroid/app/slice/Slice;Ljava/lang/String;Ljava/lang/String;Ljava/util/List;)V"
  :ret :void
  :args ((value :jobject) (slice :jobject) (format :jstring) (sub-type :jstring) (hints :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/slice/SliceItem;" "value" "Ljava/lang/Object;" value)
    (dex-iput-object this "Landroid/app/slice/SliceItem;" "slice" "Landroid/app/slice/Slice;" slice)
    (dex-iput-object this "Landroid/app/slice/SliceItem;" "format" "Ljava/lang/String;" format)
    (dex-iput-object this "Landroid/app/slice/SliceItem;" "subType" "Ljava/lang/String;" sub-type)
    (dex-iput-object this "Landroid/app/slice/SliceItem;" "hints" "Ljava/util/List;"
      (if
        (dex-if-nez hints)
        (dex-invoke-static "Ljava/util/List;" "copyOf" "(Ljava/util/Collection;)Ljava/util/List;" hints)
        (dex-invoke-static "Ljava/util/List;" "of" "()Ljava/util/List;")))))
(defjava "Landroid/app/slice/SliceItem;" "getFormat" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/slice/SliceItem;" "format" "Ljava/lang/String;"))))
(defjava "Landroid/app/slice/SliceItem;" "getSubType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/slice/SliceItem;" "subType" "Ljava/lang/String;"))))
(defjava "Landroid/app/slice/SliceItem;" "getHints" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/slice/SliceItem;" "hints" "Ljava/util/List;"))))
(defjava "Landroid/app/slice/SliceItem;" "hasHint" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((hint :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-interface
        (dex-iget-object this "Landroid/app/slice/SliceItem;" "hints" "Ljava/util/List;")
        "Ljava/util/List;"
        "contains"
        "(Ljava/lang/Object;)Z"
        hint))))
(defjava "Landroid/app/slice/SliceItem;" "getText" "()Ljava/lang/CharSequence;" :ret :jobject :args
  ()
  :access (:public)
  (let
    ((c 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/app/slice/SliceItem;" "value" "Ljava/lang/Object;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/CharSequence;"))
              (progn (setq c (dex-check-cast "Ljava/lang/CharSequence;" %object-1)) t)))
          c
          0)))))
(defjava "Landroid/app/slice/SliceItem;" "getIcon" "()Landroid/graphics/drawable/Icon;" :ret :jobject :args
  ()
  :access (:public)
  (let
    ((i 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/app/slice/SliceItem;" "value" "Ljava/lang/Object;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/graphics/drawable/Icon;"))
              (progn (setq i (dex-check-cast "Landroid/graphics/drawable/Icon;" %object-1)) t)))
          i
          0)))))
(defjava "Landroid/app/slice/SliceItem;" "getAction" "()Landroid/app/PendingIntent;" :ret :jobject :args
  ()
  :access (:public)
  (let
    ((p 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/app/slice/SliceItem;" "value" "Ljava/lang/Object;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/app/PendingIntent;"))
              (progn (setq p (dex-check-cast "Landroid/app/PendingIntent;" %object-1)) t)))
          p
          0)))))
(defjava "Landroid/app/slice/SliceItem;" "getBundle" "()Landroid/os/Bundle;" :ret :jobject :args
  ()
  :access (:public)
  (let
    ((b 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/app/slice/SliceItem;" "value" "Ljava/lang/Object;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/os/Bundle;"))
              (progn (setq b (dex-check-cast "Landroid/os/Bundle;" %object-1)) t)))
          b
          0)))))
(defjava "Landroid/app/slice/SliceItem;" "getRemoteInput" "()Landroid/app/RemoteInput;" :ret :jobject :args
  ()
  :access (:public)
  (let
    ((r 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/app/slice/SliceItem;" "value" "Ljava/lang/Object;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Landroid/app/RemoteInput;"))
              (progn (setq r (dex-check-cast "Landroid/app/RemoteInput;" %object-1)) t)))
          r
          0)))))
(defjava "Landroid/app/slice/SliceItem;" "getInt" "()I" :ret :jint :args
  ()
  :access (:public)
  (let
    ((i 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/app/slice/SliceItem;" "value" "Ljava/lang/Object;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Integer;"))
              (progn (setq i (dex-check-cast "Ljava/lang/Integer;" %object-1)) t)))
          (dex-invoke-virtual i "Ljava/lang/Integer;" "intValue" "()I")
          0)))))
(defjava "Landroid/app/slice/SliceItem;" "getLong" "()J" :ret :jlong :args
  ()
  :access (:public)
  (let
    ((l 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/app/slice/SliceItem;" "value" "Ljava/lang/Object;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/lang/Long;"))
              (progn (setq l (dex-check-cast "Ljava/lang/Long;" %object-1)) t)))
          (dex-invoke-virtual l "Ljava/lang/Long;" "longValue" "()J")
          (dex-int-to-long 0))))))
(defjava "Landroid/app/slice/SliceItem;" "getSlice" "()Landroid/app/slice/Slice;" :ret :jobject :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/app/slice/SliceItem;" "slice" "Landroid/app/slice/Slice;"))))
(defjava "Landroid/app/slice/SliceItem;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/slice/SliceItem;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/slice/SliceSpec;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/app/slice/SliceSpec.java")
(defjava-field "Landroid/app/slice/SliceSpec;" "type" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/app/slice/SliceSpec;" "revision" "I" :type :jint :access (:private :final))
(defjava "Landroid/app/slice/SliceSpec;" "<init>" "(Ljava/lang/String;I)V" :ret :void :args
  ((type :jstring) (revision :jint))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/app/slice/SliceSpec;" "type" "Ljava/lang/String;" type)
    (dex-iput this "Landroid/app/slice/SliceSpec;" "revision" "I" revision)))
(defjava "Landroid/app/slice/SliceSpec;" "getType" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/app/slice/SliceSpec;" "type" "Ljava/lang/String;"))))
(defjava "Landroid/app/slice/SliceSpec;" "getRevision" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/app/slice/SliceSpec;" "revision" "I"))))
(defjava "Landroid/app/slice/SliceSpec;" "canRender" "(Landroid/app/slice/SliceSpec;)Z" :ret :jboolean :args
  ((candidate :jobject))
  :access (:public)
  (block method
    (return-from method
      (b2i
        (and
          (dex-if-nez
            (dex-invoke-virtual
              (dex-iget-object this "Landroid/app/slice/SliceSpec;" "type" "Ljava/lang/String;")
              "Ljava/lang/String;"
              "equals"
              "(Ljava/lang/Object;)Z"
              (dex-iget-object candidate "Landroid/app/slice/SliceSpec;" "type" "Ljava/lang/String;")))
          (dex-if-ge
            (dex-iget this "Landroid/app/slice/SliceSpec;" "revision" "I")
            (dex-iget candidate "Landroid/app/slice/SliceSpec;" "revision" "I")))))))
(defjava "Landroid/app/slice/SliceSpec;" "equals" "(Ljava/lang/Object;)Z" :ret :jboolean :args
  ((o :jobject))
  :access (:public)
  (let
    ((s 0))
    (block method
      (return-from method
        (b2i
          (and
            (and
              (let
                ((%object-1 o))
                (and
                  (dex-if-nez (dex-instance-of %object-1 "Landroid/app/slice/SliceSpec;"))
                  (progn (setq s (dex-check-cast "Landroid/app/slice/SliceSpec;" %object-1)) t)))
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-iget-object this "Landroid/app/slice/SliceSpec;" "type" "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  (dex-iget-object s "Landroid/app/slice/SliceSpec;" "type" "Ljava/lang/String;"))))
            (dex-if-eq
              (dex-iget this "Landroid/app/slice/SliceSpec;" "revision" "I")
              (dex-iget s "Landroid/app/slice/SliceSpec;" "revision" "I"))))))))
(defjava "Landroid/app/slice/SliceSpec;" "hashCode" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-add-int
        (dex-mul-int
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/app/slice/SliceSpec;" "type" "Ljava/lang/String;")
            "Ljava/lang/String;"
            "hashCode"
            "()I")
          31)
        (dex-iget this "Landroid/app/slice/SliceSpec;" "revision" "I")))))
(defjava "Landroid/app/slice/SliceSpec;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "SliceSpec{"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/app/slice/SliceSpec;" "type" "Ljava/lang/String;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string ","))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          (dex-iget this "Landroid/app/slice/SliceSpec;" "revision" "I"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/app/slice/SliceSpec;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/app/slice/SliceSpec;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((out :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual out "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava-class "Landroid/app/usage/UsageStatsManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/app/usage/UsageStatsManager.java")
(defjava-field "Landroid/app/usage/UsageStatsManager;" "INTERVAL_DAILY" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/app/usage/UsageStatsManager;" "INTERVAL_WEEKLY" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/app/usage/UsageStatsManager;" "INTERVAL_MONTHLY" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/app/usage/UsageStatsManager;" "INTERVAL_YEARLY" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/app/usage/UsageStatsManager;" "INTERVAL_BEST" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/app/usage/UsageStatsManager;" "STANDBY_BUCKET_ACTIVE" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/app/usage/UsageStatsManager;" "STANDBY_BUCKET_WORKING_SET" "I" :type :jint :access
  (:public :static :final)
  :value 20)
(defjava-field "Landroid/app/usage/UsageStatsManager;" "STANDBY_BUCKET_FREQUENT" "I" :type :jint :access
  (:public :static :final)
  :value 30)
(defjava-field "Landroid/app/usage/UsageStatsManager;" "STANDBY_BUCKET_RARE" "I" :type :jint :access
  (:public :static :final)
  :value 40)
(defjava-field "Landroid/app/usage/UsageStatsManager;" "STANDBY_BUCKET_RESTRICTED" "I" :type :jint :access
  (:public :static :final)
  :value 45)
(defjava "Landroid/app/usage/UsageStatsManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/app/usage/UsageStatsManager;" "getAppStandbyBucket" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-sget "Landroid/app/usage/UsageStatsManager;" "STANDBY_BUCKET_ACTIVE" "I"))))
(defjava "Landroid/app/usage/UsageStatsManager;" "isAppInactive" "(Ljava/lang/String;)Z" :ret :jboolean :args
  ((package-name :jstring))
  :access (:public)
  (block method (return-from method 0)))
