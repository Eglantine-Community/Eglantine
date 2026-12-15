;;;; android-appwidget.lisp - Java classes of android-appwidget, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/appwidget/AppWidgetManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/appwidget/AppWidgetManager.java")
(defjava-field "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_UPDATE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.appwidget.action.APPWIDGET_UPDATE"))
(defjava-field "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_DELETED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.appwidget.action.APPWIDGET_DELETED"))
(defjava-field "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_DISABLED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.appwidget.action.APPWIDGET_DISABLED"))
(defjava-field "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_ENABLED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.appwidget.action.APPWIDGET_ENABLED"))
(defjava-field "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_OPTIONS_CHANGED" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.appwidget.action.APPWIDGET_UPDATE_OPTIONS"))
(defjava-field "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_RESTORED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.appwidget.action.APPWIDGET_RESTORED"))
(defjava-field "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_OPTIONS" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "appWidgetOptions"))
(defjava-field "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_OLD_IDS" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "appWidgetOldIds"))
(defjava-field "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_PROVIDER" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "appWidgetProvider"))
(defjava-field "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_ID" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "appWidgetId"))
(defjava-field "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_IDS" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "appWidgetIds"))
(defjava-field "Landroid/appwidget/AppWidgetManager;" "INVALID_APPWIDGET_ID" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/appwidget/AppWidgetManager;" "INSTANCE" "Landroid/appwidget/AppWidgetManager;" :type
  :jobject :access
  (:private :static :final))
(defjava "Landroid/appwidget/AppWidgetManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/appwidget/AppWidgetManager;" "getInstance"
  "(Landroid/content/Context;)Landroid/appwidget/AppWidgetManager;"
  :ret :jobject
  :args ((context :jobject))
  :access (:public :static)
  (block method
    (return-from method
      (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "INSTANCE" "Landroid/appwidget/AppWidgetManager;"))))
(defjava "Landroid/appwidget/AppWidgetManager;" "getAppWidgetIds" "(Landroid/content/ComponentName;)[I" :ret
  :jarray :args
  ((provider :jobject))
  :access (:public)
  (block method (return-from method (dex-new-array "[I" 0))))
(defjava "Landroid/appwidget/AppWidgetManager;" "getAppWidgetOptions" "(I)Landroid/os/Bundle;" :ret :jobject
  :args ((app-widget-id :jint))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/os/Bundle;")))
        (dex-invoke-direct %new-1 "Landroid/os/Bundle;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/appwidget/AppWidgetManager;" "updateAppWidgetOptions" "(ILandroid/os/Bundle;)V" :ret :void
  :args ((app-widget-id :jint) (options :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/appwidget/AppWidgetManager;" "isRequestPinAppWidgetSupported" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/appwidget/AppWidgetManager;" "requestPinAppWidget"
  "(Landroid/content/ComponentName;Landroid/os/Bundle;Landroid/app/PendingIntent;)Z"
  :ret :jboolean
  :args ((provider :jobject) (extras :jobject) (success-callback :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/appwidget/AppWidgetManager;" "notifyAppWidgetViewDataChanged" "(II)V" :ret :void :args
  ((app-widget-id :jint) (view-id :jint))
  :access (:public)
  (block method))
(defjava "Landroid/appwidget/AppWidgetManager;" "notifyAppWidgetViewDataChanged" "([II)V" :ret :void :args
  ((app-widget-ids :jarray) (view-id :jint))
  :access (:public)
  (block method))
(defjava "Landroid/appwidget/AppWidgetManager;" "updateAppWidget" "([ILandroid/widget/RemoteViews;)V" :ret
  :void :args
  ((app-widget-ids :jarray) (views :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/appwidget/AppWidgetManager;" "updateAppWidget" "(ILandroid/widget/RemoteViews;)V" :ret :void
  :args ((app-widget-id :jint) (views :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/appwidget/AppWidgetManager;" "updateAppWidget"
  "(Landroid/content/ComponentName;Landroid/widget/RemoteViews;)V"
  :ret :void
  :args ((provider :jobject) (views :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/appwidget/AppWidgetManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/appwidget/AppWidgetManager;" "INSTANCE" "Landroid/appwidget/AppWidgetManager;"
      (let
        ((%new-1 (dex-new-instance "Landroid/appwidget/AppWidgetManager;")))
        (dex-invoke-direct %new-1 "Landroid/appwidget/AppWidgetManager;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/appwidget/AppWidgetProvider;" :super "Landroid/content/BroadcastReceiver;" :access
  (:public)
  :source "android/appwidget/AppWidgetProvider.java")
(defjava "Landroid/appwidget/AppWidgetProvider;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Landroid/content/BroadcastReceiver;" "<init>" "()V")))
(defjava "Landroid/appwidget/AppWidgetProvider;" "onReceive"
  "(Landroid/content/Context;Landroid/content/Intent;)V"
  :ret :void
  :args ((context :jobject) (intent :jobject))
  :access (:public)
  (block method
    (let
      ((action (dex-invoke-virtual intent "Landroid/content/Intent;" "getAction" "()Ljava/lang/String;")))
      (let
        ((extras (dex-invoke-virtual intent "Landroid/content/Intent;" "getExtras" "()Landroid/os/Bundle;")))
        (let
          ((manager (dex-invoke-static "Landroid/appwidget/AppWidgetManager;" "getInstance" "(Landroid/content/Context;)Landroid/appwidget/AppWidgetManager;" context)))
          (if
            (dex-if-nez
              (dex-invoke-virtual
                (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_UPDATE"
                  "Ljava/lang/String;")
                "Ljava/lang/String;"
                "equals"
                "(Ljava/lang/Object;)Z"
                action))
            (let
              ((ids (if (dex-if-nez extras) (dex-invoke-virtual extras "Landroid/os/Bundle;" "getIntArray" "(Ljava/lang/String;)[I" (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_IDS" "Ljava/lang/String;")) 0)))
              (when
                (and (dex-if-nez ids) (dex-if-gtz (dex-array-length ids)))
                (dex-invoke-virtual this "Landroid/appwidget/AppWidgetProvider;" "onUpdate"
                  "(Landroid/content/Context;Landroid/appwidget/AppWidgetManager;[I)V"
                  context
                  manager
                  ids)))
            (if
              (dex-if-nez
                (dex-invoke-virtual
                  (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_DELETED"
                    "Ljava/lang/String;")
                  "Ljava/lang/String;"
                  "equals"
                  "(Ljava/lang/Object;)Z"
                  action))
              (when
                (and
                  (dex-if-nez extras)
                  (dex-if-nez
                    (dex-invoke-virtual extras "Landroid/os/Bundle;" "containsKey" "(Ljava/lang/String;)Z"
                      (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_ID"
                        "Ljava/lang/String;"))))
                (dex-invoke-virtual this "Landroid/appwidget/AppWidgetProvider;" "onDeleted"
                  "(Landroid/content/Context;[I)V"
                  context
                  (let
                    ((%array-1 (dex-new-array "[I" 1)))
                    (dex-aput %array-1 0
                      (dex-invoke-virtual extras "Landroid/os/Bundle;" "getInt" "(Ljava/lang/String;)I"
                        (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_ID"
                          "Ljava/lang/String;")))
                    %array-1)))
              (if
                (dex-if-nez
                  (dex-invoke-virtual
                    (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_OPTIONS_CHANGED"
                      "Ljava/lang/String;")
                    "Ljava/lang/String;"
                    "equals"
                    "(Ljava/lang/Object;)Z"
                    action))
                (when
                  (and
                    (and
                      (dex-if-nez extras)
                      (dex-if-nez
                        (dex-invoke-virtual extras "Landroid/os/Bundle;" "containsKey" "(Ljava/lang/String;)Z"
                          (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_ID"
                            "Ljava/lang/String;"))))
                    (dex-if-nez
                      (dex-invoke-virtual extras "Landroid/os/Bundle;" "containsKey" "(Ljava/lang/String;)Z"
                        (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_OPTIONS"
                          "Ljava/lang/String;"))))
                  (dex-invoke-virtual this "Landroid/appwidget/AppWidgetProvider;" "onAppWidgetOptionsChanged"
                    "(Landroid/content/Context;Landroid/appwidget/AppWidgetManager;ILandroid/os/Bundle;)V"
                    context
                    manager
                    (dex-invoke-virtual extras "Landroid/os/Bundle;" "getInt" "(Ljava/lang/String;)I"
                      (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_ID"
                        "Ljava/lang/String;"))
                    (dex-invoke-virtual extras "Landroid/os/Bundle;" "getBundle"
                      "(Ljava/lang/String;)Landroid/os/Bundle;"
                      (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_OPTIONS"
                        "Ljava/lang/String;"))))
                (if
                  (dex-if-nez
                    (dex-invoke-virtual
                      (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_ENABLED"
                        "Ljava/lang/String;")
                      "Ljava/lang/String;"
                      "equals"
                      "(Ljava/lang/Object;)Z"
                      action))
                  (dex-invoke-virtual this "Landroid/appwidget/AppWidgetProvider;" "onEnabled"
                    "(Landroid/content/Context;)V"
                    context)
                  (if
                    (dex-if-nez
                      (dex-invoke-virtual
                        (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_DISABLED"
                          "Ljava/lang/String;")
                        "Ljava/lang/String;"
                        "equals"
                        "(Ljava/lang/Object;)Z"
                        action))
                    (dex-invoke-virtual this "Landroid/appwidget/AppWidgetProvider;" "onDisabled"
                      "(Landroid/content/Context;)V"
                      context)
                    (when
                      (and
                        (dex-if-nez
                          (dex-invoke-virtual
                            (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "ACTION_APPWIDGET_RESTORED"
                              "Ljava/lang/String;")
                            "Ljava/lang/String;"
                            "equals"
                            "(Ljava/lang/Object;)Z"
                            action))
                        (dex-if-nez extras))
                      (let
                        ((old-ids (dex-invoke-virtual extras "Landroid/os/Bundle;" "getIntArray" "(Ljava/lang/String;)[I" (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_OLD_IDS" "Ljava/lang/String;"))))
                        (let
                          ((new-ids (dex-invoke-virtual extras "Landroid/os/Bundle;" "getIntArray" "(Ljava/lang/String;)[I" (dex-sget-object "Landroid/appwidget/AppWidgetManager;" "EXTRA_APPWIDGET_IDS" "Ljava/lang/String;"))))
                          (when
                            (and (dex-if-nez old-ids) (dex-if-gtz (dex-array-length old-ids)))
                            (progn
                              (dex-invoke-virtual this "Landroid/appwidget/AppWidgetProvider;" "onRestored"
                                "(Landroid/content/Context;[I[I)V"
                                context
                                old-ids
                                new-ids)
                              (dex-invoke-virtual this "Landroid/appwidget/AppWidgetProvider;" "onUpdate"
                                "(Landroid/content/Context;Landroid/appwidget/AppWidgetManager;[I)V"
                                context
                                manager
                                new-ids))))))))))))))))
(defjava "Landroid/appwidget/AppWidgetProvider;" "onUpdate"
  "(Landroid/content/Context;Landroid/appwidget/AppWidgetManager;[I)V"
  :ret :void
  :args ((context :jobject) (app-widget-manager :jobject) (app-widget-ids :jarray))
  :access (:public)
  (block method))
(defjava "Landroid/appwidget/AppWidgetProvider;" "onAppWidgetOptionsChanged"
  "(Landroid/content/Context;Landroid/appwidget/AppWidgetManager;ILandroid/os/Bundle;)V"
  :ret :void
  :args ((context :jobject) (app-widget-manager :jobject) (app-widget-id :jint) (new-options :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/appwidget/AppWidgetProvider;" "onDeleted" "(Landroid/content/Context;[I)V" :ret :void :args
  ((context :jobject) (app-widget-ids :jarray))
  :access (:public)
  (block method))
(defjava "Landroid/appwidget/AppWidgetProvider;" "onEnabled" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/appwidget/AppWidgetProvider;" "onDisabled" "(Landroid/content/Context;)V" :ret :void :args
  ((context :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/appwidget/AppWidgetProvider;" "onRestored" "(Landroid/content/Context;[I[I)V" :ret :void
  :args ((context :jobject) (old-widget-ids :jarray) (new-widget-ids :jarray))
  :access (:public)
  (block method))
