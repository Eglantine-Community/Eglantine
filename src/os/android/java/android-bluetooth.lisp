;;;; android-bluetooth.lisp - Java classes of android-bluetooth, their methods' bodies in DEX constructs (tools/dexpar/jsrc.java).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; From ScarletNX's src/android/framework, commit 0f2475458 [SCARLETNX-ANDROID] [DEXFMT] [DEX039].
;;;; The forms are tools/dexpar's; dex-* names the Dalvik instruction each operation is. An initial
;;;; import: nothing reads these forms yet; the test android_java_read reads them as Lisp.

(in-package :os.android)

(defjava-class "Landroid/bluetooth/BluetoothAdapter;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/bluetooth/BluetoothAdapter.java")
(defjava-field "Landroid/bluetooth/BluetoothAdapter;" "STATE_OFF" "I" :type :jint :access
  (:public :static :final)
  :value 10)
(defjava-field "Landroid/bluetooth/BluetoothAdapter;" "STATE_TURNING_ON" "I" :type :jint :access
  (:public :static :final)
  :value 11)
(defjava-field "Landroid/bluetooth/BluetoothAdapter;" "STATE_ON" "I" :type :jint :access
  (:public :static :final)
  :value 12)
(defjava-field "Landroid/bluetooth/BluetoothAdapter;" "STATE_TURNING_OFF" "I" :type :jint :access
  (:public :static :final)
  :value 13)
(defjava-field "Landroid/bluetooth/BluetoothAdapter;" "ACTION_STATE_CHANGED" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.bluetooth.adapter.action.STATE_CHANGED"))
(defjava-field "Landroid/bluetooth/BluetoothAdapter;" "EXTRA_STATE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.bluetooth.adapter.extra.STATE"))
(defjava "Landroid/bluetooth/BluetoothAdapter;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/bluetooth/BluetoothAdapter;" "getDefaultAdapter" "()Landroid/bluetooth/BluetoothAdapter;"
  :ret :jobject
  :args ()
  :access (:public :static)
  (block method (return-from method 0)))
(defjava "Landroid/bluetooth/BluetoothAdapter;" "isEnabled" "()Z" :ret :jboolean :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/bluetooth/BluetoothAdapter;" "getState" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method (dex-sget "Landroid/bluetooth/BluetoothAdapter;" "STATE_OFF" "I"))))
(defjava "Landroid/bluetooth/BluetoothAdapter;" "getProfileProxy"
  "(Landroid/content/Context;Landroid/bluetooth/BluetoothProfile$ServiceListener;I)Z"
  :ret :jboolean
  :args ((context :jobject) (listener :jobject) (profile :jint))
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/bluetooth/BluetoothAdapter;" "closeProfileProxy" "(ILandroid/bluetooth/BluetoothProfile;)V"
  :ret :void
  :args ((profile :jint) (proxy :jobject))
  :access (:public)
  (block method))
(defjava-class "Landroid/bluetooth/BluetoothDevice;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable;")
  :access (:public :final)
  :source "android/bluetooth/BluetoothDevice.java")
(defjava-field "Landroid/bluetooth/BluetoothDevice;" "CREATOR" "Landroid/os/Parcelable$Creator;" :type :jobject
  :access (:public :static :final))
(defjava "Landroid/bluetooth/BluetoothDevice;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/bluetooth/BluetoothDevice;" "getName" "()Ljava/lang/String;" :ret :jstring :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/bluetooth/BluetoothDevice;" "describeContents" "()I" :ret :jint :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava "Landroid/bluetooth/BluetoothDevice;" "writeToParcel" "(Landroid/os/Parcel;I)V" :ret :void :args
  ((dest :jobject) (flags :jint))
  :access (:public)
  (block method (dex-invoke-virtual dest "Landroid/os/Parcel;" "writeValue" "(Ljava/lang/Object;)V" this)))
(defjava "Landroid/bluetooth/BluetoothDevice;" "<clinit>" "()V" :ret :void :args
  ()
  :access (:static :constructor)
  (block method
    (dex-sput-object "Landroid/bluetooth/BluetoothDevice;" "CREATOR" "Landroid/os/Parcelable$Creator;"
      (let
        ((%new-1 (dex-new-instance "Landroid/bluetooth/BluetoothDevice$1;")))
        (dex-invoke-direct %new-1 "Landroid/bluetooth/BluetoothDevice$1;" "<init>" "()V")
        %new-1))))
(defjava-class "Landroid/bluetooth/BluetoothDevice$1;" :super "Ljava/lang/Object;" :interfaces
  ("Landroid/os/Parcelable$Creator;")
  :source "android/bluetooth/BluetoothDevice.java")
(defjava "Landroid/bluetooth/BluetoothDevice$1;" "<init>" "()V" :ret :void :args
  ()
  :access (:constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/bluetooth/BluetoothDevice$1;" "createFromParcel"
  "(Landroid/os/Parcel;)Landroid/bluetooth/BluetoothDevice;"
  :ret :jobject
  :args ((in :jobject))
  :access (:public)
  (block method
    (return-from method
      (dex-check-cast "Landroid/bluetooth/BluetoothDevice;"
        (dex-invoke-virtual in "Landroid/os/Parcel;" "readValue" "(Ljava/lang/ClassLoader;)Ljava/lang/Object;"
          0)))))
(defjava "Landroid/bluetooth/BluetoothDevice$1;" "newArray" "(I)[Landroid/bluetooth/BluetoothDevice;" :ret
  :jarray :args
  ((size :jint))
  :access (:public)
  (block method (return-from method (dex-new-array "[Landroid/bluetooth/BluetoothDevice;" size))))
(defjava-class "Landroid/bluetooth/BluetoothManager;" :super "Ljava/lang/Object;" :access
  (:public :final)
  :source "android/bluetooth/BluetoothManager.java")
(defjava "Landroid/bluetooth/BluetoothManager;" "<init>" "()V" :ret :void :args
  ()
  :access (:private :constructor)
  (block method (dex-invoke-direct this "Ljava/lang/Object;" "<init>" "()V")))
(defjava "Landroid/bluetooth/BluetoothManager;" "getAdapter" "()Landroid/bluetooth/BluetoothAdapter;" :ret
  :jobject :args
  ()
  :access (:public)
  (block method (return-from method 0)))
(defjava-class "Landroid/bluetooth/BluetoothProfile;" :super "Ljava/lang/Object;" :access
  (:public :abstract :interface)
  :source "android/bluetooth/BluetoothProfile.java")
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "HEADSET" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "A2DP" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "HEALTH" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "HID_DEVICE" "I" :type :jint :access
  (:public :static :final)
  :value 19)
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "HEARING_AID" "I" :type :jint :access
  (:public :static :final)
  :value 21)
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "LE_AUDIO" "I" :type :jint :access
  (:public :static :final)
  :value 22)
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "STATE_DISCONNECTED" "I" :type :jint :access
  (:public :static :final)
  :value 0)
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "STATE_CONNECTING" "I" :type :jint :access
  (:public :static :final)
  :value 1)
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "STATE_CONNECTED" "I" :type :jint :access
  (:public :static :final)
  :value 2)
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "STATE_DISCONNECTING" "I" :type :jint :access
  (:public :static :final)
  :value 3)
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "EXTRA_STATE" "Ljava/lang/String;" :type :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.bluetooth.profile.extra.STATE"))
(defjava-field "Landroid/bluetooth/BluetoothProfile;" "EXTRA_PREVIOUS_STATE" "Ljava/lang/String;" :type
  :jstring :access
  (:public :static :final)
  :value (dex-const-string "android.bluetooth.profile.extra.PREVIOUS_STATE"))
(defjava "Landroid/bluetooth/BluetoothProfile;" "getConnectedDevices" "()Ljava/util/List;" :ret :jobject :args
  ()
  :access (:public :abstract))
(defjava "Landroid/bluetooth/BluetoothProfile;" "getDevicesMatchingConnectionStates" "([I)Ljava/util/List;"
  :ret :jobject
  :args ((states :jarray))
  :access (:public :abstract))
(defjava "Landroid/bluetooth/BluetoothProfile;" "getConnectionState" "(Landroid/bluetooth/BluetoothDevice;)I"
  :ret :jint
  :args ((device :jobject))
  :access (:public :abstract))
(defjava-class "Landroid/bluetooth/BluetoothProfile$ServiceListener;" :super "Ljava/lang/Object;" :access
  (:public :static :abstract :interface)
  :source "android/bluetooth/BluetoothProfile.java"
  :outer "Landroid/bluetooth/BluetoothProfile;")
(defjava "Landroid/bluetooth/BluetoothProfile$ServiceListener;" "onServiceConnected"
  "(ILandroid/bluetooth/BluetoothProfile;)V"
  :ret :void
  :args ((profile :jint) (proxy :jobject))
  :access (:public :abstract))
(defjava "Landroid/bluetooth/BluetoothProfile$ServiceListener;" "onServiceDisconnected" "(I)V" :ret :void :args
  ((profile :jint))
  :access (:public :abstract))
