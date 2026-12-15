;;;; android-hardware.lisp - Java classes of android-hardware, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/hardware/Camera;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/hardware/Camera.java")
(defjava-field "Landroid/hardware/Camera;" "ACTION_NEW_PICTURE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.hardware.action.NEW_PICTURE"))
(defjava-field "Landroid/hardware/Camera;" "ACTION_NEW_VIDEO" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.hardware.action.NEW_VIDEO"))
(defjava-field "Landroid/hardware/Camera;" "CAMERA_ERROR_UNKNOWN" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/hardware/Camera;" "CAMERA_ERROR_EVICTED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/hardware/Camera;" "CAMERA_ERROR_SERVER_DIED" "I" :type :jint :access
  (:public :static :final)
  :value 100)
(defjava "Landroid/hardware/Camera;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/hardware/Camera;" "getNumberOfCameras" "()I" :ret :jint :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/Camera;" "getCameraInfo" "(ILandroid/hardware/Camera$CameraInfo;)V" :ret :void
  :args ((camera-id :jint) (camera-info :jobject))
  :access (:public :static)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/RuntimeException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "Unknown camera ID "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
              camera-id)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava "Landroid/hardware/Camera;" "open" "(I)Landroid/hardware/Camera;" :ret :jobject :args
  ((camera-id :jint))
  :access (:public :static)
  (block method
    (dex-throw
      (let
        ((%new-1 (dex-new-instance "Ljava/lang/RuntimeException;")))
        (dex-invoke-direct %new-1 "Ljava/lang/RuntimeException;" "<init>" "(Ljava/lang/String;)V"
          (dex-const-string "Fail to connect to camera service"))
        %new-1))))
(defjava "Landroid/hardware/Camera;" "open" "()Landroid/hardware/Camera;" :ret :jobject :args
  ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/Camera;" "release" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method))
(defjava "Landroid/hardware/Camera;" "setPreviewDisplay" "(Landroid/view/SurfaceHolder;)V" :ret :void :args
  ((holder :jobject))
  :access (:public :final)
  (block method))
(defjava "Landroid/hardware/Camera;" "startPreview" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method))
(defjava "Landroid/hardware/Camera;" "stopPreview" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method))
(defjava "Landroid/hardware/Camera;" "setOneShotPreviewCallback" "(Landroid/hardware/Camera$PreviewCallback;)V"
  :ret :void
  :args ((cb :jobject))
  :access (:public :final)
  (block method))
(defjava "Landroid/hardware/Camera;" "setPreviewCallback" "(Landroid/hardware/Camera$PreviewCallback;)V" :ret
  :void :args
  ((cb :jobject))
  :access (:public :final)
  (block method))
(defjava "Landroid/hardware/Camera;" "autoFocus" "(Landroid/hardware/Camera$AutoFocusCallback;)V" :ret :void
  :args ((cb :jobject))
  :access (:public :final)
  (block method))
(defjava "Landroid/hardware/Camera;" "cancelAutoFocus" "()V" :ret :void :args
  ()
  :access (:public :final)
  (block method))
(defjava "Landroid/hardware/Camera;" "setDisplayOrientation" "(I)V" :ret :void :args
  ((degrees :jint))
  :access (:public :final)
  (block method))
(defjava "Landroid/hardware/Camera;" "setParameters" "(Landroid/hardware/Camera$Parameters;)V" :ret :void :args
  ((params :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/hardware/Camera;" "getParameters" "()Landroid/hardware/Camera$Parameters;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Landroid/hardware/Camera$Parameters;")))
        (dex-invoke-direct %new-1 "Landroid/hardware/Camera$Parameters;" "<init>"
          "(Landroid/hardware/Camera;)V"
          this)
        %new-1))))
(defjava-class "Landroid/hardware/Camera$AutoFocusCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/hardware/Camera.java"
  :outer "Landroid/hardware/Camera;")
(defjava "Landroid/hardware/Camera$AutoFocusCallback;" "onAutoFocus" "(ZLandroid/hardware/Camera;)V" :ret :void
  :args ((success :jboolean) (camera :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/hardware/Camera$PreviewCallback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/hardware/Camera.java"
  :outer "Landroid/hardware/Camera;")
(defjava "Landroid/hardware/Camera$PreviewCallback;" "onPreviewFrame" "([BLandroid/hardware/Camera;)V" :ret
  :void :args
  ((data :jarray) (camera :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/hardware/Camera$CameraInfo;" :super "Ljava/lang/Object;" :access
  (:public :static)
  :source "android/hardware/Camera.java"
  :outer "Landroid/hardware/Camera;")
(defjava-field "Landroid/hardware/Camera$CameraInfo;" "CAMERA_FACING_BACK" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/hardware/Camera$CameraInfo;" "CAMERA_FACING_FRONT" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/hardware/Camera$CameraInfo;" "facing" "I" :type :jint :access (:public))
(defjava-field "Landroid/hardware/Camera$CameraInfo;" "orientation" "I" :type :jint :access (:public))
(defjava-field "Landroid/hardware/Camera$CameraInfo;" "canDisableShutterSound" "Z" :type :jboolean :access
  (:public))
(defjava "Landroid/hardware/Camera$CameraInfo;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava-class "Landroid/hardware/Camera$Parameters;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/hardware/Camera.java"
  :outer "Landroid/hardware/Camera;")
(defjava-field "Landroid/hardware/Camera$Parameters;" "this$0" "Landroid/hardware/Camera;" :type :jobject
  :access (:final :synthetic))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FLASH_MODE_OFF" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "off"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FLASH_MODE_AUTO" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "auto"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FLASH_MODE_ON" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "on"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FLASH_MODE_RED_EYE" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "red-eye"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FLASH_MODE_TORCH" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "torch"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FOCUS_MODE_AUTO" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "auto"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FOCUS_MODE_INFINITY" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "infinity"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FOCUS_MODE_MACRO" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "macro"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FOCUS_MODE_FIXED" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "fixed"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FOCUS_MODE_EDOF" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "edof"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FOCUS_MODE_CONTINUOUS_VIDEO" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "continuous-video"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "FOCUS_MODE_CONTINUOUS_PICTURE" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "continuous-picture"))
(defjava-field "Landroid/hardware/Camera$Parameters;" "map" "Ljava/util/LinkedHashMap;" :type :jobject :access
  (:private :final))
(defjava "Landroid/hardware/Camera$Parameters;" "<init>" "(Landroid/hardware/Camera;)V" :ret :void :args
  ((%outer :jobject))
  :access (:private :constructor)
  (block method
    (dex-iput-object this "Landroid/hardware/Camera$Parameters;" "this$0" "Landroid/hardware/Camera;" %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/hardware/Camera$Parameters;" "map" "Ljava/util/LinkedHashMap;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/LinkedHashMap;")))
        (dex-invoke-direct %new-1 "Ljava/util/LinkedHashMap;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/hardware/Camera$Parameters;" "flatten" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (let
      ((b (let ((%new-1 (dex-new-instance "Ljava/lang/StringBuilder;"))) (dex-invoke-direct %new-1 "Ljava/lang/StringBuilder;" "<init>" "()V") %new-1)))
      (let
        ((%iterator-4 (dex-invoke-interface (dex-invoke-virtual (dex-iget-object this "Landroid/hardware/Camera$Parameters;" "map" "Ljava/util/LinkedHashMap;") "Ljava/util/LinkedHashMap;" "entrySet" "()Ljava/util/Set;") "Ljava/util/Set;" "iterator" "()Ljava/util/Iterator;"))
          (e 0))
        (block break-2
          (loop
            (unless
              (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
              (return-from break-2))
            (setq e (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
            (block continue-3
              (progn
                (when
                  (dex-if-gtz (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "length" "()I"))
                  (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append" "(C)Ljava/lang/StringBuilder;" 59))
                (dex-invoke-virtual
                  (dex-invoke-virtual
                    (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "append"
                      "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                      (dex-check-cast "Ljava/lang/String;"
                        (dex-invoke-interface e "Ljava/util/Map$Entry;" "getKey" "()Ljava/lang/Object;")))
                    "Ljava/lang/StringBuilder;"
                    "append"
                    "(C)Ljava/lang/StringBuilder;"
                    61)
                  "Ljava/lang/StringBuilder;"
                  "append"
                  "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
                  (dex-check-cast "Ljava/lang/String;"
                    (dex-invoke-interface e "Ljava/util/Map$Entry;" "getValue" "()Ljava/lang/Object;"))))))))
      (return-from method
        (dex-invoke-virtual b "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/hardware/Camera$Parameters;" "unflatten" "(Ljava/lang/String;)V" :ret :void :args
  ((flattened :jstring))
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/hardware/Camera$Parameters;" "map" "Ljava/util/LinkedHashMap;")
      "Ljava/util/LinkedHashMap;"
      "clear"
      "()V")
    (let
      ((%array-3 (dex-invoke-virtual flattened "Ljava/lang/String;" "split" "(Ljava/lang/String;)[Ljava/lang/String;" (dex-const-string ";")))
        (%i-4 0)
        (kv 0))
      (block break-1
        (loop
          (unless (dex-if-lt %i-4 (dex-array-length %array-3)) (return-from break-1))
          (setq kv (dex-aget-object %array-3 %i-4))
          (block continue-2
            (let
              ((i (dex-invoke-virtual kv "Ljava/lang/String;" "indexOf" "(I)I" 61)))
              (when
                (dex-if-gtz i)
                (dex-check-cast "Ljava/lang/String;"
                  (dex-invoke-virtual
                    (dex-iget-object this "Landroid/hardware/Camera$Parameters;" "map"
                      "Ljava/util/LinkedHashMap;")
                    "Ljava/util/LinkedHashMap;"
                    "put"
                    "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
                    (dex-invoke-virtual kv "Ljava/lang/String;" "substring" "(II)Ljava/lang/String;" 0 i)
                    (dex-invoke-virtual kv "Ljava/lang/String;" "substring" "(I)Ljava/lang/String;"
                      (dex-add-int i 1)))))))
          (setq %i-4 (dex-add-int %i-4 1)))))))
(defjava "Landroid/hardware/Camera$Parameters;" "remove" "(Ljava/lang/String;)V" :ret :void :args
  ((key :jstring))
  :access (:public)
  (block method
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/hardware/Camera$Parameters;" "map" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "remove"
        "(Ljava/lang/Object;)Ljava/lang/Object;"
        key))))
(defjava "Landroid/hardware/Camera$Parameters;" "set" "(Ljava/lang/String;Ljava/lang/String;)V" :ret :void
  :args ((key :jstring) (value :jstring))
  :access (:public)
  (block method
    (when
      (or
        (or
          (dex-if-ne (dex-invoke-virtual key "Ljava/lang/String;" "indexOf" "(I)I" 61) -1)
          (dex-if-ne (dex-invoke-virtual key "Ljava/lang/String;" "indexOf" "(I)I" 59) -1))
        (dex-if-ne (dex-invoke-virtual key "Ljava/lang/String;" "indexOf" "(I)I" 0) -1))
      (return-from method))
    (when
      (or
        (or
          (dex-if-ne (dex-invoke-virtual value "Ljava/lang/String;" "indexOf" "(I)I" 61) -1)
          (dex-if-ne (dex-invoke-virtual value "Ljava/lang/String;" "indexOf" "(I)I" 59) -1))
        (dex-if-ne (dex-invoke-virtual value "Ljava/lang/String;" "indexOf" "(I)I" 0) -1))
      (return-from method))
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/hardware/Camera$Parameters;" "map" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        key
        value))))
(defjava "Landroid/hardware/Camera$Parameters;" "set" "(Ljava/lang/String;I)V" :ret :void :args
  ((key :jstring) (value :jint))
  :access (:public)
  (block method
    (dex-check-cast "Ljava/lang/String;"
      (dex-invoke-virtual
        (dex-iget-object this "Landroid/hardware/Camera$Parameters;" "map" "Ljava/util/LinkedHashMap;")
        "Ljava/util/LinkedHashMap;"
        "put"
        "(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;"
        key
        (dex-invoke-static "Ljava/lang/Integer;" "toString" "(I)Ljava/lang/String;" value)))))
(defjava "Landroid/hardware/Camera$Parameters;" "get" "(Ljava/lang/String;)Ljava/lang/String;" :ret :jstring
  :args ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Ljava/lang/String;"
        (dex-invoke-virtual
          (dex-iget-object this "Landroid/hardware/Camera$Parameters;" "map" "Ljava/util/LinkedHashMap;")
          "Ljava/util/LinkedHashMap;"
          "get"
          "(Ljava/lang/Object;)Ljava/lang/Object;"
          key)))))
(defjava "Landroid/hardware/Camera$Parameters;" "getInt" "(Ljava/lang/String;)I" :ret :jint :args
  ((key :jstring))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-static "Ljava/lang/Integer;" "parseInt" "(Ljava/lang/String;)I"
        (dex-check-cast "Ljava/lang/String;"
          (dex-invoke-virtual
            (dex-iget-object this "Landroid/hardware/Camera$Parameters;" "map" "Ljava/util/LinkedHashMap;")
            "Ljava/util/LinkedHashMap;"
            "get"
            "(Ljava/lang/Object;)Ljava/lang/Object;"
            key))))))
(defjava "Landroid/hardware/Camera$Parameters;" "setPreviewSize" "(II)V" :ret :void :args
  ((width :jint) (height :jint))
  :access (:public)
  (block method
    (dex-invoke-virtual this "Landroid/hardware/Camera$Parameters;" "set"
      "(Ljava/lang/String;Ljava/lang/String;)V"
      (dex-const-string "preview-size")
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          width)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "x"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append" "(I)Ljava/lang/StringBuilder;"
          height)
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava "Landroid/hardware/Camera$Parameters;" "getFlashMode" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/hardware/Camera$Parameters;" "get"
        "(Ljava/lang/String;)Ljava/lang/String;"
        (dex-const-string "flash-mode")))))
(defjava "Landroid/hardware/Camera$Parameters;" "setFlashMode" "(Ljava/lang/String;)V" :ret :void :args
  ((value :jstring))
  :access (:public)
  (block method
    (if
      (dex-if-nez value)
      (dex-invoke-virtual this "Landroid/hardware/Camera$Parameters;" "set"
        "(Ljava/lang/String;Ljava/lang/String;)V"
        (dex-const-string "flash-mode")
        value)
      (dex-invoke-virtual this "Landroid/hardware/Camera$Parameters;" "remove" "(Ljava/lang/String;)V"
        (dex-const-string "flash-mode")))))
(defjava "Landroid/hardware/Camera$Parameters;" "getFocusMode" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/hardware/Camera$Parameters;" "get"
        "(Ljava/lang/String;)Ljava/lang/String;"
        (dex-const-string "focus-mode")))))
(defjava "Landroid/hardware/Camera$Parameters;" "setFocusMode" "(Ljava/lang/String;)V" :ret :void :args
  ((value :jstring))
  :access (:public)
  (block method
    (if
      (dex-if-nez value)
      (dex-invoke-virtual this "Landroid/hardware/Camera$Parameters;" "set"
        "(Ljava/lang/String;Ljava/lang/String;)V"
        (dex-const-string "focus-mode")
        value)
      (dex-invoke-virtual this "Landroid/hardware/Camera$Parameters;" "remove" "(Ljava/lang/String;)V"
        (dex-const-string "focus-mode")))))
(defjava "Landroid/hardware/Camera$Parameters;" "getSupportedFlashModes" "()Ljava/util/List;" :ret :jobject
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/Camera$Parameters;" "getSupportedFocusModes" "()Ljava/util/List;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/hardware/ConsumerIrManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/hardware/ConsumerIrManager.java")
(defjava "Landroid/hardware/ConsumerIrManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/hardware/ConsumerIrManager;" "hasIrEmitter" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/ConsumerIrManager;" "transmit" "(I[I)V" :ret :void :args
  ((carrier-frequency :jint) (pattern :jarray))
  :access (:public)
  (block method))
(defjava "Landroid/hardware/ConsumerIrManager;" "getCarrierFrequencies"
  "()[Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;"
  :ret :jarray
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/hardware/ConsumerIrManager.java"
  :outer "Landroid/hardware/ConsumerIrManager;")
(defjava-field "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" "this$0"
  "Landroid/hardware/ConsumerIrManager;"
  :type :jobject
  :access (:final :synthetic))
(defjava-field "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" "min" "I" :type :jint :access
  (:private :final))
(defjava-field "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" "max" "I" :type :jint :access
  (:private :final))
(defjava "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" "<init>"
  "(Landroid/hardware/ConsumerIrManager;II)V"
  :ret :void
  :args ((%outer :jobject) (min :jint) (max :jint))
  :access (:public :constructor)
  (block method
    (dex-iput-object this "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" "this$0"
      "Landroid/hardware/ConsumerIrManager;"
      %outer)
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" "min" "I" min)
    (dex-iput this "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" "max" "I" max)))
(defjava "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" "getMinFrequency" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget this "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" "min" "I"))))
(defjava "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" "getMaxFrequency" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget this "Landroid/hardware/ConsumerIrManager$CarrierFrequencyRange;" "max" "I"))))
(defjava-class "Landroid/hardware/HardwareBuffer;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;" "Ljava/lang/AutoCloseable;")
  :access (:public :final)
  :source "android/hardware/HardwareBuffer.java")
(defjava-field "Landroid/hardware/HardwareBuffer;" "RGBA_8888" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/hardware/HardwareBuffer;" "RGBX_8888" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/hardware/HardwareBuffer;" "RGB_888" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/hardware/HardwareBuffer;" "RGB_565" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/hardware/HardwareBuffer;" "RGBA_FP16" "I" :type :jint :access
  (:public :static :final)
  :value 22)
(defjava-field "Landroid/hardware/HardwareBuffer;" "RGBA_1010102" "I" :type :jint :access
  (:public :static :final)
  :value 43)
(defjava-field "Landroid/hardware/HardwareBuffer;" "BLOB" "I" :type :jint :access
  (:public :static :final)
  :value 33)
(defjava-field "Landroid/hardware/HardwareBuffer;" "YCBCR_420_888" "I" :type :jint :access
  (:public :static :final)
  :value 35)
(defjava-field "Landroid/hardware/HardwareBuffer;" "D_16" "I" :type :jint :access
  (:public :static :final)
  :value 48)
(defjava-field "Landroid/hardware/HardwareBuffer;" "D_24" "I" :type :jint :access
  (:public :static :final)
  :value 49)
(defjava-field "Landroid/hardware/HardwareBuffer;" "DS_24UI8" "I" :type :jint :access
  (:public :static :final)
  :value 50)
(defjava-field "Landroid/hardware/HardwareBuffer;" "D_FP32" "I" :type :jint :access
  (:public :static :final)
  :value 51)
(defjava-field "Landroid/hardware/HardwareBuffer;" "DS_FP32UI8" "I" :type :jint :access
  (:public :static :final)
  :value 52)
(defjava-field "Landroid/hardware/HardwareBuffer;" "S_UI8" "I" :type :jint :access
  (:public :static :final)
  :value 53)
(defjava-field "Landroid/hardware/HardwareBuffer;" "R_8" "I" :type :jint :access
  (:public :static :final)
  :value 56)
(defjava-field "Landroid/hardware/HardwareBuffer;" "USAGE_CPU_READ_RARELY" "J" :type :jlong :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/hardware/HardwareBuffer;" "USAGE_CPU_READ_OFTEN" "J" :type :jlong :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/hardware/HardwareBuffer;" "USAGE_CPU_WRITE_RARELY" "J" :type :jlong :access
  (:public :static :final)
  :value 32)
(defjava-field "Landroid/hardware/HardwareBuffer;" "USAGE_CPU_WRITE_OFTEN" "J" :type :jlong :access
  (:public :static :final)
  :value 48)
(defjava-field "Landroid/hardware/HardwareBuffer;" "USAGE_GPU_SAMPLED_IMAGE" "J" :type :jlong :access
  (:public :static :final)
  :value 256)
(defjava-field "Landroid/hardware/HardwareBuffer;" "USAGE_GPU_COLOR_OUTPUT" "J" :type :jlong :access
  (:public :static :final)
  :value 512)
(defjava-field "Landroid/hardware/HardwareBuffer;" "USAGE_PROTECTED_CONTENT" "J" :type :jlong :access
  (:public :static :final)
  :value 16384)
(defjava-field "Landroid/hardware/HardwareBuffer;" "USAGE_VIDEO_ENCODE" "J" :type :jlong :access
  (:public :static :final)
  :value 65536)
(defjava-field "Landroid/hardware/HardwareBuffer;" "USAGE_GPU_DATA_BUFFER" "J" :type :jlong :access
  (:public :static :final)
  :value 16777216)
(defjava-field "Landroid/hardware/HardwareBuffer;" "width" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/hardware/HardwareBuffer;" "height" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/hardware/HardwareBuffer;" "format" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/hardware/HardwareBuffer;" "layers" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/hardware/HardwareBuffer;" "usage" "J" :type :jlong :access (:private :final))
(defjava-field "Landroid/hardware/HardwareBuffer;" "closed" "Z" :type :jboolean :access (:private))
(defjava-field "Landroid/hardware/HardwareBuffer;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/hardware/HardwareBuffer;" "<init>" "(IIIIJ)V" :ret :void :args
  ((width :jint) (height :jint) (format :jint) (layers :jint) (usage :jlong))
  :access (:private :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/hardware/HardwareBuffer;" "width" "I" width)
    (dex-iput this "Landroid/hardware/HardwareBuffer;" "height" "I" height)
    (dex-iput this "Landroid/hardware/HardwareBuffer;" "format" "I" format)
    (dex-iput this "Landroid/hardware/HardwareBuffer;" "layers" "I" layers)
    (dex-iput-wide this "Landroid/hardware/HardwareBuffer;" "usage" "J" usage)))
(defjava "Landroid/hardware/HardwareBuffer;" "check" "()V" :ret :void :args
  ()
  :access (:private)
  (block method
    (when
      (dex-if-nez (dex-iget-boolean this "Landroid/hardware/HardwareBuffer;" "closed" "Z"))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalStateException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalStateException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "This HardwareBuffer has been closed and its dimensions cannot be obtained."))
          %new-1)))))
(defjava "Landroid/hardware/HardwareBuffer;" "getWidth" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/hardware/HardwareBuffer;" "check" "()V")
    (return-from method (dex-iget this "Landroid/hardware/HardwareBuffer;" "width" "I"))))
(defjava "Landroid/hardware/HardwareBuffer;" "getHeight" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/hardware/HardwareBuffer;" "check" "()V")
    (return-from method (dex-iget this "Landroid/hardware/HardwareBuffer;" "height" "I"))))
(defjava "Landroid/hardware/HardwareBuffer;" "getFormat" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/hardware/HardwareBuffer;" "check" "()V")
    (return-from method (dex-iget this "Landroid/hardware/HardwareBuffer;" "format" "I"))))
(defjava "Landroid/hardware/HardwareBuffer;" "getLayers" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/hardware/HardwareBuffer;" "check" "()V")
    (return-from method (dex-iget this "Landroid/hardware/HardwareBuffer;" "layers" "I"))))
(defjava "Landroid/hardware/HardwareBuffer;" "getUsage" "()J" :ret :jlong :args
  ()
  :access (:public)
  (block method
    (dex-invoke-direct this "Landroid/hardware/HardwareBuffer;" "check" "()V")
    (return-from method (dex-iget-wide this "Landroid/hardware/HardwareBuffer;" "usage" "J"))))
(defjava "Landroid/hardware/HardwareBuffer;" "isClosed" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget-boolean this "Landroid/hardware/HardwareBuffer;" "closed" "Z"))))
(defjava "Landroid/hardware/HardwareBuffer;" "close" "()V" :ret :void :args
  ()
  :access (:public)
  (block method (dex-iput-boolean this "Landroid/hardware/HardwareBuffer;" "closed" "Z" 1)))
(defjava "Landroid/hardware/HardwareBuffer;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/os/Parcelable;" "CONTENTS_FILE_DESCRIPTOR" "I"))))
(defjava "Landroid/hardware/HardwareBuffer;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/hardware/HardwareBuffer;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/hardware/HardwareBuffer;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/hardware/HardwareBuffer$1;")))
        (dex-invoke-direct %new-1 "Landroid/hardware/HardwareBuffer$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/hardware/HardwareBuffer$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/hardware/HardwareBuffer.java")
(defjava "Landroid/hardware/HardwareBuffer$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/hardware/HardwareBuffer$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/hardware/HardwareBuffer;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/hardware/HardwareBuffer;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/hardware/HardwareBuffer$1;" "newArray" "(I)[Landroid/hardware/HardwareBuffer;" :ret :jarray
  :args ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/hardware/HardwareBuffer;" size))))
(defjava-class "Landroid/hardware/Sensor;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/hardware/Sensor.java")
(defjava-field "Landroid/hardware/Sensor;" "TYPE_ACCELEROMETER" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_MAGNETIC_FIELD" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_ORIENTATION" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_GYROSCOPE" "I" :type :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_LIGHT" "I" :type :jint :access
  (:public :static :final)
  :value 5)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_PRESSURE" "I" :type :jint :access
  (:public :static :final)
  :value 6)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_PROXIMITY" "I" :type :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_GRAVITY" "I" :type :jint :access
  (:public :static :final)
  :value 9)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_LINEAR_ACCELERATION" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_ROTATION_VECTOR" "I" :type :jint :access
  (:public :static :final)
  :value 11)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_RELATIVE_HUMIDITY" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_AMBIENT_TEMPERATURE" "I" :type :jint :access
  (:public :static :final)
  :value 13)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_MAGNETIC_FIELD_UNCALIBRATED" "I" :type :jint :access
  (:public :static :final)
  :value 14)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_GAME_ROTATION_VECTOR" "I" :type :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_GYROSCOPE_UNCALIBRATED" "I" :type :jint :access
  (:public :static :final)
  :value 16)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_SIGNIFICANT_MOTION" "I" :type :jint :access
  (:public :static :final)
  :value 17)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_STEP_DETECTOR" "I" :type :jint :access
  (:public :static :final)
  :value 18)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_STEP_COUNTER" "I" :type :jint :access
  (:public :static :final)
  :value 19)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_GEOMAGNETIC_ROTATION_VECTOR" "I" :type :jint :access
  (:public :static :final)
  :value 20)
(defjava-field "Landroid/hardware/Sensor;" "TYPE_ALL" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/hardware/Sensor;" "type" "I" :type :jint :access (:private :final))
(defjava-field "Landroid/hardware/Sensor;" "name" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava-field "Landroid/hardware/Sensor;" "vendor" "Ljava/lang/String;" :type :jstring :access
  (:private :final))
(defjava "Landroid/hardware/Sensor;" "<init>" "(ILjava/lang/String;Ljava/lang/String;)V" :ret :void :args
  ((type :jint) (name :jstring) (vendor :jstring))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput this "Landroid/hardware/Sensor;" "type" "I" type)
    (dex-iput-object this "Landroid/hardware/Sensor;" "name" "Ljava/lang/String;" name)
    (dex-iput-object this "Landroid/hardware/Sensor;" "vendor" "Ljava/lang/String;" vendor)))
(defjava "Landroid/hardware/Sensor;" "getType" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-iget this "Landroid/hardware/Sensor;" "type" "I"))))
(defjava "Landroid/hardware/Sensor;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/hardware/Sensor;" "name" "Ljava/lang/String;"))))
(defjava "Landroid/hardware/Sensor;" "getVendor" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method (dex-iget-object this "Landroid/hardware/Sensor;" "vendor" "Ljava/lang/String;"))))
(defjava "Landroid/hardware/Sensor;" "getVersion" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 1)))
(defjava "Landroid/hardware/Sensor;" "getMaximumRange" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-float 0))))
(defjava "Landroid/hardware/Sensor;" "getResolution" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-float 0))))
(defjava "Landroid/hardware/Sensor;" "getPower" "()F" :ret :jfloat :args
  ()
  :access (:public)
  (block method (return-from method (dex-int-to-float 0))))
(defjava "Landroid/hardware/Sensor;" "getMinDelay" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/hardware/SensorEvent;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/hardware/SensorEvent.java")
(defjava-field "Landroid/hardware/SensorEvent;" "values" "[F" :type :jarray :access (:public :final))
(defjava-field "Landroid/hardware/SensorEvent;" "sensor" "Landroid/hardware/Sensor;" :type :jobject :access
  (:public))
(defjava-field "Landroid/hardware/SensorEvent;" "accuracy" "I" :type :jint :access (:public))
(defjava-field "Landroid/hardware/SensorEvent;" "timestamp" "J" :type :jlong :access (:public))
(defjava "Landroid/hardware/SensorEvent;" "<init>" "(I)V" :ret :void :args
  ((value-size :jint))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/hardware/SensorEvent;" "values" "[F" (dex-new-array "[F" value-size))))
(defjava-class "Landroid/hardware/SensorEventListener;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/hardware/SensorEventListener.java")
(defjava "Landroid/hardware/SensorEventListener;" "onSensorChanged" "(Landroid/hardware/SensorEvent;)V" :ret
  :void :args
  ((event :jobject))
  :access (:public :abstract))
(defjava "Landroid/hardware/SensorEventListener;" "onAccuracyChanged" "(Landroid/hardware/Sensor;I)V" :ret
  :void :args
  ((sensor :jobject) (accuracy :jint))
  :access (:public :abstract))
(defjava-class "Landroid/hardware/SensorManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/hardware/SensorManager.java")
(defjava-field "Landroid/hardware/SensorManager;" "GRAVITY_EARTH" "F" :type :jfloat :access
  (:public :static :final)
  :value (dex-const-float #x411CE80A))
(defjava-field "Landroid/hardware/SensorManager;" "STANDARD_GRAVITY" "F" :type :jfloat :access
  (:public :static :final)
  :value (dex-const-float #x411CE80A))
(defjava-field "Landroid/hardware/SensorManager;" "SENSOR_DELAY_FASTEST" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/hardware/SensorManager;" "SENSOR_DELAY_GAME" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/hardware/SensorManager;" "SENSOR_DELAY_UI" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/hardware/SensorManager;" "SENSOR_DELAY_NORMAL" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/hardware/SensorManager;" "SENSOR_STATUS_NO_CONTACT" "I" :type :jint :access
  (:public :static :final)
  :value -1)
(defjava-field "Landroid/hardware/SensorManager;" "SENSOR_STATUS_UNRELIABLE" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/hardware/SensorManager;" "SENSOR_STATUS_ACCURACY_LOW" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/hardware/SensorManager;" "SENSOR_STATUS_ACCURACY_MEDIUM" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/hardware/SensorManager;" "SENSOR_STATUS_ACCURACY_HIGH" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/hardware/SensorManager;" "AXIS_X" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/hardware/SensorManager;" "AXIS_Y" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/hardware/SensorManager;" "AXIS_Z" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/hardware/SensorManager;" "AXIS_MINUS_X" "I" :type :jint :access
  (:public :static :final)
  :value 129)
(defjava-field "Landroid/hardware/SensorManager;" "AXIS_MINUS_Y" "I" :type :jint :access
  (:public :static :final)
  :value 130)
(defjava-field "Landroid/hardware/SensorManager;" "AXIS_MINUS_Z" "I" :type :jint :access
  (:public :static :final)
  :value 131)
(defjava "Landroid/hardware/SensorManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/hardware/SensorManager;" "getSensorList" "(I)Ljava/util/List;" :ret :jobject :args
  ((type :jint))
  :access (:public)
  (block method
    (return-from method
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))))
(defjava "Landroid/hardware/SensorManager;" "getDefaultSensor" "(I)Landroid/hardware/Sensor;" :ret :jobject
  :args ((type :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/SensorManager;" "getDefaultSensor" "(IZ)Landroid/hardware/Sensor;" :ret :jobject
  :args ((type :jint) (wake-up :jboolean))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/SensorManager;" "registerListener"
  "(Landroid/hardware/SensorEventListener;Landroid/hardware/Sensor;I)Z"
  :ret :jboolean
  :args ((listener :jobject) (sensor :jobject) (sampling-period-us :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/SensorManager;" "registerListener"
  "(Landroid/hardware/SensorEventListener;Landroid/hardware/Sensor;II)Z"
  :ret :jboolean
  :args ((listener :jobject) (sensor :jobject) (sampling-period-us :jint) (max-report-latency-us :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/SensorManager;" "registerListener"
  "(Landroid/hardware/SensorEventListener;Landroid/hardware/Sensor;ILandroid/os/Handler;)Z"
  :ret :jboolean
  :args ((listener :jobject) (sensor :jobject) (sampling-period-us :jint) (handler :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/SensorManager;" "registerListener"
  "(Landroid/hardware/SensorEventListener;Landroid/hardware/Sensor;IILandroid/os/Handler;)Z"
  :ret :jboolean
  :args ((listener :jobject)
          (sensor :jobject)
          (sampling-period-us :jint)
          (max-report-latency-us :jint)
          (handler :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/SensorManager;" "unregisterListener" "(Landroid/hardware/SensorEventListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/hardware/SensorManager;" "unregisterListener"
  "(Landroid/hardware/SensorEventListener;Landroid/hardware/Sensor;)V"
  :ret :void
  :args ((listener :jobject) (sensor :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/hardware/SensorManager;" "getRotationMatrix" "([F[F[F[F)Z" :ret :jboolean :args
  ((r :jarray) (i :jarray) (gravity :jarray) (geomagnetic :jarray))
  :access (:public :static)
  (block method
    (let
      ((ax (dex-aget gravity 0)))
      (let
        ((ay (dex-aget gravity 1)))
        (let
          ((az (dex-aget gravity 2)))
          (let
            ((normsq-a (dex-add-float (dex-add-float (dex-mul-float ax ax) (dex-mul-float ay ay)) (dex-mul-float az az))))
            (let
              ((free-fall (dex-div-float (dex-mul-float (dex-sget "Landroid/hardware/SensorManager;" "GRAVITY_EARTH" "F") (dex-sget "Landroid/hardware/SensorManager;" "GRAVITY_EARTH" "F")) (dex-const-float #x42C80000))))
              (when (dex-if-ltz (dex-cmpg-float normsq-a free-fall)) (return-from method 0))
              (let
                ((ex (dex-aget geomagnetic 0)))
                (let
                  ((ey (dex-aget geomagnetic 1)))
                  (let
                    ((ez (dex-aget geomagnetic 2)))
                    (let
                      ((hx (dex-sub-float (dex-mul-float ey az) (dex-mul-float ez ay))))
                      (let
                        ((hy (dex-sub-float (dex-mul-float ez ax) (dex-mul-float ex az))))
                        (let
                          ((hz (dex-sub-float (dex-mul-float ex ay) (dex-mul-float ey ax))))
                          (let
                            ((norm-h (dex-double-to-float (dex-invoke-static "Ljava/lang/Math;" "sqrt" "(D)D" (dex-float-to-double (dex-add-float (dex-add-float (dex-mul-float hx hx) (dex-mul-float hy hy)) (dex-mul-float hz hz)))))))
                            (when
                              (dex-if-ltz (dex-cmpg-float norm-h (dex-const-float #x3DCCCCCD)))
                              (return-from method 0))
                            (let
                              ((inv-h (dex-div-float (dex-const-float #x3F800000) norm-h)))
                              (setq hx (dex-mul-float hx inv-h))
                              (setq hy (dex-mul-float hy inv-h))
                              (setq hz (dex-mul-float hz inv-h))
                              (let
                                ((inv-a (dex-div-float (dex-const-float #x3F800000) (dex-double-to-float (dex-invoke-static "Ljava/lang/Math;" "sqrt" "(D)D" (dex-float-to-double normsq-a))))))
                                (setq ax (dex-mul-float ax inv-a))
                                (setq ay (dex-mul-float ay inv-a))
                                (setq az (dex-mul-float az inv-a))
                                (let
                                  ((mx (dex-sub-float (dex-mul-float ay hz) (dex-mul-float az hy))))
                                  (let
                                    ((my (dex-sub-float (dex-mul-float az hx) (dex-mul-float ax hz))))
                                    (let
                                      ((mz (dex-sub-float (dex-mul-float ax hy) (dex-mul-float ay hx))))
                                      (if
                                        (and (dex-if-nez r) (dex-if-eq (dex-array-length r) 9))
                                        (progn
                                          (let* ((%array-1 r) (%index-2 0)) (dex-aput %array-1 %index-2 hx))
                                          (let* ((%array-3 r) (%index-4 1)) (dex-aput %array-3 %index-4 hy))
                                          (let* ((%array-5 r) (%index-6 2)) (dex-aput %array-5 %index-6 hz))
                                          (let* ((%array-7 r) (%index-8 3)) (dex-aput %array-7 %index-8 mx))
                                          (let* ((%array-9 r) (%index-10 4)) (dex-aput %array-9 %index-10 my))
                                          (let*
                                            ((%array-11 r) (%index-12 5))
                                            (dex-aput %array-11 %index-12 mz))
                                          (let*
                                            ((%array-13 r) (%index-14 6))
                                            (dex-aput %array-13 %index-14 ax))
                                          (let*
                                            ((%array-15 r) (%index-16 7))
                                            (dex-aput %array-15 %index-16 ay))
                                          (let*
                                            ((%array-17 r) (%index-18 8))
                                            (dex-aput %array-17 %index-18 az)))
                                        (when
                                          (and (dex-if-nez r) (dex-if-eq (dex-array-length r) 16))
                                          (progn
                                            (let*
                                              ((%array-19 r) (%index-20 0))
                                              (dex-aput %array-19 %index-20 hx))
                                            (let*
                                              ((%array-21 r) (%index-22 1))
                                              (dex-aput %array-21 %index-22 hy))
                                            (let*
                                              ((%array-23 r) (%index-24 2))
                                              (dex-aput %array-23 %index-24 hz))
                                            (let*
                                              ((%array-25 r) (%index-26 3))
                                              (dex-aput %array-25 %index-26 (dex-int-to-float 0)))
                                            (let*
                                              ((%array-27 r) (%index-28 4))
                                              (dex-aput %array-27 %index-28 mx))
                                            (let*
                                              ((%array-29 r) (%index-30 5))
                                              (dex-aput %array-29 %index-30 my))
                                            (let*
                                              ((%array-31 r) (%index-32 6))
                                              (dex-aput %array-31 %index-32 mz))
                                            (let*
                                              ((%array-33 r) (%index-34 7))
                                              (dex-aput %array-33 %index-34 (dex-int-to-float 0)))
                                            (let*
                                              ((%array-35 r) (%index-36 8))
                                              (dex-aput %array-35 %index-36 ax))
                                            (let*
                                              ((%array-37 r) (%index-38 9))
                                              (dex-aput %array-37 %index-38 ay))
                                            (let*
                                              ((%array-39 r) (%index-40 10))
                                              (dex-aput %array-39 %index-40 az))
                                            (let*
                                              ((%array-41 r) (%index-42 11))
                                              (dex-aput %array-41 %index-42 (dex-int-to-float 0)))
                                            (let*
                                              ((%array-43 r) (%index-44 12))
                                              (dex-aput %array-43 %index-44 (dex-int-to-float 0)))
                                            (let*
                                              ((%array-45 r) (%index-46 13))
                                              (dex-aput %array-45 %index-46 (dex-int-to-float 0)))
                                            (let*
                                              ((%array-47 r) (%index-48 14))
                                              (dex-aput %array-47 %index-48 (dex-int-to-float 0)))
                                            (let*
                                              ((%array-49 r) (%index-50 15))
                                              (dex-aput %array-49 %index-50 (dex-int-to-float 1))))))
                                      (when
                                        (dex-if-nez i)
                                        (let
                                          ((inv-e (dex-div-float (dex-const-float #x3F800000) (dex-double-to-float (dex-invoke-static "Ljava/lang/Math;" "sqrt" "(D)D" (dex-float-to-double (dex-add-float (dex-add-float (dex-mul-float ex ex) (dex-mul-float ey ey)) (dex-mul-float ez ez))))))))
                                          (let
                                            ((c (dex-mul-float (dex-add-float (dex-add-float (dex-mul-float ex mx) (dex-mul-float ey my)) (dex-mul-float ez mz)) inv-e)))
                                            (let
                                              ((s (dex-mul-float (dex-add-float (dex-add-float (dex-mul-float ex ax) (dex-mul-float ey ay)) (dex-mul-float ez az)) inv-e)))
                                              (if
                                                (dex-if-eq (dex-array-length i) 9)
                                                (progn
                                                  (let*
                                                    ((%array-51 i) (%index-52 0))
                                                    (dex-aput %array-51 %index-52 (dex-int-to-float 1)))
                                                  (let*
                                                    ((%array-53 i) (%index-54 1))
                                                    (dex-aput %array-53 %index-54 (dex-int-to-float 0)))
                                                  (let*
                                                    ((%array-55 i) (%index-56 2))
                                                    (dex-aput %array-55 %index-56 (dex-int-to-float 0)))
                                                  (let*
                                                    ((%array-57 i) (%index-58 3))
                                                    (dex-aput %array-57 %index-58 (dex-int-to-float 0)))
                                                  (let*
                                                    ((%array-59 i) (%index-60 4))
                                                    (dex-aput %array-59 %index-60 c))
                                                  (let*
                                                    ((%array-61 i) (%index-62 5))
                                                    (dex-aput %array-61 %index-62 s))
                                                  (let*
                                                    ((%array-63 i) (%index-64 6))
                                                    (dex-aput %array-63 %index-64 (dex-int-to-float 0)))
                                                  (let*
                                                    ((%array-65 i) (%index-66 7))
                                                    (dex-aput %array-65 %index-66 (dex-neg-float s)))
                                                  (let*
                                                    ((%array-67 i) (%index-68 8))
                                                    (dex-aput %array-67 %index-68 c)))
                                                (when
                                                  (dex-if-eq (dex-array-length i) 16)
                                                  (progn
                                                    (let*
                                                      ((%array-69 i) (%index-70 0))
                                                      (dex-aput %array-69 %index-70 (dex-int-to-float 1)))
                                                    (let*
                                                      ((%array-71 i) (%index-72 1))
                                                      (dex-aput %array-71 %index-72 (dex-int-to-float 0)))
                                                    (let*
                                                      ((%array-73 i) (%index-74 2))
                                                      (dex-aput %array-73 %index-74 (dex-int-to-float 0)))
                                                    (let*
                                                      ((%array-75 i) (%index-76 3))
                                                      (dex-aput %array-75 %index-76 (dex-int-to-float 0)))
                                                    (let*
                                                      ((%array-77 i) (%index-78 4))
                                                      (dex-aput %array-77 %index-78 (dex-int-to-float 0)))
                                                    (let*
                                                      ((%array-79 i) (%index-80 5))
                                                      (dex-aput %array-79 %index-80 c))
                                                    (let*
                                                      ((%array-81 i) (%index-82 6))
                                                      (dex-aput %array-81 %index-82 s))
                                                    (let*
                                                      ((%array-83 i) (%index-84 7))
                                                      (dex-aput %array-83 %index-84 (dex-int-to-float 0)))
                                                    (let*
                                                      ((%array-85 i) (%index-86 8))
                                                      (dex-aput %array-85 %index-86 (dex-int-to-float 0)))
                                                    (let*
                                                      ((%array-87 i) (%index-88 9))
                                                      (dex-aput %array-87 %index-88 (dex-neg-float s)))
                                                    (let*
                                                      ((%array-89 i) (%index-90 10))
                                                      (dex-aput %array-89 %index-90 c))
                                                    (let*
                                                      ((%array-91 i) (%index-92 11))
                                                      (dex-aput %array-91 %index-92 (dex-int-to-float 0)))
                                                    (let*
                                                      ((%array-93 i) (%index-94 12))
                                                      (dex-aput %array-93 %index-94 (dex-int-to-float 0)))
                                                    (let*
                                                      ((%array-95 i) (%index-96 13))
                                                      (dex-aput %array-95 %index-96 (dex-int-to-float 0)))
                                                    (let*
                                                      ((%array-97 i) (%index-98 14))
                                                      (dex-aput %array-97 %index-98 (dex-int-to-float 0)))
                                                    (let*
                                                      ((%array-99 i) (%index-100 15))
                                                      (dex-aput %array-99 %index-100 (dex-int-to-float 1))))))))))
                                      (return-from method 1))))))))))))))))))))
(defjava "Landroid/hardware/SensorManager;" "getOrientation" "([F[F)[F" :ret :jarray :args
  ((r :jarray) (values :jarray))
  :access (:public :static)
  (block method
    (if
      (dex-if-eq (dex-array-length r) 9)
      (progn
        (let*
          ((%array-1 values) (%index-2 0))
          (dex-aput %array-1 %index-2
            (dex-double-to-float
              (dex-invoke-static "Ljava/lang/Math;" "atan2" "(DD)D"
                (dex-float-to-double (dex-aget r 1))
                (dex-float-to-double (dex-aget r 4))))))
        (let*
          ((%array-3 values) (%index-4 1))
          (dex-aput %array-3 %index-4
            (dex-double-to-float
              (dex-invoke-static "Ljava/lang/Math;" "asin" "(D)D"
                (dex-float-to-double
                  (dex-invoke-static "Ljava/lang/Math;" "max" "(FF)F"
                    (dex-int-to-float -1)
                    (dex-invoke-static "Ljava/lang/Math;" "min" "(FF)F"
                      (dex-int-to-float 1)
                      (dex-neg-float (dex-aget r 7)))))))))
        (let*
          ((%array-5 values) (%index-6 2))
          (dex-aput %array-5 %index-6
            (dex-double-to-float
              (dex-invoke-static "Ljava/lang/Math;" "atan2" "(DD)D"
                (dex-float-to-double (dex-neg-float (dex-aget r 6)))
                (dex-float-to-double (dex-aget r 8)))))))
      (progn
        (let*
          ((%array-7 values) (%index-8 0))
          (dex-aput %array-7 %index-8
            (dex-double-to-float
              (dex-invoke-static "Ljava/lang/Math;" "atan2" "(DD)D"
                (dex-float-to-double (dex-aget r 1))
                (dex-float-to-double (dex-aget r 5))))))
        (let*
          ((%array-9 values) (%index-10 1))
          (dex-aput %array-9 %index-10
            (dex-double-to-float
              (dex-invoke-static "Ljava/lang/Math;" "asin" "(D)D"
                (dex-float-to-double
                  (dex-invoke-static "Ljava/lang/Math;" "max" "(FF)F"
                    (dex-int-to-float -1)
                    (dex-invoke-static "Ljava/lang/Math;" "min" "(FF)F"
                      (dex-int-to-float 1)
                      (dex-neg-float (dex-aget r 9)))))))))
        (let*
          ((%array-11 values) (%index-12 2))
          (dex-aput %array-11 %index-12
            (dex-double-to-float
              (dex-invoke-static "Ljava/lang/Math;" "atan2" "(DD)D"
                (dex-float-to-double (dex-neg-float (dex-aget r 8)))
                (dex-float-to-double (dex-aget r 10))))))))
    (return-from method values)))
(defjava "Landroid/hardware/SensorManager;" "getRotationMatrixFromVector" "([F[F)V" :ret :void :args
  ((r :jarray) (rotation-vector :jarray))
  :access (:public :static)
  (block method
    (let
      ((q1 (dex-aget rotation-vector 0)))
      (let
        ((q2 (dex-aget rotation-vector 1)))
        (let
          ((q3 (dex-aget rotation-vector 2)))
          (let
            ((q0 0))
            (if
              (dex-if-ge (dex-array-length rotation-vector) 4)
              (setq q0 (dex-aget rotation-vector 3))
              (progn
                (setq q0
                  (dex-sub-float
                    (dex-sub-float
                      (dex-sub-float (dex-int-to-float 1) (dex-mul-float q1 q1))
                      (dex-mul-float q2 q2))
                    (dex-mul-float q3 q3)))
                (setq q0
                  (if
                    (dex-if-gtz (dex-cmpl-float q0 (dex-int-to-float 0)))
                    (dex-double-to-float
                      (dex-invoke-static "Ljava/lang/Math;" "sqrt" "(D)D" (dex-float-to-double q0)))
                    (dex-int-to-float 0)))))
            (let
              ((sq1 (dex-mul-float (dex-mul-float (dex-int-to-float 2) q1) q1)))
              (let
                ((sq2 (dex-mul-float (dex-mul-float (dex-int-to-float 2) q2) q2)))
                (let
                  ((sq3 (dex-mul-float (dex-mul-float (dex-int-to-float 2) q3) q3)))
                  (let
                    ((q1q2 (dex-mul-float (dex-mul-float (dex-int-to-float 2) q1) q2)))
                    (let
                      ((q3q0 (dex-mul-float (dex-mul-float (dex-int-to-float 2) q3) q0)))
                      (let
                        ((q1q3 (dex-mul-float (dex-mul-float (dex-int-to-float 2) q1) q3)))
                        (let
                          ((q2q0 (dex-mul-float (dex-mul-float (dex-int-to-float 2) q2) q0)))
                          (let
                            ((q2q3 (dex-mul-float (dex-mul-float (dex-int-to-float 2) q2) q3)))
                            (let
                              ((q1q0 (dex-mul-float (dex-mul-float (dex-int-to-float 2) q1) q0)))
                              (if
                                (dex-if-eq (dex-array-length r) 9)
                                (progn
                                  (let*
                                    ((%array-1 r) (%index-2 0))
                                    (dex-aput %array-1 %index-2
                                      (dex-sub-float (dex-sub-float (dex-int-to-float 1) sq2) sq3)))
                                  (let*
                                    ((%array-3 r) (%index-4 1))
                                    (dex-aput %array-3 %index-4 (dex-sub-float q1q2 q3q0)))
                                  (let*
                                    ((%array-5 r) (%index-6 2))
                                    (dex-aput %array-5 %index-6 (dex-add-float q1q3 q2q0)))
                                  (let*
                                    ((%array-7 r) (%index-8 3))
                                    (dex-aput %array-7 %index-8 (dex-add-float q1q2 q3q0)))
                                  (let*
                                    ((%array-9 r) (%index-10 4))
                                    (dex-aput %array-9 %index-10
                                      (dex-sub-float (dex-sub-float (dex-int-to-float 1) sq1) sq3)))
                                  (let*
                                    ((%array-11 r) (%index-12 5))
                                    (dex-aput %array-11 %index-12 (dex-sub-float q2q3 q1q0)))
                                  (let*
                                    ((%array-13 r) (%index-14 6))
                                    (dex-aput %array-13 %index-14 (dex-sub-float q1q3 q2q0)))
                                  (let*
                                    ((%array-15 r) (%index-16 7))
                                    (dex-aput %array-15 %index-16 (dex-add-float q2q3 q1q0)))
                                  (let*
                                    ((%array-17 r) (%index-18 8))
                                    (dex-aput %array-17 %index-18
                                      (dex-sub-float (dex-sub-float (dex-int-to-float 1) sq1) sq2))))
                                (when
                                  (dex-if-eq (dex-array-length r) 16)
                                  (progn
                                    (let*
                                      ((%array-19 r) (%index-20 0))
                                      (dex-aput %array-19 %index-20
                                        (dex-sub-float (dex-sub-float (dex-int-to-float 1) sq2) sq3)))
                                    (let*
                                      ((%array-21 r) (%index-22 1))
                                      (dex-aput %array-21 %index-22 (dex-sub-float q1q2 q3q0)))
                                    (let*
                                      ((%array-23 r) (%index-24 2))
                                      (dex-aput %array-23 %index-24 (dex-add-float q1q3 q2q0)))
                                    (let*
                                      ((%array-25 r) (%index-26 3))
                                      (dex-aput %array-25 %index-26 (dex-int-to-float 0)))
                                    (let*
                                      ((%array-27 r) (%index-28 4))
                                      (dex-aput %array-27 %index-28 (dex-add-float q1q2 q3q0)))
                                    (let*
                                      ((%array-29 r) (%index-30 5))
                                      (dex-aput %array-29 %index-30
                                        (dex-sub-float (dex-sub-float (dex-int-to-float 1) sq1) sq3)))
                                    (let*
                                      ((%array-31 r) (%index-32 6))
                                      (dex-aput %array-31 %index-32 (dex-sub-float q2q3 q1q0)))
                                    (let*
                                      ((%array-33 r) (%index-34 7))
                                      (dex-aput %array-33 %index-34 (dex-int-to-float 0)))
                                    (let*
                                      ((%array-35 r) (%index-36 8))
                                      (dex-aput %array-35 %index-36 (dex-sub-float q1q3 q2q0)))
                                    (let*
                                      ((%array-37 r) (%index-38 9))
                                      (dex-aput %array-37 %index-38 (dex-add-float q2q3 q1q0)))
                                    (let*
                                      ((%array-39 r) (%index-40 10))
                                      (dex-aput %array-39 %index-40
                                        (dex-sub-float (dex-sub-float (dex-int-to-float 1) sq1) sq2)))
                                    (let*
                                      ((%array-41 r) (%index-42 11))
                                      (dex-aput %array-41 %index-42 (dex-int-to-float 0)))
                                    (let*
                                      ((%array-43 r) (%index-44 12))
                                      (dex-aput %array-43 %index-44 (dex-int-to-float 0)))
                                    (let*
                                      ((%array-45 r) (%index-46 13))
                                      (dex-aput %array-45 %index-46 (dex-int-to-float 0)))
                                    (let*
                                      ((%array-47 r) (%index-48 14))
                                      (dex-aput %array-47 %index-48 (dex-int-to-float 0)))
                                    (let*
                                      ((%array-49 r) (%index-50 15))
                                      (dex-aput %array-49 %index-50 (dex-int-to-float 1)))))))))))))))))))))
(defjava-class "Landroid/hardware/biometrics/BiometricManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/hardware/biometrics/BiometricManager.java")
(defjava-field "Landroid/hardware/biometrics/BiometricManager;" "BIOMETRIC_SUCCESS" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/hardware/biometrics/BiometricManager;" "BIOMETRIC_ERROR_HW_UNAVAILABLE" "I" :type
  :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/hardware/biometrics/BiometricManager;" "BIOMETRIC_ERROR_NONE_ENROLLED" "I" :type :jint
  :access (:public :static :final)
  :value 11)
(defjava-field "Landroid/hardware/biometrics/BiometricManager;" "BIOMETRIC_ERROR_NO_HARDWARE" "I" :type :jint
  :access (:public :static :final)
  :value 12)
(defjava-field "Landroid/hardware/biometrics/BiometricManager;" "BIOMETRIC_ERROR_SECURITY_UPDATE_REQUIRED" "I"
  :type :jint
  :access (:public :static :final)
  :value 15)
(defjava "Landroid/hardware/biometrics/BiometricManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/hardware/biometrics/BiometricManager;" "canAuthenticate" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method
    (return-from method
      (dex-sget "Landroid/hardware/biometrics/BiometricManager;" "BIOMETRIC_ERROR_NO_HARDWARE" "I"))))
(defjava "Landroid/hardware/biometrics/BiometricManager;" "canAuthenticate" "(I)I" :ret :jint :args
  ((authenticators :jint))
  :access (:public)
  (block method
    (return-from method
      (if
        (dex-if-nez
          (dex-and-int authenticators
            (dex-not-int
              (dex-sget "Landroid/hardware/biometrics/BiometricManager$Authenticators;" "DEVICE_CREDENTIAL" "I"))))
        (dex-sget "Landroid/hardware/biometrics/BiometricManager;" "BIOMETRIC_ERROR_NO_HARDWARE" "I")
        (dex-sget "Landroid/hardware/biometrics/BiometricManager;" "BIOMETRIC_ERROR_NONE_ENROLLED" "I")))))
(defjava-class "Landroid/hardware/biometrics/BiometricManager$Authenticators;" :super "Ljava/lang/Object;"
  :access (:public :static :abstract :interface)
  :source "android/hardware/biometrics/BiometricManager.java"
  :outer "Landroid/hardware/biometrics/BiometricManager;")
(defjava-field "Landroid/hardware/biometrics/BiometricManager$Authenticators;" "BIOMETRIC_STRONG" "I" :type
  :jint :access
  (:public :static :final)
  :value 15)
(defjava-field "Landroid/hardware/biometrics/BiometricManager$Authenticators;" "BIOMETRIC_WEAK" "I" :type :jint
  :access (:public :static :final)
  :value 255)
(defjava-field "Landroid/hardware/biometrics/BiometricManager$Authenticators;" "DEVICE_CREDENTIAL" "I" :type
  :jint :access
  (:public :static :final)
  :value 32768)
(defjava-class "Landroid/hardware/camera2/CameraManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/hardware/camera2/CameraManager.java")
(defjava "Landroid/hardware/camera2/CameraManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/hardware/camera2/CameraManager;" "getCameraIdList" "()[Ljava/lang/String;" :ret :jarray
  :args ()
  :access (:public)
  (block method (return-from method (dex-new-array "[Ljava/lang/String;" 0))))
(defjava "Landroid/hardware/camera2/CameraManager;" "setTorchMode" "(Ljava/lang/String;Z)V" :ret :void :args
  ((camera-id :jstring) (enabled :jboolean))
  :access (:public)
  (block method
    (dex-throw
      (let
        ((%new-2 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
        (dex-invoke-direct %new-2 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
          (let
            ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
            (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string "Camera "))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              camera-id)
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
              "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
              (dex-const-string " is not available"))
            (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))
        %new-2))))
(defjava-class "Landroid/hardware/display/DisplayManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/hardware/display/DisplayManager.java")
(defjava-field "Landroid/hardware/display/DisplayManager;" "DISPLAY_CATEGORY_PRESENTATION" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.hardware.display.category.PRESENTATION"))
(defjava-field "Landroid/hardware/display/DisplayManager;" "VIRTUAL_DISPLAY_FLAG_PUBLIC" "I" :type :jint
  :access (:public :static :final)
  :value 1)
(defjava-field "Landroid/hardware/display/DisplayManager;" "VIRTUAL_DISPLAY_FLAG_PRESENTATION" "I" :type :jint
  :access (:public :static :final)
  :value 2)
(defjava-field "Landroid/hardware/display/DisplayManager;" "VIRTUAL_DISPLAY_FLAG_SECURE" "I" :type :jint
  :access (:public :static :final)
  :value 4)
(defjava-field "Landroid/hardware/display/DisplayManager;" "VIRTUAL_DISPLAY_FLAG_OWN_CONTENT_ONLY" "I" :type
  :jint :access
  (:public :static :final)
  :value 8)
(defjava-field "Landroid/hardware/display/DisplayManager;" "VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR" "I" :type :jint
  :access (:public :static :final)
  :value 16)
(defjava-field "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;" :type :jobject
  :access (:private :static :final))
(defjava-field "Landroid/hardware/display/DisplayManager;" "listeners" "Ljava/util/ArrayList;" :type :jobject
  :access (:private :static :final))
(defjava-field "Landroid/hardware/display/DisplayManager;" "nextId" "I" :type :jint :access
  (:private :static))
(defjava "Landroid/hardware/display/DisplayManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/hardware/display/DisplayManager;" "getDisplay" "(I)Landroid/view/Display;" :ret :jobject
  :args ((display-id :jint))
  :access (:public)
  (block method
    (when
      (dex-if-eq display-id (dex-sget "Landroid/view/Display;" "DEFAULT_DISPLAY" "I"))
      (return-from method (dex-sget-object "Landroid/view/Display;" "DEFAULT" "Landroid/view/Display;")))
    (let
      ((%monitor-1 (dex-sget-object "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (let
          ((%iterator-4 (dex-invoke-virtual (dex-sget-object "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
            (d 0))
          (block break-2
            (loop
              (unless
                (dex-if-nez (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "hasNext" "()Z"))
                (return-from break-2))
              (setq d (dex-invoke-interface %iterator-4 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
              (block continue-3
                (when
                  (dex-if-eq (dex-invoke-virtual d "Landroid/view/Display;" "getDisplayId" "()I") display-id)
                  (return-from method d))))))
        (dex-monitor-exit %monitor-1)))
    (return-from method 0)))
(defjava "Landroid/hardware/display/DisplayManager;" "getDisplays" "()[Landroid/view/Display;" :ret :jarray
  :args ()
  :access (:public)
  (block method
    (let
      ((all (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (dex-invoke-virtual all "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z"
        (dex-sget-object "Landroid/view/Display;" "DEFAULT" "Landroid/view/Display;"))
      (let
        ((%monitor-2 (dex-sget-object "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;")))
        (dex-monitor-enter %monitor-2)
        (unwind-protect
          (dex-invoke-virtual all "Ljava/util/ArrayList;" "addAll" "(Ljava/util/Collection;)Z"
            (dex-sget-object "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;"))
          (dex-monitor-exit %monitor-2)))
      (return-from method
        (dex-check-cast "[Landroid/view/Display;"
          (dex-invoke-virtual all "Ljava/util/ArrayList;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;"
            (dex-new-array "[Landroid/view/Display;" 0)))))))
(defjava "Landroid/hardware/display/DisplayManager;" "getDisplays"
  "(Ljava/lang/String;)[Landroid/view/Display;"
  :ret :jarray
  :args ((category :jstring))
  :access (:public)
  (block method
    (when
      (dex-if-eqz category)
      (return-from method
        (dex-invoke-virtual this "Landroid/hardware/display/DisplayManager;" "getDisplays"
          "()[Landroid/view/Display;")))
    (when
      (not
        (dex-if-nez
          (dex-invoke-virtual
            (dex-sget-object "Landroid/hardware/display/DisplayManager;" "DISPLAY_CATEGORY_PRESENTATION"
              "Ljava/lang/String;")
            "Ljava/lang/String;"
            "equals"
            "(Ljava/lang/Object;)Z"
            category)))
      (return-from method (dex-new-array "[Landroid/view/Display;" 0)))
    (let
      ((out (let ((%new-1 (dex-new-instance "Ljava/util/ArrayList;"))) (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V") %new-1)))
      (let
        ((%monitor-2 (dex-sget-object "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;")))
        (dex-monitor-enter %monitor-2)
        (unwind-protect
          (let
            ((%iterator-5 (dex-invoke-virtual (dex-sget-object "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
              (d 0))
            (block break-3
              (loop
                (unless
                  (dex-if-nez (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
                  (return-from break-3))
                (setq d
                  (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                (block continue-4
                  (when
                    (dex-if-nez
                      (dex-and-int
                        (dex-invoke-virtual d "Landroid/view/Display;" "getFlags" "()I")
                        (dex-sget "Landroid/view/Display;" "FLAG_PRESENTATION" "I")))
                    (dex-invoke-virtual out "Ljava/util/ArrayList;" "add" "(Ljava/lang/Object;)Z" d))))))
          (dex-monitor-exit %monitor-2)))
      (return-from method
        (dex-check-cast "[Landroid/view/Display;"
          (dex-invoke-virtual out "Ljava/util/ArrayList;" "toArray" "([Ljava/lang/Object;)[Ljava/lang/Object;"
            (dex-new-array "[Landroid/view/Display;" 0)))))))
(defjava "Landroid/hardware/display/DisplayManager;" "registerDisplayListener"
  "(Landroid/hardware/display/DisplayManager$DisplayListener;Landroid/os/Handler;)V"
  :ret :void
  :args ((listener :jobject) (handler :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz listener)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "listener must not be null"))
          %new-1)))
    (let
      ((%monitor-2 (dex-sget-object "Landroid/hardware/display/DisplayManager;" "listeners" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-2)
      (unwind-protect
        (progn
          (let
            ((%iterator-5 (dex-invoke-virtual (dex-sget-object "Landroid/hardware/display/DisplayManager;" "listeners" "Ljava/util/ArrayList;") "Ljava/util/ArrayList;" "iterator" "()Ljava/util/Iterator;"))
              (l 0))
            (block break-3
              (loop
                (unless
                  (dex-if-nez (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "hasNext" "()Z"))
                  (return-from break-3))
                (setq l
                  (dex-invoke-interface %iterator-5 "Ljava/util/Iterator;" "next" "()Ljava/lang/Object;"))
                (block continue-4 (when (dex-if-eq (dex-aget-object l 0) listener) (return-from method))))))
          (dex-invoke-virtual
            (dex-sget-object "Landroid/hardware/display/DisplayManager;" "listeners" "Ljava/util/ArrayList;")
            "Ljava/util/ArrayList;"
            "add"
            "(Ljava/lang/Object;)Z"
            (let
              ((%array-6 (dex-new-array "[Ljava/lang/Object;" 2)))
              (dex-aput-object %array-6 0 listener)
              (dex-aput-object %array-6 1 handler)
              %array-6)))
        (dex-monitor-exit %monitor-2)))))
(defjava "Landroid/hardware/display/DisplayManager;" "unregisterDisplayListener"
  "(Landroid/hardware/display/DisplayManager$DisplayListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method
    (let
      ((%monitor-1 (dex-sget-object "Landroid/hardware/display/DisplayManager;" "listeners" "Ljava/util/ArrayList;")))
      (dex-monitor-enter %monitor-1)
      (unwind-protect
        (dex-invoke-virtual
          (dex-sget-object "Landroid/hardware/display/DisplayManager;" "listeners" "Ljava/util/ArrayList;")
          "Ljava/util/ArrayList;"
          "removeIf"
          "(Ljava/util/function/Predicate;)Z"
          (dex-invoke-custom "Ljava/util/function/Predicate;" "test" "(Ljava/lang/Object;)Z"
            (:invoke-static "Landroid/hardware/display/DisplayManager;" "lambda$unregisterDisplayListener$0"
              "(Landroid/hardware/display/DisplayManager$DisplayListener;[Ljava/lang/Object;)Z")
            listener))
        (dex-monitor-exit %monitor-1)))))
(defjava "Landroid/hardware/display/DisplayManager;" "createVirtualDisplay"
  "(Ljava/lang/String;IIILandroid/view/Surface;I)Landroid/hardware/display/VirtualDisplay;"
  :ret :jobject
  :args ((name :jstring) (width :jint) (height :jint) (density-dpi :jint) (surface :jobject) (flags :jint))
  :access (:public)
  (block method
    (return-from method
      (dex-invoke-virtual this "Landroid/hardware/display/DisplayManager;" "createVirtualDisplay"
        "(Ljava/lang/String;IIILandroid/view/Surface;ILandroid/hardware/display/VirtualDisplay$Callback;Landroid/os/Handler;)Landroid/hardware/display/VirtualDisplay;"
        name
        width
        height
        density-dpi
        surface
        flags
        0
        0))))
(defjava "Landroid/hardware/display/DisplayManager;" "createVirtualDisplay"
  "(Ljava/lang/String;IIILandroid/view/Surface;ILandroid/hardware/display/VirtualDisplay$Callback;Landroid/os/Handler;)Landroid/hardware/display/VirtualDisplay;"
  :ret :jobject
  :args ((name :jstring)
          (width :jint)
          (height :jint)
          (density-dpi :jint)
          (surface :jobject)
          (flags :jint)
          (callback :jobject)
          (handler :jobject))
  :access (:public)
  (block method
    (when
      (or (or (or (dex-if-eqz name) (dex-if-lez width)) (dex-if-lez height)) (dex-if-lez density-dpi))
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "invalid virtual display"))
          %new-1)))
    (let
      ((display-flags (if (dex-if-nez (dex-and-int flags (dex-sget "Landroid/hardware/display/DisplayManager;" "VIRTUAL_DISPLAY_FLAG_PRESENTATION" "I"))) (dex-sget "Landroid/view/Display;" "FLAG_PRESENTATION" "I") 0)))
      (when
        (and
          (dex-if-eqz
            (dex-and-int flags
              (dex-sget "Landroid/hardware/display/DisplayManager;" "VIRTUAL_DISPLAY_FLAG_PUBLIC" "I")))
          (dex-if-eqz
            (dex-and-int flags
              (dex-sget "Landroid/hardware/display/DisplayManager;" "VIRTUAL_DISPLAY_FLAG_PRESENTATION" "I"))))
        (setq display-flags (dex-or-int display-flags (dex-sget "Landroid/view/Display;" "FLAG_PRIVATE" "I"))))
      (when
        (dex-if-nez
          (dex-and-int flags
            (dex-sget "Landroid/hardware/display/DisplayManager;" "VIRTUAL_DISPLAY_FLAG_SECURE" "I")))
        (setq display-flags (dex-or-int display-flags (dex-sget "Landroid/view/Display;" "FLAG_SECURE" "I"))))
      (let
        ((d 0))
        (let
          ((%monitor-2 (dex-sget-object "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;")))
          (dex-monitor-enter %monitor-2)
          (unwind-protect
            (progn
              (setq d
                (dex-invoke-static "Landroid/view/Display;" "virtual"
                  "(ILjava/lang/String;IIII)Landroid/view/Display;"
                  (let*
                    ((%old-3 (dex-sget "Landroid/hardware/display/DisplayManager;" "nextId" "I"))
                      (%new-4 (dex-add-int %old-3 1)))
                    (dex-sput "Landroid/hardware/display/DisplayManager;" "nextId" "I" %new-4)
                    %old-3)
                  name
                  display-flags
                  width
                  height
                  density-dpi))
              (dex-invoke-virtual
                (dex-sget-object "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;")
                "Ljava/util/ArrayList;"
                "add"
                "(Ljava/lang/Object;)Z"
                d))
            (dex-monitor-exit %monitor-2)))
        (dex-invoke-static "Landroid/hardware/display/DisplayManager;" "notify" "(II)V"
          (dex-invoke-virtual d "Landroid/view/Display;" "getDisplayId" "()I")
          0)
        (return-from method
          (let
            ((%new-5 (dex-new-instance "Landroid/hardware/display/VirtualDisplay;")))
            (dex-invoke-direct %new-5 "Landroid/hardware/display/VirtualDisplay;" "<init>"
              "(Landroid/hardware/display/DisplayManager;Landroid/view/Display;Landroid/view/Surface;)V"
              this
              d
              surface)
            %new-5))))))
(defjava "Landroid/hardware/display/DisplayManager;" "release" "(Landroid/view/Display;)V" :ret :void :args
  ((d :jobject))
  (block method
    (let
      ((removed 0))
      (let
        ((%monitor-1 (dex-sget-object "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;")))
        (dex-monitor-enter %monitor-1)
        (unwind-protect
          (setq removed
            (dex-invoke-virtual
              (dex-sget-object "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;")
              "Ljava/util/ArrayList;"
              "remove"
              "(Ljava/lang/Object;)Z"
              d))
          (dex-monitor-exit %monitor-1)))
      (dex-invoke-virtual d "Landroid/view/Display;" "invalidate" "()V")
      (when
        (dex-if-nez removed)
        (dex-invoke-static "Landroid/hardware/display/DisplayManager;" "notify" "(II)V"
          (dex-invoke-virtual d "Landroid/view/Display;" "getDisplayId" "()I")
          1)))))
(defjava "Landroid/hardware/display/DisplayManager;" "notify" "(II)V" :ret :void :args
  ((id :jint) (what :jint))
  :access (:private :static)
  (let
    ((x 0))
    (block method
      (let
        ((all 0))
        (let
          ((%monitor-1 (dex-sget-object "Landroid/hardware/display/DisplayManager;" "listeners" "Ljava/util/ArrayList;")))
          (dex-monitor-enter %monitor-1)
          (unwind-protect
            (setq all
              (dex-check-cast "[[Ljava/lang/Object;"
                (dex-invoke-virtual
                  (dex-sget-object "Landroid/hardware/display/DisplayManager;" "listeners"
                    "Ljava/util/ArrayList;")
                  "Ljava/util/ArrayList;"
                  "toArray"
                  "([Ljava/lang/Object;)[Ljava/lang/Object;"
                  (dex-new-array "[[Ljava/lang/Object;" 0))))
            (dex-monitor-exit %monitor-1)))
        (let
          ((%array-6 all) (%i-7 0) (l 0))
          (block break-2
            (loop
              (unless (dex-if-lt %i-7 (dex-array-length %array-6)) (return-from break-2))
              (setq l (dex-aget-object %array-6 %i-7))
              (block continue-3
                (let
                  ((listener (dex-check-cast "Landroid/hardware/display/DisplayManager$DisplayListener;" (dex-aget-object l 0))))
                  (let
                    ((h (if (let ((%object-4 (dex-aget-object l 1))) (and (dex-if-nez (dex-instance-of %object-4 "Landroid/os/Handler;")) (progn (setq x (dex-check-cast "Landroid/os/Handler;" %object-4)) t))) x (let ((%new-5 (dex-new-instance "Landroid/os/Handler;"))) (dex-invoke-direct %new-5 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V" (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;")) %new-5))))
                    (dex-invoke-virtual h "Landroid/os/Handler;" "post" "(Ljava/lang/Runnable;)Z"
                      (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
                        (:invoke-static "Landroid/hardware/display/DisplayManager;" "lambda$notify$1"
                          "(ILandroid/hardware/display/DisplayManager$DisplayListener;I)V")
                        what
                        listener
                        id)))))
              (setq %i-7 (dex-add-int %i-7 1)))))))))
(defjava "Landroid/hardware/display/DisplayManager;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/hardware/display/DisplayManager;" "virtuals" "Ljava/util/ArrayList;"
      (let
        ((%new-1 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-1 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-1))
    (dex-sput-object "Landroid/hardware/display/DisplayManager;" "listeners" "Ljava/util/ArrayList;"
      (let
        ((%new-2 (dex-new-instance "Ljava/util/ArrayList;")))
        (dex-invoke-direct %new-2 "Ljava/util/ArrayList;" "<init>" "()V")
        %new-2))
    (dex-sput "Landroid/hardware/display/DisplayManager;" "nextId" "I" 2)))
(defjava "Landroid/hardware/display/DisplayManager;" "lambda$unregisterDisplayListener$0"
  "(Landroid/hardware/display/DisplayManager$DisplayListener;[Ljava/lang/Object;)Z"
  :ret :jboolean
  :args ((listener :jobject) (l :jarray))
  :access (:private :static :synthetic)
  (block method (return-from method (b2i (dex-if-eq (dex-aget-object l 0) listener)))))
(defjava "Landroid/hardware/display/DisplayManager;" "lambda$notify$1"
  "(ILandroid/hardware/display/DisplayManager$DisplayListener;I)V"
  :ret :void
  :args ((what :jint) (listener :jobject) (id :jint))
  :access (:private :static :synthetic)
  (block method
    (if
      (dex-if-eqz what)
      (dex-invoke-interface listener "Landroid/hardware/display/DisplayManager$DisplayListener;"
        "onDisplayAdded"
        "(I)V"
        id)
      (if
        (dex-if-eq what 1)
        (dex-invoke-interface listener "Landroid/hardware/display/DisplayManager$DisplayListener;"
          "onDisplayRemoved"
          "(I)V"
          id)
        (dex-invoke-interface listener "Landroid/hardware/display/DisplayManager$DisplayListener;"
          "onDisplayChanged"
          "(I)V"
          id)))))
(defjava-class "Landroid/hardware/display/DisplayManager$DisplayListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/hardware/display/DisplayManager.java"
  :outer "Landroid/hardware/display/DisplayManager;")
(defjava "Landroid/hardware/display/DisplayManager$DisplayListener;" "onDisplayAdded" "(I)V" :ret :void :args
  ((display-id :jint))
  :access (:public :abstract))
(defjava "Landroid/hardware/display/DisplayManager$DisplayListener;" "onDisplayRemoved" "(I)V" :ret :void :args
  ((display-id :jint))
  :access (:public :abstract))
(defjava "Landroid/hardware/display/DisplayManager$DisplayListener;" "onDisplayChanged" "(I)V" :ret :void :args
  ((display-id :jint))
  :access (:public :abstract))
(defjava-class "Landroid/hardware/display/VirtualDisplay;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/hardware/display/VirtualDisplay.java")
(defjava-field "Landroid/hardware/display/VirtualDisplay;" "manager"
  "Landroid/hardware/display/DisplayManager;"
  :type :jobject
  :access (:private :final))
(defjava-field "Landroid/hardware/display/VirtualDisplay;" "display" "Landroid/view/Display;" :type :jobject
  :access (:private :final))
(defjava-field "Landroid/hardware/display/VirtualDisplay;" "surface" "Landroid/view/Surface;" :type :jobject
  :access (:private))
(defjava "Landroid/hardware/display/VirtualDisplay;" "<init>"
  "(Landroid/hardware/display/DisplayManager;Landroid/view/Display;Landroid/view/Surface;)V"
  :ret :void
  :args ((manager :jobject) (display :jobject) (surface :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/hardware/display/VirtualDisplay;" "manager"
      "Landroid/hardware/display/DisplayManager;"
      manager)
    (dex-iput-object this "Landroid/hardware/display/VirtualDisplay;" "display" "Landroid/view/Display;"
      display)
    (dex-iput-object this "Landroid/hardware/display/VirtualDisplay;" "surface" "Landroid/view/Surface;"
      surface)))
(defjava "Landroid/hardware/display/VirtualDisplay;" "getDisplay" "()Landroid/view/Display;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/hardware/display/VirtualDisplay;" "display" "Landroid/view/Display;"))))
(defjava "Landroid/hardware/display/VirtualDisplay;" "getSurface" "()Landroid/view/Surface;" :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/hardware/display/VirtualDisplay;" "surface" "Landroid/view/Surface;"))))
(defjava "Landroid/hardware/display/VirtualDisplay;" "setSurface" "(Landroid/view/Surface;)V" :ret :void :args
  ((surface :jobject))
  :access (:public)
  (block method
    (dex-iput-object this "Landroid/hardware/display/VirtualDisplay;" "surface" "Landroid/view/Surface;"
      surface)))
(defjava "Landroid/hardware/display/VirtualDisplay;" "resize" "(III)V" :ret :void :args
  ((width :jint) (height :jint) (density-dpi :jint))
  :access (:public)
  (block method))
(defjava "Landroid/hardware/display/VirtualDisplay;" "release" "()V" :ret :void :args
  ()
  :access (:public)
  (block method
    (dex-invoke-virtual
      (dex-iget-object this "Landroid/hardware/display/VirtualDisplay;" "manager"
        "Landroid/hardware/display/DisplayManager;")
      "Landroid/hardware/display/DisplayManager;"
      "release"
      "(Landroid/view/Display;)V"
      (dex-iget-object this "Landroid/hardware/display/VirtualDisplay;" "display" "Landroid/view/Display;"))))
(defjava "Landroid/hardware/display/VirtualDisplay;" "toString" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method
    (return-from method
      (let
        ((%builder-1 (dex-new-instance "Ljava/lang/StringBuilder;")))
        (dex-invoke-direct %builder-1 "Ljava/lang/StringBuilder;" "<init>" "()V")
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "VirtualDisplay{display="))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/Object;)Ljava/lang/StringBuilder;"
          (dex-iget-object this "Landroid/hardware/display/VirtualDisplay;" "display" "Landroid/view/Display;"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "append"
          "(Ljava/lang/String;)Ljava/lang/StringBuilder;"
          (dex-const-string "}"))
        (dex-invoke-virtual %builder-1 "Ljava/lang/StringBuilder;" "toString" "()Ljava/lang/String;")))))
(defjava-class "Landroid/hardware/display/VirtualDisplay$Callback;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract)
  :source "android/hardware/display/VirtualDisplay.java"
  :outer "Landroid/hardware/display/VirtualDisplay;")
(defjava "Landroid/hardware/display/VirtualDisplay$Callback;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/hardware/display/VirtualDisplay$Callback;" "onPaused" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/hardware/display/VirtualDisplay$Callback;" "onResumed" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava "Landroid/hardware/display/VirtualDisplay$Callback;" "onStopped" "()V" :ret :void :args
  ()
  :access (:public)
  (block method))
(defjava-class "Landroid/hardware/fingerprint/FingerprintManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/hardware/fingerprint/FingerprintManager.java")
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_HW_UNAVAILABLE" "I" :type
  :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_UNABLE_TO_PROCESS" "I"
  :type :jint
  :access (:public :static :final)
  :value 2)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_TIMEOUT" "I" :type :jint
  :access (:public :static :final)
  :value 3)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_NO_SPACE" "I" :type :jint
  :access (:public :static :final)
  :value 4)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_CANCELED" "I" :type :jint
  :access (:public :static :final)
  :value 5)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_LOCKOUT" "I" :type :jint
  :access (:public :static :final)
  :value 7)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_VENDOR" "I" :type :jint
  :access (:public :static :final)
  :value 8)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_LOCKOUT_PERMANENT" "I"
  :type :jint
  :access (:public :static :final)
  :value 9)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_USER_CANCELED" "I" :type
  :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_NO_FINGERPRINTS" "I"
  :type :jint
  :access (:public :static :final)
  :value 11)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_HW_NOT_PRESENT" "I" :type
  :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ACQUIRED_GOOD" "I" :type :jint
  :access (:public :static :final)
  :value 0)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ACQUIRED_PARTIAL" "I" :type
  :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ACQUIRED_INSUFFICIENT" "I"
  :type :jint
  :access (:public :static :final)
  :value 2)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ACQUIRED_IMAGER_DIRTY" "I"
  :type :jint
  :access (:public :static :final)
  :value 3)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ACQUIRED_TOO_SLOW" "I" :type
  :jint :access
  (:public :static :final)
  :value 4)
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ACQUIRED_TOO_FAST" "I" :type
  :jint :access
  (:public :static :final)
  :value 5)
(defjava "Landroid/hardware/fingerprint/FingerprintManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/hardware/fingerprint/FingerprintManager;" "isHardwareDetected" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/fingerprint/FingerprintManager;" "hasEnrolledFingerprints" "()Z" :ret :jboolean
  :args ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/fingerprint/FingerprintManager;" "authenticate"
  "(Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;Landroid/os/CancellationSignal;ILandroid/hardware/fingerprint/FingerprintManager$AuthenticationCallback;Landroid/os/Handler;)V"
  :ret :void
  :args ((crypto :jobject) (cancel :jobject) (flags :jint) (callback :jobject) (handler :jobject))
  :access (:public)
  (block method
    (when
      (dex-if-eqz callback)
      (dex-throw
        (let
          ((%new-1 (dex-new-instance "Ljava/lang/IllegalArgumentException;")))
          (dex-invoke-direct %new-1 "Ljava/lang/IllegalArgumentException;" "<init>" "(Ljava/lang/String;)V"
            (dex-const-string "Must supply an authentication callback"))
          %new-1)))
    (let
      ((h (if (dex-if-nez handler) handler (let ((%new-2 (dex-new-instance "Landroid/os/Handler;"))) (dex-invoke-direct %new-2 "Landroid/os/Handler;" "<init>" "(Landroid/os/Looper;)V" (dex-invoke-static "Landroid/os/Looper;" "getMainLooper" "()Landroid/os/Looper;")) %new-2))))
      (dex-invoke-virtual h "Landroid/os/Handler;" "post" "(Ljava/lang/Runnable;)Z"
        (dex-invoke-custom "Ljava/lang/Runnable;" "run" "()V"
          (:invoke-static "Landroid/hardware/fingerprint/FingerprintManager;" "lambda$authenticate$0"
            "(Landroid/hardware/fingerprint/FingerprintManager$AuthenticationCallback;)V")
          callback)))))
(defjava "Landroid/hardware/fingerprint/FingerprintManager;" "lambda$authenticate$0"
  "(Landroid/hardware/fingerprint/FingerprintManager$AuthenticationCallback;)V"
  :ret :void
  :args ((callback :jobject))
  :access (:private :static :synthetic)
  (block method
    (dex-invoke-virtual callback "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationCallback;"
      "onAuthenticationError"
      "(ILjava/lang/CharSequence;)V"
      (dex-sget "Landroid/hardware/fingerprint/FingerprintManager;" "FINGERPRINT_ERROR_HW_UNAVAILABLE" "I")
      (dex-const-string "Fingerprint hardware not available."))))
(defjava-class "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" :super "Ljava/lang/Object;"
  :access (:public :static :final)
  :source "android/hardware/fingerprint/FingerprintManager.java"
  :outer "Landroid/hardware/fingerprint/FingerprintManager;")
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "crypto" "Ljava/lang/Object;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "<init>"
  "(Ljava/security/Signature;)V"
  :ret :void
  :args ((signature :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "crypto"
      "Ljava/lang/Object;"
      signature)))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "<init>" "(Ljavax/crypto/Cipher;)V"
  :ret :void
  :args ((cipher :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "crypto"
      "Ljava/lang/Object;"
      cipher)))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "<init>" "(Ljavax/crypto/Mac;)V" :ret
  :void :args
  ((mac :jobject))
  :access (:public :constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "crypto"
      "Ljava/lang/Object;"
      mac)))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "getSignature"
  "()Ljava/security/Signature;"
  :ret :jobject
  :args ()
  :access (:public)
  (let
    ((s 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "crypto" "Ljava/lang/Object;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljava/security/Signature;"))
              (progn (setq s (dex-check-cast "Ljava/security/Signature;" %object-1)) t)))
          s
          0)))))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "getCipher" "()Ljavax/crypto/Cipher;"
  :ret :jobject
  :args ()
  :access (:public)
  (let
    ((c 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "crypto" "Ljava/lang/Object;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljavax/crypto/Cipher;"))
              (progn (setq c (dex-check-cast "Ljavax/crypto/Cipher;" %object-1)) t)))
          c
          0)))))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "getMac" "()Ljavax/crypto/Mac;" :ret
  :jobject :args
  ()
  :access (:public)
  (let
    ((m 0))
    (block method
      (return-from method
        (if
          (let
            ((%object-1 (dex-iget-object this "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;" "crypto" "Ljava/lang/Object;")))
            (and
              (dex-if-nez (dex-instance-of %object-1 "Ljavax/crypto/Mac;"))
              (progn (setq m (dex-check-cast "Ljavax/crypto/Mac;" %object-1)) t)))
          m
          0)))))
(defjava-class "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationResult;" :super
  "Ljava/lang/Object;"
  :access (:public :static)
  :source "android/hardware/fingerprint/FingerprintManager.java"
  :outer "Landroid/hardware/fingerprint/FingerprintManager;")
(defjava-field "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationResult;" "crypto"
  "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;"
  :type :jobject
  :access (:private :final))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationResult;" "<init>"
  "(Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;)V"
  :ret :void
  :args ((crypto :jobject))
  :access (:constructor)
  (block method
    (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")
    (dex-iput-object this "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationResult;" "crypto"
      "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;"
      crypto)))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationResult;" "getCryptoObject"
  "()Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;"
  :ret :jobject
  :args ()
  :access (:public)
  (block method
    (return-from method
      (dex-iget-object this "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationResult;" "crypto"
        "Landroid/hardware/fingerprint/FingerprintManager$CryptoObject;"))))
(defjava-class "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationCallback;" :super
  "Ljava/lang/Object;"
  :access (:public :static :abstract)
  :source "android/hardware/fingerprint/FingerprintManager.java"
  :outer "Landroid/hardware/fingerprint/FingerprintManager;")
(defjava "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationCallback;" "<init>" "()V" :ret :void
  :args ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationCallback;" "onAuthenticationError"
  "(ILjava/lang/CharSequence;)V"
  :ret :void
  :args ((error-code :jint) (err-string :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationCallback;" "onAuthenticationHelp"
  "(ILjava/lang/CharSequence;)V"
  :ret :void
  :args ((help-code :jint) (help-string :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationCallback;" "onAuthenticationSucceeded"
  "(Landroid/hardware/fingerprint/FingerprintManager$AuthenticationResult;)V"
  :ret :void
  :args ((result :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/hardware/fingerprint/FingerprintManager$AuthenticationCallback;" "onAuthenticationFailed"
  "()V"
  :ret :void
  :args ()
  :access (:public)
  (block method))
(defjava-class "Landroid/hardware/input/InputManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/hardware/input/InputManager.java")
(defjava-field "Landroid/hardware/input/InputManager;" "ACTION_QUERY_KEYBOARD_LAYOUTS" "Ljava/lang/String;"
  :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "android.hardware.input.action.QUERY_KEYBOARD_LAYOUTS"))
(defjava "Landroid/hardware/input/InputManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/hardware/input/InputManager;" "verifyInputEvent"
  "(Landroid/view/InputEvent;)Landroid/view/VerifiedInputEvent;"
  :ret :jobject
  :args ((event :jobject))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/input/InputManager;" "getInputDeviceIds" "()[I" :ret :jarray :args
  ()
  :access (:public)
  (block method (return-from method (dex-new-array "[I" 0))))
(defjava "Landroid/hardware/input/InputManager;" "getInputDevice" "(I)Landroid/view/InputDevice;" :ret :jobject
  :args ((id :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/hardware/input/InputManager;" "registerInputDeviceListener"
  "(Landroid/hardware/input/InputManager$InputDeviceListener;Landroid/os/Handler;)V"
  :ret :void
  :args ((listener :jobject) (handler :jobject))
  :access (:public)
  (block method))
(defjava "Landroid/hardware/input/InputManager;" "unregisterInputDeviceListener"
  "(Landroid/hardware/input/InputManager$InputDeviceListener;)V"
  :ret :void
  :args ((listener :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/hardware/input/InputManager$InputDeviceListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/hardware/input/InputManager.java"
  :outer "Landroid/hardware/input/InputManager;")
(defjava "Landroid/hardware/input/InputManager$InputDeviceListener;" "onInputDeviceAdded" "(I)V" :ret :void
  :args ((device-id :jint))
  :access (:public :abstract))
(defjava "Landroid/hardware/input/InputManager$InputDeviceListener;" "onInputDeviceRemoved" "(I)V" :ret :void
  :args ((device-id :jint))
  :access (:public :abstract))
(defjava "Landroid/hardware/input/InputManager$InputDeviceListener;" "onInputDeviceChanged" "(I)V" :ret :void
  :args ((device-id :jint))
  :access (:public :abstract))
(defjava-class "Landroid/hardware/usb/UsbManager;" :super "Ljava/lang/Object;" :access
  (:public)
  :source "android/hardware/usb/UsbManager.java")
(defjava-field "Landroid/hardware/usb/UsbManager;" "ACTION_USB_DEVICE_ATTACHED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.hardware.usb.action.USB_DEVICE_ATTACHED"))
(defjava-field "Landroid/hardware/usb/UsbManager;" "ACTION_USB_DEVICE_DETACHED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.hardware.usb.action.USB_DEVICE_DETACHED"))
(defjava-field "Landroid/hardware/usb/UsbManager;" "ACTION_USB_ACCESSORY_ATTACHED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.hardware.usb.action.USB_ACCESSORY_ATTACHED"))
(defjava-field "Landroid/hardware/usb/UsbManager;" "ACTION_USB_ACCESSORY_DETACHED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.hardware.usb.action.USB_ACCESSORY_DETACHED"))
(defjava-field "Landroid/hardware/usb/UsbManager;" "EXTRA_DEVICE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "device"))
(defjava-field "Landroid/hardware/usb/UsbManager;" "EXTRA_ACCESSORY" "Ljava/lang/String;" :type :jstring
  :access (:public :static :final)
  :value (dex-const-string "accessory"))
(defjava-field "Landroid/hardware/usb/UsbManager;" "EXTRA_PERMISSION_GRANTED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "permission"))
(defjava "Landroid/hardware/usb/UsbManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:public :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
